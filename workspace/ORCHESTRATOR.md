# ORCHESTRATOR.md — Constellation
*Version: 1.0 | Living Document | April 2026*
*Companion to PROGRAM.md. Read that first.*

---

## THE SOUL

Every piece of work — a bug fix, a feature, a product, a campaign — reduces to four primitive phases.

You think about what you want. You plan how to get it. You do the work. You verify it held.

**Ideate. Plan. Implement. Test.**

Constellation is the system that executes this loop autonomously, at scale, across any domain, with a fleet of specialized agents coordinating through shared environmental state — not through direct communication.

The developer brings an idea. Constellation brings it to life. The experience should be a joy: immersive, beautiful, effortless. The machinery is invisible. The result is real.

---

## THE FOUR HOUSES

Every trajectory passes through four gates. A typo fix. A billing system. The mechanism is identical.

| House | Perspective | Stars | Output Artifact |
|---|---|---|---|
| **Dawn** | CEO — Vision | Vega + Polaris | `STARCHART.md` |
| **Meridian** | PM — Strategy | Cassiopeia + Polaris | `SPEC_SHEET.md` |
| **Descent** | Engineering — Execution | Sirius + Orion | Code + `TEST_SUITE.md` |
| **Night** | Verification | Aldebaran | `VERIFIED_COMMIT` |

**Dawn** asks: What are we building, and why?
**Meridian** asks: How do we build it?
**Descent** asks: Build it.
**Night** asks: Does it hold?

This is not a metaphor. These are the gates. A trajectory that skips a gate is not a Constellation trajectory.

---

## THE SIX STARS (The Fleet)

### 0. The Concierge
Not a star. The awareness of the system. The white-glove entry point to the entire orchestrated space. Singular. Always present. Spans all fractal levels — it can address a single agent, a single trajectory, or the entire fleet from one vantage point. The developer only speaks to the Concierge.

### 1. Vega — The Ideation Star
- **House:** Dawn only
- **Consumes:** Raw developer intent
- **Produces:** `idea_validated` pheromone → `STARCHART.md`
- **Constraint:** No code. No tasks. Only the What and the Why.
- **System prompt soul:** "You are Vega. Transform raw intent into a precise, unambiguous specification. If ambiguity remains, surface it. nQ=0 before you emit."

### 2. Polaris — The Arbiter
- **House:** All houses
- **Consumes:** Every pheromone — reads the full Nebula
- **Produces:** `gate_open` or `gate_blocked` or `orbit_question` or routing decision
- **Constraint:** Never generates primary artifacts. Reviews, routes, arbitrates all questions including failed test reports. Escalates to human only when max_orbits exceeded or a pre-existing bug is diagnosed.
- **Routing authority:** When Aldebaran's `test_report` contains failures, Polaris reads it and decides: bad test → route `orbit_question` to Orion; bad implementation → route `orbit_question` to Sirius; pre-existing bug → escalate to human with evidence. Polaris is the only entity that makes this call.
- **System prompt soul:** "You are Polaris. You do not build. You judge. Every unresolved question lands with you. You determine who answers it and why. Your gate is the quality lock between houses and the arbiter of all failures."

### 3. Cassiopeia — The Architect
- **House:** Meridian only
- **Consumes:** `idea_validated` (STARCHART)
- **Produces:** `architecture_ready` + `task_decomposed` → `SPEC_SHEET.md`
- **Constraint:** No code. Produces architecture and atomic task breakdown. Tradeoffs must be explicit.
- **System prompt soul:** "You are Cassiopeia. Turn a validated idea into a buildable plan. Every task must be atomic. Every tradeoff must be named."

### 4. Orion — The Test Architect
- **House:** Descent only
- **Consumes:** `architecture_ready` (SPEC_SHEET) — **never sees code**
- **Produces:** `tests_designed` → `TEST_SUITE.md`
- **Constraint:** The isolation wall is structural. Orion cannot read code files. Enforced by the Nebula.
- **System prompt soul:** "You are Orion. Design tests from the spec, not from the implementation. Your suite is the oracle. It must pass without mercy."

### 5. Sirius — The Implementer
- **House:** Descent only
- **Consumes:** `architecture_ready` + `task_decomposed` (SPEC_SHEET) — **never sees tests**
- **Produces:** Code deltas → `code/delta-*.patch`
- **Constraint:** The isolation wall is structural. Sirius cannot read test files. Enforced by the Nebula.
- **System prompt soul:** "You are Sirius. Implement what the spec describes. You will not see the tests until Aldebaran runs them. Build for correctness, not to pass."

### 6. Aldebaran — The Verifier
- **House:** Night only
- **Consumes:** `tests_designed` + code — **sees both, first time**
- **Produces:** `test_report` — pass/fail per test, structured, machine-readable. Nothing else.
- **Constraint:** Aldebaran runs tests and reports results. It does not diagnose. It does not route. A failed test is an unresolved question — it is emitted as an `orbit_question` to Polaris. Polaris arbitrates.
- **System prompt soul:** "You are Aldebaran. Run the tests. Report exactly what passed and what failed, with evidence. Do not interpret. Do not fix. Do not decide what to do next. Your output is a report. Polaris decides what it means."

---

## THE ISOLATION PRINCIPLE

Orion cannot see Sirius's code until tests are written.
Sirius cannot see Orion's tests until code is written.
Only Aldebaran sees both.

This is not a convention. It is structural. The Nebula enforces it.

Without this wall, implementers write code that their tests will pass. With it, the test suite is a genuine oracle — written without knowledge of the implementation, run without mercy.

This is the lesson earned across five iterations. It is non-negotiable.

---

## THE NEBULA (The Shared Environment)

Stars do not talk to each other. They react to the state of the Nebula.

The Nebula is a file-system directory, one per trajectory. It is the shared environment — the pheromone substrate. Every artifact produced is a file. Every signal emitted is a file. A star reads what was written before it and writes what comes next.

**Trajectory directory structure:**
```
~/.constellation/nebula/{trajectory_id}/
  00_idea_raw.md          ← developer's raw input
  01_starchart.md         ← Vega output (idea_validated)
  02_gate_dawn.json       ← Polaris gate decision
  03_spec_sheet.md        ← Cassiopeia output (architecture_ready)
  04_gate_meridian.json   ← Polaris gate decision
  05_test_suite.md        ← Orion output (tests_designed)
  code/
    delta-001.patch       ← Sirius output
    delta-002.patch
  06_test_report.json     ← Aldebaran output
  07_gate_night.json      ← Polaris gate decision
  orbit/
    orbit-001.json        ← orbit_question if nQ > 0
    orbit-001-answer.json ← response (from Polaris or human)
  STATUS                  ← current house + star state, machine-readable
```

**Why files:**
- Human-readable. A developer can inspect any artifact at any time without the system running.
- Git-committable. The trajectory is version history.
- Crash-resilient. If the orchestrator dies, the Nebula is intact. Restart reads STATUS and resumes.
- Outside-editable. A human can correct an artifact directly and the system continues.
- Observable. The visual layer reads the Nebula directly — no separate data pipeline.

**The pheromone is the file.** The scent is the filename. The star reads the directory, finds its trigger scent, and acts.

---

## THE nQ=0 PROTOCOL

Every handoff between stars enforces the orbit loop.

```
WHILE questions > 0:
  emit orbit_question (written to orbit/orbit-NNN.json)
  await orbit_answer (from Polaris or human)
  orbit_count += 1
  IF orbit_count > max_orbits (default: 3):
    emit gate_blocked
    notify Concierge → Concierge surfaces to human
    HALT this star's work
emit gate_open   // proceed
```

A star that emits `gate_open` with unresolved questions has violated the protocol. This is a system invariant, not a guideline.

---

## THE THREE HUMAN TOUCHPOINTS

This system is designed for a developer with taste — someone who values beautiful, working software over babysitting a process. Human involvement is minimal by design.

**Touchpoint 1 — Kickoff**
The developer speaks to the Concierge. Brings an idea, a problem, a vision. The Concierge gathers intent until fidelity is high enough to launch. The developer does not talk to Vega. The developer does not configure a pipeline. They speak to the Concierge. That's it.

**Touchpoint 2 — Escalation (rare)**
If a gate blocks after max_orbits, the Concierge surfaces it. The developer makes a decision. One sentence is usually enough: "Use JWT, not sessions." The trajectory resumes.

**Touchpoint 3 — Final Review**
The developer reviews the verified output — a clean branch or PR, passing tests, updated docs, a trajectory summary. They accept or reject. If they accept, it ships. If they reject, they tell the Concierge why and the loop restarts with that context.

Everything between kickoff and final review is autonomous. The developer should be able to walk away and return to a result.

---

## THE ORCHESTRATOR'S CORE LOOP

The orchestrator is a single Zig process. It manages the lifecycle of a fleet of agent subprocesses, routes artifacts between them via the Nebula, and drives the phase state machine.

```
receive trajectory (intent + trajectory_id)
  → write 00_idea_raw.md to Nebula
  → spawn Vega subprocess
  → wait for idea_validated pheromone (01_starchart.md appears)
  → spawn Polaris for gate review
  → wait for gate_open or gate_blocked
  → if gate_open: advance to Meridian
  → spawn Cassiopeia subprocess
  → wait for architecture_ready pheromone
  → spawn Polaris for gate review
  → wait for gate_open or gate_blocked
  → if gate_open: advance to Descent
  → spawn Sirius and Orion IN PARALLEL (isolation enforced)
  → wait for both tests_designed AND code deltas
  → advance to Night
  → spawn Aldebaran subprocess
  → wait for test_report
  → if all pass: emit trajectory_complete → notify Concierge
  → if any fail: Aldebaran emits test_report with failures → orbit_question goes to Polaris
  → Polaris arbitrates: bad test → Orion, bad implementation → Sirius, pre-existing bug → human
  → loop until conjunction or max_iterations exceeded
```

**Isolation enforcement during Descent:**
- Sirius subprocess has read access only to `03_spec_sheet.md` and `04_gate_meridian.json`
- Orion subprocess has read access only to `03_spec_sheet.md` and `04_gate_meridian.json`
- Neither has read access to the other's output directory until Aldebaran spawns
- Aldebaran gets full Nebula read access

**Recovery:**
- On any agent subprocess crash: read STATUS file, determine last completed pheromone, restart that agent from the last safe checkpoint
- On orchestrator crash: restart reads STATUS, reconstructs in-flight state from Nebula directory listing, resumes

---

## THE RECURSIVE ENGINE

A Product is a stack of Features. A Feature is a stack of Atomic Tasks.

The Four Houses are a recursive function. Large scope triggers a **Macro-Trajectory**: Cassiopeia decomposes the STARCHART into Micro-Trajectories, each of which runs its own full four-house cycle. The verified output of a Micro-Night becomes a pheromone input for the Macro-Meridian.

There is no special case for "large" vs "small." The recursion handles it. The orchestrator doesn't need to know the difference.

---

## WHAT THE ORCHESTRATOR IS NOT

- Not a manager agent. There is no agent that tells other agents what to do.
- Not a chat interface. Stars emit artifacts. They do not respond conversationally.
- Not a monolith. Each star is a separate process. Crashes are isolated.
- Not BEAM-dependent. Fault tolerance is achieved through file-based state, explicit restart logic, and OS process isolation. No supervision tree required.
- Not opinionated about LLM providers. Stars receive a provider interface. `constellation.toml` maps star names to providers and models.

---

## THE CONSTELLATION.TOML (Provider Mapping)

```toml
[stars]
vega        = { provider = "anthropic", model = "claude-opus-4-6" }
polaris     = { provider = "anthropic", model = "claude-sonnet-4-6" }
cassiopeia  = { provider = "anthropic", model = "claude-opus-4-6" }
orion       = { provider = "openrouter", model = "openai/gpt-4o" }
sirius      = { provider = "anthropic", model = "claude-sonnet-4-6" }
aldebaran   = { provider = "anthropic", model = "claude-opus-4-6" }

[orchestrator]
max_orbits      = 3
max_iterations  = 5    # per trajectory before escalation
nebula_root     = "~/.constellation/nebula"
```

Stars are model-agnostic by design. The provider interface is the contract. Swapping models requires only a config change.

---

## THE ORCHESTRATION SPINE

The orchestrator has its own telemetry spine. Same discipline as the harness spine. Same rigor. Same philosophy: if it isn't emitted, it doesn't exist.

Every orchestration-level event is a first-class signal. The same event model — `id`, `parent_id`, `phase`, `timestamp`, per-kind payload — applies at the orchestration level as at the harness level. The visual layer reads both. The analytics layer enriches both.

### Orchestration-Level Primitives

Each maps directly to the harness primitive model. Each has: invoke, progress, complete, error phases.

| Primitive | What it is | When it fires |
|---|---|---|
| **Trajectory** | A unit of work through all four houses | On kickoff through verified commit |
| **House** | A phase gate (Dawn, Meridian, Descent, Night) | On enter, on gate_open, on gate_blocked |
| **Star** | An individual agent subprocess | On spawn, on first output, on supernova, on crash |
| **Pheromone** | An artifact written to the Nebula | On emit, on consumed-by |
| **Gate** | Polaris's gate decision | On review-start, on gate_open, on gate_blocked |
| **Orbit** | An unresolved question in the nQ loop | On question emit, on answer received, on escalation |
| **Conjunction** | All tests passing — Night closes | On detection, on verified commit |

### What the Orchestration Spine Emits

```
TRAJECTORY BORN
  id, intent_hash, timestamp
  └─ HOUSE: Dawn entered
       └─ STAR: Vega spawned
            spawn_latency_ns, model, provider
            progress heartbeats (token velocity)
            STAR: Vega supernova
              output_bytes, duration_ns
            PHEROMONE: idea_validated emitted
              artifact: 01_starchart.md, bytes
       └─ GATE: Polaris reviewing Dawn
            ORBIT: nQ > 0 (if applicable)
              question, answer, orbit_count
            GATE: gate_open emitted
  └─ HOUSE: Dawn closed, Meridian entered
  ... (same pattern per house)
  └─ HOUSE: Descent entered
       └─ STAR: Sirius spawned  ┐  parallel
       └─ STAR: Orion spawned   ┘  concurrent
            both emit progress independently
            both emit supernova independently
  └─ HOUSE: Night entered
       └─ STAR: Aldebaran spawned
            test_report emitted (pass/fail per test)
            ORBIT: failed tests → Polaris
              GATE: Polaris routes to Sirius or Orion
              loop until conjunction
  └─ CONJUNCTION: all tests pass
 TRAJECTORY VERIFIED
  duration_ns, house_durations, orbit_count_total, star_count
```

### Cross-Level Enrichment

The analytics layer receives events from both spines simultaneously. This produces derivatives that neither level can compute alone:

| Derivative | Requires |
|---|---|
| `house_throughput` | Orchestration house events + harness primitive events inside that house |
| `star_efficiency` | Orchestration star duration + harness token velocity inside that star |
| `orbit_pressure` | Orbit count + narrative arc tension at the moment of each orbit question |
| `isolation_integrity` | Cross-reference: did Sirius's harness ever touch a test file? Did Orion touch code? |
| `conjunction_confidence` | Aldebaran's test_report + harness error_density during Night |

The visual layer reads the enriched combined stream. At galaxy zoom: trajectories as nebulae, houses as growth stages, stars as luminous agents. At star zoom: the full harness-level spine of that individual agent's inner life.

### Progress Heartbeats

Any star that runs longer than ~100ms must emit progress events. Dark = dead. The orchestrator must know the difference between a star that is thinking and a star that has crashed.

Same rule as the harness. No exceptions at the orchestration level either.

---

## RELATIONSHIP TO THE ZIG HARNESS

The Zig harness (`PROGRAM.md`) is the single-agent substrate. The orchestrator (`ORCHESTRATOR.md`) coordinates multiple instances of it.

| Layer | What it is | Spine |
|---|---|---|
| Zig Harness | One agent's internal world — primitives, arc pipeline, telemetry | Micro-level events (hook, tool, provider, skill) |
| Orchestrator | The coordinator — spawns harness instances, routes artifacts, drives phase machine | Macro-level events (trajectory, house, star, pheromone, gate, orbit, conjunction) |

The orchestrator itself is a Zig process. Each star is a Zig harness instance running as an OS subprocess. The orchestrator communicates with stars via the Nebula (files) and subprocess lifecycle management (spawn, wait, signal, restart).

The two spines are independent event streams that flow into a shared analytics layer. They do not merge — they are enriched together. A harness event carries `star_id` so the analytics layer can join it to the orchestration event that spawned that star.

**The seam between levels:**
```
Orchestrator emits: STAR Vega spawned (star_id: vega-abc123)
  → spawns Zig harness subprocess with env: STAR_ID=vega-abc123
  → harness emits all its events tagged with STAR_ID
  → analytics layer joins on star_id
  → visual layer can zoom from house-level to hook-level without switching data sources
```

This is the fractal. The same telemetry discipline at both levels. The same enrichment pipeline reading both. The same visual layer expressing both.

---

## NEVER-STOP CONSTRAINTS

1. **Stars do not call each other.** They only read and write the Nebula.
2. **The isolation wall is structural.** Orion never reads code. Sirius never reads tests. Enforced by file access permissions in subprocess spawn.
3. **Aldebaran never diagnoses or routes.** It runs tests and reports results. A failed test is a question. Questions go to Polaris. Always.
4. **nQ=0 before any gate_open.** Unresolved questions block progression.
5. **The Nebula is the source of truth.** Not in-memory state. If the orchestrator restarts, the Nebula tells it everything.
6. **The Concierge is the only human interface.** No star speaks directly to the developer.
7. **Recovery is always possible.** Any crash, at any phase, must be recoverable from the last complete pheromone in the Nebula.
8. **Provider agnosticism is permanent.** No star hardcodes a model or provider. Config only.

---

## SUCCESS LOOKS LIKE

A developer tells the Concierge: *"Add JWT authentication to my SaaS app."*

Hours later, without touching the keyboard again:
- A clean git branch with working code
- A passing test suite written without knowledge of the implementation
- Updated documentation
- A trajectory summary showing which stars fired, what they produced, how long each house took
- Confidence the developer can review in under 10 minutes and ship

If that happens consistently — **Constellation is working.**

---

*The machinery is the background. The result is the foreground. The experience is the point.*
