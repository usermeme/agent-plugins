#!/usr/bin/env bash

backend_parse_hook() {
  printf '%s' "$1" | jq -c '{
    command: (.toolCall.args.CommandLine // ""),
    session_id: (.conversationId // ""),
    cwd: (.cwd // ""),
    response: null
  }' 2>/dev/null
}

backend_hook_reply() {
  printf '{}\n'
}

backend_resolve_origin() {
  local sid="$1"
  [ "$sid" = "${ANTIGRAVITY_CONVERSATION_ID:-}" ] && return 0
  printf 'agy:%s' "$sid"
}

backend_reviewer_prompt() {
  printf 'Load and follow %s/skills/review/SKILL.md with argument tool=%s' "$1" "$2"
}

backend_run_reviewer() {
  local wt="$1" plugin_root="$2" prr="$3" prompt="$4" resume_id="$5" out_json="$6" out_err="$7"
  local args=(
    -p --output-format json --sandbox --dangerously-skip-permissions
    --print-timeout "${PR_REVIEW_TIMEOUT:-1800}s"
  )
  [ -n "${PR_REVIEW_MODEL:-}" ] && args+=(--model "$PR_REVIEW_MODEL")
  [ -n "${PR_REVIEW_EFFORT:-}" ] && args+=(--effort "$PR_REVIEW_EFFORT")
  [ -n "$resume_id" ] && args+=(--resume "$resume_id")
  ( cd "$wt" && PR_REVIEW_GUARD_WT="$wt" PR_REVIEW_GUARD_PRR="$prr" \
      with_timeout "${PR_REVIEW_TIMEOUT:-1800}" agy "${args[@]}" -- "$prompt" \
      < /dev/null > "$out_json" 2> "$out_err" ) || return 1
  [ "$(jq -r '.is_error // false' "$out_json" 2>/dev/null)" = false ]
}

backend_session_id() {
  jq -r '.session_id // .conversationId // .conversation_id // ""' "$1" 2>/dev/null || true
}

backend_deliver() {
  local cid="${1#agy:}" msg="$2"
  [ -n "$cid" ] || die "empty conversation id"
  if [ "$cid" = "${ANTIGRAVITY_CONVERSATION_ID:-}" ]; then
    die "refusing to deliver to the listener's own conversation"
  fi
  with_timeout "${PR_REVIEW_DELIVER_TIMEOUT:-600}" \
    agy -p --resume "$cid" --mode auto -- "$msg" < /dev/null
}
