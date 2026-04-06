# Constellation — Orchestration Layer Research Brief
*Date: 2026-04-05 | Author: Claude (for Josh + Grok)*
*Purpose: Structured research spec for evaluating the orchestration layer above Constellation Zig*

---

## Context (Read This First)

Constellation Zig is the single-agent harness — the soil. It is nearly complete at that level and will continue as designed. This research is about the **orchestration layer above it**: the system that spins up multiple Zig-harness agents, manages their lifecycles, routes artifacts between them, and coordinates the four-phase workflow Josh has already validated manually.

**The validated workflow (what we are automating):**
- 4 opinionated phases of work
- Minimum 6 agents coordinating to complete a phase-scoped task
- Artifacts (PRDs, schemas, code, decisions) passed between agents
- Josh has been doing this manually via copy-paste — it works, it just needs to be mechanized

**The architectural split we are evaluating:**

```
ORCHESTRATION LAYER    ← what this research is about
  Phase state machine
  Agent lifecycle management
  Artifact routing between agents
  Fleet coordination

        ↕

ZIG HARNESS (existing)  ← not changing
  Single-agent primitive dispatch
  Telemetry spine
  Arc pipeline
  Nine primitives
```

**The candidate technology:** Elixir/BEAM + Jido framework (mentioned by Josh — needs verification). Also: vanilla Elixir/OTP, and any other BEAM-native or non-BEAM alternatives worth considering.

**The constraint Josh named:** We are not abandoning Zig. The Zig harness is the foundation. The orchestration layer sits above it and coordinates multiple Zig harness instances (or agent processes that embed the Zig harness logic).

---

## Research Questions

### Section 1 — Jido Framework (Priority 1)

The framework Josh mentioned. Needs full verification and assessment.

**1.1 Does it exist and is it active?**
- GitHub: search `agentjido`, `jido elixir`, `jido agent`
- Hex.pm: search `jido`
- Domain: agentjido.com — is it live? What does it describe?
- Last commit date — is this actively maintained?
- Stars, contributors, issues — what is the community health?

**1.2 What does it actually do?**
- Is it an agent framework, a workflow framework, or something else?
- Does it handle multi-agent coordination natively or is that a userland concern?
- What is its abstraction model? (Actions? Workflows? Agents? Processes?)
- Does it have a concept of phases or stages in a workflow?
- Does it handle artifact/state passing between agents?

**1.3 Does it map onto the Constellation model?**
- Can it represent Josh's 4-phase workflow as a first-class concept?
- Can it coordinate 6+ heterogeneous agents (different model backends: Claude, GPT, Grok, local)?
- Does it support supervision/fault tolerance (agent crashes and restarts without losing work)?
- Does it have a concept of shared artifact state between agents?
- Can it integrate with external processes (e.g., a Zig binary running as an agent subprocess)?

**1.4 What is the learning curve?**
- Is this production-ready or experimental?
- What does "getting started" look like — hours, days, weeks to first working multi-agent flow?
- What prior Elixir knowledge is assumed?
- Is there documentation sufficient to learn from, or is it source-reading territory?

**1.5 What are the known limitations or gaps?**
- What does it explicitly not handle?
- What have users hit as pain points?
- Any known incompatibilities with external process coordination (e.g., calling a Zig subprocess)?

---

### Section 2 — Elixir/OTP Without a Framework (Priority 2)

If Jido doesn't exist, is immature, or doesn't fit — what does vanilla Elixir/OTP give us?

**2.1 Native OTP primitives for agent coordination:**
- `GenServer` — stateful process, message passing. Can each agent be a GenServer?
- `Supervisor` / `DynamicSupervisor` — lifecycle management, restart strategies. Can this manage a fleet of 6+ agents with different restart behaviors?
- `Registry` — process discovery. Can agents find each other by role/name?
- `GenStage` / `Flow` — backpressure-aware pipelines. Is this relevant for artifact routing?

**2.2 What would we build ourselves?**
- The phase state machine (4 phases, transition logic)
- Agent role assignment (which of the 6 agents handles which phase)
- Artifact storage and routing (shared state between agents)
- Coordination protocol (how agents signal readiness, completion, failure)

**2.3 Is this more or less work than adopting Jido?**
- Honest assessment of build-vs-adopt tradeoff

---

### Section 3 — Zig ↔ Elixir Integration (Priority 1)

This is a non-obvious technical question that must be answered before committing to Elixir as the coordination layer.

**3.1 How does Elixir/OTP coordinate with a Zig process?**
- Option A: Zig compiles to a binary, Elixir spawns it as a Port (OS process). Elixir manages lifecycle, communicates via stdin/stdout or a socket.
- Option B: Zig exposes an HTTP/gRPC/MCP interface, Elixir calls it as a service.
- Option C: Zig is compiled as a NIF (Native Implemented Function) and runs inside the BEAM VM. High performance but crashes can take down the VM.
- Which option is most appropriate for the Constellation Zig harness specifically?

**3.2 What is the message passing story?**
- If each "agent" is a Zig harness instance, how does Elixir pass artifacts to it?
- How does the Zig harness signal completion or failure back to the Elixir coordinator?
- Is there a latency cost that matters for the use case?

**3.3 Are there existing examples of Elixir coordinating Zig or C/Rust processes?**
- Production examples of Port-based coordination
- Known gotchas (backpressure, encoding, process death handling)

---

### Section 4 — Alternative Approaches (Priority 3)

Before committing to Elixir, are there alternatives worth 10 minutes of consideration?

**4.1 Python-based orchestration (CrewAI, LangGraph, AutoGen)**
- These are the most mature multi-agent frameworks as of 2025-2026
- CrewAI specifically supports role-based agents with phased workflows
- Tradeoff: Python, not BEAM fault tolerance, no native process model
- Question: Does the BEAM fault tolerance model matter enough to justify Elixir over Python?

**4.2 Gleam (BEAM, typed, Erlang-interop)**
- Josh tried this — Gleam iteration was archived not because of failure but because of weak AI ecosystem
- Has the ecosystem improved? Any LLM/agent libraries on Gleam in 2025?

**4.3 Rust + Tokio**
- Actor model (Actix), async runtime, closer to Zig's performance model
- Tradeoff: no OTP supervision, must build fault tolerance manually

**4.4 Stay in Zig, build coordination natively**
- Could the Zig harness itself be extended to spawn and coordinate multiple agent processes?
- What would that cost vs. adopting Elixir?

---

### Section 5 — Specific Design Questions for the Constellation Orchestration Layer

These are questions about our specific design, not general framework research. They need answers before architecture decisions.

**5.1 What does "an agent" mean at the orchestration level?**
- Is each of the 6 agents a separate Zig harness process?
- Or is each agent a logical role that shares one Zig harness?
- Or is the orchestrator a separate process that talks to one shared Zig harness?

**5.2 What artifacts need to be shared between agents?**
- Code output from an implementer agent → test agent needs it
- Design decisions from a planner agent → implementer needs them
- What is the format? Files? Structured data? The existing spine events?

**5.3 How does the 4-phase workflow map to process coordination?**
- Phase 1 (Ideate): which agents are active? what do they produce?
- Phase 2 (Plan): which agents are active? what do they produce?
- Phase 3 (Implement): which agents are active? what do they produce?
- Phase 4 (Test/Collapse): which agents are active? what do they produce?
- At what phase boundaries do agents hand off to each other?

**5.4 What happens when an agent fails mid-phase?**
- Desired behavior: restart the agent, resume from last checkpoint
- What state needs to be persisted for a meaningful restart?
- Who owns that state — the orchestrator or the agent?

**5.5 How does the telemetry spine relate to multi-agent coordination?**
- Does each agent have its own spine? Or is there one shared spine?
- If shared: how does an observer distinguish events from different agents?
- The Adliyye Codex was designed to visualize fleet coordination — does the current spine event model support fleet-level visibility?

---

## What We Already Know (Do Not Re-research)

- Constellation Zig is the single-agent harness. It is not changing.
- The 4-phase / 6-agent workflow is validated manually by Josh.
- BEAM/Erlang's supervision model (fault tolerance, process isolation, message passing) is the right mental model for coordinating a fleet of agents.
- The Gleam ecosystem was too thin in prior iteration — verify if this has changed.
- We are not adopting a Python framework. The performance and fault tolerance properties of the BEAM are part of the vision.
- Josh is comfortable with unfamiliar languages — Zig proved that. Elixir learning curve is not a blocker.

---

## Deliverable Requested

A structured assessment answering the research questions above, with a final recommendation in this format:

```
RECOMMENDED STACK:
  Orchestration layer: [technology]
  Zig integration method: [Port / HTTP / NIF / other]
  Jido: [use it / skip it / use subset of it]

CONFIDENCE: [high / medium / low]

MAIN RISK: [the one thing most likely to cause a painful pivot]

ESTIMATED TIME TO FIRST WORKING MULTI-AGENT FLOW:
  (definition: 2 agents, 1 phase transition, 1 artifact handoff working end-to-end)

OPEN QUESTIONS REMAINING AFTER RESEARCH:
  [anything the research couldn't resolve — needs prototype to answer]
```

---

## Sources to Check

- `https://hex.pm/packages?q=jido` — Hex package search
- `https://github.com/search?q=agentjido+language%3AElixir` — GitHub
- `https://agentjido.com` — if live
- `https://elixirforum.com` — search "agent", "LLM", "multi-agent"
- `https://github.com/joaomdmoura/crewAI` — for Python comparison baseline
- `https://hexdocs.pm/elixir/GenServer.html` — OTP baseline
- ElixirConf 2024/2025 talks — any multi-agent or LLM content

---

---

## Research Findings (Grok, 2026-04-05)

**Jido status:** Real, active, legitimate. GitHub: `agentjido/jido`. 405 stars, 3 contributors, pre-v1.1. Extensions: `jido_ai`, `jido_chat`, `jido_memory`. Core abstractions: immutable `Jido.Agent` struct (pure functional) + `Jido.AgentServer` (OTP runtime). Supervised agent processes, dynamic supervisor, registry. Hexdocs confirmed.

**Fit for Constellation:** Jido's agent/runtime model maps well to the fleet problem. Phase state machine and artifact routing are userland concerns — Jido provides the primitives, not the workflow. You author the 4-phase machine on top.

**Zig integration:** Port-based external process. Preserves BEAM fault isolation. If Zig crashes, BEAM continues. NIF rejected (too risky — crash takes VM). HTTP/gRPC viable for remote deployment but Port is the right default for local subprocesses.

## Decision (PARKED — future scope)

```
RECOMMENDED STACK:
  Orchestration layer: Elixir/OTP + Jido (core agent/runtime + workflows/signals)
  Zig integration method: Port (stdin/stdout or socket)
  Jido: use core only; author 4-phase machine in userland above it

CONFIDENCE: medium

MAIN RISK: Jido pre-v1.1 rough edges. Phase machine is userland build,
  not an adoption. Could end up with a thin custom coordinator around Jido.

FIRST PROTOTYPE DEFINITION:
  2 agents, 1 phase transition, 1 artifact handoff, end-to-end.
  Do not design the full fleet before this prototype exists.

ESTIMATED TIME TO FIRST WORKING MULTI-AGENT FLOW: 1–2 weeks

OPEN QUESTIONS (resolve at prototype time, not now):
  1. Jido release stability — pin to specific commit or wait for v1.1?
  2. How much of the phase machine fits Jido workflows vs. custom process?
  3. Artifact serialization protocol between Elixir coordinator and Zig Port.
  4. Whether Jido signals are sufficient for fleet-level spine visibility,
     or whether a separate event bus is needed above it.
```

**Status:** Research complete. Decision parked. Revisit when Zig harness is stable and orchestration scope opens.

*Do not implement the orchestration layer until the Zig harness Phase 0–2 gates are closed.*
