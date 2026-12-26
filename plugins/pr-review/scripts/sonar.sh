#!/usr/bin/env bash

SONAR_IMAGE=sonarsource/sonar-scanner-cli
sq_url=""; sq_auth=""; sq_scanner=""; sq_note=""; sq_running=0
sq_lock=""; sq_minted=""; sq_container=""

sonar_localhost() {
  printf '%s' "${1%/}" | sed -E 's#^(https?://)(127\.0\.0\.1|\[::1\]|host\.docker\.internal)(:|/|$)#\1localhost\3#'
}

sonar_find() {
  local cli=""
  sq_note=""; sq_running=0
  if [ "${PR_REVIEW_SONAR:-1}" = 0 ]; then sq_note="PR_REVIEW_SONAR=0"; return 1; fi
  if [ -z "${PR_REVIEW_SONAR_TOKEN:-}" ] && command -v sonar >/dev/null 2>&1; then
    cli=$(sonar auth status --format json 2>/dev/null </dev/null | jq -r 'select(.status == "connected") | .server // ""' 2>/dev/null || true)
    cli=$(sonar_localhost "$cli")
  fi
  sq_url=$(sonar_localhost "${PR_REVIEW_SONAR_URL:-}")
  if [ -z "$sq_url" ]; then
    case "$cli" in
      http://localhost|http://localhost[:/]*|https://localhost|https://localhost[:/]*) sq_url="$cli" ;;
      *) sq_url=http://localhost:9000 ;;
    esac
  fi
  if [ "$(curl -s -m 5 "$sq_url/api/system/status" 2>/dev/null | jq -r '.status // ""' 2>/dev/null)" != UP ]; then
    sq_note="no SonarQube server is running at $sq_url"; return 1
  fi
  sq_running=1

  if [ -n "${PR_REVIEW_SONAR_TOKEN:-}" ]; then sq_auth=token
  elif [ -n "$cli" ] && [ "$cli" = "$sq_url" ]; then sq_auth=cli
  else
    sq_note="SonarQube is running at $sq_url, but there is no login for it: run 'sonar auth login' or set PR_REVIEW_SONAR_TOKEN"; return 1
  fi

  if command -v sonar-scanner >/dev/null 2>&1; then sq_scanner=sonar-scanner
  elif command -v docker >/dev/null 2>&1 && docker image inspect "$SONAR_IMAGE" >/dev/null 2>&1; then sq_scanner=docker
  else
    sq_note="SonarQube is running at $sq_url, but no scanner is installed: install sonar-scanner or run 'docker pull $SONAR_IMAGE'"; return 1
  fi
}

sonar_api() {
  local method="$1" path="$2" p args
  shift 2
  if [ "$sq_auth" = cli ]; then
    args=(api "$method" "$path")
    if [ $# -gt 0 ]; then
      args+=(--data "$(jq -nc '[$ARGS.positional[] | capture("^(?<key>[^=]+)=(?<value>.*)$")] | from_entries' --args "$@")")
    fi
    sonar "${args[@]}" 2>/dev/null </dev/null
  else
    args=(-sf -m 60)
    for p in "$@"; do args+=(--data-urlencode "$p"); done
    printf 'header = "Authorization: Bearer %s"\n' "$PR_REVIEW_SONAR_TOKEN" | curl "${args[@]}" -K - "$sq_url$path"
  fi
}

sonar_cleanup() {
  if [ -n "$sq_container" ]; then docker rm -f "$sq_container" >/dev/null 2>&1 || true; sq_container=""; fi
  if [ -n "$sq_minted" ]; then sonar_api post /api/user_tokens/revoke "name=$sq_minted" >/dev/null || true; sq_minted=""; fi
  if [ -n "$sq_lock" ]; then rm -rf "$sq_lock"; sq_lock=""; fi
}

sonar_scan() {
  local out="$1" work="$home/sonar/$key" project="pr-review.$key" rc=0
  o_sonar=""; o_sonar_note=""
  echo null > "$out"
  if ! sonar_find; then
    if [ "$sq_running" = 1 ]; then o_sonar_note="$sq_note"; fi
    return 0
  fi
  sonar_run || rc=$?
  sonar_cleanup
  if [ "$rc" -ne 0 ]; then
    echo null > "$out"
    o_sonar=""
    o_sonar_note="the SonarQube scan failed: ${sq_note:-see $work/scan.log}"
  fi
}

sonar_run() {
  local deadline token files scanned task status page got total left
  deadline=$(( $(date +%s) + ${PR_REVIEW_SONAR_TIMEOUT:-600} ))
  sq_note=""

  gh pr diff "$number" -R "$owner_repo" 2>/dev/null > "$tmp/sonar.diff" || { sq_note="could not read the PR's diff"; return 1; }
  diff_ranges < "$tmp/sonar.diff" > "$tmp/sonar-ranges.json"
  files=$(jq -r '[ .[].path
      | select(test("(^|/)(tests?|__tests__|e2e|spec)/|\\.(test|spec|e2e-spec)\\.[^/.]+$|_test\\.[^/.]+$|(^|/)test_[^/]+\\.py$") | not)
      | select(test("[,*?\\\\]") | not) ] | unique | join(",")' "$tmp/sonar-ranges.json")
  [ -n "$files" ] || return 0
  scanned=$(jq -rn --arg f "$files" '$f | split(",") | length')

  until lock_take "$home/locks/sonar"; do
    if [ "$(date +%s)" -ge "$deadline" ]; then sq_note="timed out waiting for another scan"; return 1; fi
    sleep 2
  done
  sq_lock="$home/locks/sonar"

  mkdir -p "$work"
  rm -f "$work/report-task.txt"
  chmod 700 "$home/sonar"
  chmod 777 "$work"
  cat > "$work/project.properties" <<PROPS
sonar.projectKey=$project
sonar.projectName=pr-review $owner_repo#$number
sonar.sources=.
sonar.inclusions=$files
sonar.scm.disabled=true
sonar.java.binaries=.
sonar.javascript.node.maxspace=2048
PROPS

  if [ "$sq_auth" = cli ]; then
    sq_minted="pr-review-$key-$$-$(date +%s)"
    token=$(sonar_api post /api/user_tokens/generate "name=$sq_minted" type=GLOBAL_ANALYSIS_TOKEN \
      "expirationDate=$(jq -rn 'now + 172800 | strftime("%Y-%m-%d")')" | jq -r '.token // ""') || token=""
    if [ -z "$token" ]; then sq_minted=""; sq_note="could not create a scan token (the account needs the global 'Execute Analysis' permission)"; return 1; fi
  else
    token="$PR_REVIEW_SONAR_TOKEN"
  fi

  left=$((deadline - $(date +%s)))
  if [ "$left" -le 0 ]; then sq_note="timed out"; return 1; fi
  if ! sonar_scanner "$left" "$token" > "$work/scan.log" 2>&1; then
    sq_note="$(grep -m 1 'ERROR' "$work/scan.log" | cut -c1-200) (full log: $work/scan.log)"; return 1
  fi
  sq_container=""

  task=$(sed -n 's/^ceTaskId=//p' "$work/report-task.txt" 2>/dev/null)
  [ -n "$task" ] || { sq_note="the scanner left no report (full log: $work/scan.log)"; return 1; }
  while :; do
    status=$(sonar_api get "/api/ce/task?id=$task" | jq -r '.task.status // ""') || status=""
    case "$status" in
      SUCCESS) break ;;
      FAILED|CANCELED) sq_note="the server could not process the report ($status)"; return 1 ;;
    esac
    if [ "$(date +%s)" -ge "$deadline" ]; then sq_note="timed out waiting for the server to process the report"; return 1; fi
    sleep "${PR_REVIEW_SONAR_TICK:-2}"
  done

  : > "$tmp/sonar-issues.jsonl"
  page=1
  while [ "$page" -le 20 ]; do
    sonar_api get "/api/issues/search?components=$project&resolved=false&ps=500&p=$page" > "$tmp/sonar-page.json" &&
      jq -e '.issues | type == "array"' "$tmp/sonar-page.json" >/dev/null 2>&1 || { sq_note="could not read the issues"; return 1; }
    jq -c '.issues[]' "$tmp/sonar-page.json" >> "$tmp/sonar-issues.jsonl"
    got=$(jq '.issues | length' "$tmp/sonar-page.json"); total=$(jq '.paging.total // .total // 0' "$tmp/sonar-page.json")
    if [ "$got" -eq 0 ] || [ $((page * 500)) -ge "$total" ]; then break; fi
    page=$((page + 1))
  done
  jq -s --arg prefix "$project:" --argjson scanned "$scanned" --slurpfile r "$tmp/sonar-ranges.json" '
    def rank: {BLOCKER: 0, HIGH: 1, CRITICAL: 1, MEDIUM: 2, MAJOR: 2, LOW: 3, MINOR: 3}[.severity] // 4;
    [ .[] | select(.line != null)
      | (.component | ltrimstr($prefix)) as $path
      | (.textRange.startLine // .line) as $s | (.textRange.endLine // .line) as $e
      | ([ $r[0][] | select(.path == $path and .s <= $e and $s <= .e) ] | first) as $hunk
      | select($hunk != null)
      | { path: $path, line: ([$s, $hunk.s] | max), rule,
          severity: (.impacts[0].severity // .severity),
          quality: (.impacts[0].softwareQuality // .type),
          message: (.message | .[0:400]) } ]
    | sort_by(rank)
    | { files_scanned: $scanned, issues: .[0:50], not_shown: ([length - 50, 0] | max) }' \
    "$tmp/sonar-issues.jsonl" > "$out" || { sq_note="could not read the issues"; return 1; }
  o_sonar="SonarQube: $(jq '(.issues | length) + .not_shown' "$out") issue(s) on the changed lines, checked by the reviewer."
}

sonar_scanner() {
  local rc=0
  if [ "$sq_scanner" = sonar-scanner ]; then
    ( cd "$wt" && SONAR_TOKEN="$2" SONAR_HOST_URL="$sq_url" with_timeout "$1" sonar-scanner \
        "-Dproject.settings=$work/project.properties" "-Dsonar.projectBaseDir=$wt" \
        "-Dsonar.working.directory=$work/scannerwork" "-Dsonar.scanner.metadataFilePath=$work/report-task.txt" </dev/null ) || rc=$?
    rm -rf "$work/scannerwork"
    return "$rc"
  fi
  sq_container="pr-review-sonar-$$"
  SONAR_TOKEN="$2" with_timeout "$1" docker run --rm --pull never --name "$sq_container" \
    --add-host host.docker.internal:host-gateway \
    -e SONAR_TOKEN -e "SONAR_HOST_URL=$(printf '%s' "$sq_url" | sed -E 's#^(https?://)localhost(:|/|$)#\1host.docker.internal\2#')" \
    -v "$wt:/usr/src:ro" -v "$work:/scan" -v pr-review-sonar-cache:/opt/sonar-scanner/.sonar/cache \
    "$SONAR_IMAGE" -Dproject.settings=/scan/project.properties -Dsonar.projectBaseDir=/usr/src \
    -Dsonar.scanner.metadataFilePath=/scan/report-task.txt </dev/null
}

sonar_forget() {
  [ -d "$home/sonar/$key" ] || return 0
  if sonar_find; then sonar_api post /api/projects/delete "project=pr-review.$key" >/dev/null || true; fi
  rm -rf "$home/sonar/$key"
}
