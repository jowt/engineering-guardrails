# Docs, decisions and the glossary

Docs exist so a newcomer, human or agent, can find their way and understand why things are the way they are. Keep few of them and keep them true.

## Contents

- [Which docs to keep](#which-docs-to-keep)
- [Docs read standalone](#docs-read-standalone)
- [Decisions record](#decisions-record)
- [Glossary](#glossary)
- [Checked docs](#checked-docs)
- [Agent instruction files](#agent-instruction-files)

## Which docs to keep

| Doc | Holds | Reader |
|---|---|---|
| `README.md` | What this is, how to run and check it, and links to everything below | Everyone, first |
| `AGENTS.md` (plus `CLAUDE.md` → `@AGENTS.md`) | Commands, local conventions, constraints, and the best example to copy. Keep it short; see below. | Agents |
| `docs/code-guide.md` | A map of the code: the programs, where each starts, and walks that follow one real trigger to its effect | Anyone changing code |
| `docs/architecture.md` | The parts, their guarantees, the invariants, and "behaviours worth knowing" | Designers, reviewers |
| `docs/decisions.md` | Why things are the way they are (below) | Anyone about to change a rule |
| `docs/glossary.md` | One definition per word (below) | Everyone |
| `docs/operations/` | Runbooks, levers, deployment and rollback | On-call |

Add more only when a reader needs it. A small library needs a README and nothing else.

**Update the doc that the change affects, in the same change:**

| What changed | Doc to update |
|---|---|
| An API or message contract | The contract itself, and the generated index |
| Persistence, protocol, ownership or a boundary | Architecture, and a decision record |
| Alerts or SLOs | Observability docs and runbooks |
| Deployment behaviour | Operations. If a decision changes deployment, its record names the rollout and rollback. |

**Prefer maps to prose.** A table of programs, a walk through one request, or a generated route index helps a reader more than paragraphs of description.

## Docs read standalone

- **Write in the present tense,** describing the system as it is.
- **No process references:** no tickets, phases, review rounds, plan steps, or numbered decision ids in code or docs. They mean nothing to a newcomer and they rot.
- **Reasons go in the decisions record.** History goes in git.
- **Verify every claim against the code** before writing it down. A confident wrong doc costs more than a missing one.

## Decisions record

One file, `docs/decisions.md`, edited in place so it always states the current decision. A superseded decision is rewritten, not appended to. Git keeps the old version.

Each record has this shape (template: [templates/decision-record.md](../templates/decision-record.md)):

```markdown
### Pure decisions are kept apart from I/O

**Decision.** Each use case's rules live in a pure function; the I/O shell gathers inputs and carries out the answer.
**Why.** The rules can be read in one place and tested exhaustively; the shell is too thin to hide a bug.
**Instead of.** Decisions interleaved with reads and writes in the use-case method.
**Revisit when.** A decision needs data it can only get mid-way through its own I/O.
**Where.** `accept/plan.ts`, `cycle/advance.ts`; enforced by the pure-file dependency rule.
```

- **The heading is the identifier.** Code cites it as `See docs/decisions.md, "<heading>"`.
- **"Where" names the code or test that enforces the decision.**
- **Group the records by status:** decided and built; decided, not built; proposed; open; and deliberately not built.
- **If you don't know the reason for a decision, flag it for the owner.** Don't invent one.

The numbered-ADR format (Context, Decision, Alternatives, Consequences) is fine if a team already uses it. Keep the same rules: present tense, a named enforcer, and no orphaned history.

## Glossary

- **One entry per coined or overloaded word:** a plain definition, then the identifiers that carry it and the package that owns it.
- **Where a word means different things in different services,** say so per service, or rename until it doesn't.
- **Keep a "not renamed" table per boundary.** List each wire, saved or log name that keeps an older word, with what it means in today's terms. For example, "the `item` field on the wire is a *view*."
- **Don't set a size target.** Rows that keep compatibility are worth keeping.

## Checked docs

A doc that can drift should be checked by a test where it's cheap:

- **Generate route and command indexes** from the contracts.
- **Check that every program on the map exists,** with its named entry point and tests.
- **Check that the files and symbols named in walks exist.**
- **Use a "standalone docs" test** that rejects ticket ids and process references.

**These checks verify links and names, not meaning.** A reviewer still reads the walk. Don't write a number in prose that a table beside it already shows; it will drift.

## Agent instruction files

The industry lesson: an instruction file works as a **map, not a manual** ([industry](../reference/industry.md)).

- **Keep `AGENTS.md` around 100 lines.** Include only what an agent can't find by reading the code: the commands, constraints and gotchas, and where to look.
- **Point to deeper docs** rather than inlining them. Path-scoped rules for one area go beside that area.
- **If you keep adding emphasis to a line and the agent still misses it,** move the rule into a check: a lint rule, a test or a hook. See [Tooling](../workflow/tooling.md).
- **Give `CLAUDE.md` one line, `@AGENTS.md`,** so both agents read one file.
- **Prune it.** Stale instructions are worse than none.
