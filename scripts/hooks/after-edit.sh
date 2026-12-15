#!/usr/bin/env bash
# After an agent edits files: run the fast check on the changed files. A failure goes back to the agent
# (exit 2, stderr) with guidance for the rules agents tend to "fix" badly; warnings go back as context
# without blocking. Works for Claude Code and Codex: changed files come from git, not from either
# agent's event fields. Compatible with macOS bash 3.2.
set -uo pipefail
cat >/dev/null # the event JSON is not needed

root="$(git rev-parse --show-toplevel 2>/dev/null)" || exit 0
cd "$root" || exit 0
# shellcheck source=/dev/null
source scripts/hooks/check.env

# Staged, modified and untracked files; NUL-delimited so any file name survives; works before the first commit.
listing="$(mktemp)"
trap 'rm -f "$listing"' EXIT
if ! { git diff -z --name-only --cached && git ls-files -z --modified --others --exclude-standard; } >"$listing" 2>/dev/null; then
    echo "after-edit hook: could not list changed files (git failed); the fast check did not run." >&2
    exit 2
fi

changed=()
while IFS= read -r -d '' file; do
    [[ -f "$file" ]] || continue
    [[ "$file" =~ $FAST_FILES ]] || continue
    for seen in "${changed[@]+"${changed[@]}"}"; do [[ "$seen" == "$file" ]] && continue 2; done
    changed+=("$file")
done <"$listing"
[[ ${#changed[@]} -eq 0 ]] && exit 0

output="$(bash -c "$FAST_CHECK" fast-check "${changed[@]}" 2>&1)"
status=$?

guidance() {
    while IFS=$'\t' read -r rule advice; do
        [[ -z "$rule" || "$rule" == \#* ]] && continue
        grep -qE -- "(^|[^-[:alnum:]])${rule}([^-[:alnum:]]|$)" <<<"$output" && echo "- $rule: $advice"
    done <scripts/hooks/remediation.txt
}

if [[ $status -ne 0 ]]; then
    {
        echo "$output" | tail -60
        echo
        echo "Guidance:"
        guidance
        echo "- Fix the cause. Don't disable the rule, suppress the warning or weaken a test."
    } >&2
    exit 2
fi

# Passed with warnings (sensors): pass them on as context, without blocking.
if grep -qi 'warn' <<<"$output"; then
    context="$(printf 'The fast check passed with warnings. These are sensors: look, then judge; do not split code to silence them.\n%s\n%s' \
        "$(echo "$output" | grep -i 'warn' | head -20)" "$(guidance)")"
    python3 -c 'import json,sys; print(json.dumps({"hookSpecificOutput": {"hookEventName": "PostToolUse", "additionalContext": sys.argv[1]}}))' "$context" 2>/dev/null
fi
exit 0
