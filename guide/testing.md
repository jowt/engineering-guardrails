# Testing

Which tests to write, and how to keep them honest. Choose the cheapest test that can expose the failure you care about.

## Contents

- [The test kinds](#the-test-kinds)
- [Rules for every test](#rules-for-every-test)
- [Rules for agents](#rules-for-agents)
- [Races and failure paths](#races-and-failure-paths)
- [Pins and goldens](#pins-and-goldens)
- [Fakes](#fakes)
- [Coverage and mutation](#coverage-and-mutation)
- [Layout](#layout)

## The test kinds

| Kind | What it establishes | Use it for |
|---|---|---|
| **Pure decision** | A rule's every case, in precedence order | Plans, policies, ordering, parsing, mapping. Feed both arrival orders, ties and boundaries. These are the cheapest and most valuable tests. |
| **Stateful component over faithful fakes** | A real component's behaviour across steps, failures and interleavings | Engines, repositories and workers. Use a fake store that honours conditions, and a stepped clock. Assert the durable state after a failure, not just the return value. |
| **Pin** | What a consumer or stored record relies on | HTTP status and body, error codes, queue messages, storage keys, old records read by new code |
| **Golden** | An independently reviewable expected output | Conversions, rendering and serialisation. A version-sensitive golden catches output that changed without a version bump. |
| **In-process system** | A promise no single component can prove | Several real services wired through their test kits, with external resources faked |
| **Stack smoke or proof** | That the deployed shape works: images, networking, real queues | A few critical paths on an owned, disposable stack |
| **Property-based** | An invariant over generated inputs | Parsers, encoders, commutative or idempotent operations, round trips |

Integration tests against a real database or container belong where the fake can't be faithful.

## Rules for every test

- **Deterministic.** Inject the clock, randomness and IDs. No sleeps; step the clock instead.
- **One behaviour per test,** named as a sentence about it: "a stale candidate is refused in both arrival orders".
- **Assert outcomes, not calls.** Use the real logic, and mock only true externals. A test that mocks every collaborator and counts calls proves the code matches its own mocks.
- **Leave nothing behind:** no open handles, no shared state, no order dependence. Use unique IDs per test.
- **A flaky test is a bug.** Investigate a failure; don't rerun it until it passes. If a proof fails on an outcome its contract says is retryable, such as under host load, give it bounded, logged retries and say so.

## Rules for agents

These exist because agents break them. Put them in a review prompt too.

1. **A regression test must fail without the change.** Watch it go red first, or apply a mutation check: break the code the test is meant to protect and confirm the test fails.
   - **A characterisation test** pins what code does today, before a restructure. It passes at once, and its expected values are recorded from the current code. That's the point. Review the recorded values: an odd one is a question for the owner, not something to fix silently. Then break the code briefly to show the pin notices.
2. **Never weaken an expectation to get green.** That includes loosening an assertion, adding a skip, widening a tolerance, deleting a case or commenting a test out. If the expectation is wrong, stop and say why.
3. **Don't let the same misreading shape both the code and its test.** For new behaviour, derive expected values from the spec, a fixture or a worked example, not from running the code. Where it matters, a different agent or a person writes the expectations.
4. **Guard against vacuous proofs.** A "writes nothing" assertion over an empty log passes trivially, and so does a loop over zero cases. Assert that the thing being checked exists.
5. **Reproduce a reported defect in a test before fixing it.**
6. **Report evidence, not claims:** give the command you ran and its result. "Byte-equal" means you compared bytes, not parsed JSON.

## Races and failure paths

- **Interleave on purpose.** Force another writer between the read and the write, and expire a lease *during* an await. Deliver the same message twice, and deliver an older one last.
- **Crash between steps.** Stop the operation just before and just after its first durable effect. Then assert what is stored and what a retry does.
- **Pin timing and failure order before a "behaviour-neutral" refactor.** Moving code changes when promises settle, what runs inside a catch, and what fails at start-up rather than first use. These tests catch drift that ordinary tests miss.
- **Check that failures don't leak.** Plant a sentinel secret and assert it reaches no log or error.

## Pins and goldens

- **Pin the wire at the boundaries.** Keep a byte-checked API snapshot (for example OpenAPI), and pin the persisted shapes, queue bodies and keys.
- **Compare bytes when bytes affect identity or replay,** such as hashes, keys and signed content. Compare structure when formatting is immaterial.
- **Changing a golden is a reviewed decision.** The change names the fixture, its before and after, and the reason. An ordinary internal refactor never needs a golden refresh; if it does, the refactor changed behaviour.
- **Read old records with new code.** A test that loads a record written by the previous version catches migrations you forgot.

## Fakes

- **A fake must be faithful where it matters.** A fake table must honour conditional writes, and a fake object store must refuse to overwrite. A fake that always succeeds tests nothing.
- **Ship fakes and harnesses as the package's test kit,** an explicit `testing` entry point, so every consumer uses the same faithful version.
- **Production code never imports the test kit.** Enforce this with a dependency rule.

## Coverage and mutation

**Coverage is a sensor, not a gate.** Read it to find untested branches in code you changed. Don't chase a percentage: agents meet a target with tests that execute code without asserting anything.

**Mutation testing** ([tools per language](../languages/)) measures whether tests would notice a change. Run it on critical decision code, occasionally or on changed files. Use the surviving mutants as a to-do list, not a score.

## Layout

- **Mirror the source tree** under `test/`. A unit test may import a private file from its matching folder.
- **Keep pins, goldens and system tests together at the package boundary,** not scattered among the implementation tests.
- **Delete test scaffolding once its purpose has passed,** such as migration trackers and temporary probes.
