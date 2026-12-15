# Making a change

The loop for any change, from a one-line fix to a feature. It covers when to stop and rethink the design, and how to refactor as you go without making a mess.

## Contents

- [1. Orient](#1-orient)
- [2. Pin what must not change](#2-pin-what-must-not-change)
- [3. Change in small, separate steps](#3-change-in-small-separate-steps)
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
- **For structural work, pin the parts that refactors silently change:** timing, failure order, start-up failures and wire shapes. See [testing](../guide/testing.md#races-and-failure-paths).

## 3. Change in small, separate steps

- **Keep structure and behaviour in separate commits.** A structural commit moves, renames, extracts or inlines code without changing behaviour, so the tests stay green. A behaviour commit changes what the code does and the tests that describe it. Reviewers read each kind differently.
- **Tidy first, when it makes the change easier.** If the change would be simple after a small restructure, do that restructure first, as its own commit. Don't reshape a whole module before a bug fix: extract only what the change shows you needs an owner.
- **Run the fast check after each step,** so a break is found while the cause is still small. Hooks can do this automatically ([tooling](tooling.md#hooks)).
- **Leave no scar tissue.** When you move something, update every caller. Leave no alias, re-export, "kept for compatibility" shim or commented-out code. The one exception is a name another system or saved data depends on; that changes through a versioned migration.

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

- **Run the repository's full check.** Format, typecheck, lint, tests and the dependency rules usually run as one command; see [tooling](tooling.md#one-check-command).
- **Reread the diff as a reviewer would.** Walk the changed use case from its trigger. Look for leftover debug code, stale comments, names that drifted, and tests that can't fail.
- **Report what you did:** the commands you ran and their results. Say what you didn't do or couldn't check. Don't say "all tests pass" without the evidence.

## Scope

- **Stay inside the task.** If you notice an unrelated problem, note it in your report rather than fixing it in this change.
- **Don't delete a capability because it has no caller today.** Check what the system is moving towards, prefer reshaping, and ask before removing.
- **Don't add scaffolding the change doesn't need:** gates, generators, harnesses or config. Verification should be proportionate. For a behaviour-neutral move, the existing tests and goldens and one full check are enough.
- **When agents share a working tree, commit only the files you changed,** by explicit path.
