#!/usr/bin/env bash
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"

fail=0
section() { printf '\n==> %s\n' "$1"; }

section "JSON syntax"
while IFS= read -r f; do
  if ! jq empty "$f" 2>/dev/null; then
    printf 'FAIL: invalid JSON in %s\n' "$f"
    fail=1
  fi
done < <(find .claude-plugin plugins -name '*.json' -not -path '*/tests/*' | sort)
echo "JSON syntax OK"

section "terse parity & hook smoke test"
terse_body="$(awk 'NR == 1 && /^---$/ { in_fm = 1; next }
                   in_fm && /^---$/ { in_fm = 0; next }
                   !in_fm' plugins/terse/claude/output-styles/terse.md | sed '/./,$!d')"
agents_body="$(sed '/./,$!d' plugins/terse/rules/AGENTS.md)"
if [ "$terse_body" != "$agents_body" ]; then
  echo "FAIL: plugins/terse/claude/output-styles/terse.md body differs from plugins/terse/rules/AGENTS.md"
  fail=1
else
  echo "terse.md matches rules/AGENTS.md"
fi

hook_out="$(printf '{}' | plugins/terse/claude/subagent-context.sh)"
if ! printf '%s' "$hook_out" | jq -e '.hookSpecificOutput.hookEventName == "SubagentStart" and (.hookSpecificOutput.additionalContext | length > 0)' >/dev/null; then
  echo "FAIL: terse subagent-context.sh returned invalid output"
  fail=1
else
  echo "terse subagent-context.sh OK"
fi

section "Pi manifests"
for pkg in plugins/*/package.json; do
  dir="$(dirname "$pkg")"
  while IFS= read -r rel; do
    if [ ! -e "$dir/$rel" ]; then
      printf 'FAIL: %s references missing path %s\n' "$pkg" "$rel"
      fail=1
    fi
  done < <(jq -r '(.pi.skills // [])[], (.pi.extensions // [])[], (.pi.prompts // [])[], (.pi.themes // [])[]' "$pkg")
done
echo "Pi manifests OK"

if command -v agy >/dev/null 2>&1; then
  section "Antigravity plugin validation"
  for manifest in plugins/*/.antigravity-plugin/plugin.json; do
    dir="$(dirname "$(dirname "$manifest")")"
    agy plugin validate --strict "$dir" || fail=1
  done
else
  echo "Skipping agy plugin validate (agy not in PATH)"
fi

if command -v claude >/dev/null 2>&1; then
  section "Claude Code plugin validation"
  claude plugin validate . || fail=1
  for manifest in plugins/*/.claude-plugin/plugin.json; do
    dir="$(dirname "$(dirname "$manifest")")"
    claude plugin validate "$dir" || fail=1
  done
else
  echo "Skipping claude plugin validate (claude not in PATH)"
fi

section "Plugin test suites"
for runner in plugins/*/tests/run.sh; do
  [ -x "$runner" ] || continue
  "$runner" || fail=1
done

exit "$fail"
