# Rescuing a codebase

How to improve a tangled codebase step by step, without a big-bang rewrite. A typical starting point is a 400-line class doing six jobs, dense code with no blank lines, and names that don't say what things are. The aim is code that reads well and has the right owners, not code that hits a number.

## Contents

- [The shape of the work](#the-shape-of-the-work)
- [Step 0: a check you can run](#step-0-a-check-you-can-run)
- [Step 1: survey and write the health file](#step-1-survey-and-write-the-health-file)
- [Step 2: pin behaviour](#step-2-pin-behaviour)
- [Step 3: the readability pass](#step-3-the-readability-pass)
- [Step 4: find the owners](#step-4-find-the-owners)
- [Step 5: extract and move](#step-5-extract-and-move)
- [Step 6: re-survey](#step-6-re-survey)
- [Ratchets for existing code](#ratchets-for-existing-code)
- [Paying down type debt](#paying-down-type-debt)
- [Brief for an agent](#brief-for-an-agent)

## The shape of the work

```text
check → survey → pick one hotspot → pin → readability pass → find owners → extract/move → re-survey
                       ↑__________________________________________________________________|
```

Work one hotspot at a time, in small commits, with the game or app working after every commit. Feature work can continue alongside. New code follows the guide from day one, and old code improves where it is touched.

## Step 0: a check you can run

Before changing anything, make sure one command builds the code and runs the tests that exist, even if there are only a few. Add the formatter and analysers in **report** mode, not failing mode. See [tooling](tooling.md) and your [language profile](../languages/README.md).

## Step 1: survey and write the health file

Run the sensors, then turn their output into a short, ranked list of named problems in `docs/health.md` ([template](../templates/health.md)).

**Sensors to run:**

- **Change frequency:** count how often each file has changed in git over the last year (`git log --format= --name-only | sort | uniq -c | sort -rn | head -30`).
- **Size and complexity per file and function:** `lizard` works for C#, Java, Scala and TypeScript, or use your language's metrics tool.
- **Duplication:** a copy-paste detector.
- **Dependencies:** cycles, and who references whom.

**Hotspots are where frequent change meets complexity.** A complex file nobody touches can wait; a complex file changed every week is costing you now.

**Write each problem as a finding,** not a metric:

> `MorningPhase` (412 lines) owns customer spawning, the timer, scoring, UI updates and save/load. Spawning rules are mixed with `Instantiate` calls; the timer is a float decremented in three places.

Each finding gets a **reader-based exit criterion.** For example: "A newcomer can find where a customer's patience is decided in one click from the morning loop." Never write "under 200 lines". The numbers help you find problems; they are not what done means. See [sensors, not targets](tooling.md#sensors-not-targets).

## Step 2: pin behaviour

Before restructuring a hotspot, protect what it does:

- **Characterisation tests.** Call the code with representative inputs and assert today's outputs. That includes the odd ones; record them and ask about them rather than fixing them silently.
- **Where logic is buried in I/O or engine calls,** pin at the edge: a golden of the saved file, a recorded sequence of events, a seeded simulation run whose result is compared.
- **Where nothing can be automated yet,** write a short manual check: three steps to play and what you should see. Run it after each commit.

## Step 3: the readability pass

This is the lowest-risk step, and it often reveals the structure. **Behaviour doesn't change.**

1. **Let the formatter normalise the layout.**
2. **Add blank lines between the steps of each long method:** gather, decide, act. This alone shows where the method does several jobs.
3. **Rename** variables and methods to say what they mean, with units. Rename booleans as positive questions.
4. **Name magic numbers** and intermediate values. Turn nested ternaries into branches.
5. **Delete dead comments,** commented-out code and history notes. Keep the "why" comments.

Commit after each kind of change, and run the check.

**In Unity, renames can break assets silently.** Prefabs and scenes don't show up in compile errors or EditMode tests:

- a renamed serialised field needs `[FormerlySerializedAs]`;
- a script moved outside the editor needs its `.meta` file moved with it;
- a renamed method breaks any UnityEvent bound to it in the inspector.

After a rename, open an affected scene or prefab and exercise its wired callbacks. See [Unity](../domains/unity.md#serialised-data-is-a-contract).

## Step 4: find the owners

For the hotspot class, write a responsibility list: each job it does, the state each job touches, and the methods involved.

```text
MorningPhase
  1 spawning customers     state: spawnTimer, queue          methods: Update (part), SpawnNext, PickRecipe
  2 the morning clock      state: timeLeft, isOver           methods: Update (part), EndMorning
  3 scoring                state: score, combo               methods: OnServe, OnFail, ComboBonus
  4 HUD                    state: (UI refs)                  methods: Update (part), RefreshHud
  5 saving progress        state: —                          methods: EndMorning (part), Save
```

**Then, for each job, ask:**

- **Does it own a decision** (a rule), **a lifecycle** (state over time), or **hidden work**? That job becomes its own unit.
- **Which part is a pure decision?** Which customer to spawn, how points scale, when the morning ends. These become pure functions or plain classes, testable without the engine or the network.
- **Which part is wiring or effects?** Instantiate, UI, saving and I/O stay in a thin shell.
- **Do several jobs talk through shared fields?** Replace that with explicit calls or events.

## Step 5: extract and move

Make one structural commit per move, running the check each time:

1. **Extract the pure decisions first** (*Decide purely, act thinly* in [structure](../guide/structure.md)), and test them directly. This is usually where most of the bugs are.
2. **Give a lifecycle tangled with other jobs its own owner.** Usually that's a class the original builds; for small wiring, a closure will do.
3. **Leave the original as the coordinator.** Its method should now read as a short story: gather, decide, act.
4. **Watch for new primitives** ([finding a better abstraction](making-a-change.md#finding-a-better-abstraction)): a `Shift`, an `OrderWindow`, a `Patience` value with its own rules.
5. **Fold anything that fails the inlining test.** Extraction overshoots, and the second pass is folding.

**Never split by line count.** If a method is long but reads as one story with blank lines, leave it.

## Step 6: re-survey

Rerun the sensors, then update `docs/health.md`:

- tick findings whose exit criterion is met;
- reword the ones that changed;
- add what you learned.

The list should get shorter and the problems on it smaller. When the remaining items are cosmetic, stop and return to features.

## Ratchets for existing code

Turning every analyser rule to "error" on a legacy codebase produces thousands of failures, and agents will "fix" them mechanically. Instead:

- **New and changed code meets the standard.** Run strict rules on changed files only, or on new folders or assemblies.
- **Keep a baseline of existing violations** where the tool supports one, and fail only on new ones. Shrink the baseline as hotspots are fixed. Never grow it to get green.
- **Raise rules from report mode to error one at a time,** once the code meets them.

The rules a ratchet must follow are in [tooling](tooling.md#ratchets).

## Paying down type debt

How to drive casts, non-null assertions and unchecked type claims to zero without changing behaviour. Work upstream: fix the owner's type once, rather than patching every consumer.

1. **Measure.** Count, per file:
   - casts;
   - non-null assertions;
   - unchecked proofs: type predicates, `asserts` functions, raw `JSON.parse` results, state bags of optional fields, and suppressions.

   Commit that as the baseline ledger.
2. **Cluster by the missing guarantee, not by file.** Group the sites by the fact they assume: "this list is non-empty", "this map covers that key", "this status implies that field", "this payload was validated". One guarantee usually explains dozens of sites.
3. **Find the owner:** the type or producer that already knows the fact, such as a validator, parser, constructor or builder.
4. **Encode it there,** as a non-empty list type, a union, a required field or a decoder that returns the constructed value.
5. **Let producers construct it.** The compiler then shows which downstream assertions are now redundant. Delete them. Where a real residual invariant remains, such as parallel arrays, use a checked read whose message names the invariant.
6. **Characterise first** for numeric, digest-visible or durable logic. Keep refusal order, error messages and numeric output identical.
7. **Ratchet.** Run the focused tests and the checks, then lower the ledger and commit.

**Heuristics:**

- **A `!` after `find`, `get` or `[i]`** usually means the collection's type is too weak, not the call site.
- **A cast after a parse or fetch** means a decoder is missing where the data enters.
- **`if (x.status === 'done') use(x.result!)`** means a state bag; turn it into a union.
- **If removing one assertion needs a new one elsewhere, stop.** The guarantee's owner is further upstream.

Language detail: [TypeScript](../languages/typescript.md#construct-dont-assert). In C# the same method applies to the null-forgiving `!` and `as` casts; in Java, to casts and unchecked `Optional.get()`; in Scala, to `asInstanceOf` and `.get`.

## Brief for an agent

Use this to point an agent at a tangled repository:

```text
Follow the engineering guardrails at <path>/AGENTS.md and workflow/rescuing-a-codebase.md.

1. Make sure one command builds and runs the tests; add the formatter and analysers in report mode
   (see languages/<lang>.md and, for Unity, domains/unity.md). Don't fail the build on existing code.
2. Survey: run the sensors and write docs/health.md as ranked findings with reader-based exit criteria.
   Stop and show me the list before changing code.
3. Then, one hotspot at a time: pin behaviour, readability pass, owners list, extract and move.
   Structural commits only, check green after each. Show me the owners list before extracting.
4. Never split a unit to meet a number. Each new unit must own a decision, a lifecycle or hidden work;
   say which in the commit message. Fold anything that fails the inlining test.
5. After three similar changes or three patches in one area, stop and propose the seam fix.
6. Report each step with the commands run and their output.
```

The two "show me" stops keep a person's judgement on the two decisions that matter most: what the problems are, and who should own what.
