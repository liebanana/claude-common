#!/usr/bin/env bash
# Exercises scripts/integrate-branches.sh and scripts/md-union.py in throwaway git repos (no network).
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; R="$(cd "$HERE/.." && pwd)"
. "$HERE/lib/assert.sh"
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
G() { git -C "$T/work" -c user.email=t@t -c user.name=t "$@"; }
git init -q --bare -b main "$T/remote.git"
git clone -q "$T/remote.git" "$T/work" 2>/dev/null
echo base > "$T/work/a.txt"; printf '# Log\n\n- one\n' > "$T/work/log.md"
G add a.txt log.md; G commit -qm base; G push -q origin main
export INTEGRATE_SCRATCH="$T/wt"
run() { (cd "$T/work" && "$R/scripts/integrate-branches.sh" "$@" 2>&1); }

# 1. green: two branches, the Markdown conflict is united, pushed
G checkout -q -b b1 main; printf -- '- two\n' >> "$T/work/log.md"; echo x > "$T/work/x.txt"; G add log.md x.txt; G commit -qm b1
G checkout -q -b b2 main; printf -- '- three\n' >> "$T/work/log.md"; G add log.md; G commit -qm b2
G checkout -q main
out=$(INTEGRATE_VERIFY='test -f x.txt && grep -q three log.md' run b1 b2); assert_eq "$?" 0 "green exit"
assert_eq "$(G rev-parse HEAD)" "$(git -C "$T/remote.git" rev-parse main)" "pushed and checkout advanced"
assert_grep 'one' "$T/work/log.md"; assert_grep 'two' "$T/work/log.md"; assert_grep 'three' "$T/work/log.md"

# 2. red: verify fails, nothing pushed, red branch kept
G checkout -q -b b3 main; echo y > "$T/work/y.txt"; G add y.txt; G commit -qm b3; G checkout -q main
before=$(git -C "$T/remote.git" rev-parse main)
out=$(INTEGRATE_VERIFY='false' run b3); assert_eq "$?" 5 "red exit"
assert_eq "$(git -C "$T/remote.git" rev-parse main)" "$before" "red not pushed"
G rev-parse --verify -q integration/red >/dev/null || _fail "red branch kept"

# 3. code conflict aborts with 3
G checkout -q -b c1 main; echo one > "$T/work/a.txt"; G add a.txt; G commit -qm c1
G checkout -q -b c2 main; echo two > "$T/work/a.txt"; G add a.txt; G commit -qm c2; G checkout -q main
out=$(INTEGRATE_VERIFY='true' run c1 c2); assert_eq "$?" 3 "conflict exit"

# 4. missing verify command
out=$(run); assert_eq "$?" 2 "needs INTEGRATE_VERIFY"
finish integrate-branches-test
