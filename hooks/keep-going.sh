#!/usr/bin/env bash
# meta: id=keep-going kind=hook group="Reusable Claude Code assets" status=experimental tags=hook,stop,autonomy,oracle intent="Stop hook: in autonomous mode, send the agent back to work when it stops without declaring BLOCKED, DONE or WAITING and .oracle/status.json still names a next step (max 3 in a row)"
# keep-going.sh — wire as a Stop hook. Stops an unattended session from idling on a "should I continue?",
# a misunderstanding or a non-blocker. It sends the agent back (decision=block) only when ALL hold:
#   1. autonomous mode: ~/.claude/.online absent or older than 4h (directive §1); a present user decides;
#   2. the agent's last message has no line starting with BLOCKED:/BLOQUEADO:, DONE/TERMINADO or
#      WAITING:/ESPERANDO: (uppercase, may be bold); those are how an agent says "stop is intended"
#      (WAITING = only background work it started is pending, and that work will notify it);
#   3. $CLAUDE_PROJECT_DIR/.oracle/status.json has a non-empty next_step, owner != human and
#      blocked_on_human/blocked_on_luis .flag != true;
#   4. fewer than CLAUDE_COMMON_KEEP_GOING_MAX (default 3) consecutive hook-driven continuations; the
#      count resets on any stop that was not itself caused by a stop hook (stop_hook_active=false).
# Anything unexpected (no jq, broken JSON, missing files) allows the stop: it never traps a session.
# Off switch: CLAUDE_COMMON_KEEP_GOING=0 (set it for headless one-shot `claude -p` jobs).
# Log + counters: ${XDG_STATE_HOME:-~/.local/state}/claude-common/keep-going/.
set -u
[ "${CLAUDE_COMMON_KEEP_GOING:-1}" = 0 ] && exit 0
command -v jq >/dev/null 2>&1 || exit 0
input=$(cat)
j() { jq -r "$1 // empty" <<<"$input" 2>/dev/null; }
sid=$(j .session_id); active=$(j .stop_hook_active)
dir="${CLAUDE_PROJECT_DIR:-$(j .cwd)}"
max="${CLAUDE_COMMON_KEEP_GOING_MAX:-3}"
sd="${XDG_STATE_HOME:-$HOME/.local/state}/claude-common/keep-going"
mkdir -p "$sd" 2>/dev/null
cnt_file="$sd/$(printf '%s' "${sid:-unknown}" | tr -c 'A-Za-z0-9_-' _)"
log() { printf '%s %s %s %s\n' "$(date -u +%FT%TZ)" "${sid:-?}" "$dir" "$*" >> "$sd/log" 2>/dev/null; }
allow() { log "allow: $1"; exit 0; }

online="${CLAUDE_COMMON_ONLINE_FLAG:-$HOME/.claude/.online}"
[ -n "$(find "$online" -maxdepth 0 -mmin -240 2>/dev/null)" ] && allow "online"

last=$(j .last_assistant_message)
if [ -z "$last" ]; then
  tp=$(j .transcript_path)
  [ -f "$tp" ] && last=$(tail -n 400 "$tp" | jq -rs '[.[] | select(.type == "assistant")
      | .message.content | if type == "array" then (map(select(.type == "text") | .text) | join("\n")) else . end
      | select(. != "")] | last // empty' 2>/dev/null)
fi
grep -qE '^[[:space:]>*_]*(BLOCKED|BLOQUEADO)[*_]*[[:space:]]*:' <<<"$last" && allow "declared blocked"
grep -qE '^[[:space:]>*_]*(DONE|TERMINADO)[*_]*[[:space:]]*([.:!]|$)' <<<"$last" && allow "declared done"
# WAITING:/ESPERANDO: = the agent is idle only because background work it started (subagents, test runs)
# will notify it; re-prompting then just produces "still waiting" noise for the user (owner, 2026-12-16).
grep -qE '^[[:space:]>*_]*(WAITING|ESPERANDO)[*_]*[[:space:]]*:' <<<"$last" && allow "declared waiting"

st="$dir/.oracle/status.json"
[ -f "$st" ] || allow "no status file"
sj() { jq -r "$1" "$st" 2>/dev/null; }
next=$(sj '.next_step // "" | gsub("[\n\t]"; " ")')
blocked=$(sj '(.blocked_on_human.flag // .blocked_on_luis.flag // false) | tostring')
owner=$(sj '.owner // "agent"')
[ -n "${next:-}" ] || allow "no next_step (or unreadable status)"
[ "${blocked:-}" = true ] && allow "blocked flag set"
[ "${owner:-}" = human ] && allow "owner is human"

n=0; [ "$active" = true ] && n=$(cat "$cnt_file" 2>/dev/null || echo 0)
[[ "$n" =~ ^[0-9]+$ ]] || n=0
[ "$n" -ge "$max" ] && allow "cap $n/$max reached"
n=$((n + 1)); echo "$n" > "$cnt_file" 2>/dev/null
log "block $n/$max"
reason="Autonomous mode and no blocker declared (keep-going $n/$max). Next step in .oracle/status.json: $next
If that step is out of date, first rewrite .oracle/status.json with the real one (/oracle-status), then continue; otherwise continue with it. A real blocker is only: a decision only the human can make, credentials/2FA, money, something irreversible, or a merge this repo's rules reserve for the human. For anything else decide provisionally and reversibly, on a branch, note the decision, and keep going.
If you are truly blocked, set blocked_on_human in .oracle/status.json and end your message with a line 'BLOCKED: <reason>'. If the work is finished, update next_step and end with a line 'DONE'. If you are idle only because background work you started (subagents, test runs) will notify you, end with a line 'WAITING: <what>'."
jq -n --arg r "$reason" '{decision: "block", reason: $r}'
