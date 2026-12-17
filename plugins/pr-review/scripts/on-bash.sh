#!/usr/bin/env bash
# PostToolUse(Bash / run_command) hook, active in every Claude Code or Antigravity session.
# When a session runs `git push` or `gh pr create`, it appends one line to the push log:
# which session, which checkout, which branch and which commit.
#
# The log answers two questions for ctl.sh: which session should hear about review
# comments on a PR, and was this commit pushed by a session or by hand. It never starts a
# review; only GitHub's own state does that. So a wrong or stale line can't cause a round.
#
# Contract: never block or fail the session. No network calls, always exit 0.
set -u
here=$(cd "$(dirname "$0")" && pwd)
. "$here/backends/factory.sh"

explicit_backend=""
if [ "${1:-}" = "--backend" ] && [ $# -ge 2 ]; then
  explicit_backend="$2"
fi

input=$(cat)
load_backend "${explicit_backend:-$(detect_hook_backend "$input")}" 2>/dev/null || exit 0
finish() { backend_hook_reply; exit 0; }

field() { printf '%s' "$1" | jq -r "$2" 2>/dev/null; }
normalized=$(backend_parse_hook "$input") || finish
[ -n "$normalized" ] || finish

parsed=$(printf '%s' "$normalized" | jq -c -f "$here/hook-parse.jq" 2>/dev/null) || finish
[ -n "$parsed" ] || finish

cwd=$(field "$normalized" '.cwd // ""')
session_id=$(field "$normalized" '.session_id // ""')
agent="$backend"
kind=$(field "$parsed" .type)
cd_to=$(field "$parsed" .cd)
git_c=$(field "$parsed" .git_c)

# Where the command really ran: the session's folder, then `cd <dir>`, then `git -C <dir>`.
# A session often pushes to a repo it was not started in.
resolve() {
  case "$2" in
    "")    printf '%s' "$1" ;;
    "~")   printf '%s' "$HOME" ;;
    "~/"*) printf '%s' "$HOME/${2#\~/}" ;;
    /*)    printf '%s' "$2" ;;
    *)     printf '%s' "$1/$2" ;;
  esac
}
case "$cd_to$git_c" in *'$'*|*'`'*) cd_to=""; git_c="" ;; esac   # can't expand variables here
dir=$(resolve "$(resolve "$cwd" "$cd_to")" "$git_c")
[ -d "$dir" ] || dir="$cwd"

# The reviewer's own worktree is never the author of anything.
case "$cwd/ $dir/" in *"/.claude/worktrees/pr-review-"*) finish ;; esac

pr_url=""
if [ "$kind" = pr-create ]; then
  pr_url=$(field "$normalized" '[.response | .. | strings] | join("\n")' |
           grep -oE 'https://github\.com/[^/[:space:]]+/[^/[:space:]]+/pull/[0-9]+' | tail -1)
fi

top=""; branch=""; head_sha=""; repos="[]"
if [ -n "$dir" ] && top=$(git -C "$dir" rev-parse --show-toplevel 2>/dev/null); then
  branch=$(git -C "$top" symbolic-ref --short -q HEAD 2>/dev/null)
  head_sha=$(git -C "$top" rev-parse --verify -q HEAD 2>/dev/null)
  # Every remote, as owner/repo: with a fork, the PR's repo is not `origin`.
  repos=$(git -C "$top" remote -v 2>/dev/null | awk '{print $2}' | sort -u | tr 'A-Z' 'a-z' |
          sed -E 's#\.git$##; s#/$##; s#^.*[:/]([^/:]+/[^/]+)$#\1#' | jq -R . 2>/dev/null | jq -cs 'unique' 2>/dev/null)
else
  top=""
fi
[ -n "$top" ] || [ -n "$pr_url" ] || finish

home="${PR_REVIEW_HOME:-$HOME/.claude/pr-review}"
mkdir -p "$home" 2>/dev/null || finish
line=$(jq -nc --arg type "$kind" --arg session_id "$session_id" --arg agent "$agent" --arg dir "$top" \
  --argjson repos "${repos:-[]}" --arg branch "$branch" --arg head_sha "$head_sha" \
  --arg pr_url "$pr_url" --argjson at "$(date +%s)" \
  '{type: $type, session_id: $session_id, agent: $agent, dir: $dir, repos: $repos, branch: $branch,
    head_sha: $head_sha, pr_url: $pr_url, at: $at}' 2>/dev/null) || finish
# One short line per append, so concurrent hooks can't interleave.
printf '%s\n' "$line" >> "$home/pushes.jsonl"
finish
