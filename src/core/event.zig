//! core/event.zig
//! The atomic unit of the telemetry spine.
//! Every state transition, every primitive invocation, every hook fire
//! emits one of these. Nothing downstream knows about internals — only events.

/// What kind of primitive fired.
pub const PrimitiveKind = enum {
    hook,
    tool,
    skill,
    command,
    subagent,
    rule,
    mcp,
    plugin,
};

/// The four observable moments of any primitive's lifecycle.
pub const Phase = enum {
    discovered,
    invoked,
    completed,
    errored,
};

/// The state machine stages — direct port of harness hook stages.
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

/// A single telemetry event. This is all the spine ever sees.
/// Strings are slices into the session arena — owned there, not here.
pub const Event = struct {
    kind: PrimitiveKind,
    phase: Phase,
    stage: Stage,
    /// Name of the primitive: "bash", "kotadb.search", "anima", etc.
    /// Points into session arena. Do not free individually.
    name: []const u8,
    /// Nanosecond timestamps from posix CLOCK_MONOTONIC.
    /// FLAG: 0.16-dev moved high-level time to std.Io.Clock (requires Io context).
    /// Using posix direct call here to stay Io-context-free in the spine.
    /// Revisit when kotadb is back and we can verify std.posix.clock_gettime signature.
    ts_start: u64,
    ts_end: u64,

    /// Duration in nanoseconds. Zero if event is still open (ts_end not set).
    pub fn duration_ns(self: Event) u64 {
        if (self.ts_end == 0) return 0;
        return self.ts_end - self.ts_start;
    }
};
