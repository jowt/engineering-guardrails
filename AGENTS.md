# Engineering guardrails: start here

Write code that the next reader can follow, that is hard to break, and that is honest about what it does. This page is the whole standard in short. Each section links to its detail. **Open a link only when your task touches it.**

The repository you are working in may have its own `AGENTS.md` and docs. For that repository, they win where they disagree with this guide. If you think a local rule is wrong, say so; don't quietly ignore it.

## Before you write

1. **Find the trigger and the owner.** Start where the work begins: a route, a command, an event or a game loop. Follow it to the code that owns the decision you are changing.
2. **Read one similar piece of code in this repository.** Match its names, its shape and its tests.
3. **Name what must not change:** observable behaviour, wire and saved shapes, and names other systems or saved data depend on.

More: [Making a change](workflow/making-a-change.md).

## Structure

- **A unit earns its place.** A function, class, file, folder or package must own a decision, a lifecycle or work that its interface hides.
- **Use the inlining test.** If inlining a unit would leave its callers no harder to read, fold it. Remove forwarding classes, pass-through layers and private files that only re-export. Keep a package's published entry points.
- **Keep decisions pure, and apart from effects.** Effects include I/O, the clock, randomness and engine calls. Decide in a pure function, act in a thin shell, and test the decision directly.
- **Give every program the same doors:**
  - an entry point;
  - config, which is the only code that reads the environment;
  - composition, which builds the long-lived parts once;
  - a binding from each trigger to its use case.
- **Group code by feature or domain,** not by kind of file. Put shared code with the lowest common owner. Shared code never imports its users, and there are no cycles.
- **Use no numeric quotas** for lines, files, folders or depth. Size is a reason to look, never a reason to split.

More: [Structure](guide/structure.md).

## Readability

- **Write a use case as a short story** in its own vocabulary: gather, decide, act. Put a blank line between the steps.
- **Name intermediate values** rather than nesting calls. Name recurring types. Don't nest ternaries.
- **Write names for a newcomer:**
  - say what the thing is in the domain;
  - use one word per concept;
  - use no catch-alls (`utils`, `helpers`, `manager`, `common`, `misc`, `base`, `core`, `impl`, `data`, `info`);
  - make booleans positive questions, and put the unit in numeric names.
- **Comments say why, or who guarantees what.** They never say what the next line does, and never tell history.

More: [Readability](guide/readability.md).

## Correctness

- **Use the type system for absence, pending, refused and failed.** Don't use sentinels such as `''`, `-1` or an empty list.
- **Return expected outcomes as values,** such as a result union. Exceptions are for bugs and the truly exceptional. Never swallow a programming error.
- **Construct values; don't assert them.** Untrusted input is `unknown` until a decoder builds the typed value. Use no casts and no `!`. When you're tempted to assert, fix the guarantee upstream, in the type that owns it.
- **Fail closed** at authorisation and safety boundaries.
- **For anything retried or concurrent, name four things:** its identity, what a duplicate does, what a race does, and what a crash between two steps leaves behind.

More: [Correctness](guide/correctness.md).

## Tests

- **Test behaviour through the narrowest real interface:**
  - test pure decisions directly;
  - test stateful parts over faithful fakes;
  - check wire and saved shapes with pins and goldens.
- **A regression test must fail without the fix.** A characterisation test, which pins today's behaviour before a restructure, passes at once, so prove it would notice by breaking the code briefly.
- **Never weaken an expectation to get green.** If the expectation is wrong, say so and say why.
- **Pin timing, ordering and failure paths before you move code.**

More: [Testing](guide/testing.md).

## How to work

- **Commit structural changes separately from behaviour changes.** Behaviour stays put during structural work.
- **Stop and look at the design when you see any of these:**
  - the third similar change;
  - the third patch to the same area;
  - one change touching many unrelated places;
  - a comment needed to explain how pieces fit together.

  Fix the seam, then carry on. See [When to step back](workflow/making-a-change.md#when-to-step-back).
- **Prove it.** Run the repository's check before you say you are done, and report the command and its result. See [Tooling](workflow/tooling.md).
- **Tangled codebases have their own workflow:** see [Rescuing a codebase](workflow/rescuing-a-codebase.md).
- **For reviews,** see [Review](workflow/review.md).
- **For running several agents,** with lanes, safety and reporting, see [Running agents](workflow/running-agents.md).
- **For pairing models,** see [Claude and Codex](workflow/claude-and-codex.md).

## Don't

- **Don't split code to meet a number.** Don't add a layer, interface, wrapper or helper that hides nothing.
- **Don't leave scar tissue.** After an internal move, update the callers and leave no pass-throughs, shims, aliases, re-exports, "until step N" bridges or old code kept to compare against. A name outside the repository, such as a published API or saved data, changes only through a migration. See [No scar tissue](workflow/making-a-change.md#no-scar-tissue).
- **Don't delete a capability just because nothing calls it today.** Ask first.
- **Don't add gates, harnesses or config the change doesn't need.**
- **Don't reference tickets, review rounds or plans in code or docs.** Reasons go in the decisions record.
- **Don't disable a check, suppress a warning, or catch and ignore an error** to get green.

## Go deeper

| You are… | Open |
|---|---|
| Writing TypeScript, Java, Scala or C# | [typescript](languages/typescript.md), [java](languages/java.md), [scala](languages/scala.md), [csharp](languages/csharp.md): strict settings, tools, idioms |
| Building a backend service | [domains/services.md](domains/services.md), [domains/observability.md](domains/observability.md) |
| Building a Unity game | [domains/unity.md](domains/unity.md) |
| Setting up hooks, lint and CI | [workflow/tooling.md](workflow/tooling.md) |
| Writing docs or recording a decision | [guide/docs.md](guide/docs.md) |
| Wondering why a rule exists | [reference/lessons.md](reference/lessons.md), [reference/industry.md](reference/industry.md) |
