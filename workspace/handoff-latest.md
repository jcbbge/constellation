# Session Handoff
Date: 2026-04-04
Branch: main (root commit dc77044)

## Completed

- **Dev environment setup** — Zig 0.16.0-dev installed at ~/bin/zig. 0.15.2 (brew) broken on macOS 26 Tahoe due to MachO linker missing TBD stub support (Codeberg PR #31673 fix not yet in bottle). Version lock documented in AGENTS.md — do not brew upgrade zig.
- **KotaDB wired for Zig** — added .zig to SUPPORTED_EXTENSIONS in parsers.ts + incremental.ts + language-utils.ts. Indexed ziglang/zig 0.15.2 (2948 files). Gap documented: KotaDB is 0.15.2 source, we build against 0.16-dev. Re-index when 0.16.0 stable ships.
- **zls installed** — /opt/homebrew/bin/zls 0.15.1. VS Code + Zed configured.
- **PROGRAM.md written** — Constellation soul document. Full vision: video game concierge, STARZ/constellation metaphor, NPC agents, telemetry-driven visuals, multi-project scope.
- **AGENTS.md written** — Binchotan filter, Oracle mandate (kotadb before any stdlib suggestion), version lock, Karpathy/Feynman mentorship protocol.
- **Core skeleton committed** — state machine, telemetry spine, session arena, discovery layer shape. `zig build run` produces: loop result: completed, spine events: 2.

## Two Locked Architectural Decisions

1. **External executables for hook dispatch** — hooks remain external processes (bash, any language). Harness compatibility preserved. Telemetry spine is native Zig in-process.
2. **Plain enum on events, tagged union in discovery** — spine only ever sees `Event{kind, phase, stage, name, ts_start, ts_end}`. Discovery layer owns `Primitive` tagged union with kind-specific fields. Arena allocator owns all strings, scoped to session lifetime.

## Current State

Clean. All code committed. `zig build run` exits 0.

## Flags Carried Forward (in source comments)

- `loop.zig`: dispatchStage() is a stub — no hook execution yet
- `discovery.zig`: walk() not implemented — filesystem discovery pending
- `spine.zig`: std.c.clock_gettime confirmed for 0.16-dev macOS (fields .sec/.nsec not tv_sec/tv_nsec)
- `main.zig`: DebugAllocator confirmed as GPA replacement in 0.16-dev

## Next Steps

1. **Implement dispatchStage()** in loop.zig — filesystem walk for hooks.d/<stage>/*, subprocess execution as pipeline, parse next_state from JSON output. This is what makes the skeleton connect to real harness hooks.
2. **Re-index KotaDB** against ziglang/zig 0.16.0 when stable ships (late April 2026)
3. **Create GitHub repo** for constellation-zg and push

## Next Session Focus

Implement hook dispatch — make dispatchStage() walk HARNESS_SOURCES, find hook executables, run them as a subprocess pipeline, parse next_state. One function. That's the entire next session.
