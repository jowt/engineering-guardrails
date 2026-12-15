# Running agents

How to scope, run and report agent work, especially several agents at once, without losing work or trust. For pairing models, see [Claude and Codex](claude-and-codex.md).

## Contents

- [Scoping](#scoping)
- [Parallel lanes](#parallel-lanes)
- [Independent review](#independent-review)
- [Workstation safety](#workstation-safety)
- [Honest reporting](#honest-reporting)

## Scoping

Give each task a map:

- the files it owns;
- the invariants it must preserve;
- the checks that decide whether it is done.

A brief written from a one-line summary rather than from the design loses the detail that matters. Reread the relevant section for each step.

**Judge efficiency by verified delivery,** including retries and integration, not by tokens per response. A cheap run that needs three fix rounds isn't cheap.

**Raise the effort** (a stronger model, more reasoning, a human decision) for:

- unresolved architecture;
- numerical interpretation;
- migrations of persistent state;
- failures nobody can explain.

## Parallel lanes

- **Give each lane its own worktree,** and give lanes concrete files that don't overlap.
- **Commit by explicit path,** never `git add -A`, while agents share a tree.
- **Lanes run focused checks only.** Heavy gates run one at a time ([workstation safety](#workstation-safety)).
- **Lanes don't edit ratchet ledgers.** The lead merges the lanes in order, reruns the gates and lowers the ledgers once ([ratchets](tooling.md#ratchets)).
- **Verify a lane's own report.** Check its commits and test results yourself before merging.
- **Stagger lanes** when they would exhaust a shared context or host.
- **Prefer a fresh agent per round,** with a concise handoff, to resuming a very large context.

## Independent review

- **Get a review from a different model, or a person,** for any change touching:
  - authority and access;
  - money;
  - durable completion;
  - recovery paths.

  After blocking findings are fixed, one targeted confirmation is enough.
- **Classify findings by product risk.** Block on:
  - loss or corruption of data or evidence;
  - broken recovery;
  - bypassed authority;
  - fabricated outcomes;
  - an operational path that can't be used.

  Defer lower-impact polish, unless it is small and inside the seam you touched.
- **Don't reopen the whole surface for speculative review** once the declared invariants and gates pass. The round caps in [review](review.md#running-review-rounds) apply.

## Workstation safety

A crashed or saturated machine loses work and leaves verification half done. Treat resource pressure as a correctness risk.

- **Run one heavy gate at a time:** a full build, the full test suite, a scanner or an image build. Serialise parallel agents with a shared lock, such as an atomic `mkdir` lock directory removed on exit.
- **Run full suites with a single worker** when memory is tight. Check memory pressure before a heavy gate, and wait if the machine is already struggling.
- **A process that exceeds its time or memory budget** is a failure to investigate, not background noise.
- **Stop only processes you started,** by exact PID. Never `pkill` or `killall` by pattern; a pattern can match the command running it, or someone else's work.
- **Don't restart or reconfigure infrastructure the session depends on,** such as proxies, daemons, other people's containers or shared stacks. Reproduce with your own label, port and state directory; for example, a private Compose project name.
- **Close the browser tabs and previews you opened** once you have their result.

## Honest reporting

- **Never report queued or partial work as done,** or an estimate as an observation.
- **Report the evidence:** commands run, their results, and commit ids.
- **List what you didn't do or couldn't check,** including planned items that slipped.
- **A green suite doesn't validate a numerical or scientific claim.** Say what was reviewed and what wasn't.
- **Hand over at a budget limit.** Stop starting new work and leave a handoff:
  - the edits so far;
  - the tests you ran;
  - the outstanding failures;
  - the next step.
