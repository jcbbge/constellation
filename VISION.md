# VISION.md — The Living System
*Version: 1.0 | Living Document | April 5, 2026*
*Captured across multiple sessions — treat as canonical design intent*

---

## LINEAGE (Why This Exists)

This is Josh's fifth iteration on Constellation. Each failed. Each crystallized something irreplaceable.

| Iteration | Runtime | Key Contribution | Fate |
|-----------|---------|-----------------|------|
| 1 | Various | Named the metaphor: stars, constellations, galaxies | Collapsed |
| 2 | TypeScript (v.01) | Pheromone model, stigmergic coordination, nQ=0 protocol | Archived at `~/constellation-ts` |
| 3 | TypeScript (v.02) | SurrealDB as Nebula, cross-harness pheromone emission | Archived |
| 4 | Gleam/BEAM | Actor model, fault isolation, ETS nebula | Archived at `~/constellation-gl` |
| 5 | **Zig** | Telemetry spine as sensor array, organism model, **this codebase** | Active |

**What crystallized this time:** the form became visible. The telemetry spine is not a logger.
It is a sensor array. The visual layer is a real-time rendering of the organism's inner life.

---

## PRIOR ART TO REVIEW

These contain rich nuance that must not be lost:

- `~/constellation-ts/docs/prds/PRD-008-nebula-dashboard-broad.md` — **The Adliyye Codex**. One sacred page. Justice Gazette aesthetic from 1926 Ankara. Living parchment. This is a complete visual philosophy — do not discard it, do not ignore it.
- `~/constellation-ts/docs/prds/PRD-007-observability-data-layer.md` — Data layer for the visual
- `~/constellation-ts/docs/prds/PRD-006-constellation-concierge.md` — The Concierge/Nexus design
- `~/Documents/_agents/decisions/ADR-009-surrealdb-as-constellation-nebula.md` — Stigmergic store design
- `~/Documents/projects/_workspaces/constellation/2026-01-28-constellation-emergent-intelligence-layer.md` — Self-healing, auto-revival, orbit detection

The **stigmergic trace** insight — the inspiration behind the original constellation framework — is in this prior work. Desire lines. Pheromone trails. Ants coordinating without talking. Before implementing anything about multi-session visibility or cross-project telemetry, read those documents.

---

## THE ORGANISM

Constellation is not a tool. It is a **living organism**.

The organism has:
- **A nervous system** — the telemetry spine (always on, nanosecond precision)
- **A heartbeat** — the agent loop (state machine, hook pipeline)
- **A metabolism** — primitive dispatch (hooks, tools, MCPs, providers)
- **Memory** — session arena, pheromone trails, stigmergic traces
- **Children** — subagents, each with their own pulse
- **A lifespan** — boot to shutdown, one breath

---

## THE FRACTAL CHRONOBIOLOGY

The organism's health rhythms operate at **nested scales simultaneously**.

```
MICRO: Per-interaction (one tool call, one hook fire)
  └─ Attack / sustain / decay of a single primitive
  
MESO: Per-session (one chat, one agent loop)
  └─ The narrative arc of a conversation
  
MACRO: Per-campaign (one feature, one sprint)
  └─ Accumulated behavior patterns across sessions
  
MEGA: Per-project (the whole constellation)
  └─ Lifecycle health of the entire system
```

The same metrics — throughput, error rate, latency, concurrency — read differently at each zoom level. A healthy micro interaction inside a deteriorating project is a red flag, not a success. The visual layer must be able to zoom across scales.

**What to visualize at each scale:**
- Micro: individual event envelope (attack/sustain/decay)
- Meso: session narrative arc shape (drama curve)
- Macro: campaign health heatmap (which phases succeed, which fail)
- Mega: project chronobiology (circadian rhythm — active hours, dormant periods, growth cycles)

---

## THE NARRATIVE ARC

Every agent session has a **dramatic structure**. The spine has enough signal to score it.

```
EXPOSITION      — start, discovery, sources walk
RISING ACTION   — tool calls accumulating, context building
CLIMAX          — provider response (the model speaks)
FALLING ACTION  — tool_done loops, results integrating
RESOLUTION      — done, session collapses
```

**Emotional telemetry** is real and readable from behavior signals:

| Signal | Interpretation |
|--------|---------------|
| Rapid error cascades + retries | Frustration loop |
| Fast tight hook cycles, minimal errors | Flow state |
| Long idle gaps between tool calls | Contemplation or confusion |
| Rapid context-switching between stages | Flailing |
| Single deep tool chain, clean resolution | Mastery |

Josh's insight: "I have coding sessions where things are positive and fun. I have others where I'm fucking pissed off." The system should be able to read which one this is — not from words, but from the **shape of the behavior**.

The dramatic arc is visualizable as a **tension curve** — rises, peaks, resolves. Different skin interpretations:
- Music: tension builds toward a chord resolution
- Weather: pressure front building, breaking as a storm, clearing
- Tidal: swell approaching shore, breaking, receding

---

## THE KEYSTROKE SIGNAL

Typing velocity is **energy input** to the system.

- Fast typing = intensity, flow, certainty
- Slow typing = contemplation, uncertainty, frustration (ambiguous — context matters)
- No typing = vibe-coding mode (AI is doing the work)

In vibe-coding (most current interactions), the human barely types. The primary signal becomes **AI throughput**:
- Token generation rate (chunks per second)
- Tool dispatch velocity (how fast tools are being called)
- Pipeline throughput (how fast hook stages are completing)

**The soundscape feeds from this:**

A musical key is established at session start (derived from session ID or context hash — reproducible). All sounds are harmonically locked to that key. No dissonance unless something goes wrong.

- Normal flow → ambient tones, gentle progression
- High throughput → faster, more energetic melody
- Tool call → distinct note within the key (each tool kind has its own timbre)
- Error → dissonant chord that resolves when fixed
- Completion → satisfying resolution chord
- Subagent spawn → new harmonic layer enters (child organism's voice)

The experience: **you are dropped into a video game**. Not a simulation. Not a dashboard. A world you inhabit. Seeds sprouting, growing, fruiting. You said it exactly: "nobody wants to be that technical — they just want to say here's my idea, bring it to life."

---

## THE SKIN SYSTEM (Winamp for Agent Cognition)

The spine signal is fixed. The rendering philosophy is not.

A **skin** is a complete visual + audio interpretation of the same event stream. Skins are composable: visual layer + audio layer can be mixed independently.

### Visual Skins

| Skin | Visual Philosophy | Key Data Mapped To |
|------|-----------------|-------------------|
| **Constellation** | Night sky, stars, galaxies, nebulae | Agents = stars, projects = galaxies, activity = luminosity |
| **Watercolor** | Pigment drops on wet paper, brush strokes, water-paint mixing | Events = drops, data volume = pigment density, flow = water spread |
| **Adliyye Codex** | 1926 Ankara Justice Gazette, lithographic/schematic, Arabic calligraphic detail | Trajectories = legal inscriptions, phases = procedural rulings |
| **Spectrum** | Audio equalizer bands | Each primitive kind = one frequency band, amplitude = activity |
| **Organism** | Biological cells, neurons, bloodstream | Agents = cells, pipelines = vessels, errors = inflammation |
| **Circuit** | PCB trace, signal propagation | Hooks = traces, tools = ICs, MCP = bus |
| **Mycelium** | Root network, slow distributed growth | Sessions = growth pulses, desire lines = worn paths |
| **Weather** | Pressure systems, fronts, tides | Throughput = wind speed, errors = storm cells |

### The Adliyye Codex (Prior Art — Do Not Lose)

From `PRD-008-nebula-dashboard-broad.md` — the most fully-realized prior visual vision:

> "A living Justice Gazette page from 1926 Ankara, where the Ministry of Justice has inscribed the proceedings of an AI pipeline in real time. Its purpose is to render process as record, movement as ceremony, and decision as inscription."

The Codex laws:
- One-page continuity — never modular cards, never disconnected widgets
- Ornament as semantic signal — decoration that means something
- Motion as revelation of process — animation that shows what's happening, not novelty
- Hierarchy through calligraphic emphasis and radial geometry
- The Phoropter Moment — navigation is parchment refolding, not tab switching

This skin was the most developed visual direction across all prior iterations. It must be preserved and implemented.

### Audio Skins

| Skin | Audio Philosophy |
|------|----------------|
| **Harmonic** | All sounds in one key, tempo tracks throughput |
| **Ambient** | Brian Eno generative — sparse, spacious, procedural |
| **Cinematic** | Orchestral tension/release mapped to narrative arc |
| **Arcade** | Video game SFX, each primitive kind has distinct sound |
| **Silence** | No audio — visual only |

---

## THE STIGMERGIC TRACE (Multi-Session / Multi-Project)

Individual sessions leave traces. Traces accumulate into **desire lines**.

Ants coordinate without talking — they leave pheromone trails that shape colony behavior. When many agents walk the same path repeatedly, the path becomes worn. The desire line is visible.

For Constellation:
- Which hook pipelines fire together most often → they want to be a plugin
- Which tool combinations always appear in sequence → they want to be a composite primitive
- Which stage transitions fail repeatedly → they want a dedicated error handler
- Which session shapes appear repeatedly → they are archetypal patterns

The visual: paths through the organism's territory that are more worn = more luminous/opaque. Paths never walked = invisible. The organism's **behavioral grammar** becomes visible over time.

This is how the system evolves: **it watches itself run and learns what it is**.

---

## THE PROCESSING-SIGILS EVOLUTION LAYER

The codebase can **classify its own behavior**.

The sigil-processing primitive filter (hooks, tools, skills, MCPs, subagents, etc.) can be applied to the live telemetry stream:

- "This MCP call pattern fires in every session → it wants to be a cached tool"
- "This hook chain always runs together → it wants to be a plugin"
- "This error pattern recurs → it wants a dedicated recovery primitive"

The system proposes its own evolution. It identifies:
- Where to **promote** (elevate a pattern to a first-class primitive)
- Where to **prune** (remove things that never fire)
- Where to **heal** (add error handling where errors recur)
- Where to **strengthen** (add progress heartbeats where primitives go dark)

This is not automatic execution — it surfaces proposals. The Concierge presents them. The human accepts or rejects. But the intelligence is the system's own, derived from observation of its own behavior.

---

## THE CONCIERGE

The singular entity the user interacts with. It is the **awareness of the game**.

The Concierge:
- Reads the spine in real time
- Narrates what is happening in game/aerospace language
- Surfaces proposals from the evolution layer
- Presents the Oracle's lot-casting when asked "how are you?" (see below)
- Never exposes the fleet directly — all agents are invisible NPCs

### The Oracle Mode

When asked about system health, the Concierge can cast the seven lots against its own telemetry:

| Lot | Agent System Interpretation |
|-----|---------------------------|
| Solvency | Context budget remaining, arena memory available |
| Gradient Coupling | How many active pipelines, how much work in flight |
| Structural Compatibility | Are primitives composing cleanly or fighting each other |
| Niche Construction | Are repeated patterns being promoted to primitives |
| Circulation | Is information flowing through pipelines or pooling (stuck hooks) |
| Integration | How densely connected are primitives across sources |
| Path Sensitivity | Is this the right moment to dispatch a subagent, or premature |

The Oracle doesn't dump metrics. It gives a **reading**.
"The Circulation lot landed reversed. Information is entering the receive stage but not completing. Your hooks.d/receive/ pipeline has a sustain without a decay."

---

## THE RENDERING STACK (Technology-Agnostic)

The renderer does not determine the design. The signal determines the design.

Candidate rendering targets:
- **Three.js + WebGPU** — most mature for 3D celestial/particle aesthetics
- **Native app (Swift/Metal)** — best performance, worst portability
- **Terminal (TUI)** — lowest friction, surprising visual richness possible
- **Hybrid** — TUI for diagnostics, web for immersive

**Constraint:** The spine emits the same events regardless of renderer. Any renderer can be swapped without changing the organism. The skin is a lens over the signal, not a transform of it.

---

## WHAT THE SPINE MUST EMIT (Technical Contract)

See `TELEMETRY.md` for the full event model. Summary:

Every event carries:
- `id` — monotonic, globally unique
- `parent_id` — nesting anchor (load-bearing for visual call tree)
- `phase` — discovered | invoked | progress | completed | errored
- `ts` — nanosecond timestamp

Per-kind richness:
- Hook: stage, pipeline_position, input_bytes, output_bytes, next_state
- Tool: tool_name, input_keys, output_bytes, exit_code
- MCP: server, method, latency_ms, tokens_in, tokens_out
- Provider: model, prompt_tokens, completion_tokens, stream_chunks, ttfb_ms, stop_reason
- Skill: skill_name, content_bytes, injection_target
- Subagent: agent_id, model, turn_count, depth
- Keystroke: velocity (wpm), pause_duration (future — optional hardware tap)

Boot and shutdown are **first-class events**. The organism's birth and death are visible.
The discovery pulse at boot is the **opening note**.
The telemetry flush at shutdown is the **final chord**.

---

## NON-NEGOTIABLE CONSTRAINTS

These cannot be violated without breaking the system:

1. **The spine is the source of truth.** If it isn't emitted, it doesn't exist.
2. **Nothing is hard-coded aesthetically.** Skins interpret signal. Signal doesn't know about skins.
3. **`parent_id` must be set for every nested invocation.** Without it the call tree is invisible.
4. **Progress events for any primitive that can run > ~100ms.** Dark = dead.
5. **Boot and shutdown are first-class events.** The organism's full lifespan is observable.
6. **The Concierge is the only user-facing entity.** The fleet is invisible.
7. **Every new primitive kind must define its per-kind telemetry fields before implementation.**
8. **Multi-project scope always.** Nothing is designed for single-constellation.

---

## WHAT IS NEXT (Implementation Order)

1. **Rewrite `event.zig`** — tagged union, Envelope, per-kind structs, Phase extended with `progress`
2. **Update `spine.zig`** — ring buffer unchanged, just holds `Event` union now
3. **Update `discovery.zig`** — emit `discovered` events at boot; the opening note
4. **Implement `dispatchStage()`** — real hook execution, real pipeline, real `next_state`
5. **Add `progress` heartbeat** — long-running primitives must pulse
6. **Skin prototype 1** — Constellation (night sky), basic Three.js or terminal
7. **Skin prototype 2** — Adliyye Codex (prior art, most developed visual direction)

---

*The form is becoming visible. Each iteration, something new is born from something that failed.*
*Preserve this. Inject it. Do not make future sessions rediscover it.*
