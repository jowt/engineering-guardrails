# Structure

How to decide what is a unit, where it lives, and what it may depend on. Examples are in TypeScript. For other languages, see [languages/](../languages/README.md).

## Contents

- [A unit earns its place](#a-unit-earns-its-place)
- [One level of abstraction per unit](#one-level-of-abstraction-per-unit)
- [Split by knowledge, not by time order](#split-by-knowledge-not-by-time-order)
- [Decide purely, act thinly](#decide-purely-act-thinly)
- [Every program has the same doors](#every-program-has-the-same-doors)
- [Where code lives](#where-code-lives)
- [What may depend on what](#what-may-depend-on-what)
- [Classes or functions](#classes-or-functions)
- [Interfaces](#interfaces)
- [Design for go to definition](#design-for-go-to-definition)
- [Questions to ask](#questions-to-ask)

## A unit earns its place

A unit is a function, class, file, folder or package. Its **interface** is everything a caller must know: the signature, its errors, its side effects, and behaviour such as caching or ordering. Its **implementation** is what it does for them.

A unit earns its place by owning at least one of these:

- **A decision:** a rule, a precedence order, a format or a key scheme.
- **A lifecycle:** state, a connection, a timer or a subscription that must be started and stopped.
- **Work its interface hides:** substantial detail that a caller should not need to know.

**The inlining test.** Imagine pasting the unit into its callers. If they would be no harder to read, the unit is shallow, so fold it in. Fold these, for example:

- a class whose methods forward to another class;
- a "service" that renames a repository's calls;
- a file that only re-exports;
- a helper used once that names nothing new.

**Prefer deep units:** a small interface in front of substantial work. Deep is not the same as big; a large unit with a wide interface is just big.

**Size is a signal, never a rule.** A long function that reads as one story can stay. A short one that mixes two levels should be split. There are no quotas for lines per function or file, entries per folder, or depth. Agents and people both "fix" a quota by cutting code at arbitrary points, and that makes it harder to read. See [Tooling: sensors, not targets](../workflow/tooling.md#sensors-not-targets).

## One level of abstraction per unit

A function either coordinates steps or does detailed work, not both. A use case reads as "do A, do B, then return C". Each step is a call whose name says what it does.

**Each layer changes the vocabulary.** For example, HTTP becomes domain operations, which become storage calls. A layer that speaks the same words as its neighbour is a pass-through, so merge it.

```ts
// Mixed levels: routing, parsing, retries and storage in one body.
router.post('/articles/:id', async (req, res) => {
    const raw = await fetchWithRetry(`${CMS_URL}/a/${req.params.id}`, { retries: 3 });
    const title = raw.body.match(/<h1>(.*?)<\/h1>/)?.[1] ?? '';
    await dynamo.send(new PutCommand({ TableName: 'articles', Item: { id: req.params.id, title } }));
    res.json({ id: req.params.id, title });
});
```

```ts
// One level each. The route speaks HTTP; the use case speaks the domain.
router.post('/articles/:id', async (req, res) => {
    const article = await resolveArticle(ArticleId.parse(req.params.id));
    res.json(toArticleResponse(article));
});

export const resolveArticle = async (id: ArticleId): Promise<Article> => {
    const source = await fetchSource(id);
    const article = extract(source);

    return publish(article);
};
```

## Split by knowledge, not by time order

Suppose `fetch`, `parse` and `write` all need to know the same format. Splitting by step then leaks the format into every step. Give each piece of knowledge exactly one owner: a format, a protocol, a key scheme or a status rule.

**Absorb complexity rather than exporting it.** Prefer sensible defaults to options. Where it is safe, define errors out of existence; for example, deleting a missing key succeeds. Every option or exception a caller must handle is part of the interface.

**Hide mechanism, not behaviour.** Callers rely on caching, retries, ordering and eventual consistency, even when the code behind them is hidden. Say so at the interface, and make their effects visible in errors and telemetry.

## Decide purely, act thinly

Put the decision in a pure function: same input, same output, no I/O, no clock, no randomness. The caller gathers the inputs, asks the decision, then carries out its answer.

```ts
// The plan is pure: from what was read, the first case that matches.
export type AcceptDecision =
    | { readonly kind: 'stale' | 'unchanged' }
    | { readonly kind: 'apply'; readonly write: PlannedWrite };

export const planAccept = (stored: StoredRecord | null, candidate: Candidate): AcceptDecision => { /* … */ };

// The shell gathers, asks and acts.
async accept(candidate: Candidate): Promise<AcceptOutcome> {
    const stored = await this.#records.load(candidate.id);
    const decision = planAccept(stored, candidate);

    if (decision.kind !== 'apply') return { outcome: decision.kind };
    return this.#writes.apply(decision.write);
}
```

Why this works:

- The rules can be read in one place, in precedence order.
- They can be tested exhaustively without fakes.
- The I/O shell becomes too simple to hide a bug.

Where it matters, list the pure files and have a dependency rule reject I/O imports into them. See [Tooling](../workflow/tooling.md).

## Every program has the same doors

A newcomer should find the same four things in every executable:

| Door | Owns | Never |
|---|---|---|
| **Entry point** (`main`) | Starts the process; handles signals and the stop sequence | Holds business logic |
| **Config** | The only reader of the environment; validates everything at load and fails fast | Is read from deep inside the code |
| **Composition** | Builds the long-lived parts once (clients, pools, workers) and wires them together | Makes decisions |
| **Binding** (`app`, routes, handlers) | Maps each trigger (route, message, command, input event) to one use case | Contains the use case |

**The consumer names what it needs; composition supplies it.** A use case declares the operations it calls, for example as a `Pick` of the concrete class. Composition builds and passes them, and owns any lazy construction. There is one service graph per process, not a second graph built implicitly where it is first used.

**Config decides; code receives.** Code never switches infrastructure by checking an environment flag. It is handed the thing to use.

A library has none of these doors. A game has them too, in its own shape: see [Unity](../domains/unity.md#the-doors-in-a-game).

## Where code lives

- **Group by feature or domain,** never by kind (`controllers/`, `models/`, `services/`). Keep the code that changes together close together.
- **Put one kind of thing at each level.** For example, `services/<family>/{server,contracts,client}`. Don't mix features and helpers in one folder.
- **Name a folder or file for what it holds.** The reader should know which of two neighbours to open: `reconverter.ts` asks, `reconversion.ts` decides.
- **Folder depth follows meaning, not a target.** A flat folder of well-named files is fine. Nest only when several files share a secret their neighbours don't need.
- **A folder needs no `index` file.** A file that only re-exports is a barrel; don't create it. A published package's single entry point is not a barrel.
- **Infrastructure lives with what it serves.** Put an adapter inside the module that uses it, in a folder named for the technology (`records/dynamo/`, `assets/s3/`), not in one global `adapters/` folder.
- **Don't group by deployment unit.** A `lambdas/` folder splits domain code. Name the entry points clearly instead.

## What may depend on what

- **No cycles,** at any level. In a legacy graph, fail on any new cycle, and on growth of an existing one.
- **Siblings may import each other** where that makes the code easier to follow. Only a cycle is forbidden.
- **Ownership stays with the owner.** A domain concept stays in the module that owns it, even when another module uses it. The consumer imports it from the owner by an explicit, acyclic edge.
- **Shared code goes to the lowest common ancestor of its users,** and is a leaf: it never imports them. Promote it only when a user outside that subtree appears.
- **Contracts (wire schemas and types) are leaves.** A contract may own the pure business rule that gives its fields meaning, so every caller gets the same answer.
- **Production code never imports test kits or fakes.**
- **DRY by meaning, not by appearance.** Merge two pieces of code when they enforce the same rule and must change together. Keep them apart when similar mechanics differ in authority, timing, errors, durability or replay. Never collapse distinct digests, hashes, cache keys or validators into one generic helper.
- **Duplication across services is evidence to investigate, not an order to share.** Ask who has the authority to change the rule. Share it only when the same owner would change every copy together. A copy owned by two teams is often cheaper than a shared package with two masters.
- **Keep wiring visible to the import graph,** including lazy loading and worker entry points. Don't pass module paths through runtime data so tests can inject them; give tests their own composition entry point.

Enforce the rules that protect something with a dependency checker in CI. See your [language profile](../languages/README.md). **A rule that guards nothing should fail.** Test that each rule rejects a real forbidden edge, or it may silently match nothing.

## Classes or functions

**Use a class** for state, a lifecycle, or the same dependencies used by every step.

- Its constructor takes one named, typed dependencies object.
- Its public methods are the operations, and its private methods are the steps.
- A parent builds its children. Prefer composition to inheritance.

**Use functions** for turning input into output: policy, plans, mappings, key grammars and parsers. A class there only adds ceremony.

**Use a closure** for small wiring, such as a shutdown hook.

**Don't split a tangled function into thin helpers that share the same state.** That spreads the tangle over more names. Extract the most stable responsibility behind a seam you can test, and leave the rest until its owner is clear.

**These smells mean a class is missing:**

- several free functions that all take the same `deps`, `engine` or `ctx` first;
- a hand-written table of methods that forward calls;
- closures holding timers, maps or flags;
- factories that only wrap a constructor (`createX(deps)` around `new X(deps)`).

**Don't:**

- prefix interfaces with `I`, unless the language's convention requires it (C# does);
- wrap every call in try/catch only to rethrow;
- read the environment in a constructor;
- let one class own several unrelated decisions. Size is usually how you notice this, but the cure is to find the owners, not to cut it at a line count.

## Interfaces

Introduce an interface (a port) when there are two real implementations, or when a boundary must be faked in tests, such as a network client, the clock or a store.

When there is one implementation, derive the narrow type from the concrete class instead of writing a parallel one. In TypeScript that is `Pick<IngestionClient, 'ingest'>`. Then go to definition lands on real code, and the two cannot drift.

## Design for go to definition

Readers navigate with their editor: go to definition, find references. Structure the code so that a request can be followed by clicking:

- **Name the contract.** The client and the server reference the same named route, message or command definition. They don't match on string keys.
- **Bind triggers in one visible place,** where each one names its use case directly.
- **Avoid indirection the editor can't follow:** string-keyed registries, reflection, convention-based wiring and dynamic dispatch where a direct call would do.

A useful review check: pick one real trigger and click through to its first durable effect (a write, a message, a state change). Count the jumps that needed outside knowledge, and remove them. Don't turn the count into a target.

## Questions to ask

- Could a caller use this unit correctly from its signature and a two-line comment?
- If it were inlined, would its callers become harder to read? If not, fold it.
- Does any piece of knowledge have more than one owner?
- Does a decision live in the same body as the I/O that carries it out?
- Is any behaviour hidden that a caller will eventually be surprised by?
- Can a newcomer click from the trigger to the effect without already knowing where things are?
