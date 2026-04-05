//! lifecycle_test.zig
//! Simulated lifecycle tests for the telemetry spine.
//!
//! These tests do NOT wire up real hooks, real processes, or real MCP calls.
//! They manually construct Event values and emit them to the spine, then drain
//! and log what came out. The goal: verify the full event kind taxonomy is
//! observable end-to-end, and give a human-readable printout of what the
//! visual layer would receive.
//!
//! Run with: zig test src/core/lifecycle_test.zig
//!
//! What you'll see: a console log of every event in the simulated session,
//! printed in emission order with kind, phase, name, parent_id, and duration.
//! This is the spine drain — the same data the visual layer renders.

const std = @import("std");
const Session = @import("session.zig").Session;
const Spine = @import("spine.zig").Spine;
const spine_mod = @import("spine.zig");
const event_mod = @import("event.zig");
const Event = event_mod.Event;
const Envelope = event_mod.Envelope;
const Phase = event_mod.Phase;
const Stage = event_mod.Stage;

// ---------------------------------------------------------------------------
// Helpers
// ---------------------------------------------------------------------------

/// Build an Envelope. Simulates what the spine would assign at emit time.
/// In production, id is assigned by the spine's monotonic counter.
/// Here we assign manually for readability.
fn env(
    alloc: std.mem.Allocator,
    id: u64,
    parent: ?u64,
    phase: Phase,
    name_str: []const u8,
    dur_ns: u64,
) Envelope {
    return .{
        .id = id,
        .parent_id = parent,
        .phase = phase,
        .ts = spine_mod.timestamp(),
        .duration_ns = dur_ns,
        .name = alloc.dupe(u8, name_str) catch name_str,
    };
}

/// Drain the spine and print every event to stderr.
/// This is what the visual layer's render tick would consume.
fn drainAndLog(spine: *const Spine, label: []const u8) void {
    var buf: [64]Event = undefined;
    const n = spine.recent(&buf);

    std.debug.print("\n╔══ {s} ({d} events) ══╗\n", .{ label, n });

    // recent() returns newest-first; reverse for chronological order
    var i: usize = n;
    while (i > 0) {
        i -= 1;
        const e = buf[i];
        const ev = e.envelope();

        // Print the kind tag
        const kind_tag = switch (e) {
            .hook => "HOOK    ",
            .tool => "TOOL    ",
            .mcp => "MCP     ",
            .provider => "PROVIDER",
            .skill => "SKILL   ",
            .subagent => "SUBAGENT",
            .command => "COMMAND ",
            .rule => "RULE    ",
            .plugin => "PLUGIN  ",
        };

        // Parent indicator
        if (ev.parent_id) |pid| {
            std.debug.print("│  {s} id={d} ←{d}  [{s}]  {s}  dur={d}ns\n", .{
                kind_tag, ev.id, pid, @tagName(ev.phase), ev.name, ev.duration_ns,
            });
        } else {
            std.debug.print("│  {s} id={d}      [{s}]  {s}  dur={d}ns\n", .{
                kind_tag, ev.id, @tagName(ev.phase), ev.name, ev.duration_ns,
            });
        }

        // Per-kind detail line
        switch (e) {
            .hook => |h| std.debug.print("│           stage={s}  pipe={d}/{d}  in={d}B  out={d}B  next={s}\n", .{
                @tagName(h.stage),
                h.pipeline_index + 1,
                h.pipeline_total,
                h.input_bytes,
                h.output_bytes,
                if (h.next_state) |ns| ns else "—",
            }),
            .tool => |t| std.debug.print("│           tool={s}  exit={d}  in={d}B  out={d}B\n", .{
                t.tool_name, t.exit_code, t.input_bytes, t.output_bytes,
            }),
            .mcp => |m| std.debug.print("│           server={s}  method={s}  latency={d}ms  tok={d}/{d}\n", .{
                m.server_name, m.method, m.latency_ms, m.tokens_in, m.tokens_out,
            }),
            .provider => |p| std.debug.print("│           model={s}  tok={d}/{d}  chunks={d}  ttfb={d}ms  stop={s}\n", .{
                p.model, p.prompt_tokens, p.completion_tokens,
                p.stream_chunks, p.ttfb_ms, p.stop_reason,
            }),
            .skill => |s| std.debug.print("│           skill={s}  bytes={d}  target={s}\n", .{
                s.skill_name, s.content_bytes, s.injection_target,
            }),
            .subagent => |s| std.debug.print("│           agent={s}  model={s}  turns={d}  depth={d}\n", .{
                s.agent_id, s.model, s.turn_count, s.depth,
            }),
            .command => |c| std.debug.print("│           cmd={s}  exit={d}  out={d}B\n", .{
                c.command_name, c.exit_code, c.output_bytes,
            }),
            .rule => |r| std.debug.print("│           rule={s}  matched={s}  bytes={d}\n", .{
                r.rule_name, r.matched_path, r.content_bytes,
            }),
            .plugin => |p| std.debug.print("│           plugin={s}  trigger={s}  payload={d}B\n", .{
                p.plugin_name, p.trigger_event, p.payload_bytes,
            }),
        }
    }
    std.debug.print("╚══════════════════════════════╝\n", .{});
}

// ---------------------------------------------------------------------------
// Test 1: System Boot — the opening note
//
// Simulates what discovery emits at session start before the loop runs.
// Every primitive found during the sources walk emits a 'discovered' event.
// In the visualizer: all known primitives light up simultaneously at boot.
// ---------------------------------------------------------------------------

test "lifecycle: system boot — discovery pulse" {
    var gpa: std.heap.DebugAllocator(.{}) = .init;
    defer _ = gpa.deinit();
    const alloc = gpa.allocator();

    var session = try Session.init(alloc, "test-boot");
    defer session.deinit();
    const a = session.allocator();

    var spine = try Spine.init(alloc, 256);
    defer spine.deinit();

    // The opening note: every primitive discovered at boot
    spine.emit(.{ .hook    = .{ .envelope = env(a, 0, null, .discovered, "10-start",   0), .stage = .start,    .pipeline_index = 0, .pipeline_total = 1, .input_bytes = 0, .output_bytes = 0, .next_state = null } });
    spine.emit(.{ .hook    = .{ .envelope = env(a, 1, null, .discovered, "10-assemble",0), .stage = .assemble, .pipeline_index = 0, .pipeline_total = 3, .input_bytes = 0, .output_bytes = 0, .next_state = null } });
    spine.emit(.{ .hook    = .{ .envelope = env(a, 2, null, .discovered, "20-assemble",0), .stage = .assemble, .pipeline_index = 1, .pipeline_total = 3, .input_bytes = 0, .output_bytes = 0, .next_state = null } });
    spine.emit(.{ .hook    = .{ .envelope = env(a, 3, null, .discovered, "30-assemble",0), .stage = .assemble, .pipeline_index = 2, .pipeline_total = 3, .input_bytes = 0, .output_bytes = 0, .next_state = null } });
    spine.emit(.{ .tool    = .{ .envelope = env(a, 4, null, .discovered, "bash",        0), .tool_name = "bash",      .input_bytes = 0, .output_bytes = 0, .exit_code = 0 } });
    spine.emit(.{ .tool    = .{ .envelope = env(a, 5, null, .discovered, "read_file",   0), .tool_name = "read_file", .input_bytes = 0, .output_bytes = 0, .exit_code = 0 } });
    spine.emit(.{ .mcp     = .{ .envelope = env(a, 6, null, .discovered, "anima",       0), .server_name = "anima",   .method = "",      .latency_ms = 0, .tokens_in = 0, .tokens_out = 0 } });
    spine.emit(.{ .mcp     = .{ .envelope = env(a, 7, null, .discovered, "kotadb",      0), .server_name = "kotadb",  .method = "",      .latency_ms = 0, .tokens_in = 0, .tokens_out = 0 } });
    spine.emit(.{ .provider = .{ .envelope = env(a, 8, null, .discovered, "anthropic",  0), .provider_name = "anthropic", .model = "claude-sonnet-4-5", .prompt_tokens = 0, .completion_tokens = 0, .stream_chunks = 0, .ttfb_ms = 0, .stop_reason = "" } });
    spine.emit(.{ .skill   = .{ .envelope = env(a, 9, null, .discovered, "anima",       0), .skill_name = "anima",        .content_bytes = 0, .injection_target = "system" } });

    drainAndLog(&spine, "BOOT — discovery pulse (10 primitives found)");

    try std.testing.expectEqual(@as(usize, 10), spine.count);
}

// ---------------------------------------------------------------------------
// Test 2: One full agent loop turn
//
// Simulates one complete turn: assemble → send → receive → done
// Including a tool call nested inside tool_exec, and an MCP call inside that.
// parent_id encodes the call tree — the visual layer reads this as orbital depth.
// ---------------------------------------------------------------------------

test "lifecycle: one full loop turn with nested tool + MCP" {
    var gpa: std.heap.DebugAllocator(.{}) = .init;
    defer _ = gpa.deinit();
    const alloc = gpa.allocator();

    var session = try Session.init(alloc, "test-loop-turn");
    defer session.deinit();
    const a = session.allocator();

    var spine = try Spine.init(alloc, 256);
    defer spine.deinit();

    // ── assemble stage ──────────────────────────────────────────────────────
    spine.emit(.{ .hook = .{ .envelope = env(a, 10, null, .invoked, "10-assemble", 0),
        .stage = .assemble, .pipeline_index = 0, .pipeline_total = 2,
        .input_bytes = 2, .output_bytes = 0, .next_state = null } });

    // skill loaded during assemble (child of assemble hook id=10)
    spine.emit(.{ .skill = .{ .envelope = env(a, 11, 10, .invoked, "anima", 0),
        .skill_name = "anima", .content_bytes = 4096, .injection_target = "system" } });
    spine.emit(.{ .skill = .{ .envelope = env(a, 12, 10, .completed, "anima", 1_200_000),
        .skill_name = "anima", .content_bytes = 4096, .injection_target = "system" } });

    spine.emit(.{ .hook = .{ .envelope = env(a, 13, null, .invoked, "20-assemble", 0),
        .stage = .assemble, .pipeline_index = 1, .pipeline_total = 2,
        .input_bytes = 4100, .output_bytes = 0, .next_state = null } });
    spine.emit(.{ .hook = .{ .envelope = env(a, 14, null, .completed, "20-assemble", 800_000),
        .stage = .assemble, .pipeline_index = 1, .pipeline_total = 2,
        .input_bytes = 4100, .output_bytes = 4200, .next_state = "send" } });

    spine.emit(.{ .hook = .{ .envelope = env(a, 15, null, .completed, "10-assemble", 2_100_000),
        .stage = .assemble, .pipeline_index = 0, .pipeline_total = 2,
        .input_bytes = 2, .output_bytes = 4200, .next_state = null } });

    // ── send → provider ─────────────────────────────────────────────────────
    spine.emit(.{ .hook = .{ .envelope = env(a, 16, null, .invoked, "10-send", 0),
        .stage = .send, .pipeline_index = 0, .pipeline_total = 1,
        .input_bytes = 4200, .output_bytes = 0, .next_state = null } });

    // provider call nested inside send hook
    spine.emit(.{ .provider = .{ .envelope = env(a, 17, 16, .invoked, "anthropic", 0),
        .provider_name = "anthropic", .model = "claude-sonnet-4-5",
        .prompt_tokens = 1024, .completion_tokens = 0,
        .stream_chunks = 0, .ttfb_ms = 0, .stop_reason = "" } });

    // progress events: each stream chunk = one particle in the visualizer
    spine.emit(.{ .provider = .{ .envelope = env(a, 18, 16, .progress, "anthropic", 380_000_000),
        .provider_name = "anthropic", .model = "claude-sonnet-4-5",
        .prompt_tokens = 1024, .completion_tokens = 64,
        .stream_chunks = 12, .ttfb_ms = 380, .stop_reason = "" } });

    spine.emit(.{ .provider = .{ .envelope = env(a, 19, 16, .completed, "anthropic", 1_200_000_000),
        .provider_name = "anthropic", .model = "claude-sonnet-4-5",
        .prompt_tokens = 1024, .completion_tokens = 256,
        .stream_chunks = 47, .ttfb_ms = 380, .stop_reason = "tool_calls" } });

    spine.emit(.{ .hook = .{ .envelope = env(a, 20, null, .completed, "10-send", 1_200_500_000),
        .stage = .send, .pipeline_index = 0, .pipeline_total = 1,
        .input_bytes = 4200, .output_bytes = 1800, .next_state = "receive" } });

    // ── receive ─────────────────────────────────────────────────────────────
    spine.emit(.{ .hook = .{ .envelope = env(a, 21, null, .invoked, "10-receive", 0),
        .stage = .receive, .pipeline_index = 0, .pipeline_total = 1,
        .input_bytes = 1800, .output_bytes = 0, .next_state = null } });
    spine.emit(.{ .hook = .{ .envelope = env(a, 22, null, .completed, "10-receive", 4_000_000),
        .stage = .receive, .pipeline_index = 0, .pipeline_total = 1,
        .input_bytes = 1800, .output_bytes = 512, .next_state = "tool_exec" } });

    // ── tool_exec — tool invoked (nested under loop, not under a hook) ──────
    spine.emit(.{ .hook = .{ .envelope = env(a, 23, null, .invoked, "10-tool_exec", 0),
        .stage = .tool_exec, .pipeline_index = 0, .pipeline_total = 1,
        .input_bytes = 512, .output_bytes = 0, .next_state = null } });

    // bash tool — child of tool_exec hook id=23
    spine.emit(.{ .tool = .{ .envelope = env(a, 24, 23, .invoked, "bash", 0),
        .tool_name = "bash", .input_bytes = 80, .output_bytes = 0, .exit_code = 0 } });

    // bash calls an MCP while running — nested further id=24
    spine.emit(.{ .mcp = .{ .envelope = env(a, 25, 24, .invoked, "kotadb", 0),
        .server_name = "kotadb", .method = "search",
        .latency_ms = 0, .tokens_in = 0, .tokens_out = 0 } });
    spine.emit(.{ .mcp = .{ .envelope = env(a, 26, 24, .completed, "kotadb", 45_000_000),
        .server_name = "kotadb", .method = "search",
        .latency_ms = 45, .tokens_in = 0, .tokens_out = 0 } });

    spine.emit(.{ .tool = .{ .envelope = env(a, 27, 23, .completed, "bash", 320_000_000),
        .tool_name = "bash", .input_bytes = 80, .output_bytes = 2048, .exit_code = 0 } });

    spine.emit(.{ .hook = .{ .envelope = env(a, 28, null, .completed, "10-tool_exec", 325_000_000),
        .stage = .tool_exec, .pipeline_index = 0, .pipeline_total = 1,
        .input_bytes = 512, .output_bytes = 2048, .next_state = "tool_done" } });

    // ── tool_done → assemble (loop again) ───────────────────────────────────
    spine.emit(.{ .hook = .{ .envelope = env(a, 29, null, .invoked, "10-tool_done", 0),
        .stage = .tool_done, .pipeline_index = 0, .pipeline_total = 1,
        .input_bytes = 2048, .output_bytes = 0, .next_state = null } });
    spine.emit(.{ .hook = .{ .envelope = env(a, 30, null, .completed, "10-tool_done", 1_500_000),
        .stage = .tool_done, .pipeline_index = 0, .pipeline_total = 1,
        .input_bytes = 2048, .output_bytes = 2100, .next_state = "assemble" } });

    drainAndLog(&spine, "LOOP TURN — assemble→send→receive→tool_exec→tool_done");

    // Assertions
    try std.testing.expectEqual(@as(usize, 21), spine.count);

    // The provider completed with tool_calls stop reason
    var events: [64]Event = undefined;
    const n = spine.recent(&events);
    var found_provider_complete = false;
    for (events[0..n]) |e| {
        if (e == .provider) {
            const p = e.provider;
            if (p.envelope.phase == .completed) {
                try std.testing.expectEqualStrings("tool_calls", p.stop_reason);
                try std.testing.expectEqual(@as(u32, 47), p.stream_chunks);
                try std.testing.expectEqual(@as(u32, 380), p.ttfb_ms);
                found_provider_complete = true;
            }
        }
    }
    try std.testing.expect(found_provider_complete);

    // The MCP call is nested under bash (parent_id=24)
    for (events[0..n]) |e| {
        if (e == .mcp) {
            const m = e.mcp;
            if (m.envelope.phase == .completed) {
                try std.testing.expectEqual(@as(?u64, 24), m.envelope.parent_id);
                try std.testing.expectEqual(@as(u32, 45), m.latency_ms);
            }
        }
    }
}

// ---------------------------------------------------------------------------
// Test 3: Subagent spawn lifecycle
//
// Simulates a subagent being born, pulsing with progress events, and dying.
// depth=1 means it was spawned from the root session (not from another subagent).
// In the visualizer: a child organism entering the frame, pulsing, then fading.
// ---------------------------------------------------------------------------

test "lifecycle: subagent spawn — birth, pulse, death" {
    var gpa: std.heap.DebugAllocator(.{}) = .init;
    defer _ = gpa.deinit();
    const alloc = gpa.allocator();

    var session = try Session.init(alloc, "test-subagent");
    defer session.deinit();
    const a = session.allocator();

    var spine = try Spine.init(alloc, 256);
    defer spine.deinit();

    // Parent tool_exec hook spawns a subagent (parent_id = hook id=40)
    spine.emit(.{ .hook = .{ .envelope = env(a, 40, null, .invoked, "10-tool_exec", 0),
        .stage = .tool_exec, .pipeline_index = 0, .pipeline_total = 1,
        .input_bytes = 256, .output_bytes = 0, .next_state = null } });

    // Subagent born — child of hook id=40
    spine.emit(.{ .subagent = .{ .envelope = env(a, 41, 40, .invoked, "test-writer-agent", 0),
        .agent_id = "sub-001", .model = "claude-haiku-3-5",
        .turn_count = 0, .depth = 1 } });

    // Subagent pulses (progress) — turn_count increments each loop turn
    spine.emit(.{ .subagent = .{ .envelope = env(a, 42, 40, .progress, "test-writer-agent", 800_000_000),
        .agent_id = "sub-001", .model = "claude-haiku-3-5",
        .turn_count = 1, .depth = 1 } });
    spine.emit(.{ .subagent = .{ .envelope = env(a, 43, 40, .progress, "test-writer-agent", 1_600_000_000),
        .agent_id = "sub-001", .model = "claude-haiku-3-5",
        .turn_count = 2, .depth = 1 } });
    spine.emit(.{ .subagent = .{ .envelope = env(a, 44, 40, .progress, "test-writer-agent", 2_400_000_000),
        .agent_id = "sub-001", .model = "claude-haiku-3-5",
        .turn_count = 3, .depth = 1 } });

    // Subagent dies — completed, 3 turns lived
    spine.emit(.{ .subagent = .{ .envelope = env(a, 45, 40, .completed, "test-writer-agent", 3_100_000_000),
        .agent_id = "sub-001", .model = "claude-haiku-3-5",
        .turn_count = 3, .depth = 1 } });

    // Parent hook completes after subagent finishes
    spine.emit(.{ .hook = .{ .envelope = env(a, 46, null, .completed, "10-tool_exec", 3_150_000_000),
        .stage = .tool_exec, .pipeline_index = 0, .pipeline_total = 1,
        .input_bytes = 256, .output_bytes = 4096, .next_state = "tool_done" } });

    drainAndLog(&spine, "SUBAGENT — birth (turn=0) → 3 pulses → death");

    try std.testing.expectEqual(@as(usize, 7), spine.count);

    // Subagent at depth 1 — visual = one orbital ring out from center
    var events: [16]Event = undefined;
    const n = spine.recent(&events);
    for (events[0..n]) |e| {
        if (e == .subagent) {
            try std.testing.expectEqual(@as(u8, 1), e.subagent.depth);
        }
    }
}

// ---------------------------------------------------------------------------
// Test 4: Error path — hook fails, loop transitions to error stage
//
// The error stage fires with a distinct event signature.
// In the visualizer: dissonance chord. Different color. Different motion.
// ---------------------------------------------------------------------------

test "lifecycle: error path — hook failure → error stage" {
    var gpa: std.heap.DebugAllocator(.{}) = .init;
    defer _ = gpa.deinit();
    const alloc = gpa.allocator();

    var session = try Session.init(alloc, "test-error");
    defer session.deinit();
    const a = session.allocator();

    var spine = try Spine.init(alloc, 256);
    defer spine.deinit();

    // send stage starts fine
    spine.emit(.{ .hook = .{ .envelope = env(a, 50, null, .invoked, "10-send", 0),
        .stage = .send, .pipeline_index = 0, .pipeline_total = 1,
        .input_bytes = 2000, .output_bytes = 0, .next_state = null } });

    // provider fails
    spine.emit(.{ .provider = .{ .envelope = env(a, 51, 50, .invoked, "anthropic", 0),
        .provider_name = "anthropic", .model = "claude-sonnet-4-5",
        .prompt_tokens = 500, .completion_tokens = 0,
        .stream_chunks = 0, .ttfb_ms = 0, .stop_reason = "" } });
    spine.emit(.{ .provider = .{ .envelope = env(a, 52, 50, .errored, "anthropic", 5_000_000_000),
        .provider_name = "anthropic", .model = "claude-sonnet-4-5",
        .prompt_tokens = 500, .completion_tokens = 0,
        .stream_chunks = 0, .ttfb_ms = 0, .stop_reason = "error" } });

    // send hook errored
    spine.emit(.{ .hook = .{ .envelope = env(a, 53, null, .errored, "10-send", 5_000_500_000),
        .stage = .send, .pipeline_index = 0, .pipeline_total = 1,
        .input_bytes = 2000, .output_bytes = 0, .next_state = null } });

    // loop transitions to error stage
    spine.emit(.{ .hook = .{ .envelope = env(a, 54, null, .invoked, "10-error", 0),
        .stage = .@"error", .pipeline_index = 0, .pipeline_total = 1,
        .input_bytes = 0, .output_bytes = 0, .next_state = null } });
    spine.emit(.{ .hook = .{ .envelope = env(a, 55, null, .completed, "10-error", 200_000_000),
        .stage = .@"error", .pipeline_index = 0, .pipeline_total = 1,
        .input_bytes = 0, .output_bytes = 64, .next_state = null } });  // empty next_state = stop

    drainAndLog(&spine, "ERROR PATH — send failure → error stage → stop");

    try std.testing.expectEqual(@as(usize, 6), spine.count);

    // Confirm error events are present
    var events: [16]Event = undefined;
    const n = spine.recent(&events);
    var errored_count: usize = 0;
    for (events[0..n]) |e| {
        if (e.envelope().phase == .errored) errored_count += 1;
    }
    try std.testing.expectEqual(@as(usize, 2), errored_count); // provider + send hook
}

// ---------------------------------------------------------------------------
// Test 5: System shutdown — the final chord
//
// The session ends. The spine is drained one last time.
// In the visualizer: all active bands decay to silence. The organism's death.
// ---------------------------------------------------------------------------

test "lifecycle: system shutdown — final chord" {
    var gpa: std.heap.DebugAllocator(.{}) = .init;
    defer _ = gpa.deinit();
    const alloc = gpa.allocator();

    var session = try Session.init(alloc, "test-shutdown");
    defer session.deinit();
    const a = session.allocator();

    var spine = try Spine.init(alloc, 256);
    defer spine.deinit();

    // done stage — the final state
    spine.emit(.{ .hook = .{ .envelope = env(a, 60, null, .invoked, "10-done", 0),
        .stage = .done, .pipeline_index = 0, .pipeline_total = 1,
        .input_bytes = 128, .output_bytes = 0, .next_state = null } });
    spine.emit(.{ .hook = .{ .envelope = env(a, 61, null, .completed, "10-done", 50_000_000),
        .stage = .done, .pipeline_index = 0, .pipeline_total = 1,
        .input_bytes = 128, .output_bytes = 64, .next_state = null } }); // null = loop stops

    // Final telemetry flush event — a synthetic meta-event marking shutdown
    // This is the closing note. The spine emits this before session.deinit().
    spine.emit(.{ .command = .{ .envelope = env(a, 62, null, .completed, "constellation_zg.shutdown", 0),
        .command_name = "shutdown",
        .output_bytes = @as(u64, spine.count) * @sizeOf(u64), // bytes drained
        .exit_code = 0 } });

    drainAndLog(&spine, "SHUTDOWN — done stage → final flush");

    try std.testing.expectEqual(@as(usize, 3), spine.count);

    // The shutdown event is the last one emitted
    var events: [4]Event = undefined;
    _ = spine.recent(&events);
    const last = events[0]; // recent() returns newest-first
    try std.testing.expect(last == .command);
    try std.testing.expectEqualStrings("constellation_zg.shutdown", last.command.envelope.name);
}
