# Engineering Guardrails

Shared engineering standards that other repositories point at. Rules are short, carry a one-line rationale, and show an example where it helps. Project-specific rules stay in each repository's `AGENTS.md`.

## Start here

- [`models.txt`](models.txt): one-page digest of the non-negotiables for humans and AI agents.

## Guides

| Guide | Owns |
| --- | --- |
| [Engineering doctrine](docs/coding_guidelines_master.md) | Boundaries, one-way dependencies, deep modules, no refactor scar tissue, semantic DRY, safe refactoring, definition of done. |
| [TypeScript type discipline](docs/typescript_type_discipline.md) | Construct-don't-assert rules, compiler and lint baseline, kernel vocabulary. |
| [Assertion burn-down playbook](docs/assertion_burndown_playbook.md) | Upstream-first method for removing casts, non-null assertions and proof debt. |
| [Quality gates and ratchets](docs/quality_gates_and_ratchets.md) | Required gates, debt ledgers, commit gating, running gates on constrained hosts. |
| [Testing standards](docs/testing_standards.md) | Test levels, never-weaken rule, hermetic tests, coverage. |
| [Agentic delivery](docs/agentic_delivery.md) | Scoping, parallel lanes, review, workstation safety, honest reporting. |
| [Observability playbook](docs/observability_otel_playbook.md) | OpenTelemetry traces, metrics and logs; telemetry isolation. |
| [Docs tree template](docs/doc_tree_template.md) | Per-repo docs layout and ADRs. |

## Adopting in a repository

```bash
./scripts/bootstrap-repo.sh ~/repos/my-service      # one repository
./scripts/bootstrap-all-repos.sh                    # every git repo beside this one
```

`bootstrap-repo.sh` regenerates `ENGINEERING_STANDARDS.md` (a pointer owned by this repo) and creates `AGENTS.md`, `CLAUDE.md` and `sonar-project.properties` from [`templates/`](templates/) only when they are absent. Existing agent instructions are never overwritten; make them reference `ENGINEERING_STANDARDS.md` instead of copying rules.

Then work through [`scripts/repo-guardrails-checklist.md`](scripts/repo-guardrails-checklist.md).

## Local SonarQube

```bash
./sonarqube/scripts/sonar-up.sh
export SONAR_TOKEN=<token from My Account → Security>
./sonarqube/scripts/scan-repo.sh ~/repos/my-service my-service
```

Details in [`sonarqube/README.md`](sonarqube/README.md).

## Maintaining this repository

- Treat it like production code: review changes, keep one owner per rule, and delete superseded text rather than appending.
- Keep it project-neutral. Language-specific rules go in their own guide.
- Keep the file names above stable: other repositories link to them.
