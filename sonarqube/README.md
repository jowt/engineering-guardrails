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

Open: <http://localhost:9000> (the first start takes a minute or two; wait until the page loads before the first scan)

First login defaults:

- user: `admin`
- password: `admin` (must change on first login)

## Generate token

In SonarQube UI:

- My Account → Security → Generate Token

Set in terminal:

```bash
export SONAR_TOKEN='<token>'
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

- Give each target repo a tuned `sonar-project.properties`; `scripts/bootstrap-repo.sh --sonar` seeds it from `templates/sonar-project.properties.template`.
- SonarQube is a sensor; if you use its quality gate, apply it to new code only. Gate policy is in `workflow/tooling.md`.
- The Postgres credentials in `docker-compose.yml` are local-only defaults; do not expose this stack beyond localhost.
