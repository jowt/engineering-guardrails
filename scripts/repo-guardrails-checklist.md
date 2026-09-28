# Repo Guardrails Adoption Checklist

Apply to each repository that points at these guardrails.

## Foundation

- [ ] `ENGINEERING_STANDARDS.md` pointer present (`scripts/bootstrap-repo.sh`).
- [ ] `AGENTS.md` references the pointer and holds only repo-specific rules.
- [ ] PR template carries the definition of done.
- [ ] Branch protection with required checks.

## Types (TypeScript)

- [ ] Strict compiler flags from `docs/typescript_type_discipline.md`, for source and tests.
- [ ] Lint bans `any`, non-null assertions and type assertions (or ratchets them).
- [ ] Decoders at every ingress; no casts after `JSON.parse` or fetch.
- [ ] Per-file ledgers for casts, non-null assertions and proof debt, committed and ratcheting down.

## Architecture

- [ ] Import-graph check: no new cycles, no cross-capability private imports.
- [ ] One composition root per executable.

## Testing

- [ ] Unit tests deterministic and fast; integration tests cover real boundaries; smoke tests cover the critical path.
- [ ] Tests hermetic: no ignored local config or runtime artifacts; space-safe paths.
- [ ] No open handles after tests.

## Gates

- [ ] Commit gate chains lint, typecheck, discipline and graph checks with `&&`.
- [ ] Typecheck ratchet for any existing errors.
- [ ] SonarQube (or equivalent) quality gate on new code.

## Observability

- [ ] OTel SDK bootstrapped with resource attributes.
- [ ] Trace propagation verified across HTTP and async boundaries.
- [ ] Structured logs carry trace and span IDs.

## Documentation

- [ ] Docs tree per `docs/doc_tree_template.md`, scaled to the repo.
- [ ] ADR process active.
