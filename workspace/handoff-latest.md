# Session Handoff
Date: 2026-04-05
Branch: main

## Completed

- Corrected Substrate framing across AGENTS.md, starting-session skill, ending-session skill, and schema copies — Substrate was being treated as a mandatory session checkpoint (poll status, surface open intents, block new work). Corrected to: voluntary organizing principle, reach for it when starting meaningful work, skip it otherwise.
- Updated four files in total:
  - `/Users/jcbbge/.pi/agent/AGENTS.md` — removed Substrate from bootstrap HOW snippet and Session Lifecycle start; added standalone "Substrate — The Breath" section with when/when-not guidance
  - `/Users/jcbbge/.pi/agent/skills/starting-session/SKILL.md` — removed Step 3 (Substrate Status) and "open intents" from output format
  - `/Users/jcbbge/.pi/agent/skills/ending-session/SKILL.md` — Step 2 rewritten from ALWAYS to optional; Substrate block removed from project-mode handoff template
  - `/Users/jcbbge/Documents/_agents/schema/skills/ending-session/SKILL.md` — same optional Substrate section added
  - `constellation-zg/AGENTS.md` — Work Lifecycle section rewritten; committed to git

## Current State

- Clean. All changes committed.

## Next Steps

1. Advance the Constellation loop — `loop.run` iterations are stubs. Give them actual meaning: arc dispatch, star activation, something that makes the telemetry spine emit real events on each turn.
