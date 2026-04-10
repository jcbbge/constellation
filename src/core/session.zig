//! core/session.zig
//! Session arena — owns all string memory and the Io context for one stellar cycle.
//!
//! A stellar cycle is one breath of the organism: boot → accrete → ignite → supernova.
//! Everything that runs in that breath uses the session's arena and its Io substrate.
//!
//! Io lives here because:
//!   - Every filesystem op in 0.16-dev requires Io (openDir, iterate, process.Child)
//!   - Session already flows to accrete(), traverseArc(), and the spine emit path
//!   - A session IS the runtime context — Io is its sensory apparatus, not a separate concern
//!   - No threading noise: callers ask session.io, not a separate parameter chain
//!
//! Memory: one arena.deinit() at session end frees all strings. No individual frees.
//! Io: provided by main() from std.process.Init.io (the Threaded implementation on macOS).
//!
//! Analogy: the studio session tape reel. Everything records to the same reel.
//! When the session ends, you archive the reel. You don't splice out individual notes.

const std = @import("std");
const Allocator = std.mem.Allocator;

const log = std.log.scoped(.session);

pub const Session = struct {
    id: []const u8,
    arena: std.heap.ArenaAllocator,
    /// Monotonic session start timestamp in nanoseconds.
    /// Used by telemetry envelope.session_elapsed_ns calculations.
    start_ts: u64,
    /// The Io substrate for this stellar cycle.
    /// All filesystem ops (openDir, iterate, process.Child) route through here.
    /// Set once at init from std.process.Init.io. Never changes mid-session.
    io: std.Io,
    /// Initialize a session with a given ID and Io substrate.
    /// The ID string is duped into the arena — the caller does not need
    /// to keep the original alive.
    pub fn init(gpa: Allocator, id: []const u8, io: std.Io) Allocator.Error!Session {
        var arena = std.heap.ArenaAllocator.init(gpa);
        const alloc = arena.allocator();
        const id_copy = try alloc.dupe(u8, id);
        log.info("session init: id={s}", .{id_copy});
        return Session{
            .id = id_copy,
            .arena = arena,
            .start_ts = timestampNs(),
            .io = io,
        };
    }

    /// Returns the session's allocator. Use this for all string copies
    /// that need to survive beyond the current stack frame.
    pub fn allocator(self: *Session) Allocator {
        return self.arena.allocator();
    }

    /// End the session. Frees all memory allocated through session.allocator().
    /// After this call, all []const u8 slices from this session are invalid.
    /// Io is not owned by Session — do not close it here.
    pub fn deinit(self: *Session) void {
        log.info("session deinit: id={s}", .{self.id});
        self.arena.deinit();
    }
};

fn timestampNs() u64 {
    var ts: std.c.timespec = undefined;
    _ = std.c.clock_gettime(.MONOTONIC, &ts);
    return @as(u64, @intCast(ts.sec)) * 1_000_000_000 +
        @as(u64, @intCast(ts.nsec));
}
