# Observability (OpenTelemetry)

Every service emits correlated traces, metrics and structured logs. **Telemetry is a side channel:** it must never change decisions, authority, persistence or recovery. Instrument in proportion: add what someone will use to answer a question. The service-level rules are in [services](services.md#observability).

## Rules

- **Isolate telemetry.** Export through a bounded, no-throw path. When the exporter fails or backs up, telemetry is dropped, never work.
- **Set resource attributes at start-up:**
  - `service.name`;
  - `service.version`;
  - `deployment.environment.name` (`deployment.environment` in older semantic conventions);
  - `service.namespace`, where it applies.
- **Propagate W3C Trace Context** (`traceparent`, `tracestate`) on calls between your own services.
  - Carry it in message metadata across queues, and restore it before consumer spans.
  - Store it with outbox entries, so a relayed message continues the trace of the write that caused it.
  - Start a root trace at ingress if none arrives.
  - **Send no trace headers to third-party sites.**
- **Name spans by operation:** `http GET /tasks`, `db select task`, `sync page`.
- **Add semantic attributes,** using the names from the semantic-conventions version your SDK ships: `http.route`, `http.request.method`, `http.response.status_code`, `db.system.name`, `db.query.text` (sanitised), `retry.count`, `timeout.ms`.
- **Record errors** with `span.recordException(error)`, an error status and a typed `error.code` attribute.
- **Correlate logs.** Write structured JSON with `timestamp`, `severity`, `message`, `trace_id`, `span_id` and the service metadata. Log event names are a contract.
- **Metrics:**
  - RED (rate, errors, duration histogram) for services;
  - USE (utilisation, saturation, errors) for components;
  - p50, p95, p99 and max, plus queue depth, so averages can't hide stalls.
- **Sample deliberately.** Document the policy per environment.
  - Keep all error traces, latency outliers and critical workflows by tail sampling in the collector.
  - Head sampling decides before the outcome is known, so it can't promise "all errors".
- **Protect data:**
  - no secrets, credentials, signed URLs, PII or upstream bodies in spans or logs;
  - sanitise statements and payloads;
  - keep high-cardinality values, such as user ids, out of metric labels.
- **Keep hot paths cheap:** no synchronous logging or exporter I/O on latency-critical paths.

```ts
const span = trace.getActiveSpan()?.spanContext();
logger.info({ trace_id: span?.traceId, span_id: span?.spanId, event: 'page_sync_started', pageId }, 'sync started');
```

## Incident readiness

Alerts map to user impact and SLO burn rate. Each links a dashboard, a runbook and an owner. On-call can move from alert to dashboard, trace, logs and the failing dependency within minutes.

## Rollout checklist

- [ ] SDK initialised at process start, with resource attributes
- [ ] Inbound, outbound and async propagation verified; no trace headers to third parties
- [ ] Log correlation enabled
- [ ] Retry and timeout attributes emitted
- [ ] Metrics exported and visualised; alerts link runbooks
- [ ] Redaction tested, for example with a planted sentinel secret
- [ ] Exporter failure and a full export queue proven not to change the request's outcome, authority decisions, stored state or recovery
