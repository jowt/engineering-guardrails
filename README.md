# Engineering guardrails

A standard for writing code that people can read and that agents (Claude, Codex) can follow, maintain and verify. Agents start at [AGENTS.md](AGENTS.md); it fits on one screen and links to the detail. People start here.

## What's in it

```text
AGENTS.md                  the whole standard in short; every section links to its detail
CLAUDE.md                  @AGENTS.md (Claude Code reads AGENTS.md through it)
guide/
  structure.md             what earns a unit, where code lives, what may depend on what
  readability.md           visual weight, names, comments
  correctness.md           types, outcomes, errors, boundaries, retries, concurrency
  testing.md               which tests, and how to keep them honest
  docs.md                  which docs to keep, decisions record, glossary, AGENTS.md files
workflow/
  making-a-change.md       the loop; when to step back; finding better abstractions
  rescuing-a-codebase.md   improving tangled code hotspot by hotspot
  review.md                the review walk and questions by kind of change
  running-agents.md        scoping, parallel lanes, independent review, workstation safety, honest reporting
  claude-and-codex.md      each model's strengths, distilled as instructions for the other
  tooling.md               gates, sensors and judgement; hooks; one check command
languages/                 typescript.md, java.md, scala.md, csharp.md: settings, tools, idioms
domains/
  services.md              backend services
  observability.md         OpenTelemetry standard for services
  unity.md                 Unity games in C#, with a worked example
reference/
  lessons.md               the rules that were tried and replaced, and why
  industry.md              what teams running agents at scale do, with sources
templates/                 AGENTS.md for a repository, decision record, health file, Claude hook settings
scripts/
  bootstrap-repo.sh        points repositories at these guardrails without overwriting anything
  hooks/                   after-edit and before-stop hooks for Claude Code and Codex
sonarqube/                 optional local SonarQube, as a sensor
```

## How it is meant to be read

- **Progressive disclosure.** `AGENTS.md` carries the rules. Each guide page opens with a contents list, so an agent can jump straight to the section a task needs. Pages link to each other instead of repeating each other.
- **Three tiers of rule.**
  - **Gates** are what tools enforce.
  - **Sensors** are measures that point at problems but never define them.
  - **Judgement** is everything about meaning.

  Numeric limits on size are sensors, never targets, because agents and people both "fix" a target by cutting code in the wrong places. See [workflow/tooling.md](workflow/tooling.md#sensors-not-targets).
- **The repository wins.** A repository's own `AGENTS.md` and docs override this guide for that repository.

## Using it in a repository

```bash
scripts/bootstrap-repo.sh [--hooks] [--sonar] <repo> [<repo>...]
scripts/bootstrap-repo.sh [--hooks] [--sonar] --siblings     # every git repository beside this one
```

The script:

- creates `AGENTS.md` and `CLAUDE.md`. If they already exist, it adds a short marked section instead, and refreshes that section on later runs;
- with `--hooks`, copies the hook scripts and creates `.claude/settings.json` if it is absent. Set the two commands in `scripts/hooks/check.env`, then add the Codex hooks shown in [tooling](workflow/tooling.md#hooks);
- with `--sonar`, copies the SonarQube properties template.

It never overwrites existing files. If agents run somewhere this repository isn't checked out next to the target, such as cloud agents, vendor a copy of `AGENTS.md` and the pages you need into the target repository.

**Then fill in the target's `AGENTS.md`:**

- the fast and full check commands;
- the best example to copy;
- what an agent can't learn by reading the code.

**Once per repository:**

- make the PR template name the definition of done ([making a change](workflow/making-a-change.md#4-prove-it-and-report));
- make branch protection require the same check CI runs.

**For a tangled codebase,** give the agent the brief in [rescuing a codebase](workflow/rescuing-a-codebase.md#brief-for-an-agent).

## SonarQube (optional)

A local SonarQube gives one dashboard for smells, duplication and security across repositories. Treat it as a sensor. If you use its quality gate, apply it to new code only. See [sonarqube/README.md](sonarqube/README.md).

```bash
./sonarqube/scripts/sonar-up.sh
./sonarqube/scripts/scan-repo.sh /path/to/repo repo-key
```

## Changing this guide

- **Keep `AGENTS.md` to about a screen.** New detail goes in a linked page.
- **One owner per rule.** State a rule in one page and link to it from the others. Replace superseded text; don't append to it.
- **Keep page names and headings stable:** other repositories and agent files link to them.
- **When agents repeat a mistake,** prefer a check with a fix-it message (`scripts/hooks/remediation.txt`, a lint rule, an architecture test) to another line of prose.
- **When you replace a rule,** record the old rule and the reason in [reference/lessons.md](reference/lessons.md), so it doesn't come back.
- **Write pages in the present tense,** standalone: no tickets, rounds or plan references.
