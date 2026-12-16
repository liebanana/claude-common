# CATALOG — what to reach for, by task

> **Agents:** for machine use, query [`index.json`](index.json) (`jq`) — this file is the
> human-readable render of the same data. Both are **generated** by
> `scripts/build-index.py` from per-asset metadata + `research/ledger.jsonl`; don't
> hand-edit below the marker. To add an asset: drop it in the right dir with metadata,
> then run `python3 scripts/build-index.py`.

Legend: 🟢 ready · 🟡 experimental · 🔬 from external research (see `research/`)

---

<!-- BEGIN GENERATED -->
## Discover & adopt external agent tooling
- 🟢 **Analyze new GitHub candidates into research notes + the research ledger** → `.claude/commands/triage-discoveries.md` · _discovery, triage_
- 🟢 **Find new agent/tooling candidates across GitHub + forums (HN, Lobsters, Reddit), merge cross-source signals, dedupe against the ledger** → `scripts/discover.sh` · _discovery, multi-source_
- 🟢 **Run the discovery loop unattended (discover → triage → rebuild index → open a PR)** → `scripts/cron-discover.sh` · _discovery, cron_

## Contribute back
- 🟢 **List open PRs to claude-common with mergeability, CI and a safety-scan verdict (feeds the inbound-PR SessionStart hook)** → `scripts/inbound-prs.sh` · _review, pr, maintenance, security_
- 🟢 **Scan the added lines of a PR diff for secrets, host paths, PII and project-specific terms before merging into a public repo** → `scripts/pr-safety-scan.py` · _security, review, pr, public-repo_
- 🟢 **Scan the current session for a reusable, general learning and open a PR to claude-common** → `.claude/commands/contribute-to-common.md` · _contribution, pr, session_

## Save tokens / work efficiently
- 🟢 **Concrete lessons from a long multi-agent build session — process, verification, git/LFS in cloud sessions, user communication, art pipelines, subagent hygiene and model-per-role** → `docs/lessons-long-sessions.md` · _practices, lessons, process, subagents, communication_
- 🟡 **Coordinator playbook for the main agent - request-to-publish cycle, delegate or do it inline, model per task, CPU-bound agent cap, branch rules for agent prompts, wip backups, safe pause** → `skills/orchestrate-agents/SKILL.md` · _skill, orchestration, subagents, git, models, integration, workflow_
- 🟢 **Dependency-free validator for a docs/REQUESTS.md ledger: consecutive ids, ISO dates in order, allowed states, quote length, and an Open list equal to the rows not closed** → `scripts/request-ledger-check.py` · _ledger, requests, validation, markdown_
- 🟡 **Gate before building - research indexed, spec decided with sources, user questions asked once together and answered, plan with tests and done criterion; research requests end in a document, not code** → `skills/definition-gate/SKILL.md` · _skill, workflow, spec, planning, research, agents_
- 🟢 **Long/background jobs get reaped — chunk with incremental output and bake into an invokable script** → `docs/long-running-jobs.md` · _practices, reliability, tokens_
- 🟢 **Merge agent branches in a clean detached worktree, run a configurable verify command, push only if it passes, keep a red branch for review** → `scripts/integrate-branches.sh` · _git, merge, ci, agents, worktree_
- 🟡 **Per-project request ledger (docs/REQUESTS.md) - every user request recorded with its literal quote the same turn, closed only when the user can try it by default; validator script keeps the format honest** → `skills/request-ledger/SKILL.md` · _skill, requests, ledger, communication, accountability_
- 🟢 **Resolve git merge conflicts in append-only Markdown files by keeping both sides (ours first); refuses non-.md files and leftover markers** → `scripts/md-union.py` · _git, merge, markdown, conflicts_
- 🟢 **Token-thrift & effectiveness playbook (model choice, scripts-over-reruns, context hygiene)** → `docs/token-thrift.md` · _tokens, practices_
- 🟡 **Validate the questions block of a document (one recommended option first, 2-4 options, unique ids, optional required sources) and emit ArtifactData batch files for skills/decisions-page** → `scripts/decisions-batch-check.py` · _decisions, questions, validation, artifact, db_

## Verification & quality gates
- 🟢 **Claim levels, non-vacuous gates and the review packet — what evidence a "fixed / tested / released" claim needs, why a green check over a skipped step is not green, and what a handoff for review must contain** → `docs/evidence-and-claim-levels.md` · _verification, qa, evidence, ci, review, handover_
- 🟢 **Headless-smoke every interactive HTML page before a human sees it, and require per-step verdict + note on test pages — with a PreToolUse hook that blocks broken Artifact publishes** → `skills/artifact-smoke/SKILL.md` · _skill, artifacts, playwright, smoke, hooks, human-testing_
- 🟢 **Turn every user-reported bug or correction into a same-day fix plus a named defect class, a guardrail where it was missed, and an automated gate — with a registry checker that fails any class lacking a gate** → `skills/defect-class-loop/SKILL.md` · _skill, qa, regression, bug-class, gates, retro, process_

## Parallel agents & shared hosts
- 🟢 **Running several agents, builds, CI and deploys on one machine without them corrupting each other — one writer per checkout, frozen deploy checkouts, no deploy while self-hosted CI runs, a heavy-build cap against PSI/OOM session kills, delegates that commit per slice, and subagent permission limits** → `docs/parallel-writers-and-shared-hosts.md` · _practices, git, worktrees, ci, deploy, subagents, reliability_

## Working with humans
- 🟢 **Communicating with a busy, often-remote human — short visual status replies, full documents printed in chat, decisions as clickable options with the recommendation first, human-only steps packaged as one paste-safe script, every ask admitted to the backlog the same day, and examples treated as seeds** → `docs/human-handoffs.md` · _practices, communication, handover, decisions, human-in-the-loop_

## Design & UI fidelity
- 🟢 **Drive Google Stitch programmatically via mcp__stitch__* tools (design system + screen generation) instead of the web UI, with the token-cost trap and error-handling gotchas that aren't obvious from the tool schemas** → `docs/stitch-mcp-workflow.md` · _stitch, mcp, design-system, tokens_
- 🟢 **Gate UI changes on how they feel, not just how they look — time real taps on a production build with injected server delay (≤100 ms feedback, ≤1 s next screen), ratchet taps-to-goal, start serving checks at the entry point, and keep shared chrome identical through primitives** → `docs/ui-interaction-gate.md` · _ui, ux, playwright, performance, verification, gates_
- 🟢 **Prove an implemented UI actually matches its design.md with Playwright — token/anatomy/a11y assertions as the hard gate, the Stitch screenshot diff as advisory — instead of claiming fidelity by eye** → `docs/ui-fidelity-playwright.md` · _playwright, design-system, stitch, ui, verification, a11y_

## Index & navigation
- 🟢 **Bring every consumer repo to the latest tagged claude-common release via one PR per repo (status/dry-run/discover modes)** → `scripts/sync-consumers.sh` · _sync, release, pr, cron_
- 🟢 **Cut a tagged claude-common release: rotate CHANGELOG, write self lock + CLAUDE.md block, rebuild index, tag vX.Y.Z, push** → `scripts/release.sh` · _release, tag, changelog_
- 🟢 **Regenerate index.json + CATALOG.md + research/INDEX.md from asset metadata and the research ledger** → `scripts/build-index.py` · _index, maintenance_

## Reusable Claude Code assets
- 🟢 **Anti-over-engineering reviewer/consultant — least code that works (YAGNI → stdlib → native → existing dep → minimal custom), never at the cost of validation, security, data-loss handling or accessibility** → `.claude/agents/ponytail.md` · _agent, review, simplify, yagni_
- 🟢 **Claude Code Stop-hook / cron wrapper that forwards a session summary (or a custom message) to Telegram via notify.sh** → `scripts/notify-hook.sh` · _notify, telegram, hooks, stop-hook_
- 🟢 **Collect user decisions and feedback asynchronously through a claude.ai artifact backed by the db capability (questions/answers collections), with a round-closing protocol that keeps the page to pending items only** → `skills/decisions-page/SKILL.md` · _skill, decisions, artifact, async, communication, db_
- 🟢 **Crash/cold-start recovery — rebuild truth from git and repo docs, reconcile stale checkpoints, resume real work instead of just reporting status** → `skills/rehydrate/SKILL.md` · _skill, recovery, crash-recovery, handover, resume_
- 🟢 **Dependency-free scrubber for secret-shaped strings (API keys, GitHub/Slack/Telegram tokens, JWTs, long hex, key=value secrets) — import redact()/redact_obj() or pipe text through it before publishing** → `scripts/redact.py` · _security, secrets, redaction, public-repo_
- 🟢 **Drain-and-checkpoint gate before a context clear/compact — persist every session-owned task so a cold session can safely rehydrate** → `skills/prepare-clear/SKILL.md` · _skill, handover, context-clear, resume, durability_
- 🟡 **Execute the top-scored backlog items (max N, one git worktree each) through analyze-to-release with deterministic QA, review gate and serving verification; never bypasses a gate** → `skills/backlog-execute/SKILL.md` · _skill, backlog, workflow, worktree, release, qa, prioritization_
- 🟡 **Findings-only audit of canonical solutions vs real code - verified, evidence-backed, deterministic-id backlog rows, no product edits** → `skills/solution-audit/SKILL.md` · _skill, audit, backlog, duplication, consistency, workflow_
- 🟡 **Give an agent live control of Chrome DevTools (traces, network/console inspection, Puppeteer automation) via MCP** → `mcp/chrome-devtools-mcp.md` · _mcp, browser, debugging_
- 🟢 **Grep-verify every fix you are about to claim landed (present) or was removed (absent) before it goes in a commit message, PR comment, or status report** → `skills/verify-fix-claims/SKILL.md` · _skill, verification, code-review, commit-hygiene_
- 🟢 **Keep multi-file features consistent with a small JSON dependency graph and `scripts/impact-graph.mjs` (check + impact --why + a ratcheting test-debt baseline)** → `skills/feature-impact-graph/SKILL.md` · _skill, dependency-graph, impact-analysis, testing, consistency_
- 🟢 **Look before you leap on a backlog — a read-only, impact-scored recap the human picks from, then execution of only the picked items through the full workflow** → `skills/backlog-by-impact/SKILL.md` · _skill, backlog, prioritization, planning, orchestration_
- 🟢 **Move a document's open questions to a shared decisions page (artifact database) with one recommended option each, and close the round by exporting answers into the repo** → `skills/decision-questions/SKILL.md` · _skill, workflow, human-in-the-loop, artifacts, decisions_
- 🟢 **Pause/resume ritual for long autonomous lanes — nothing needed by the next session lives in a scratchpad, a monitor or chat** → `.claude/commands/session-handover.md` · _handover, context-clear, resume, durability, orchestration_
- 🟢 **PreToolUse(Bash) hook: block git push when origin/<branch> has commits HEAD lacks (another session pushed to the same branch)** → `hooks/push-guard.sh` · _hook, git, pretooluse, parallel-sessions_
- 🟡 **Read-only, scored, decision-ready backlog recap (impact x severity + reach, never ease) that waits for the owner's pick before anything runs** → `skills/backlog-review/SKILL.md` · _skill, backlog, prioritization, recap, read-only, workflow_
- 🟢 **Send a Telegram message from any script/cron/hook — env-driven (TELEGRAM_BOT_TOKEN, TELEGRAM_CHAT_ID), Markdown with plain-text fallback, no jq dependency** → `scripts/notify.sh` · _notify, telegram, cron, hooks_
- 🟢 **SessionStart hook: warn when the repo's pinned claude-common version is behind the newest local tag** → `hooks/version-check.sh` · _hook, session-start, sync_
- 🟡 **Stop hook: in autonomous mode, send the agent back to work when it stops without declaring BLOCKED, DONE or WAITING and .oracle/status.json still names a next step (max 3 in a row)** → `hooks/keep-going.sh` · _hook, stop, autonomy, oracle_
- 🟢 **Stop wasted spend on paid generative APIs — prompts reviewed by a stronger model before the call, free cost checks, a cost ledger, a budget cap with stop rules, and the proxy-injected API key pattern for cloud sessions** → `skills/paid-generation-gate/SKILL.md` · _skill, cost, generation, budget, review, api-keys_
- 🟢 **Structured, agent-emitted project status that a cross-project board can trust — never inferred from prose** → `.claude/commands/oracle-status.md` · _status, handover, oracle, coordination_
- 🟢 **Symlink shared commands/agents into ~/.claude (and optionally a target repo)** → `install.sh` · _setup, install_

## Debugging techniques
- 🟢 **Prove/disprove phantom-scroll & layout-void bugs in Next.js/Tailwind apps without auth, dev servers, or browser installs** → `docs/layout-measure-repro.md` · _debugging, css, playwright, nextjs, layout_

## Harness configuration pitfalls
- 🟢 **Never name a user-invocable skill after a Claude Code built-in command — the skill shadows the builtin and makes it unreachable** → `docs/skill-naming-collisions.md` · _skills, slash-commands, claude-code, naming, harness_

## From research (adopt)
_✅ = field-tested (trialed/in-use) · 🔬 = readme-verified only — trial before trusting._
- ✅ **Code-intelligence MCP: indexes a repo into a persistent knowledge graph for sub-ms queries so agents query instead of reading files (big token savings, 158 langs)** → `research/DeusData__codebase-memory-mcp.md` (`DeusData/codebase-memory-mcp` ⭐22669) · _trialed_
- 🔬 **Agentic dev methodology (spec to TDD to subagent-driven build) as auto-triggering composable skills; official Claude plugin marketplace** → `research/obra__superpowers.md` (`obra/superpowers` ⭐242371)
- 🔬 **Persistent cross-session memory: captures session activity, AI-compresses it, and injects relevant context into future sessions** → `research/thedotmack__claude-mem.md` (`thedotmack/claude-mem` ⭐85203)
- 🔬 **Claude Code skill/plugin: terse caveman-style output cuts ~75% of OUTPUT tokens while keeping technical accuracy** → `research/JuliusBrussee__caveman.md` (`JuliusBrussee/caveman` ⭐78262)
- 🔬 **Rust CLI proxy that filters/compresses common dev-command output (ls, cat, grep, git, test runners) before it reaches LLM context — 60-90% token reduction, single binary, <10ms overhead** → `research/rtk-ai__rtk.md` (`rtk-ai/rtk` ⭐72028)
- 🔬 **Curated Claude Code best practices: agents, commands, skills, orchestration workflows** → `research/shanraisshan__claude-code-best-practice.md` (`shanraisshan/claude-code-best-practice` ⭐69723)
- 🔬 **Lifecycle slash commands (spec→plan→build→test→review→ship) packaging engineering skills** → `research/addyosmani__agent-skills.md` (`addyosmani/agent-skills` ⭐68155)
- 🔬 **MCP server serving up-to-date version-specific library docs to agents** → `research/upstash__context7.md` (`upstash/context7` ⭐64079)
- 🔬 **Pre-indexed semantic code-intelligence graph for Claude Code/Cursor/Codex/etc — surgical context, fewer tool calls, 100% local, auto-syncs on code changes** → `research/colbymchenry__codegraph.md` (`colbymchenry/codegraph` ⭐61096)
- 🔬 **Compress tool outputs/logs/files/RAG before they reach the LLM — 60-95% fewer tokens; library + proxy + MCP server** → `research/headroomlabs-ai__headroom.md` (`headroomlabs-ai/headroom` ⭐54550)
- 🔬 **Official Google MCP server: live Chrome control for perf traces, network/console inspection, Puppeteer automation** → `research/ChromeDevTools__chrome-devtools-mcp.md` (`ChromeDevTools/chrome-devtools-mcp` ⭐51916)
- 🔬 **Archive of leaked system prompts incl. Claude Code + tool defs** → `research/asgeirtj__system_prompts_leaks.md` (`asgeirtj/system_prompts_leaks` ⭐47357)
- 🔬 **Official GitHub MCP server (repos, issues, PRs, Actions, security)** → `research/github__github-mcp-server.md` (`github/github-mcp-server` ⭐34162)
- 🔬 **Semantic symbol-level code retrieval/editing MCP toolkit (LSP-based)** → `research/oraios__serena.md` (`oraios/serena` ⭐31015)
- 🔬 **Official plugin: invoke OpenAI Codex from inside Claude Code for review/delegate/adversarial-review** → `research/openai__codex-plugin-cc.md` (`openai/codex-plugin-cc` ⭐28302)
- 🔬 **Open-source AI memory platform: persistent long-term memory for agents via a self-hosted knowledge graph; ingest any format, recall across sessions** → `research/topoteretes__cognee.md` (`topoteretes/cognee` ⭐26088)
- 🔬 **Distills a book/doc into a structured Agent Skill loaded lazily by chapter, claims 24x-51x fewer tokens than dumping full doc into context** → `research/virgiliojr94__book-to-skill.md` (`virgiliojr94/book-to-skill` ⭐19833)
- 🔬 **Coding-agent skill for multi-phase security audits: coverage ledger + isolated hunters + adversarial verifiers + schema-validated findings — a reusable pattern for our own security-review skill** → `research/cloudflare__security-audit-skill.md` (`cloudflare/security-audit-skill` ⭐18707)
- 🔬 **Converts documentation sites, GitHub repos, and PDFs into Claude AI skills automatically, with conflict detection and an MCP integration** → `research/yusufkaraaslan__Skill_Seekers.md` (`yusufkaraaslan/Skill_Seekers` ⭐14506)
- 🔬 **AI red-team platform with standalone MCP/skill/agent security scanner CLIs** → `research/Tencent__AI-Infra-Guard.md` (`Tencent/AI-Infra-Guard` ⭐5726)
- 🔬 **Fast/accurate code search library for agents — ~98% fewer tokens than grep+read, CPU-only, MCP server/CLI/subagent, 200x faster indexing than a code-specialized transformer** → `research/MinishLab__semble.md` (`MinishLab/semble` ⭐5658)
- 🔬 **Curated MCP server catalog + security/sandboxing checklist** → `research/appcypher__awesome-mcp-servers.md` (`appcypher/awesome-mcp-servers` ⭐5655)
- 🔬 **Single CLAUDE.md of 4 principles countering LLM coding pitfalls (assumptions, overengineering, drive-by edits)** → `research/multica-ai__andrej-karpathy-skills.md` (`multica-ai/andrej-karpathy-skills` ⭐4459)
- 🔬 **Native Rust browser-automation CLI; accessibility-tree snapshots with @eN refs, acted on one shell command at a time** → `research/vercel-labs__agent-browser.md` (`vercel-labs/agent-browser` ⭐4217)
- 🔬 **Hand-crafted, minimal-token-footprint Claude Code skills/plugins for context engineering and result quality — directly matches our token-thrift mission** → `research/NeoLabHQ__context-engineering-kit.md` (`NeoLabHQ/context-engineering-kit` ⭐1716)
- 🔬 **Cut context waste; checkpoint/restore across compaction; live token/$ + context-quality dashboard** → `research/alexgreensh__token-optimizer.md` (`alexgreensh/token-optimizer` ⭐1491)
- 🔬 **PreToolUse hook that semantically parses and blocks destructive git/filesystem commands (rm -rf, git checkout --, etc.) before Claude Code/Codex/Pi/other agents run them** → `research/kenryu42__claude-code-safety-net.md` (`kenryu42/claude-code-safety-net` ⭐1452)
- 🔬 **Drop-in Claude Code output-style markdown files (answer-first, concise-by-default) that cut response tokens as a side effect of being kind to attention — small, directly reusable asset** → `research/alexgreensh__attention-span.md` (`alexgreensh/attention-span` ⭐1123)
- 🔬 **Fully-local Claude Code session memory — condenses session logs into a resume-ready summary via a classical (non-LLM) Python summarizer, avoiding the cold-start re-explain tax at zero extra model cost** → `research/raiyanyahya__recall.md` (`raiyanyahya/recall` ⭐717)
- 🔬 **npx CLI scanning installed MCP server configs for tool-poisoning/exfiltration/cross-origin-escalation vulnerabilities** → `research/riseandignite__mcp-shield.md` (`riseandignite/mcp-shield` ⭐554)
- 🔬 **Zero-dependency pure-bash MCP server implementation (JSON-RPC over stdio, function-naming tool discovery)** → `research/muthuishere__mcp-server-bash-sdk.md` (`muthuishere/mcp-server-bash-sdk` ⭐512)
- 🔬 **Injected ruleset (terse prose + YAGNI-first code + tool-output compression) that measurably cuts an agent's output tokens (44% of baseline in published benchmarks incl. losses) — zero-dep, directly on our token-thrift mission** → `research/JayPokale__Chisle.md` (`JayPokale/Chisle` ⭐492)
- 🔬 **Anthropic's official Agent Skills examples + spec/template; canonical pattern reference for authoring skills** → `research/anthropics__skills.md` (`anthropics/skills` ⭐0)
- 🔬 **Multi-language code knowledge-graph RAG exposed as an MCP server for Claude Code to query/edit codebases** → `research/vitali87__code-graph-rag.md` (`vitali87/code-graph-rag` ⭐0)
- 🔬 **Claude Code plugin that cuts reply length ~50% by banning filler/metaphor/recap** → `research/lowenbjer__claude-terse.md` (`lowenbjer/claude-terse` ⭐0)
- 🔬 **Curated DESIGN.md files from popular brand design systems** → `research/VoltAgent__awesome-design-md.md` (`VoltAgent/awesome-design-md` ⭐0)
- 🔬 **Official Agent Skills for the Stitch MCP (design→code)** → `research/google-labs-code__stitch-skills.md` (`google-labs-code/stitch-skills` ⭐0)

See [`research/INDEX.md`](research/INDEX.md) for every analyzed repo, and query [`index.json`](index.json) programmatically.
<!-- END GENERATED -->
