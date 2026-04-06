# Constellation UI Layer — Synthesis Document
## Reconciliation of Claude PRD + Grok PRD
*Version: 1.3 | Date: 2026-04-05 | Status: Active Design Artifact — All OQs closed. Phase 0 fully unblocked.*
*Synthesized from: PRD-constellation-ui-layer.md (Claude) + PRD-constellation-ui-GROK.md (Grok)*
*v1.3: Fractal scaling canonized. Skin/Theme architecture added. Adliyye Codex fully specified. OQ-10, 11, 13 closed.*

---

## Purpose of This Document

Two independent design partners — Claude and Grok — produced parallel PRDs for the Constellation UI layer from the same source vision. This document is not a summary of either. It is a **reconciliation and deepening** — identifying where the two documents converge, where they diverge, and where neither went.

This is the living blueprint. The two source PRDs are historical inputs. This document is what builders read first.

---

## Part 0 — Fractal Scaling of the Organism

*Canonized 2026-04-05 based on Josh's developer clarification. All builders must internalize this before reading further.*

Constellation has always been one organism expressed at multiple scales simultaneously. Understanding which scale you are working at determines how you read every design decision in this document.

### The Three Fractal Levels

**Level 1 — The Zig Harness (Current Foundation)**
The universal substrate. Nine primitives, arcs, telemetry spine, analytics layer, hooks, tools, MCPs, providers. Every event at this level is a base-level particle/star. This is what Constellation Zig is building now. It is the soil.

**Level 2 — The Single Agent**
A fractal instance of the full harness. One agent can contain the entirety of Constellation Zig within its own boundaries — its own arc pipeline, its own telemetry, its own primitive dispatch. The agent is a plant that grows in the soil.

**Level 3 — The Orchestrated Fleet (Original Constellation Vision)**
Multiple agents coordinating through the 4-phase workflow (minimum 6 agents) to deliver scoped work across any domain. This is the garden. The fleet is not a special case — it is Level 2 repeated and coordinated. The same harness primitives, viewed from further away.

### What Changes at Each Level

The enriched event stream, the boid physics, the analytics layer, and the spine contract are **identical at all levels**. What changes is the semantic mapping of what a star/particle *represents*:

| Level | Star/Particle Represents |
|---|---|
| Zig Harness | A primitive event (hook fire, tool call, arc phase transition) |
| Single Agent | An internal arc or sub-task performed by that agent |
| Orchestrated Fleet | An entire agent, or a phase milestone in the 4-phase workflow |

### Where the Adliyye Codex Lives in This Model

The Adliyye Codex was designed as the **visual reporting layer for Level 3** — the orchestrated fleet. Trajectories, sprouts, houses, pheromones, the five named views — these are fleet-level concepts. The Codex reads the garden, not the soil.

This is not a conflict. The spine emits the same events at all levels. The Codex skin interprets clusters of base-level particles as trajectories and sprouts when operating at fleet scale. The same physics, the same enriched events, a higher semantic lens.

**The implication for builders:** The Codex skin is not wrong for the Zig harness. It is the skin you activate when the harness is being used inside an orchestrated fleet. At the primitive level, the Constellation skin (night sky, boid particles) is the natural default. At the fleet level, the Codex is the ceremonial reporting layer. Both are first-class. Neither is a retrofit.

---

## Part 1 — Where Both Documents Agree (Invariants)

These emerged independently from both design partners. They are not up for debate.

### 1.1 The World Is Emitted, Not Designed
The visual layer has no hardcoded aesthetics. Everything visible is a consequence of something real happening inside the organism. A star pulses because an agent is active. A swarm coheres because events are clustering. A parchment inscription appears because a hook fired. The world is the system's self-portrait in real time.

**Implication:** Never ask "what should this look like?" Ask "what is happening right now, and how should that be made visible?"

### 1.2 The Multi-Project Multiverse Is the Primary Scale
The galaxy view — all projects simultaneously visible — is not a zoom-out feature. It is the home screen. The user never loses sight of the whole.

### 1.3 Zoom Is a Continuous Gesture, Not a Mode Switch
Galaxy → constellation → star → individual event. One gesture. No navigation menus. No tabs. No mode changes. The user moves through the world.

### 1.4 Skins and Themes Are Independent of Signal
The spine signal is the diamond. Skins/refractions are different ways of cutting it. Themes are different ways of polishing a given cut. The diamond doesn't know how it's being cut or polished.

### 1.5 The System Must Feel Alive, Not Transactional
The test is not "does this display the data correctly?" The test is "does this feel alive?"

---

## Part 2 — The Design System Architecture (Skin / Theme / Signal)

*Josh's developer note canonized 2026-04-05. This is the definitive three-layer model.*

### 2.1 The Three Layers

```
ENRICHED EVENT STREAM  (never changes — the single source of truth)
         ↓
      SKIN           (complete rendering paradigm — architecturally independent)
         ↓
     THEME           (surface treatment within a skin — palette, texture, tone)
```

### 2.2 The Skin

A skin is a **complete, self-contained rendering world**. It has its own visual language, its own nomenclature for the data, its own way of expressing every enriched event. Two skins share nothing internally except the event contract.

**The critical constraint Josh named:** A skin must feel like it was designed for itself — not adapted from another skin. A Watercolor skin where the Codex bones are visible underneath is a failure of craft. Each skin must feel inevitable in its own aesthetic universe.

This means:
- The Watercolor skin does not have "trajectories" or "houses" or "sprouts." It has pigment blooms, saturation fronts, water spread. It develops its own vocabulary for the same underlying data.
- The Celestial skin does not have "parchment" or "inscriptions." It has star formations, nebulae, orbital mechanics, comets.
- The Solar System skin does not have "abacus-wires." It has orbital paths, gravitational wells, planetary conjunctions.

Each skin is a complete world. The data is the same. The world is not.

**The Adliyye Codex is the default skin.** It is the reference implementation, the baseline, the most fully specified. It is not the parent class. Other skins do not inherit from it.

### 2.3 The Theme

A theme is a **surface-level treatment applied within a skin**. The visual DNA of the skin is preserved — its geometric grammar, its structural relationships, its nomenclature. Only palette, texture, and surface treatment change.

Switching themes is a toggle. Building a new skin is architecture.

**Examples:**

| Skin | Default Theme | Alternate Themes |
|---|---|---|
| Adliyye Codex | Ottoman parchment, lapis/gold/crimson | Dark mode, Modern minimal, Illuminated manuscript |
| Celestial | Deep space, natural star colors | Pastel galaxy, Monochrome nebula, Infrared |
| Watercolor | Natural pigment on wet paper | Ink wash, Gouache, Dry brush |
| Solar System | Astronomical true-color | Retro space-age, Orrery brass, Neon planetary |

### 2.4 The Hard Line on Craft

Every skin must be designed as if it were the only skin. Every theme must be designed as if the skin were being seen for the first time. Shortcuts that compromise aesthetic integrity for implementation convenience are rejected by the Binchotan filter.

The goal: something people enjoy using, want to use, and want to come back to. Craft and beauty are functional requirements, not decorative ones.

---

## Part 3 — What Grok Added (Integrated)

### 3.1 Swarm Physics — The Boid Simulation Engine
Three foundational rules (Separation, Alignment, Cohesion) plus custom forces: similarity attraction, dependency tethers, evolutionary perturbations, inter-swarm gravity. Stars cluster not because a designer said so, but because the agents they represent are doing related work.

**Design constraint:** The simulation runs at full fidelity at all zoom levels. The rendering filters. The physics don't.

### 3.2 N-Dimensional Feature Space + Projection
Particles exist in N-D feature space. The simulation runs in N-D using feature vectors to compute forces. The projection matrix maps N-D positions to 2D or 3D rendering space. Changing the projection reveals different structural relationships in the same data. Skins specify their own projection configuration.

### 3.3 Tile / Mosaic Element as the Rendering Primitive
Individual tiles are simple. Their emergent arrangement is complex and beautiful. Tile properties encode payload: shape = primitive kind, size = magnitude, color/luminosity = health, orientation = directionality, opacity = recency. Tile sets are swappable independently of force physics.

### 3.4 Derivative Metrics as First-Class Payload
Raw events are individual notes. Derivatives are chords. Computed once in the analytics layer, never independently per skin. See Appendix B for the full schema.

---

## Part 4 — The Unified Architecture

```
┌─────────────────────────────────────────────────────────────────┐
│                        ORGANISM LAYER                           │
│  Hooks · Tools · MCPs · Providers · Skills · Stars · Sessions   │
│  Emits events to spine. Knows nothing about visualization.      │
└───────────────────────────┬─────────────────────────────────────┘
                            │ events (id, parent_id, phase, ts, payload)
                            ▼
┌─────────────────────────────────────────────────────────────────┐
│                         SPINE LAYER                             │
│  Ring buffer · nanosecond precision · always on                 │
│  One-directional: organism → spine → consumers                  │
│  Never writes back to organism                                  │
└───────────────────────────┬─────────────────────────────────────┘
                            │ raw event stream
                            ▼
┌─────────────────────────────────────────────────────────────────┐
│                     ANALYTICS LAYER                             │
│  Computes derivative metrics once — never per-skin              │
│  Emits enriched events to all skin consumers                    │
└───────────────────────────┬─────────────────────────────────────┘
                            │ enriched event stream
          ┌─────────────────┼─────────────────┐
          ▼                 ▼                 ▼
┌──────────────┐   ┌──────────────┐   ┌──────────────┐
│  SKIN: Codex │   │ SKIN: Celest │   │ SKIN: Water  │
│  + Theme A   │   │  + Theme A   │   │  + Theme A   │
│  + Theme B   │   │  + Theme B   │   │  + Theme B   │
│  [full stack]│   │  [full stack] │   │  [full stack]│
└──────┬───────┘   └──────┬───────┘   └──────┬───────┘
       │                  │                  │
       └──────────────────┴──────────────────┘
                          │ visual state
                          ▼
┌─────────────────────────────────────────────────────────────────┐
│                      RENDERING LAYER                            │
│  Technology-agnostic · swappable                                │
│  Web · Native · Terminal · Hybrid                               │
└───────────────────────────┬─────────────────────────────────────┘
                            │ visual world
                            ▼
┌─────────────────────────────────────────────────────────────────┐
│                     CONCIERGE LAYER                             │
│  Orbiting attractor star · lives inside the world               │
│  Narrates in game/aerospace language · Oracle mode              │
│  Only entity that speaks directly to the user                   │
└─────────────────────────────────────────────────────────────────┘
```

---

## Part 5 — The Adliyye Codex Skin (Full Specification)
*OQ-10, OQ-11, OQ-13 closed here. Ratified 2026-04-05.*

### 5.1 Identity and Fractal Level

The Adliyye Codex is the **default skin** and the **ceremonial visual reporting layer for the orchestrated fleet (Level 3)**. It renders the collaborative ceremony of multiple agents working in harmony. It reads the garden.

> "A living Justice Gazette page from 1926 Ankara, where the Ministry of Justice has inscribed the proceedings of an AI pipeline in real time. Its purpose is to render process as record, movement as ceremony, and decision as inscription."

### 5.2 The Five Codex Laws (Invariants Within This Skin)

1. **One-page continuity** — never modular cards, never disconnected widgets. One living parchment. All transformations happen within it.
2. **Ornament as semantic signal** — every decorative element means something. Borders, flourishes, and geometric patterns are data.
3. **Motion as revelation of process** — animation shows what is happening, not visual novelty.
4. **Hierarchy through calligraphic emphasis and radial geometry** — importance is communicated through scale, script weight, and position.
5. **The Phoropter Moment** — navigation is parchment refolding, not tab switching.

### 5.3 The Five Named Views

PRD-008 defines five specific views the Codex skin must render as parchment refolds on the single sacred page:

| View | Artifact | Primary Visual Anchor |
|---|---|---|
| **Living Parchment** | Active pipeline as breathing legal instrument | Central sundial-astrolabe as system heartbeat |
| **Case File** | Single trajectory as unfolded case sheet | Pheromone trail as growing vine across the page |
| **Observatory** | Star performance register | Six illuminated medallions in sacred hexagon |
| **Rosette** | Macro analytics seal | Radiating petals; vines = growth, stems = decline |
| **Eternal Record** | Chronological audit ledger | Infinite parchment scroll, stamped entries |

### 5.4 The Geometric Foundation

**The Central Sundial-Astrolabe**
The permanent anchor. System heartbeat and temporal reference. It never moves. Everything else orbits or inscribes around it. It is visible during every view, including all Phoropter refold transitions.

**The Four Architectural Niches**
One per house (Dawn, Meridian, Descent, Night) — mapping to the four phases of the orchestration workflow. Positioned at cardinal points around the astrolabe. They establish the radial geometry of the entire page.

**Abacus-Wires**
Curved paths between niches. Trajectories travel along these wires as ink trails. The connective tissue of the page. Their curvature follows the radial geometry — they arc, they do not cut straight.

**Illuminated Capitals**
Stars rendered as calligraphic initials. Each agent has its own calligraphic hand — deterministically derived from `tile_seed` in the enriched event. The same agent always produces the same glyph, across replay sessions and both rendering modes.

**The Sacred Hexagon**
Secondary geometric system nested inside the primary radial one. Used in the Observatory view for the six star medallions. The hexagon is inscribed within the astrolabe's outer ring.

### 5.5 The Calligraphic Register Hierarchy

Four tiers. Depth is communicated through indentation — the page has depth without panels.

| Tier | Visual Weight | Semantic Meaning | Used For |
|---|---|---|---|
| **1 — Decree** | Largest, heaviest stroke, full-width | System-level declarations | Boot, shutdown, phase transitions, constellation-level events |
| **2 — Ruling** | Mid-weight, indented | Agent-level decisions | Hook pipeline, arc phase completions, gate decisions |
| **3 — Proceeding** | Normal weight, further indented | Primitive-level events | Tool calls, MCP calls, individual hook fires |
| **4 — Marginalia** | Smallest, lightest, in margins | Unresolved / async / ambient | In-flight operations, errors awaiting resolution, orbit questions; also raw data contracts in Agent Mode |

*Note on tile_seed:* Each Tier 3 inscription carries the `tile_seed` from its enriched event, ensuring the illuminated capital (star glyph) is deterministically reproducible across replay sessions and across Human/Agent modes.

### 5.6 The Border Ornament Grammar

The border is a continuous ring around the page. Its ornament family transitions smoothly as system state changes — never a hard cut. The border is a live signal.

| Family | Visual Character | Trigger Condition |
|---|---|---|
| **Geometric** | Angular, interlocking patterns | `flow_state` = flow or mastery AND `error_density` < 0.1 — nominal operation |
| **Organic** | Vines, tendrils, reaching forms | `narrative_arc_tension` rising OR Sprout stage = Vega Seed or Cassiopeia Structure — growth |
| **Arrested** | Broken geometric, incomplete pattern | `error_density` spike OR Sprout stage = Trajectory Blocked — the incompleteness is the signal |

The border ornament is thus a visual summary of system health readable at a glance without inspection of any inscription.

### 5.7 The Inscription Motion Choreography

Each register tier has a distinct appearance motion:

| Tier | Appearance Motion | Erasure |
|---|---|---|
| **1 — Decree** | Full word appears at once, heavy, ceremonial — a stamp, not a pen | Calligraphic strikethrough — the erratum clause |
| **2 — Ruling** | Word by word, left to right, deliberate pace | Calligraphic strikethrough |
| **3 — Proceeding** | Character by character, fluid — the pen is moving | Calligraphic strikethrough |
| **4 — Marginalia** | Fades in from zero opacity over a short window — it accrues quietly | Fades out, never struck |

**The record is never destroyed.** Errors receive a calligraphic strikethrough — the erratum clause. The text remains, corrected. Audit integrity is sacred.

### 5.8 The Phoropter Refold Mechanics (OQ-11 CLOSED)

The page has one surface. View transitions are material transformations, not scene changes.

1. Current content **contracts toward the central astrolabe** — not off-screen, into the center. It becomes marginalia around the astrolabe.
2. The new view **unfurls outward from the astrolabe** — as if the parchment is being unrolled from the center point.
3. The astrolabe remains visible and stable throughout. It is the spatial anchor that prevents disorientation.
4. Duration is proportional to semantic distance between views — adjacent views (e.g. Case File → Living Parchment) are fast; distant views (Observatory → Eternal Record) are slower and more deliberate.
5. Contraction and unfurl **overlap slightly** — there is a moment where both views coexist on the page, the old receding, the new emerging. The parchment is never blank.

### 5.9 The Sprout Mechanic (Five-Stage Session Lifecycle)

The emotional signature of the Codex skin. A trajectory (session/arc at fleet level) moves through five visible states mapped directly to enriched event fields:

| Sprout Stage | Enriched Event Signal | Codex Rendering |
|---|---|---|
| **Vega Seed** | `narrative_arc_phase` < 0.15, `flow_state` = flow or contemplation | Luminous seed glyph appears at niche entry point on abacus-wire |
| **Cassiopeia Structure** | `narrative_arc_phase` 0.15–0.45 AND `narrative_arc_tension` > 0.4 | Trellis geometry extends along abacus-wire, ink trail thickens, organic border begins |
| **Aldebaran Verification** | `narrative_arc_phase` 0.45–0.70, `error_density` low | Tier 2 Ruling inscribed, vine border reaches fully |
| **Trajectory Completion** | `narrative_arc_phase` > 0.85 AND `narrative_arc_tension` < 0.2 | Emerald completion flourish, Tier 1 Decree stamped, border returns to geometric |
| **Trajectory Blocked** | `error_density` spike, `flow_state` = frustration or flailing | Crimson arrest, inscription freezes mid-stroke, border pattern breaks (Arrested) |

*Tension thresholds ratified by Grok: Cassiopeia requires tension > 0.4 (rising pressure), Trajectory Completion requires tension < 0.2 (settling). The visual responds to rate of change, not position alone.*

### 5.10 The AX Layer — Human Mode / Agent Mode (OQ-13 CLOSED)

One toggle. Same renderer. No fork in the rendering stack.

**Human Mode (default):** Tier 4 marginalia is suppressed or minimal. The page reads as ceremony. The metaphor is primary. The user inhabits the world.

**Agent Mode:** Tier 4 marginalia is fully rendered — raw pheromone payloads, numeric derivatives, precise data contracts appear at the page edges alongside the ceremonial main body. The page becomes dual-register: ceremony in the center, machine-legible data at the margins.

The Tier 4 inscription layer is always computed. Human Mode hides it. Agent Mode reveals it.

### 5.11 Codex Color System

| Color | Semantic Meaning |
|---|---|
| Lapis Blue | Dawn / intent / incoming |
| Burnished Gold | Approval / resolution / flow |
| Crimson | Blocked / error / weight |
| Emerald | Verified / complete / growth |
| Midnight Indigo | Night / audit / finality |
| Parchment | Ground / substrate |

*Full color law and usage constraints are defined in `~/constellation-ts/docs/ADLIYYE_CODEX.md`.*

### 5.12 Codex Themes (Examples)

| Theme | Treatment |
|---|---|
| **Ottoman Parchment (default)** | Aged parchment ground, lapis/gold/crimson palette, calligraphic serifs |
| **Dark Mode** | Deep indigo ground, luminous ink, same color semantics preserved |
| **Modern Minimal** | Clean white ground, reduced ornament density, geometric sans register |
| **Illuminated Manuscript** | Gold leaf accents, vivid jewel tones, ornament density maximum |

---

## Part 6 — Other Skin Concepts (Design Intent Only)

These skins are not yet specified. They are named here to establish the principle that each is fully independent — its own world, its own vocabulary, its own visual DNA.

| Skin | Visual World | Data Vocabulary |
|---|---|---|
| **Celestial** | Night sky, nebulae, star formations, comets, planetary bodies | Sessions = nebulae, agents = stars, events = stellar phenomena |
| **Watercolor** | Pigment blooms on wet paper, saturation fronts, water spread | Events = drops, data volume = pigment density, flow = water movement |
| **Solar System** | Orbital mechanics, gravitational wells, orrery | Agents = planets, dependencies = orbital resonance, arcs = conjunctions |
| **Mycelium** | Root network, slow distributed growth | Sessions = growth pulses, desire lines = worn paths |
| **Circuit** | PCB trace, signal propagation | Hooks = traces, tools = ICs, MCP = bus |

Each skin must be designed for itself. The Celestial skin is not "the Codex but with stars." It develops its own vocabulary, its own geometric grammar, its own emotional register. The data underneath is identical.

**Theme examples within the Celestial skin:**
- Default: deep space, natural star colors, astronomical scale
- Pastel Galaxy: same nebulae, same formations, pastel palette throughout
- Infrared: same structures, infrared color mapping
- Retro Space-Age: same orbital logic, 1960s NASA illustration aesthetic

---

## Part 7 — What to Build First (Sequencing)

### Phase 0 — Foundation (No UI yet)
1. Finalize spine event format (`TELEMETRY.md` largely complete)
2. Implement Analytics Layer against the ratified schema (Appendix B)
3. Build skin harness with **replay mode** — skin development decoupled from live organism

**Gate:** Any skin can be implemented by plugging into the harness with a recorded session.

### Phase 1 — First Skin (Prove the Architecture)
4. Implement the Celestial skin (night sky, boid physics, tile renderer) as the Zig-harness-level default
5. Boot sequence visual — Discovery Pulse as opening ceremony, session key established
6. Zoom model (galaxy → constellation → star)
7. Audio layer — diatonic key, tempo tracking, per-primitive timbres

**Gate:** The Celestial skin is live. Events drive particles. The world feels alive.

### Phase 2 — The Concierge
8. Implement Concierge as orbiting attractor star (orbit radius = f(narrative_arc_tension))
9. Wire narration in game/aerospace language
10. Oracle mode (seven-lot health reading)
11. Fleet-acknowledgment ripple on speech

**Gate:** The user can speak to the Concierge inside the world.

### Phase 3 — The Adliyye Codex Skin (Fleet-Level Default)
12. Implement the Codex skin against the full specification in Part 5
13. Implement all five views with Phoropter refold mechanics
14. Wire Sprout Mechanic to enriched event fields
15. Implement AX Layer (Human/Agent mode toggle)
16. Verify no organism code was touched

**Gate:** Two fundamentally different rendering paradigms run on the same spine signal. The skin architecture is proven general.

### Phase 4 — The Context Pane
17. Implement `ContextWindowEvent`, `PaneEvent`, `PanePinEvent` in spine
18. Implement pane recomposition logic (async, threshold-triggered)
19. Surface pane as secondary orbiting sub-swarm with anchor/decay orbital mechanics

**Gate:** The context pane is visible, spatially distinct, and responsive.

---

## Part 8 — Hard Lines (15 Unified Invariants)

1. **The spine is the source of truth.** If it isn't emitted, it doesn't exist.
2. **Nothing is hard-coded aesthetically.** Skins interpret signal. Signal doesn't know about skins.
3. **The Concierge is the only user-facing entity.** The fleet is always invisible.
4. **The visual layer is read-only.** It never writes state.
5. **Multi-project scope always.** Everything is designed for 10–20+ simultaneous constellations.
6. **Skins are isolated from the organism.** A skin crash cannot affect execution.
7. **Skins are isolated from each other.** No shared internal machinery between skins.
8. **The simulation runs at full fidelity at all zoom levels.** The renderer filters. The physics don't.
9. **Boot and shutdown are first-class events.** The organism's full lifespan is observable and ceremonial.
10. **Ground truth is files.** Human-readable, git-committable, editable outside the world.
11. **Derivatives are computed once, in the analytics layer.** Never independently per skin.
12. **The Concierge lives inside the world.** Not above it. Not beside it. Inside it.
13. **A skin may use any rendering paradigm** so long as it consumes the enriched event stream and produces valid visual + audio state.
14. **The skin harness must include a replay mode.** Skin development is decoupled from organism availability.
15. **Each skin is designed for itself.** No skin may borrow the visual language, nomenclature, or geometric grammar of another skin. Craft and aesthetic independence are functional requirements.

---

## Part 9 — Open Questions Register

| # | Question | Blocking What | Status |
|---|---|---|---|
| OQ-01 | Concierge physical form | Phase 2 | **CLOSED** — §8.1 (orbiting attractor star) |
| OQ-02 | Skin architecture for non-particle paradigms | Phase 3 | **CLOSED** — §8.2 (full-stack isolation) |
| OQ-03 | Pane recomposition trigger | Phase 4 | **CLOSED** — §8.3 (async, threshold) |
| OQ-04 | Pane recomposition blocking/async | Phase 4 | **CLOSED** — §8.3 (async) |
| OQ-05 | Structured arc output preservation | Phase 4 | **CLOSED** — §8.3 (crystal shard tile) |
| OQ-06 | Pane event kind | Phase 4 | **CLOSED** — §8.3 (own kind: PaneEvent) |
| OQ-07 | Audio session key derivation | Phase 1 | **CLOSED** — §8.4 |
| OQ-08 | Harmonic grammar | Phase 1 | **CLOSED** — §8.4 (diatonic / modal / microtonal) |
| OQ-09 | Audio tempo function | Phase 1 | **CLOSED** — §8.4 (f(events/sec)) |
| OQ-10 | Codex geometric system and calligraphic hierarchy | Phase 3 | **CLOSED** — Part 5 |
| OQ-11 | Phoropter navigation mechanics | Phase 3 | **CLOSED** — §5.8 |
| OQ-12 | Enriched event schema | Phase 0 | **CLOSED** — Appendix B |
| OQ-13 | AX Layer Human/Agent mode | Phase 3 | **CLOSED** — §5.10 |

**All open questions closed. Phase 0 is fully unblocked.**

---

## Appendix A — Source Document Index

| Document | Author | Role |
|---|---|---|
| `PRD-constellation-ui-layer.md` | Claude | Primary architectural PRD |
| `PRD-constellation-ui-GROK.md` | Grok | Complementary design PRD — swarm physics, N-D projection, tile mosaic, derivatives |
| `PRD-constellation-ui-SYNTHESIS.md` | Claude (this document) | Living blueprint — single source of truth |
| `VISION.md` | Josh + Claude | Canonical design intent — organism model, skin system, stigmergic trace |
| `PROGRAM.md` | Josh + Claude | The soul — core loop, NPC agents, factory phases, never-stop constraints |
| `TELEMETRY.md` | Josh + Claude | Spine design — event model, per-kind payloads |
| `PRD-008-nebula-dashboard-broad.md` | Prior iteration | The Adliyye Codex source — five views, Sprout Mechanic, Phoropter. Read before any Codex work. |
| `~/constellation-ts/docs/ADLIYYE_CODEX.md` | Prior iteration | Full Codex color law and usage constraints |

---

## Appendix B — Enriched Event Schema (OQ-12, CLOSED)
*Proposed by Grok, refined by Claude, ratified 2026-04-05.*

```zig
// EnrichedEvent — emitted by the Analytics Layer to all skin consumers.
// schema_version: bump when any field is added, renamed, or retyped.
// Replay sessions carry the version they were captured with.
const EnrichedEvent = struct {

    // ── 0. Schema identity ──────────────────────────────────────────────
    schema_version: u8,         // current: 1

    // ── 1. Raw spine fields (passed through unchanged) ──────────────────
    id: u64,                    // nanosecond monotonic timestamp + unique counter
    parent_id: u64,             // call-graph / arc nesting anchor
    event_type: EventType,      // hook_fire, tool_call, provider_response, etc.
    phase: FactoryPhase,        // ideate / plan / implement / test / collapse
    timestamp: u64,             // nanoseconds since session boot
    raw_payload: RawPayload,    // original per-kind data (tokens_in, latency_ms, etc.)

    // ── 2. First-class derivatives (computed once in analytics layer) ───
    token_velocity: f32,              // tokens/sec · 5-second sliding window · 0.0 if idle
    semantic_drift: f32,              // 0.0–1.0 · cosine distance from session start intent
    creativity_index: f32,            // 0.0–1.0 · embedding variance vs prior 10 events
    inter_project_resonance: f32,     // 0.0–1.0 · max cosine similarity to any other active constellation
    context_pressure: f32,            // 0.0–1.0 · current window size / max allowed
    narrative_arc_phase: f32,         // 0.0–1.0 · exposition(0.0) → resolution(1.0)
    narrative_arc_tension: f32,       // 0.0–1.0 · rate of change of arc_phase · drives Concierge orbit radius
    flow_state: FlowState,            // enum: flow | contemplation | frustration | flailing | mastery
    error_density: f32,               // errors/min · 60-second sliding window

    // ── 3. Visual / swarm helpers (pre-computed for skin consumers) ─────
    feature_vector: VecN,       // N-D embedding for boid force calculations
                                // includes all derivatives + raw numeric fields
                                // skins never recompute this
    tile_seed: u32,             // deterministic per-event seed for tile generation
                                // same event → same glyph/shape across skins and replay

    // ── 4. Context Pane state ────────────────────────────────────────────
    pane_contained: bool,       // true if this event is currently inside the active pane
    pane_anchor: bool,          // true if user-pinned / load-bearing
};
```

### Update Frequency

| Field | Update Trigger |
|---|---|
| `token_velocity` | Every provider chunk event · 5s sliding window |
| `semantic_drift` | Per turn (user or agent message) |
| `creativity_index` | Per turn · rolling 10-event window |
| `inter_project_resonance` | Per turn · cross-constellation comparison |
| `context_pressure` | Every context-append event |
| `narrative_arc_phase` | Every event · continuous |
| `narrative_arc_tension` | Every event · derived from arc_phase delta |
| `flow_state` | Sliding window · recomputed on significant derivative change |
| `error_density` | Every error event · 60s sliding window |
| `feature_vector` | Every event · rebuilt from current derivatives + raw fields |
| `pane_contained` / `pane_anchor` | On `PaneEvent` or `PanePinEvent` |

---

*This document is the active design blueprint. All open questions are closed. Phase 0 is unblocked. When new questions emerge, add them to the register. When build phases complete, update the sequencing section. When new collaborators join — human, agent, or otherwise — this is the first document they read.*
