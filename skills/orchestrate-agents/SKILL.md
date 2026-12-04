---
name: orchestrate-agents
description: Use when the main agent turns a user request into work for subagents (define, build, review, integrate, publish), or when deciding who gets a task and on which model. The full coordinator cycle, delegate-vs-do-it-myself rules, model per task, concurrency cap, branch rules to paste into agent prompts, backup branches and safe pause.
kind: skill
status: experimental
group: Save tokens / work efficiently
intent: Coordinator playbook for the main agent - request-to-publish cycle, delegate or do it inline, model per task, CPU-bound agent cap, branch rules for agent prompts, wip backups, safe pause
tags: [skill, orchestration, subagents, git, models, integration, workflow]
---

# Orchestrate agents (coordinator playbook)

Followed by the **main agent (the coordinator)**. Spawned agents do not run this skill; paste the section *Branch rules* below into their prompt. Field-tested in one multi-agent project; adapt the names (base branch, verify command, ledger path) to yours.

## 1. The cycle (always in this order)
0. **Read the project's mistakes file** if it has one (a short "do not repeat" list; only the coordinator writes it, a new mistake is logged the moment it is found with an "instead do" line).
1. **Understand and register.** Every request, idea or complaint from the user goes into the request ledger (skill `request-ledger`) with the literal quote, in the same turn, even a loose idea. Then search the project's knowledge index and backlog. Classify: question / small fix / new work / decision for the user.
2. **Define** (skill `definition-gate`). A definition agent writes the spec: analysis, measured options, decisions with sources, plan, done criterion. It builds nothing.
3. **Check the gate.** Questions for the user (only theirs) go to the decisions page (skill `decisions-page`, `scripts/decisions-batch-check.py`), never to chat. If a question blocks the work, do not build it; whatever does not depend on the answer may be built.
4. **Build.** A builder follows the spec and decides nothing technical that is new; if something is undefined it stops and reports.
4b. **Lean review.** If a builder branch changes more than ~300 lines of code, a read-only reviewer (sonnet) answers GO, TRIM or NO-GO before integration. On TRIM the builder cuts first. Never loosen tests, validation, accessibility or determinism; deliberate shortcuts are marked with a `shortcut:` comment that says why.
5. **Integrate.** `scripts/integrate-branches.sh <branch>...` (merge in a clean worktree, verify, push only if green). On red, read the log and send the branch back to its author with `SendMessage` (keeps context) and the exact failure.
6. **Publish** whatever the user will look at, then tell the user once, short, with the full link.
7. **Record.** Move ledger rows only per the ledger rules (a request closes when the user can try it without touching settings, or discards it); update the decision log and backlog in the same commit; close answered questions on the decisions page. The final message names which requests are still open and why.

A one-line fix may compress steps 1-4 into a few sentences, but every step is touched.

## 2. Do it myself or delegate?
- **Myself:** read a file or log, a grep, a small docs/test edit, resolve a merge conflict, publish or ask, anything under ~5 tool calls.
- **Delegate:** a definition with measurements, a multi-file builder, a review that must not be biased by my own opinion, a broad search.
- **New agent or the same one:** if the task continues an existing agent's (fix its branch, adjust its spec), message that agent. Do not start a cold one.

## 3. Which model (the directive's floor; never inherit the coordinator's)
| Task | Model | Effort |
|---|---|---|
| Read a web page, read-only search | haiku (or Explore) | low |
| Builder with the complete code in the prompt, one file | haiku | low |
| Builder from a spec (the normal case) | sonnet | normal |
| Definition/spec of clear scope | sonnet | normal |
| Research with web sources | sonnet | normal |
| Scoped branch review, test fixes | sonnet | normal |
| Definition that needs measured design, balance or physics | opus | normal |
| Judge of proposals, audit of the test suite, refuting a "no bump needed" claim | opus | high |

Tie-break: if unsure between two, take the cheaper. If a task sticks twice, go up one tier on the last round (max 3 rounds per task).

## 4. Turns and load (cap by CPU)
- At most **min(3, CPUs-1)** agents at once. While the integration script runs, at most one other agent runs UI/e2e tests: load causes false timeouts and a red integration caused by load costs a long re-run.
- **Integrate as soon as a branch is ready.** Two branches that touch the same files are not built at the same time; if it already happened, the second merges the base before finishing.
- Docs-only branches are merged and pushed directly, without the verify run.
- Version numbers in shared contracts (API docs): the first branch to integrate takes the number; the others renumber to the next free one when they merge the base.
- If a failure smells like load, run that test alone 3 times; if it passes, push the same already-verified commit and note it. Never loosen the test.

## 5. Branch rules (paste or cite in every agent prompt)
- **Start from the base.** If the worktree is behind, `git reset --hard <base>` with a clean tree.
- **Merge the base at the end.** Markdown conflicts: `python3 scripts/md-union.py <file>`. Code conflicts: keep both behaviors. Check no conflict markers remain.
- **Commits:** exact paths, never `git add -A`, stash, later resets or clean; every commit ends with the session's attribution lines; do not push, the coordinator integrates.
- **Tests:** one at a time, only the ones touched; never the full verify; never loosen a test (change it only for a recorded decision).
- **When done:** remove helper symlinks, kill your servers, leave no background processes (an agent "waiting on its own work" burns load and tokens).
- **Report:** a few lines: what is done, tests, SHA, what needs a decision.

## 6. Questions and chat
- Ask the user only what is theirs: taste, priority, scope, money, their time. Technical things are measured or researched.
- If you disagree with the user, say so with evidence and a counter-proposal; the user decides, the decision is recorded.
- Chat: answer when asked and when a body of work finishes, in one short message with full links; do not narrate agent progress.
- A reference from the user ("check this out") is a starting point, not a law: widen beyond it (other examples, sources, tools).

## 7. Backups and safe pause
- **Backup branches:** a branch an agent delivered but that is not integrated yet is pushed as `wip/<id>` (`git push origin <branch>:refs/heads/wip/<id>`) so it survives the container. Only after the user allowed `wip/*` pushes. Never push to other branches; a `wip/*` branch is integrated only through the integration script.
- **Safe pause (tokens running out):** stop agents; save in-flight work (drafts, patches, harnesses) under `docs/handovers/<date>-*/`; write `docs/handovers/<date>-pause.md` (what is in flight, how to resume, order of what follows); commit and push. Integrations can continue with a script that needs no agent. On resume, check the remote log and relaunch whatever did not land. See also skills `prepare-clear`, `rehydrate`.

## 8. Known gap
Agent branches that exist only in the container are lost with it; the `wip/*` push above is the mitigation.
