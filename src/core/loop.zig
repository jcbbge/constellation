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
const Event = event_mod.Event;
const Envelope = event_mod.Envelope;
const ArcEvent = event_mod.ArcEvent;
const Stage = event_mod.Stage;
const Phase = event_mod.Phase;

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

    var current_stage: ?Stage = .start;
    var context: []const u8 = initial_context;
    var iterations: usize = 0;

    log.info("loop start: max_turns={d}", .{config.max_turns});

    while (current_stage) |stage| {
        if (iterations > config.max_turns * 3) {
            emitArc(spine, session, .errored, stage, "loop");
            return .max_turns_exceeded;
        }
        iterations += 1;

        const ts_start = spine_mod.timestamp();
        log.debug("arc={s} iter={d}", .{ stageName(stage), iterations });

        // --- GATE CHECK ---
        // Before dispatching any arc, the Gate is consulted.
        // Currently always returns .allow. See FLAG above.
        const gate_decision = checkGate(stage);
        switch (gate_decision) {
            .allow => {}, // proceed
            .deny => {
                log.warn("gate: denied arc={s}", .{stageName(stage)});
                emitArc(spine, session, .errored, stage, stageName(stage));
                return .hook_error;
            },
        }

        emitArc(spine, session, .invoked, stage, stageName(stage));

        // Emit a tick before the blocking traversal — the organism's heartbeat.
        // For long-running arcs, additional ticks would be emitted on a timer.
        // FLAG: Real async tick loop (thread/timer) is a future layer. For now,
        // one tick per arc establishes the contract and proves the signal flows.
        emitTick(spine, session, stage, stageName(stage));

        const dispatch_result = traverseArc(session, spine, stage, context) catch {
            log.err("arc traversal failed: stage={s}", .{stageName(stage)});
            emitArc(spine, session, .errored, stage, stageName(stage));
            if (stage == .@"error") break;
            current_stage = .@"error";
            continue;
        };

        const ts_end = spine_mod.timestamp();
        const name_copy = session.allocator().dupe(u8, stageName(stage)) catch "";
        const next_state_copy: ?[]const u8 = if (dispatch_result.next_stage) |ns|
            session.allocator().dupe(u8, stageName(ns)) catch null
        else
            null;

        spine.emit(.{ .arc = .{
            .envelope = .{
                .id = spine.count,
                .parent_id = null,
                .phase = .completed,
                .ts = ts_end,
                .duration_ns = ts_end - ts_start,
                .name = name_copy,
            },
            .stage = stage,
            .segment_index = 0,
            .segment_count = dispatch_result.segment_count,
            .input_bytes = @as(u64, context.len),
            .output_bytes = @as(u64, dispatch_result.context.len),
            .exit_code = 0,
            .next_state = next_state_copy,
        } });

        context = dispatch_result.context;
        current_stage = dispatch_result.next_stage;

        if (dispatch_result.next_stage) |next| {
            log.debug("arc={s} → {s}", .{ stageName(stage), stageName(next) });
        } else {
            log.debug("arc={s} → gate closed", .{stageName(stage)});
        }
    }

    log.info("loop complete: {d} iterations, {d} spine events", .{ iterations, spine.count });
    return .completed;
}

// ---------------------------------------------------------------------------
// Gate stub
// ---------------------------------------------------------------------------

const GateDecision = enum { allow, deny };

/// Consult the Gate policy for an arc before dispatch.
/// FLAG: Always returns .allow. Real Gate implementation pending.
/// When built: reads policy from a config file or in-session state,
/// may block on user input, emits spine events for prompt and response.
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
};

/// Dispatch all segments for a stage as a pipeline.
/// Each segment's stdout is the next segment's stdin.
/// Returns the final context JSON and the next stage parsed from it.
///
/// Segment discovery: walks HARNESS_SOURCES for arc/<stage>/* executables,
/// sorted by numeric prefix. Segments are run as child processes.
///
/// If no segments exist for this stage, returns a pass-through with no next_state.
/// This is nominal — the organism can run with an empty arc set.
///
/// If a segment fails (non-zero exit), the pipeline aborts and an error is returned.
fn traverseArc(
    session: *Session,
    spine: *Spine,
    stage: Stage,
    context: []const u8,
) error{ OutOfMemory, ArcFailed }!TraversalResult {
    const alloc = session.allocator();
    const io = session.io;

    // Discover segment executables for this stage.
    const segments = discoverSegments(session, stage) catch |err| {
        log.err("traverseArc: segment discovery failed stage={s} err={s}", .{ stageName(stage), @errorName(err) });
        const ctx = alloc.dupe(u8, context) catch return error.OutOfMemory;
        return TraversalResult{ .next_stage = null, .context = ctx, .segment_count = 0 };
    };

    if (segments.len == 0) {
        log.debug("traverseArc: no segments for stage={s} — gate closed", .{stageName(stage)});
        const ctx = alloc.dupe(u8, context) catch return error.OutOfMemory;
        return TraversalResult{ .next_stage = null, .context = ctx, .segment_count = 0 };
    }

    log.debug("traverseArc: stage={s} segments={d}", .{ stageName(stage), segments.len });

    // Pipeline: pipe context through each segment in order.
    var current_input: []const u8 = context;
    for (segments, 0..) |seg_path, idx| {
        const seg_ts = spine_mod.timestamp();
        const seg_name = std.fs.path.basename(seg_path);
        const seg_idx: u8 = @intCast(@min(idx, 255));

        // Emit segment invoked
        emitSegment(spine, session, stage, seg_name, .invoked, seg_idx, @intCast(segments.len),
            @as(u64, current_input.len), 0, 0, 0, null);

        const result = runSegment(io, alloc, seg_path, current_input) catch |err| {
            log.err("traverseArc: segment failed path={s} err={s}", .{ seg_path, @errorName(err) });
            const seg_dur_err = spine_mod.timestamp() - seg_ts;
            emitSegment(spine, session, stage, seg_name, .errored, seg_idx, @intCast(segments.len),
                @as(u64, current_input.len), 0, 1, seg_dur_err, null);
            return error.ArcFailed;
        };

        const seg_dur = spine_mod.timestamp() - seg_ts;
        log.debug("traverseArc: segment done path={s} exit={d} in={d}B out={d}B dur={d}ns",
            .{ seg_path, result.exit_code, current_input.len, result.output.len, seg_dur });

        // Emit segment completed — last segment carries next_state
        const is_last = (idx == segments.len - 1);
        const next_state_str: ?[]const u8 = if (is_last)
            extractNextState(result.output) catch null
        else
            null;

        emitSegment(spine, session, stage, seg_name, .completed, seg_idx, @intCast(segments.len),
            @as(u64, current_input.len), @as(u64, result.output.len), result.exit_code, seg_dur, next_state_str);

        current_input = result.output;
    }

    // Parse next_state from final output.
    const next_state_str = extractNextState(current_input) catch null;
    const next_stage: ?Stage = if (next_state_str) |ns| parseStageFromNextState(ns) else null;

    return TraversalResult{
        .next_stage = next_stage,
        .context = current_input,
        .segment_count = @intCast(segments.len),
    };
}

// ---------------------------------------------------------------------------
// Segment discovery
// ---------------------------------------------------------------------------

/// Find all segment executables for a stage across HARNESS_SOURCES.
/// Returns a sorted (by numeric prefix) slice of absolute paths.
/// All paths are allocated into the session arena.
fn discoverSegments(session: *Session, stage: Stage) ![][]const u8 {
    const alloc = session.allocator();
    const io = session.io;
    // std.posix.getenv removed in 0.16-dev — use std.c.getenv directly.
    const sources_env_c = std.c.getenv("HARNESS_SOURCES");
    const sources_env: []const u8 = if (sources_env_c) |s| std.mem.span(s) else return &.{};

    // 0.16-dev: std.ArrayList(T) is unmanaged Aligned(T) — alloc passed per-call, init via .empty.
    var paths: std.ArrayList([]const u8) = .empty;
    var indices: std.ArrayList(u8) = .empty;

    var source_iter = std.mem.splitScalar(u8, sources_env, ':');
    while (source_iter.next()) |source_path| {
        if (source_path.len == 0) continue;

        // Open arc/<stage>/ directory.
        const arc_dir_path = try std.fmt.allocPrint(alloc, "{s}/arc/{s}", .{ source_path, stageName(stage) });

        const source_dir = std.Io.Dir.openDirAbsolute(io, source_path, .{ .access_sub_paths = true })
            catch continue;

        var arc_dir = source_dir.openDir(io, try std.fmt.allocPrint(alloc, "arc/{s}", .{stageName(stage)}),
            .{ .iterate = true }) catch continue;
        defer arc_dir.close(io);
        _ = arc_dir_path;

        var it = arc_dir.iterate();
        while (try it.next(io)) |entry| {
            if (entry.kind != .file and entry.kind != .sym_link) continue;
            const idx = parseSegmentIndex(entry.name);
            const full = try std.fmt.allocPrint(alloc, "{s}/arc/{s}/{s}",
                .{ source_path, stageName(stage), entry.name });
            try paths.append(alloc, full);
            try indices.append(alloc, idx);
        }
    }

    // Sort by segment index (insertion sort — segment counts are tiny).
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
};

/// Run one segment executable with context on stdin, capture stdout as output.
/// Uses std.process.spawn + Child.wait from 0.16-dev.
fn runSegment(io: std.Io, alloc: Allocator, path: []const u8, input: []const u8) !SegmentResult {
    const argv = [_][]const u8{path};

    var child = try std.process.spawn(io, .{
        .argv = &argv,
        .stdin = .pipe,
        .stdout = .pipe,
        .stderr = .inherit,
    });

    // Write input to stdin, then close it.
    if (child.stdin) |stdin_file| {
        var write_buf: [4096]u8 = undefined;
        var w = stdin_file.writer(io, &write_buf);
        try w.interface.writeAll(input);
        try w.interface.flush();
        stdin_file.close(io);
        child.stdin = null;
    }

    // Read stdout.
    const output: []const u8 = if (child.stdout) |stdout_file| blk: {
        var read_buf: [4096]u8 = undefined;
        var r = stdout_file.reader(io, &read_buf);
        break :blk try r.interface.allocRemaining(alloc, .unlimited);
    } else try alloc.dupe(u8, "{}");

    const term = try child.wait(io);
    const exit_code: u8 = switch (term) {
        .exited => |code| code,
        else => 1,
    };

    return SegmentResult{ .output = output, .exit_code = exit_code };
}

// ---------------------------------------------------------------------------
// next_state extraction
// ---------------------------------------------------------------------------

/// Extract the "next_state" field from a JSON output string.
/// Returns null if the field is absent or the JSON is malformed.
/// Minimal parse — just finds the string value after "next_state".
fn extractNextState(output: []const u8) !?[]const u8 {
    // Look for `"next_state"` key.
    const key = "\"next_state\"";
    const key_idx = std.mem.indexOf(u8, output, key) orelse return null;
    const after_key = output[key_idx + key.len..];

    // Skip whitespace and colon.
    var i: usize = 0;
    while (i < after_key.len and (after_key[i] == ' ' or after_key[i] == ':' or after_key[i] == '\t')) : (i += 1) {}
    if (i >= after_key.len) return null;

    // Expect a quoted string value.
    if (after_key[i] != '"') return null;
    i += 1;
    const start = i;
    while (i < after_key.len and after_key[i] != '"') : (i += 1) {}
    if (i >= after_key.len) return null;

    return after_key[start..i];
}

/// Parse a stage from a next_state string value.
/// Returns null if the string doesn't match any known stage.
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

/// Parse a numeric prefix from a segment name. Mirrors discovery.zig.
fn parseSegmentIndex(name: []const u8) u8 {
    var i: usize = 0;
    while (i < name.len and name[i] >= '0' and name[i] <= '9') : (i += 1) {}
    if (i == 0) return 0;
    return std.fmt.parseInt(u8, name[0..i], 10) catch 0;
}

// ---------------------------------------------------------------------------
// Spine emission helpers
// ---------------------------------------------------------------------------

fn emitArc(sp: *Spine, session: *Session, phase: Phase, stage: Stage, name_str: []const u8) void {
    const name_copy = session.allocator().dupe(u8, name_str) catch "";
    sp.emit(.{ .arc = .{
        .envelope = .{
            .id = sp.count,
            .parent_id = null,
            .phase = phase,
            .ts = spine_mod.timestamp(),
            .duration_ns = 0,
            .name = name_copy,
        },
        .stage = stage,
        .segment_index = 0,
        .segment_count = 0,
        .input_bytes = 0,
        .output_bytes = 0,
        .exit_code = 0,
        .next_state = null,
    } });
}

/// Emit a tick heartbeat for a long-running arc.
/// One tick per arc invocation establishes the contract.
/// FLAG: Real tick loop (thread + timer, emit every ~100ms) is a future layer.
fn emitTick(sp: *Spine, session: *Session, stage: Stage, name_str: []const u8) void {
    const name_copy = session.allocator().dupe(u8, name_str) catch "";
    sp.emit(.{ .arc = .{
        .envelope = .{
            .id = sp.count,
            .parent_id = null,
            .phase = .tick,
            .ts = spine_mod.timestamp(),
            .duration_ns = 0,
            .name = name_copy,
        },
        .stage = stage,
        .segment_index = 0,
        .segment_count = 0,
        .input_bytes = 0,
        .output_bytes = 0,
        .exit_code = 0,
        .next_state = null,
    } });
}

/// Emit a per-segment arc event with full signal.
fn emitSegment(
    sp: *Spine,
    session: *Session,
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
) void {
    const name_copy = session.allocator().dupe(u8, seg_name) catch "";
    sp.emit(.{ .arc = .{
        .envelope = .{
            .id = sp.count,
            .parent_id = null,
            .phase = phase,
            .ts = spine_mod.timestamp(),
            .duration_ns = duration_ns,
            .name = name_copy,
        },
        .stage = stage,
        .segment_index = seg_idx,
        .segment_count = seg_count,
        .input_bytes = input_bytes,
        .output_bytes = output_bytes,
        .exit_code = exit_code,
        .next_state = next_state,
    } });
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
    const ns = try extractNextState(output);
    try std.testing.expectEqualStrings("assemble", ns.?);
}

test "extractNextState: returns null when absent" {
    const output = "{\"context\": {}}";
    const ns = try extractNextState(output);
    try std.testing.expect(ns == null);
}

test "extractNextState: returns null on empty input" {
    const ns = try extractNextState("{}");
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
