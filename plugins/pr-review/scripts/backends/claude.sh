#!/usr/bin/env bash

backend_parse_hook() {
  printf '%s' "$1" | jq -c '{
    command: (.tool_input.command // ""),
    session_id: (.session_id // ""),
    cwd: (.cwd // ""),
    response: (.tool_response // null)
  }' 2>/dev/null
}

backend_hook_reply() { :; }

backend_resolve_origin() {
  local sid="$1"
  claude agents --json 2>/dev/null |
    jq -r --arg id "$sid" '[.[] | select(.sessionId == $id) | .name // ""][0] // ""' 2>/dev/null || true
}

backend_reviewer_prompt() {
  printf '/pr-review:review tool=%s' "$2"
}

backend_run_reviewer() {
  local wt="$1" plugin_root="$2" prr="$3" prompt="$4" resume_id="$5" out_json="$6" out_err="$7"
  local args=(
    -p --restricted --strict-mcp-config --output-format json --permission-mode dontAsk
    --plugin-dir "$plugin_root" --tools "Read,Glob,Grep,Bash,Write,Edit,Skill"
  )
  [ -d "$HOME/.claude/skills" ] && args+=(--add-dir "$HOME/.claude/skills")
  [ -n "${PR_REVIEW_MODEL:-}" ] && args+=(--model "$PR_REVIEW_MODEL")
  [ -n "${PR_REVIEW_EFFORT:-}" ] && args+=(--effort "$PR_REVIEW_EFFORT")
  [ -n "${PR_REVIEW_MAX_BUDGET_USD:-}" ] && args+=(--max-budget-usd "$PR_REVIEW_MAX_BUDGET_USD")
  [ -n "$resume_id" ] && args+=(--resume "$resume_id")
  args+=(
    --allowedTools "Read" "Glob" "Grep" "Skill" "Edit(//$wt/.pr-review/**)"
    "Bash($prr context)" "Bash($prr diff)" "Bash($prr diff --since)" "Bash($prr diff --names)"
    "Bash($prr log)" "Bash($prr log --since)" "Bash($prr submit)"
  )
  ( cd "$wt" && with_timeout "${PR_REVIEW_TIMEOUT:-1800}" claude "${args[@]}" -- "$prompt" \
      < /dev/null > "$out_json" 2> "$out_err" ) || return 1
  [ "$(jq -r '.is_error // false' "$out_json" 2>/dev/null)" = false ]
}

backend_session_id() {
  jq -r '.session_id // ""' "$1" 2>/dev/null || true
}

backend_deliver() {
  die "claude backend delivers messages via SendMessage from the listener skill"
}
