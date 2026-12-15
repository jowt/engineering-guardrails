#!/usr/bin/env bash
# Points one or more repositories at these guardrails without overwriting anything they already have.
#
#   scripts/bootstrap-repo.sh [--hooks] [--sonar] <repo> [<repo>...]
#   scripts/bootstrap-repo.sh [--hooks] [--sonar] --siblings
#
#   --siblings  every git repository directly beside this one (a folder with a .git directory or file)
#   AGENTS.md   created from templates/AGENTS.md, or, if it exists, the guardrails section is added or refreshed
#   CLAUDE.md   created as "@AGENTS.md", or the line is added if missing
#   --hooks     copies scripts/hooks/ and .claude/settings.json where absent; reports differing copies, never overwrites
#   --sonar     copies the SonarQube properties template, if absent
#
# Safe to run again. The path to the guardrails is relative when the repositories are close, absolute otherwise.
set -euo pipefail

GUARDRAILS="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
with_hooks=false
with_sonar=false
with_siblings=false
repos=()
for arg in "$@"; do
    case "$arg" in
        --hooks) with_hooks=true ;;
        --sonar) with_sonar=true ;;
        --siblings) with_siblings=true ;;
        -*) echo "Unknown option: $arg" >&2; exit 1 ;;
        *) repos+=("$arg") ;;
    esac
done
if $with_siblings; then
    for dir in "$GUARDRAILS"/../*/; do
        [[ -e "$dir/.git" && ! "$dir" -ef "$GUARDRAILS" ]] && repos+=("${dir%/}")
    done
    [[ ${#repos[@]} -gt 0 ]] || { echo "No git repositories found beside $GUARDRAILS" >&2; exit 1; }
    echo "Found ${#repos[@]} sibling repositories."
fi
[[ ${#repos[@]} -gt 0 ]] || { sed -n '2,16p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'; exit 1; }

# Relative when the repositories sit near each other (so the link survives a moved parent folder), absolute otherwise.
relative_path() {
    python3 -c 'import os,sys; r=os.path.relpath(sys.argv[1], sys.argv[2]); print(r if r.count("..") <= 3 else sys.argv[1])' "$1" "$2"
}

# The template with the guardrails path filled in, literally (no sed metacharacters), optionally only the marked section.
render_template() {
    python3 - "$GUARDRAILS/templates/AGENTS.md" "$1" "${2:-all}" <<'PY'
import re, sys
template, path, part = sys.argv[1], sys.argv[2], sys.argv[3]
text = open(template).read().replace('{{GUARDRAILS}}', path)
if part == 'section':
    text = re.search(r'<!-- guardrails:start -->.*?<!-- guardrails:end -->', text, re.S).group(0) + '\n'
sys.stdout.write(text)
PY
}

install_agents_md() {
    local repo="$1" rel="$2" file="$1/AGENTS.md"
    if [[ ! -f "$file" ]]; then
        render_template "$rel" > "$file"
        echo "  created AGENTS.md (fill in Commands, Where things are, Constraints)"
    elif grep -q '<!-- guardrails:start -->' "$file"; then
        python3 - "$file" "$(render_template "$rel" section)" <<'PY'
import re, sys
path, section = sys.argv[1], sys.argv[2]
text = open(path).read()
text = re.sub(r'<!-- guardrails:start -->.*?<!-- guardrails:end -->', lambda _: section.strip(), text, flags=re.S)
open(path, 'w').write(text)
PY
        echo "  refreshed the guardrails section in AGENTS.md"
    else
        { echo; render_template "$rel" section; } >> "$file"
        echo "  added the guardrails section to the existing AGENTS.md"
    fi
}

install_claude_md() {
    local repo="$1" file="$1/CLAUDE.md"
    if [[ ! -e "$file" ]]; then
        echo '@AGENTS.md' > "$file"
        echo "  created CLAUDE.md"
    elif [[ "$file" -ef "$repo/AGENTS.md" ]]; then
        echo "  CLAUDE.md is the same file as AGENTS.md; left as is"
    elif ! grep -qx '@AGENTS.md' "$file"; then
        printf '\n@AGENTS.md\n' >> "$file"
        echo "  added @AGENTS.md to the existing CLAUDE.md"
    fi
}

# Files written by this script's earlier version point at pages that no longer exist. Report; don't edit them.
report_old_pointers() {
    local repo="$1" file
    for file in ENGINEERING_STANDARDS.md AGENT.md CLAUDE.md AGENTS.md; do
        [[ -f "$repo/$file" ]] || continue
        if grep -qE 'models\.txt|coding_guidelines_master\.md|doc_tree_template\.md|observability_otel_playbook\.md' "$repo/$file"; then
            echo "  $file points at retired guardrails pages (models.txt, coding_guidelines_master.md, ...): replace those lines by hand"
        fi
    done
}

# Copy a file only if the target lacks it; report a differing copy instead of overwriting it.
copy_if_absent() {
    local source="$1" target="$2"
    if [[ ! -e "$target" ]]; then
        cp "$source" "$target"
        echo "  created ${target#$3/}"
    elif ! cmp -s "$source" "$target"; then
        echo "  kept ${target#$3/} (differs from the guardrails copy; compare: diff '$source' '$target')"
    fi
}

install_hooks() {
    local repo="$1" name
    mkdir -p "$repo/scripts/hooks" "$repo/.claude"
    for name in after-edit.sh before-stop.sh remediation.txt check.env; do
        copy_if_absent "$GUARDRAILS/scripts/hooks/$name" "$repo/scripts/hooks/$name" "$repo"
    done
    copy_if_absent "$GUARDRAILS/templates/claude-settings.json" "$repo/.claude/settings.json" "$repo"
    echo "  set the commands in scripts/hooks/check.env; for Codex, add the hooks in workflow/tooling.md#hooks and trust them with /hooks"
}

for repo in "${repos[@]}"; do
    [[ -d "$repo" ]] || { echo "Not a directory: $repo" >&2; exit 1; }
    repo="$(cd "$repo" && pwd)"
    [[ "$repo" == "$GUARDRAILS" ]] && continue
    rel="$(relative_path "$GUARDRAILS" "$repo")"

    echo "$repo"
    install_agents_md "$repo" "$rel"
    install_claude_md "$repo"
    report_old_pointers "$repo"
    $with_hooks && install_hooks "$repo"
    $with_sonar && copy_if_absent "$GUARDRAILS/templates/sonar-project.properties.template" "$repo/sonar-project.properties" "$repo"
done

echo "Done: ${#repos[@]} repositories."
