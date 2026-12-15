#!/usr/bin/env bash
set -euo pipefail

if [[ $# -lt 2 ]]; then
  echo "Usage: $0 <repo_path> <project_key> [project_name]"
  echo "Example: $0 ~/repos/my-service my-service"
  exit 1
fi

REPO_PATH="$(cd "$1" 2>/dev/null && pwd)" || { echo "Error: repo path not found: $1"; exit 1; }
PROJECT_KEY="$2"
PROJECT_NAME="${3:-$PROJECT_KEY}"

if [[ ! -d "$REPO_PATH" ]]; then
  echo "Error: repo path not found: $REPO_PATH"
  exit 1
fi

if [[ -z "${SONAR_TOKEN:-}" ]]; then
  echo "Error: SONAR_TOKEN is not set."
  echo "Generate token in SonarQube UI (My Account -> Security), then:"
  echo "export SONAR_TOKEN='<your token>'"
  exit 1
fi

if ! command -v sonar-scanner >/dev/null 2>&1; then
  echo "Error: sonar-scanner is not installed."
  echo "Install with Homebrew: brew install sonar-scanner"
  exit 1
fi

cd "$REPO_PATH"

DEFAULT_EXCLUSIONS="**/node_modules/**,**/dist/**,**/build/**,**/coverage/**,**/.next/**,**/.turbo/**,**/*.min.js,**/*.d.ts"
LAYOUT_ARGS=()
if [[ -f sonar-project.properties ]]; then
  echo "Using layout from $REPO_PATH/sonar-project.properties"
else
  echo "No sonar-project.properties; scanning the whole repository with default exclusions"
  LAYOUT_ARGS=(-Dsonar.sources=. -Dsonar.exclusions="$DEFAULT_EXCLUSIONS" -Dsonar.sourceEncoding="UTF-8")
fi

# sonar-scanner reads SONAR_TOKEN from the environment, so the token never appears in the process list.
# The key and name given here override those in sonar-project.properties.
# Add -Dsonar.qualitygate.wait=true to make the scan fail when the server's quality gate fails.
echo "Running Sonar scan for $PROJECT_KEY on $REPO_PATH"

sonar-scanner \
  -Dsonar.projectKey="$PROJECT_KEY" \
  -Dsonar.projectName="$PROJECT_NAME" \
  -Dsonar.projectBaseDir="$REPO_PATH" \
  -Dsonar.host.url="${SONAR_HOST_URL:-http://localhost:9000}" \
  ${LAYOUT_ARGS[@]+"${LAYOUT_ARGS[@]}"}

echo "Scan complete. Review at ${SONAR_HOST_URL:-http://localhost:9000}/dashboard?id=$PROJECT_KEY"
