# Agent instructions

<!-- guardrails:start -->
## Engineering standard

Follow the engineering guardrails at `{{GUARDRAILS}}/AGENTS.md`. Open its linked pages only when the task needs them.
Where this file and the guardrails disagree, this file wins for this repository.
<!-- guardrails:end -->

## Commands

- Fast check (changed files): `<command>`
- Full check (before reporting done; same as CI): `<command>`
- Run locally: `<command>`

## Where things are

- Code map: `docs/code-guide.md` (or one line per top-level folder here)
- The best example to copy for a new feature: `<path>`
- Glossary: `docs/glossary.md`; decisions: `docs/decisions.md`

## Constraints and gotchas

- <what an agent can't learn by reading the code: protected paths, external systems, things that look wrong but are deliberate>
