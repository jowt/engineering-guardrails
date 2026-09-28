# Assertion Burn-Down Playbook

How to drive casts, non-null assertions and proof debt to zero without rewriting behaviour. Upstream-first: fix the owner type once instead of patching every consumer.

## Method

1. **Measure.** Generate per-file ledgers for casts, `!`, and proof debt (predicates, `asserts`, raw `JSON.parse`, multi-state bags, lint/type suppressions). Commit the baseline.
2. **Cluster by missing guarantee, not by file.** Group sites by the fact they assume: "array is non-empty", "map covers key", "status implies field", "payload was validated". One guarantee usually explains dozens of sites.
3. **Find the owner.** Trace each guarantee to the type or producer that already knows it (the validator, parser, constructor or builder).
4. **Encode it there.** Change the owner type: `NonEmptyArray<T>`, a discriminated union, a required option, a mapped type, or a decoder that returns the constructed value.
5. **Let producers construct it.** Validators return the proven shape; builders emit the variant. The compiler then flags consumers whose assertions are now redundant.
6. **Delete downstream assertions.** Remove the `!` or cast; where a real residual invariant remains (parallel arrays, key coverage), use a checked kernel read that names it.
7. **Characterise before moving.** For numeric, digest-visible or durable logic, add golden or characterisation tests first; keep refusal order, error messages and numeric output identical.
8. **Ratchet.** Run focused tests, then the discipline and graph checks, then `--update` to lower the ledgers. Commit. Ledgers never go up.

## Heuristics

- A `!` after `find`, `get` or `[i]` usually means the collection's type is too weak, not the call site.
- A cast after `JSON.parse` or a fetch means a decoder is missing at ingress.
- A cast to `Record<K, V>` after `fromEntries` means a record literal or mapped type is missing.
- Repeated `if (x.status === "done") use(x.result!)` means a multi-state bag; convert it to a union.
- If removing one assertion needs a new assertion elsewhere, stop: the guarantee's owner is further upstream.
- Do not introduce `unknown`, `as never`, or a broader generic to make an error disappear. That moves debt, it does not pay it.

## Parallel lanes

Split the work by owner type or directory with non-overlapping file ownership, one worktree per lane. Lanes discard their ledger edits before committing so the lead can cherry-pick in order and re-ratchet once. See [agentic_delivery.md](agentic_delivery.md).

## Done

The file's ledger entries are zero, strict mode reports nothing for it, focused and broad tests pass with unchanged assertions, and no new kernel duplicates an existing one.
