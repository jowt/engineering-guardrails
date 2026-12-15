#!/usr/bin/env bash
# Before an agent reports done: run the full check on the working state. If it fails, the agent keeps
# working with the failure as its next instruction. A state that already passed is not checked again,
# so a turn with no changes costs nothing, but a commit made since the last pass is checked. After
# MAX_RETRIES failed continuations the agent is let go, told to report the failure. Works for Claude
# Code and Codex. Compatible with macOS bash 3.2.
set -uo pipefail
MAX_RETRIES=3

input="$(cat)"
root="$(git rev-parse --show-toplevel 2>/dev/null)" || exit 0
cd "$root" || exit 0
# shellcheck source=/dev/null
source scripts/hooks/check.env

state_dir="$(git rev-parse --absolute-git-dir)/guardrails"
mkdir -p "$state_dir"

is_continuation() {
    python3 -c 'import json,sys; sys.exit(0 if json.loads(sys.stdin.read() or "{}").get("stop_hook_active") else 1)' <<<"$input" 2>/dev/null ||
        grep -qE '"stop_hook_active"[[:space:]]*:[[:space:]]*true' <<<"$input"
}

# The whole working state (commits, staged, unstaged and untracked files) as one tree hash.
working_state() {
    local index; index="$(mktemp)"
    cp "$(git rev-parse --absolute-git-dir)/index" "$index" 2>/dev/null || rm -f "$index"
    GIT_INDEX_FILE="$index" git add -A >/dev/null 2>&1 && GIT_INDEX_FILE="$index" git write-tree 2>/dev/null
    rm -f "$index"
}

state="$(working_state)"
if [[ -n "$state" && "$state" == "$(cat "$state_dir/last-pass" 2>/dev/null)" ]]; then
    exit 0
fi

if output="$(bash -c "$FULL_CHECK" 2>&1)"; then
    [[ -n "$state" ]] && echo "$state" >"$state_dir/last-pass"
    rm -f "$state_dir/failures"
    exit 0
fi

failures=0
is_continuation && failures="$(cat "$state_dir/failures" 2>/dev/null || echo 0)"
failures=$((failures + 1))

if [[ $failures -gt $MAX_RETRIES ]]; then
    rm -f "$state_dir/failures"
    echo "before-stop hook: the full check still fails after $MAX_RETRIES attempts; letting the agent stop." >&2
    exit 0
fi
echo "$failures" >"$state_dir/failures"

{
    echo "The full check failed ($FULL_CHECK). Fix the cause, then finish."
    echo "If you can't fix it, stop and report the failure with this output; don't weaken checks or tests."
    echo "$output" | tail -80
} >&2
exit 2
