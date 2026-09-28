# Engineering Doctrine

Language-neutral rules for structure, dependencies, refactoring and change safety. Language-specific detail lives in the focused guides linked from the [README](../README.md).

## 1. Boundaries and ownership

- Give every contract, state transition, policy constant, durable artifact and lifecycle resource exactly one owner. *Two owners drift.*
- Separate pure domain policy and deterministic computation from effects (filesystem, database, network, clock, process, timers). *Pure code is testable and replayable.*
- Reach effects through narrow ports owned by the consumer; wire concrete adapters only at the composition root. *Effects stay swappable and visible.*
- Each executable has one composition root and one constructed service graph. Laziness belongs at that outer boundary. *Parallel default graphs hide real wiring.*

## 2. One-way dependencies

- Entrypoints and composition may depend on services and adapters; services and adapters depend on contracts and pure domain logic; never the reverse.
- No new import cycles and no expansion of existing ones. Target: zero cycles, zero cross-capability private imports.
- Interact with another capability through its public facade or an explicit port, never its private files.
- Keep dependency selection visible to the import graph, including delayed loading and worker executors. Do not pass module paths through runtime data for test injection; use a separate test composition entrypoint.
- Enforce all of this with an import-graph check (see [quality_gates_and_ratchets.md](quality_gates_and_ratchets.md)).

## 3. Deep modules

- Prefer cohesive modules with small, stable public APIs that hide substantial implementation. *Callers should not need the whole subsystem in their head.*
- Treat very long files as a smell: they usually hide several owners or lifecycles. Split along those lines, not arbitrarily.
- Treat functions over ~10 lines as a review trigger, not a mandate. A long function with one cohesive responsibility may stay.
- Do not split a tangled function into thin helpers that share the same state; extract the most stable responsibility behind a testable seam.
- Use a class when it owns state, invariants or a lifecycle, not as a namespace.
- Do not create generic `common`, `utils` or domain-wide `shared` packages. A shared kernel is justified only for one cohesive, capability-neutral concept with identical semantics for every user.

## 4. No refactor scar tissue

- Treat an internal refactor as a clean cut: migrate callers, tests, fixtures and docs in the same change, then delete the old path.
- No compatibility aliases, re-export-only wrappers, forwarding facades, fallback constructors or dynamic-import indirection kept to reduce migration effort.
- Retain compatibility only for a demonstrated external published contract, immutable persisted historical data, or a real provider difference. Such a path is versioned, one-way, read-only where possible, fails closed, owned, time-bounded and closed to new consumers.
- Temporary migration allowances are exact, owned, time-limited and unable to grow.

## 5. Semantic DRY

- Merge duplication when two implementations enforce the same invariant and must evolve together.
- Keep code separate when similar mechanics differ in authority, timing, error, durability or replay semantics.
- Do not collapse distinct digests, hashes, cache keys or artifact-specific validators into one generic abstraction.
- Cross-repo reuse goes into a versioned library only when the concept is genuinely shared; publish it with SemVer, a changelog and migration notes for majors.

## 6. Refactor safely

- Reproduce user-visible behaviour before changing it.
- Add characterisation or golden tests before moving safety-critical, numerical, durable or digest-visible logic.
- Preserve serialised schemas, canonical ordering, digests, error codes and messages, refusal order, clock boundaries and RNG draw order unless the task changes that contract.
- Keep refactors behaviour-preserving and separate from policy changes.
- Leave each touched area cleaner (Boy Scout Rule) without unrelated rewrites.

## 7. External calls and security

- Every external call has a finite timeout, bounded retries with jittered exponential backoff, and idempotency for retried writes.
- Retry transient failures (network, 429, 503, timeout); do not retry validation, auth or contract errors.
- Validate all untrusted input at the boundary (see the decoder rules in [typescript_type_discipline.md](typescript_type_discipline.md)).
- Never commit or log secrets or PII; use least privilege; pin and audit dependencies.

## 8. Numerical and data correctness

- For any changed numerical path, document units, domain, rounding, boundary and missing-data behaviour.
- Keep numeric refactors bit-identical unless the change is intended and tested.
- Keep distinct outcomes distinct: missing data, zero, estimated and observed values are not interchangeable.

## 9. Documentation and decisions

- Update docs with behaviour and contract changes; record architectural decisions as ADRs. See [doc_tree_template.md](doc_tree_template.md).

## Definition of done

- Responsibilities and ownership in the touched code are clearer than before.
- No new cycle, cross-capability private import, effect leak or compatibility shim.
- No new cast, `any`, non-null assertion or proof debt; ratchets lowered where debt was paid.
- Duplication consolidated behind its owner or deliberately kept with distinct semantics.
- Tests exercise public behaviour and the new seam; none were weakened.
- Lifecycle, failure and shutdown behaviour remain explicit and fail closed where required.
- Focused tests and the gates in [quality_gates_and_ratchets.md](quality_gates_and_ratchets.md) pass.
- Docs and architecture metadata reflect any changed public boundary.
