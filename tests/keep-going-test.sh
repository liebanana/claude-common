#!/usr/bin/env bash
# keep-going.sh: online/offline, declared markers, status gates, continuation cap, transcript fallback.
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; ROOT_REPO="$(cd "$HERE/.." && pwd)"
. "$HERE/lib/assert.sh"
HOOK="$ROOT_REPO/hooks/keep-going.sh"
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
export XDG_STATE_HOME="$T/state" CLAUDE_COMMON_ONLINE_FLAG="$T/online" CLAUDE_PROJECT_DIR="$T/repo"
mkdir -p "$T/repo/.oracle"
status() { printf '%s\n' "$1" > "$T/repo/.oracle/status.json"; }
OK_STATUS='{"next_step":"run task 4 of the plan","owner":"agent","blocked_on_luis":{"flag":false}}'
# run <stop_hook_active> <last message> -> prints hook stdout; rc in $RC
run() { local in; in=$(jq -nc --arg m "$2" --argjson a "$1" '{session_id:"s1",stop_hook_active:$a,last_assistant_message:$m,cwd:"/x"}')
        OUT=$(printf '%s' "$in" | bash "$HOOK"); RC=$?; }
blocks() { [ "$RC" = 0 ] && [ "$(jq -r '.decision // empty' <<<"$OUT" 2>/dev/null)" = block ]; }

status "$OK_STATUS"
run false "Should I continue with task 4?"
blocks || _fail "offline + next_step + no marker should block (rc=$RC out=$OUT)"
grep -q 'run task 4 of the plan' <<<"$OUT" || _fail "reason should quote next_step: $OUT"
grep -q 'out of date' <<<"$OUT" || _fail "reason should cover a stale next_step: $OUT"

touch "$T/online"; run false "Should I continue?"
[ -z "$OUT" ] && [ "$RC" = 0 ] || _fail "fresh online flag should allow the stop: $OUT"
touch -d '5 hours ago' "$T/online"; run false "Should I continue?"
blocks || _fail "stale online flag (5h) counts as offline"
rm -f "$T/online"

run false $'Tried twice.\nBLOCKED: need the API key from the owner'; [ -z "$OUT" ] || _fail "BLOCKED: marker should allow"
run false $'Listo.\n**BLOQUEADO:** falta tu decisión'; [ -z "$OUT" ] || _fail "BLOQUEADO: marker (bold) should allow"
run false $'All tasks merged.\nDONE'; [ -z "$OUT" ] || _fail "DONE marker should allow"
run false "We are done with step 1, moving on?"; blocks || _fail "lowercase 'done' in prose is not a marker"
run false $'Two agents still running; they notify on completion.\nWAITING: task 13 fix round, panel chair'; [ -z "$OUT" ] || _fail "WAITING: marker should allow"
run false $'Sigo en espera.\n**ESPERANDO:** revisión del cierre'; [ -z "$OUT" ] || _fail "ESPERANDO: marker (bold) should allow"
run false "I am waiting: should I go on?"; blocks || _fail "lowercase 'waiting:' in prose is not a marker"

status '{"next_step":"x","blocked_on_luis":{"flag":true,"reason":"r"}}'; run false "?"; [ -z "$OUT" ] || _fail "blocked_on_luis.flag should allow"
status '{"next_step":"x","blocked_on_human":{"flag":true}}'; run false "?"; [ -z "$OUT" ] || _fail "blocked_on_human.flag should allow"
status '{"next_step":"x","owner":"human"}'; run false "?"; [ -z "$OUT" ] || _fail "owner=human should allow"
status '{"next_step":""}'; run false "?"; [ -z "$OUT" ] || _fail "empty next_step should allow"
rm -f "$T/repo/.oracle/status.json"; run false "?"; [ -z "$OUT" ] || _fail "no status file should allow"
printf 'not json' > "$T/repo/.oracle/status.json"; run false "?"; [ "$RC" = 0 ] && [ -z "$OUT" ] || _fail "broken status should allow, rc 0"

status "$OK_STATUS"; rm -rf "$T/state"
run false "?"; blocks || _fail "cap: 1st block"
run true "?";  blocks || _fail "cap: 2nd block"
run true "?";  blocks || _fail "cap: 3rd block"
grep -q '3/3' <<<"$OUT" || _fail "reason should show the count: $OUT"
run true "?";  [ -z "$OUT" ] || _fail "cap: 4th consecutive stop should be allowed"
run false "?"; blocks || _fail "a fresh (non-hook) stop resets the counter"

CLAUDE_COMMON_KEEP_GOING=0 run false "?"; [ -z "$OUT" ] || _fail "CLAUDE_COMMON_KEEP_GOING=0 disables"

# transcript fallback when last_assistant_message is absent
tp="$T/t.jsonl"
printf '%s\n' '{"type":"user","message":{"content":"go"}}' \
  '{"type":"assistant","message":{"content":[{"type":"text","text":"Working.\nBLOCKED: needs 2FA"}]}}' > "$tp"
OUT=$(jq -nc --arg tp "$tp" '{session_id:"s2",stop_hook_active:false,transcript_path:$tp}' | bash "$HOOK"); RC=$?
[ -z "$OUT" ] || _fail "marker read from transcript should allow: $OUT"
printf '%s\n' '{"type":"assistant","message":{"content":[{"type":"text","text":"Should I go on?"}]}}' >> "$tp"
OUT=$(jq -nc --arg tp "$tp" '{session_id:"s2",stop_hook_active:false,transcript_path:$tp}' | bash "$HOOK"); RC=$?
blocks || _fail "latest transcript message has no marker -> block: $OUT"

assert_grep 'block' "$XDG_STATE_HOME/claude-common/keep-going/log"
finish keep-going-test
