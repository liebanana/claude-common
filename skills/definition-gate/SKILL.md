---
name: definition-gate
description: Use before launching any builder agent or starting a non-trivial build, and whenever the user asks to research, investigate, analyze, discover or check something. A definition gate (research done and indexed, spec has no open technical decisions, user questions asked once and answered, plan with tests and done criterion) and the rule that investigating is not implementing.
kind: skill
status: experimental
group: Save tokens / work efficiently
intent: Gate before building - research indexed, spec decided with sources, user questions asked once together and answered, plan with tests and done criterion; research requests end in a document, not code
tags: [skill, workflow, spec, planning, research, agents]
---

# Definition gate (define before you build)

Born from a recurring failure: work started without a clear flow, then the user was asked things that should already have been researched. Two rules fix it.

## Rule A - the gate before any builder

No builder agent is launched (and you do not start building non-trivial work yourself) until **all** of this is written in the spec:

1. **Research is done and indexed.** The research the work needs already exists in the project's knowledge index (a file like `docs/KNOWLEDGE.md`); if it is missing, research first and add it to the index in the same commit.
2. **No open technical decisions or unsourced numbers.** Every provisional figure and technical choice is decided, with its source (a measurement, a doc, a research note).
3. **User questions were asked once, together, and are answered.** Only questions that are the user's (taste, priority, scope, money, their time). All at once, via the decisions page (skill `decisions-page`; `scripts/decisions-batch-check.py` validates the format and can require `sources`), never dripped in chat. Before asking, read every index row that touches the topic and state in the question's context what the research concludes and why it cannot decide alone. Before applying an answer, check it against that same research; if they clash, say so (disagreement with evidence and a counter-proposal is expected both ways).
4. **A plan exists:** steps, tests, and a done criterion.

The builder decides nothing technical that is new. If something undefined appears, it **stops and reports**; the coordinator defines it, then resumes. Work that does not depend on a pending answer may proceed.

Quick check (answer all four before spawning):
- Which index rows did I read, and where are they cited in the spec?
- Which numbers or choices in the spec lack a source?
- Which user questions are still open, and does the build depend on them?
- What is the test list and the done criterion?

## Rule B - investigating is not implementing

A request to **search, investigate, discover, analyze or check** ends in a **document** (indexed in the knowledge index) with a recommendation and, if needed, questions on the decisions page. **Nothing is built** until the user asks for it and the work passes Rule A. Do not "helpfully" implement the recommendation.

## Why both
Rule A stops builders from guessing; Rule B stops research requests from silently turning into code. Together they keep the user's time for their own decisions.

Related: `orchestrate-agents` (the cycle that calls this gate at step 3), `request-ledger` (every request is recorded first).
