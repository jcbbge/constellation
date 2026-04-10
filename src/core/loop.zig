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
//!   Arc dispatch runs segment executables as a stdin→stdout pipeline.
//!
//! --- GATE STUB ---
//! The Gate is the permissioning layer for arc dispatch. It intercepts
//! traverseArc() before executing any segments and requires authorization.
//!
//! When implemented, the Gate will:
//!   1. Check policy for (arc kind, stage, or global)
//!   2. If policy requires prompt: emit a `discovered` event to the spine
//!      with a recognizable name (e.g. "gate:awaiting-auth:assemble")
//!      and block until the user responds
//!   3. Emit the response as a `completed` (allowed) or `errored` (denied) event
//!   4. Concierge narrates both events in game/aerospace language
//!
//! Policy levels (future):
//!   .allow         — proceed silently (current default for all arcs)
//!   .prompt_once   — ask once per session, cache the answer
//!   .prompt_always — ask on every invocation
//!   .deny          — never execute, emit errored event
//!
//! FLAG: Gate.check() is stubbed to always return .allow. Replace the stub
//! in checkGate() below when the permissioning layer is designed.
//! The spine event shape for gate prompts is TBD — design it with the Concierge.

const std = @import("std");
const log = std.log.scoped(.loop);
const Session = @import("session.zig").Session;
const Spine = @import("spine.zig").Spine;
const spine_mod = @import("spine.zig");
const event_mod = @import("event.zig");
const Stage = event_mod.Stage;
const Phase = event_mod.Phase;
const ProgressKind = event_mod.ProgressKind;
const ErrorContext = event_mod.ErrorContext;
const ErrorKind = event_mod.ErrorKind;
const RecoveryAction = event_mod.RecoveryAction;
const BehavioralSignature = event_mod.BehavioralSignature;
const DecisionKind = event_mod.DecisionKind;
const ProposedAction = event_mod.ProposedAction;

// Buffer sizes for process I/O. Bounded to prevent runaway memory use.
// Segment stdout is read into an arena-allocated slice (unbounded by design — output is the payload).
// Stderr is capped: we only need enough to diagnose a failure, not replay it.
const SEGMENT_STDERR_CAP: usize = 4096;
const SEGMENT_IO_BUF: usize = 4096;

pub const LoopConfig = struct {
    max_turns: usize = 100,
    /// Colon-separated source directories, mirrors HARNESS_SOURCES.
    /// Arc segment discovery uses HARNESS_SOURCES env var directly in accrete().
    /// This field is reserved for per-run overrides if needed.
    sources: []const u8 = "",
};

pub const LoopResult = enum {
    completed,
    max_turns_exceeded,
    hook_error,
};

const LoopState = struct {
    current_stage: ?Stage,
    context: []const u8,
    iterations: usize,
    session_start_ts: u64,
    last_error_context: ?ErrorContext,
    last_failed_event_id: ?u64,
};
/// Run the agent loop for a session.
/// - session: provides the arena allocator and Io for all string allocations and process ops
/// - spine:   receives all telemetry events
/// - config:  loop parameters
/// - initial_context: the starting JSON context (typically "{}")
pub fn run(
    session: *Session,
    spine: *Spine,
    config: LoopConfig,
    initial_context: []const u8,
) LoopResult {
    _ = config.sources;

    var state = LoopState{
        .current_stage = .start,
        .context = initial_context,
        .iterations = 0,
        .session_start_ts = session.start_ts,
        .last_error_context = null,
        .last_failed_event_id = null,
    };
    log.info("loop start: max_turns={d}", .{config.max_turns});

    while (state.current_stage) |stage| {
        if (state.iterations > config.max_turns * 3) {
            const max_turns_ctx = makeErrorContext(
                session.allocator(),
                .arc_failed,
                "max_turns_exceeded",
                null,
                null,
                false,
                &[_]RecoveryAction{ .{ .abort = {} } },
            ) catch null;
            _ = emitArc(
                spine,
                session,
                state.session_start_ts,
                .errored,
                stage,
                "loop",
                null,
                0,
                0,
                0,
                1,
                null,
                max_turns_ctx,
                null,
                .normal,
            );
            return .max_turns_exceeded;
        }
        state.iterations += 1;
        const ts_start = spine_mod.timestamp();
        log.debug("arc={s} iter={d}", .{ stageName(stage), state.iterations });

        // --- GATE CHECK ---
        const gate_decision = checkGate(stage);
        switch (gate_decision) {
            .allow => {},
            .deny => {
                log.warn("gate: denied arc={s}", .{stageName(stage)});
                const gate_ctx = makeErrorContext(
                    session.allocator(),
                    .gate_denied,
                    "gate denied",
                    null,
                    null,
                    false,
                    &[_]RecoveryAction{ .{ .escalate_to_concierge = {} } },
                ) catch null;
                state.last_error_context = gate_ctx;
                const failed_event_id = emitArc(
                    spine,
                    session,
                    state.session_start_ts,
                    .errored,
                    stage,
                    stageName(stage),
                    null,
                    0,
                    0,
                    0,
                    1,
                    null,
                    gate_ctx,
                    null,
                    .normal,
                );
                state.last_failed_event_id = failed_event_id;
                return .hook_error;
            },
        }
        const arc_invoked_id = emitArc(
            spine,
            session,
            state.session_start_ts,
            .invoked,
            stage,
            stageName(stage),
            null,
            0,
            @as(u64, state.context.len),
            0,
            0,
            null,
            if (stage == .@"error") state.last_error_context else null,
            null,
            .normal,
        );

        if (stage == .@"error") {
            const recent_errors = spine.errorCount(10);
            const decision = decideErrorStage(session.allocator(), recent_errors, state.last_error_context) catch {
                log.err("error-stage decision allocation failed", .{});
                return .hook_error;
            };

            _ = emitDecision(
                spine,
                session,
                state.session_start_ts,
                arc_invoked_id,
                "error_stage",
                decision.decision_kind,
                decision.rationale,
                state.last_failed_event_id,
                decision.proposed_actions,
                recent_errors,
            );

            const next_stage: ?Stage = switch (decision.decision_kind) {
                .retry => .start,
                .escalate_to_concierge => .done,
                .abort => .done,
                else => .done,
            };

            if (decision.decision_kind == .escalate_to_concierge) {
                log.warn("error-stage escalation: failed_event_id={?d}", .{state.last_failed_event_id});
            }

            const ts_end_error = spine_mod.timestamp();
            const next_state_copy_error: ?[]const u8 = if (next_stage) |ns|
                session.allocator().dupe(u8, stageName(ns)) catch null
            else
                null;
            const arc_signature = spine.narrative();

            _ = emitArc(
                spine,
                session,
                state.session_start_ts,
                .completed,
                stage,
                stageName(stage),
                null,
                ts_end_error - ts_start,
                @as(u64, state.context.len),
                @as(u64, state.context.len),
                0,
                next_state_copy_error,
                state.last_error_context,
                null,
                arc_signature,
            );

            state.current_stage = next_stage;
            continue;
        }

        // Organism heartbeat while arc is assembling work.
        if (stage == .assemble) {
            _ = emitArc(
                spine,
                session,
                state.session_start_ts,
                .tick,
                stage,
                stageName(stage),
                arc_invoked_id,
                0,
                0,
                0,
                0,
                null,
                null,
                .heartbeat,
                .normal,
            );
        }

        const dispatch_result = traverseArc(
            session,
            spine,
            stage,
            state.context,
            state.session_start_ts,
            arc_invoked_id,
        ) catch {
            log.err("arc traversal failed: stage={s}", .{stageName(stage)});
            const arc_ctx = makeErrorContext(
                session.allocator(),
                .arc_failed,
                "arc traversal failed",
                null,
                null,
                false,
                &[_]RecoveryAction{ .{ .escalate_to_concierge = {} } },
            ) catch null;
            state.last_error_context = arc_ctx;
            const failed_event_id = emitArc(
                spine,
                session,
                state.session_start_ts,
                .errored,
                stage,
                stageName(stage),
                null,
                0,
                @as(u64, state.context.len),
                0,
                1,
                null,
                arc_ctx,
                null,
                .normal,
            );
            state.last_failed_event_id = failed_event_id;
            if (stage == .@"error") break;
            state.current_stage = .@"error";
            continue;
        };

        if (dispatch_result.error_context) |ctx| {
            state.last_error_context = ctx;
            const failed_event_id = emitArc(
                spine,
                session,
                state.session_start_ts,
                .errored,
                stage,
                stageName(stage),
                null,
                spine_mod.timestamp() - ts_start,
                @as(u64, state.context.len),
                @as(u64, dispatch_result.context.len),
                1,
                null,
                ctx,
                null,
                .normal,
            );
            state.last_failed_event_id = failed_event_id;
            if (stage == .@"error") break;
            state.current_stage = .@"error";
            state.context = dispatch_result.context;
            continue;
        }

        const ts_end = spine_mod.timestamp();
        const next_state_copy: ?[]const u8 = if (dispatch_result.next_stage) |ns|
            session.allocator().dupe(u8, stageName(ns)) catch null
        else
            null;
        const arc_signature = spine.narrative();

        _ = emitArc(
            spine,
            session,
            state.session_start_ts,
            .completed,
            stage,
            stageName(stage),
            null,
            ts_end - ts_start,
            @as(u64, state.context.len),
            @as(u64, dispatch_result.context.len),
            0,
            next_state_copy,
            null,
            null,
            arc_signature,
        );

        state.context = dispatch_result.context;
        state.current_stage = dispatch_result.next_stage;
        if (dispatch_result.next_stage) |next| {
            log.debug("arc={s} → {s}", .{ stageName(stage), stageName(next) });
        } else {
            log.debug("arc={s} → gate closed", .{stageName(stage)});
        }
    }

    log.info("loop complete: {d} iterations, {d} spine events", .{ state.iterations, spine.count });
    return .completed;
}

// ---------------------------------------------------------------------------
// Gate stub
// ---------------------------------------------------------------------------

const GateDecision = enum { allow, deny };

/// Consult the Gate policy for an arc before dispatch.
/// FLAG: Always returns .allow. Real Gate implementation pending.
fn checkGate(stage: Stage) GateDecision {
    _ = stage;
    return .allow;
}

// ---------------------------------------------------------------------------
// Arc traversal — real segment pipeline
// ---------------------------------------------------------------------------

const TraversalResult = struct {
    next_stage: ?Stage,
    context: []const u8,
    segment_count: u8,
    error_context: ?ErrorContext,
};

const LoopError = error{OutOfMemory};
const DiscoverError = Allocator.Error;
const SegmentRunError = error{
    SpawnFailed,
    StdinWriteFailed,
    StdoutReadFailed,
    WaitFailed,
    StderrReadFailed,
} || Allocator.Error;

fn traverseArc(
    session: *Session,
    spine: *Spine,
    stage: Stage,
    context: []const u8,
    session_start_ts: u64,
    parent_arc_id: u64,
) LoopError!TraversalResult {
    const alloc = session.allocator();
    const io = session.io;

    const segments = discoverSegments(session, stage) catch |err| {
        log.err("traverseArc: segment discovery failed stage={s} err={s}", .{ stageName(stage), @errorName(err) });
        const ctx = try alloc.dupe(u8, context);
        return TraversalResult{ .next_stage = null, .context = ctx, .segment_count = 0, .error_context = null };
    };

    if (segments.len == 0) {
        log.debug("traverseArc: no segments for stage={s} — gate closed", .{stageName(stage)});
        const ctx = try alloc.dupe(u8, context);
        return TraversalResult{ .next_stage = null, .context = ctx, .segment_count = 0, .error_context = null };
    }

    log.debug("traverseArc: stage={s} segments={d}", .{ stageName(stage), segments.len });

    var current_input: []const u8 = context;
    for (segments, 0..) |seg_path, idx| {
        const seg_ts = spine_mod.timestamp();
        const seg_name = std.fs.path.basename(seg_path);
        const seg_idx: u8 = @intCast(@min(idx, 255));
        const seg_count: u8 = @intCast(segments.len);

        _ = emitSegment(
            spine,
            session,
            session_start_ts,
            parent_arc_id,
            stage,
            seg_name,
            .invoked,
            seg_idx,
            seg_count,
            @as(u64, current_input.len),
            0,
            0,
            0,
            null,
            null,
            null,
        );

        _ = emitSegment(
            spine,
            session,
            session_start_ts,
            parent_arc_id,
            stage,
            seg_name,
            .tick,
            seg_idx,
            seg_count,
            @as(u64, current_input.len),
            0,
            0,
            0,
            null,
            null,
            .waiting_io,
        );

        const result = runSegment(io, alloc, seg_path, current_input) catch |err| {
            log.err("traverseArc: segment spawn/io failed path={s} err={s}", .{ seg_path, @errorName(err) });
            const seg_dur_err = spine_mod.timestamp() - seg_ts;

            const failed_input = alloc.dupe(u8, current_input) catch return error.OutOfMemory;
            const msg = alloc.dupe(u8, @errorName(err)) catch return error.OutOfMemory;
            const err_ctx = makeErrorContext(
                alloc,
                .spawn_failed,
                msg,
                failed_input,
                null,
                true,
                &[_]RecoveryAction{ .{ .retry_segment = {} } },
            ) catch return error.OutOfMemory;

            _ = emitSegment(
                spine,
                session,
                session_start_ts,
                parent_arc_id,
                stage,
                seg_name,
                .errored,
                seg_idx,
                seg_count,
                @as(u64, current_input.len),
                0,
                1,
                seg_dur_err,
                null,
                err_ctx,
                null,
            );

            const ctx_copy = alloc.dupe(u8, current_input) catch return error.OutOfMemory;
            return TraversalResult{
                .next_stage = null,
                .context = ctx_copy,
                .segment_count = seg_count,
                .error_context = err_ctx,
            };
        };

        const seg_dur = spine_mod.timestamp() - seg_ts;
        log.debug("traverseArc: segment done path={s} exit={d} in={d}B out={d}B dur={d}ns", .{ seg_path, result.exit_code, current_input.len, result.output.len, seg_dur });

        _ = emitSegment(
            spine,
            session,
            session_start_ts,
            parent_arc_id,
            stage,
            seg_name,
            .tick,
            seg_idx,
            seg_count,
            @as(u64, current_input.len),
            @as(u64, result.output.len),
            result.exit_code,
            0,
            null,
            null,
            .streaming,
        );

        if (result.exit_code != 0) {
            const failed_input = alloc.dupe(u8, current_input) catch return error.OutOfMemory;
            const stderr_slice: ?[]const u8 = if (result.stderr_len > 0)
                alloc.dupe(u8, result.stderr_buf[0..result.stderr_len]) catch return error.OutOfMemory
            else
                null;

            const message = if (stderr_slice) |stderr_text| stderr_text else alloc.dupe(u8, "exit_failure") catch return error.OutOfMemory;
            const err_ctx = makeErrorContext(
                alloc,
                .exit_failure,
                message,
                failed_input,
                stderr_slice,
                true,
                &[_]RecoveryAction{ .{ .retry_segment = {} } },
            ) catch return error.OutOfMemory;

            _ = emitSegment(
                spine,
                session,
                session_start_ts,
                parent_arc_id,
                stage,
                seg_name,
                .errored,
                seg_idx,
                seg_count,
                @as(u64, current_input.len),
                @as(u64, result.output.len),
                result.exit_code,
                seg_dur,
                null,
                err_ctx,
                null,
            );

            const ctx_copy = alloc.dupe(u8, current_input) catch return error.OutOfMemory;
            return TraversalResult{
                .next_stage = null,
                .context = ctx_copy,
                .segment_count = seg_count,
                .error_context = err_ctx,
            };
        }

        const is_last = (idx == segments.len - 1);
        const next_state_str: ?[]const u8 = if (is_last) extractNextState(result.output) else null;

        _ = emitSegment(
            spine,
            session,
            session_start_ts,
            parent_arc_id,
            stage,
            seg_name,
            .completed,
            seg_idx,
            seg_count,
            @as(u64, current_input.len),
            @as(u64, result.output.len),
            result.exit_code,
            seg_dur,
            next_state_str,
            null,
            null,
        );

        current_input = result.output;
    }

    const next_state_str = extractNextState(current_input);
    const next_stage: ?Stage = if (next_state_str) |ns| parseStageFromNextState(ns) else null;

    return TraversalResult{
        .next_stage = next_stage,
        .context = current_input,
        .segment_count = @intCast(segments.len),
        .error_context = null,
    };
}

// ---------------------------------------------------------------------------
// Segment discovery
// ---------------------------------------------------------------------------

fn discoverSegments(session: *Session, stage: Stage) DiscoverError![][]const u8 {
    const alloc = session.allocator();
    const io = session.io;
    const sources_env_c = std.c.getenv("HARNESS_SOURCES");
    const sources_env: []const u8 = if (sources_env_c) |s| std.mem.span(s) else return &.{};

    var paths: std.ArrayList([]const u8) = .empty;
    var indices: std.ArrayList(u8) = .empty;

    var source_iter = std.mem.splitScalar(u8, sources_env, ':');
    while (source_iter.next()) |source_path| {
        if (source_path.len == 0) continue;

        const source_dir = std.Io.Dir.openDirAbsolute(io, source_path, .{ .access_sub_paths = true })
            catch continue;

        var arc_dir = source_dir.openDir(io, std.fmt.allocPrint(alloc, "arc/{s}", .{stageName(stage)}) catch continue, .{ .iterate = true }) catch continue;
        defer arc_dir.close(io);

        var it = arc_dir.iterate();
        while (it.next(io) catch null) |entry| {
            if (entry.kind != .file and entry.kind != .sym_link) continue;
            const idx = parseSegmentIndex(entry.name);
            const full = try std.fmt.allocPrint(alloc, "{s}/arc/{s}/{s}", .{ source_path, stageName(stage), entry.name });
            errdefer alloc.free(full);
            try paths.append(alloc, full);
            try indices.append(alloc, idx);
        }
    }

    const n = paths.items.len;
    var i: usize = 1;
    while (i < n) : (i += 1) {
        var j = i;
        while (j > 0 and indices.items[j - 1] > indices.items[j]) : (j -= 1) {
            std.mem.swap([]const u8, &paths.items[j - 1], &paths.items[j]);
            std.mem.swap(u8, &indices.items[j - 1], &indices.items[j]);
        }
    }

    return paths.toOwnedSlice(alloc);
}

// ---------------------------------------------------------------------------
// Segment execution
// ---------------------------------------------------------------------------

const SegmentResult = struct {
    output: []const u8,
    exit_code: u8,
    stderr_buf: [4096]u8,
    stderr_len: usize,
};

fn runSegment(io: std.Io, alloc: Allocator, path: []const u8, input: []const u8) SegmentRunError!SegmentResult {
    const argv = [_][]const u8{path};

    var child = std.process.spawn(io, .{
        .argv = &argv,
        .stdin = .pipe,
        .stdout = .pipe,
        .stderr = .pipe,
    }) catch return error.SpawnFailed;

    if (child.stdin) |stdin_file| {
        var write_buf: [SEGMENT_IO_BUF]u8 = undefined;
        var w = stdin_file.writer(io, &write_buf);
        w.interface.writeAll(input) catch return error.StdinWriteFailed;
        w.interface.flush() catch return error.StdinWriteFailed;
        stdin_file.close(io);
        child.stdin = null;
    }

    const output: []const u8 = if (child.stdout) |stdout_file| blk: {
        var read_buf: [SEGMENT_IO_BUF]u8 = undefined;
        var r = stdout_file.reader(io, &read_buf);
        break :blk r.interface.allocRemaining(alloc, .unlimited) catch return error.StdoutReadFailed;
    } else try alloc.dupe(u8, "{}");
    const term = child.wait(io) catch return error.WaitFailed;
    const exit_code: u8 = switch (term) {
        .exited => |code| @intCast(@min(code, 255)),
        else => 1,
    };

    var stderr_capture: [SEGMENT_STDERR_CAP]u8 = [_]u8{0} ** SEGMENT_STDERR_CAP;
    var stderr_len: usize = 0;
    if (exit_code != 0) {
        if (child.stderr) |stderr_file| {
            var stderr_reader_buf: [512]u8 = undefined;
            var stderr_reader = stderr_file.reader(io, &stderr_reader_buf);
            const stderr_all = stderr_reader.interface.allocRemaining(alloc, .unlimited) catch return error.StderrReadFailed;
            stderr_len = @min(stderr_all.len, stderr_capture.len);
            @memcpy(stderr_capture[0..stderr_len], stderr_all[0..stderr_len]);
        }
    }

    return SegmentResult{
        .output = output,
        .exit_code = exit_code,
        .stderr_buf = stderr_capture,
        .stderr_len = stderr_len,
    };
}

// ---------------------------------------------------------------------------
// next_state extraction
// ---------------------------------------------------------------------------

fn extractNextState(output: []const u8) ?[]const u8 {
    const key = "\"next_state\"";
    const key_idx = std.mem.indexOf(u8, output, key) orelse return null;
    const after_key = output[key_idx + key.len..];

    var i: usize = 0;
    while (i < after_key.len and (after_key[i] == ' ' or after_key[i] == ':' or after_key[i] == '\t')) : (i += 1) {}
    if (i >= after_key.len) return null;

    if (after_key[i] != '"') return null;
    i += 1;
    const start = i;
    while (i < after_key.len and after_key[i] != '"') : (i += 1) {}
    if (i >= after_key.len) return null;

    return after_key[start..i];
}

fn parseStageFromNextState(ns: []const u8) ?Stage {
    const map = .{
        .{ "start", Stage.start },
        .{ "assemble", Stage.assemble },
        .{ "resolve", Stage.resolve },
        .{ "send", Stage.send },
        .{ "receive", Stage.receive },
        .{ "tool_exec", Stage.tool_exec },
        .{ "tool_done", Stage.tool_done },
        .{ "error", Stage.@"error" },
        .{ "done", Stage.done },
        .{ "sources", Stage.sources },
    };
    inline for (map) |pair| {
        if (std.mem.eql(u8, ns, pair[0])) return pair[1];
    }
    return null;
}

fn parseSegmentIndex(name: []const u8) u8 {
    var i: usize = 0;
    while (i < name.len and name[i] >= '0' and name[i] <= '9') : (i += 1) {}
    if (i == 0) return 0;
    return std.fmt.parseInt(u8, name[0..i], 10) catch 0;
}

const ErrorDecision = struct {
    decision_kind: DecisionKind,
    rationale: []const u8,
    proposed_actions: []const ProposedAction,
};

fn decideErrorStage(
    alloc: Allocator,
    recent_errors: usize,
    error_context: ?ErrorContext,
) LoopError!ErrorDecision {
    if (recent_errors >= 3) {
        const rationale = try std.fmt.allocPrint(
            alloc,
            "Same error occurred {d} times in last 10 events. Escalating to concierge rather than retrying.",
            .{recent_errors},
        );
        errdefer alloc.free(rationale);

        const proposed_actions = try alloc.alloc(ProposedAction, 1);
        errdefer alloc.free(proposed_actions);
        proposed_actions[0] = .{ .escalate_to_concierge = .{ .reason = rationale } };

        return .{
            .decision_kind = .escalate_to_concierge,
            .rationale = rationale,
            .proposed_actions = proposed_actions,
        };
    }

    if (error_context) |ctx| {
        if (ctx.retryable) {
            const rationale = try std.fmt.allocPrint(
                alloc,
                "Error is marked retryable and error rate is low. Retrying arc.",
                .{},
            );
            errdefer alloc.free(rationale);

            const proposed_actions = try alloc.alloc(ProposedAction, 1);
            errdefer alloc.free(proposed_actions);
            proposed_actions[0] = .{ .retry_arc = {} };

            return .{
                .decision_kind = .retry,
                .rationale = rationale,
                .proposed_actions = proposed_actions,
            };
        }

        const rationale = try std.fmt.allocPrint(
            alloc,
            "Error is not retryable (kind: {s}, invariants violated: {d}). Aborting.",
            .{ @tagName(ctx.kind), ctx.invariants_violated.len },
        );
        errdefer alloc.free(rationale);

        const proposed_actions = try alloc.alloc(ProposedAction, 1);
        errdefer alloc.free(proposed_actions);
        proposed_actions[0] = .{ .alert = .{ .message = rationale } };

        return .{
            .decision_kind = .abort,
            .rationale = rationale,
            .proposed_actions = proposed_actions,
        };
    }

    const rationale = try std.fmt.allocPrint(
        alloc,
        "Error is not retryable (kind: {s}, invariants violated: {d}). Aborting.",
        .{ @tagName(ErrorKind.unknown), @as(usize, 0) },
    );
    errdefer alloc.free(rationale);

    const proposed_actions = try alloc.alloc(ProposedAction, 1);
    errdefer alloc.free(proposed_actions);
    proposed_actions[0] = .{ .alert = .{ .message = rationale } };

    return .{
        .decision_kind = .abort,
        .rationale = rationale,
        .proposed_actions = proposed_actions,
    };
}

// ---------------------------------------------------------------------------
// Spine emission helpers
// ---------------------------------------------------------------------------
fn emitArc(
    sp: *Spine,
    session: *Session,
    session_start_ts: u64,
    phase: Phase,
    stage: Stage,
    name_str: []const u8,
    parent_id: ?u64,
    duration_ns: u64,
    input_bytes: u64,
    output_bytes: u64,
    exit_code: u8,
    next_state: ?[]const u8,
    error_context: ?ErrorContext,
    progress_kind: ?ProgressKind,
    behavioral_signature: BehavioralSignature,
) u64 {
    const alloc = session.allocator();
    const ts_now = spine_mod.timestamp();
    const name_copy = alloc.dupe(u8, name_str) catch "";
    const emitted_id = sp.count;
    sp.emit(.{ .arc = .{
        .envelope = .{
            .id = emitted_id,
            .parent_id = parent_id,
            .phase = phase,
            .ts = ts_now,
            .duration_ns = duration_ns,
            .session_elapsed_ns = if (ts_now >= session_start_ts) ts_now - session_start_ts else 0,
            .name = name_copy,
        },
        .stage = stage,
        .segment_index = 0,
        .segment_count = 0,
        .input_bytes = input_bytes,
        .output_bytes = output_bytes,
        .exit_code = exit_code,
        .next_state = next_state,
        .error_context = error_context,
        .behavioral_signature = behavioral_signature,
        .progress_kind = progress_kind,
    } });
    return emitted_id;
}

fn emitDecision(
    sp: *Spine,
    session: *Session,
    session_start_ts: u64,
    parent_id: ?u64,
    agent_id: []const u8,
    decision_kind: DecisionKind,
    rationale: []const u8,
    failed_event_id: ?u64,
    proposed_actions: []const ProposedAction,
    error_history_count: usize,
) u64 {
    const alloc = session.allocator();
    const ts_now = spine_mod.timestamp();
    const name = alloc.dupe(u8, "decision-error-stage") catch "";
    const agent_id_copy = alloc.dupe(u8, agent_id) catch "";
    const emitted_id = sp.count;

    const history_count_u32: u32 = @intCast(@min(error_history_count, std.math.maxInt(u32)));

    sp.emit(.{ .decision = .{
        .envelope = .{
            .id = emitted_id,
            .parent_id = parent_id,
            .phase = .completed,
            .ts = ts_now,
            .duration_ns = 0,
            .session_elapsed_ns = if (ts_now >= session_start_ts) ts_now - session_start_ts else 0,
            .name = name,
        },
        .agent_id = agent_id_copy,
        .decision_kind = decision_kind,
        .rationale = rationale,
        .failed_event_id = failed_event_id,
        .proposed_actions = proposed_actions,
        .error_history_count = history_count_u32,
    } });

    return emitted_id;
}

fn emitSegment(
    sp: *Spine,
    session: *Session,
    session_start_ts: u64,
    parent_arc_id: u64,
    stage: Stage,
    seg_name: []const u8,
    phase: Phase,
    seg_idx: u8,
    seg_count: u8,
    input_bytes: u64,
    output_bytes: u64,
    exit_code: u8,
    duration_ns: u64,
    next_state: ?[]const u8,
    error_context: ?ErrorContext,
    progress_kind: ?ProgressKind,
) u64 {
    const alloc = session.allocator();
    const ts_now = spine_mod.timestamp();
    const name_copy = alloc.dupe(u8, seg_name) catch "";
    const emitted_id = sp.count;
    sp.emit(.{ .arc = .{
        .envelope = .{
            .id = emitted_id,
            .parent_id = parent_arc_id,
            .phase = phase,
            .ts = ts_now,
            .duration_ns = duration_ns,
            .session_elapsed_ns = if (ts_now >= session_start_ts) ts_now - session_start_ts else 0,
            .name = name_copy,
        },
        .stage = stage,
        .segment_index = seg_idx,
        .segment_count = seg_count,
        .input_bytes = input_bytes,
        .output_bytes = output_bytes,
        .exit_code = exit_code,
        .next_state = next_state,
        .error_context = error_context,
        .behavioral_signature = sp.narrative(),
        .progress_kind = progress_kind,
    } });

    return emitted_id;
}

fn makeErrorContext(
    alloc: Allocator,
    kind: ErrorKind,
    message: []const u8,
    failed_input: ?[]const u8,
    stderr_text: ?[]const u8,
    retryable: bool,
    recovery_seed: []const RecoveryAction,
) Allocator.Error!ErrorContext {
    const msg_copy = try alloc.dupe(u8, message);
    errdefer alloc.free(msg_copy);

    const failed_input_copy: ?[]const u8 = if (failed_input) |fi| blk: {
        const dup = try alloc.dupe(u8, fi);
        errdefer alloc.free(dup);
        break :blk dup;
    } else null;

    const stderr_copy: ?[]const u8 = if (stderr_text) |stderr_slice| blk: {
        const dup = try alloc.dupe(u8, stderr_slice);
        errdefer alloc.free(dup);
        break :blk dup;
    } else null;

    const recovery = try alloc.alloc(RecoveryAction, recovery_seed.len);
    errdefer alloc.free(recovery);
    @memcpy(recovery, recovery_seed);

    return .{
        .kind = kind,
        .message = msg_copy,
        .failed_input = failed_input_copy,
        .stderr = stderr_copy,
        .source_location = null,
        .retryable = retryable,
        .invariants_violated = &.{},
        .recovery = recovery,
    };
}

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

const Allocator = std.mem.Allocator;

// ---------------------------------------------------------------------------
// Tests
// ---------------------------------------------------------------------------

test "extractNextState: parses next_state from JSON" {
    const output = "{\"next_state\": \"assemble\", \"context\": {}}";
    const ns = extractNextState(output);
    try std.testing.expectEqualStrings("assemble", ns.?);
}

test "extractNextState: returns null when absent" {
    const output = "{\"context\": {}}";
    const ns = extractNextState(output);
    try std.testing.expect(ns == null);
}

test "extractNextState: returns null on empty input" {
    const ns = extractNextState("{}");
    try std.testing.expect(ns == null);
}

test "parseStageFromNextState: known stages" {
    try std.testing.expectEqual(Stage.assemble, parseStageFromNextState("assemble").?);
    try std.testing.expectEqual(Stage.done, parseStageFromNextState("done").?);
    try std.testing.expect(parseStageFromNextState("unknown_stage") == null);
}

test "parseSegmentIndex: numeric prefix" {
    try std.testing.expectEqual(@as(u8, 10), parseSegmentIndex("10-assemble"));
    try std.testing.expectEqual(@as(u8, 0), parseSegmentIndex("assemble"));
}
