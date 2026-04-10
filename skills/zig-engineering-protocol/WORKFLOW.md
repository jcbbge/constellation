# Zig Engineering Protocol — Workflow Integration

## Where This Protocol Lives in the Dev Cycle

```
┌─────────────────────────────────────────────────────────────┐
│                    CONSTELLATION DEV CYCLE                  │
├─────────────────────────────────────────────────────────────┤
│                                                             │
│  PLAN         →    CODE         →    REVIEW    →   COMMIT  │
│                                                             │
│  [pre-flight]      [write]          [post-flight]          │
│  checklist         Zig code         checklist              │
│  before any        with protocol    before any             │
│  agent touches     active           agent commits          │
│  the keyboard                                              │
│                                                             │
│                  PERIODIC                                   │
│               [refactor-checkup]                           │
│               full codebase audit                          │
│               on major milestones                          │
│                                                             │
└─────────────────────────────────────────────────────────────┘
```

---

## Rule 1: Pre-Code Gate

**Before any agent writes Zig, the protocol is active.**

For agent threads: pass `skills: ["zig-engineering-protocol"]` in thread options.
For human sessions: inject SKILL.md into context before starting.

The pre-flight checklist in SKILL.md Section V must be resolved before the first line of code is written. If any item is blocked (unknown stdlib API, unclear allocator lifetime), stop and resolve it first via the Oracle mandate.

---

## Rule 2: Post-Code Gate

**No Zig code ships without running the post-flight checklist.**

The agent that implements does NOT check its own work — a separate reviewer agent runs the post-flight checklist against the diff. This is the Implementation Discipline from AGENTS.md applied to Zig specifically.

Reviewer agent prompt template:
```
Apply the Zig Engineering Protocol post-code checklist to the following diff.
Flag any violation with: VIOLATION: [checklist item] at [file:line].
If no violations: emit NOMINAL.
```

---

## Rule 3: Refactor Checkup

**Trigger on:**
- Any major architectural change
- After 3+ chunks of implementation in a single session
- Before any version upgrade (Zig, ZLS, stdlib)
- When something feels "off" but cause is unclear

**Run as a dedicated audit agent** with the full codebase in context and the refactor-checkup section of SKILL.md as the checklist. The audit agent does not fix — it produces a findings report. A separate implementation agent applies fixes.

---

## Agent Thread Configuration

```typescript
// Any thread writing Zig code
await system.thread("chunk-a-events", "Rewrite event.zig...", ["read", "write"], {
  skills: ["zig-engineering-protocol"]
});

// Post-code reviewer
await system.thread("reviewer", "Review the diff for protocol violations", ["read"], {
  skills: ["zig-engineering-protocol"]
});

// Periodic audit
await system.thread("refactor-audit", "Run full refactor checkup", ["read", "grep"], {
  skills: ["zig-engineering-protocol"]
});
```

---

## Violation Taxonomy

| Severity | Description | Action |
|----------|-------------|--------|
| 🔴 CRITICAL | Missing errdefer, pointer invalidation, anyerror | Block. Fix before proceeding. |
| 🟡 WARNING | Unclear ownership, mutation where transform works | Flag. Fix before commit. |
| 🔵 INFO | Style inconsistency, missing doc comment | Note. Fix in next pass. |

---

*This workflow is enforced by convention, not tooling — until we build the tooling.*