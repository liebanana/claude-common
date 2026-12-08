#!/usr/bin/env bash
# meta: id=inbound-prs kind=script group="Contribute back" status=ready tags=review,pr,maintenance,security intent="List open PRs to claude-common with mergeability, CI and a safety-scan verdict (feeds the inbound-PR SessionStart hook)"
# inbound-prs.sh — what other projects/agents sent to claude-common, and whether each PR looks safe.
#   scripts/inbound-prs.sh            # refresh: query gh, scan every open PR diff, write state/inbound-prs.json, print table
#   scripts/inbound-prs.sh --summary  # short block for a SessionStart hook; uses the cache if younger than
#                                     # INBOUND_MAX_AGE_MIN (default 60), else refreshes first
# Verdict per PR: clean (scan found nothing) | flagged:<classes> | scan-error. Mergeability and CI come from
# GitHub as-is; CI failing for billing reasons shows as "ci:failure" and is NOT a code verdict.
# Read-only: never merges, comments or pushes. The review-inbound-prs skill acts on the result.
# Env: GH_BIN (default gh), CLAUDE_COMMON_MANIFEST (private_terms for the scan), INBOUND_MAX_AGE_MIN.
set -uo pipefail
export PATH="$HOME/.local/bin:/usr/local/bin:/usr/bin:/bin:$PATH"
COMMON="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
GH="${GH_BIN:-gh}"; CACHE="$COMMON/state/inbound-prs.json"; MODE=refresh
case "${1:-}" in --summary) MODE=summary ;; -h|--help) sed -n '3,10p' "$0"; exit 0 ;; "") ;; *) echo "unknown arg: $1" >&2; exit 2 ;; esac
mkdir -p "$COMMON/state"

refresh() {
  local list tmp n diff scan
  list="$(cd "$COMMON" && timeout 30 "$GH" pr list --state open --limit 50 \
    --json number,title,headRefName,createdAt,mergeable,statusCheckRollup </dev/null)" || return 1
  tmp="$(mktemp)"; echo '[]' > "$tmp"
  for n in $(jq -r '.[].number' <<<"$list"); do
    if diff="$(cd "$COMMON" && timeout 60 "$GH" pr diff "$n" </dev/null)"; then
      scan="$(python3 "$COMMON/scripts/pr-safety-scan.py" --json <<<"$diff")"
      [ -n "$scan" ] || scan='{"error":true}'
    else
      scan='{"error":true}'
    fi
    jq --argjson pr "$(jq --argjson n "$n" '.[]|select(.number==$n)' <<<"$list")" --argjson scan "$scan" \
      '. + [$pr + {scan: $scan}]' "$tmp" > "$tmp.n" && mv "$tmp.n" "$tmp"
  done
  jq --arg at "$(date -Iseconds)" '{refreshed: $at, prs: [ .[] | {
      number, title, branch: .headRefName, opened: .createdAt[:10], mergeable,
      ci: ([.statusCheckRollup[]?.conclusion // empty] | unique | join(",")),
      verdict: (if .scan.error then "scan-error"
                elif (.scan.findings|length)==0 then "clean"
                else "flagged:" + ([.scan.findings[].class]|unique|join(",")) end),
      findings: (.scan.findings // [])[:20] } ]}' "$tmp" > "$CACHE.tmp" && mv "$CACHE.tmp" "$CACHE"
  rm -f "$tmp"
}

fresh() { [ -f "$CACHE" ] && [ -n "$(find "$CACHE" -mmin -"${INBOUND_MAX_AGE_MIN:-60}" 2>/dev/null)" ]; }

if [ "$MODE" = refresh ] || ! fresh; then refresh || { echo "inbound-prs: gh query failed" >&2; [ -f "$CACHE" ] || exit 1; }; fi

if [ "$MODE" = summary ]; then
  jq -r '.prs as $p | if ($p|length)==0 then empty else
    "claude-common inbound PRs (\($p|length) open; checked \(.refreshed[:16])): "
    + "\([$p[]|select(.verdict=="clean" and .mergeable=="MERGEABLE")]|length) clean+mergeable, "
    + "\([$p[]|select(.verdict|startswith("flagged"))]|length) flagged, "
    + "\([$p[]|select(.mergeable=="CONFLICTING")]|length) conflicting.",
    ($p[] | "  #\(.number) [\(.verdict) | \(.mergeable) | ci:\(if .ci=="" then "none" else .ci end)] \(.title[:70])"),
    "Review them with the review-inbound-prs skill (scan + tests + generality check; merges only what passes)."
  end' "$CACHE"
else
  jq -r '.prs[] | "#\(.number)\t\(.opened)\t\(.mergeable)\tci:\(if .ci=="" then "none" else .ci end)\t\(.verdict)\t\(.title[:60])"' "$CACHE"
fi
