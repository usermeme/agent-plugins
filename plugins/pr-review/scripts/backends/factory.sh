#!/usr/bin/env bash

backends_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

detect_backend() {
  if [ -n "${PR_REVIEW_BACKEND:-}" ]; then
    printf '%s' "$PR_REVIEW_BACKEND"
  elif [ -n "${ANTIGRAVITY_CONVERSATION_ID:-}" ] || [ -n "${ANTIGRAVITY_AGENT:-}" ]; then
    printf 'agy'
  else
    printf 'claude'
  fi
}

detect_hook_backend() {
  if [ "$(printf '%s' "$1" | jq -r 'if .conversationId then "1" else "" end' 2>/dev/null)" = 1 ]; then
    printf 'agy'
  else
    printf 'claude'
  fi
}

backend_for_origin() {
  local prefix="${1%%:*}"
  if [ "$prefix" != "$1" ] && [ -f "$backends_dir/$prefix.sh" ]; then
    printf '%s' "$prefix"
  else
    detect_backend
  fi
}

load_backend() {
  local name="${1:-$(detect_backend)}"
  case "$name" in
    *[!a-z0-9-]*|"")
      echo "pr-review: invalid backend name: $name" >&2
      return 1
      ;;
  esac
  local file="$backends_dir/$name.sh"
  if [ ! -f "$file" ]; then
    echo "pr-review: unknown backend: $name" >&2
    return 1
  fi
  backend="$name"
  . "$file"
}
