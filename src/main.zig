const std = @import("std");
const builtin = @import("builtin");
const Session = @import("core/session.zig").Session;

/// Log configuration.
/// In Debug builds: all scopes at debug level.
/// In Release builds: info and above only (debug calls compiled out entirely).
pub const std_options: std.Options = .{
    .log_level = if (builtin.mode == .Debug) .debug else .info,
    // Per-scope overrides — dial individual subsystems up or down:
    // .log_scope_levels = &.{
    //     .{ .scope = .spine, .level = .warn },  // quiet the spine
    //     .{ .scope = .loop,  .level = .debug }, // verbose loop
    // },
};
const Spine = @import("core/spine.zig").Spine;
const loop = @import("core/loop.zig");
const discovery = @import("core/discovery.zig");

pub fn main(init: std.process.Init) !void {
    // DebugAllocator replaces GeneralPurposeAllocator in 0.16-dev.
    // Detects leaks on deinit. Safe to use in production builds too.
    var gpa: std.heap.DebugAllocator(.{}) = .init;
    defer _ = gpa.deinit();
    const allocator = gpa.allocator();

    // Session arena — owns all string memory for this run
    var session = try Session.init(allocator, "dev-boot", init.io);
    defer session.deinit();

    // Telemetry spine — fixed ring buffer, 4096 events
    var spine = try Spine.init(allocator, 4096);
    defer spine.deinit();

    // Accretion — the opening note. Discovery pulse before ignition.
    const accretion = try discovery.accrete(&session, &spine);

    // Run the loop
    const result = loop.run(
        &session,
        &spine,
        .{ .max_turns = 100 },
        "{}",
    );

    // Drain spine to stderr so we can see it during development
    var buf: [4096]u8 = undefined;
    var w = std.Io.File.stderr().writer(init.io, &buf);
    const writer = &w.interface;

    try writer.print("loop result: {s}\n", .{@tagName(result)});
    try writer.print("accretion: sources={d} primitives={d}\n", .{ accretion.sources_walked, accretion.total });
    try writer.print("spine events: {d}\n", .{spine.count});

    // Drain full spine — all events since session start, chronological order
    const events = try spine.since(allocator, 0);
    defer allocator.free(events);
    for (events) |e| {
        const env = e.envelope();
        try writer.print("  [id={d} elapsed={d}ns] {s} phase={s} dur={d}ns\n", .{
            env.id,
            env.session_elapsed_ns,
            env.name,
            @tagName(env.phase),
            env.duration_ns,
        });
    }

    try writer.flush();
}
