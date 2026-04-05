//! core/discovery.zig
//! The accretion layer. Knows about primitive internals.
//! Nothing downstream (spine, loop, visual) sees this type.
//!
//! Accretion is the first phase of the stellar cycle: the system reads
//! what it is allowed to read from the environment before ignition.
//!
//! Primitive differences live here:
//!   - arcs have a stage and live in arc/<stage>/ as segment executables
//!   - tools have an executable path in tools/
//!   - skills are markdown files in skills/
//!   - mcps have a url + port (registry.json)
//!   - stars are subagent definitions
//!   - providers live in providers/ as executables or .conf files
//!
//! The tagged union is consumed here. By the time a primitive crosses
//! into the loop, it emits an Event to the spine and the union is gone.

const std = @import("std");
const Stage = @import("event.zig").Stage;

/// Accretion-layer representation of a primitive.
/// Strings point into the session arena.
///
/// The tag set mirrors Event's union tags — every kind discoverable
/// here has a corresponding Event variant in the spine.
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
        /// Skill files are markdown. We store the path, not the content.
        /// Content is loaded on invocation, not at discovery time.
    };

    pub const Command = struct {
        name: []const u8,
        path: []const u8,
    };

    /// A star — a child organism with its own stellar cycle.
    /// Stars have named roles (vega, cassiopeia, sirius, orion, etc.)
    /// or are anonymous workers.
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
        /// Path to the provider executable or .conf file.
        path: []const u8,
        /// Protocol this provider implements (e.g. "anthropic", "openai").
        /// Points into session arena.
        protocol: []const u8,
    };

    /// Extract the name regardless of variant.
    pub fn name(self: Primitive) []const u8 {
        return switch (self) {
            inline else => |p| p.name,
        };
    }
};

// Accretion happens before ignition. The stellar cycle cannot fire
// until the system knows what primitives are available.

// --- FLAGS ---
// --- FLAGS ---
// 1. Accretion walk (filesystem walk for arcs/tools/skills, registry.json
//    parse for MCPs/providers) is not yet implemented. The structs define the shape.
//    Next: implement accrete() → []Primitive into session arena.
//
// 2. Every accreted primitive must emit a `discovered` phase Event to the spine
//    before the loop starts. This is the opening note — the boot pulse.
//    The visual layer uses discovered events to light up all known primitives
//    at session start, before any invocations fire.
//
// 3. accrete() mirrors harness: colon-separated HARNESS_SOURCES env var.
//    Each source dir is walked for arc/, tools/, skills/, commands/,
//    providers/, registry.json (MCPs), and stars/.
