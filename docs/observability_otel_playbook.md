# Observability Playbook (OpenTelemetry)

Every service emits correlated traces, metrics and structured logs. Telemetry is a side channel: it must never change decisions, authority, persistence or recovery.

## Rules

- **Isolate telemetry.** Export through a bounded, no-throw port; exporter failure or backpressure drops telemetry, never work.
- **Set resource attributes at start-up:** `service.name`, `service.version`, `deployment.environment`, `service.namespace` where applicable.
- **Propagate W3C Trace Context** (`traceparent`, `tracestate`) inbound and outbound; carry it in message metadata across queues and restore it before consumer spans. Generate a root trace at ingress if none arrives.
- **Name spans by operation** (`http GET /tasks`, `db select task`, `sync page`) and add semantic attributes (`http.route`, `http.response.status_code`, `db.system`, `retry.count`, `timeout.ms`).
- **Record errors** with `span.recordException(error)`, error status, and a typed `error.code` attribute.
- **Correlate logs:** structured JSON with `timestamp`, `severity`, `message`, `trace_id`, `span_id` and service metadata.
- **Metrics:** RED (rate, errors, duration histogram) for services, USE (utilisation, saturation, errors) for components. Report p50/p95/p99 and max plus queue depth so averages cannot hide stalls.
- **Sample deliberately:** document the policy per environment; always keep error traces, latency outliers and critical workflows.
- **Protect data:** never emit secrets or PII; sanitise statements and payloads; keep high-cardinality values (user IDs) out of metric labels.
- **Keep hot paths cheap:** no synchronous logging or exporter I/O on latency-critical paths.

```ts
const span = trace.getActiveSpan()?.spanContext();
logger.info(
  { trace_id: span?.traceId, span_id: span?.spanId, operation: "syncPage", pageId },
  "sync started",
);
```

## Incident readiness

Alerts map to user impact and SLO burn rate, and link a dashboard, a runbook and an owner. On-call can traverse alert, dashboard, trace, logs and failing dependency within minutes.

## Rollout checklist

- [ ] SDK initialised at process start with resource attributes
- [ ] Inbound, outbound and async propagation verified
- [ ] Log correlation enabled
- [ ] Retry and timeout attributes emitted
- [ ] Metrics exported and visualised; alerts link runbooks
- [ ] Redaction tests in place
- [ ] Exporter failure proven not to affect the request path
