# Quality Gates and Ratchets

Gates stop regressions; ratchets make existing debt monotonically smaller.

## Required gates

| Gate | Rule |
| --- | --- |
| Format and lint | One formatter and one lint config per language. |
| Typecheck | Strict config for source and tests. Existing errors live in a typecheck ratchet that only shrinks. |
| Type-discipline ledgers | Per-file counts of casts, non-null assertions and proof debt (predicate/`asserts` claims, raw `JSON.parse`, multi-state bags, suppressions). |
| Import graph | No new cycles, no cross-capability private imports, no reverse-direction imports. |
| Tests | Focused tests for the changed seam, then the broader suite in proportion to risk. |
| Static analysis | SonarQube (or equivalent) gate on new-code issues, security hotspots and duplication. |

## Ratchet contract

- Ledgers are committed, keyed per file, and can only go down.
- `--update` lowers recorded counts to the current values; it refuses to raise them.
- A strict mode keeps reporting all remaining debt until it is zero, so a green ratchet is never mistaken for a clean codebase.
- Temporary allowances are exact (file and count), owned, time-limited and cannot grow.
- A deleted or renamed file removes its ledger entry in the same commit.

## Commit gating

- Chain every pre-commit gate with `&&`: `lint && typecheck && discipline && graph && git commit`. A `;` or a separate command lets a commit land after a failed gate.
- Never bypass hooks (`--no-verify`) to land work.
- Re-run the gates after a rebase or cherry-pick; a clean parent does not imply a clean result.

## Running gates on a constrained host

- Run focused checks during development; save repository-wide gates for coherent integration points.
- Run at most one heavy gate (full build, lint, test suite, scanner) at a time. Serialise parallel agents with a shared lock (for example an atomic `mkdir` lock directory released on exit).
- Run full test suites with a single worker when memory is tight.
- Check memory pressure before a heavy gate and defer it if the host is already pressured.
- A process that exceeds its declared time or memory budget is a failure to investigate, not background noise.
- Stop only processes you started, by exact PID. Never `pkill` or `killall` by pattern.

## Local SonarQube

See [../sonarqube/README.md](../sonarqube/README.md). Block on new critical or security issues, duplication increases in new code, and maintainability regressions. Duplication findings are resolved semantically (see the DRY rules in [coding_guidelines_master.md](coding_guidelines_master.md)), not by merging code with different semantics.
