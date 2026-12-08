#!/usr/bin/env bash
# pr-safety-scan.py: added-line parsing, each finding class, allowlists, generated-file skip, exit codes.
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; ROOT_REPO="$(cd "$HERE/.." && pwd)"
. "$HERE/lib/assert.sh"
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
cat > "$T/reg.json" <<'EOF'
{"root":"~/x","exclude":[],"consumers":[],"private_terms":["acme-secret-project","Widgetco"],"allow_terms":["octo/public-repo"]}
EOF
scan() { python3 "$ROOT_REPO/scripts/pr-safety-scan.py" --registry "$T/reg.json" 2>/dev/null; }

clean=$'diff --git a/a.md b/a.md\n+++ b/a.md\n@@ -0,0 +1,4 @@\n+**Token / effectiveness angle:** n/a\n+clone octo/public-repo\n+commit 2dbc4c8a1b2c3d4e5f60718293a4b5c6d7e8f901 by noreply@anthropic.com\n+API_KEY=${API_KEY}\n-removed line /home/alice/secret is ignored'
out="$(printf '%s\n' "$clean" | scan)"; rc=$?
[ "$rc" = 0 ] || _fail "clean diff should exit 0 (got $rc: $out)"

dirty=$'diff --git a/b.md b/b.md\n+++ b/b.md\n@@ -10,0 +11,6 @@\n+see /home/alice/repos/x\n+mail bob@corp.io\n+chat_id: 1234567890\n+API_KEY=sk_live_abcdefghijklmnop\n+the Widgetco rollout and acme-secret-project\n+https://n8n.example.org/webhook/3f9a1c2d-aaaa'
out="$(printf '%s\n' "$dirty" | scan)"; rc=$?
[ "$rc" = 1 ] || _fail "dirty diff should exit 1 (got $rc)"
for cls in host-path email chat-id secret private webhook; do
  grep -q ": $cls:" <<<"$out" || _fail "missing class $cls in: $out"
done
grep -q '^b.md:11: host-path' <<<"$out" || _fail "line numbers should follow the hunk header: $out"
grep -q 'sk_live' <<<"$out" && _fail "secret value must never be printed"

gen=$'diff --git a/index.json b/index.json\n+++ b/index.json\n@@ -0,0 +1 @@\n+"/home/alice" Widgetco'
printf '%s\n' "$gen" | scan >/dev/null || _fail "generated files must be skipped"

nojson="$(printf '%s\n' "$dirty" | python3 "$ROOT_REPO/scripts/pr-safety-scan.py" --registry "$T/none.json" --json 2>/dev/null)"
jq -e '.private_terms_loaded == 0 and (any(.findings[]; .class=="private")|not)' >/dev/null <<<"$nojson" \
  || _fail "no registry → private check skipped and reported as 0 terms"
finish pr-safety-scan-test
