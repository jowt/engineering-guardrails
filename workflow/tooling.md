# Tooling

This page covers what to enforce with tools, what to measure, and what to leave to judgement, and how to wire it so agents get feedback while they work. Per-language tools are in [languages/](../languages/README.md).

## Contents

- [Gates, sensors and judgement](#gates-sensors-and-judgement)
- [Sensors, not targets](#sensors-not-targets)
- [Messages written for the fixer](#messages-written-for-the-fixer)
- [One check command](#one-check-command)
- [Ratchets](#ratchets)
- [Commit gating](#commit-gating)
- [Hooks](#hooks)
- [Cross-language tools](#cross-language-tools)
- [Review as a sensor](#review-as-a-sensor)

## Gates, sensors and judgement

Every rule sits in one of three tiers. Put each rule in the lowest tier that works.

| Tier | What belongs there | How it runs |
|---|---|---|
| **Gate** | Reproducible violations with a named consequence:<br>• formatting, compile and type errors, `any` and casts, floating promises<br>• failing tests and broken pins<br>• dependency cycles and forbidden imports<br>• production importing a test kit<br>• secrets | Fails the hook, the check and CI. No exceptions without a recorded reason. |
| **Sensor** | Measures that point at problems but don't define them:<br>• function and file length, complexity<br>• duplication, coverage, churn hotspots<br>• surviving mutants, unused exports | Reported, never failing. Read by a person or agent, who then judges. |
| **Judgement** | Everything about meaning:<br>• does a unit earn its place, are the names right<br>• is the visual weight right, is the comment needed<br>• is the test sufficient | Review, guided by [review](review.md) and the guides |

**Gate only what has one right answer.** Choose numeric gates with care. Content-free rules are fine: a maximum of four parameters, no nested ternaries. Numbers with operational meaning are fine too: a payload limit, or a deadline that must fit inside its caller's.

## Sensors, not targets

**When a measure becomes a target, it stops being a good measure** (Goodhart's law). Agents make this worse, because they optimise exactly what they are told.

- **Told "functions under 12 lines",** an agent cuts a readable 30-line function into three fragments called `processPart1` and `handleRest`. The metric improves and the code gets worse.
- **Told "85% coverage",** it writes tests that execute lines without asserting anything.
- **Told "no duplication",** it builds a shared helper with five flags to serve five callers that only looked alike.

**Do this instead:**

1. **Never give an agent a numeric target for size, complexity, coverage or duplication.** Give it the question the number was standing in for: "does this unit mix levels?", "would inlining it make callers harder to read?", "which branch is untested, and does it matter?"
2. **Use sensors to rank where to look.** A long, complex, frequently changed function is worth reading. Then apply the [structure](../guide/structure.md) tests to it.
3. **Require a reason for every split.** Each new unit must name the decision, lifecycle or hidden work it owns. "It was too long" is not a reason.
4. **Watch several measures together.** One number is easy to game. If complexity falls while file count and call depth rise, something was split badly.
5. **Keep sensor warnings as warnings.** Content Store's 40-line function lint is a warning, not an error, so it prompts a look but never forces a cut.

## Messages written for the fixer

A lint message says what is wrong. An agent also needs to know what good looks like, or it will apply the most literal fix. Wrap tools so their output carries guidance:

- [scripts/hooks/remediation.txt](../scripts/hooks/remediation.txt) maps rule names to guidance lines. For example, for `max-lines-per-function` it says: "A long function is a reason to look, not to split. Split only if it mixes levels or owns two decisions; otherwise add blank lines between steps."
- [scripts/hooks/after-edit.sh](../scripts/hooks/after-edit.sh) appends the matching guidance to the tool output it feeds back to the agent.
- **When you write a custom rule** (ast-grep, Semgrep, an analyser or ArchUnit), make its message the fix: "Import `Shift` from `shifts/` instead; `morning/` must not reach into `shifts/internal`."

**The rule of thumb from teams running agents at scale:** when the same mistake appears twice, turn it into a check with a helpful message, not another line in `AGENTS.md`. See [industry](../reference/industry.md).

## One check command

Every repository has one command that runs all the gates: `npm run check`, `./gradlew check`, an sbt alias such as `addCommandAlias("check", "scalafmtCheckAll; scalafixAll --check; test")`, `dotnet build && dotnet test`, or a script. A hook, an agent, CI and a person all run the same thing. Give it two speeds:

- **Fast** (seconds), on the changed files: format, lint and the related tests. It runs after each edit.
- **Full:** everything, including typechecking the whole project, all tests and dependency rules. It runs before reporting done, and in CI.

Write the commands in the repository's `AGENTS.md`, so no agent has to guess them.

## Ratchets

A ratchet lets existing debt stay while forbidding new debt, and makes the debt only ever shrink. Use one when a rule is right but the codebase doesn't meet it yet: typecheck errors, casts, analyser findings.

- **The ledger is committed,** keyed per file, with a count per kind of debt.
- **It can only go down.** The update command lowers counts to the current values and refuses to raise them.
- **A strict mode still reports all the remaining debt,** so a green ratchet isn't mistaken for a clean codebase.
- **Temporary allowances are exact** (file and count), owned and time-limited, and they can't grow.
- **A deleted or renamed file removes its ledger entry** in the same commit.
- **Parallel agents don't edit the ledger.** They discard their ledger changes; the lead merges their work in order, reruns the gates and lowers the ledger once.

## Commit gating

- **Chain every gate with `&&`,** for example `lint && typecheck && graph && git commit`. With `;` or a separate command, a commit can land after a failed gate.
- **Never bypass hooks** (`--no-verify`) to land work.
- **Rerun the gates after a rebase or cherry-pick.** A clean parent doesn't imply a clean result.

## Hooks

Hooks run checks automatically at points in an agent's work, so feedback arrives while the cause is fresh. Both Claude Code and Codex support them. **Keep hooks fast and deterministic.** Fix flaky tests before putting them behind a hook, or the agent will chase phantom bugs.

| Point | What to run | On failure |
|---|---|---|
| **After an edit** (`PostToolUse`) | The fast check on changed files | Feed the output back (exit 2 + stderr) so the agent fixes it now |
| **Before finishing** (`Stop`) | The full check | Block finishing, with the failure as the reason. Check `stop_hook_active` so a hook can't loop forever. |
| **Before a risky command** (`PreToolUse`) | A policy: no `git push`, no destructive commands, no edits to protected paths | Deny, with the reason |

The scripts in [scripts/hooks/](../scripts/hooks/) work for both agents:

- **`after-edit.sh`** finds changed files with git, not from either agent's event fields. It runs the fast check on those matching `FAST_FILES`. A failure blocks, with guidance. Warnings pass back as context without blocking.
- **`before-stop.sh`** runs the full check on the whole working state, including anything committed since the last pass. It skips a state that already passed. After three failed attempts it lets the agent stop, with instructions to report the failure.

**Claude Code:** add this to `.claude/settings.json` ([template](../templates/claude-settings.json)):

```json
{
  "hooks": {
    "PostToolUse": [{ "matcher": "Edit|Write|MultiEdit",
      "hooks": [{ "type": "command", "command": "\"$CLAUDE_PROJECT_DIR\"/scripts/hooks/after-edit.sh" }] }],
    "Stop": [{ "hooks": [{ "type": "command", "command": "\"$CLAUDE_PROJECT_DIR\"/scripts/hooks/before-stop.sh" }] }]
  }
}
```

**Codex:** add this to the project's `.codex/config.toml`, or to `~/.codex/config.toml`. Project config loads only for trusted projects, and each hook must be trusted once with `/hooks`.

```toml
[[hooks.PostToolUse]]
matcher = "^(apply_patch|Edit|Write)$"   # confirm your version's edit tool name in /hooks

[[hooks.PostToolUse.hooks]]
type = "command"
command = '"$(git rev-parse --show-toplevel)/scripts/hooks/after-edit.sh"'

[[hooks.Stop]]
[[hooks.Stop.hooks]]
type = "command"
command = '"$(git rev-parse --show-toplevel)/scripts/hooks/before-stop.sh"'
```

**Edits made through a shell command bypass any edit matcher,** in both agents. The Stop hook catches them, because it checks the whole working state.

**Copy the scripts into the target repository** (`scripts/hooks/`), so the repository owns them. Then set the two commands they call in `scripts/hooks/check.env`.

## Cross-language tools

These work across TypeScript, Java, Scala and C#:

| Tool | Tier | Use |
|---|---|---|
| **lizard** | Sensor | Function length, cyclomatic complexity and parameter count across languages. Ranks the hotspots. |
| **git churn** (`git log --name-only`), or code-maat or CodeScene | Sensor | Finds the hotspots where frequent change meets complexity |
| **jscpd** or **PMD CPD** | Sensor | Finds copy-paste. Treat duplicates as evidence to investigate. |
| **ast-grep** | Gate | Structural search rules with custom messages. Ideal for "never do X here, do Y" rules aimed at agents. |
| **Semgrep** | Gate | Security and pattern rules; many ready-made rulesets |
| **gitleaks** | Gate | Secrets in commits |
| **Lockfiles and a dependency audit:** `npm audit`, OWASP Dependency-Check, `dotnet list package --vulnerable`, Dependabot or Renovate | Gate | Pinned, reproducible dependency resolution, with known-vulnerable versions flagged |
| **pre-commit** or **lefthook** | Wiring | Runs the fast check on commit for people too |
| **Mutation testing** (Stryker, Stryker.NET, stryker4s, PIT) | Sensor | Do the tests notice a change? Run it on critical decision code. |
| **SonarQube** ([sonarqube/](../sonarqube/)) | Sensor | One dashboard for smells, duplication and security across repositories. Use it to explore. Its quality gate is optional and best applied to new code only. |

## Review as a sensor

An agent reviewer is an *inferential* sensor: slower, costlier and probabilistic, but the only kind that can judge meaning. Use it at the end of a change, not after every edit. Use a different model from the implementer where you can ([Claude and Codex](claude-and-codex.md)). Tell it to skip style the tools already enforce; a reviewer asked to find problems always finds something.
