---
name: request-ledger
description: Use when the user makes any request, idea or complaint (including loose ideas like "another idea..." or "what else?"), and before every final message. Keeps a REQUESTS ledger with the literal quote, closed only when the user can try it without touching settings or discards it; final messages list what is still open.
kind: skill
status: experimental
group: Save tokens / work efficiently
intent: Per-project request ledger (docs/REQUESTS.md) - every user request recorded with its literal quote the same turn, closed only when the user can try it by default; validator script keeps the format honest
tags: [skill, requests, ledger, communication, accountability]
---

# Request ledger

Born from the user having to repeat requests that were forgotten or built hidden. The ledger makes every request visible until the user can actually try it.

## Rules
1. **Every request enters the ledger in the same turn it arrives**, with the user's **literal quote** (<= 200 chars; trim with an ellipsis, never paraphrase). This includes loose ideas, "what else?" and complaints. Do this before doing anything else with it.
2. **A request is done only when** the user can see/try it in the product **by default, without touching any setting**, or when **the user discards it** (quote the discard). Built but switched off, behind a debug/tune panel, or waiting on a decision = still open.
3. **Open work comes before new work nobody asked for.**
4. **Before every final message,** check the Open list; the message says which requests are still open and why (one short line each).
5. Update the ledger in the same commit that changes a row's state.

## File shape (`docs/REQUESTS.md`)
```
## Open
`R-002`, `R-005`

## Log
| id | date | request (verbatim) | state | where |
|---|---|---|---|---|
| R-001 | 2026-01-31 | "the user's own words" | shipped | path, decision or note |
```
States: `pending`, `idea`, `defined`, `built-hidden`, `shipped`, `waiting-on-user`, `discarded`. Closed = `shipped`, `discarded`. The Open list is exactly the not-closed ids, in table order. Ids are consecutive from `R-001`; dates are ISO and non-decreasing. `where` points at the evidence (file, decision, spec); if the detail is secret or private, say so instead of quoting it.

## Validate
```bash
python3 scripts/request-ledger-check.py docs/REQUESTS.md            # defaults above
python3 scripts/request-ledger-check.py docs/REQUESTS.md --prefix P --states "pending,done,dropped" --closed "done,dropped"
```
Zero dependencies; wire it into the project's test run so the format cannot rot. Scope note at the top of the file should say what the ledger covers and from which date.

Related: `orchestrate-agents` (step 1 registers, step 7 records), `definition-gate`.
