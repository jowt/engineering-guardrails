#!/usr/bin/env bash
# Point a repository at these guardrails.
# Always regenerates ENGINEERING_STANDARDS.md (owned by the guardrails).
# Creates AGENTS.md, CLAUDE.md and sonar-project.properties only when absent,
# so repository-specific instructions are never overwritten.
set -euo pipefail

if [[ $# -lt 1 ]]; then
  echo "Usage: $0 <repo_path>"
  exit 1
fi

TARGET_REPO="$(cd "$1" && pwd)"
GUARDRAILS_REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TEMPLATES="$GUARDRAILS_REPO/templates"

render() {
  local template="$1" destination="$2"
  local escaped="${GUARDRAILS_REPO//&/\\&}"
  sed "s|__GUARDRAILS_REPO__|${escaped//|/\\|}|g" "$template" > "$destination"
}

create_if_absent() {
  local template="$1" name="$2"
  if [[ -e "$TARGET_REPO/$name" ]]; then
    echo "$name exists, left unchanged. Ensure it references ENGINEERING_STANDARDS.md."
  else
    render "$template" "$TARGET_REPO/$name"
    echo "Created $name."
  fi
}

render "$TEMPLATES/ENGINEERING_STANDARDS.md.template" "$TARGET_REPO/ENGINEERING_STANDARDS.md"
echo "Wrote ENGINEERING_STANDARDS.md."

create_if_absent "$TEMPLATES/AGENTS.md.template" AGENTS.md
create_if_absent "$TEMPLATES/CLAUDE.md.template" CLAUDE.md
create_if_absent "$TEMPLATES/sonar-project.properties.template" sonar-project.properties

echo "Bootstrapped standards in: $TARGET_REPO"
