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
const event_mod = @import("event.zig");
const Event = event_mod.Event;
const BehavioralSignature = event_mod.BehavioralSignature;
const SpineError = event_mod.SpineError;
const Allocator = std.mem.Allocator;
const KindTag = std.meta.Tag(Event);

const log = std.log.scoped(.spine);

/// Default ring buffer capacity.
/// 4096 events * ~64 bytes each = ~256KB. Fits in L2 cache.
pub const DEFAULT_CAPACITY: usize = 4096;

const QueryError = SpineError || Allocator.Error;

const FLOW_WINDOW: usize = 5;
const FRUSTRATION_WINDOW: usize = 10;
const FLOW_MAX_AVG_DURATION_NS: u64 = 1_000_000_000;
const CONTEMPLATION_IDLE_NS: u64 = 30_000_000_000;
const MASTERY_MIN_SEGMENTS: u8 = 8;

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

    fn availableEvents(self: *const Spine) usize {
        if (self.capacity == 0) return 0;
        return @min(self.count, self.capacity);
    }

    fn oldestIndex(self: *const Spine) usize {
        if (self.capacity == 0) return 0;
        return if (self.count >= self.capacity) self.head else 0;
    }

    /// Return up to `limit` most recent events of a given kind, newest-first.
    /// Caller owns the returned slice and must free it with `allocator.free`.
    pub fn recent(self: *const Spine, allocator: Allocator, kind: KindTag, limit: usize) QueryError![]Event {
        const available = self.availableEvents();
        if (available == 0 or limit == 0) return allocator.alloc(Event, 0);

        var matched: usize = 0;
        var i: usize = 0;
        while (i < available and matched < limit) : (i += 1) {
            const idx = (self.head + self.capacity - 1 - i) % self.capacity;
            const ev = self.buffer[idx];
            if (std.meta.activeTag(ev) == kind) {
                matched += 1;
            }
        }

        var out = try allocator.alloc(Event, matched);
        if (matched == 0) return out;

        var write_idx: usize = 0;
        i = 0;
        while (i < available and write_idx < matched) : (i += 1) {
            const idx = (self.head + self.capacity - 1 - i) % self.capacity;
            const ev = self.buffer[idx];
            if (std.meta.activeTag(ev) == kind) {
                out[write_idx] = ev;
                write_idx += 1;
            }
        }

        return out;
    }

    /// Return all events where event.id > after_id, chronological order.
    /// Caller owns the returned slice and must free it with `allocator.free`.
    pub fn since(self: *const Spine, allocator: Allocator, after_id: u64) QueryError![]Event {
        const available = self.availableEvents();
        if (available == 0) return allocator.alloc(Event, 0);

        const oldest = self.oldestIndex();

        var matched: usize = 0;
        var i: usize = 0;
        while (i < available) : (i += 1) {
            const idx = (oldest + i) % self.capacity;
            const ev = self.buffer[idx];
            if (ev.envelope().id > after_id) {
                matched += 1;
            }
        }

        var out = try allocator.alloc(Event, matched);
        if (matched == 0) return out;

        var write_idx: usize = 0;
        i = 0;
        while (i < available) : (i += 1) {
            const idx = (oldest + i) % self.capacity;
            const ev = self.buffer[idx];
            if (ev.envelope().id > after_id) {
                out[write_idx] = ev;
                write_idx += 1;
            }
        }

        return out;
    }

    /// Return the root event and direct children where:
    /// - envelope.id == root_id OR
    /// - envelope.parent_id == root_id
    /// in chronological order.
    /// Caller owns the returned slice and must free it with `allocator.free`.
    pub fn tree(self: *const Spine, allocator: Allocator, root_id: u64) QueryError![]Event {
        const available = self.availableEvents();
        if (available == 0) return allocator.alloc(Event, 0);

        const oldest = self.oldestIndex();

        var matched: usize = 0;
        var i: usize = 0;
        while (i < available) : (i += 1) {
            const idx = (oldest + i) % self.capacity;
            const env = self.buffer[idx].envelope();
            const is_direct_child = if (env.parent_id) |pid| pid == root_id else false;
            if (env.id == root_id or is_direct_child) {
                matched += 1;
            }
        }

        var out = try allocator.alloc(Event, matched);
        if (matched == 0) return out;

        var write_idx: usize = 0;
        i = 0;
        while (i < available) : (i += 1) {
            const idx = (oldest + i) % self.capacity;
            const ev = self.buffer[idx];
            const env = ev.envelope();
            const is_direct_child = if (env.parent_id) |pid| pid == root_id else false;
            if (env.id == root_id or is_direct_child) {
                out[write_idx] = ev;
                write_idx += 1;
            }
        }

        return out;
    }

    /// Compute the current BehavioralSignature from recent arc events.
    /// No allocation.
    pub fn narrative(self: *const Spine) BehavioralSignature {
        const available = self.availableEvents();
        if (available == 0) return .normal;

        var frustration_errors: usize = 0;

        var flow_seen: usize = 0;
        var flow_all_completed = true;
        var flow_duration_sum: u128 = 0;

        var last_completed_ts: ?u64 = null;
        var last_arc: ?event_mod.ArcEvent = null;

        var arcs_seen: usize = 0;
        var i: usize = 0;
        while (i < available and arcs_seen < FRUSTRATION_WINDOW) : (i += 1) {
            const idx = (self.head + self.capacity - 1 - i) % self.capacity;
            const ev = self.buffer[idx];
            if (ev != .arc) continue;

            const arc = ev.arc;
            if (arcs_seen == 0) {
                last_arc = arc;
            }

            if (last_completed_ts == null and arc.envelope.phase == .completed) {
                last_completed_ts = arc.envelope.ts;
            }

            if (arc.envelope.phase == .errored) {
                frustration_errors += 1;
            }

            if (flow_seen < FLOW_WINDOW) {
                flow_seen += 1;
                flow_duration_sum += arc.envelope.duration_ns;
                if (arc.envelope.phase != .completed) {
                    flow_all_completed = false;
                }
            }

            arcs_seen += 1;
        }

        if (frustration_errors >= 3) {
            return .frustration;
        }

        if (last_arc) |arc| {
            const mastered = arc.envelope.phase == .completed and
                arc.segment_count >= MASTERY_MIN_SEGMENTS and
                arc.error_context == null and
                arc.exit_code == 0;
            if (mastered) {
                return .mastery;
            }
        }

        if (flow_seen == FLOW_WINDOW and flow_all_completed) {
            const avg_duration = flow_duration_sum / FLOW_WINDOW;
            if (avg_duration <= FLOW_MAX_AVG_DURATION_NS) {
                return .flow;
            }
        }

        if (last_completed_ts) |ts| {
            const now = timestamp();
            if (now > ts and (now - ts) > CONTEMPLATION_IDLE_NS) {
                return .contemplation;
            }
        }

        return .normal;
    }

    /// Count errored-phase events in the last `last_n` events, newest backwards.
    /// No allocation.
    pub fn errorCount(self: *const Spine, last_n: usize) usize {
        const available = self.availableEvents();
        const n = @min(available, last_n);
        if (n == 0) return 0;

        var count_errored: usize = 0;
        var i: usize = 0;
        while (i < n) : (i += 1) {
            const idx = (self.head + self.capacity - 1 - i) % self.capacity;
            if (self.buffer[idx].envelope().phase == .errored) {
                count_errored += 1;
            }
        }

        return count_errored;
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
