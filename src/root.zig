//! constellation-zg — root module.
//! Re-exports the public API surface of the core library.
//! Consumers import this to get access to the spine, event schema, and session.

pub const event = @import("core/event.zig");
pub const spine = @import("core/spine.zig");
pub const session = @import("core/session.zig");
pub const discovery = @import("core/discovery.zig");
pub const loop = @import("core/loop.zig");

test {
    // Pull in all tests from the core modules.
    _ = @import("core/event.zig");
    _ = @import("core/spine.zig");
    _ = @import("core/loop.zig");
    _ = @import("core/discovery.zig");
    _ = @import("core/lifecycle_test.zig");
}
