#!/usr/bin/env python3
# meta: id=decisions-batch-check kind=script group="Save tokens / work efficiently" status=experimental tags=decisions,questions,validation,artifact,db intent="Validate the questions block of a document (one recommended option first, 2-4 options, unique ids, optional required sources) and emit ArtifactData batch files for skills/decisions-page"
"""decisions-batch-check.py - pull questions out of a document, validate them, build the batch for the decisions page.

Usage: python3 scripts/decisions-batch-check.py <doc.md> <group> <start_order> <out_dir> [--require-sources [--sources-root DIR]]

Reads the LAST ```json block of the document: a list of
  {id, title, context, sources?: [paths], options: [{id, label, desc?, recommended?}]}
Validates the shape the decisions-page template expects: ids unique; title is a question; context filled; 2 to 4
options with unique ids; exactly one `recommended`, and it is listed first. With --require-sources every question must
carry `sources` (the research/knowledge files read before asking) and each path must exist under --sources-root
(default: current directory); use it when your repo requires questions to be grounded in prior research.
Writes <out_dir>/<id>.json per question (open:true, group, order, title, context, options, sources) and
batch-N.json (<=50 `set` writes for ArtifactData batch, one file_path per question). It never touches the page: the
agent publishes the batch. Exit 1 with one line per problem when validation fails.
"""
import json
import os
import re
import sys


def main(argv) -> int:
    args = [a for a in argv if not a.startswith('--') or a == '--sources-root']
    require = '--require-sources' in argv
    root = '.'
    if '--sources-root' in argv:
        i = argv.index('--sources-root')
        root = argv[i + 1]
        args = [a for a in args if a not in ('--sources-root', root)]
    if len(args) != 4:
        print(__doc__); return 2
    doc, group, start, out = args[0], args[1], int(args[2]), args[3]
    blocks = re.findall(r'```json\n(.*?)```', open(doc, encoding='utf-8').read(), re.S)
    if not blocks:
        print(f'{doc}: no ```json block'); return 1
    qs = json.loads(blocks[-1])
    errs, seen = [], set()
    for q in qs:
        qid = q.get('id', '?')
        if qid in seen: errs.append(f'{qid}: duplicate id')
        seen.add(qid)
        ops = q.get('options', [])
        if not 2 <= len(ops) <= 4: errs.append(f'{qid}: {len(ops)} options (need 2 to 4)')
        if len({o.get('id') for o in ops}) != len(ops): errs.append(f'{qid}: option ids not unique')
        if sum(bool(o.get('recommended')) for o in ops) != 1: errs.append(f'{qid}: need exactly one recommended option')
        elif not ops[0].get('recommended'): errs.append(f'{qid}: the recommended option goes first')
        for k in ('title', 'context'):
            if not q.get(k): errs.append(f'{qid}: missing {k}')
        if not q.get('title', '').rstrip().endswith('?'): errs.append(f'{qid}: title must be a question')
        src = q.get('sources')
        if require:
            if not isinstance(src, list) or not src: errs.append(f'{qid}: missing `sources`')
            else:
                for s in src:
                    if not os.path.exists(os.path.join(root, s)): errs.append(f'{qid}: source {s} does not exist')
    if errs:
        print('\n'.join(errs)); return 1
    os.makedirs(out, exist_ok=True)
    writes = []
    for n, q in enumerate(qs):
        d = {'open': True, 'group': group, 'order': start + n, 'title': q['title'], 'context': q['context'], 'options': q['options']}
        if q.get('sources'): d['sources'] = q['sources']
        p = os.path.abspath(os.path.join(out, f"{q['id']}.json"))
        json.dump(d, open(p, 'w', encoding='utf-8'), ensure_ascii=False)
        writes.append({'op': 'set', 'collection': 'questions', 'doc_id': q['id'], 'file_path': p})
    chunks = [writes[k:k + 50] for k in range(0, len(writes), 50)]
    for k, c in enumerate(chunks):
        json.dump(c, open(os.path.join(out, f'batch-{k + 1}.json'), 'w'), ensure_ascii=False)
    print(f'{len(qs)} questions, order {start}..{start + len(qs) - 1}, {len(chunks)} batch file(s) in {out}')
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
