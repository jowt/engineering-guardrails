# Testing Standards

Tests prove public behaviour. They are held to the same type and quality bar as production code.

## Levels

- **Unit:** deterministic, fast, one behaviour each; assert outcomes and error semantics, not call counts.
- **Integration:** real boundaries (database, queue, HTTP, filesystem) with realistic data; verify serialisation, schema compatibility, idempotency, retry and timeout behaviour.
- **Smoke:** short critical-path checks after deploy or start-up.

## Rules

- **Never weaken a test to go green.** Loosened assertions hide the regression the test exists to catch.
- **Strict types in tests.** No casts, `any` or `!` in fixtures; build fixtures with the same constructors production uses.
- **Independent oracles.** Use hand-calculated examples, exact arithmetic, invariant or metamorphic properties; do not copy the implementation into the expectation.
- **Characterise before refactoring.** Golden tests pin numeric output, digests, ordering and error messages before code moves.
- **Source-text pins keep their intent.** If a test pins source text or structure, update it to the same intent; never delete or broaden it to pass.
- **Mock only true externals.** Over-mocked internals test the mocks.
- **Clean up.** No open handles, timers, sockets or temp files after the run; no order dependence; isolate data per test.

## Hermetic tests

Rationale: a test that depends on the author's machine passes locally and lies everywhere else.

- Do not read git-ignored local config, secrets, runtime state or generated artifacts.
- Create temporary data under the OS temp directory and remove it.
- Build paths with `fileURLToPath` and `path.resolve`, never `new URL(...).pathname`, which percent-encodes spaces.

```ts
// Bad: breaks when the checkout path contains a space
const fixture = new URL("./fixtures/a.json", import.meta.url).pathname;

// Good
const fixture = fileURLToPath(new URL("./fixtures/a.json", import.meta.url));
```

- Checks against retained or external artifacts are explicit opt-in (an environment flag), and skip with a stated reason when not enabled.

## Coverage

Coverage is a signal, not a goal. Defaults: lines 85%+, branches 75%+, higher for critical modules. Never add low-value tests to move a number.
