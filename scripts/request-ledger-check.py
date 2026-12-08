#!/usr/bin/env python3
# meta: id=request-ledger-check kind=script group="Save tokens / work efficiently" status=ready tags=ledger,requests,validation,markdown intent="Dependency-free validator for a docs/REQUESTS.md ledger: consecutive ids, ISO dates in order, allowed states, quote length, and an Open list equal to the rows not closed"
"""request-ledger-check.py - validate a request ledger (see skills/request-ledger).

Usage: python3 scripts/request-ledger-check.py [docs/REQUESTS.md] [--prefix R] [--states a,b,c] [--closed x,y] [--max-quote 200]
Exit 0 when valid, 1 with one line per problem, 2 on usage/IO errors.

Expected file shape:
  ## Open
  `R-002`, `R-005`            <- exactly the ids of rows whose state is not closed, in table order
  ## Log
  | id | date | request (verbatim) | state | where |
  |---|---|---|---|---|
  | R-001 | 2026-01-31 | "the user's own words" | shipped | path or note |

Checks: five filled columns; ids unique and consecutive from <prefix>-001; ISO dates, non-decreasing; state in the
allowed set; quote <= --max-quote chars; the Open list equals the not-closed rows.
Defaults: states pending, idea, defined, built-hidden, shipped, waiting-on-user, discarded; closed = shipped, discarded.
"""
import re
import sys

DEFAULT_STATES = ['pending', 'idea', 'defined', 'built-hidden', 'shipped', 'waiting-on-user', 'discarded']
DEFAULT_CLOSED = ['shipped', 'discarded']


def parse_args(argv):
    o = {'path': 'docs/REQUESTS.md', 'prefix': 'R', 'states': DEFAULT_STATES, 'closed': DEFAULT_CLOSED, 'max': 200}
    i = 0
    while i < len(argv):
        a = argv[i]
        if a in ('--prefix', '--states', '--closed', '--max-quote'):
            if i + 1 >= len(argv):
                raise SystemExit(f'{a} needs a value')
            v = argv[i + 1]
            i += 1
            if a == '--prefix': o['prefix'] = v
            elif a == '--states': o['states'] = [s.strip() for s in v.split(',')]
            elif a == '--closed': o['closed'] = [s.strip() for s in v.split(',')]
            else: o['max'] = int(v)
        elif a in ('-h', '--help'):
            print(__doc__); raise SystemExit(0)
        else:
            o['path'] = a
        i += 1
    return o


def main(argv) -> int:
    try:
        o = parse_args(argv)
        text = open(o['path'], encoding='utf-8').read()
    except (OSError, ValueError, SystemExit) as e:
        if isinstance(e, SystemExit) and e.code == 0: return 0
        print(f'error: {e}', file=sys.stderr); return 2
    rows = []
    for line in text.split('\n'):
        if re.match(r'^\|\s*' + re.escape(o['prefix']) + r'-\d+\s', line):
            c = [s.strip() for s in line.strip().strip('|').split('|')]
            rows.append(c)
    errs = []
    if not rows: errs.append('no rows found')
    for c in rows:
        if len(c) != 5 or not all(c):
            errs.append(f'{c[0] if c else "?"}: needs five filled columns (id, date, request, state, where)')
    rows = [c for c in rows if len(c) == 5]
    ids = [c[0] for c in rows]
    want = [f"{o['prefix']}-{i + 1:03d}" for i in range(len(rows))]
    if ids != want: errs.append(f'ids not unique/consecutive: got {ids[:5]}..., expected {want[:5]}...')
    for c in rows:
        if not re.match(r'^\d{4}-\d{2}-\d{2}$', c[1]): errs.append(f'{c[0]}: date "{c[1]}" is not ISO (YYYY-MM-DD)')
        if c[3] not in o['states']: errs.append(f'{c[0]}: state "{c[3]}" not in {o["states"]}')
        if len(c[2]) > o['max']: errs.append(f'{c[0]}: quote is {len(c[2])} chars (max {o["max"]})')
    dates = [c[1] for c in rows]
    if dates != sorted(dates): errs.append('dates are not in non-decreasing order')
    m = re.search(r'^## Open\s*\n(.*?)(?=^## |\Z)', text, re.S | re.M)
    if not m: errs.append('missing "## Open" section')
    else:
        listed = re.findall(r'`(' + re.escape(o['prefix']) + r'-\d+)`', m.group(1))
        expected = [c[0] for c in rows if c[3] not in o['closed']]
        if listed != expected:
            errs.append(f'Open list mismatch: missing {[x for x in expected if x not in listed]}, extra {[x for x in listed if x not in expected]}'
                        + ('' if sorted(listed) != sorted(expected) else ' (same ids, wrong order)'))
    if errs:
        print('\n'.join(errs)); return 1
    print(f'ok: {len(rows)} requests, {len([c for c in rows if c[3] not in o["closed"]])} open')
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
