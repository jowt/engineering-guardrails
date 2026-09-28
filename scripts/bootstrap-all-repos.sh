#!/usr/bin/env bash
# Bootstrap every git repository that is a sibling of this guardrails repository.
# Skips non-repositories (node_modules, worktree containers) and hidden directories.
set -euo pipefail

GUARDRAILS_REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ROOT_REPOS="${1:-$(dirname "$GUARDRAILS_REPO")}"
BOOTSTRAP_SCRIPT="$GUARDRAILS_REPO/scripts/bootstrap-repo.sh"

for dir in "$ROOT_REPOS"/*/; do
  dir="${dir%/}"
  name="$(basename "$dir")"
  [[ "$dir" == "$GUARDRAILS_REPO" || "$name" == .* ]] && continue
  [[ -e "$dir/.git" ]] || continue

  echo "Bootstrapping $name"
  "$BOOTSTRAP_SCRIPT" "$dir"
done

echo "Done. Repositories under $ROOT_REPOS point at $GUARDRAILS_REPO."
