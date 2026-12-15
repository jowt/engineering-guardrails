# Readability

How code should look on the screen: its visual weight, names and comments. Structure decides what the units are ([structure](structure.md)). This page decides how each one reads.

## Contents

- [Visual weight](#visual-weight)
- [Names](#names)
- [Comments](#comments)
- [Shapes that read well](#shapes-that-read-well)
- [A dense function, before and after](#a-dense-function-before-and-after)

## Visual weight

Readability depends on how much each line carries, not only on how the code is structured. Dense code is hard to reason about even when it is short.

- **Separate the steps of a function with blank lines:** gather (read the inputs and state), decide, act (write, notify, return). A reader should see the shape before reading any line.
- **One idea per line.** Name an intermediate value instead of nesting calls three deep or chaining five operations.
- **Name recurring types.** Don't repeat the same inline anonymous type across signatures.
- **No nested ternaries.** For more than two outcomes, write plain branches, a `switch`, or a small named function.
- **Use guard clauses for early exits,** so the main path isn't indented.
- **Name a callback that contains a try/catch or several statements,** so the call site reads as one line.
- **Keep parameter lists short.** When there are many, pass a named options object.
- **Let the formatter own layout:** indentation, wrapping and brace placement. Never hand-format against it.

```ts
async #write(base: StoredItem | null, next: View, guard: Guard): Promise<View | null> {
    const updatedAt = this.#clock.now().toISOString();
    const state = { ...next, status: overallStatus(next), updatedAt };
    const outbox = this.#outboxEvent(base, next, guard, updatedAt);

    const result = await this.#table.write(buildWrite({ id: next.id, state, guard, outbox }));
    if (!result.ok) return null;

    if (outbox) this.#notifyOutbox(next.id);
    return readStoredItem(result.item).view;
}
```

There are three groups and no line does two jobs. The reader sees "prepare, write, react" before reading a word.

## Names

**Names are for a newcomer.** A new joiner should be able to guess what a file holds from its path, without knowing any architecture pattern.

**Files and folders:**

- **Name a file for the main thing it defines:** `artifacts/objectStore.ts`, not `artifacts/port.ts`.
- **Use no catch-alls:** `utils`, `helpers`, `common`, `misc`, `base`, `core`, `types`, `manager`, `impl`, `data`, `info`.
- **Role words are fine** when they tell two things apart: `client`, `repository`, `store`, `routes`, `worker`.
- **Use no pattern jargon a newcomer wouldn't know,** such as `port` or `adapter`. Use a technology name for a technology folder: `dynamo/`, `s3/`, `http/`.
- **Don't stutter:** avoid `queue/queue.ts`.
- **Use verbs for use-case folders** (`accept/`, `reconvert/`) and **nouns for concepts** (`artifacts/`, `identity/`).

**Inside the code:**

- **Use one word per concept, and one concept per word, across the whole system.** If *outcome*, *result*, *answer* and *verdict* all appear, give each one a distinct defined meaning, or keep one. Every coined term goes in the glossary ([docs](docs.md#glossary)).
- **Name things for what they are in the product's domain,** in the words its users use: an article, a page, a feed, a customer, a shift. Don't use the words of the mechanics: membership, item, entry, port.
- **Don't reuse a word a technology or provider already uses for something else,** such as a DynamoDB *item* or a feed's *renditions*.
- **Name the thing, not how it is stored or triggered.** "Fallback" is a reason, not a thing; call it "the stored copy".

**Identifiers:**

- **Classes and types** are nouns for what they are.
- **Functions** are verbs for actions (`claimUrl`, `publishVersion`). `xOf(y)` is for pure derivations, but only when the noun explains itself.
- **Predicates** are questions (`isExpired`, `hasClaim`). Booleans are positive; use `isEnabled`, not `isNotDisabled`. A state that isn't yes or no is a union or an enum, not two booleans.
- **Numbers carry their unit:** `timeoutMs`, `ttlSeconds`, `speedMetresPerSecond`.
- **Avoid abbreviations** beyond those standard in the domain. Use single letters only in tiny lambdas and loop indexes.
- **Use one discriminant name per family of tagged unions:** `kind` for shapes, `status` for lifecycles. Write the tag values in plain words.

**Wire and saved names are a contract.** API fields, error codes, log event names, database attributes, storage keys, environment variables and serialised fields are part of it. Never rename them in place for style. Rename one only through a versioned migration, or while nothing outside the branch has seen it. Record the ones that keep an old name in a "not renamed" table ([docs](docs.md#glossary)).

## Comments

**A comment earns its place the way code does.** Write one when it says:

- **why** the code is this way, when the reason isn't visible: "read the clock *after* the object writes, so the guard can't be older than them";
- **who guarantees what:** "the caller holds the lease", or "the store rejects a stale fence";
- **what the interface promises** that the signature can't say: ordering, idempotency, caching, errors.

**Don't write a comment that:**

- restates the next line;
- narrates history ("changed for…", "previously…");
- cites tickets, review rounds, plans or numbered decisions. Reasons belong in the [decisions record](docs.md#decisions-record) and history in git.

**A wrong comment is worse than none.** When you change code, fix its comments in the same change. When a comment names an owner ("every write goes through X"), check that it is true.

**Keep them short.** Most comments are one line. Write a block comment only at the top of a unit whose rules need a table, such as a precedence order.

## Shapes that read well

- **Return outcomes as a discriminated union,** with one name for the discriminant. Callers `switch` on it, and the compiler checks they handled every case.
- **Write a precedence of cases as a numbered table** in a comment above the pure function, then implement the cases in that order.
- **Keep the policy visible.** The branch that decides behaviour sits in the use case, where a reader sees it, not inside a helper three calls down.
- **Prefer a plain loop** when the reduce, chain or comprehension would need a comment to explain it.

## A dense function, before and after

Before: correct, short, and hard to read.

```ts
export function score(o:Order,c:Cust,now=Date.now()){const d=(now-o.at)/864e5;return o.items.filter(i=>!i.ret).reduce((s,i)=>s+i.p*i.q,0)*(c.tier==='gold'?d<30?1.2:1.1:d<30?1.05:1)}
```

After: the same behaviour.

```ts
const DAY_MS = 86_400_000;
const RECENT_DAYS = 30;

/** Loyalty points for an order: its kept items' value, scaled by tier and recency. */
export function loyaltyPointsOf(order: Order, customer: Customer, nowMs: number): number {
    const ageDays = (nowMs - order.placedAtMs) / DAY_MS;
    const keptValue = sum(order.items.filter((item) => !item.isReturned).map(lineValueOf));

    return keptValue * loyaltyMultiplierOf(customer.tier, ageDays < RECENT_DAYS);
}

function loyaltyMultiplierOf(tier: Tier, isRecent: boolean): number {
    if (tier === 'gold') return isRecent ? 1.2 : 1.1;
    return isRecent ? 1.05 : 1;
}
```

What changed:

- **Names:** each says what it means, with units.
- **The magic numbers** became named constants.
- **The nested ternary** became a named function with plain branches.
- **The clock** is passed in.
- **The steps** are separated by a blank line.

It is longer, and better. Line count is not the measure.
