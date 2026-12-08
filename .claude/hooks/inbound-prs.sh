#!/usr/bin/env bash
# inbound-prs.sh — SessionStart hook, claude-common only (lives in .claude/hooks/, which the consumer sync
# does not copy). Prints open PRs that other projects sent here, each with a safety-scan verdict, so the
# session can review and merge the safe ones (review-inbound-prs skill).
# Uses a cache younger than INBOUND_MAX_AGE_MIN (default 60); otherwise refreshes under a hard timeout.
# Silent when there are no open PRs, when gh is unavailable, or when CLAUDE_COMMON_INBOUND_HOOK=0 (set by the
# headless cron triage, which must not be steered by PR content). Always exits 0: never blocks a session.
[ "${CLAUDE_COMMON_INBOUND_HOOK:-1}" = 0 ] && exit 0
dir="${CLAUDE_PROJECT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"
timeout 50 bash "$dir/scripts/inbound-prs.sh" --summary 2>/dev/null || true
exit 0
