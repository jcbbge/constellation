const std = @import("std");
const builtin = @import("builtin");
const Session = @import("core/session.zig").Session;
const Spine = @import("core/spine.zig").Spine;
const spine_mod = @import("core/spine.zig");
const loop = @import("core/loop.zig");
const discovery = @import("core/discovery.zig");
const event_mod = @import("core/event.zig");
const Event = event_mod.Event;
const Phase = event_mod.Phase;

/// Log configuration.
/// Debug builds: all scopes at debug level.
/// Release builds: info and above only (debug compiled out entirely).
pub const std_options: std.Options = .{
    .log_level = if (builtin.mode == .Debug) .debug else .info,
};

pub fn main(init: std.process.Init) !void {
    var gpa: std.heap.DebugAllocator(.{}) = .init;
    defer _ = gpa.deinit();
    const allocator = gpa.allocator();

    // Session arena — owns all string memory for this stellar cycle.
    var session = try Session.init(allocator, "dev-boot", init.io);
    defer session.deinit();

    // Telemetry spine — fixed ring buffer.
    var spine = try Spine.init(allocator, Spine.DEFAULT_CAPACITY);
    defer spine.deinit();

    // --- BOOT EVENT --- The organism takes its first breath.
    emitSession(&spine, &session, .invoked, 0, 0, "");

    // Accretion — the opening note. Discovery pulse before ignition.
    const accretion = try discovery.accrete(&session, &spine);

    // --- IGNITION ---
    const result = loop.run(
        &session,
        &spine,
        .{ .max_turns = 100 },
        "{}",
    );

    // --- SHUTDOWN EVENT --- The organism exhales. Final chord.
    emitSession(
        &spine, &session,
        .completed,
        @intCast(@min(accretion.total, std.math.maxInt(u32))),
        @intCast(@min(spine.count, std.math.maxInt(u32))),
        @tagName(result),
    );

    // Drain spine to stderr — full execution trace, every event, chronological.
    var buf: [4096]u8 = undefined;
    var w = std.Io.File.stderr().writer(init.io, &buf);
    const writer = &w.interface;

    try writer.print("\n=== CONSTELLATION TELEMETRY DRAIN ===\n", .{});
    try writer.print("session:    {s}\n", .{session.id});
    try writer.print("result:     {s}\n", .{@tagName(result)});
    try writer.print("primitives: {d}\n", .{accretion.total});
    try writer.print("sources:    {d}\n", .{accretion.sources_walked});
    try writer.print("events:     {d}\n", .{spine.count});
    try writer.print("\n", .{});

    const events = try spine.since(allocator, 0);
    defer allocator.free(events);
    for (events) |e| {
        const env = e.envelope();
        try writer.print("  [{d:>4}] +{d:>10}ns  {s:<12} phase={s:<10} dur={d}ns  {s}\n", .{
            env.id,
            env.session_elapsed_ns,
            @tagName(e),
            @tagName(env.phase),
            env.duration_ns,
            env.name,
        });
    }
    try writer.print("\n=== END ===\n", .{});
    try writer.flush();
}

/// Emit a session lifecycle event to the spine.
/// phase=.invoked → boot (organism first breath)
/// phase=.completed → shutdown (organism final chord)
fn emitSession(
    spine: *Spine,
    session: *Session,
    phase: Phase,
    primitive_count: u32,
    total_events: u32,
    result: []const u8,
) void {
    const alloc = session.allocator();
    const ts_now = spine_mod.timestamp();
    const elapsed = if (ts_now >= session.start_ts) ts_now - session.start_ts else 0;
    const id_copy = alloc.dupe(u8, session.id) catch return;
    const result_copy = alloc.dupe(u8, result) catch return;
    spine.emit(.{ .session = .{
        .envelope = .{
            .id = spine.count,
            .parent_id = null,
            .phase = phase,
            .ts = ts_now,
            .duration_ns = 0,
            .session_elapsed_ns = elapsed,
            .name = id_copy,
        },
        .session_id = id_copy,
        .primitive_count = primitive_count,
        .total_events = total_events,
        .result = result_copy,
    } });
}
