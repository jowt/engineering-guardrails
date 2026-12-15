# Comprehensive Coding Standards and Guardrails

## Purpose

This document defines standards for building and operating large, complex, AI-assisted software systems with high reliability, maintainability, and safety.

It is intended to be referenced by every repository in `~/repos`.

---

## 1) Architecture and Decoupling Standards

### 1.1 Design for explicit boundaries

Use clear layers:

- `domain` (pure business logic)
- `application/service` (orchestration/use cases)
- `integration/infrastructure` (DB, queues, APIs)
- `interface/handler` (HTTP/webhook/CLI entrypoints)

**Rule:** domain logic must not import infrastructure concerns.

### 1.2 Dependency inversion

- Depend on interfaces/ports, not concrete adapters.
- Compose implementations at startup (`container`, factory, DI setup).

### 1.3 Anti-patterns to avoid

- “God services” with mixed concerns.
- Shared mutable global state.
- Hidden side effects in utility functions.

### 1.4 Good example

- `TaskService` depends on `TaskRepository` interface.
- `PostgresTaskRepository` implements interface.
- Unit tests use in-memory stub repository.

### 1.5 Deep modules, layered depth

A module's **interface** is everything a caller must know to use it: signature, parameters, errors, side effects, and observable behaviour such as caching or consistency. Its **implementation** is everything it does for them. Prefer **deep** modules: a small interface in front of substantial functionality. Avoid **shallow** modules whose interface is nearly as complex as what they do.

Apply this recursively. Code should get deeper from the edges inward:

- The entrypoint (route, handler, CLI command) is small and reads clearly.
- It calls a service or use case that reads as a short sequence of steps: "do A, do B, then do and return C".
- Each step is itself a deep module that can be opened one folder deeper, where the same pattern repeats.
- At every level, a reader can understand the unit without opening the level below. They stop at whatever depth answers their question.

**Shape:**

```text
api/
  router.ts                 -> one endpoint; calls resolveArticle()
  resolveArticle/
    index.ts                -> fetchSource(); extract(); publish()
    fetchSource/
      index.ts              -> small exported surface
      retry.ts              -> private detail
    extract/
    publish/
    shared/                 -> used only by fetchSource and extract, so it lives here
```

**Rules:**

1. **Single level of abstraction per unit.** A function either coordinates steps or does detailed work, not both. Do not mix "do A, B, C" with string parsing or SDK calls in the same body.
2. **Each layer must change the vocabulary.** For example, HTTP becomes domain operations, which become storage or client calls. A layer that only forwards calls in the same terms (a pass-through) is shallow. Merge it into its neighbour.
3. **Dependencies form a tree, not a web.** Imports go down into a module's own children or up to a shared ancestor's `shared/` area. Never import a sibling branch's internals. No cycles (see 8.3).
4. **Place shared code at the lowest common ancestor of its users.** Put it as close as possible to where it is used, and no closer. Promote it upward only when a new user outside that subtree appears. Across services, the common ancestor is a shared package (see 3.1–3.2).
5. **Shared code is a leaf in the dependency graph.** It sits higher in the folder tree but lower in the dependency graph. It must never import the modules that use it.
6. **Split by knowledge, not by time order.** If `fetch`, `parse`, and `write` all need to know the same format, splitting by step leaks that format into every branch. Give each design decision (format, protocol, key scheme, status rule) exactly one owner.
7. **Absorb complexity rather than export it.** Prefer sensible defaults to configuration, and define errors out of existence where safe (for example, deleting a missing key succeeds). Each exception or option a caller must handle is part of the interface.
8. **Hide mechanism, not behaviour.** Caching, retries, failure memoisation, ordering, and eventual consistency are part of the contract even when their implementation is hidden. Document them at the interface, and make their effects visible in errors and telemetry.

**Bad:**

```ts
// Route mixes orchestration, parsing, retry logic and storage details.
router.post('/articles/:id', async (req, res) => {
  const raw = await fetchWithRetry(`${CMS_URL}/a/${req.params.id}`, { retries: 3 });
  const html = raw.body.replace(/<script[\s\S]*?<\/script>/g, '');
  const title = html.match(/<h1>(.*?)<\/h1>/)?.[1] ?? '';
  await dynamo.send(new PutCommand({ TableName: 'articles', Item: { id: req.params.id, title, html } }));
  res.json({ id: req.params.id, title });
});
```

**Good:**

```ts
// router.ts: one level, HTTP vocabulary only.
router.post('/articles/:id', async (req, res) => {
  const article = await resolveArticle(ArticleId.parse(req.params.id));
  res.json(toArticleResponse(article));
});

// resolveArticle/index.ts: one level, domain steps only.
export const resolveArticle = async (id: ArticleId): Promise<Article> => {
  const source = await fetchSource(id);
  const article = extract(source);
  return publish(article);
};
```

**Checks:**

- Could a caller use this module correctly from its signature and a two-line doc comment?
- If this module were inlined into its callers, would they become noticeably more complex? If not, it is shallow.
- Does any piece of knowledge appear in more than one branch? If so, it has no single owner.
- Does any import cross between sibling branches or form a cycle?
- What hidden behaviour will a caller eventually be surprised by, and is it documented?

**Trade-offs to watch:**

- Deep is not the same as large. A big module with a wide interface is just big.
- Do not add a layer that hides nothing. Every extra file and folder must buy a real abstraction.
- Deep interfaces are bets on callers' needs. While a domain is still unclear, prefer small explicit pieces that are cheap to rearrange.
- Behaviour hidden behind one entrypoint is harder to debug. Keep the internal parts deep and individually testable, rather than one large function.

### 1.6 Folder layout is part of the design

The folder tree is how a reader sees the module tree. Treat it as part of the deep-module design from the first line, not as tidy-up for later. Otherwise the interfaces end up deep while the folders stay flat, and the codebase still reads as flat.

**Rules:**

1. **Reshape, then extend.** Never add a feature to a module that is still flat. Give it its layout first, then add to it.
2. **Depth follows the call tree.** A folder's `index.ts` reads as a short story in that folder's vocabulary. Its steps are child folders, and their mechanisms sit a level further down. Expect two to four levels where knowledge nests, and fewer where it doesn't.
3. **No flat middles.** Check flatness at every level, not just the top. Keep about **seven or fewer direct entries** (files plus child folders) per folder, all at one level of abstraction. A folder with more must show that none of its entries share a sub-secret, or be split.
4. **Each folder hides one secret** and names it in one line at the top of its `index.ts`, for example "the artifact key grammar" or "the acquire race loop". A folder that hides nothing is folded into its parent.
5. **Ownership stays with the owner.** Shared *owner-neutral* code goes to the lowest common ancestor's `shared/`, which is a leaf. A *domain concept* stays with the module that owns it, even when a second module uses it (grants stay in `access/`, even when search also needs them). The consumer reaches it through the owner's `index.ts`, by an **explicitly declared, acyclic** edge.
6. **Allowed imports**, so the tree is enforceable:
   - files in the same folder;
   - immediate children's `index.ts`;
   - any ancestor's `shared/`;
   - contracts, clients and packages;
   - declared consumer-to-owner edges.
7. **Infrastructure lives with what it serves.** An adapter goes inside the module that owns its port, in a technology-named subfolder (`items/dynamo/`, `artifacts/s3/`), not in one global `adapters/` folder.
8. **The composition root builds only process-scoped clients and wires the programs.** Modules assemble their own internals, and resources with their own lifecycle (connection pools, worker threads) stay with their owner.
9. **No barrels.** An `index.ts` exports only that module's own surface. Published package entrypoints are preserved.

**Enforce it in CI.** Generate dependency-cruiser rules per owning directory (`from.path` for its files, `to.pathNot` for the allowed edges in rule 6). Keep `tsPreCompilationDeps` on. Check `shared/` folders and pure modules against an allowlist. Constructors and leaked public types that import rules can't see are left to review.

**Example: a deep path reads as a sentence of nested vocabulary.**

```text
sources/accept/replan/ordering.ts
```

That reads: metadata sources → the accept use case → re-planning after a lost write guard → the ordering-evidence rule.

### 1.7 Classes or functions

- **Use a class** when a module holds state, has a lifecycle, or passes the same dependencies to every step.
  - The constructor takes one named, typed dependencies object.
  - Public methods are the module's operations, and private `#` methods are its steps.
  - A parent wires its children by constructing them. Prefer composition to inheritance.
- **Use functions** when a module turns input into output: policy, plans, key grammars, mappings, schemas. A class there only adds ceremony.

**Smells that mean a class is missing:**
- free functions that all take `deps`, `engine` or `ctx` first;
- hand-written method tables that forward each call;
- closures holding timers, maps or flags;
- factories returning object literals for components with dependencies.

**Don't:**
- prefix interfaces with `I`;
- wrap every call in try/catch only to rethrow;
- grow god classes (over about 200 lines usually means a sub-module is hiding inside);
- read `process.env` in constructors.

**Keep** discriminated-union results instead of throwing for expected outcomes.

---

## 2) Strict Typing and API Contracts

### 2.1 No `any`

- `any` is prohibited in production code.
- Use `unknown` + explicit narrowing when needed.

### 2.2 Strict compiler settings

For TypeScript:

- `"strict": true`
- `"noUncheckedIndexedAccess": true`
- `"exactOptionalPropertyTypes": true`
- `"noImplicitOverride": true`

### 2.3 Represent absence in the type system

Do not use sentinel strings, empty arrays, zero values, or placeholder objects to mean "not available" unless that value is valid domain data.

For optional scalar outputs, return `undefined` or a typed nullable/result shape instead of returning `''` and requiring downstream filtering.

**Bad:**

```ts
const getLabel = (item?: Item): string => {
  if (!item) {
    return '';
  }

  return item.label ?? '';
};
```

**Good:**

```ts
const getLabel = (item?: Item): string | undefined => {
  return item?.label;
};
```

When callers need display text, convert absence at the UI boundary:

```ts
const label = getLabel(item) ?? 'Unknown';
```

**Rule:** if callers must filter out empty strings or other sentinel values before using a result, the producing function's return type is probably wrong.

### 2.4 Typed APIs at compile-time + runtime

- Define schema once (e.g., Zod/JSON Schema/OpenAPI).
- Generate or derive types from schema.
- Validate at trust boundaries.

### 2.5 Bad vs good

**Bad:**
- Accept `req.body` as implicit shape.
- Cast with `as SomeType` without validation.

**Good:**
- Parse/validate payload with schema.
- Use resulting inferred type through service layer.

---

## 3) DRY, Shared Libraries, and Drift Prevention

### 3.1 Shared concerns must be centralized

Create shared libraries for:

- logging
- OTel setup and helpers
- retry/backoff/circuit breaker policies
- standard HTTP client wrappers
- schema definitions and contract helpers
- common domain error types

### 3.2 Refactor trigger

If logic appears in 2+ services and is expected to evolve, move it to shared package immediately.

### 3.3 Drift prevention controls

- Single-source schema packages.
- Golden integration tests for shared clients.
- Deprecation policy and migration guide for shared APIs.

---

## 4) Versioning and Change Management (SemVer)

### 4.1 When to SemVer

Use SemVer for any package that is:

- consumed by multiple repositories,
- released independently,
- not tightly coupled to a single deploy unit.

### 4.2 SemVer rules

- MAJOR: breaking API/behavior change
- MINOR: backward-compatible feature
- PATCH: backward-compatible bugfix

### 4.3 Release hygiene

- changelog required
- migration notes required for MAJOR
- automated compatibility checks in CI when possible

---

## 5) Observability (Hardened OTel Standard)

### 5.1 Baseline

All services must emit:

- traces (distributed)
- metrics (SLIs/SLO monitoring)
- structured logs with trace correlation

### 5.2 Required log fields

At minimum:

- `timestamp`
- `level`
- `message`
- `service.name`
- `service.version`
- `deployment.environment`
- `trace_id`
- `span_id`
- `request_id` (if applicable)

### 5.3 Trace propagation

- Use W3C Trace Context (`traceparent`, `tracestate`).
- Preserve context across async boundaries, worker queues, and message buses.

### 5.4 Span design

- Use meaningful span names (`http.request`, `db.query`, `notion.sync`).
- Add semantic attributes (endpoint, status code, retry count, target system).
- Record exceptions on spans with typed error classes.

### 5.5 Metrics design

Track:

- request rate
- latency (`p50`, `p95`, `p99`)
- error rate
- saturation (CPU/memory/queue depth)

### 5.6 Hardened practices

- Sampling strategy documented per environment.
- Redaction policy for logs and spans.
- Correlation IDs generated at ingress if missing.
- Alert routes tied to SLO burn rates.
- Runbooks linked from alerts.

### 5.7 What “good” looks like

Given an incident, an engineer can:

1. find alert,
2. jump to trace,
3. pivot to correlated logs,
4. identify failing dependency and retry behavior,
5. determine blast radius within minutes.

---

## 6) Retry, Timeouts, and External Client Safety

### 6.1 Standard client policy

Shared client wrappers must enforce:

- finite timeout per call
- bounded retries with exponential backoff + jitter
- idempotency awareness
- circuit breaking for repeated failures

### 6.2 Anti-patterns

- infinite retries
- no timeout (hung resources)
- retrying non-idempotent writes without idempotency key

### 6.3 Classification

- Retryable: transient network, 429, 503, timeout
- Non-retryable: validation, auth, 4xx contract errors (except throttling)

---

## 7) Testing Standards

## 7.1 Unit tests

### Good unit tests

- deterministic and fast (<100ms typical)
- test one behavior at a time
- assert outcomes, not implementation details
- include edge cases and failure paths

### Bad unit tests

- over-mocking internal collaborators
- fragile expectations on call order with no value
- broad assertions that always pass
- sleeping/time-based flakiness

## 7.2 Integration tests

Use for boundary behavior:

- API handlers + service + real DB (or realistic test container)
- queue producer + consumer flow
- outbound client with contract test double

Must verify:

- serialization formats
- schema compatibility
- transactionality and idempotency
- retries and timeout behavior

## 7.3 Smoke tests

Short post-deploy checks for critical user paths:

- health endpoint reachable
- primary write/read workflow works
- key dependency integration alive

## 7.4 Test hygiene

- no open handles
- no hidden test order dependencies
- isolate test data by namespace/id
- execute in parallel safely

## 7.5 Coverage

Coverage is a signal, not the goal.

Recommended defaults:

- Lines: 85%+
- Branches: 75%+
- Critical modules: higher thresholds with mutation testing where practical

Never write low-value tests only to increase coverage percentage.

---

## 8) Styling and Consistency

### 8.1 Enforced formatting

- single formatter (e.g., Prettier)
- single linter config per language
- import/order and naming rules automated

### 8.2 Naming conventions

- `*Service`, `*Repository`, `*Client` suffixes for role clarity
- `Result`/`Error` naming for typed outcomes
- avoid abbreviations unless domain-standard
- **Names are for people.** A new joiner should be able to guess what is in a file from its path, without knowing any architecture pattern.
- **Name a file for the main thing it defines:** `artifacts/objectStore.ts`, not `artifacts/port.ts`. Write it in its folder's vocabulary.
- **Avoid pattern jargon and catch-all names** for files and folders: `port`, `adapter`, `impl`, `manager`, `helpers`, `utils`, `common`, `misc`, `base`, `core`, `types`. The exceptions are a few widely understood names used the same way everywhere: `index`, `shared`, `testing`, `http`, `config`, `main`, and technology folders such as `dynamo/` and `s3/`.
- **Don't stutter:** avoid `queue/queue.ts`; name the specific thing instead.
- **Use verbs for use-case folders** (`accept/`, `reconvert/`) and **nouns for concepts** (`artifacts/`, `identity/`).
- **Open every module's `index.ts` with one plain-English line** saying what it does for its caller.

**Inside the code:**

- **Use one word per concept across the whole system, and one concept per word.**
  - If *outcome*, *result*, *answer*, *decision* and *verdict* all appear, either give each a distinct, defined meaning or keep one.
  - Keep a glossary of the domain terms the code coins. A coined word that isn't in the glossary isn't allowed.
- **Name things for what they are in the domain,** in the words a reader of the product would use (an article, a page, a feed), not in the words of the code's mechanics (membership, item, port).
  - Check new names against the wider codebase's vocabulary. Reuse its words, and don't give an existing word a new meaning.
  - Avoid words a technology or upstream provider already uses for something else (a DynamoDB *item*, a feed's *renditions*).
  - A name that says how something is stored or triggered (a backing service, "fallback") is wrong when it can change or has more than one trigger. Name the thing instead (the stored copy).
- **Name classes and types as nouns for what they are.** Avoid `Manager`, `Helper`, `Util`, `Data`, `Info` and `Impl`.
- **Name functions for what they do:**
  - verb phrases for actions (`claimUrl`, `publishRendition`);
  - a consistent form such as `xOf(y)` for pure derivations, but only when the noun explains itself;
  - questions for predicates (`isExpired`, `hasClaim`).
- **Start booleans with `is`, `has`, `can` or `should`, and keep them positive.** Avoid negated flags; use a union state instead.
- **Name variables for what the value means:**
  - include units in numeric names (`timeoutMs`, `ttlSeconds`);
  - avoid abbreviations beyond domain-standard ones;
  - use single letters only in tiny lambdas and loop indexes.
- **Use one discriminant name per family of tagged unions** (`kind` for shapes, `status` for lifecycle), with plain-word tag values.
- **Wire and persisted names are a contract, so don't rename them in place:** API fields, error codes, log events, database attributes, storage keys and environment variables. Rename them only through a versioned migration.

### 8.3 File organization

- mirror unit tests under `test/`; a unit test may import a private file from its corresponding folder
- keep wire and persistence pins, goldens and system tests together at the package boundary, not split across implementation folders
- production code never imports a test kit or fake
- keep modules focused, with small interfaces (implementations may be substantial; see 1.5)
- lay out folders as a tree with no flat middles (see 1.6)
- avoid circular imports and sibling-to-sibling imports of internals (see 1.5–1.6)

### 8.4 Visual weight

Readability depends on how dense each line is, as well as on structure.

- **Separate the steps of a function with a blank line**: gather (read inputs and state), act (decide and do), react (write, notify, return).
- **Name intermediate values** rather than nesting calls three deep.
- **Name object types that recur.** Don't repeat the same inline anonymous type across signatures.
- **No nested ternaries.**
- **Name an inline callback that contains a try/catch**, so the call site reads as one line.
- **Put one parameter per line** when a signature is long. Use at most four parameters; beyond that, pass a named options object.
- **Use one small helper for repeated conditional spreads** (`...(x === undefined ? {} : { x })`), placed at the right `shared/` level.
- **Use tooling for the rest:** formatter print width about 120, and lint `max-len` about 140 for code, `max-params` 4 and `max-lines-per-function` 40.

```ts
// Gather, act, react: three groups, no line doing two jobs.
async #write(base: StoredItem | null, next: MetadataView, guard: Guard): Promise<MetadataView | null> {
    const updatedAt = this.#clock.now().toISOString();
    const state = { ...next, status: overallStatus(next), updatedAt };
    const outbox = this.#outboxEvent(base, next, guard, updatedAt);

    const result = await this.#table.write(buildWrite({ sourceId: next.sourceId, state, guard, outbox }));
    if (!result.ok) return null;

    if (outbox) this.#notifyOutbox(next.sourceId);
    return readStoredItem(result.item).view;
}
```

---

## 9) Security and Compliance Basics

- Never commit secrets.
- Use secret managers and environment injection.
- Validate all external inputs.
- Enforce least privilege.
- Log security-relevant events without exposing sensitive fields.
- Keep dependency scanning active.

---

## 10) Documentation Standards and ADRs

### 10.1 Documentation obligations

Every non-trivial change should update at least one of:

- behavior docs
- API contract docs
- runbook
- ADR (if architectural)

### 10.2 ADR requirement

Create an ADR when you change:

- architecture boundaries
- persistence strategy
- protocol/contract standards
- observability strategy
- shared package ownership or versioning policy

### 10.3 ADR minimum sections

- Context
- Decision
- Alternatives considered
- Consequences (pros/cons)
- Rollout and rollback plan

---

## 11) Suggested Documentation Tree

See dedicated template: `docs/doc_tree_template.md`.

---

## 12) Quality Gates and Static Analysis

### 12.1 Mandatory CI gates

- lint
- typecheck
- unit tests
- integration tests (where applicable)
- coverage threshold
- SonarQube quality gate

### 12.2 SonarQube quality profile suggestions

- block on new critical security issues
- block on increased code duplication in new code
- block on maintainability regressions

### 12.3 Local development gate

Before PR, run local equivalent of CI checks.

---

## 13) AI-Specific Engineering Guardrails

- AI-generated code must meet same standards as hand-written code.
- Generated code requires schema + tests + observability.
- Do not accept generated code with hidden `any` or disabled lint/type checks.
- Treat AI as accelerator, not authority.

---

## 14) Context7 Usage Standard

Before changing package usage:

1. consult latest official docs via Context7,
2. verify version-specific APIs,
3. prefer stable patterns from official guidance,
4. document major usage changes in ADR/decision log.

---

## 15) Pull Request Definition of Done

A PR is complete only if all are true:

- strict typing preserved; no new `any`
- duplication reduced or justified
- new modules are deep and layered (one abstraction level per unit, no pass-through layers, acyclic tree-shaped imports, shared code at the lowest common ancestor; see 1.5)
- OTel traces/metrics/log correlation present
- tests added/updated and stable
- no open handles in tests
- coverage/quality gates pass
- docs and ADR updated where needed
- migration notes included for breaking/shared changes

---

## 16) Practical “Bad vs Good” Quick Examples

### Example A: logging

**Bad:** plain text logs with no trace id.

**Good:** structured JSON log with `trace_id`, `span_id`, service metadata, and redacted sensitive fields.

### Example B: shared retry policy

**Bad:** each service defines its own retry rules.

**Good:** shared library `@org/retry-policy` with centralized defaults and overrides.

### Example C: schema ownership

**Bad:** request payload interface manually duplicated across repos.

**Good:** schema package exports runtime validators and inferred compile-time types.

### Example D: testing

**Bad:** unit test mocks every internal function and asserts call count only.

**Good:** unit test exercises real logic path and asserts domain output/error semantics.

---

## 17) Adoption Roadmap

1. Apply `models.txt` and PR checklist in all repos.
2. Introduce strict typing and remove existing `any` debt incrementally.
3. Standardize observability fields and OTel bootstrap.
4. Extract shared libs for logging/retry/schema/client wrappers.
5. Activate SonarQube local scans + CI quality gates.
6. Normalize docs tree and ADR workflows.

---

## 18) Non-Negotiable Rules

- No untyped production code paths.
- No non-correlated logs in request workflows.
- No silent retries without policy.
- No duplicated cross-service logic when shared lib is appropriate.
- No forced green tests.
- No undocumented breaking changes.
