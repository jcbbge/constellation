//! core/event.zig
//! The atomic unit of the telemetry spine.
//!
//! Every primitive invocation emits Event values. The spine stores Event values
//! and remains intentionally ignorant of per-kind semantics.
//!
//! Ownership contract (global):
//! - All `[]const u8` strings are arena-owned (session lifetime).
//! - No individual string frees.
//! - All slice fields (`[]const T`) are caller-owned.

const std = @import("std");

/// Spine-level failures for emit/query lifecycle. Explicit set: never anyerror.
pub const SpineError = error{
    RingBufferFull,
    InvalidParent,
    InvalidTimestamp,
    SessionNotStarted,
};

/// Event-level failures for validation/building. Explicit set: never anyerror.
pub const EventError = error{
    InvalidPhase,
    MissingErrorContext,
    InvalidDuration,
    InvalidSessionElapsed,
    InvalidDecision,
};

// ---------------------------------------------------------------------------
// Phase
// ---------------------------------------------------------------------------

/// Observable primitive lifecycle phases.
pub const Phase = enum {
    discovered,
    invoked,
    tick,
    supernova,
    completed,
    errored,
    forgotten,
};

/// Tick-phase qualifier. Distinguishes "what kind of alive" signal.
pub const ProgressKind = enum {
    heartbeat,
    streaming,
    waiting_io,
    waiting_net,
    computing,
};

/// Hook-stage state machine stages (arc traversal context).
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
// Envelope
// ---------------------------------------------------------------------------

/// Common temporal and relational envelope for every event kind.
/// Strings are arena-owned and valid for the session lifetime.
pub const Envelope = struct {
    id: u64,
    parent_id: ?u64,
    phase: Phase,
    ts: u64,
    duration_ns: u64,
    session_elapsed_ns: u64,
    name: []const u8,
};

// ---------------------------------------------------------------------------
// Error richness (AI-first)
// ---------------------------------------------------------------------------

/// Normalized failure taxonomy for event payloads.
pub const ErrorKind = enum {
    exit_failure,
    gate_denied,
    arc_failed,
    tool_failed,
    mcp_failed,
    provider_failed,
    spawn_failed,
    out_of_memory,
    permission_denied,
    timeout,
    unknown,
};

/// Recovery intents derived from an error context.
/// Caller owns any enclosing slice (`[]const RecoveryAction`).
pub const RecoveryAction = union(enum) {
    retry_arc: void,
    retry_segment: void,
    fallback_provider: void,
    skip_segment: void,
    escalate_to_concierge: void,
    abort: void,
};

/// Rich machine+human readable error payload.
/// Ownership:
/// - `message`, `failed_input`, `stderr`, `source_location`: arena-owned strings.
/// - `invariants_violated`: caller-owned slice; each string arena-owned.
/// - `recovery`: caller-owned slice.
pub const ErrorContext = struct {
    kind: ErrorKind,
    message: []const u8,
    failed_input: ?[]const u8,
    stderr: ?[]const u8,
    source_location: ?[]const u8,
    retryable: bool,
    invariants_violated: []const []const u8,
    recovery: []const RecoveryAction,
};

/// Session-level behavior inferred from telemetry history.
pub const BehavioralSignature = enum {
    normal,
    flow,
    frustration,
    contemplation,
    mastery,
};

/// Decision taxonomy emitted by the error metabolism stage.
pub const DecisionKind = enum {
    retry,
    abort,
    fallback,
    escalate_to_concierge,
    spawn_subagent,
    route_change,
};

/// Proposed next actions for downstream execution.
/// Ownership: contained strings are arena-owned; caller owns enclosing slice.
pub const ProposedAction = union(enum) {
    retry_arc: void,
    fallback_provider: void,
    skip_segment: void,
    escalate_to_concierge: struct { reason: []const u8 },
    spawn_subagent: struct { role: []const u8 },
    alert: struct { message: []const u8 },
};

// ---------------------------------------------------------------------------
// Per-kind event structs
// ---------------------------------------------------------------------------

/// Arc traversal telemetry.
/// Ownership: `next_state` and nested string fields are arena-owned.
/// `error_context` points to arena-owned string data + caller-owned slices.
// visual_contract: {
//   amplitude: segment_index / max(segment_count, 1),
//   color_phase: phase,
//   mass: input_bytes + output_bytes,
//   velocity: 1.0 / max(duration_ns, 1),
//   orbital_distance: parent_id
// }
pub const ArcEvent = struct {
    envelope: Envelope,
    stage: Stage,
    segment_index: u8,
    segment_count: u8,
    input_bytes: u64,
    output_bytes: u64,
    exit_code: u8,
    next_state: ?[]const u8,
    error_context: ?ErrorContext,
    behavioral_signature: BehavioralSignature,
    progress_kind: ?ProgressKind,
};

/// Tool invocation telemetry.
/// Ownership: `tool_name` is arena-owned.
/// `error_context` follows ErrorContext ownership contract.
// visual_contract: {
//   amplitude: output_bytes / max(input_bytes, 1),
//   color_phase: phase,
//   mass: input_bytes + output_bytes,
//   velocity: 1.0 / max(duration_ns, 1),
//   orbital_distance: parent_id
// }
pub const ToolEvent = struct {
    envelope: Envelope,
    tool_name: []const u8,
    input_bytes: u64,
    output_bytes: u64,
    exit_code: u8,
    error_context: ?ErrorContext,
    progress_kind: ?ProgressKind,
};

/// MCP server call telemetry.
/// Ownership: `server_name` and `method` are arena-owned.
/// `error_context` follows ErrorContext ownership contract.
// visual_contract: {
//   amplitude: tokens_out + tokens_in,
//   color_phase: phase,
//   mass: latency_ms,
//   velocity: 1.0 / max(duration_ns, 1),
//   orbital_distance: parent_id
// }
pub const McpEvent = struct {
    envelope: Envelope,
    server_name: []const u8,
    method: []const u8,
    latency_ms: u32,
    tokens_in: u32,
    tokens_out: u32,
    error_context: ?ErrorContext,
};

/// Provider call telemetry.
/// Ownership: `provider_name`, `model`, `stop_reason` are arena-owned.
/// `error_context` follows ErrorContext ownership contract.
// visual_contract: {
//   amplitude: stream_chunks,
//   color_phase: phase,
//   mass: prompt_tokens + completion_tokens,
//   velocity: 1.0 / max(ttfb_ms, 1),
//   orbital_distance: parent_id
// }
pub const ProviderEvent = struct {
    envelope: Envelope,
    provider_name: []const u8,
    model: []const u8,
    prompt_tokens: u32,
    completion_tokens: u32,
    stream_chunks: u32,
    ttfb_ms: u32,
    stop_reason: []const u8,
    error_context: ?ErrorContext,
};

/// Skill load telemetry.
/// Ownership: `skill_name`, `injection_target` are arena-owned.
/// `error_context` follows ErrorContext ownership contract.
// visual_contract: {
//   amplitude: content_bytes,
//   color_phase: phase,
//   mass: content_bytes,
//   velocity: 1.0 / max(duration_ns, 1),
//   orbital_distance: parent_id
// }
pub const SkillEvent = struct {
    envelope: Envelope,
    skill_name: []const u8,
    content_bytes: u64,
    injection_target: []const u8,
    error_context: ?ErrorContext,
};

/// Star lifecycle telemetry.
/// Ownership: `star_id`, `role`, `model` are arena-owned.
/// `error_context` follows ErrorContext ownership contract.
// visual_contract: {
//   amplitude: cycle_count,
//   color_phase: phase,
//   mass: cycle_count,
//   velocity: 1.0 / max(duration_ns, 1),
//   orbital_distance: depth
// }
pub const StarEvent = struct {
    envelope: Envelope,
    star_id: []const u8,
    role: []const u8,
    model: []const u8,
    cycle_count: u32,
    depth: u8,
    error_context: ?ErrorContext,
};

/// Command invocation telemetry.
/// Ownership: `command_name` is arena-owned.
/// `error_context` follows ErrorContext ownership contract.
// visual_contract: {
//   amplitude: output_bytes,
//   color_phase: phase,
//   mass: output_bytes,
//   velocity: 1.0 / max(duration_ns, 1),
//   orbital_distance: parent_id
// }
pub const CommandEvent = struct {
    envelope: Envelope,
    command_name: []const u8,
    output_bytes: u64,
    exit_code: u8,
    error_context: ?ErrorContext,
};

/// Rule load telemetry.
/// Ownership: `rule_name` and `matched_path` are arena-owned.
/// `error_context` follows ErrorContext ownership contract.
// visual_contract: {
//   amplitude: content_bytes,
//   color_phase: phase,
//   mass: content_bytes,
//   velocity: 1.0 / max(duration_ns, 1),
//   orbital_distance: parent_id
// }
pub const RuleEvent = struct {
    envelope: Envelope,
    rule_name: []const u8,
    matched_path: []const u8,
    content_bytes: u64,
    error_context: ?ErrorContext,
};

/// Plugin lifecycle telemetry.
/// Ownership: `plugin_name` and `trigger_event` are arena-owned.
/// `error_context` follows ErrorContext ownership contract.
// visual_contract: {
//   amplitude: payload_bytes,
//   color_phase: phase,
//   mass: payload_bytes,
//   velocity: 1.0 / max(duration_ns, 1),
//   orbital_distance: parent_id
// }
pub const PluginEvent = struct {
    envelope: Envelope,
    plugin_name: []const u8,
    trigger_event: []const u8,
    payload_bytes: u64,
    error_context: ?ErrorContext,
};

/// Error-metabolism decision telemetry.
/// Ownership:
/// - `agent_id`, `rationale`: arena-owned strings.
/// - `proposed_actions`: caller-owned slice; embedded strings arena-owned.
// visual_contract: {
//   amplitude: error_history_count,
//   color_phase: phase,
//   mass: proposed_actions.len,
//   velocity: 1.0 / max(duration_ns, 1),
//   orbital_distance: parent_id
// }
pub const DecisionEvent = struct {
    envelope: Envelope,
    agent_id: []const u8,
    decision_kind: DecisionKind,
    rationale: []const u8,
    failed_event_id: ?u64,
    proposed_actions: []const ProposedAction,
    error_history_count: u32,
};

/// Session lifecycle telemetry — the organism taking its first breath.
/// boot: emitted before accretion begins. shutdown: emitted after loop exits.
/// These are first-class spine events, not log lines.
// visual_contract: {
//   amplitude: 1.0 (full — the organism exists),
//   color_phase: phase,
//   mass: primitive_count (boot) / total_events (shutdown),
//   velocity: 0 (instantaneous),
//   orbital_distance: 0 (the center)
// }
pub const SessionEvent = struct {
    envelope: Envelope,
    session_id: []const u8,
    /// Number of primitives discovered (meaningful on shutdown; 0 on boot).
    primitive_count: u32,
    /// Total spine events emitted this session (meaningful on shutdown; 0 on boot).
    total_events: u32,
    /// Loop result string: "completed", "max_turns_exceeded", "hook_error" (shutdown only).
    result: []const u8,
};

// ---------------------------------------------------------------------------
// Event tagged union
// ---------------------------------------------------------------------------
/// Single telemetry sample. Active tag identifies primitive kind.
pub const Event = union(enum) {
    arc: ArcEvent,
    tool: ToolEvent,
    mcp: McpEvent,
    provider: ProviderEvent,
    skill: SkillEvent,
    star: StarEvent,
    command: CommandEvent,
    rule: RuleEvent,
    plugin: PluginEvent,
    decision: DecisionEvent,
    session: SessionEvent,

    /// Returns the event envelope containing identity, phase, and timing fields.
    pub fn envelope(self: Event) Envelope {
        return switch (self) {
            .session => |e| e.envelope,
            inline else => |e| e.envelope,
        };
    }

    /// Returns the globally unique monotonic event id.
    pub fn id(self: Event) u64 {
        return switch (self) {
            .session => |e| e.envelope.id,
            inline else => |e| e.envelope.id,
        };
    }

    /// Returns the current lifecycle phase of this event.
    pub fn phase(self: Event) Phase {
        return switch (self) {
            .session => |e| e.envelope.phase,
            inline else => |e| e.envelope.phase,
        };
    }

    /// Returns the CLOCK_MONOTONIC nanosecond timestamp of this event.
    pub fn ts(self: Event) u64 {
        return switch (self) {
            .session => |e| e.envelope.ts,
            inline else => |e| e.envelope.ts,
        };
    }

    /// Returns the name of the primitive that emitted this event.
    pub fn name(self: Event) []const u8 {
        return switch (self) {
            .session => |e| e.envelope.name,
            inline else => |e| e.envelope.name,
        };
    }

    /// Returns the execution duration in nanoseconds. Zero if the event is still in-flight.
    pub fn duration_ns(self: Event) u64 {
        return switch (self) {
            .session => |e| e.envelope.duration_ns,
            inline else => |e| e.envelope.duration_ns,
        };
    }
};
// ---------------------------------------------------------------------------
// Tests
// ---------------------------------------------------------------------------
test "Event: arc variant round-trips through envelope()" {
    const e = Event{ .arc = .{
        .envelope = .{
            .id = 1,
            .parent_id = null,
            .phase = .invoked,
            .ts = 1000,
            .duration_ns = 0,
            .session_elapsed_ns = 1000,
            .name = "10-assemble",
        },
        .stage = .assemble,
        .segment_index = 0,
        .segment_count = 3,
        .input_bytes = 42,
        .output_bytes = 0,
        .exit_code = 0,
        .next_state = null,
        .error_context = null,
        .behavioral_signature = .normal,
        .progress_kind = null,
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
            .session_elapsed_ns = 2000,
            .name = "bash",
        },
        .tool_name = "bash",
        .input_bytes = 64,
        .output_bytes = 128,
        .exit_code = 0,
        .error_context = null,
        .progress_kind = null,
    } };

    try std.testing.expectEqual(@as(?u64, 1), e.envelope().parent_id);
    try std.testing.expectEqual(@as(u64, 1000), e.duration_ns());
}

test "Event: decision variant includes proposed actions" {
    const actions = [_]ProposedAction{ .{ .retry_arc = {} } };

    const e = Event{ .decision = .{
        .envelope = .{
            .id = 3,
            .parent_id = @as(?u64, 2),
            .phase = .completed,
            .ts = 3000,
            .duration_ns = 100,
            .session_elapsed_ns = 3000,
            .name = "decision-error-stage",
        },
        .agent_id = "concierge",
        .decision_kind = .retry,
        .rationale = "retryable first failure",
        .failed_event_id = 2,
        .proposed_actions = actions[0..],
        .error_history_count = 1,
    } };

    try std.testing.expectEqual(@as(u32, 1), e.decision.error_history_count);
    try std.testing.expectEqual(DecisionKind.retry, e.decision.decision_kind);
}

test "Event: all variants compile (size check)" {
    _ = @sizeOf(Event);
    _ = @sizeOf(Envelope);
    _ = @sizeOf(ArcEvent);
    _ = @sizeOf(ToolEvent);
    _ = @sizeOf(McpEvent);
    _ = @sizeOf(ProviderEvent);
    _ = @sizeOf(SkillEvent);
    _ = @sizeOf(StarEvent);
    _ = @sizeOf(CommandEvent);
    _ = @sizeOf(RuleEvent);
    _ = @sizeOf(PluginEvent);
    _ = @sizeOf(DecisionEvent);
    _ = @sizeOf(SessionEvent);
}

test "Event: session boot and shutdown variants" {
    const boot = Event{ .session = .{
        .envelope = .{
            .id = 0,
            .parent_id = null,
            .phase = .invoked,
            .ts = 1000,
            .duration_ns = 0,
            .session_elapsed_ns = 0,
            .name = "dev-boot",
        },
        .session_id = "dev-boot",
        .primitive_count = 0,
        .total_events = 0,
        .result = "",
    } };
    try std.testing.expectEqual(Phase.invoked, boot.phase());
    try std.testing.expectEqualStrings("dev-boot", boot.name());
}