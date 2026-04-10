//! core/discovery.zig
//! The accretion layer. The organism becoming aware of itself at boot.
//!
//! Accretion is the first phase of the stellar cycle: the system reads what it
//! is allowed to read from the environment before ignition. Every primitive found
//! emits a `discovered` event to the spine immediately — this is the opening note,
//! the discovery pulse. The visual layer uses it to light up all known primitives
//! at session start, before any invocations fire.
//!
//! Observability is absolute. Every beat of the walk is visible:
//!   - Entering a source directory
//!   - Finding a primitive entry
//!   - Traversing into a subdirectory
//!   - Exiting a source (with total count from that source)
//!   - Grand total across all sources
//!
//! Source layout (mirrors harness HARNESS_SOURCES convention):
//!   <source>/arc/<stage>/      — arc segment executables, sorted by numeric prefix
//!   <source>/tools/            — tool executables
//!   <source>/skills/           — skill markdown files (*.md)
//!   <source>/commands/         — command executables
//!   <source>/providers/        — provider executables or .conf files
//!   <source>/stars/            — star definition files
//!   <source>/registry.json     — MCP server registry
//!
//! Primitive differences live here. By the time a primitive crosses into the loop,
//! it has already emitted a `discovered` event and the union is consumed.
//!
//! --- GATE STUB ---
//! The Gate is the permissioning layer for arc dispatch. It is not yet implemented.
//! When active, the Gate intercepts traverseArc() before segment execution and
//! emits a spine event requesting user authorization. The response (allow/deny/always)
//! is also a spine event — the Concierge narrates both.
//!
//! Gate policy will be configurable per arc, per kind, or globally:
//!   .allow         — proceed silently (default)
//!   .prompt_once   — ask once per session, remember the answer
//!   .prompt_always — ask every invocation
//!   .deny          — never execute
//!
//! FLAG: Gate implementation pending. Stub is in loop.zig at the traverseArc()
//! call site. The policy type and spine event definitions belong in this file
//! or a dedicated core/gate.zig once the shape is clear.

const std = @import("std");
const Allocator = std.mem.Allocator;
const Session = @import("session.zig").Session;
const Spine = @import("spine.zig").Spine;
const spine_mod = @import("spine.zig");
const event_mod = @import("event.zig");
const Event = event_mod.Event;
const Envelope = event_mod.Envelope;
const Phase = event_mod.Phase;
const Stage = event_mod.Stage;

const log = std.log.scoped(.discovery);

// ---------------------------------------------------------------------------
// Primitive — accretion-layer representation
// ---------------------------------------------------------------------------

/// Accretion-layer representation of a discovered primitive.
/// Strings point into the session arena.
///
/// The tag set mirrors Event's union tags — every kind discoverable here
/// has a corresponding Event variant in the spine.
pub const Primitive = union(enum) {
    arc: Arc,
    tool: Tool,
    skill: Skill,
    command: Command,
    star: Star,
    rule: Rule,
    mcp: Mcp,
    plugin: Plugin,
    provider: Provider,

    /// An arc segment — one executable in arc/<stage>/.
    /// Segments are sorted by numeric prefix and chain as a pipeline.
    pub const Arc = struct {
        name: []const u8,
        /// Absolute path to the segment executable.
        path: []const u8,
        stage: Stage,
        /// Numeric sort prefix (e.g. 10, 20, 50).
        segment_index: u8,
    };

    pub const Tool = struct {
        name: []const u8,
        path: []const u8,
    };

    pub const Skill = struct {
        name: []const u8,
        path: []const u8,
        // Content is loaded on invocation, not at discovery time.
    };

    pub const Command = struct {
        name: []const u8,
        path: []const u8,
    };

    /// A star — a child organism with its own stellar cycle.
    pub const Star = struct {
        name: []const u8,
        path: []const u8,
        /// Role identifier (e.g. "vega", "cassiopeia", "anonymous").
        role: []const u8,
    };

    pub const Rule = struct {
        name: []const u8,
        path: []const u8,
    };

    pub const Mcp = struct {
        name: []const u8,
        url: []const u8,
        port: u16,
    };

    pub const Plugin = struct {
        name: []const u8,
        path: []const u8,
    };

    pub const Provider = struct {
        name: []const u8,
        path: []const u8,
        /// Protocol this provider implements (e.g. "anthropic", "openai").
        protocol: []const u8,
    };

    /// Extract the name regardless of variant.
    pub fn name(self: Primitive) []const u8 {
        return switch (self) {
            inline else => |p| p.name,
        };
    }
};

// ---------------------------------------------------------------------------
// AccretionResult — what accrete() returns
// ---------------------------------------------------------------------------

pub const AccretionResult = struct {
    /// All discovered primitives, allocated into the session arena.
    primitives: []Primitive,
    /// Total count of discovered primitives across all sources.
    total: usize,
    /// Number of sources walked (including empty ones).
    sources_walked: usize,
};

// ---------------------------------------------------------------------------
// accrete() — the opening note
// ---------------------------------------------------------------------------

/// Walk all sources in HARNESS_SOURCES and emit a `discovered` event for
/// every primitive found. Returns all discovered primitives.
///
/// If HARNESS_SOURCES is absent or empty, returns an empty result silently —
/// the organism boots with no primitives, the loop runs but no arcs fire.
///
/// Every beat of the walk emits a log line. The spine receives one event per
/// primitive at phase=discovered. Counts are logged at source exit and grand total.
///
/// All returned strings point into session.allocator(). Do not free individually.
pub fn accrete(session: *Session, spine: *Spine) Allocator.Error!AccretionResult {
    const alloc = session.allocator();
    // 0.16-dev: std.ArrayList(T) is unmanaged Aligned(T) — alloc passed per-call.
    var primitives: std.ArrayList(Primitive) = .empty;
    var sources_walked: usize = 0;

    // Read HARNESS_SOURCES — colon-separated list of source directories.
    // Using init.environ_map would require passing it through, but the env
    // var model uses std.posix.getenv which still works in 0.16-dev for
    // simple POSIX env reads without Io context.
    // std.posix.getenv removed in 0.16-dev — use std.c.getenv directly.
    const sources_env_c = std.c.getenv("HARNESS_SOURCES");
    const sources_env: []const u8 = if (sources_env_c) |s| std.mem.span(s) else "";

    if (sources_env.len == 0) {
        log.info("accretion: HARNESS_SOURCES not set — no sources to walk", .{});
        return AccretionResult{
            .primitives = try primitives.toOwnedSlice(alloc),
            .total = 0,
            .sources_walked = 0,
        };
    }

    log.info("accretion: HARNESS_SOURCES={s}", .{sources_env});

    // Walk each colon-separated source.
    var source_iter = std.mem.splitScalar(u8, sources_env, ':');
    while (source_iter.next()) |source_path| {
        if (source_path.len == 0) continue;
        sources_walked += 1;
        const count_before = primitives.items.len;

        log.info("accretion: entering source [{d}] {s}", .{ sources_walked, source_path });
        emitAccretionMarker(spine, session, source_path, .invoked);

        // Walk this source — errors are logged but don't abort the whole accretion.
        walkSource(session, spine, source_path, &primitives) catch |err| {
            log.warn("accretion: source walk error src={s} err={s}", .{ source_path, @errorName(err) });
        };

        const found = primitives.items.len - count_before;
        log.info("accretion: exiting source {s} found={d}", .{ source_path, found });
        emitAccretionMarker(spine, session, source_path, .completed);
    }

    const total = primitives.items.len;
    log.info("accretion: complete sources={d} total_primitives={d}", .{ sources_walked, total });

    return AccretionResult{
        .primitives = try primitives.toOwnedSlice(alloc),
        .total = total,
        .sources_walked = sources_walked,
    };
}

// ---------------------------------------------------------------------------
// walkSource — walk one source directory
// ---------------------------------------------------------------------------

fn walkSource(
    session: *Session,
    spine: *Spine,
    source_path: []const u8,
    out: *std.ArrayList(Primitive),
) !void {
    const io = session.io;
    const alloc = session.allocator();

    // Open the source root.
    const source_dir = std.Io.Dir.openDirAbsolute(io, source_path, .{ .access_sub_paths = true }) catch |err| {
        log.warn("accretion: cannot open source dir={s} err={s}", .{ source_path, @errorName(err) });
        return;
    };
    // Note: source_dir is not closed — it was opened without .iterate, used only for openDir calls.
    // Subdirs opened below carry .iterate and are closed after walking.

    // Walk each known subdirectory kind.
    try walkKind(session, spine, source_dir, source_path, "tools", out, .tool);
    try walkKind(session, spine, source_dir, source_path, "skills", out, .skill);
    try walkKind(session, spine, source_dir, source_path, "commands", out, .command);
    try walkKind(session, spine, source_dir, source_path, "providers", out, .provider);
    try walkKind(session, spine, source_dir, source_path, "stars", out, .star);
    try walkArcRoot(session, spine, source_dir, source_path, out);

    // Parse registry.json for MCPs.
    try walkRegistry(session, spine, source_dir, source_path, alloc, out);
}

// ---------------------------------------------------------------------------
// Primitive kind tag (for walkKind dispatch)
// ---------------------------------------------------------------------------

const PrimitiveKind = enum { tool, skill, command, provider, star, rule };

// ---------------------------------------------------------------------------
// walkKind — walk a flat subdirectory for one primitive kind
// ---------------------------------------------------------------------------

fn walkKind(
    session: *Session,
    spine: *Spine,
    source_dir: std.Io.Dir,
    source_path: []const u8,
    subdir_name: []const u8,
    out: *std.ArrayList(Primitive),
    kind: PrimitiveKind,
) !void {
    const io = session.io;
    const alloc = session.allocator();

    var sub = source_dir.openDir(io, subdir_name, .{ .iterate = true }) catch |err| switch (err) {
        error.FileNotFound, error.NotDir => return, // absent — nominal
        else => {
            log.debug("accretion: {s}/{s} open error={s}", .{ source_path, subdir_name, @errorName(err) });
            return;
        },
    };
    defer sub.close(io);

    log.debug("accretion: traversing {s}/{s}", .{ source_path, subdir_name });

    var it = sub.iterate();
    while (try it.next(io)) |entry| {
        if (entry.kind != .file and entry.kind != .sym_link) continue;

        const entry_name = try alloc.dupe(u8, entry.name);
        const full_path = try std.fmt.allocPrint(alloc, "{s}/{s}/{s}", .{ source_path, subdir_name, entry.name });

        log.debug("accretion: found {s} name={s}", .{ @tagName(kind), entry_name });

        const primitive = buildPrimitive(kind, entry_name, full_path, alloc) catch continue;
        try out.append(alloc, primitive);

        emitDiscovered(spine, session, primitive);
    }
}

// ---------------------------------------------------------------------------
// walkArcRoot — walk arc/<stage>/ directories
// ---------------------------------------------------------------------------

fn walkArcRoot(
    session: *Session,
    spine: *Spine,
    source_dir: std.Io.Dir,
    source_path: []const u8,
    out: *std.ArrayList(Primitive),
) !void {
    const io = session.io;
    const alloc = session.allocator();

    var arc_root = source_dir.openDir(io, "arc", .{ .iterate = true }) catch |err| switch (err) {
        error.FileNotFound, error.NotDir => return,
        else => return,
    };
    defer arc_root.close(io);

    log.debug("accretion: traversing {s}/arc", .{source_path});

    // Each entry in arc/ is a stage name (directory).
    var stage_it = arc_root.iterate();
    while (try stage_it.next(io)) |stage_entry| {
        if (stage_entry.kind != .directory) continue;

        const stage = parseStage(stage_entry.name) orelse {
            log.debug("accretion: unknown arc stage name={s} skipping", .{stage_entry.name});
            continue;
        };

        log.debug("accretion: traversing arc stage={s}", .{stage_entry.name});

        var stage_dir = arc_root.openDir(io, stage_entry.name, .{ .iterate = true }) catch continue;
        defer stage_dir.close(io);

        // Each entry in arc/<stage>/ is a segment executable.
        var seg_it = stage_dir.iterate();
        while (try seg_it.next(io)) |seg_entry| {
            if (seg_entry.kind != .file and seg_entry.kind != .sym_link) continue;

            const segment_index = parseSegmentIndex(seg_entry.name);
            const seg_name = try alloc.dupe(u8, seg_entry.name);
            const seg_path = try std.fmt.allocPrint(alloc, "{s}/arc/{s}/{s}", .{
                source_path, stage_entry.name, seg_entry.name,
            });

            log.debug("accretion: found arc stage={s} segment={s} idx={d}", .{
                stage_entry.name, seg_name, segment_index,
            });

            const primitive = Primitive{ .arc = .{
                .name = seg_name,
                .path = seg_path,
                .stage = stage,
                .segment_index = segment_index,
            } };
            try out.append(alloc, primitive);
            emitDiscovered(spine, session, primitive);
        }
    }
}

// ---------------------------------------------------------------------------
// walkRegistry — parse registry.json for MCP servers
// ---------------------------------------------------------------------------

fn walkRegistry(
    session: *Session,
    spine: *Spine,
    source_dir: std.Io.Dir,
    source_path: []const u8,
    alloc: Allocator,
    out: *std.ArrayList(Primitive),
) !void {
    const io = session.io;

    // Open registry.json — std.Io.Dir.openFile(io, sub_path, options)
    var reg_file = source_dir.openFile(io, "registry.json", .{}) catch |err| switch (err) {
        error.FileNotFound, error.IsDir => return,
        else => return,
    };
    defer reg_file.close(io);

    // Read full contents into arena.
    // File.reader returns a File.Reader (not std.Io.Reader directly).
    // We use a stack buffer and the Reader's allocRemaining via the interface.
    var read_buf: [4096]u8 = undefined;
    var file_reader = reg_file.reader(io, &read_buf);
    const content = file_reader.interface.allocRemaining(alloc, .unlimited) catch |err| {
        log.warn("accretion: registry.json read error src={s} err={s}", .{ source_path, @errorName(err) });
        return;
    };

    log.debug("accretion: parsing registry.json src={s} bytes={d}", .{ source_path, content.len });

    parseRegistryJson(session, spine, content, source_path, alloc, out) catch |err| {
        log.warn("accretion: registry.json parse error src={s} err={s}", .{ source_path, @errorName(err) });
    };
}

/// Minimal registry.json parser — extracts MCP server entries.
/// Reads "name", "url", "port" from the "servers" array.
fn parseRegistryJson(
    session: *Session,
    spine: *Spine,
    content: []const u8,
    source_path: []const u8,
    alloc: Allocator,
    out: *std.ArrayList(Primitive),
) !void {
    _ = source_path;

    const parsed = std.json.parseFromSlice(std.json.Value, alloc, content, .{}) catch return;
    defer parsed.deinit();

    const root = parsed.value;
    const servers = switch (root) {
        .object => |obj| obj.get("servers") orelse return,
        else => return,
    };

    const arr = switch (servers) {
        .array => |a| a,
        else => return,
    };

    for (arr.items) |item| {
        const obj = switch (item) {
            .object => |o| o,
            else => continue,
        };

        const name_val = obj.get("name") orelse continue;
        const url_val = obj.get("url") orelse obj.get("address") orelse continue;
        const port_val = obj.get("port") orelse continue;

        const srv_name = switch (name_val) {
            .string => |s| try alloc.dupe(u8, s),
            else => continue,
        };
        const srv_url = switch (url_val) {
            .string => |s| try alloc.dupe(u8, s),
            else => continue,
        };
        const srv_port: u16 = switch (port_val) {
            .integer => |n| @intCast(@min(n, 65535)),
            else => continue,
        };

        log.debug("accretion: found mcp name={s} port={d}", .{ srv_name, srv_port });

        const primitive = Primitive{ .mcp = .{
            .name = srv_name,
            .url = srv_url,
            .port = srv_port,
        } };
        try out.append(alloc, primitive);
        emitDiscovered(spine, session, primitive);
    }
}

// ---------------------------------------------------------------------------
// Spine emission helpers
// ---------------------------------------------------------------------------

/// Emit a discovered event for a primitive. The opening note.
/// Emits the CORRECT event kind for each primitive type — a discovered tool
/// emits a ToolEvent, a discovered skill emits a SkillEvent, etc.
/// This is critical: spine.recent(alloc, .tool, n) must return discovered tools.
fn emitDiscovered(spine: *Spine, session: *Session, primitive: Primitive) void {
    const alloc = session.allocator();
    const ts_now = spine_mod.timestamp();
    const elapsed = if (ts_now >= session.start_ts) ts_now - session.start_ts else 0;
    const pname = alloc.dupe(u8, primitive.name()) catch return;
    const id = spine.count;

    switch (primitive) {
        .arc => |a| spine.emit(.{ .arc = .{
            .envelope = .{
                .id = id, .parent_id = null, .phase = .discovered,
                .ts = ts_now, .duration_ns = 0, .session_elapsed_ns = elapsed,
                .name = pname,
            },
            .stage = a.stage,
            .segment_index = a.segment_index,
            .segment_count = 0,
            .input_bytes = 0, .output_bytes = 0, .exit_code = 0,
            .next_state = null, .error_context = null,
            .behavioral_signature = .normal, .progress_kind = null,
        } }),
        .tool => spine.emit(.{ .tool = .{
            .envelope = .{
                .id = id, .parent_id = null, .phase = .discovered,
                .ts = ts_now, .duration_ns = 0, .session_elapsed_ns = elapsed,
                .name = pname,
            },
            .tool_name = pname,
            .input_bytes = 0, .output_bytes = 0, .exit_code = 0,
            .error_context = null, .progress_kind = null,
        } }),
        .skill => |s| {
            const sname = alloc.dupe(u8, s.name) catch return;
            spine.emit(.{ .skill = .{
                .envelope = .{
                    .id = id, .parent_id = null, .phase = .discovered,
                    .ts = ts_now, .duration_ns = 0, .session_elapsed_ns = elapsed,
                    .name = pname,
                },
                .skill_name = sname,
                .content_bytes = 0,
                .injection_target = "system",
                .error_context = null,
            } });
        },
        .command => |c| {
            const cname = alloc.dupe(u8, c.name) catch return;
            spine.emit(.{ .command = .{
                .envelope = .{
                    .id = id, .parent_id = null, .phase = .discovered,
                    .ts = ts_now, .duration_ns = 0, .session_elapsed_ns = elapsed,
                    .name = pname,
                },
                .command_name = cname,
                .output_bytes = 0, .exit_code = 0,
                .error_context = null,
            } });
        },
        .provider => |p| {
            const proto = alloc.dupe(u8, p.protocol) catch return;
            spine.emit(.{ .provider = .{
                .envelope = .{
                    .id = id, .parent_id = null, .phase = .discovered,
                    .ts = ts_now, .duration_ns = 0, .session_elapsed_ns = elapsed,
                    .name = pname,
                },
                .provider_name = pname,
                .model = proto,
                .prompt_tokens = 0, .completion_tokens = 0,
                .stream_chunks = 0, .ttfb_ms = 0,
                .stop_reason = "discovered",
                .error_context = null,
            } });
        },
        .star => |s| {
            const role = alloc.dupe(u8, s.role) catch return;
            spine.emit(.{ .star = .{
                .envelope = .{
                    .id = id, .parent_id = null, .phase = .discovered,
                    .ts = ts_now, .duration_ns = 0, .session_elapsed_ns = elapsed,
                    .name = pname,
                },
                .star_id = pname,
                .role = role,
                .model = "unknown",
                .cycle_count = 0, .depth = 0,
                .error_context = null,
            } });
        },
        .mcp => |m| {
            const url = alloc.dupe(u8, m.url) catch return;
            spine.emit(.{ .mcp = .{
                .envelope = .{
                    .id = id, .parent_id = null, .phase = .discovered,
                    .ts = ts_now, .duration_ns = 0, .session_elapsed_ns = elapsed,
                    .name = pname,
                },
                .server_name = pname,
                .method = url,
                .latency_ms = m.port,
                .tokens_in = 0, .tokens_out = 0,
                .error_context = null,
            } });
        },
        .rule => |r| {
            const rname = alloc.dupe(u8, r.name) catch return;
            spine.emit(.{ .rule = .{
                .envelope = .{
                    .id = id, .parent_id = null, .phase = .discovered,
                    .ts = ts_now, .duration_ns = 0, .session_elapsed_ns = elapsed,
                    .name = pname,
                },
                .rule_name = rname,
                .matched_path = pname,
                .content_bytes = 0,
                .error_context = null,
            } });
        },
        .plugin => |p| {
            const plname = alloc.dupe(u8, p.name) catch return;
            spine.emit(.{ .plugin = .{
                .envelope = .{
                    .id = id, .parent_id = null, .phase = .discovered,
                    .ts = ts_now, .duration_ns = 0, .session_elapsed_ns = elapsed,
                    .name = pname,
                },
                .plugin_name = plname,
                .trigger_event = "discovered",
                .payload_bytes = 0,
                .error_context = null,
            } });
        },
    }
}

/// Emit a source-level accretion boundary marker.
/// invoked = entering source, completed = exiting source.
/// Uses .sources stage so visual layer can distinguish from primitive events.
fn emitAccretionMarker(spine: *Spine, session: *Session, source_path: []const u8, phase: Phase) void {
    const alloc = session.allocator();
    const ts_now = spine_mod.timestamp();
    const elapsed = if (ts_now >= session.start_ts) ts_now - session.start_ts else 0;
    const label = std.fmt.allocPrint(alloc, "ac:{s}", .{source_path}) catch return;
    spine.emit(.{ .arc = .{
        .envelope = .{
            .id = spine.count, .parent_id = null, .phase = phase,
            .ts = ts_now, .duration_ns = 0, .session_elapsed_ns = elapsed,
            .name = label,
        },
        .stage = .sources,
        .segment_index = 0, .segment_count = 0,
        .input_bytes = 0, .output_bytes = 0, .exit_code = 0,
        .next_state = null, .error_context = null,
        .behavioral_signature = .normal, .progress_kind = null,
    } });
}

// ---------------------------------------------------------------------------
// Helpers — name/path/stage/index parsing
// ---------------------------------------------------------------------------

fn buildPrimitive(kind: PrimitiveKind, entry_name: []const u8, full_path: []const u8, alloc: Allocator) !Primitive {
    _ = alloc;
    return switch (kind) {
        .tool => Primitive{ .tool = .{ .name = entry_name, .path = full_path } },
        .skill => Primitive{ .skill = .{ .name = entry_name, .path = full_path } },
        .command => Primitive{ .command = .{ .name = entry_name, .path = full_path } },
        .provider => Primitive{ .provider = .{ .name = entry_name, .path = full_path, .protocol = "unknown" } },
        .star => Primitive{ .star = .{ .name = entry_name, .path = full_path, .role = "anonymous" } },
        .rule => Primitive{ .rule = .{ .name = entry_name, .path = full_path } },
    };
}

/// Map a Stage to an arc/discovery stage for spine emission.
/// For non-arc primitives we use .sources as a neutral stage.
fn primitiveStage(primitive: Primitive) Stage {
    return switch (primitive) {
        .arc => |a| a.stage,
        else => .sources,
    };
}

/// Parse a stage name string to a Stage enum value.
fn parseStage(name: []const u8) ?Stage {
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
        if (std.mem.eql(u8, name, pair[0])) return pair[1];
    }
    return null;
}

/// Parse the numeric prefix from a segment name (e.g. "10-assemble" → 10).
/// Returns 0 if no numeric prefix is found.
fn parseSegmentIndex(name: []const u8) u8 {
    var i: usize = 0;
    while (i < name.len and name[i] >= '0' and name[i] <= '9') : (i += 1) {}
    if (i == 0) return 0;
    return std.fmt.parseInt(u8, name[0..i], 10) catch 0;
}

// ---------------------------------------------------------------------------
// openFile helper — opens a file relative to a Dir
// ---------------------------------------------------------------------------
// std.Io.Dir does not expose openFile directly in 0.16-dev; files are opened
// via openDir + File.open. We use a convenience wrapper.
// FLAG: Verify std.Io.Dir.openFile signature when it stabilizes.
// ---------------------------------------------------------------------------

// Extended Dir with openFile capability.
// In 0.16-dev, std.Io.Dir.openFile exists via the vtable.
// We declare it here to keep the call site clean.

// ---------------------------------------------------------------------------
// Tests
// ---------------------------------------------------------------------------

test "parseSegmentIndex: numeric prefix extraction" {
    try std.testing.expectEqual(@as(u8, 10), parseSegmentIndex("10-assemble"));
    try std.testing.expectEqual(@as(u8, 20), parseSegmentIndex("20-tools"));
    try std.testing.expectEqual(@as(u8, 0), parseSegmentIndex("assemble"));
    try std.testing.expectEqual(@as(u8, 5), parseSegmentIndex("05-init"));
}

test "parseStage: known stage names round-trip" {
    try std.testing.expectEqual(Stage.start, parseStage("start").?);
    try std.testing.expectEqual(Stage.assemble, parseStage("assemble").?);
    try std.testing.expectEqual(Stage.receive, parseStage("receive").?);
    try std.testing.expectEqual(Stage.done, parseStage("done").?);
    try std.testing.expect(parseStage("nonexistent") == null);
}

test "Primitive.name() extracts name from any variant" {
    const t = Primitive{ .tool = .{ .name = "bash", .path = "/tools/bash" } };
    try std.testing.expectEqualStrings("bash", t.name());

    const s = Primitive{ .skill = .{ .name = "anima", .path = "/skills/anima" } };
    try std.testing.expectEqualStrings("anima", s.name());
}
