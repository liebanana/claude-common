#!/usr/bin/env bash
# Tests scripts/request-ledger-check.py and scripts/decisions-batch-check.py with minimal fixtures.
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; R="$(cd "$HERE/.." && pwd)"
. "$HERE/lib/assert.sh"
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
cat > "$T/ok.md" <<'X'
# Requests
## Open
`R-002`
## Log
| id | date | request (verbatim) | state | where |
|---|---|---|---|---|
| R-001 | 2026-01-01 | "a" | shipped | x |
| R-002 | 2026-01-02 | "b" | pending | y |
X
python3 "$R/scripts/request-ledger-check.py" "$T/ok.md" >/dev/null; assert_eq "$?" 0 "ledger ok"
sed 's/`R-002`/`R-001`/' "$T/ok.md" > "$T/open.md"; python3 "$R/scripts/request-ledger-check.py" "$T/open.md" >/dev/null; assert_eq "$?" 1 "open list mismatch"
sed 's/pending/bogus/' "$T/ok.md" > "$T/st.md"; python3 "$R/scripts/request-ledger-check.py" "$T/st.md" >/dev/null; assert_eq "$?" 1 "bad state"
sed 's/R-002 | 2026-01-02/R-003 | 2026-01-02/' "$T/ok.md" > "$T/id.md"; python3 "$R/scripts/request-ledger-check.py" "$T/id.md" >/dev/null; assert_eq "$?" 1 "non-consecutive id"
sed 's/2026-01-02/2025-12-31/' "$T/ok.md" > "$T/dt.md"; python3 "$R/scripts/request-ledger-check.py" "$T/dt.md" >/dev/null; assert_eq "$?" 1 "dates out of order"

printf 'notes\n' > "$T/n.md"
cat > "$T/q.md" <<'X'
text
```json
[{"id":"q1","title":"Which?","context":"c","sources":["n.md"],"options":[{"id":"a","label":"A","recommended":true},{"id":"b","label":"B"}]}]
```
X
python3 "$R/scripts/decisions-batch-check.py" "$T/q.md" g 1 "$T/out" --require-sources --sources-root "$T" >/dev/null; assert_eq "$?" 0 "questions ok"
assert_file "$T/out/q1.json"; assert_file "$T/out/batch-1.json"
sed 's/"recommended":true/"recommended":false/' "$T/q.md" > "$T/q2.md"; python3 "$R/scripts/decisions-batch-check.py" "$T/q2.md" g 1 "$T/o2" >/dev/null; assert_eq "$?" 1 "no recommended"
sed 's/"n.md"/"missing.md"/' "$T/q.md" > "$T/q3.md"; python3 "$R/scripts/decisions-batch-check.py" "$T/q3.md" g 1 "$T/o3" --require-sources --sources-root "$T" >/dev/null; assert_eq "$?" 1 "missing source"
finish ledger-and-decisions-test
