# Review

How to review a change, whether you are a person, a different model, or the author rereading their own diff. A review exists to find what the tools can't: meaning, gaps and the design.

## Contents

- [The walk](#the-walk)
- [Questions by kind of change](#questions-by-kind-of-change)
- [Reporting findings](#reporting-findings)
- [Running review rounds](#running-review-rounds)
- [A review prompt](#a-review-prompt)

## The walk

Don't read the diff top to bottom. Instead:

1. **Read the intent:** what should change for a caller or user, and what must not.
2. **Walk one real trigger through the changed code** to its first durable effect: a write, a message, a state change or a frame. Do it in the editor, clicking, not by reading the diff.
3. **At each hop, ask:**
   - Does this unit own a decision, a lifecycle or hidden work?
   - Would its caller read worse if it were inlined?
4. **At the effect, ask:**
   - What happens if this fails?
   - What happens if it runs twice?
   - What happens if the process stops just before it, or just after?
5. **Then read the tests.**
   - Would they fail without the change?
   - Do they cover the failure and race paths you just found?
6. **Last, skim the diff** for whatever the walk didn't reach.

**Review the whole, not just the diff,** when the change sets up later work. A diff review can't see what the next change will need to attach to.

## Questions by kind of change

**Stateful or concurrent work:**

- What makes two attempts the same, and what does a duplicate do?
- Who wins a race, and how does the loser find out?
- Can an older message arrive last? Can a lease expire during an `await`?
- What does a crash leave between each pair of steps? Are objects written before the record that names them?

**Access and data exposure:**

- Is authority checked before lookup?
- Follow a *rejected* caller through every output: the body, counts, errors, timing, logs and traces. Can they learn something exists?
- Do credentials follow redirects? Do secrets or upstream bodies reach logs?

**Structural changes:**

- Is behaviour unchanged? Check timing, failure order, start-up failures, wire shapes and names other systems use.
- Is there scar tissue: pass-throughs, shims, aliases, re-exports, bridges, old code kept for comparison or stale comments? See [No scar tissue](making-a-change.md#no-scar-tissue).
- Did anything get deleted only for having no caller?

**New units and abstractions:**

- Does each new unit pass the inlining test? Can its owner be named in a sentence?
- Was anything split to meet a number?
- Is a new interface, wrapper or helper hiding anything?

**Authority, money, durable completion and recovery:**

- These need an independent reviewer: a different model or a person. See [running agents](running-agents.md#independent-review).
- Can a failure lose evidence, corrupt state, report a success that didn't happen, bypass authority, or leave recovery unusable? Each of those is a blocker.

**Tests:**

- Was each new test red before the fix?
- Was any expectation weakened?
- Is any assertion vacuous?
- Does a fake honour the conditions the real store enforces?

**Readability** (see [readability](../guide/readability.md)):

- Can the use case be read top-down as gather, decide, act?
- Do the names say what things are, in the domain's words?
- Are the comments true, and do they explain why rather than what?

## Reporting findings

- **Give each defect a reachable sequence:** the inputs or interleaving, then the observable wrong result, then a test that reproduces it. A finding without a sequence is a question; label it as one.
- **Rank findings by severity:**
  - blocker: wrong data, a security issue, or loss;
  - important: a real bug, or a missing guard;
  - nit: style the tools don't catch.

  Keep nits few.
- **Skip what the tools already enforce.** A reviewer asked to find problems always finds something. Report "nothing significant" when that is the truth.
- **Propose the smallest fix at the right seam.** If several findings share a root cause, say so; it is one finding.

## Running review rounds

- **Interim reviews at medium effort, a final review at high effort.** Spend maximum effort only when someone asks for it.
- **Cap the rounds.** After three rounds on the same area, stop patching and do a seam review ([when to step back](making-a-change.md#when-to-step-back)). Then the lead decides.
- **Weigh each blocker's cost.** Each round's "add a gate" can feel reasonable on its own while the total buries the work in scaffolding. Prefer a design that removes the need for the gate.
- **A reviewer can be wrong.** Answer each finding with a fix, a test that shows it can't happen, or a reason. Record a declined finding and why.

## A review prompt

```text
Review this change against the engineering guardrails (AGENTS.md; workflow/review.md).
Walk <trigger> through the change to its first durable effect, then read the tests.
Report only defects and design problems the tools don't catch. For each: a reachable sequence,
the observable consequence, a reproducing test, and a severity. Group findings with one root cause.
Say "nothing significant" if that is the truth. Read-only.
```
