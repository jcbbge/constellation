//! core/session.zig
//! Session arena — owns all string memory for the lifetime of one agent run.
//!
//! Every []const u8 in every Event, every Primitive, every state transition
//! is allocated here. One arena.deinit() at session end frees everything.
//! No individual free() calls. No leaks possible at the session boundary.
//!
//! Analogy: the studio session tape reel. Everything records to the same reel.
//! When the session ends, you archive the reel. You don't splice out individual notes.

const std = @import("std");
const Allocator = std.mem.Allocator;

const log = std.log.scoped(.session);

pub const Session = struct {
    id: []const u8,
    arena: std.heap.ArenaAllocator,

    /// Initialize a session with a given ID.
    /// The ID string is duped into the arena — the caller does not need
    /// to keep the original alive.
    pub fn init(gpa: Allocator, id: []const u8) Allocator.Error!Session {
        var arena = std.heap.ArenaAllocator.init(gpa);
        const alloc = arena.allocator();
        const id_copy = try alloc.dupe(u8, id);
        log.info("session init: id={s}", .{id_copy});
        return Session{
            .id = id_copy,
            .arena = arena,
        };
    }

    /// Returns the session's allocator. Use this for all string copies
    /// that need to survive beyond the current stack frame.
    pub fn allocator(self: *Session) Allocator {
        return self.arena.allocator();
    }

    /// End the session. Frees all memory allocated through session.allocator().
    /// After this call, all []const u8 slices from this session are invalid.
    pub fn deinit(self: *Session) void {
        log.info("session deinit: id={s}", .{self.id});
        self.arena.deinit();
    }
};
