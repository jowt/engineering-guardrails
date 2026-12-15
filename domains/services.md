# Backend services

What the guide adds for long-running services, workers and serverless functions. Telemetry details are in [observability](observability.md).

## Program shape

**Every executable has the four doors** in [structure](../guide/structure.md#every-program-has-the-same-doors), with these names:

| Door | Holds |
|---|---|
| `main` | Start-up, signals, the stop sequence |
| `config` | The only reader of the environment |
| `compose` | Builds clients, pools and workers once |
| `app` | Binds each route or message to its use case |

A test can check that each program has them, and that the program map in the docs matches what the image or package actually starts.

**Group by service family:** `services/<family>/{server,contracts,client}`. The contract, the server and its typed client change together.

**Contracts are leaves.** A contract package defines the routes, messages and schemas as named values. The server binds them and the client calls them by the same names. Clients are compiled from the contract, not generated or hand-copied.

## Compatibility and deployment

- **Readers deploy before writers.** A new field is first tolerated, then written.
- **Carry a contract fingerprint** where a contract can't be rolled out readers first, such as a caller that must match one exact version. Then a mismatch is refused before any work starts.
- **Version everything persisted and on the wire.** Pin it ([testing](../guide/testing.md#pins-and-goldens)).
- **Version derived data.** When the code that derives stored data changes, bump a version. Records with an older version then recompute lazily on next read, rather than needing a migration. A golden test catches output that changed without a bump.
- **Version a shared library with SemVer** only when it is released independently to several consumers. A package used inside one repository doesn't need SemVer. Each release has a changelog entry, and breaking changes come with migration notes.

## Running

- **Drain in-flight work before stopping.** The drain must fit inside the platform's stop timeout, so check that relationship when config loads.
- **Health checks report readiness truthfully.** A process whose workers can't start must not report healthy.
- **Make destructive operational steps safe from the start:** dry-run by default, explicit targets, and checks of ownership before deleting.
- **Keep the levers an operator may pull documented in `docs/operations/`,** with what each lever does and how to undo it.

## Retries, queues and at-least-once delivery

See [correctness](../guide/correctness.md#concurrency-and-at-least-once-delivery). In short:

- **Write a guarantee table for each hop.** For every queue, stream or HTTP hop, record:
  - the identity key;
  - what a duplicate does;
  - what a race does;
  - what a crash leaves behind.
- **Bound attempts per item,** and park poison messages with their reason.
- **Put an outbox before any message send that must follow a write.** Write the record and its outbox entry in one conditional write, then relay the entry.

## Observability

- **Carry a trace across every internal hop,** including queues and outboxes, by storing the trace context with the message.
- **Send no trace headers to third-party sites.**
- **Log event names are a contract.** Don't rename them for style.
- **No secrets, signed URLs or upstream bodies in logs or spans.**
- **Don't build telemetry parity with another system for its own sake.** Instrument what someone will use to answer a question.

The full OpenTelemetry standard is in [observability.md](observability.md).
