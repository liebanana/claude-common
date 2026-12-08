# CLAUDE.md

<!-- claude-common:begin -->
<!-- Managed by claude-common v1.6.0 via scripts/sync-consumers.sh — edit upstream, not here. -->
@AGENT-DIRECTIVE.md

**Shared agent toolkit (claude-common v1.6.0).** Before building tooling, scripts, agents or hooks
from scratch, check claude-common (`$CLAUDE_COMMON_DIR`, default `~/repos/claude-common`): query
`index.json` with `jq` or read `CATALOG.md`. If an asset fits, use it; if it needs a step you shouldn't
take alone (install, auth, MCP server), recommend it to the user instead of reinventing. Learned something reusable? Run `/contribute-to-common`.
<!-- claude-common:end -->

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this repo is

`claude-common` is a **self-growing, agent-first toolkit** for working with Claude Code
and AI agents more effectively and with fewer tokens. It holds shared scripts, slash
commands, subagents, hooks, MCP templates, a token-thrift playbook, and a research
ledger of external agent tooling. It is a **public repo** — anyone (human or agent) can
clone it, so **no secrets ever** (use placeholders + env vars).

The product is the **knowledge map**, not any single file: an agent should be able to
land here, find the right asset for its task, and avoid re-deriving things.

## The one rule that drives everything

**Before planning a task, check what already exists** — query `index.json` with `jq`
(agents) or read [`CATALOG.md`](CATALOG.md) (humans); [`AGENTS.md`](AGENTS.md) is the
one-screen bootstrap with the exact query patterns. If an asset fits, use it instead of
building from scratch. If nothing fits and you solve it yourself, **add what you wished
existed** (see "Growing the catalog") — or from another repo, `/contribute-to-common`.

## Architecture

The repo is **two-way**: agents *consume* it (find the right asset) and *contribute* to
it (open PRs). Both revolve around a **generated index**.

```
AGENTS.md             ★ agent bootstrap — how to consume + contribute, zero further input
index.json            ★ GENERATED machine index — agents query with jq
CATALOG.md              GENERATED human render of index.json (body between markers)
CHANGELOG.md            Keep a Changelog; [Unreleased] rotated into a section by release.sh
docs/token-thrift.md    durable practices (model choice, scripts-over-reruns, hygiene)
.claude/commands/     slash commands (auto-discovered; /triage-discoveries, /contribute-to-common)  ─┐
.claude/agents/       subagents (auto-discovered)                                                   ├─ install.sh
hooks/                shareable hook scripts (wired via settings.json)                               │   symlinks
mcp/                  MCP / integration templates                                                   ┘   cmds+agents
skills/               shared skills (skills/<name>/SKILL.md + siblings) → synced into consumers' .claude/skills/
.claude/settings.json scoped permission allowlist for the headless triage run
scripts/              deterministic helpers; build-index.py regenerates the index
  lib/                   sourced helpers (merge-settings.jq, sync-apply.sh — the consumer file contract)
  sources/              one script per source (github, github-trending, hackernews, lobsters, reddit)
sync/                  consumer registry
  consumers.example.json   template for the consumer registry (repo list + mode pr|skip|self + exclude)
  consumers.local.json     ★ this host's real registry — gitignored, never committed (public repo)
templates/             what sync-consumers.sh copies into a consumer (settings baseline, CLAUDE.md block)
tests/                 bash test suite for the sync/release machinery (tests/*.sh, no deps beyond jq/git)
research/             external repos analyzed by the discovery engine
  ledger.jsonl          ★ SOURCE of truth (one JSON record per repo; dedup + index feed)
  INDEX.md              GENERATED human view of the ledger (by verdict + trending + corroborated)
  <owner>__<repo>.md    per-repo prose note
state/                runtime logs (gitignored)
```

### The index (single source → generated views)
Assets carry inline **metadata** — `.md` frontmatter (`kind/status/group/intent/tags`)
or a `# meta:` line in scripts. `research/ledger.jsonl` holds one structured record per
analyzed repo. `scripts/build-index.py` reads both and regenerates `index.json` (machine),
`CATALOG.md` body, and `research/INDEX.md`. **Never hand-edit the three generated files**
— edit the source and rerun `build-index.py`. Agents find assets with `jq` over
`index.json` (see `AGENTS.md` for query patterns); that's far cheaper than reading prose.

### Discovery engine (how the repo learns)
Two front-ends feed the same ledger/index:
1. **Multi-source crawl** — `scripts/discover.sh` orchestrates `scripts/sources/*.sh`
   (GitHub REST search; GitHub Trending scrape, keyword-filtered; Hacker News via Algolia;
   Lobsters; Reddit via OAuth — off by default). GitHub Trending is the "rising now" signal.
   Each source emits normalized JSONL; the orchestrator normalizes GitHub links to
   `owner/repo`, **merges duplicates across sources** (a repo seen on GitHub *and* a forum
   gets `sources:[…]` = corroboration), dedupes against `research/ledger.jsonl`, and writes
   `research/_candidates.jsonl` with `signals` (stars/points/score/comments/age_days).
   `REQUIRE_REPO=1` (default) keeps only items that resolve to a GitHub repo so forums
   surface *tools*, not blogs/papers. `/triage-discoveries` analyzes each → prose note + a
   `ledger.jsonl` line (with `source`/`signals`/`maturity`), then runs `build-index.py`.
   `scripts/cron-discover.sh` chains discover → headless `claude -p /triage-discoveries` →
   rebuild index → **open a PR** (on a `discover/<timestamp>` branch; never the default).
   - **Sources need no auth** except Reddit (set `REDDIT_CLIENT_ID/SECRET` to enable; it
     skips silently otherwise). GitHub honors optional `$GITHUB_TOKEN` for higher limits.
   - **Maturity** (`stable`/`trending`/`emerging`/`experimental`) + `sources` let you tell
     battle-tested tools from new/hyped ones. `build-index.py` computes a maturity fallback
     for records that don't set one explicitly.
   - **Trial before adopt (lifecycle).** A README-based verdict is a *recommendation*,
     never a certification: triage always writes `status:"recommended"`. Only actually
     installing/exercising a tool advances it — `trialed` → `in-use`, or `rejected` —
     and whoever does that appends **Field notes** (install gotchas, real behavior vs
     README claims) to the prose note and flips the ledger `status`. The catalog marks
     ✅ field-tested vs 🔬 readme-only, so consuming agents know how much to trust an
     entry.
2. **Session reflection** — `/contribute-to-common` runs in **any** repo, finds a
   reusable/general learning from the current session, adds it (with metadata), rebuilds
   the index, and opens a **PR**. Installed globally by `install.sh`, so it's available
   everywhere — that's how other projects feed knowledge back.

Both a cron job **and** an interactive agent use the same pieces — nothing is cron-only.

## Commands

```bash
./install.sh [/path/to/repo]      # symlink commands + agents into ~/.claude (+ a repo)
python3 scripts/build-index.py    # regenerate index.json + CATALOG.md + research/INDEX.md
jq -r '.assets[]|"\(.path) — \(.intent)"' index.json   # how an agent finds an asset
bash scripts/discover.sh          # multi-source crawl (prints count; writes _candidates.jsonl)
SOURCES="hackernews lobsters" bash scripts/discover.sh   # pick sources; REQUIRE_REPO=0 keeps non-repo links
MIN_STARS=100 HN_MIN_POINTS=50 bash scripts/discover.sh  # tune per-source thresholds/queries
bash scripts/cron-discover.sh     # full unattended loop (discover→triage→index→PR). AUTO_PUSH=1 to push+PR
/triage-discoveries               # (in a Claude session) analyze the current candidates
/contribute-to-common             # (from any repo) package a session learning → PR here
scripts/release.sh <major|minor|patch> [-m note]   # tag a release (rotates CHANGELOG, pushes tag)
scripts/sync-consumers.sh --status                # which repo is on which claude-common version
AUTO_PUSH=1 scripts/sync-consumers.sh             # PR every behind repo up to the newest tag
scripts/sync-consumers.sh --dry-run|--discover    # preview / find unlisted repos
for t in tests/*.sh; do bash "$t"; done           # the test suite (all bash, no deps beyond jq/git)
```

The only test suite is `tests/*.sh` (bash + jq + git, covers the release/sync machinery); the
rest of the repo is scripts and Markdown. Always run `build-index.py` after changing an asset
or the ledger (the cron/triage do this). Validate a shell script with `bash -n scripts/<name>.sh`;
sanity-check `index.json`/ledger with `jq`.

## Cron setup (the discovery job)

Weekly is plenty. Add to `crontab -e` (matches the existing workspace pattern of a
wrapper script that logs):

```cron
0 9 * * 1 $HOME/repos/claude-common/scripts/cron-discover.sh >> $HOME/repos/claude-common/state/discover.log 2>&1
30 9 * * 1 AUTO_PUSH=1 $HOME/repos/claude-common/scripts/sync-consumers.sh >> $HOME/repos/claude-common/state/sync.log 2>&1
```

- **Prerequisite:** the headless triage only honors `.claude/settings.json` if this
  workspace is **trusted**. Trust it once (interactively accept the trust dialog when you
  first run `claude` here, or set
  `projects["<repo path>"].hasTrustDialogAccepted: true` in `~/.claude.json`). Until
  trusted, the run logs "Ignoring N permissions.allow entries" and `/triage-discoveries`
  won't be found.
- `cron-discover.sh` prepends `~/.local/bin` to PATH (cron's PATH omits it, where the
  `claude` CLI lives) and runs the triage under a hard `timeout`.
- It **opens a PR, never pushes to the default branch.** Changes land on a
  `discover/<timestamp>` branch and `gh pr create` opens a reviewable PR. `AUTO_PUSH=1`
  (the installed cron sets it) enables push + PR; unset/0 leaves the commit on a local
  branch only. Needs `origin` + an authed `gh`.
- The triage step runs plain `claude -p "/triage-discoveries"` — permissions are **not**
  bypassed. `.claude/settings.json` pre-allows exactly the tools triage needs
  (Read/Write/Edit, `curl`, the discover script, `build-index.py`, candidates cleanup)
  and denies `git push` + reading `.env`. Anything else is auto-denied headless, so a
  malicious candidate README can't escalate. Branching/commit/push/PR are done by the
  wrapper, not the agent.

## Releases & consumer sync

Every repo under the workspace root is a **consumer** of claude-common, listed in the host's own
`sync/consumers.local.json` (gitignored; copy `sync/consumers.example.json`; override with
`CLAUDE_COMMON_MANIFEST`). claude-common itself stays generic: nothing repo-specific is committed here.
pinned to a tag recorded in its own `.claude/common.lock`.
`AGENT-DIRECTIVE.md` is mastered here. To ship a change to all repos:
1. Merge it to `main`, note it under `[Unreleased]` in `CHANGELOG.md`.
2. `scripts/release.sh minor` (or `patch`/`major`) → tag `vX.Y.Z` pushed.
3. `AUTO_PUSH=1 scripts/sync-consumers.sh` → one PR per repo (`common/vX.Y.Z`); merge them.
   The weekly cron does step 3 automatically. `--status` shows drift (including `missing`,
   `no-default-branch`, `branch-local` repos); the shipped SessionStart hook
   (`hooks/version-check.sh`) warns inside any repo that is behind.
What lands in a consumer (all copies, committed): `AGENT-DIRECTIVE.md`; `.claude/commands|agents/*`
carrying `managed-by: claude-common`; `.claude/hooks/common/*.sh`; `.claude/skills/<name>/*` (SKILL.md
carries the marker, sibling files are plain copies); a jq-merged `.claude/settings.json`
(repo keys win); a marker block in `CLAUDE.md`; `.claude/common.lock`. The push uses `--no-verify`
(consumer pre-push hooks are dev-machine preflights; the PR is the gate). Repo-local files are never
touched; a local file already sitting at a managed path makes the sync refuse rather than overwrite.
Spec: `docs/superpowers/specs/2026-09-14-consumer-sync-design.md`. Tests: `tests/`.

## Inbound PRs (maintainers)

Other projects send PRs here (`/contribute-to-common`, weekly `discover/*`). A SessionStart hook
(`.claude/hooks/inbound-prs.sh`, local to this repo, never synced) prints each open PR with mergeability, CI
and a safety verdict from `scripts/pr-safety-scan.py`; `scripts/inbound-prs.sh` refreshes it on demand. The
`review-inbound-prs` skill (`.claude/skills/`) runs the gates (scan, generality, tests, fit) and merges only
what passes. Project-specific terms for the scan live in `private_terms` of the gitignored
`sync/consumers.local.json`, so the list that protects the repo never lands in it.

## Growing the catalog (do this — it's the point)

When you build or discover something reusable:
1. Put the asset in the right dir (`scripts/`, `.claude/commands/`, `.claude/agents/`,
   `hooks/`, `skills/<name>/`, `mcp/`) **with metadata** (`.md` frontmatter or a `# meta:` line).
2. For external repos, append a `research/ledger.jsonl` record and write the prose note.
3. Run `python3 scripts/build-index.py` — it regenerates `index.json`, `CATALOG.md`, and
   `research/INDEX.md`. Never hand-edit those three.
4. From another project, just run `/contribute-to-common` — it does all of the above and
   opens a PR. Keep entries terse and honest — mark experimental/untested assets as such.

## Conventions

- **No secrets, ever** (public repo). Placeholders + documented env vars only.
- Scripts follow the contract in `scripts/README.md` (self-documenting, idempotent,
  non-zero exit on failure, no secrets).
- **No README.md inside `.claude/commands/` or `.claude/agents/`** — the harness
  auto-discovers every file there, so a README surfaces as a bogus `/README` command.
  Document those dirs here instead. (Command files: YAML frontmatter with `description`
  + index metadata, then the instruction body; agents: `name`/`description`/`tools`
  frontmatter.)
- Prefer Bash; use Python/other when it genuinely fits better.
- Token thrift always — this repo exists to save tokens, so practice what it preaches
  (see `docs/token-thrift.md`).
