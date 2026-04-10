//! lifecycle_test.zig
//! Contract tests for telemetry lifecycle and spine query behavior.

const std = @import("std");
const Spine = @import("spine.zig").Spine;
const spine_mod = @import("spine.zig");
const event_mod = @import("event.zig");

const Event = event_mod.Event;
const Envelope = event_mod.Envelope;
const Phase = event_mod.Phase;
const Stage = event_mod.Stage;
const ErrorContext = event_mod.ErrorContext;
const ErrorKind = event_mod.ErrorKind;
const RecoveryAction = event_mod.RecoveryAction;
const BehavioralSignature = event_mod.BehavioralSignature;
const DecisionKind = event_mod.DecisionKind;
const ProposedAction = event_mod.ProposedAction;

const RETRY_INVARIANTS = [_][]const u8{"gate_must_be_open"};
const RETRY_RECOVERY = [_]RecoveryAction{.{ .retry_arc = {} }};

fn env(
    id: u64,
    parent_id: ?u64,
    phase: Phase,
    ts: u64,
    duration_ns: u64,
    session_elapsed_ns: u64,
    name: []const u8,
) Envelope {
    return .{
        .id = id,
        .parent_id = parent_id,
        .phase = phase,
        .ts = ts,
        .duration_ns = duration_ns,
        .session_elapsed_ns = session_elapsed_ns,
        .name = name,
    };
}

fn mkArc(
    id: u64,
    parent_id: ?u64,
    phase: Phase,
    ts: u64,
    elapsed: u64,
    name: []const u8,
    stage: Stage,
    err_ctx: ?ErrorContext,
    signature: BehavioralSignature,
) Event {
    return .{ .arc = .{
        .envelope = env(id, parent_id, phase, ts, 0, elapsed, name),
        .stage = stage,
        .segment_index = 0,
        .segment_count = 1,
        .input_bytes = 0,
        .output_bytes = 0,
        .exit_code = if (phase == .errored) 1 else 0,
        .next_state = null,
        .error_context = err_ctx,
        .behavioral_signature = signature,
        .progress_kind = null,
    } };
}

fn mkTool(id: u64, parent_id: ?u64, phase: Phase, ts: u64, elapsed: u64, name: []const u8) Event {
    return .{ .tool = .{
        .envelope = env(id, parent_id, phase, ts, 0, elapsed, name),
        .tool_name = name,
        .input_bytes = 0,
        .output_bytes = 0,
        .exit_code = if (phase == .errored) 1 else 0,
        .error_context = null,
        .progress_kind = null,
    } };
}

fn mkDecision(
    id: u64,
    parent_id: ?u64,
    ts: u64,
    elapsed: u64,
    decision_kind: DecisionKind,
    rationale: []const u8,
    proposed_actions: []const ProposedAction,
    error_history_count: u32,
) Event {
    return .{ .decision = .{
        .envelope = env(id, parent_id, .completed, ts, 0, elapsed, "decision-error-stage"),
        .agent_id = "concierge",
        .decision_kind = decision_kind,
        .rationale = rationale,
        .failed_event_id = parent_id,
        .proposed_actions = proposed_actions,
        .error_history_count = error_history_count,
    } };
}

fn retryableContext() ErrorContext {
    return .{
        .kind = .arc_failed,
        .message = "segment failed",
        .failed_input = "{}",
        .stderr = "boom",
        .source_location = "loop.zig:123",
        .retryable = true,
        .invariants_violated = RETRY_INVARIANTS[0..],
        .recovery = RETRY_RECOVERY[0..],
    };
}

// Existing lifecycle shape tests (kept)

test "lifecycle: system boot — discovery pulse" {
    var spine = try Spine.init(std.testing.allocator, 256);
    defer spine.deinit();

    const t0 = spine_mod.timestamp();
    spine.emit(mkArc(0, null, .discovered, t0, 1, "10-start", .start, null, .normal));
    spine.emit(mkArc(1, null, .discovered, t0 + 1, 2, "10-assemble", .assemble, null, .normal));
    spine.emit(mkArc(2, null, .discovered, t0 + 2, 3, "20-assemble", .assemble, null, .normal));
    spine.emit(mkArc(3, null, .discovered, t0 + 3, 4, "30-assemble", .assemble, null, .normal));
    spine.emit(mkTool(4, null, .discovered, t0 + 4, 5, "bash"));
    spine.emit(mkTool(5, null, .discovered, t0 + 5, 6, "read_file"));

    spine.emit(.{ .mcp = .{
        .envelope = env(6, null, .discovered, t0 + 6, 0, 7, "anima"),
        .server_name = "anima",
        .method = "",
        .latency_ms = 0,
        .tokens_in = 0,
        .tokens_out = 0,
        .error_context = null,
    } });

    spine.emit(.{ .provider = .{
        .envelope = env(7, null, .discovered, t0 + 7, 0, 8, "anthropic"),
        .provider_name = "anthropic",
        .model = "claude-sonnet-4-5",
        .prompt_tokens = 0,
        .completion_tokens = 0,
        .stream_chunks = 0,
        .ttfb_ms = 0,
        .stop_reason = "",
        .error_context = null,
    } });

    spine.emit(.{ .skill = .{
        .envelope = env(8, null, .discovered, t0 + 8, 0, 9, "anima"),
        .skill_name = "anima",
        .content_bytes = 0,
        .injection_target = "system",
        .error_context = null,
    } });

    spine.emit(.{ .command = .{
        .envelope = env(9, null, .discovered, t0 + 9, 0, 10, "shutdown"),
        .command_name = "shutdown",
        .output_bytes = 0,
        .exit_code = 0,
        .error_context = null,
    } });

    try std.testing.expectEqual(@as(usize, 10), spine.count);
}

test "lifecycle: one full loop turn with nested tool + MCP" {
    var spine = try Spine.init(std.testing.allocator, 256);
    defer spine.deinit();

    const t0 = spine_mod.timestamp();

    spine.emit(mkArc(10, null, .invoked, t0, 10, "10-assemble", .assemble, null, .normal));
    spine.emit(.{ .skill = .{
        .envelope = env(11, 10, .completed, t0 + 1, 1_000, 11, "anima"),
        .skill_name = "anima",
        .content_bytes = 1024,
        .injection_target = "system",
        .error_context = null,
    } });

    spine.emit(mkArc(16, null, .invoked, t0 + 2, 12, "10-send", .send, null, .normal));
    spine.emit(.{ .provider = .{
        .envelope = env(17, 16, .completed, t0 + 3, 380_000_000, 13, "anthropic"),
        .provider_name = "anthropic",
        .model = "claude-sonnet-4-5",
        .prompt_tokens = 1024,
        .completion_tokens = 256,
        .stream_chunks = 47,
        .ttfb_ms = 380,
        .stop_reason = "tool_calls",
        .error_context = null,
    } });

    spine.emit(mkArc(23, null, .invoked, t0 + 4, 14, "10-tool_exec", .tool_exec, null, .normal));
    spine.emit(mkTool(24, 23, .completed, t0 + 5, 15, "bash"));
    spine.emit(.{ .mcp = .{
        .envelope = env(25, 24, .completed, t0 + 6, 45_000_000, 16, "kotadb"),
        .server_name = "kotadb",
        .method = "search",
        .latency_ms = 45,
        .tokens_in = 0,
        .tokens_out = 0,
        .error_context = null,
    } });

    try std.testing.expectEqual(@as(usize, 7), spine.count);

    const providers = try spine.recent(std.testing.allocator, .provider, 1);
    defer std.testing.allocator.free(providers);
    try std.testing.expectEqual(@as(usize, 1), providers.len);
    try std.testing.expectEqualStrings("tool_calls", providers[0].provider.stop_reason);

    const mcps = try spine.recent(std.testing.allocator, .mcp, 1);
    defer std.testing.allocator.free(mcps);
    try std.testing.expectEqual(@as(?u64, 24), mcps[0].mcp.envelope.parent_id);
}

test "lifecycle: star spawn — birth, ticks, death" {
    var spine = try Spine.init(std.testing.allocator, 256);
    defer spine.deinit();

    const t0 = spine_mod.timestamp();
    spine.emit(mkArc(40, null, .invoked, t0, 1, "10-tool_exec", .tool_exec, null, .normal));

    spine.emit(.{ .star = .{
        .envelope = env(41, 40, .invoked, t0 + 1, 0, 2, "test-writer-agent"),
        .star_id = "sub-001",
        .role = "anonymous",
        .model = "claude-haiku-3-5",
        .cycle_count = 0,
        .depth = 1,
        .error_context = null,
    } });

    spine.emit(.{ .star = .{
        .envelope = env(42, 40, .tick, t0 + 2, 800_000_000, 3, "test-writer-agent"),
        .star_id = "sub-001",
        .role = "anonymous",
        .model = "claude-haiku-3-5",
        .cycle_count = 1,
        .depth = 1,
        .error_context = null,
    } });

    spine.emit(.{ .star = .{
        .envelope = env(45, 40, .supernova, t0 + 3, 3_100_000_000, 4, "test-writer-agent"),
        .star_id = "sub-001",
        .role = "anonymous",
        .model = "claude-haiku-3-5",
        .cycle_count = 3,
        .depth = 1,
        .error_context = null,
    } });

    const stars = try spine.recent(std.testing.allocator, .star, 8);
    defer std.testing.allocator.free(stars);
    try std.testing.expectEqual(@as(usize, 3), stars.len);
    for (stars) |e| try std.testing.expectEqual(@as(u8, 1), e.star.depth);
}

test "lifecycle: error path — hook failure → error stage" {
    var spine = try Spine.init(std.testing.allocator, 256);
    defer spine.deinit();

    const t0 = spine_mod.timestamp();
    const ctx = retryableContext();

    spine.emit(mkArc(50, null, .invoked, t0, 1, "10-send", .send, null, .normal));
    spine.emit(.{ .provider = .{
        .envelope = env(51, 50, .errored, t0 + 1, 5_000_000, 2, "anthropic"),
        .provider_name = "anthropic",
        .model = "claude-sonnet-4-5",
        .prompt_tokens = 500,
        .completion_tokens = 0,
        .stream_chunks = 0,
        .ttfb_ms = 0,
        .stop_reason = "error",
        .error_context = ctx,
    } });
    spine.emit(mkArc(53, null, .errored, t0 + 2, 3, "10-send", .send, ctx, .normal));

    try std.testing.expectEqual(@as(usize, 2), spine.errorCount(10));
}

test "lifecycle: system shutdown — final chord" {
    var spine = try Spine.init(std.testing.allocator, 256);
    defer spine.deinit();

    const t0 = spine_mod.timestamp();
    spine.emit(mkArc(60, null, .invoked, t0, 1, "10-done", .done, null, .normal));
    spine.emit(mkArc(61, null, .completed, t0 + 1, 2, "10-done", .done, null, .normal));
    spine.emit(.{ .command = .{
        .envelope = env(62, null, .completed, t0 + 2, 0, 3, "constellation_zg.shutdown"),
        .command_name = "shutdown",
        .output_bytes = 16,
        .exit_code = 0,
        .error_context = null,
    } });

    const cmds = try spine.recent(std.testing.allocator, .command, 1);
    defer std.testing.allocator.free(cmds);
    try std.testing.expectEqual(@as(usize, 1), cmds.len);
    try std.testing.expectEqualStrings("constellation_zg.shutdown", cmds[0].command.envelope.name);
}

// New contract tests

test "contract 1: parent_id chain" {
    var spine = try Spine.init(std.testing.allocator, 64);
    defer spine.deinit();

    const t0 = spine_mod.timestamp();
    const arc = mkArc(100, null, .invoked, t0, 10, "10-assemble", .assemble, null, .normal);
    const segment = mkArc(101, 100, .completed, t0 + 1, 11, "20-assemble", .assemble, null, .normal);
    spine.emit(arc);
    spine.emit(segment);

    const arcs = try spine.recent(std.testing.allocator, .arc, 2);
    defer std.testing.allocator.free(arcs);

    try std.testing.expectEqual(@as(?u64, 100), arcs[0].arc.envelope.parent_id);
    try std.testing.expectEqual(arcs[1].arc.envelope.id, arcs[0].arc.envelope.parent_id.?);
}

test "contract 2: session_elapsed_ns monotonic" {
    const e1 = mkArc(1, null, .invoked, 1_000, 100, "first", .start, null, .normal);
    const e2 = mkArc(2, null, .completed, 2_000, 200, "second", .done, null, .normal);

    try std.testing.expect(e1.arc.envelope.session_elapsed_ns != 0);
    try std.testing.expect(e2.arc.envelope.session_elapsed_ns != 0);
    try std.testing.expect(e2.arc.envelope.session_elapsed_ns >= e1.arc.envelope.session_elapsed_ns);
}

test "contract 3: ErrorContext on errored events" {
    const ctx = retryableContext();
    const errored = mkArc(3, null, .errored, 3_000, 300, "arc", .send, ctx, .normal);
    const completed = mkArc(4, null, .completed, 4_000, 400, "arc", .send, null, .flow);

    try std.testing.expectEqual(ErrorKind.arc_failed, errored.arc.error_context.?.kind);
    try std.testing.expect(errored.arc.error_context.?.message.len > 0);
    try std.testing.expectEqual(true, errored.arc.error_context.?.retryable);
    try std.testing.expect(errored.arc.error_context.?.invariants_violated.len > 0);

    try std.testing.expect(completed.arc.error_context == null);
}

test "contract 4: DecisionEvent in the spine" {
    var spine = try Spine.init(std.testing.allocator, 64);
    defer spine.deinit();

    const actions = [_]ProposedAction{
        .{ .retry_arc = {} },
        .{ .alert = .{ .message = "watch this arc" } },
    };

    spine.emit(mkDecision(10, 9, spine_mod.timestamp(), 100, .retry, "retry once", actions[0..], 4));

    const out = try spine.recent(std.testing.allocator, .decision, 1);
    defer std.testing.allocator.free(out);

    try std.testing.expectEqual(@as(usize, 1), out.len);
    try std.testing.expectEqual(DecisionKind.retry, out[0].decision.decision_kind);
    try std.testing.expect(out[0].decision.rationale.len > 0);
    try std.testing.expectEqual(@as(usize, 2), out[0].decision.proposed_actions.len);
    try std.testing.expectEqual(@as(u32, 4), out[0].decision.error_history_count);
}

test "contract 5: spine.errorCount" {
    var spine = try Spine.init(std.testing.allocator, 64);
    defer spine.deinit();

    const t0 = spine_mod.timestamp();
    var i: u64 = 0;
    while (i < 5) : (i += 1) {
        spine.emit(mkArc(i, null, .errored, t0 + i, 10 + i, "err", .send, retryableContext(), .normal));
    }
    while (i < 8) : (i += 1) {
        spine.emit(mkArc(i, null, .completed, t0 + i, 10 + i, "ok", .send, null, .normal));
    }

    try std.testing.expectEqual(@as(usize, 5), spine.errorCount(10));
    try std.testing.expectEqual(@as(usize, 0), spine.errorCount(3));
}

test "contract 6: spine.narrative - frustration" {
    var spine = try Spine.init(std.testing.allocator, 64);
    defer spine.deinit();

    const t0 = spine_mod.timestamp();
    spine.emit(mkArc(1, null, .errored, t0, 1, "a", .send, retryableContext(), .normal));
    spine.emit(mkArc(2, null, .errored, t0 + 1, 2, "b", .send, retryableContext(), .normal));
    spine.emit(mkArc(3, null, .errored, t0 + 2, 3, "c", .send, retryableContext(), .normal));

    try std.testing.expectEqual(BehavioralSignature.frustration, spine.narrative());
}

test "contract 7: spine.narrative - normal baseline" {
    var spine = try Spine.init(std.testing.allocator, 64);
    defer spine.deinit();

    try std.testing.expectEqual(BehavioralSignature.normal, spine.narrative());
}

test "contract 8: spine.tree - parent-child reconstruction" {
    var spine = try Spine.init(std.testing.allocator, 64);
    defer spine.deinit();

    const t0 = spine_mod.timestamp();
    spine.emit(mkArc(100, null, .invoked, t0, 1, "root", .start, null, .normal));
    spine.emit(mkArc(101, 100, .completed, t0 + 1, 2, "child-1", .assemble, null, .normal));
    spine.emit(mkArc(102, 100, .completed, t0 + 2, 3, "child-2", .assemble, null, .normal));
    spine.emit(mkArc(999, null, .completed, t0 + 3, 4, "other", .done, null, .normal));

    const tree = try spine.tree(std.testing.allocator, 100);
    defer std.testing.allocator.free(tree);

    try std.testing.expectEqual(@as(usize, 3), tree.len);
    for (tree) |e| {
        try std.testing.expect(e.envelope().id != 999);
    }
}

test "contract 9: forgotten phase" {
    var spine = try Spine.init(std.testing.allocator, 64);
    defer spine.deinit();

    spine.emit(mkArc(201, null, .forgotten, spine_mod.timestamp(), 1, "forgotten-arc", .done, null, .normal));

    const arcs = try spine.recent(std.testing.allocator, .arc, 1);
    defer std.testing.allocator.free(arcs);

    try std.testing.expectEqual(@as(usize, 1), arcs.len);
    try std.testing.expectEqual(Phase.forgotten, arcs[0].arc.envelope.phase);
}

test "contract 10: BehavioralSignature on arc completion" {
    const flow_arc = mkArc(300, null, .completed, 1_000, 10, "flow", .done, null, .flow);
    const frustration_arc = mkArc(301, null, .completed, 2_000, 20, "frustration", .done, null, .frustration);

    try std.testing.expectEqual(BehavioralSignature.flow, flow_arc.arc.behavioral_signature);
    try std.testing.expectEqual(BehavioralSignature.frustration, frustration_arc.arc.behavioral_signature);
}
