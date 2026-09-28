# TypeScript Type Discipline

Construct values; do not assert them. Every guarantee the type system cannot see is a latent bug with a delayed failure site.

## Compiler and lint baseline

- `tsconfig`: `strict`, `noUncheckedIndexedAccess`, `exactOptionalPropertyTypes`, `noImplicitOverride`, `noPropertyAccessFromIndexSignature`.
- typescript-eslint: `no-explicit-any`, `no-non-null-assertion`, `consistent-type-assertions` (`assertionStyle: "never"`, or ratcheted), the `no-unsafe-*` family, `no-unnecessary-type-assertion`.
- Tests compile under the same config. Test code is never the escape hatch.

## Rules

### 1. `unknown` only at ingress, then decode

Rationale: one parse site owns the proof; everything downstream is typed by construction.

```ts
// Bad: the cast is a claim nobody checks
const order = JSON.parse(body) as Order;

// Good: a decoder constructs the typed value or throws
function decodeOrder(value: unknown): Order {
  if (!isUnknownRecord(value)) throw new OrderDecodeError("order must be an object");
  return {
    id: requireString(ownUnknownProperty(value, "id"), "order.id"),
    side: literalMember(ownUnknownProperty(value, "side"), SIDES, "order.side"),
  };
}
const order = decodeOrder(JSON.parse(body));
```

### 2. No casts, no `any`, no non-null `!`

Rationale: `as T`, `as unknown as T`, `any` and `!` all delete a check instead of proving it.

```ts
// Bad
const first = rows[0]!;
const cfg = raw as unknown as Config;

// Good: the type carries the guarantee, or a checked read names the invariant
const first = rows[0];                       // rows: NonEmptyArray<Row>
const price = elementAt(prices, i, "prices parallels rows");
```

### 3. No result-only generics

Rationale: `read<T>(): T` is a cast wearing a type parameter.

```ts
// Bad
function readJson<T>(path: string): T;

// Good: the caller supplies the proof
function readJson<T>(path: string, decode: (value: unknown) => T): T;
```

### 4. Fix the guarantee upstream, in the owner type

Rationale: one producer change removes every downstream assertion.

```ts
// Bad: validation proved non-empty, the type forgot
interface Batch { readonly items: readonly Item[] }
const head = batch.items[0]!;

// Good
interface Batch { readonly items: NonEmptyArray<Item> }
const head = batch.items[0];
```

### 5. Discriminated unions, not multi-state bags

Rationale: a status enum plus optional fields lets impossible states type-check.

```ts
// Bad
interface Fill { status: "open" | "filled"; price?: number; filledAt?: Date }

// Good
type Fill =
  | { readonly status: "open" }
  | { readonly status: "filled"; readonly price: number; readonly filledAt: Date };
```

### 6. Validators return what they prove

Rationale: an `asserts` or `is` function is an unchecked proof claim; a constructor is a checked one.

```ts
// Bad
function assertComplete(r: Draft): asserts r is Complete { /* checks */ }

// Good
function completeDraft(r: Draft): Complete {
  if (r.total === undefined) throw new DraftError("total missing");
  return { ...r, total: r.total };
}
```

Minimise `asserts` and `x is T` predicates. When one is unavoidable (for example a narrowing kernel), keep it tiny, total and tested.

### 7. Required means required

Rationale: an option the constructor refuses when absent is not optional.

```ts
// Bad
interface ClientOptions { timeoutMs?: number }   // constructor throws if missing

// Good
interface ClientOptions { readonly timeoutMs: number }
```

### 8. Keep key/value correlation in the type

Rationale: `Object.fromEntries(...) as Record<K, V>` asserts totality it never checked.

```ts
// Bad
const byKey = Object.fromEntries(keys.map((k) => [k, build(k)])) as Record<Key, Entry>;

// Good: a record literal over a finite key set is checked for totality
const byKey: { readonly [K in Key]: Entry & { readonly key: K } } = {
  alpha: { key: "alpha", ...alphaParts },
  beta: { key: "beta", ...betaParts },
};
```

### 9. Non-narrowing helpers must not be followed by `!`

Rationale: `insist(cond); x!` hides the throw site from the compiler.

```ts
// Bad
insist(value !== undefined, "value required");
use(value!);

// Good: same error class and message, thrown where the compiler can see it
if (value === undefined) throw new InvariantError("value required");
use(value);
```

### 10. No forwarding facades or compatibility shims

Rationale: a re-export or adapter kept "for now" becomes a second API. Migrate callers and delete the old path in the same change.

## Kernel vocabulary

Keep a small, capability-neutral kernel module (one owner, no domain policy) with checked constructors and reads, built on `type NonEmptyArray<T> = readonly [T, ...T[]]` so `values[0]` is `T` even under `noUncheckedIndexedAccess`. Typical members:

| Kernel | Contract |
| --- | --- |
| `nonEmptyArray(values, message)` | Returns `NonEmptyArray<T>` or throws with `message`. |
| `sortNonEmpty(values, compare)` | Sorts a copy; the result stays `NonEmptyArray<T>`. |
| `groupNonEmpty(values, keyOf)` | Groups into `Map<K, NonEmptyArray<T>>`. |
| `lastElement(values)` | Last element of a `NonEmptyArray<T>`, no `!`. |
| `elementAt(values, index, message)` | Checked read for parallel arrays; `message` names the invariant. |
| `mapEntry(map, key, message)` | Checked read for maps proven to cover the key. |
| `literalMember(value, allowed, message)` | Decodes `unknown` into one member of a literal tuple. |
| `isUnknownRecord(value)` / `ownUnknownProperty(record, key)` | Narrow `unknown` without casts or prototype reads. |
| `apportionLargestRemainder(total, weights)` | One canonical owner for integer apportionment. |

Kernels are for mechanics with identical semantics everywhere. Domain decoders stay with the domain that defines their meaning.

## Refactor invariants

When removing assertions, preserve: digests, canonical ordering, serialized shapes, error classes and messages, the order in which refusals are checked, and bit-identical numeric results. A test that pins source text is updated to the same intent, never loosened. Tests are strict-typed and are never weakened to make a burn-down pass.

See [assertion_burndown_playbook.md](assertion_burndown_playbook.md) for the method and [quality_gates_and_ratchets.md](quality_gates_and_ratchets.md) for enforcement.
