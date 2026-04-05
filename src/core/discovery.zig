//! core/discovery.zig
//! The discovery layer. Knows about primitive internals.
//! Nothing downstream (spine, loop, visual) sees this type.
//!
//! This is where PrimitiveKind differences live:
//!   - hooks have a stage
//!   - tools have an executable path
//!   - skills are markdown files
//!   - mcps have a url + port
//!   - etc.
//!
//! The tagged union is consumed here. By the time a primitive crosses
//! into the loop, it emits an Event and the union is gone.

const std = @import("std");
const Stage = @import("event.zig").Stage;

/// Discovery-layer representation of a primitive.
/// Strings point into the session arena.
///
/// The tag set mirrors Event's union tags — every kind discoverable
/// here has a corresponding Event variant in the spine.
pub const Primitive = union(enum) {
    hook: Hook,
    tool: Tool,
    skill: Skill,
    command: Command,
    subagent: Subagent,
    rule: Rule,
    mcp: Mcp,
    plugin: Plugin,
    provider: Provider,

    pub const Hook = struct {
        name: []const u8,
        path: []const u8,
        stage: Stage,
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

    pub const Subagent = struct {
        name: []const u8,
        path: []const u8,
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

// --- FLAGS ---
// 1. Discovery walking (filesystem walk for hooks/tools/skills, registry.json
//    parse for MCPs/providers) is not yet implemented. The structs define the shape.
//    Next: implement walk() → []Primitive into session arena.
//
// 2. Every discovered primitive must emit a `discovered` phase Event to the spine
//    before the loop starts. This is the opening note — the boot pulse.
//    The visual layer uses discovered events to light up all known primitives
//    at session start, before any invocations fire.
//
// 3. walk() mirrors harness: colon-separated HARNESS_SOURCES env var.
//    Each source dir is walked for hooks.d/, tools/, skills/, commands/,
//    providers/, registry.json (MCPs), and subagents/.
