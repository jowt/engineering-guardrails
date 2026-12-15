# Why the rules are what they are

The rules in this guide were settled while building a production multi-service TypeScript system: about fourteen programs, built by Claude (Opus) and reviewed by Codex over several weeks. Several earlier rules were tried and then replaced. This page records what changed and why, so nobody brings the old rules back by accident.

## Rules that were replaced

| Old rule | What went wrong | Replaced by |
|---|---|---|
| **About seven entries per folder; two to four levels; a "secret" line at the top of every `index.ts`** | Two independent readability reviews found the rules had "removed the signposts and added forwarding layers". Following one request took 14–16 files, against 2–4 in an older service. "Deep modules" had been read as "deep folders", and the caps were "forcing depth by arithmetic". | A unit earns its place; the inlining test; no numeric quotas ([structure](../guide/structure.md#a-unit-earns-its-place)) |
| **Imports only through a child's `index.ts`; never sideways to a sibling** | It forced callback wiring, pushed domain logic into `shared/`, and produced 126 `index.ts` files, 70 of them holding classes | Siblings may import each other; only cycles are forbidden; ownership stays with the owner |
| **Optimising the count of files opened** | After a major restructure, forwarders went from 19 to 0, but request walks barely improved. String-keyed client calls and hand-written ports broke go to definition. | Design for go to definition: named contract rows, narrow ports derived from the concrete class, and one front door per program. Counting files is still useful for spotting detours, but it is not a target. |
| **Reshape a module before extending it** | Enlarges the diff before the change is understood | Tidy first only what the change needs; separate structural commits ([making a change](../workflow/making-a-change.md#3-change-in-small-separate-steps)) |
| **A class for every stateful module; split classes over about 200 lines** | Splits by size, and factories that only wrapped constructors | Shapes are a judgement: classes for state, functions for decisions, closures for small wiring |
| **Move shared logic to a shared package immediately** | Shared packages with several masters | Ask who has the authority to change the rule ([structure](../guide/structure.md#what-may-depend-on-what)) |
| **Comments as signposts with provenance tags** (phase, ticket and decision ids) | About 1,250 lines in about 450 files cited material a reader couldn't see | Docs read standalone; reasons in the decisions record ([docs](../guide/docs.md)) |
| **"Delete it: nothing calls it"** | Planned capabilities were nearly deleted | Unused is not dead; ask first |
| **Coverage percentages and duplication gates** | Rewards tests without assertions, and helpers with flags | Coverage and duplication are sensors ([tooling](../workflow/tooling.md)) |
| **Telemetry parity with an older system** | Grew eight allowances, an AST comparison and a version lockstep, then was scrapped | Instrument what answers a real question |
| **Cheaper models as implementers** | They looped on fixes. Most smoke-test failures were faithful builds of spec gaps. | A strong model implements; a different model reviews; a person decides |

## Lessons about process

- **Gates ratchet.** In one planning round, each review blocker added a gate: launcher pins, a probe suite, an alias generator, a signal harness and an editor test in CI. Each was reasonable alone; together they buried a refactor in scaffolding. *Fix:* cap rounds; prefer a design that removes the need for a gate; add harnesses only where behaviour changes.
- **Patches at the wrong seam come back.** Five rounds of fixes on one step each answered a symptom. Mapping every patch to its root cause found one misplaced seam. *Fix:* step back at the third patch ([making a change](../workflow/making-a-change.md#when-to-step-back)).
- **"Behaviour-neutral" refactors drift.** An added `await` changed cancellation. Start-up moved outside the catch that logged it. A moved import turned a crash into a healthy process with failing workers. *Fix:* pin timing and failure paths before moving code.
- **Checks that can't fail.** A dependency rule matched nothing. A "writes nothing" proof passed over an empty log. Rules on renamed paths silently stopped guarding. *Fix:* every check gets a planted fault.
- **Lint-driven duplication.** A new lint rule, applied mechanically, copied the same comparator into six files. *Fix:* the brief says "reuse, or name one helper", and the lint message says it too.
- **Diff reviews miss what comes next.** Reviewing only the diff missed what later work needed to attach to. *Fix:* review the whole when a change sets up later work.
- **Reviewers are sometimes wrong.** A person caught a defect three review rounds missed: an operation scoped to a snapshot instead of its source. *Fix:* answer every finding with a fix, a test or a reason, and let a person settle disagreements.
- **Name who decided.** Decisions made by the agent rather than the owner are labelled so, and the owner can overrule them. Deferred items get an owner step at once, or they drop silently.

## What held up

- **Pure decision functions** with I/O shells, such as accept plans and acquisition decisions. Reviewers called the module boundaries "the right attachment point" for later phases.
- **Discriminated-union results** instead of thrown errors for outcomes.
- **No `any`, no casts, no suppressions,** enforced by lint from the start.
- **Goldens and pins:** 55 goldens matched byte for byte through a whole-codebase restructure.
- **Gather, decide, act,** with blank lines. Earlier code had lines 45% longer and three times as many ternaries as the older service. Reviewers found 42 function bodies of 20 or more lines with no blank line.
- **One word per concept,** with a glossary and "not renamed" tables.
