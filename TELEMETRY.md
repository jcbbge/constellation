# TELEMETRY.md — The Spine Design
*Version: 1.0 | Living Document | April 2026*
*Captured from live session revelation — do not summarize, do not compress*

---

## THE REVELATION

The telemetry spine is not a logging system.

It is a **sensor array** — the nervous system of a living organism.
Every primitive that fires is a neuron. Every event is an impulse.
The visual layer is not a dashboard reading logs after the fact.
It is a **real-time rendering of the organism's inner life**.

The metaphor that unlocked this: **an audio spectrum visualizer**.

Each frequency band corresponds to a primitive kind. Each band has:
- **Amplitude** — how active right now
- **Attack** — the sharp transient at invocation start
- **Sustain** — the duration of in-flight execution
- **Decay** — the winding-down of completion
- **Release** — teardown, cleanup, return to baseline
- **Harmonics** — nested calls (hook → tool → MCP → provider)
- **Chord** — concurrent primitives firing simultaneously

This is not a metaphor for documentation. It is the **design constraint**.
Every decision about the event model must serve the visualizer.

---

## THE AMBITION

> "If I can visualize bytes being constructed, I want that.
> If I can visualize an array growing and items getting popped off the stack, I want that.
> That is rich detail gold to me."

The visual interface will be:
- **3D and immersive** — Three.js / WebGPU, or native, or terminal — the renderer doesn't matter
- **Ephemeral and living** — not static, not a chart, not a graph
- **Art-director curated** — unified high design, not developer aesthetic
- **Telemetry-driven** — nothing hard-coded, everything emitted

Presets of visualizer output = **Winamp skins for agent cognition**.
Each skin is a different artistic interpretation of the same signal.
The signal is the organism. The skin is how you choose to see it.

---

## THE ORGANISM MODEL

System boot through shutdown is a single breath:

```
SYSTEM BOOT
  └─ DISCOVERY PULSE         — all primitives found, named, surface-lit
  └─ SESSION INIT            — arena allocated, session heartbeat starts

INNER LIFE (the loop)
  └─ HOOK PIPELINE           — stages firing in sequence, pipeline visible
       └─ TOOL INVOCATIONS   — called from within hooks, nested, harmonic
            └─ MCP CALLS     — latency visible as beat delay
  └─ PROVIDER CALLS          — stream chunks as particle emission
  └─ SKILL LOADS             — content injection visible as mass transfer
  └─ SUBAGENT SPAWNS         — child organism born, has its own pulse
  └─ CONCURRENT PRIMITIVES   — chord: multiple bands active simultaneously

SYSTEM SHUTDOWN
  └─ SESSION COLLAPSE        — arena freed, heartbeat fades
  └─ TELEMETRY FLUSH         — final spine drain, ring buffer emptied
```

Each node in this tree is **individually observable** at nanosecond precision.

---

## THE EVENT MODEL (What the Spine Receives)

### The Envelope — Universal

Every event, regardless of kind, carries:

```zig
pub const Envelope = struct {
    id: u64,         // monotonic, globally unique — the event's identity
    parent_id: ?u64, // nesting anchor — null = top-level, set = child of parent
    phase: Phase,    // invoked | progress | completed | errored | discovered
    ts: u64,         // nanosecond timestamp (CLOCK_MONOTONIC)
};
```

`parent_id` is **load-bearing** for the visual.

When a hook invokes a tool which calls an MCP, the call tree is:
- hook event (parent_id: null)
  - tool event (parent_id: hook.id)
    - mcp event (parent_id: tool.id)

In the visualizer: a star with moons orbiting it. Or harmonics in a frequency band.
Or nested rings expanding outward. The structure is real. `parent_id` encodes it.

### The Phase Lifecycle

```
discovered  — primitive found at boot/discovery. It exists. It is named.
invoked     — primitive starts executing. Sharp attack transient.
progress    — heartbeat while in-flight. Emitted periodically for long-running.
completed   — primitive finishes. Begin decay curve.
errored     — something went wrong. Different visual signature than completed.
```

`progress` events are what prevent long-running primitives from going dark.
A tool running for 3 seconds should **pulse**, not disappear.
A provider streaming tokens should emit a tick event per chunk.

### Per-Kind Richness

The spine receives a tagged union — not a flat struct.
Each kind carries the fields that matter for **that band** in the visualizer.

```
Hook:
  stage, name, pipeline_position (e.g. "2 of 4"),
  input_bytes, output_bytes, next_state (what transition was declared)

Tool:
  tool_name, input_schema_keys (what was passed in),
  output_bytes, exit_code, execution_mode (exec | describe | schema)

MCP:
  server_name, method, latency_ms,
  tokens_in, tokens_out (if applicable)

Provider:
  provider_name, model, prompt_tokens, completion_tokens,
  stream_chunks, ttfb_ms (time-to-first-byte — the "wake up" latency),
  stop_reason

Skill:
  skill_name, content_bytes, injection_target (which context window)

Star:
  agent_id, model, turn_count, depth (nesting level from parent),
  spawned_by (hook or tool that spawned it)

Command:
  command_name, args, exit_code, output_bytes

Rule:
  rule_name, matched_path, content_bytes

Plugin:
  plugin_name, event_type (which hook event triggered it), payload_bytes
```

### What This Enables in the Visual

| Field | Visual Expression |
|-------|-----------------|
| `pipeline_position` | Which band in the pipeline is active — "2 of 4" = 50% lit |
| `input_bytes` / `output_bytes` | Mass. Visual weight. Particle count. |
| `latency_ms` / `ttfb_ms` | Beat delay. The gap between note and resonance. |
| `stream_chunks` | Each chunk = one particle emitted. Token-by-token visible. |
| `turn_count` | Pulse count for a star — how many heartbeats it has lived |
| `depth` | Orbital distance from center — deeper nesting = further ring |
| `next_state` | Arrow. Direction. The state machine made visible. |
| `stop_reason` | Why the music stopped. Different visual for `end` vs `tool_calls` vs `error`. |
| `parent_id` | Gravity. The child event orbits the parent event. |
| `progress` (phase) | Sustain. The note that keeps playing. |

---

## THE WINAMP PRINCIPLE

**Presets of visualizer output create a beautiful ecosystem of skins.**

The spine signal is fixed. The interpretation is not.

A skin is a complete rendering philosophy applied to the same event stream:

| Skin | Visual Philosophy |
|------|-----------------|
| **Spectrum** | Audio equalizer — each kind is a frequency band, amplitude = activity |
| **Organism** | Biological — cells dividing, neurons firing, bloodstream flowing |
| **Constellation** | The native metaphor — stars, galaxies, orbital mechanics |
| **Circuit** | PCB trace — signals traveling paths, junctions lighting up |
| **Weather** | Atmospheric — pressure systems, fronts, wind patterns |
| **Mycelium** | Root network — slow, distributed, everything connected underground |
| **Tide** | Ocean — swells, crests, troughs, foam at the edges |

Same data. Radically different phenomenology.
The art director chooses the skin. The spine doesn't care.

---

## BEYOND THE AUDIO METAPHOR — OTHER SIGNAL DIMENSIONS

The audio visualizer was the unlock. But the signal is richer than audio.

### Spatial Dimensions
- **X axis** — time (the loop progressing)
- **Y axis** — primitive kind (each band / each orbital ring)
- **Z axis** — nesting depth (parent/child relationships)
- **Color** — phase state (invoked = warm, completed = cool, errored = alarm)
- **Size/mass** — data volume (bytes, tokens, chunks)
- **Velocity** — execution speed (fast tools move fast, slow ones drift)
- **Opacity** — recency (fresh events bright, old events fading)

### Temporal Dimensions
- **Attack curve** — how fast does this primitive spin up?
- **Sustain envelope** — how long does it run?
- **Decay shape** — does it stop suddenly or wind down?
- **Inter-event interval** — the silence between notes is data too

### Relational Dimensions
- **Gravity** — parent/child attraction (nested calls orbit their invoker)
- **Resonance** — primitives that fire together repeatedly form a visible cluster
- **Interference** — concurrent primitives either harmonize or create visual beats
- **Echo** — the same primitive type firing across multiple sessions leaves a trace

---

## THE DESIGN CONSTRAINTS (Non-Negotiable)

1. **Nothing is hard-coded aesthetically.** The spine emits signal. Skins interpret signal.
2. **Every new primitive type must define its per-kind fields before implementation.**
   The visual layer will need them. Don't add primitives without telemetry contracts.
3. **Progress events are mandatory for any primitive that can run longer than ~100ms.**
   Dark = dead. The organism must breathe.
4. **`parent_id` must be set for every nested invocation.**
   Without it, the call tree is invisible. Without the tree, the organism has no structure.
5. **The spine is the source of truth.** If it isn't in the spine, it doesn't exist.
   The visual layer renders only what the spine emits. No side channels.
6. **Boot and shutdown are first-class events.**
   The organism's birth and death are visible. The discovery pulse is the opening note.
   The telemetry flush is the final chord.

---

## WHAT TO IMPLEMENT (IN ORDER)

1. **Rewrite `event.zig`** — tagged union with Envelope + per-kind structs + Phase enum extended
2. **Update `spine.zig`** — ring buffer of `Event` (union), no changes to storage logic
3. **Update `loop.zig`** — emit Hook events with all fields; thread `io` context for dispatch
4. **Implement `dispatchStage()`** — real arc traversal, real pipeline, real `next_state`
5. **Add `discovery.zig` boot events** — emit `discovered` for every primitive at session start
6. **Add `progress` emission** — heartbeat for long-running primitives
7. **Add Tool events** — when hooks invoke tools, the spine sees it
8. **Add MCP events** — latency visible as beat gap
9. **Add Provider events** — streaming chunks as particle emission

---

## SESSION CONTEXT INJECTION

This document should be injected at the metaprompt level for any session working on
constellation-zg. The revelation it captures took significant context to arrive at.
Future sessions should not have to rediscover it.

Key phrases to carry forward:
- "The spine is a sensor array, not a logger"
- "Progress events prevent long-running primitives from going dark"
- "parent_id is load-bearing for the visual — it encodes the call tree"
- "Winamp skins: same signal, different rendering philosophy"
- "Boot and shutdown are first-class events — the organism's birth and death are visible"
- "If it isn't in the spine, it doesn't exist"

---

## SESSION REVELATIONS — April 2026

*Captured from fresh-eyes review + systems thinking analysis. Incorporated into architecture.*

### 1. Proprioception Layer (New — Spine Read Interface)

The spine is currently write-optimized. A living organism has proprioception — it reads its own state.
`spine.query()` must be designed as carefully as the emit interface.

Required methods:
- `recent(kind, limit)` — last N events of a given kind
- `tree(root_id)` — reconstruct full call tree from any event
- `narrative()` — current behavioral signature (flow / frustration / contemplation / mastery)
- `since(event_id)` — all events after a given id

Without this, the error stage runs blind forever.

### 2. Behavioral Signatures (New Field on Arc/Star Events)

The organism can be in identifiable states readable from the event stream:

| Signature | Pattern |
|-----------|---------|
| `flow` | Fast, tight arcs. Low error rate. |
| `frustration` | Same error 3+ times. Escalation warranted. |
| `contemplation` | Long idle gaps between arcs. |
| `mastery` | Single deep call chain. High segment count, low errors. |

Add `behavioral_signature` field to Arc and Star event kinds.
Computed at arc completion from spine history — not emitted raw.

### 3. session_elapsed_ns — The Hamming Constraint

**Add to the Envelope. One field. Maximum leverage.**

```zig
pub const Envelope = struct {
    id: u64,
    parent_id: ?u64,
    phase: Phase,
    ts: u64,              // CLOCK_MONOTONIC absolute
    duration_ns: u64,
    session_elapsed_ns: u64,  // ← NEW: ns since session.start
    name: []const u8,
};
```

Enables: agent urgency awareness, session duration in visual layer,
narrative arc timing, replay fidelity.

### 4. Error Metabolism (Not Error Handling)

The error stage must not run blind. It receives:
- `failed_event_id` — the event that triggered it
- `error_history` — from `spine.query(kind: .errored, limit: 10)`

Decision logic:
- Same error 3x in session → `decision: escalate_to_concierge`
- First occurrence, retryable → `decision: retry`
- Invariant violated → `decision: abort`

The error stage emits a `decision` event with typed `proposed_actions`.
This is a work order for the next agent, not a log line for a human.

### 5. Visual Contract Convention

Every event kind must define a **visual contract** alongside its data contract.
Document in comments — not enforced by the compiler, enforced by the Critic role.

```
// visual_contract: {
//   amplitude: pipeline_position / total_segments,
//   color_phase: phase (invoked=warm, completed=cool, errored=red),
//   mass: input_bytes + output_bytes,
//   velocity: 1.0 / duration_ns (clamped),
//   orbital_distance: depth
// }
```

The skin interprets the contract. The contract stays fixed.

### 6. The forgotten Phase

Add to the Phase enum:

```zig
pub const Phase = enum {
    discovered,
    invoked,
    tick,
    supernova,
    completed,
    errored,
    forgotten,   // ← NEW: primitive deregistered / removed
};
```

A star that goes dark without a supernova is a ghost.
Emit `forgotten` when any primitive is removed from the registry.

### 7. progress_kind on Tick Events

The `tick` phase carries no payload about *what kind of alive*.
Add `progress_kind` enum to tick events:

```zig
pub const ProgressKind = enum {
    heartbeat,     // generic alive signal
    streaming,     // receiving token/byte stream
    waiting_io,    // blocked on subprocess / disk
    waiting_net,   // blocked on network / provider
    computing,     // CPU-bound work in progress
};
```

A provider streaming tokens pulses differently than a tool waiting on disk I/O.
The visual layer needs this distinction.

---

*These revelations inform the implementation order. See WHAT TO IMPLEMENT (IN ORDER) above.*
*The journal entry for this session is preserved at journal/2026-04-on-being-seen.md.*