# Constellation — UI Layer & Visual Architecture
## PRD / Scope / Inspection Document
*Version: 1.0 | Date: 2026-04-05 | Status: Living Blueprint*
*Authored for handoff to any agent, collaborator, or external design partner with zero prior context.*

---

## Preamble — How to Read This Document

This document is a complete, self-contained specification for the visual and experiential layer of Constellation. It is written to be handed to any builder — human or agent — who has never seen the codebase, never heard a previous conversation, and needs to understand not just *what* to build but *why*, *how it should feel*, and *where the hard lines are*.

Three questions were continuously asked while writing this:
1. Do I have every piece of information needed to build this?
2. Have I surfaced every unspoken or hidden contextual detail, intention, and philosophical anchor from the design sessions?
3. If handed this document blind, with no other history, would a builder be able to understand the full purpose, intent, success criteria, and boundaries and complete the work exactly as envisioned?

If the answer to any of these is "no" at any point — stop. The document is incomplete. Fix it before building.

---

## 1. Vision & Philosophy

### 1.1 The Core Premise

Constellation is not a developer tool. It is not a dashboard. It is not a monitoring interface. It is not a chat UI.

**Constellation is a place you enter.**

The indie solo developer who builds Constellation runs 10–20 git-backed, actively maintained projects simultaneously. The industry's answer to this has always been: copilots, IDE integrations, chat, agents, then multi-agent systems. Every one of those answers assumed you were working on one thing at a time.

You are not.

Constellation answers the actual problem: **a living intelligence factory spanning everything you build**, abstracted to the level of a video game so the machinery never gets in the way of the work.

You don't configure it. You boot into it. You explore it. You talk to the characters inside it. Underneath, a fleet of agents is running a factory. On the surface, you are playing a game.

### 1.2 The Metaphor (Non-Negotiable)

The visual and experiential metaphor is fixed and must not be violated:

- **Stars** — individual agents, hooks, tools, active sessions, deployed services
- **Constellations** — a project, a workflow, a client engagement, a creative thread
- **Galaxies** — all projects simultaneously, visible from a single vantage point

The visual world is generated entirely from the system's own telemetry and behavioral signal. **Not mocked. Not designed. Emitted.** The world is a real-time rendering of the organism's inner life.

### 1.3 The Organism Model

Constellation is a **living organism**. Every subsystem maps to an anatomical analog:

| Organism Layer | Constellation Equivalent |
|---|---|
| Nervous system | Telemetry spine — always on, nanosecond precision |
| Heartbeat | Agent loop — state machine, arc pipeline |
| Metabolism | Primitive dispatch — hooks, tools, MCPs, providers |
| Memory | Session arena, pheromone trails, stigmergic traces |
| Children | Stars — each with their own pulse and lifespan |
| Lifespan | Boot to shutdown — one breath |

This is not decorative language. Every design decision must be consistent with the organism model. If a proposed feature feels like a "setting" or a "panel" or a "tab," it has failed the organism test.

### 1.4 The Binchotan Filter

Every design decision must pass through four purification layers before it is accepted:

1. **Minimalism** — Is this framework bloat? Reduce to the smallest primitive that works.
2. **Game, not dashboard** — Is this a menu or a table? Convert to a game mechanic or telemetry visual.
3. **Unix/Git Integrity** — Does state live in a proprietary blob? Ground truth must be human-readable, git-committable files.
4. **Memory Ownership** — Is there opacity or "magic"? Make it explicit, inspectable, understood.

If a design idea fails any of these layers, discard it and find the version that passes.

### 1.5 The Emotional North Star

The builder's north star for every design decision: **"Nobody wants to be that technical. They just want to say: here's my idea, bring it to life."**

The visual experience should feel like being dropped into a video game. Seeds sprouting. Stars pulsing. A world you inhabit. Not a simulation. Not a visualization. A world.

The user should never have to think about what the system is doing. The Concierge narrates it. The visuals express it. The work happens underneath, invisibly, faithfully.

---

## 2. Core Concepts

### 2.1 The Telemetry Spine (The Source of Truth)

The spine is the organism's nervous system. It is **non-optional and always on**.

Every event in the system — every hook fire, every tool call, every provider response, every session start and end — is emitted to the spine at nanosecond precision. The visual layer reads exclusively from the spine. **If it isn't emitted, it doesn't exist.**

The spine is not a logger. It is a **sensor array**. The visual layer is not a dashboard reading logs after the fact. It is a real-time rendering of what is happening right now inside the organism.

**The audio spectrum visualizer is the design model for this relationship:**

Each primitive kind (hook, tool, MCP, provider, skill, star) maps to a frequency band. Each band has:
- **Amplitude** — how active right now
- **Attack** — the sharp transient at invocation start
- **Sustain** — duration of in-flight execution
- **Decay** — winding-down of completion
- **Release** — teardown, return to baseline
- **Harmonics** — nested calls (e.g., hook → tool → MCP → provider)
- **Chord** — concurrent primitives firing simultaneously

This is not a metaphor for documentation. It is the **design constraint** for every event model decision.

### 2.2 The Skin System (Winamp for Agent Cognition)

The spine signal is fixed. The rendering philosophy is not.

A **skin** is a complete visual and/or audio interpretation of the same underlying event stream. Skins are independently composable: the visual layer and audio layer can be mixed and matched. The organism does not know which skin is active. The skin does not change the organism.

**This is the central architectural insight for the UI layer:** separate the signal from the rendering completely. Any skin can be built, swapped, or composed without touching the organism. The skin is a lens. The signal is the thing being seen.

### 2.3 The Concierge (The Only User-Facing Entity)

The Concierge is the singular entity the user interacts with directly. It is the awareness of the game — the Game Master, the Jarvis, the Cortana.

The Concierge:
- Reads the spine in real time
- Narrates what is happening in game/aerospace language
- Coordinates the underlying agent fleet without exposing it
- Surfaces proposals from the system's evolution layer
- Is always present, never in the way

**The fleet is invisible.** Agents are NPCs inside the world. The user does not talk to the fleet directly. The Concierge is the interface. This is non-negotiable.

### 2.4 Fractal Chronobiology (The Zoom Principle)

The organism's health rhythms operate at nested scales simultaneously:

| Scale | Scope | What's Visible |
|---|---|---|
| **Micro** | One tool call, one hook fire | Individual event envelope (attack/sustain/decay) |
| **Meso** | One session (one chat, one agent loop) | Narrative arc shape — the drama curve of the session |
| **Macro** | One campaign (one feature, one sprint) | Health heatmap — which phases succeed, which fail |
| **Mega** | One project lifetime | Chronobiology — active hours, dormant periods, growth cycles |

The same metrics (throughput, error rate, latency, concurrency) read differently at each zoom level. The visual layer must support zoom across scales. A healthy micro interaction inside a deteriorating project is a red flag, not a success.

### 2.5 The Narrative Arc (Dramatic Structure of a Session)

Every agent session has a dramatic structure. The spine has enough signal to score it.

```
EXPOSITION       — boot, discovery pulse, sources walk
RISING ACTION    — tool calls accumulating, context building
CLIMAX           — provider response (the model speaks)
FALLING ACTION   — tool_done loops, results integrating
RESOLUTION       — done, session collapses, arc completes
```

Emotional telemetry is real and readable from behavioral signals:

| Signal Pattern | Interpretation |
|---|---|
| Rapid error cascades + retries | Frustration loop |
| Fast tight arc cycles, minimal errors | Flow state |
| Long idle gaps between tool calls | Contemplation or confusion |
| Rapid context-switching between stages | Flailing |
| Single deep tool chain, clean resolution | Mastery |

The system should be able to read which of these states is active — not from words, but from the **shape of the behavior over time**. The developer who said "I have coding sessions where things are positive and fun. I have others where I'm fucking pissed off" — the system can know which without being told.

The dramatic arc is visualizable as a **tension curve**: rises, peaks, resolves. Different skin interpretations of the same tension curve:
- Music: tension builds toward a chord resolution
- Weather: pressure front building, breaking as a storm, clearing
- Tidal: swell approaching shore, breaking, receding

### 2.6 The Stigmergic Trace (Desire Lines)

Individual sessions leave traces. Traces accumulate into **desire lines**.

Ants coordinate without talking — they leave pheromone trails that shape colony behavior. When many agents walk the same path repeatedly, the path becomes worn. The desire line is visible.

For Constellation, this means:
- Arc pipelines that fire together most often → they want to be a plugin
- Tool combinations that always appear in sequence → they want to be a composite primitive
- Stage transitions that fail repeatedly → they want a dedicated error handler
- Session shapes that appear repeatedly → they are archetypal patterns

Visually: paths through the organism's territory that are more worn are more luminous or opaque. Paths never walked are invisible. The organism's **behavioral grammar** becomes visible over time.

This is how the system evolves: it watches itself run and learns what it is.

### 2.7 The Context Pane (Novel — Industry Gap)

**This concept does not exist in any current product. It is Josh's invention.**

There are two distinct things that must not be conflated:

**A) The Full Context Window (The Reel)**
- Industry standard. Append-only. Turn-by-turn. Grows until compaction.
- Every word ever said. A read-only historical artifact.
- Spine event: `ContextWindowEvent` — records each append, contributor kind, bytes added, running total, turn index.

**B) The Context Pane (The Aperture)**
- Not a summary. Not a compressed view. A **continuously-maintained quantum collapse** of the full window.
- Can pull from anywhere on the reel — a phrase from turn 1, a word from turn 47, arc output from three sessions ago.
- Compositionally intentional: assembles what *matters* at any moment, not what happened in order.
- Signal-driven and user-curated: phrases that resonated stay. Load-bearing things are pinned by the user. Everything else is available to collapse.
- The microfiche metaphor: the reel is the full context. The aperture (the pane) shows a collage pulled from across the entire reel — not just the current position.
- Always a configured fixed size (e.g. `PANE_SIZE_BYTES`). This is a Constellation-level constraint, independent of any model's context limit.

**The industry gap:** No one treats the context window as a rolling aperture. Everyone treats it as a pile that grows until it explodes. The pane is the elegant solution: a fixed-size, continuously-maintained, semantically-curated view that makes the pile traversable without ever losing the full reel.

**Two operating modes:**

| Mode | Description |
|---|---|
| **Simple (default)** | Recent turns at full fidelity + summarized older turns + summarized arc outputs |
| **Mosaic** | Stained glass construction. Each shard is individually curated. Signal-driven selection from across the full reel. User can pin specific phrases, concepts. The pane reshapes continuously as conversation evolves. |

**Spine events for the pane:**
- `ContextWindowEvent` — every turn append (passive, records the reel growing)
- `PaneEvent` — every recomposition (active, records what the pane now contains and why)
- `PanePinEvent` — user-intentional marker ("keep this, this is load-bearing")

**Open design questions (unresolved, must be settled before implementation):**
1. Is pane recomposition triggered after every turn, on a threshold, or both?
2. Is pane collapse blocking (next arc waits) or async (arc fires, pane catches up)?
3. What is the compression integration point? Does Constellation pipe tool outputs through a compression layer before they hit the context window, or does the pane layer apply its own compression strategy?
4. How does the pane interact with arc outputs specifically? Arc outputs are structured — can structure be preserved through pane compression?
5. Does the pane have its own spine event kind or does it reuse `ContextWindowEvent` with a different contributor field?

---

## 3. Functional Requirements

### 3.1 The Rendering Contract

**FR-01:** The visual layer must read exclusively from the telemetry spine. No data source other than the spine may drive visual state.

**FR-02:** Any renderer (web, native, terminal, hybrid) must be swappable without changing the organism. The spine's event format is the interface contract.

**FR-03:** Every primitive kind must have a distinct visual and/or audio representation within each skin. The distinction must be perceptible at a glance — not requiring reading or interpretation.

**FR-04:** The visual layer must support zoom across the four chronobiological scales (micro, meso, macro, mega) without losing continuity. The user should be able to zoom from a single tool call to the entire project lifetime in one fluid gesture.

**FR-05:** The system must support multiple simultaneous constellations (projects) visible from a single vantage point. Single-project scope is an explicit non-goal and will not be accommodated.

### 3.2 The Skin System

**FR-06:** A skin is a composable pair: visual interpretation + audio interpretation. Each may be selected independently.

**FR-07:** The system must ship with at minimum two distinct visual skins, each fully realized:
- **Constellation** — the primary night-sky metaphor
- **Adliyye Codex** — the prior-art 1926 Ankara Justice Gazette aesthetic (see Section 5 for full specification)

**FR-08:** Additional skins are extensions, not core. They must not be blocked on for launch.

**FR-09:** A skin definition must be fully declarative — a mapping from event types and signal values to visual/audio outputs. No skin may contain imperative logic about what the organism is doing.

### 3.3 The Concierge Interface

**FR-10:** The Concierge is the only direct interaction surface for the user. No other entity in the system is directly addressable by the user.

**FR-11:** The Concierge must narrate system state in game/aerospace language, not technical/developer language. "Burn sequence active" not "hook pipeline executing." "Signal lost on sector 4" not "MCP call timeout."

**FR-12:** The Concierge must surface the Oracle reading on demand (see Section 2, Oracle Mode). The Oracle translates spine telemetry into a seven-lot reading that describes system health in interpretive, not numerical, terms.

**FR-13:** The Concierge must be able to present proposals from the system's evolution layer — patterns it has detected that suggest a promotion, pruning, healing, or strengthening action.

### 3.4 The Soundscape

**FR-14:** A musical key is established at session start, derived deterministically from session context (e.g., a hash of session ID). All sounds within a session are harmonically locked to that key. Dissonance is reserved exclusively for error states.

**FR-15:** Audio primitives per event kind:

| Event Kind | Audio Response |
|---|---|
| Normal flow | Ambient tones, gentle harmonic progression |
| High throughput | Faster, more energetic melodic movement |
| Tool call | Distinct note within the key (each tool kind has a unique timbre) |
| Error | Dissonant chord that resolves when the error is resolved |
| Completion | Satisfying resolution chord |
| Star spawn | New harmonic layer enters (the child organism's voice joins) |
| Session boot | Opening note — the organism takes its first breath |
| Session shutdown | Final chord — the organism exhales |

**FR-16:** Audio must be independently toggleable (Silence skin is a valid choice).

### 3.5 The Boot Sequence

**FR-17:** System boot is a first-class visual event. It is the opening ceremony of the organism's life, not a loading screen.

**FR-18:** The boot sequence must:
- Begin with the Discovery Pulse — all primitives found, named, surface-lit
- Render each discovered primitive as it appears (not as a batch)
- Establish the musical key for the session
- Complete by dropping the user into the Constellation World

**FR-19:** The boot sequence must feel like a console game cold-open, not an application loading spinner.

### 3.6 NPC Agents (Stars)

**FR-20:** Every agent in the fleet is a Non-Player Character (NPC) inside the Constellation world. NPCs must have three distinct layers:

| Layer | What It Is |
|---|---|
| **Core** | Baked-in factory role. Hooks, tools, function. Never changes. |
| **Surface** | Visible in the world. Pulsing, animated, inspectable in real time. |
| **Conversation** | Approachable in RPG style. Context-dependent modes (see below). |

**FR-21:** NPC conversation modes are context-dependent and emergent — they must not be explicitly selected by the user:

1. **Hint mode** — NPC tells you something true about the current factory state, campaign, or phase
2. **Character mode** — NPC is playful, atmospheric, in-world flavor
3. **Offshoot mode** — spawns a full derivative instance with its own personality, system prompts, and memories. Still tied to its original factory role.

**FR-22:** Stars must visually pulse in response to their real-time activity levels as emitted by the spine. A dormant star is dim. An active star is bright. A star in error is distinctly marked — without resorting to dashboard-style red indicators.

### 3.7 Factory Phases (In-World Visibility)

Factory phases are visible as game mechanics, not UI states:

| Phase | In-World Name | Visual Mechanic |
|---|---|---|
| Ideate | Signal Acquisition | Pulling down intent, beams converging |
| Plan | Navigation Lock | Dependency map forming, course charted |
| Implement | Burn Sequence | Active mutation, energy expenditure |
| Test | Telemetry Verification | Signal comparison, alignment verification |
| Collapse | Re-entry | Distillation, compression, return to ground |

---

## 4. Architecture Flow (High-Level Only)

The following describes the system's data and rendering flow. No implementation technology is specified. The architecture must be derivable from first principles by any competent builder.

```
[Organism Layer]
  Every primitive that fires → emits Event to Spine
  Event carries: id, parent_id, phase, timestamp, per-kind payload

[Spine Layer]
  Ring buffer — bounded, always-on, nanosecond precision
  Events flow in one direction: organism → spine → consumer
  The spine never writes back to the organism

[Skin Consumer Layer]
  Reads event stream from spine
  Maps event types + signal values → visual state + audio state
  Maintains its own rendering state — the skin is stateful, the spine is not
  Multiple skins may read the spine simultaneously

[Visual Renderer]
  Receives visual state from skin consumer
  Renders in real time — immersive, 3D-capable, ephemeral
  Technology-agnostic: web, native, terminal, or hybrid
  The renderer does not know about events — only about visual state

[Audio Renderer]
  Receives audio state from skin consumer
  Produces soundscape locked to session key
  Independently composable with visual renderer

[Concierge Layer]
  Reads spine and visual state
  Translates to narration in game language
  Presents Oracle readings and evolution proposals
  Single interaction surface for the user

[Ground Truth Layer]
  Human-readable, git-committable files
  The visual world is an overlay on ground truth
  Ground truth is editable outside the world
  The organism does not depend on the visual world to function
```

**Critical constraint:** The spine is the only data flow between the organism and the visual layer. There is no callback, no shared state, no bidirectional coupling. The organism emits. The skin listens. The renderer renders. These are one-directional dependencies.

---

## 5. The Adliyye Codex Skin (Prior Art — Full Specification)

This skin is the most fully-realized visual direction from all prior design iterations. It must be preserved exactly as designed. Do not simplify it. Do not modernize it. It is a complete aesthetic system.

### 5.1 The Concept

> "A living Justice Gazette page from 1926 Ankara, where the Ministry of Justice has inscribed the proceedings of an AI pipeline in real time. Its purpose is to render process as record, movement as ceremony, and decision as inscription."

The Adliyye Codex treats every agent action as a legal proceeding being inscribed into the official record. The aesthetic is Ottoman-era official document design — lithographic, schematic, with Arabic calligraphic detail. The mood: solemn, precise, alive.

### 5.2 The Codex Laws

These are invariants. They cannot be violated within this skin:

1. **One-page continuity** — Never modular cards, never disconnected widgets. The entire interface is one living parchment.
2. **Ornament as semantic signal** — Every decorative element means something. Borders, flourishes, and geometric patterns are data, not decoration.
3. **Motion as revelation of process** — Animation shows what is happening, not visual novelty. A flourish appears because a decision was inscribed, not because the designer wanted movement.
4. **Hierarchy through calligraphic emphasis and radial geometry** — Importance is communicated through scale, script weight, and position — not color or conventional UI hierarchy.
5. **The Phoropter Moment** — Navigation is parchment refolding, not tab switching. Moving between views is a physical gesture of the document itself.

### 5.3 Event Mappings for the Codex

| Event | Codex Rendering |
|---|---|
| Session boot | The gazette masthead inscribes — date, session ID as official record number, Ministry seal appears |
| Discovery pulse | Sources listed as official registry entries in a margin column |
| Hook pipeline fires | Procedural ruling inscribed in main body — each stage a numbered clause |
| Tool call | Footnote citation appears, linked to the main clause |
| MCP call | Dispatch notation in margin — foreign ministry reference |
| Provider response | The model's words appear as testimony, set in a distinct calligraphic register |
| Error | An erratum clause is inscribed — correction language, crossed-through text |
| Session collapse | Proceedings concluded. Seal applied. Parchment rolls closed. |

---

## 6. Non-Functional Requirements

**NFR-01: Latency.** The visual layer must reflect spine events within one rendered frame of their emission. The experience of the visual layer lagging behind the organism is a failure state.

**NFR-02: Multi-project scale.** The system must remain performant with 10–20 simultaneous constellations in view. Performance degradation at scale is a design failure, not an implementation challenge.

**NFR-03: Skin isolation.** A skin crash or rendering failure must not affect the organism. The organism runs whether or not anyone is watching.

**NFR-04: Technology neutrality.** No rendering technology is chosen at this stage. The architecture must not foreclose on any of: web (Three.js / WebGPU), native (Swift/Metal/OpenGL), terminal (TUI), or hybrid. The event model is the interface contract.

**NFR-05: Ground truth integrity.** The visual world is an overlay. All real state lives in human-readable, git-committable files. The visual layer may not mutate state. It reads. It renders. It narrates. It does not write.

**NFR-06: Boot time.** The organism must be usable (all primitives discovered, spine active) before the boot sequence visual completes. The visual sequence is ceremonial, not blocking.

**NFR-07: Audio independence.** The soundscape must be optional. The system must be fully functional and expressive with audio disabled. Audio is enhancement, not information delivery.

**NFR-08: Accessibility.** The visual language of the system must not rely solely on color to convey meaning. Every state distinction must have a shape, motion, or spatial analog.

---

## 7. Builder & User Flows

### 7.1 The User's First Boot

```
1. User boots Constellation
2. Boot sequence begins — orchestral opening note establishes session key
3. Discovery pulse fires — each primitive appears individually as it is found
   (not batched, not listed — each one materializes in the world)
4. The Concierge speaks: "Signal acquisition complete. 
   [N] constellations in view. [N] stars active."
5. User is dropped into the Constellation World
6. User may speak to the Concierge at any point
7. NPCs pulse with their real-time activity levels
8. The visual world reacts to every primitive that fires beneath it
```

### 7.2 The User During a Session

```
1. User gives intent to the Concierge
2. Concierge coordinates the fleet (invisible to user)
3. Stars light up as agents become active
4. The narrative arc begins forming — the tension curve rises
5. Provider calls produce particle emission or inscription (skin-dependent)
6. Tool calls produce distinct audio notes within the session key
7. Errors produce dissonant chords that resolve when fixed
8. The Context Pane continuously reshapes (invisible unless the user inspects it)
9. Session completes — arc resolves — the tension curve falls
10. Concierge narrates the outcome in game language
```

### 7.3 The Builder Adding a New Skin

```
1. Define the event-to-visual mapping for each primitive kind
2. Define the event-to-audio mapping (or inherit from an existing audio skin)
3. Define the motion philosophy (what animations mean, not just look like)
4. Register the skin with the skin consumer layer
5. The skin reads from the spine — it needs no other integration
6. Test by running the organism and observing the skin's response
7. No organism code is touched
```

### 7.4 The System Proposing Its Own Evolution

```
1. Stigmergic trace layer identifies a desire line
   (e.g., hook A + tool B + MCP C always fire together in sequence)
2. System generates an evolution proposal
3. Concierge presents it: "Navigation pattern detected. 
   Sector 7 arc always traverses the same three waypoints. 
   Promote to composite primitive?"
4. User accepts or rejects
5. If accepted, the pattern is codified — the scaffold is promoted, the redundancy is pruned
6. The organism is now slightly different — it evolved
```

---

## 8. Success Metrics

The following conditions indicate the UI layer is working correctly. They are behavioral, not numerical.

**SM-01: The 30-second test.** A person who has never seen Constellation should be able to understand that something meaningful is happening within 30 seconds of boot, without reading any text.

**SM-02: The mood test.** A person watching a session should be able to identify — without technical knowledge — whether the session is flowing smoothly or struggling. They should feel it from the visual and audio alone.

**SM-03: The Winamp test.** A completely different skin applied to the same session should feel like a completely different aesthetic experience but communicate exactly the same information. If the two skins convey different meanings from the same events, the skin system is broken.

**SM-04: The developer test.** A developer using Constellation daily should never find themselves inspecting raw logs. If they reach for a log file to understand system state, the visual layer has failed.

**SM-05: The game test.** A person sitting next to a developer using Constellation should be able to watch and find it interesting — not because they understand it technically, but because it feels alive. If it looks like a dev tool, it failed.

**SM-06: The silence test.** With audio off, no information should be lost. Everything the audio communicates must also be visible. If the audio was carrying signal that the visual was not, fix the visual.

**SM-07: The zoom test.** A user should be able to move from watching a single tool call's lifecycle to viewing the entire project's month-long health pattern in a single continuous gesture. If they have to switch views, navigate menus, or leave the world to do it, the zoom model has failed.

---

## 9. Future Extensions

The following are explicitly **not** in scope for the initial build but must not be foreclosed by architectural decisions:

**FE-01: Mobile companion.** A read-only view of the Constellation World on a mobile device. The event stream is already network-capable — this is a new skin, not a new system.

**FE-02: Multi-user constellations.** Multiple developers sharing a single Constellation World, each with their own fleet. The stigmergic trace layer already supports this philosophically — it needs a coordination protocol.

**FE-03: Skin marketplace.** Community-created skins distributed and installed as packages. The skin system is already isolated — this is packaging and discovery, not architecture.

**FE-04: Voice Concierge.** The Concierge speaks aloud using voice synthesis. The narration layer is already separate — this is an output modality change.

**FE-05: Physical hardware integration.** Keystroke velocity from a hardware tap device. Ambient display on a secondary screen. Haptic feedback on flow state transitions. All of these are new inputs/outputs to the skin consumer layer.

**FE-06: The Oracle as a ritual.** A dedicated invocation mode where the user asks the Oracle a direct question and receives a full seven-lot reading as a ceremony — with visual accompaniment, not just text.

---

## 10. Scope Boundaries

### 10.1 What Is In Scope

- The visual skin system (architecture + at least two skins: Constellation and Adliyye Codex)
- The audio skin system (architecture + at least two audio skins: Harmonic and Silence)
- The Concierge interface (narration, Oracle mode, evolution proposals)
- The boot sequence visual ceremony
- NPC agent visual representation (surface layer — pulse, animation, inspectability)
- The Context Pane (design and event model — implementation phase to be sequenced separately)
- The stigmergic trace visual layer (desire lines becoming visible over time)
- The fractal chronobiology zoom model (micro → mega)
- Multi-constellation (multi-project) simultaneous view

### 10.2 What Is Explicitly Out of Scope

- The organism itself (hooks, tools, MCPs, providers, arc pipeline) — this is the engine, not the UI
- The telemetry spine implementation — the UI layer consumes it, does not build it
- Any specific rendering technology decision — technology-agnostic until a separate decision is made
- Context window management at the model/provider level — the pane is above this, not the same thing
- Any feature that requires the visual layer to write state — the visual layer is read-only
- Any feature that is only meaningful for a single project — multi-constellation scope is required
- Dashboard-style views: tables, charts, graphs, panels — these are explicitly prohibited by the Binchotan filter

### 10.3 The Hard Lines (Invariants That Cannot Be Violated)

1. **The spine is the source of truth.** If it isn't emitted, it doesn't exist. The visual layer never sources data from anywhere else.
2. **Nothing is hard-coded aesthetically.** Skins interpret signal. Signal doesn't know about skins.
3. **The Concierge is the only user-facing entity.** The fleet is always invisible.
4. **The visual layer is read-only.** It never writes state. It is a lens, not a controller.
5. **Multi-project scope always.** Everything is designed for 10–20+ simultaneous constellations.
6. **Skins are isolated from the organism.** A skin failure cannot affect execution.
7. **Boot and shutdown are first-class events.** The organism's full lifespan is observable and ceremonial.
8. **Ground truth is files.** Human-readable, git-committable, editable outside the world.

---

## Appendix A — Glossary

| Term | Definition |
|---|---|
| **Spine** | The telemetry event stream — the organism's nervous system. All visual state derives from here. |
| **Skin** | A complete visual + audio interpretation of the spine event stream. Composable and swappable. |
| **Concierge** | The singular user-facing entity. Game Master, Jarvis, Oracle. The awareness of the game. |
| **Star** | An individual agent, hook, tool, or active session. An NPC in the Constellation World. |
| **Constellation** | A project, workflow, or creative thread. A named grouping of stars. |
| **Galaxy** | All constellations simultaneously. The full view. |
| **Desire Line** | A stigmergic trace — a path worn by repeated behavior. Becomes luminous over time. |
| **Narrative Arc** | The dramatic structure of a session. Exposition → Rising Action → Climax → Falling Action → Resolution. |
| **Context Pane** | The continuously-maintained fixed-size aperture on the full context window reel. Josh's invention. |
| **Context Window** | The full append-only reel of everything said and done in a session. The raw record. |
| **Adliyye Codex** | The 1926 Ankara Justice Gazette skin — the most fully realized prior visual direction. |
| **Chronobiology** | The organism's health rhythms at nested scales: micro, meso, macro, mega. |
| **Binchotan Filter** | The four-layer purification test every design decision must pass. |
| **Oracle Mode** | The Concierge's seven-lot reading of system health — interpretive, not numerical. |
| **NPC** | Non-Player Character. An agent in the fleet. Visible in the world. Never directly addressable by the user. |
| **Discovery Pulse** | The boot-time event where all primitives are found, named, and surface-lit. The opening note. |
| **The Fold** | The collapse phase — session ends, memory distills, scaffolding is destroyed. Zero residue. |

---

## Appendix B — Prior Art to Review Before Building

The following documents contain rich nuance that must not be lost. Any builder working on the visual layer must read these before writing code:

| Document | Location | Why It Matters |
|---|---|---|
| PRD-008-nebula-dashboard-broad.md | `~/constellation-ts/docs/prds/` | The Adliyye Codex — complete visual philosophy. One sacred page. |
| PRD-007-observability-data-layer.md | `~/constellation-ts/docs/prds/` | Data layer design for the visual — event model prior art |
| PRD-006-constellation-concierge.md | `~/constellation-ts/docs/prds/` | The Concierge/Nexus design — interaction model |
| ADR-009-surrealdb-as-constellation-nebula.md | `~/Documents/_agents/decisions/` | Stigmergic store design — the desire line substrate |
| 2026-01-28-constellation-emergent-intelligence-layer.md | `~/Documents/projects/_workspaces/constellation/` | Self-healing, auto-revival, orbit detection |
| VISION.md | `~/constellation-zg/` | Current canonical design intent — living document |
| PROGRAM.md | `~/constellation-zg/` | The soul, the core loop, the never-stop constraints |
| TELEMETRY.md | `~/constellation-zg/` | Full event model specification — the spine contract |

---

*This document is a living blueprint. When design decisions are made, update it. When scope changes, update it. When a hard line is violated, update it and capture why. The document is the source of truth for intent. The code is the source of truth for implementation. They must stay aligned.*
