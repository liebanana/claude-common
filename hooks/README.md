# hooks/ — shareable Claude Code hooks

Reusable hook scripts (PostToolUse formatters, guards, etc.). Hooks shipped by the consumer
sync (`templates/settings.baseline.json` + `scripts/sync-consumers.sh`) are wired automatically —
no manual step. A hook meant to be hand-installed instead comes with a snippet here showing the
`settings.json` block to wire it in.

## Hooks

- `version-check.sh` — SessionStart: warns when `.claude/common.lock` is behind the newest claude-common tag (installed by `scripts/sync-consumers.sh`).
- Skill-packaged hooks (synced with their skill, wired by hand per repo): `skills/artifact-smoke/hook.sh` — PreToolUse on `Artifact`: blocks publishing an HTML page whose script throws, or a human-test page without per-step verdicts. Snippet in `skills/artifact-smoke/SKILL.md`.
- `keep-going.sh` — Stop (experimental): in autonomous mode (`~/.claude/.online` absent or >4h old), sends the agent back to work when it stops without a `BLOCKED: <reason>` or `DONE` line while `.oracle/status.json` still has a `next_step` and no human blocker; at most 3 continuations in a row (`CLAUDE_COMMON_KEEP_GOING_MAX`), off with `CLAUDE_COMMON_KEEP_GOING=0` (set it for headless one-shot `claude -p` jobs). Wire by hand, per repo or in the gitignored `.claude/settings.local.json` to try it: `{"hooks":{"Stop":[{"hooks":[{"type":"command","command":"bash \"$CLAUDE_PROJECT_DIR/.claude/hooks/common/keep-going.sh\"","timeout":15}]}]}}`.
- `push-guard.sh` — PreToolUse(Bash): blocks `git push` when `origin/<branch>` has commits your HEAD lacks (parallel sessions on one branch). Wire by hand: `{"hooks":{"PreToolUse":[{"matcher":"Bash","hooks":[{"type":"command","command":"bash \"$CLAUDE_PROJECT_DIR/.claude/hooks/common/push-guard.sh\""}]}]}}`.
