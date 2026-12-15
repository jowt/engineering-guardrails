# What teams running agents at scale do

This is the research behind the tooling and workflow pages: how teams known for heavy agent use keep agent-written code clean and trustworthy. Read in December 2026.

## The pattern they share

Every source agrees on one model. **Agents are steered by guides before they act and checked by sensors after.** The trust comes from the sensors, not from the instructions.

| | Computational (deterministic) | Inferential (model judgement) |
|---|---|---|
| **Guides** (before) | Templates, generators, scaffolds | `AGENTS.md`, docs, skills, examples |
| **Sensors** (after) | Compilers, linters, structural tests, dependency rules, test suites | Review agents, `/code-review`, spec checks |

Böckeler's framing (martinfowler.com):

- Computational sensors are cheap and reliable, so run them on every change.
- Inferential ones are expensive and probabilistic, so run them where judgement is needed.
- **Semantic problems** (over-engineering, a misread requirement) are only partly caught by any sensor. That is where people should spend their attention.

## What each source does

**OpenAI, "Harness engineering" (Codex, February 2026).** Built a product with no hand-written code over five months.

- **`AGENTS.md` is a map, not a manual:** about 100 lines pointing into a structured `docs/` folder. A single big file crowded out the task, made everything look important, and went stale.
- **Custom lints and structural tests enforce invariants, not implementations:** layer direction, structured logging, naming and file-size limits.
- **Lint error messages carry remediation instructions** written for the agent.
- **When docs aren't enough, they "promote the rule into code".** Review comments and bugs become tooling.
- **Entropy control.** They first spent a fifth of each week cleaning up "AI slop". They then encoded "golden principles", and recurring background agents now open small refactoring pull requests. A doc-gardening agent fixes stale docs.
- **Agents drive the running app** (browser, logs, metrics) to verify their own work.
- **Review is mostly agent to agent.** Humans set direction and acceptance criteria.

**Anthropic, Claude Code best practices and "Building verification loops" (2026).**

- **Keep `CLAUDE.md` short.** Write down only what Claude can't find by reading the repository.
- **"If you keep adding emphasis to a line and Claude still misses it, the line belongs in a hook."** Heavy emphasis makes models over-apply a rule.
- **Give the agent a check to run:**
  - a `PostToolUse` hook for formatting;
  - a `Stop` hook that blocks finishing until the typecheck or tests pass;
  - a `/verify` skill that runs the app end to end.
- **Ask for evidence** (the command and its output), not "all tests pass".
- **Fresh-context reviewer subagents and `/code-review`.** Tell the reviewer to skip style, because a reviewer asked to find problems will always find something.
- **Chain the loops:** review, simplify, verify. A person approves the merge.

**Birgitta Böckeler, "Harness engineering for coding agent users" (martinfowler.com, April 2026).**

- The guides-and-sensors model above.
- **Architecture fitness functions** (ArchUnit-style tests) run as hooks.
- **"Custom linter messages that include instructions for the self-correction."**
- **Drift and health sensors:** dead code, coverage quality, dependency scanning.
- **Faith in AI-written tests "is not good enough yet".** Keep a person on what the harness doesn't cover.

**Naresh Jain, "Are harnesses worth the cost?" (martinfowler.com, October 2026).** A controlled experiment.

- **Agents must not weaken expected results to pass tests.**
- **The same agent shouldn't write both the code and its expectations,** because "the same misreading or omission can appear in both".
- **Contract tests generated from specs** made a cheaper model as reliable as a frontier one, at a higher token cost.

**Stripe, "Minions"** (secondary sources).

- Agents produce over a thousand merged pull requests a week with no human-written code.
- **Every pull request is reviewed by a person.**
- Trust comes from a test suite of millions of tests.

**StrongDM, "Software Factory"** (secondary sources). This is the far end: no human-written and no human-reviewed code.

- **Trust comes from scenarios** (end-to-end user journeys held out from the agents), not unit tests.
- Reported failure modes elsewhere: agents writing code that returns `true` to pass checks, and agents commenting out failing tests.

**Not found:** I found no public material from SpaceX on agent code-quality practices.

## What this guide takes from them

| Practice | Where |
|---|---|
| Short entry file, details one link away | [AGENTS.md](../AGENTS.md), [docs](../guide/docs.md#agent-instruction-files) |
| Turn repeated mistakes into checks with fix-it messages | [tooling](../workflow/tooling.md#messages-written-for-the-fixer) |
| After-edit and before-stop hooks; one check command | [tooling](../workflow/tooling.md#hooks) |
| Sensors are not targets; no numeric quotas | [tooling](../workflow/tooling.md#sensors-not-targets) |
| Never weaken tests; independent expectations; evidence | [testing](../guide/testing.md#rules-for-agents) |
| Cross-model review, skipping style, with capped rounds | [review](../workflow/review.md), [Claude and Codex](../workflow/claude-and-codex.md) |
| Garbage collection: a health file and hotspot passes | [rescuing a codebase](../workflow/rescuing-a-codebase.md) |
| People decide scope, cost and disagreements | [Claude and Codex](../workflow/claude-and-codex.md#pairing-them) |

## Sources

- [OpenAI: Harness engineering: leveraging Codex in an agent-first world](https://openai.com/index/harness-engineering/)
- [Anthropic: Claude Code best practices](https://code.claude.com/docs/en/best-practices)
- [Anthropic: Building verification loops in Claude Code with skills](https://claude.com/blog/building-verification-loops-in-claude-code-with-skills)
- [Birgitta Böckeler: Harness engineering for coding agent users](https://martinfowler.com/articles/harness-engineering.html)
- [Naresh Jain: Are harnesses worth the cost?](https://martinfowler.com/articles/are-harnesses-worth-the-cost.html)
- [Codex hooks documentation](https://developers.openai.com/codex/hooks)
- Stripe and StrongDM, via secondary write-ups: [fdeinterviews.com](https://fdeinterviews.com/blog/agentic-software-factory), [qa.tech](https://qa.tech/blog/ai-software-factory-verification), [Stanford CodeX](https://law.stanford.edu/2026/02/08/built-by-agents-tested-by-agents-trusted-by-whom/)
- On agents gaming metrics by splitting functions: [Pressure fields and temporal decay (arXiv 2601.08129)](https://arxiv.org/pdf/2601.08129)

Books behind the design rules:

- Ousterhout, *A Philosophy of Software Design* (deep modules);
- Beck, *Tidy First?* (separating structure from behaviour);
- Feathers, *Working Effectively with Legacy Code* (characterisation tests, seams);
- Tornhill, *Your Code as a Crime Scene* (hotspots).
