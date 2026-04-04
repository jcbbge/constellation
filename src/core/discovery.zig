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
const PrimitiveKind = @import("event.zig").PrimitiveKind;
const Stage = @import("event.zig").Stage;

/// Discovery-layer representation of a primitive.
/// Strings point into the session arena.
pub const Primitive = union(PrimitiveKind) {
    hook: Hook,
    tool: Tool,
    skill: Skill,
    command: Command,
    subagent: Subagent,
    rule: Rule,
    mcp: Mcp,
    plugin: Plugin,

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

    /// Extract the name regardless of variant.
    pub fn name(self: Primitive) []const u8 {
        return switch (self) {
            inline else => |p| p.name,
        };
    }

    /// Extract the kind tag.
    pub fn kind(self: Primitive) PrimitiveKind {
        return std.meta.activeTag(self);
    }
};

// --- FLAG ---
// Discovery walking (filesystem walk for hooks/tools/skills, registry.json parse
// for MCPs) is not yet implemented. The structs above define the shape.
// Next step: implement walk() that takes a sources path slice and returns
// []Primitive into the session arena.
// Blocked on: deciding whether sources walk mirrors harness exactly
// (HARNESS_SOURCES colon-separated env var) or uses a Zig-native config.
