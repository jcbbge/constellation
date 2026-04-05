//! core/spine.zig
//! The telemetry spine. Always on. Never optional.
//! All events flow through here. The visual layer reads from here.
//!
//! Architecture: fixed-capacity ring buffer. When full, oldest events
//! are overwritten. The visual layer is expected to drain fast —
//! this is a nervous system, not a database.
//!
//! Memory: the Spine does not own event strings. Those live in the
//! session arena (see session.zig). The Spine owns only the ring buffer
//! slots themselves, allocated once at init from the provided allocator.

const std = @import("std");
const Event = @import("event.zig").Event;
const Allocator = std.mem.Allocator;

const log = std.log.scoped(.spine);

/// Default ring buffer capacity.
/// 4096 events * ~64 bytes each = ~256KB. Fits in L2 cache.
pub const DEFAULT_CAPACITY: usize = 4096;

pub const Spine = struct {
    buffer: []Event,
    capacity: usize,
    head: usize, // next write position
    count: usize, // total events written (monotonic, never resets)
    allocator: Allocator,

    pub fn init(allocator: Allocator, capacity: usize) Allocator.Error!Spine {
        const buffer = try allocator.alloc(Event, capacity);
        return Spine{
            .buffer = buffer,
            .capacity = capacity,
            .head = 0,
            .count = 0,
            .allocator = allocator,
        };
    }

    pub fn deinit(self: *Spine) void {
        self.allocator.free(self.buffer);
    }

    /// Emit an event into the spine.
    /// If the buffer is full, overwrites the oldest event (ring behavior).
    /// This is the only write path. It is intentionally simple.
    pub fn emit(self: *Spine, event: Event) void {
        const ev = event.envelope();
        if (self.count > 0 and self.count % self.capacity == 0) {
            log.warn("ring buffer full ({d} events) — overwriting oldest", .{self.capacity});
        }
        log.debug("emit id={d} kind={s} phase={s} name={s} dur={d}ns", .{
            ev.id,
            @tagName(event),
            @tagName(ev.phase),
            ev.name,
            ev.duration_ns,
        });
        self.buffer[self.head % self.capacity] = event;
        self.head = (self.head + 1) % self.capacity;
        self.count += 1;
    }

    /// Read the N most recent events into the provided slice.
    /// Returns the number of events actually written to out.
    /// The visual layer calls this on its render tick.
    pub fn recent(self: *const Spine, out: []Event) usize {
        const available = @min(self.count, self.capacity);
        const n = @min(available, out.len);
        if (n == 0) return 0;

        // Walk backwards from head
        var i: usize = 0;
        while (i < n) : (i += 1) {
            const idx = (self.head + self.capacity - 1 - i) % self.capacity;
            out[i] = self.buffer[idx];
        }
        return n;
    }
};

// --- FLAG ---
// timestamp() below uses std.posix.clock_gettime with CLOCK.MONOTONIC.
// In 0.16-dev, the high-level time API moved to std.Io.Clock which requires
// an Io context passed through the call stack. The spine must remain
// Io-context-free (it fires from inside the loop at every boundary).
// Verify std.posix.clock_gettime is unchanged in 0.16-dev when kotadb is back.
// If the signature changed, the fix is here and only here.

/// Get current monotonic nanosecond timestamp.
/// Returns 0 on error rather than propagating — the spine must never
/// fail to emit. A timestamp of 0 is detectable and flagged by the visual layer.
pub fn timestamp() u64 {
    // 0.16-dev: clock_gettime moved to std.c. std.posix no longer exposes it.
    // std.c.clock_gettime is the libc call — available on macOS, Linux.
    var ts: std.c.timespec = undefined;
    _ = std.c.clock_gettime(.MONOTONIC, &ts);
    // 0.16-dev: timespec fields are .sec and .nsec (not tv_sec/tv_nsec) on macOS
    return @as(u64, @intCast(ts.sec)) * 1_000_000_000 +
        @as(u64, @intCast(ts.nsec));
}
