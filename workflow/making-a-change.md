# Making a change

The loop for any change, from a one-line fix to a feature. It covers when to stop and rethink the design, and how to refactor as you go without making a mess.

## Contents

- [1. Orient](#1-orient)
- [2. Pin what must not change](#2-pin-what-must-not-change)
- [3. Change in small, separate steps](#3-change-in-small-separate-steps)
- [No scar tissue](#no-scar-tissue)
- [When to step back](#when-to-step-back)
- [Finding a better abstraction](#finding-a-better-abstraction)
- [4. Prove it and report](#4-prove-it-and-report)
- [Scope](#scope)

## 1. Orient

- **Start at the trigger** and click through to the code that owns the decision. Read the use case top-down before touching any detail.
- **Read one similar feature in this repository,** and copy its names, its shape and its tests.
- **Write down in a sentence what will change for a caller or player,** and what must not.
- **Check the current official docs** for any library or engine API you're unsure of, for the version installed. Use a docs tool such as Context7 if one is available, not memory.
- **If the request is ambiguous, or costly for what it buys, say so before building.** State the cost and recommend an option. Don't silently trim a plan someone agreed, and don't silently expand one.

## 2. Pin what must not change

- **Check that behaviour you are about to move is covered by a test.** If it isn't, add a characterisation test: record what the code does now, even if it looks odd, and keep the oddity until someone decides otherwise.
- **For structural work, pin the parts that refactors silently change:**
  - serialised shapes and canonical ordering;
  - digests and hashes;
  - error classes, codes and messages;
  - the order in which refusals are checked;
  - where the clock is read, and the order of random draws;
  - timing, failure order and start-up failures.

  Moving code can change any of these while every ordinary test stays green. See [testing](../guide/testing.md#races-and-failure-paths).

## 3. Change in small, separate steps

- **Keep structure and behaviour in separate commits.** A structural commit moves, renames, extracts or inlines code without changing behaviour, so the tests stay green. A behaviour commit changes what the code does and the tests that describe it. Reviewers read each kind differently.
- **Tidy first, when it makes the change easier.** If the change would be simple after a small restructure, do that restructure first, as its own commit. Don't reshape a whole module before a bug fix: extract only what the change shows you needs an owner.
- **Run the fast check after each step,** so a break is found while the cause is still small. Hooks can do this automatically ([tooling](tooling.md#hooks)).
- **Leave no scar tissue** (below).

## No scar tissue

**Scar tissue** is what a refactor leaves behind when it moves code but keeps the old shape working. Each piece looks harmless. Together they make a codebase where every path has a detour and nobody knows what's still load-bearing. **Move the seam to the right place, update every caller, and rebuild there.**

**This is scar tissue, so remove it:**

| Left behind | Instead |
|---|---|
| A **pass-through** function, class or file that calls the next layer in the same terms: a facade, gateway or adapter that only forwards | Merge it into its neighbour; callers call the real thing |
| An **alias or re-export** kept so old names or import paths still resolve | Update the imports |
| A **"kept for compatibility"** wrapper, overload or optional parameter with no outside user | Update the callers and delete it |
| A **"keep until step N" bridge** in a multi-step refactor | Do the steps so no bridge is needed, or remove it in the same change. A reviewer's "keep X until later" doesn't override this. |
| **Old code kept to compare against:** a generated copy, a `legacy` path, a `v2` beside a dead `v1` | Pin the behaviour with a test or golden, then delete the old code |
| **Commented-out code,** and comments or docs naming removed things | Delete them; git keeps history |
| **A commit and its revert** both left in a branch's history | Rebuild the branch without either, when the branch is unshared |

**A compatibility path you must keep** has a reason:

- a published external contract a real consumer uses;
- immutable historical data;
- a real difference between providers.

Name that reason in the code. Such a path is versioned, one-way (old in, new out) and read-only where possible. It refuses versions it doesn't support. It fails closed, has a named owner and an end date, and takes no new consumers. A temporary migration allowance is exact (which files, how many), owned and time-limited, and can't grow.

**This is not scar tissue, so keep it:**

- **A wrapper that changes vocabulary or carries a rule.** For example, a client that turns 404 into `null`, adds a timeout or unwraps an envelope. It passes the [inlining test](../guide/structure.md#a-unit-earns-its-place).
- **Names another system or saved data depends on:** a published API, a package's entry points, wire fields, storage keys, serialised fields, log events. They change only through a versioned migration, with a "not renamed" entry ([docs](../guide/docs.md#glossary)). Whether a published surface still has a real consumer is the owner's call, so flag it; don't remove it yourself.
- **Clearly named types,** such as an error class named for its service. Being specific isn't the problem; forwarding is.
- **A capability with no caller today.** That is [unused, not dead](#scope); ask before removing it.

**Sweep after each structural step,** before you commit:

- search for the old name and path, including in fixtures, tests and docs;
- look for bodies that only call the next layer with the same arguments;
- look for `legacy`, `compat`, `deprecated`, `old` and "until" in names and comments.

Unused-export tools (`knip`, scalafix `RemoveUnused`, IDE inspections) find some of it. Read their reports; don't delete from them blindly.

## When to step back

Pause the feature work and look at the design when you notice any of these:

| Signal | What it usually means |
|---|---|
| **The third similar change,** such as a third special case, a third copy of a snippet, or a third flag on a function | There is a concept with no name. Find it. |
| **The third patch to the same area,** or a third review round on the same problem | You are patching symptoms of a misplaced seam |
| **One change touching many unrelated files** | A piece of knowledge has no single owner |
| **A comment needed to explain how pieces fit together** | The structure doesn't say it, so make it |
| **The same `if`/`switch` on a type or state in several places** | A missing state machine, or a missing polymorphic type |
| **A function gaining a boolean or mode parameter** | Two operations are sharing one body |
| **Passing the same three values together everywhere** | A missing type |
| **A test needing a large setup to reach a small rule** | The rule is buried in I/O. Extract it as a pure decision |
| **You can't name the new unit without "and", "manager" or "helper"** | It owns more than one thing, or nothing |

**Stepping back means three things:**

1. **List the patches so far** and the root cause each one was answering. If they share a root, fix the root.
2. **Decide the seam:** what owns the decision, and what the new type, state or unit is called.
3. **Show that the restructure would make the callers simpler,** then make it as a structural commit and redo the feature on top. The patches often disappear. Leaving the code where it is can be the right answer; say why.

**Don't step back into a redesign.** The goal is the smallest structural change that makes the current work and the next similar change simple.

## Finding a better abstraction

**A new primitive** is a new type, state machine, value object, or the like. It earns its place when it:

- **names something the domain already talks about,** such as a shift, an order window or a fence. Don't name the code's mechanics;
- **absorbs the rules that were scattered,** so callers get simpler. Apply the [inlining test](../guide/structure.md#a-unit-earns-its-place) in reverse: callers should be noticeably easier to read with it;
- **makes illegal states unrepresentable:** two booleans become one union, and a raw number becomes a unit type.

**Rule of three.** One case is a fact and two is a coincidence. At three, consider an abstraction, because by then you can see what varies. Name the shared decision, and show the callers getting simpler, before extracting. A wrong abstraction costs more than duplication. If an abstraction keeps growing flags to fit its users, inline it back and look again.

**Before you add an interface, wrapper or utility,** inline it in your head and reread the caller. If the caller reads the same, don't add it.

## 4. Prove it and report

A change is done when:

- **Ownership is clearer** in the touched code than before.
- **Nothing new is wrong:** no new cycle, private cross-module import, effect leaking into a pure unit, or compatibility shim; no new cast, `any` or non-null assertion. Ratchets are lowered wherever debt was paid.
- **Duplication** is merged behind its owner, or deliberately kept because the meanings differ.
- **Tests** exercise public behaviour and the new seam, and none were weakened.
- **Lifecycle, failure and shutdown behaviour** are still explicit, and fail closed where they must.
- **The full check passes,** and the docs reflect any changed public boundary.

To get there:

- **Run the repository's full check.** Format, typecheck, lint, tests and the dependency rules usually run as one command; see [tooling](tooling.md#one-check-command).
- **Reread the diff as a reviewer would.** Walk the changed use case from its trigger. Look for leftover debug code, stale comments, names that drifted, and tests that can't fail.
- **Report what you did:** the commands you ran and their results. Say what you didn't do or couldn't check. Don't say "all tests pass" without the evidence.

## Scope

- **Stay inside the task.** If you notice an unrelated problem, note it in your report rather than fixing it in this change.
- **Don't delete a capability because it has no caller today.** Check what the system is moving towards, prefer reshaping, and ask before removing.
- **Don't add scaffolding the change doesn't need:** gates, generators, harnesses or config. Verification should be proportionate. For a behaviour-neutral move, the existing tests and goldens and one full check are enough.
- **When agents share a working tree, commit only the files you changed,** by explicit path.
