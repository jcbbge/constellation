---
name: zig-engineering-protocol
description: Zero-Guessing Zig policy. Enforces memory safety, explicit control flow, and production-grade architecture patterns inspired by Ghostty and TigerBeetle. Apply BEFORE writing code, AFTER writing code as a review gate, and periodically as a refactor checkup. Triggers on any Zig code generation, review, or refactor request.
license: MIT
metadata:
  version: "1.0"
  author: constellation-zg
  tags: zig, memory-safety, architecture, zero-guessing, protocol
  applies_to: [pre-code, post-code, refactor-checkup]
compatibility: |
  CANONICAL VERSION: Zig 0.16.0-dev.3073+28ae5d415 at ~/bin/zig
  KotaDB indexed against: 0.15.2 (flag any stdlib pattern as potentially stale)
  ZLS: 0.15.1 at /opt/homebrew/bin/zls
  See AGENTS.md VERSION LOCK section before any stdlib usage.
---

# The Zig Engineering Protocol (v1.0)

> Zero-Guessing. Explicit ownership. No hidden flow. No hidden state.
> Inspired by production-grade codebases: Ghostty, TigerBeetle.

---

## When to Apply

| Trigger | Gate |
|---------|------|
| Before writing any Zig code | Pre-flight checklist |
| After writing any Zig code | Post-flight checklist |
| Periodic refactor checkup | Full audit |
| Any `std.*` usage | Oracle mandate: prove it exists |

---

## I. The Prime Directives

**NO HALLUCINATION**
If a standard library function, syntax, or language feature is not definitively known to exist in the current Zig version, state "Information unavailable" rather than guessing. Query KotaDB or cross-reference `/tmp/zig-aarch64-macos-0.16.0-dev.3073+28ae5d415/lib/std/` directly.

**NO BLIND ASSUMPTIONS**
Do not assume a pointer is valid, a slice is non-empty, or an allocation has succeeded without an explicit check or `try` statement.

**NO HIDDEN FLOW**
All control flow (errors, jumps) and all memory allocations must be visible. Do not use global allocators or hidden state.

---

## II. Memory & Lifetime Management

### The Allocation Hierarchy

| Use Case | Allocator |
|----------|-----------|
| Scoped / transient work | `std.heap.ArenaAllocator` + `defer arena.deinit()` |
| Long-lived / stateful work | GPA or passed-in `Allocator` |
| Hot-loop / high-frequency | `std.heap.FixedBufferAllocator` or `std.heap.MemoryPool` |
| Tests | `std.testing.allocator` — always, no exceptions |

### The Manual Safety Loop (Ghostty Pattern)

Every allocation must follow this immediate sequence:

```zig
const item = try allocator.create(T);
errdefer allocator.destroy(item); // 1. Handle failure path immediately
// ... setup logic ...
return item;                       // 2. Ownership transferred
```

### Pointer Invalidation Guard

**Never** hold a pointer into an `ArrayList` or `HashMap` across an `append`, `put`, or `ensureTotalCapacity` call.
If a pointer must be held: verify capacity is pre-allocated and fixed before taking the pointer.

---

## III. Clean & Functional Architecture

### Transformation Over Mutation

Prefer functions that take `const` input + `Allocator` and produce a new result.
Mutate in place only when performance requirements strictly dictate it.

### Tagged Unions for Polymorphism

Avoid complex interface patterns. Use `union(enum)`:

```zig
const Command = union(enum) {
    move: struct { x: i32, y: i32 },
    quit: void,
    save: []const u8,
};
```

The compiler catches missing switch cases. No runtime surprises.

### Explicit Error Sets

Do not use `anyerror`. Define specific error sets per module:

```zig
pub const SpineError = error{
    BufferFull,
    InvalidParentId,
    StaleEvent,
};
```

Makes error handling predictable and auditable.

---

## IV. Modern Zig Idioms (0.16.0-dev)

> ⚠️ VERSION GAP: KotaDB is indexed against 0.15.2. We build against 0.16.0-dev.
> Cross-reference /tmp/zig-aarch64-macos-0.16.0-dev.3073+28ae5d415/lib/std/ for anything stdlib.

| Pattern | 0.15.2 | 0.16.0-dev |
|---------|--------|------------|
| stdout | `std.fs.File.stdout().writer(&buf)` | `Io.File.stdout().writer(io, &buf)` |
| main signature | `pub fn main() !void` | `pub fn main(init: std.process.Init) !void` |
| Io namespace | `std.io` | `std.Io` |
| Debug allocator | `GeneralPurposeAllocator` | `std.heap.DebugAllocator` |

**Strings:** Use `[]const u8`. Never assume null-termination unless interacting with C.

**Comptime:** Use for type-level logic and generics. If unsure of a comptime result, provide the logic to calculate it — never hardcode a guess.

**Payload Captures:** Use `if (opt) |val|` and `while (iter.next()) |item|`. No magic null-check values.

---

## V. Pre/Post Checklist

### Pre-Code (Before Writing)

- [ ] Do I know the allocator lifetime for every value this function touches?
- [ ] Have I defined the error set for this module?
- [ ] Am I mutating or transforming? Can I transform?
- [ ] Have I checked the Oracle (KotaDB / stdlib source) for any `std.*` I plan to use?
- [ ] Does every allocation have an immediate `errdefer`?

### Post-Code (After Writing)

- [ ] Every allocation has a `defer` or `errdefer`
- [ ] No pointer held across a collection mutation
- [ ] No slice of a local array returned
- [ ] No `anyerror` — explicit error sets only
- [ ] `std.testing.allocator` used in all test blocks
- [ ] Ownership is clear at every function boundary
- [ ] Allocator passed explicitly as first argument (or second after `self`)

### Refactor Checkup (Periodic Audit)

- [ ] Any `anyerror` that should be narrowed?
- [ ] Any global state that should be threaded as a parameter?
- [ ] Any mutation that should be a transformation?
- [ ] Any `ArrayList`/`HashMap` pointer held unsafely?
- [ ] Any test not using `std.testing.allocator`?
- [ ] Any `// TODO: errdefer` comment left behind?
- [ ] Is the allocation hierarchy still appropriate as scope has grown?

---

## VI. Core Example Template

All code output should model this structure:

```zig
const std = @import("std");
const Allocator = std.mem.Allocator;

/// Documentation: clear and definitive.
/// Ownership: caller owns returned slice, must free with allocator.free().
pub fn processPayload(allocator: Allocator, input: []const u8) ![]u8 {
    // 1. Scoped memory via Arena for intermediate work
    var arena = std.heap.ArenaAllocator.init(allocator);
    errdefer arena.deinit();
    const aa = arena.allocator();

    // 2. Functional transformation — const input, new output
    var result = try std.ArrayList(u8).initCapacity(aa, input.len);

    for (input) |char| {
        if (std.ascii.isAlphabetic(char)) {
            try result.append(std.ascii.toUpper(char));
        }
    }

    // 3. Move result to parent allocator before arena vanishes
    return try allocator.dupe(u8, result.items);
}

test "strict memory test" {
    const input = "zig_code_123";
    const result = try processPayload(std.testing.allocator, input);
    defer std.testing.allocator.free(result);
    try std.testing.expect(std.mem.eql(u8, result, "ZIGCODE"));
}
```

---

## VII. The Oracle Mandate

**Never guess stdlib.** Prove it.

```bash
# Query KotaDB for stdlib patterns
curl -s -X POST "${KOTADB_URL:-http://127.0.0.1:3099}" \
  -H "Content-Type: application/json" \
  -d '{"jsonrpc":"2.0","id":1,"method":"tools/call","params":{"name":"search","arguments":{"query":"YOUR QUERY","filters":{"repository":"ziglang/zig"}}}}'
# Set KOTADB_URL in your environment to override the default endpoint.

# Or cross-reference directly against the dev stdlib
ls /tmp/zig-aarch64-macos-0.16.0-dev.3073+28ae5d415/lib/std/
```

If KotaDB doesn't have it and source doesn't confirm it: **state that. Do not invent.**

---

*This protocol is a living document. Update the version table in Section IV whenever the Zig version changes.*
*See AGENTS.md VERSION LOCK for the full upgrade path.*
