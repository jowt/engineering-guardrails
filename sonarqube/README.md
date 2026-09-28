# Local SonarQube (One-Stop Quality Gate)

Use this setup to analyze any repository for:

- code smells
- security hotspots/issues
- duplicated code
- maintainability and reliability concerns

## Prerequisites

- Docker Desktop running
- `sonar-scanner` installed (`brew install sonar-scanner`)

## Start SonarQube

```bash
./scripts/sonar-up.sh
```

Open: <http://localhost:9000>

First login defaults:

- user: `admin`
- password: `admin` (must change on first login)

## Generate token

In SonarQube UI:

- My Account → Security → Generate Token

Set in terminal:

```bash
export SONAR_TOKEN=<token>
```

## Scan any repository

```bash
./scripts/scan-repo.sh ~/repos/my-service my-service
```

If the target repo has a `sonar-project.properties`, the scan uses its source, test and exclusion layout; otherwise it scans the whole repo with default exclusions. Set `SONAR_HOST_URL` to use a server other than `http://localhost:9000`.

## Stop SonarQube

```bash
./scripts/sonar-down.sh
```

## Notes

- Give each target repo a tuned `sonar-project.properties`; `scripts/bootstrap-repo.sh` seeds it from `templates/sonar-project.properties.template`.
- Gate policy (what blocks) lives in `docs/quality_gates_and_ratchets.md`.
- The Postgres credentials in `docker-compose.yml` are local-only defaults; do not expose this stack beyond localhost.
