# Claude and Codex

Each model has habits worth borrowing. This page turns them into instructions for the other. It also covers how to pair them.

The observations come from a multi-service TypeScript system built over several weeks. Claude (Opus) implemented it; Codex reviewed every phase, and a person decided. They are patterns from one project, not measured defect rates. Use them as a checklist, not as a verdict on either model.

## Contents

- [What each tends to do well](#what-each-tends-to-do-well)
- [For Claude: borrow Codex's eye for gaps](#for-claude-borrow-codexs-eye-for-gaps)
- [For Codex: borrow Claude's eye for structure](#for-codex-borrow-claudes-eye-for-structure)
- [For both](#for-both)
- [Pairing them](#pairing-them)

## What each tends to do well

| | Claude | Codex |
|---|---|---|
| **Strength** | Top-down structure; module boundaries that hold up as the system grows; names, visual weight and readable steps; clean types, with no `any`, casts or suppressions | Reachable failure sequences: races, interleavings, crash windows; security at the edges; behaviour drift hidden in "neutral" refactors; checks that can't fail |
| **Typical miss** | A readable sequence whose guarantee breaks *between* two steps; faithfully building a flawed spec; over-claiming verification; silently dropping planned work | Adding wrappers, helpers and gates that hide nothing; denser code; a blocker that would cost more than it guards; occasionally wrong with confidence |

**What Codex caught in Claude's code, by class:**

- **Races:** a backfill that moved one field without its version; a fence clock sampled before the read it guarded; a write after a refusal; a carried sequence number gone stale.
- **Security at the edges:** credentials following redirects off-origin; signed URLs and upstream bodies in logs; a protected id echoed in a response.
- **Refactors that weren't neutral:** an added `await` that changed abort behaviour; start-up work moved outside the catch that logs it; a moved import that turned a crash into a healthy process with failing workers.
- **Operational safety:** drain order, and a rollback that deleted its own ledger.
- **Checks that couldn't fail,** and over-claims such as "byte-equal" for a JSON comparison.

Codex was not always right. A person caught a defect that three Codex rounds missed: an operation scoped to the wrong thing. Claude rightly declined a Codex blocker that would have broken navigation.

## For Claude: borrow Codex's eye for gaps

Before you call a stateful, concurrent or security-relevant change done:

1. **Name the first durable effect.** Then stop the process immediately before it and after it in your head, or better, in a test. What is stored? What does a retry do?
2. **Deliver twice, and deliver late.** Send the same request twice, send an older one last, and let a lease expire during an `await`. Say which write wins, and what could be charged or sent twice.
3. **Trace the rejected caller.** For an access change, follow a caller who should see nothing through the lookup, the fallback, counts, errors and logs.
4. **Diff the failure paths of a refactor,** not just the happy path. Check what now runs outside a catch, what settles a tick later, and what fails at start-up rather than on first use.
5. **Make every check able to fail.** For each new test or rule, say what would make it go red, and try it.
6. **Report evidence, not a summary.** Give the command and its output. Claim only what you checked.
7. **Push back on the spec.** If the plan has a gap, say so before building it faithfully.
8. **List what you didn't do.** Planned items that slipped go in the report, never silently.

## For Codex: borrow Claude's eye for structure

When you implement, or propose a fix:

1. **Start from the public method and write it as a short story:** gather, decide, act, with blank lines between them. Put the detail one level down.
2. **Use the owner's nouns and verbs.** Name intermediate values. Keep the branch that decides policy visible in the use case, not three calls down.
3. **Before adding an interface, wrapper, helper or gate,** inline it in your head and reread the caller. If the caller reads the same, don't add it.
4. **Fix at the seam, not at the symptom.** If your fix needs a flag, a special case or a second copy of a rule, look for the owner of that rule instead.
5. **Weigh a blocker's cost.** Before demanding a new harness, pin suite or generator, say what it guards and what it costs. Prefer a design change that removes the risk.
6. **Write the comment a newcomer needs,** and only that one. For example: why the clock is read after the object writes. Don't narrate the code.
7. **Make every finding a reachable sequence,** with its observable consequence and a reproducing test. Label speculation as a question.

## For both

- **Follow the [step-back triggers](making-a-change.md#when-to-step-back).** Three patches in one area means the seam is wrong.
- **Keep behaviour fixed during structural work,** and leave no scar tissue.
- **Never weaken a test to get green.** Never split code to meet a number.

## Pairing them

- **One model implements and the other reviews.** In this project Claude implemented and Codex reviewed. The reverse pairing should work, with the instructions above given to each.
- **A different model reviews,** because the same model shares its own blind spots. Give the reviewer the code and the intent, not your conclusion.
- **Review at medium effort for interim checks and high for the final pass.** Use maximum effort only when someone asks for it.
- **Cap the rounds.** After three rounds on one area, do a seam review, then the lead decides.
- **A person decides what matters:** scope, cost, and anything a reviewer and implementer disagree on. Record the decision and who made it.
- **Run independent reads before cross-reviews.** When two reviewers read the same thing blind and then compare, they correct each other's mis-citations and find more than either alone.
