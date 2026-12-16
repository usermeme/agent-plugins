#!/usr/bin/env bash
# PreToolUse guard for headless Antigravity pr-review reviewers.
# Inert unless PR_REVIEW_GUARD_WT and PR_REVIEW_GUARD_PRR are set (exported only by ctl.sh
# when spawning `agy -p`). Enforces the same security box as Claude's `--restricted` +
# `--allowedTools`: read-only inside the worktree, write only to `.pr-review/actions.json`,
# and run only the seven exact `prr.sh` commands.
set -u

wt="${PR_REVIEW_GUARD_WT:-}"
prr="${PR_REVIEW_GUARD_PRR:-}"
if [ -z "$wt" ] || [ -z "$prr" ]; then
  cat >/dev/null
  printf '{"decision":"allow"}\n'
  exit 0
fi

input=$(cat)
deny() {
  jq -nc --arg r "$1" '{decision: "deny", reason: $r}'
  exit 0
}
allow() {
  printf '{"decision":"allow"}\n'
  exit 0
}

tool=$(printf '%s' "$input" | jq -r '.toolCall.name // ""' 2>/dev/null) || deny "unreadable hook payload"

case "$tool" in
  read_file|view_file|view_file_outline|view_code_item|grep_search|find_by_name|list_dir)
    allow
    ;;
  write_file|edit_file)
    target=$(printf '%s' "$input" | jq -r '.toolCall.args.Path // .toolCall.args.TargetFile // ""' 2>/dev/null)
    allowed="$wt/.pr-review/actions.json"
    if [ "$target" = "$allowed" ] || [ "$target" = ".pr-review/actions.json" ]; then
      allow
    fi
    deny "pr-review reviewer may only write $allowed"
    ;;
  run_command)
    cmd=$(printf '%s' "$input" | jq -r '.toolCall.args.CommandLine // ""' 2>/dev/null)
    case "$cmd" in
      "$prr context"|"$prr diff"|"$prr diff --since"|"$prr diff --names"|"$prr log"|"$prr log --since"|"$prr submit")
        allow
        ;;
      *)
        deny "pr-review reviewer may only run exact prr.sh subcommands (context, diff, log, submit)"
        ;;
    esac
    ;;
  *)
    deny "tool '$tool' is not allowed during unattended pr-review"
    ;;
esac
