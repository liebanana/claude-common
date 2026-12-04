#!/usr/bin/env python3
# meta: id=md-union kind=script group="Save tokens / work efficiently" status=ready tags=git,merge,markdown,conflicts intent="Resolve git merge conflicts in append-only Markdown files by keeping both sides (ours first); refuses non-.md files and leftover markers"
"""md-union.py - resolve merge conflicts in Markdown where both branches only ADDED text (logs, indexes, decision lists).

Usage: python3 scripts/md-union.py <file.md> [...]
For every <<<<<<< / ======= / >>>>>>> block keeps both sides, ours first. Exits 1 if a file is not .md, has no
markers, or any marker is left over: then resolve it by hand. Never use it on code, where uniting both sides is
almost never correct. Used by scripts/integrate-branches.sh.
"""
import re, sys

PAT = re.compile(r'<<<<<<< [^\n]*\n(.*?)=======\n(.*?)>>>>>>> [^\n]*\n', re.S)


def main() -> int:
    if len(sys.argv) < 2:
        print(__doc__)
        return 2
    ok = True
    for p in sys.argv[1:]:
        if not p.endswith('.md'):
            print(f'{p}: not Markdown, resolve by hand')
            ok = False
            continue
        t = open(p, encoding='utf-8').read()
        if '<<<<<<<' not in t:
            print(f'{p}: no conflict markers')
            ok = False
            continue
        t2 = PAT.sub(lambda m: m.group(1) + ('' if m.group(1).endswith('\n\n') else '\n') + m.group(2), t)
        if any(s in t2 for s in ('<<<<<<<', '>>>>>>>', '\n=======\n')):
            print(f'{p}: markers left over, resolve by hand')
            ok = False
            continue
        open(p, 'w', encoding='utf-8').write(t2)
        print(f'{p}: united')
    return 0 if ok else 1


if __name__ == '__main__':
    sys.exit(main())
