# Session Handoff
Date: 2026-04-05
Branch: main
Commit: 5fd2b00

## Completed This Session

### Boot Sequence — Fully Wired
- `session.zig`: `std.Io` added as the session's sensory substrate. Owned by Session, set once from `main(init.io)`. All filesystem and process ops route through `session.io`.
- `discovery.zig`: `accrete()` implemented with absolute per-beat observability. `ac:` prefix on source boundary events. Every primitive emits `discovered` to the spine. Handles tools, skills, commands, providers, stars, arc segments, registry.json MCPs.
- `loop.zig`: `traverseArc()` runs real segment pipelines. Discovers executables from HARNESS_SOURCES, sorts by numeric prefix, chains stdin→stdout via `std.process.spawn`, parses `next_state` from JSON. Gate stub at dispatch boundary (always `.allow`, FLAG comment, architecture open). `emitTick()` before each arc.
- `event.zig`: `ArcEvent` gains `exit_code` — process health signal. Segment completed events carry real `duration_ns`.
- Test run confirmed: discovery pulse → arc invoked → segment pipeline → gate closed. All 12 spine events nominal.

### 0.16-dev API notes (encoded in code)
- `std.ArrayList(T)` is unmanaged `Aligned(T)` — `.empty` init, `alloc` passed per-call
- `std.posix.getenv` removed — `std.c.getenv` is the path
- `std.Io.Dir.openFile(io, path, opts)` confirmed in vtable

---

## In-Flight Work (Next Session Priority)

### 1. Additional data points — partially discussed, NOT yet implemented

These were identified and agreed upon but not written:

| Data point | Where | What |
|---|---|---|
| Accretion source `duration_ns` | `discovery.zig` emitAccretionMarker | `ac:` completed events have `duration_ns=0` — thread the start timestamp |
| Arc iteration count | `loop.zig` arc completed event | Surface `iterations` from the state machine loop |
| `context_delta_bytes: i64` | `ArcEvent` | `output_bytes - input_bytes` — negative = compressing, positive = expanding. This is the narrative arc signal. |
| Source index | `ArcEvent` | Which source (position in HARNESS_SOURCES) a segment came from |
| Spawn latency | `runSegment()` | Time from spawn to first output byte. FLAG comment exists. |
| Output hash | `traverseArc()` | Hash of segment stdout — stale/broken segment detection. FLAG comment exists. |

### 2. The Context Pane — full design brainstorm (DO NOT IMPLEMENT, document and design only)

This is the major concept that emerged. Capture and design next session before touching code.

**Two distinct things:**

**A) The Full Context Window**
- Industry standard. Append-only. Turn-by-turn. Grows until compaction.
- Every word ever said. Read-only historical artifact. The reel.
- Spine event: `ContextWindowEvent` — records each append. Contributor kind (user / agent / tool / arc / skill), bytes added, running total, turn index.

**B) The Context Pane** (Josh's invention — novel, distinct from anything in the industry)
- Not a summary. Not a compressed view. A **continuously-maintained quantum collapse** of the full window.
- Can pull from anywhere on the reel — a phrase from turn 1, a word from turn 47, arc output from three sessions ago.
- Compositionally intentional: assembles what *matters* at any moment, not what happened in order.
- Signal-driven + user-curated: phrases that resonated stay. Load-bearing things are pinned by the user. Everything else is available to collapse.
- The microfiche metaphor: the reel is the full context. The aperture (the pane) shows a collage pulled from across the entire reel — not just the current position.
- Always 200k (or configured `PANE_SIZE_BYTES`). This is a Constellation-level constraint, independent of any model's context limit.
- The pane is **not** managing the model's context ceiling — that's a provider concern. The pane is managing *what the organism chooses to hold in focus*.

**Two modes identified:**
- **Simple mode (default)**: recent turns at full fidelity + summarized older turns + summarized arc outputs. RTK-style compression on the older material.
- **Mosaic mode (enhanced)**: stained glass construction. Each shard is individually curated. Signal-driven selection from across the full reel. User can pin specific phrases, sentences, concepts. The pane reshapes continuously as conversation evolves.

**RTK context**: RTK (Rust Token Killer) is a CLI proxy that compresses command outputs 60-90% before they hit the context. It is a *tool* Josh uses — not the pane concept itself. The pane is an abstraction layer above RTK's approach. RTK operates at the output level. The pane operates at the context architecture level.

**The industry gap Josh identified**: No one treats the context window as a rolling aperture. Everyone treats it as a pile that grows until it explodes. The pane is the elegant solution: a fixed-size, continuously-maintained, semantically-curated view that makes the pile traversable and manageable without ever losing the full reel.

**Spine events for the pane:**
- `ContextWindowEvent` — every turn append (passive, records the reel growing)
- `PaneEvent` — every recomposition (active, records what the pane now contains and why)
- `PanePinEvent` — user-intentional marker ("keep this, this is load-bearing")

**Open design questions for next session:**
1. Is pane recomposition triggered after every turn, on a threshold, or both?
2. Is pane collapse blocking (next arc waits) or async (arc fires, pane catches up)?
3. What is the RTK integration point? Does Constellation pipe tool outputs through RTK before they hit the context window? Or does the pane layer apply its own compression?
4. How does the pane interact with arc outputs specifically? Arc outputs are structured JSON — can we preserve structure through pane compression?
5. `PANE_SIZE_BYTES` — named constant in `loop.zig` or `LoopConfig`? Lean: named constant, one FLAG.
6. Does the pane have its own spine event kind (`PaneEvent`) or does it reuse `ContextWindowEvent` with a different contributor field?

**North star**: 10X developer experience, 10X user experience, 10X agent experience. The user should never have to think about context. The organism manages it. The pane is invisible until it matters — and when it matters, the Concierge narrates it.

---

## Next Session Start

1. Open design session on the Context Pane — no code yet. Document the architecture, settle the open questions, write a `PANE.md` alongside `PROGRAM.md`.
2. Then: implement the missing data points listed above (accretion duration, iteration count, context_delta_bytes, source index).
3. After that: `ContextWindowEvent` in `event.zig` — the passive measurement layer. The pane itself comes later.

## Git State
- Branch: main
- All changes committed. Clean working tree.
- Last commit: `5fd2b00 spine: boot sequence wired — accrete, traverse, tick, gate stub`
