# Agentic Delivery

Rules for AI-assisted and multi-agent implementation. Generated code meets exactly the same standards as hand-written code.

## Scoping

- Give each task an explicit map: files owned, invariants to preserve, acceptance checks.
- Use cheaper models or low reasoning for bounded, well-specified work; escalate for unresolved architecture, numerical interpretation, persistent-state migration or ambiguous failures.
- Judge efficiency by verified delivery, including retries and integration, not by tokens per response.
- Check current official documentation for library APIs before changing usage (a docs tool such as Context7 where available).

## Parallel lanes

- One worktree per lane, with concrete, non-overlapping file ownership.
- Lanes run focused checks only and serialise heavy gates through a shared lock (see [quality_gates_and_ratchets.md](quality_gates_and_ratchets.md)).
- Lanes discard ratchet-ledger edits before committing; the lead cherry-picks in order, re-runs gates and re-ratchets once.
- Lanes report evidence (commands run, results, commit SHAs), not conclusions alone.
- Prefer a fresh agent per round with a concise handoff over resuming a very large context.

## Review

- Use one independent review for changes that touch authority, money, settlement, durable completion or recovery; then one targeted confirmation after fixing blocking findings.
- Classify findings by product risk. Block on evidence loss or corruption, broken recovery, bypassed authority, fabricated outcomes or an unavailable operational path; defer lower-impact polish unless it is small and inside the touched seam.
- Do not reopen the whole surface for speculative review once declared invariants and gates pass.

## Workstation safety

- Treat memory pressure and process saturation as correctness risks: a crashed host loses review continuity and leaves verification incomplete.
- One heavy gate at a time; single-worker test runs on constrained hosts.
- Close browser and preview tabs once their result is extracted.
- Stop only processes you started, by exact PID. Never pattern-kill.
- Do not restart or reconfigure infrastructure the current session depends on (proxies, agents, daemons); reproduce with an isolated label, port and state directory.

## Honest reporting

- Never report queued or partial work as complete, or an estimate as an observed fact.
- A green suite does not validate numerical or scientific claims; state what was reviewed and what was not.
- At a budget or reserve boundary, stop starting work and leave a handoff: edits, tests run, outstanding failures, next step.
