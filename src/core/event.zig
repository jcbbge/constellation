//! core/event.zig
//! The atomic unit of the telemetry spine.
//!
//! Every primitive invocation — hook, tool, mcp, provider, skill, subagent,
//! command, rule, plugin — emits one or more of these. The spine holds a ring
//! buffer of Event values and knows nothing about their contents.
//!
//! Design: tagged union. The active tag IS the primitive kind. Per-kind structs
//! carry the rich signal the visual layer needs — amplitude, frequency, envelope.
//! Every variant embeds a common Envelope (id, parent_id, phase, timestamps).
//!
//! The audio-spectrum metaphor: each primitive kind is a frequency band.
//! Each Event is one sample in that band. The spine is the ADC.
//!
//! All []const u8 slices point into the session arena. Never free individually.

const std = @import("std");

// ---------------------------------------------------------------------------
// Phase — the four observable moments of any primitive's lifecycle + heartbeat
// ---------------------------------------------------------------------------

/// The observable moments of a primitive's lifecycle.
///
/// discovered → the primitive was found at boot (opening note).
/// invoked    → execution begins. Sharp attack transient.
/// progress   → heartbeat while in-flight. Emitted periodically.
///              Prevents long-running primitives from going visually dark.
///              Mandatory for any primitive that can run longer than ~100ms.
/// completed  → execution finishes. Begin decay curve.
/// errored    → something went wrong. Distinct visual signature.
pub const Phase = enum {
    discovered,
    invoked,
    progress,
    completed,
    errored,
};

// ---------------------------------------------------------------------------
// Stage — state machine stages (Hook events only)
// ---------------------------------------------------------------------------

/// The state machine stages — direct port of harness hook stages.
/// Only HookEvent carries a Stage. All other kinds ignore it.
pub const Stage = enum {
    start,
    assemble,
    resolve,
    send,
    receive,
    tool_exec,
    tool_done,
    @"error",
    done,
    sources,
};

// ---------------------------------------------------------------------------
// Envelope — common across every event kind
// ---------------------------------------------------------------------------

/// The common temporal and relational envelope every event carries.
/// Strings point into the session arena.
pub const Envelope = struct {
    /// Monotonic counter. Globally unique within a session.
    /// Assigned by the spine at emit time.
    id: u64,

    /// Nesting anchor. null = top-level primitive (directly on the loop).
    /// Set = this primitive was invoked by the primitive with that id.
    ///
    /// Load-bearing for the visual: parent_id encodes the call tree.
    /// A hook (id=1) invokes a tool (parent_id=1) which calls an MCP (parent_id=2).
    /// In the visualizer: nested rings, orbiting bodies, harmonic partials.
    parent_id: ?u64,

    /// Lifecycle phase of this event.
    phase: Phase,

    /// Nanosecond timestamp — CLOCK_MONOTONIC via std.posix.clock_gettime.
    /// For invoked/progress events: when this phase began.
    /// For completed/errored: when this phase ended.
    /// For discovered: when discovery ran (boot time).
    ts: u64,

    /// Duration in nanoseconds between invoked and this event.
    /// Meaningful only for completed/errored phases.
    /// Call site must compute and pass this — spine doesn't track open events.
    duration_ns: u64,

    /// Human-readable name of the primitive instance.
    /// Examples: "10-assemble", "bash", "anima.anima_store", "anthropic"
    /// Points into session arena.
    name: []const u8,
};

// ---------------------------------------------------------------------------
// Per-kind event structs
// ---------------------------------------------------------------------------

/// A hook pipeline stage firing.
///
/// Hooks are executables in hooks.d/<stage>/ sorted by numeric prefix.
/// They chain as a pipeline: each receives prev hook's stdout on stdin.
/// The last hook in a stage emits next_state to drive the state machine.
///
/// Visualizer: the pipeline_position field lights up "N of M" bands.
/// input_bytes / output_bytes = mass (particle density).
/// next_state = the arrow — direction the state machine moves.
pub const HookEvent = struct {
    envelope: Envelope,
    stage: Stage,
    /// Numeric sort prefix of this hook (e.g. 10, 20, 50).
    pipeline_index: u8,
    /// Total hooks in this stage's pipeline.
    pipeline_total: u8,
    /// Bytes received on stdin.
    input_bytes: u64,
    /// Bytes written to stdout.
    output_bytes: u64,
    /// The next_state value this hook emitted, if any.
    /// null = hook did not set next_state (passthrough or terminal).
    /// Points into session arena.
    next_state: ?[]const u8,
};

/// A tool invocation.
///
/// Tools are executables in tools/ directories. They support three modes:
/// --schema (emit JSON schema), --describe (one-line description), --exec (execute).
/// The spine only sees --exec invocations.
///
/// Visualizer: each tool kind has its own timbre in the soundscape.
/// exit_code = health signal. Non-zero = dissonance.
pub const ToolEvent = struct {
    envelope: Envelope,
    /// The tool name as discovered (e.g. "bash", "read_file", "kotadb.search").
    /// Points into session arena.
    tool_name: []const u8,
    /// Bytes of JSON input passed to the tool (stdin).
    input_bytes: u64,
    /// Bytes of output returned (stdout).
    output_bytes: u64,
    /// Process exit code. 0 = success.
    exit_code: u8,
};

/// An MCP server call.
///
/// MCP servers are always-on services the agent calls.
/// Latency is the key signal: the beat delay between note and resonance.
/// Token counts (where applicable) drive the provider-adjacent bands.
///
/// Visualizer: latency_ms = how long the band sustains before decaying.
pub const McpEvent = struct {
    envelope: Envelope,
    /// Server name (e.g. "anima", "devbrain", "kotadb").
    /// Points into session arena.
    server_name: []const u8,
    /// Method called (e.g. "anima_store", "search", "create_todo").
    /// Points into session arena.
    method: []const u8,
    /// Round-trip latency in milliseconds. Meaningful on completed/errored.
    latency_ms: u32,
    /// Input token count (for LLM-backed MCPs). 0 if not applicable.
    tokens_in: u32,
    /// Output token count. 0 if not applicable.
    tokens_out: u32,
};

/// A provider (LLM) call.
///
/// Providers are the outermost call — the model itself.
/// Stream chunks drive particle emission in the visualizer (one chunk = one particle).
/// ttfb_ms = time-to-first-byte = the "wake up" latency, the pause before the voice speaks.
///
/// Visualizer: this is the climax of the narrative arc. The model speaking.
/// stream_chunks pulses the animation. stop_reason shapes the resolution.
pub const ProviderEvent = struct {
    envelope: Envelope,
    /// Provider name (e.g. "anthropic", "openai", "groq").
    /// Points into session arena.
    provider_name: []const u8,
    /// Model identifier (e.g. "claude-sonnet-4-5", "gpt-4o").
    /// Points into session arena.
    model: []const u8,
    /// Tokens in the prompt (input).
    prompt_tokens: u32,
    /// Tokens in the completion (output).
    completion_tokens: u32,
    /// Number of SSE stream chunks received (for streaming providers).
    /// Each chunk = one particle emitted in the visual.
    stream_chunks: u32,
    /// Time from request to first token received, in milliseconds.
    /// The "wake up" latency. The pause before the voice speaks.
    ttfb_ms: u32,
    /// Why generation stopped. Normalized across providers.
    /// Values: "end", "tool_calls", "length", "error"
    /// Points into session arena.
    stop_reason: []const u8,
};

/// A skill load.
///
/// Skills are markdown files loaded on demand and injected into the context window.
/// content_bytes = the mass transferred from disk into the model's attention.
///
/// Visualizer: a mass transfer event. The skill's weight arriving in the system.
pub const SkillEvent = struct {
    envelope: Envelope,
    /// Skill name (e.g. "anima", "ending-session").
    /// Points into session arena.
    skill_name: []const u8,
    /// Bytes of skill content loaded.
    content_bytes: u64,
    /// Which context window received the injection.
    /// Typically "system" or "user". Points into session arena.
    injection_target: []const u8,
};

/// A subagent spawn or lifecycle event.
///
/// Subagents are child organisms. They have their own agent loop, their own spine.
/// depth = nesting level from the root session.
/// turn_count increments with each progress event from the subagent's loop.
///
/// Visualizer: a child organism born (invoked), pulsing (progress), dying (completed).
/// depth = orbital distance from center. Deeper nesting = further ring.
/// turn_count = how many heartbeats it has lived.
pub const SubagentEvent = struct {
    envelope: Envelope,
    /// Unique identifier for this subagent instance within the session.
    /// Points into session arena.
    agent_id: []const u8,
    /// Model the subagent is running (may differ from parent).
    /// Points into session arena.
    model: []const u8,
    /// Number of loop turns completed so far. Increments with each progress event.
    turn_count: u32,
    /// Nesting depth. 0 = spawned from the root session.
    /// 1 = spawned from a subagent, etc.
    depth: u8,
};

/// A command invocation.
///
/// Commands are CLI subcommands discoverable in commands/ directories.
/// They are user-facing operations, not internal pipeline stages.
pub const CommandEvent = struct {
    envelope: Envelope,
    /// Command name (e.g. "session", "tools", "hooks").
    /// Points into session arena.
    command_name: []const u8,
    /// Bytes of output produced.
    output_bytes: u64,
    /// Process exit code. 0 = success.
    exit_code: u8,
};

/// A rule load.
///
/// Rules are path-scoped markdown files that load when relevant files match.
/// They are discovered during sources walk and injected as context.
pub const RuleEvent = struct {
    envelope: Envelope,
    /// Rule name (derived from filename).
    /// Points into session arena.
    rule_name: []const u8,
    /// The glob pattern that triggered this rule's load.
    /// Points into session arena.
    matched_path: []const u8,
    /// Bytes of rule content loaded.
    content_bytes: u64,
};

/// A plugin lifecycle event.
///
/// Plugins are harness-specific extensions. They fire on hook events
/// (PreToolUse, PostToolUse, notification triggers, etc.).
pub const PluginEvent = struct {
    envelope: Envelope,
    /// Plugin name (e.g. "session-bootstrap", "cost-tracker").
    /// Points into session arena.
    plugin_name: []const u8,
    /// The event type that triggered the plugin.
    /// Points into session arena.
    trigger_event: []const u8,
    /// Bytes of payload passed to the plugin.
    payload_bytes: u64,
};

// ---------------------------------------------------------------------------
// Event — the tagged union
// ---------------------------------------------------------------------------

/// A single telemetry event. This is all the spine ever holds.
///
/// The active tag is the primitive kind. Switch on it to get per-kind fields.
/// All strings in all variants point into the session arena — never free individually.
///
/// Usage:
///   spine.emit(.{ .hook = .{ .envelope = ..., .stage = .assemble, ... } });
///   switch (event) {
///       .hook => |h| std.debug.print("hook: {s}\n", .{h.envelope.name}),
///       .tool => |t| std.debug.print("tool: {s} exit={d}\n", .{t.tool_name, t.exit_code}),
///       else => {},
///   }
pub const Event = union(enum) {
    hook: HookEvent,
    tool: ToolEvent,
    mcp: McpEvent,
    provider: ProviderEvent,
    skill: SkillEvent,
    subagent: SubagentEvent,
    command: CommandEvent,
    rule: RuleEvent,
    plugin: PluginEvent,

    /// Extract the common envelope regardless of variant.
    pub fn envelope(self: Event) Envelope {
        return switch (self) {
            inline else => |e| e.envelope,
        };
    }

    /// Extract the event id.
    pub fn id(self: Event) u64 {
        return self.envelope().id;
    }

    /// Extract the phase.
    pub fn phase(self: Event) Phase {
        return self.envelope().phase;
    }

    /// Extract the timestamp.
    pub fn ts(self: Event) u64 {
        return self.envelope().ts;
    }

    /// Extract the name.
    pub fn name(self: Event) []const u8 {
        return self.envelope().name;
    }

    /// Duration in nanoseconds from invoked to this event.
    /// Meaningful on completed / errored phases.
    pub fn duration_ns(self: Event) u64 {
        return self.envelope().duration_ns;
    }
};

// ---------------------------------------------------------------------------
// Tests
// ---------------------------------------------------------------------------

test "Event: hook variant round-trips through envelope()" {
    const e = Event{ .hook = .{
        .envelope = .{
            .id = 1,
            .parent_id = null,
            .phase = .invoked,
            .ts = 1000,
            .duration_ns = 0,
            .name = "10-assemble",
        },
        .stage = .assemble,
        .pipeline_index = 0,
        .pipeline_total = 3,
        .input_bytes = 42,
        .output_bytes = 0,
        .next_state = null,
    } };

    try std.testing.expectEqual(Phase.invoked, e.phase());
    try std.testing.expectEqualStrings("10-assemble", e.name());
    try std.testing.expectEqual(@as(u64, 1), e.id());
}

test "Event: tool variant with exit code" {
    const e = Event{ .tool = .{
        .envelope = .{
            .id = 2,
            .parent_id = @as(?u64, 1),
            .phase = .completed,
            .ts = 2000,
            .duration_ns = 1000,
            .name = "bash",
        },
        .tool_name = "bash",
        .input_bytes = 64,
        .output_bytes = 128,
        .exit_code = 0,
    } };

    try std.testing.expectEqual(@as(?u64, 1), e.envelope().parent_id);
    try std.testing.expectEqual(@as(u64, 1000), e.duration_ns());
}

test "Event: all variants compile (size check)" {
    // Ensure the union is well-formed and we can take its size.
    // If any field is ill-typed, this won't compile.
    _ = @sizeOf(Event);
    _ = @sizeOf(Envelope);
    _ = @sizeOf(HookEvent);
    _ = @sizeOf(ToolEvent);
    _ = @sizeOf(McpEvent);
    _ = @sizeOf(ProviderEvent);
    _ = @sizeOf(SkillEvent);
    _ = @sizeOf(SubagentEvent);
    _ = @sizeOf(CommandEvent);
    _ = @sizeOf(RuleEvent);
    _ = @sizeOf(PluginEvent);
}
