//! core/loop.zig
//! The state machine. Pure state follower — direct port of harness agent_loop.
//!
//! Harness (bash):
//!   state = "start"
//!   while state != "":
//!     result = call(state, context)
//!     state  = result.next_state
//!     context = result (minus next_state)
//!
//! Zig port:
//!   Same logic. JSON context passes between stages via allocated strings.
//!   Every stage transition emits an Event to the spine.
//!   Hook dispatch calls external executables (decision 1: external hooks).
//!
//! The loop does not know what hooks do. It knows states and transitions.

const std = @import("std");
const log = std.log.scoped(.loop);
const Session = @import("session.zig").Session;
const Spine = @import("spine.zig").Spine;
const spine_mod = @import("spine.zig");
const event_mod = @import("event.zig");
const Event = event_mod.Event;
const Envelope = event_mod.Envelope;
const HookEvent = event_mod.HookEvent;
const Stage = event_mod.Stage;
const Phase = event_mod.Phase;

pub const LoopConfig = struct {
    max_turns: usize = 100,
    /// Colon-separated source directories, mirrors HARNESS_SOURCES.
    /// FLAG: May change to [][]const u8 after source discovery design is finalized.
    sources: []const u8 = "",
};

pub const LoopResult = enum {
    completed,
    max_turns_exceeded,
    hook_error,
};

/// Run the agent loop for a session.
/// - session: provides the arena allocator for all string allocations
/// - spine:   receives all telemetry events
/// - config:  loop parameters
/// - initial_context: the starting JSON context (typically "{}")
pub fn run(
    session: *Session,
    spine: *Spine,
    config: LoopConfig,
    initial_context: []const u8,
) LoopResult {
    _ = config.sources; // FLAG: used in hook dispatch — not yet implemented

    var current_stage: ?Stage = .start;
    // Context is JSON string. Allocated into session arena each transition.
    var context: []const u8 = initial_context;
    var iterations: usize = 0;

    log.info("loop start: max_turns={d}", .{config.max_turns});

    while (current_stage) |stage| {
        // Safety: prevent infinite loops
        if (iterations > config.max_turns * 3) {
            emitHookEvent(spine, session, .errored, stage, "loop");
            return .max_turns_exceeded;
        }
        iterations += 1;

        // Emit: stage invoked
        const ts_start = spine_mod.timestamp();
        log.debug("stage={s} iter={d}", .{ stageName(stage), iterations });
        emitHookEvent(spine, session, .invoked, stage, stageName(stage));

        // Dispatch the hook pipeline for this stage.
        // Returns next_state and new context JSON.
        const dispatch_result = dispatchStage(session, stage, context) catch {
            log.err("dispatch failed: stage={s}", .{stageName(stage)});
            emitHookEvent(spine, session, .errored, stage, stageName(stage));
            // Mirror harness: on error, transition to .error stage.
            // If already in error stage, stop.
            if (stage == .@"error") break;
            current_stage = .@"error";
            continue;
        };

        // Emit: stage completed with duration
        const ts_end = spine_mod.timestamp();
        const name_copy = session.allocator().dupe(u8, stageName(stage)) catch "";
        spine.emit(.{ .hook = .{
            .envelope = .{
                .id = spine.count,
                .parent_id = null,
                .phase = .completed,
                .ts = ts_end,
                .duration_ns = ts_end - ts_start,
                .name = name_copy,
            },
            .stage = stage,
            .pipeline_index = 0,
            .pipeline_total = 0,
            .input_bytes = @as(u64, context.len),
            .output_bytes = @as(u64, dispatch_result.context.len),
            .next_state = null,
        } });

        context = dispatch_result.context;
        current_stage = dispatch_result.next_stage;
        if (dispatch_result.next_stage) |next| {
            log.debug("transition: {s} → {s}", .{ stageName(stage), stageName(next) });
        } else {
            log.debug("transition: {s} → (stop)", .{stageName(stage)});
        }
    }

    log.info("loop complete: {d} iterations, {d} spine events", .{ iterations, spine.count });
    return .completed;
}

// --- Internal ---

const DispatchResult = struct {
    next_stage: ?Stage,
    context: []const u8,
};

/// Dispatch all hooks for a stage as a pipeline.
/// Each hook's stdout is the next hook's stdin.
/// Returns the final context JSON and the next stage.
///
/// FLAG: Hook discovery (finding executables in hooks.d/<stage>/) is not yet
/// implemented. Currently returns a pass-through with no next_state,
/// which will stop the loop. This is intentional — the skeleton compiles
/// and runs before hook wiring is added.
fn dispatchStage(
    session: *Session,
    stage: Stage,
    context: []const u8,
) error{OutOfMemory}!DispatchResult {
    // TODO: walk HARNESS_SOURCES for hooks.d/<stage>/* executables
    // TODO: run them as a pipeline, feeding stdout → stdin
    // TODO: parse next_state from final JSON output

    // Placeholder: pass context through, no next state (loop stops).
    // This keeps the skeleton functional end-to-end.
    const context_copy = try session.allocator().dupe(u8, context);
    _ = stage;
    return DispatchResult{
        .next_stage = null,
        .context = context_copy,
    };
}

/// Emit a hook event with no timing. Used for error signals and simple stage notifications.
fn emitHookEvent(
    sp: *Spine,
    session: *Session,
    phase: Phase,
    stage: Stage,
    name_str: []const u8,
) void {
    const name_copy = session.allocator().dupe(u8, name_str) catch "";
    sp.emit(.{ .hook = .{
        .envelope = .{
            .id = sp.count,
            .parent_id = null,
            .phase = phase,
            .ts = spine_mod.timestamp(),
            .duration_ns = 0,
            .name = name_copy,
        },
        .stage = stage,
        .pipeline_index = 0,
        .pipeline_total = 0,
        .input_bytes = 0,
        .output_bytes = 0,
        .next_state = null,
    } });
}

/// String name for a stage — used in event emission.
fn stageName(stage: Stage) []const u8 {
    return switch (stage) {
        .start => "start",
        .assemble => "assemble",
        .resolve => "resolve",
        .send => "send",
        .receive => "receive",
        .tool_exec => "tool_exec",
        .tool_done => "tool_done",
        .@"error" => "error",
        .done => "done",
        .sources => "sources",
    };
}
