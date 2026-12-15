# Repo Guardrails Adoption Checklist

Apply this checklist to each repository under `~/repos`.

## Foundation

- [ ] Add pointer file to central standards repository.
- [ ] Add PR template with guardrail checklist.
- [ ] Enforce branch protection + required checks.

## Module Design

- [ ] Entrypoints are thin and read as one level of steps; detail lives deeper (deep modules, layered depth).
- [ ] No pass-through layers: each layer changes the vocabulary.
- [ ] Imports form an acyclic tree: no cycles, no sibling-internals imports (enforce with a dependency linter, e.g. dependency-cruiser or eslint-plugin-boundaries).
- [ ] Shared code lives at the lowest common ancestor of its users and never imports them.
- [ ] Hidden behaviour (caching, retries, failure memoisation, consistency) is documented at the interface.
- [ ] Folder layout follows the module tree: depth follows the call tree, and each folder names its one secret in its `index.ts`.
- [ ] No flat middles: about seven or fewer direct entries per folder, at every level.
- [ ] Domain concepts stay with their owner; consumers reach them through declared, acyclic edges. Only owner-neutral code goes to `shared/`.
- [ ] Adapters live inside the module that owns their port, in technology-named subfolders. The composition root builds only process-scoped clients.
- [ ] Dependency rules are generated per directory and run in CI.
- [ ] Stateful, lifecycle or dependency-passing modules are classes; pure decision modules are functions. No deps-first free functions or forwarding tables.

## Readability

- [ ] Function steps are separated by blank lines (gather, act, react).
- [ ] Lint enforces `max-len` (about 140), `max-params` (4) and `max-lines-per-function` (40).
- [ ] No nested ternaries; recurring object types are named.
- [ ] File and folder names say what they define; no pattern jargon (`port`, `adapter`, `utils`, `helpers`, `manager`) and no stutter.
- [ ] One word per concept across the system, with a glossary for coined domain terms.
- [ ] Names say what the thing is in the domain (what a reader of this product would call it), match the wider codebase's existing words, and avoid words a technology or upstream provider already uses for something else.
- [ ] Booleans read as positive questions (`is`/`has`/`can`/`should`); numeric names carry units.
- [ ] Wire and persisted names change only through a versioned migration.

## Type Safety

- [ ] Enable strict TypeScript compiler options.
- [ ] Ban `any` in lint rules.
- [ ] Add runtime schema validation at trust boundaries.
- [ ] Return `undefined` or typed nullable/result values for absence instead of sentinel strings such as `''`.

## Observability

- [ ] OTel SDK bootstrapped.
- [ ] Trace propagation verified across boundaries.
- [ ] Structured logging with trace/span IDs.
- [ ] Core RED metrics emitted and monitored.

## Shared Libraries

- [ ] Consolidate logging/retry/client/schema utilities.
- [ ] Remove duplicated implementations.
- [ ] Set SemVer/version policy for shared packages.

## Testing

- [ ] Unit tests are deterministic and fast.
- [ ] Integration tests cover critical boundaries.
- [ ] Smoke tests cover critical user path.
- [ ] No open handles after tests.

## Quality Gates

- [ ] Lint, typecheck, tests in CI.
- [ ] Coverage thresholds enforced.
- [ ] SonarQube quality gate enforced.

## Documentation

- [ ] Adopt docs tree template.
- [ ] ADR process active.
- [ ] Runbooks present for key incidents.
