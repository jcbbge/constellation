# PROGRAM.md — Constellation
*Version: 1.2 | Living Document | April 2026*

---

## THE SOUL

Constellation is not a tool. It is a place you enter.

You are an indie solo developer. At any given moment you have 10–20 git-backed, deployed,
actively maintained projects in flight. The industry's answer to this has been: copilots,
then IDE integrations, then chat, then specialized agents, then multi-agent systems.
Every one of those answers assumed you were working on one thing at a time.

You are not.

Constellation is the answer to the actual problem: **a living intelligence factory spanning
everything you build**, abstracted up to the level of a video game so the machinery never
gets in the way of the work.

You don't configure it. You boot into it. You explore it. You talk to the characters inside
it. Underneath, a fleet of agents is running a factory. On the surface, you are playing a game.

---

## THE METAPHOR (Non-Negotiable)

**Stars** — individual agents, hooks, tools, active sessions, deployed services  
**Constellations** — a project, a workflow, a client engagement, a creative thread  
**Galaxies** — all of it, at once, visible from a single vantage point  

The visual world is generated entirely from the system's own telemetry and logs.
Not mocked. Not designed. *Emitted.*

---

## THE CORE LOOP

```
BOOT SEQUENCE
    ↓
discover plugins / projects / constellations
    ↓
warm context → emit initial telemetry
    ↓
render loading sequence (console-game style, real data)
    ↓
drop into CONSTELLATION WORLD
    ↓
┌─────────────────────────────────────────────────────┐
│                                                     │
│   USER ←→ CONCIERGE (Game Master)                  │
│              ↓                                      │
│         FACTORY PHASES                              │
│   Ideate → Plan → Implement → Test → Collapse       │
│              ↓                                      │
│         AGENT FLEET (NPCs)                          │
│   each agent: role + surface + conversation layer   │
│              ↓                                      │
│         TELEMETRY SPINE (always on, always real)    │
│              ↓                                      │
│         CONSTELLATION WORLD (driven by telemetry)   │
│                                                     │
└─────────────────────────────────────────────────────┘
    ↓
COLLAPSE → persist session → git-friendly files → loop
```

---

## THE CONCIERGE (Jarvis / Cortana / Game Master)

The singular entity the user interacts with. It is not a player. It is the awareness of the game.

- Coordinates the underlying agent fleet
- Leads exploration, surfaces updates, provides feedback
- Never exposes the fleet directly — abstracts it into a coherent guided experience
- Narrates factory phases in game/aerospace language
- Always present. Never in the way.

---

## AGENTS AS NPCs

Every agent in the fleet is a Non-Player Character inside the Constellation world.

Each NPC has three layers:

| Layer | What It Is |
|-------|-----------|
| **Core** | Baked-in role in the factory loop. Hooks, tools, function. This never changes. |
| **Surface** | Visible in the world. Pulsing, animated, inspectable in real time. |
| **Conversation** | Approachable RPG-style. Three possible modes (see below). |

**Conversation modes** (emergent, context-dependent):

1. **Hint mode** — NPC tells you something true about the current factory state, campaign, or phase
2. **Character mode** — NPC is playful, atmospheric, in-world flavor. Fun nonsense.
3. **Offshoot mode** — spawns a full derivative instance: own personality, system prompts,
   identity, memories, worldview. Still tied to its original factory role. Fractal.

The offshoot is the water-cooler version of the agent. The developer at their desk
vs. the developer talking about guitars and new books at lunch. Same person. Different context.

---

## THE TELEMETRY SPINE

Non-optional. Always on. Nanosecond precision.

Every event emitted:
- Stage entry / exit
- Hook invocation
- Tool fire
- Provider call
- Session metrics
- Fleet coordination signals
- NPC state transitions

This is the single source of truth for:
1. **Execution** — what the factory is doing
2. **Visuals** — what the world looks like
3. **NPC behavior** — how agents animate and respond
4. **Concierge narration** — what the game master says

If it isn't in the telemetry spine, it doesn't exist.

---

## THE VISUAL LAYER (Constraints for Builders)

The user has a specific, detailed, established vision for:
- Core visual identity and artwork
- UI direction and aesthetic
- Game mechanics
- NPC design and dialogue style

**Builders must remain completely open to receiving these inputs.**

Hard constraints:
- All visuals are driven by telemetry/logs. Nothing hard-coded aesthetically.
- No assumptions about rendering engine or UI framework.
- The system must be able to receive and integrate the user's visual vision at any phase.
- Volumetric effects, particle systems, star behaviors — all reactive to real data.

---

## THE NEVER STOP CONSTRAINTS

These constraints govern autonomous behavior. Violating any one of them breaks the system.

1. **Never increase the opacity of the core loop.** The state-follower stays minimal and transparent.
2. **Never assume single-project scope.** Everything is designed for 10–20+ simultaneous constellations.
3. **Never replace the plugin/hook system.** It is the extension point. It stays.
4. **Never hard-code aesthetics.** The visual layer belongs to the user.
5. **Never turn this into a dev tool.** If a decision makes it feel like tooling, the Binchotan filter failed.
6. **Never implement memory or context-window management yet.** Architecture must stay open for it.
7. **Never expose the fleet directly.** The concierge is the interface. The fleet is invisible.

---

## FACTORY PHASES (In-World Visibility)

Phases are visible as game mechanics, not as UI states.

| Phase | Constellation Name | What's Happening |
|-------|-------------------|-----------------|
| Ideate | **Signal Acquisition** | Pulling down intent, defining shape |
| Plan | **Navigation Lock** | Mapping dependencies, charting course |
| Implement | **Burn Sequence** | Mutating the codebase, doing the work |
| Test | **Telemetry Verification** | Verifying against ground truth |
| Collapse | **Re-entry** | Distill to memory, commit, destroy scaffolding |

---

## SESSION REALITY

Underneath the game world, everything is files.

- Human-readable
- Git-committable
- Editable outside the world
- Spanning multiple projects/constellations simultaneously

The game world is a real-time overlay on ground truth. It is not the ground truth.

---

## WHAT THIS IS NOT

- Not a traditional dev tool
- Not an IDE integration
- Not a chat interface
- Not a dashboard
- Not a single-project workflow manager
- Not a framework with opinions about your stack

---

## ALIGNMENT CHECK (End of Every Session)

Before closing any session, verify:

1. **Telemetry** — is every new component emitting to the spine?
2. **Visual openness** — did we hard-code anything aesthetic?
3. **NPC integrity** — does the agent still have its factory role intact?
4. **Concierge boundary** — is the fleet still hidden behind the concierge?
5. **Multi-project scope** — did we accidentally design for single-project?
6. **Minimalism** — is the core loop still small and transparent?
7. **PRD alignment** — does this session's output match the Constellation vision?

If any answer is "no" — stop. Surface it. Fix it before collapsing.
