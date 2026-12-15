# Correctness

This page covers types, outcomes and errors, trust boundaries, and behaviour under retries and concurrency. Most defects that reviews find in agent-written code live here. They tend to sit between two steps that each look fine.

## Contents

- [Types: construct, don't assert](#types-construct-dont-assert)
- [Absence and outcomes](#absence-and-outcomes)
- [Errors](#errors)
- [Trust boundaries](#trust-boundaries)
- [Retries, timeouts and external calls](#retries-timeouts-and-external-calls)
- [Concurrency and at-least-once delivery](#concurrency-and-at-least-once-delivery)
- [Numbers](#numbers)
- [Configuration](#configuration)
- [Secrets and sensitive data](#secrets-and-sensitive-data)

## Types: construct, don't assert

Every guarantee the type system can't see is a bug whose failure arrives later, somewhere else.

- **Use the strictest compiler settings the language offers,** for tests too. Your language profile lists them: [TypeScript](../languages/typescript.md), [Java](../languages/java.md), [Scala](../languages/scala.md), [C#](../languages/csharp.md).
- **Never use `any`, or its equivalent:** `object`, `dynamic` or raw `Object`. A truly unknown value is `unknown` only at the point it enters, and a decoder turns it into a typed value straight away.
- **No casts and no non-null assertions.** A value's type comes from where it is made, or from a parse. Constant assertions such as `as const` are fine.
- **Fix the guarantee upstream, in the owner's type.** A `!` or cast downstream usually means a producer proved something its type forgot. Some examples:
  - a list validated as non-empty;
  - a map known to cover a key;
  - a status that implies a field.

  Encode the fact where it is known, as a non-empty list type, a union or a required field. Then the downstream assertions disappear.
- **Validators return what they prove.** A function that checks a draft and returns a `Complete` value is a checked proof. A boolean predicate or an `asserts x is T` function is a claim the compiler takes on trust, so keep them few, tiny and tested.
- **Required means required.** An option the constructor rejects when it's missing is not optional; make it required in the type.
- **No result-only generics.** `read<T>(): T` is a cast wearing a type parameter. Make the caller pass the decoder: `read(path, decodeOrder)`.
- **Moving the debt isn't paying it.** Widening to `unknown`, `as never` or a looser generic to make an error go away only moves it. For an existing codebase full of casts, see [paying down type debt](../workflow/rescuing-a-codebase.md#paying-down-type-debt).
- **Let the compiler enforce lists.** Write a provider registry as `Record<Provider, Feed>`, not as registration by convention. Write `switch` statements so the compiler rejects a missing case.

## Absence and outcomes

- **Absence is a type,** not a sentinel. Return `string | undefined`, `Option` or a nullable type, never `''`, `-1`, an empty list or a placeholder object. If callers must filter out a magic value, the producer's return type is wrong.
- **Convert absence to display text at the edge,** for example the UI: `label ?? 'Unknown'`.
- **Give each meaning its own representation.** Missing, pending, refused and failed lead callers to do different things. An empty list that might mean any of them is a defect waiting to happen.
- **Return expected outcomes as a discriminated union:**

```ts
type AcceptOutcome =
    | { readonly outcome: 'applied'; readonly revision: number }
    | { readonly outcome: 'stale' | 'unchanged' | 'contended' };
```

- **"Busy" or "try later" is an outcome, not a failure.** Don't count it against the thing being processed.

## Errors

**Tell programming errors from operational outcomes.**

| Kind | Examples | Handle by |
|---|---|---|
| **Expected outcome** | not found, stale, refused, contended | Return a value (above) |
| **Operational failure** | timeout, 503, throttled, connection reset | Retry under a policy, then report |
| **Programming error** | `TypeError`, a broken invariant, an impossible state | Let it propagate; fail loudly; never retry |

- **A catch must rethrow programming errors.** A broad catch that turns a `TypeError` into "failed, will retry" creates an endless retry loop that hides the bug.
- **Throw a dedicated invariant error** when "can't happen" happens, so the boundary classifies it correctly. It should become a 500, not "pending".
- **Don't wrap a call in try/catch only to rethrow,** or to log and rethrow at every layer. Log once, where the error is handled.

## Trust boundaries

- **Parse every input from outside the process** with a schema: requests, queue messages, files, client responses and config. Use the inferred type from then on.
- **Define the schema once,** and derive types, validators and docs from it.
- **Fail closed at authorisation.** Verify authority before any lookup. Apply visibility to every output, including counts, errors and timing that could reveal what exists. A hidden thing should look missing.
- **Decide how each boundary fails safely, one by one.** A cache outage can fall through to the store. An authorisation outage must refuse.

## Retries, timeouts and external calls

- **Every external call has a finite timeout** and a deadline that fits inside its caller's budget.
- **Retries are bounded,** with exponential backoff and jitter. Retry transient failures only: network errors, 429, 503 and timeouts. Never retry validation, auth or contract errors.
- **Never retry a non-idempotent call** unless it carries an idempotency key. Consider what a retry costs: a paid provider that returned a malformed success is expensive to call again.
- **Credentials never follow a redirect** to another origin. Don't send trace headers to third-party sites.
- **Choose the retry policy where the effect is understood,** not in a generic wrapper that can't know.

## Concurrency and at-least-once delivery

Agents write sequences of steps that each look right. The defects live between the steps.

**For every retried or concurrent effect, write down:**

| Question | Example answer |
|---|---|
| **Identity:** what makes two attempts "the same"? | request id + revision + attempt |
| **Duplicate:** what does a repeat do? | a no-op, answered from the stored result |
| **Race:** two writers at once; who wins? | a conditional write on the version; the loser re-plans |
| **Order:** an older message arrives last? | the version comparison rejects it as stale |
| **Crash:** the process dies between step N and N+1? | the object is orphaned and harmless; the record was never published |

**Patterns that hold up:**

- **Read, decide, write once.** Make a strong read, then a pure decision, then immutable writes, then *one* guarded (conditional) write that makes them visible. Write objects before the record that names them.
- **Fence writers.** A lease or fence token goes on every write, and the store rejects a stale fence. Sample the clock *after* the read it guards.
- **Converge on the latest state** rather than promising exactly-once or first-in, first-out. Keep the identity key, the fence and the version as distinct things; they are not interchangeable.
- **Remove the case rather than handling it.** If a combination is hard to make safe, forbid it at the design level.
- **One bad item never blocks the queue forever.** Bound its attempts and park it with its reason.
- **Accept an inherent window when you must,** for example a put that can't be conditional. Document it, pin it with a test, and say what it costs (for example, "at most one extra paid call"). Don't build machinery to hide it.

**Testing these** is in [testing](testing.md#races-and-failure-paths).

## Numbers

- **Document every changed numerical path:** its units, valid range, rounding, boundaries, and what happens when data is missing.
- **Keep numeric refactors bit-identical** unless the change is intended, and tested as such.
- **Keep distinct values distinct.** Missing, zero, estimated and observed are not interchangeable.
- **Give each calculation one owner,** such as integer apportionment or a currency rounding rule, rather than one copy per caller.

## Configuration

- **One module reads the environment** and validates every value when it loads. The process fails at start-up, not on first use.
- **Keep values that several programs must agree on in one manifest,** and check how they relate when it loads. For example, a drain timeout must fit inside the stop timeout, and a heap must fit inside its container.
- **Every process drains in-flight work before it stops.**

## Secrets and sensitive data

- **Never commit secrets.** Inject them from a secret manager.
- **Keep credentials, tokens, signed URLs and upstream response bodies out of logs, traces and errors.** Log bounded, sanitised reasons. A test that plants a sentinel secret and searches the logs for it is cheap and catches regressions.
- **Apply least privilege** to every credential.
