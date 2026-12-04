#!/usr/bin/env bash
# meta: id=integrate-branches kind=script group="Save tokens / work efficiently" status=ready tags=git,merge,ci,agents,worktree intent="Merge agent branches in a clean detached worktree, run a configurable verify command, push only if it passes, keep a red branch for review"
# integrate-branches.sh - integrate agent branches OUTSIDE the main checkout, verify, push only if green.
#
# Usage: INTEGRATE_VERIFY='<cmd>' scripts/integrate-branches.sh [--fast] [--no-push] [<branch> ...]
#   no branches: verify and push what the checkout already has (pending local commits)
#   --fast       run $INTEGRATE_VERIFY_FAST instead of $INTEGRATE_VERIFY (docs/test-only changes)
#   --no-push    integrate and verify in the scratch worktree; do not push or move the checkout
# Env (all optional except INTEGRATE_VERIFY):
#   INTEGRATE_VERIFY       command run in the worktree (inside INTEGRATE_WORKDIR); exit 0 = green. REQUIRED.
#   INTEGRATE_VERIFY_FAST  command for --fast (default: same as INTEGRATE_VERIFY)
#   INTEGRATE_BRANCH       branch the checkout must be on and that gets pushed (default: current branch)
#   INTEGRATE_REMOTE       remote to push to (default: origin)
#   INTEGRATE_WORKDIR      subdirectory of the worktree where the verify command runs (default: .)
#   INTEGRATE_PREPARE      command run in the worktree before verify, e.g. 'ln -s "$INTEGRATE_REPO/app/node_modules" app/node_modules'
#   INTEGRATE_PORT         if set, abort when this local TCP port is busy (a stray preview server breaks e2e)
#   INTEGRATE_DOCS_RE      extended regex of paths that count as "docs only" (default: '(\.md$|^docs/)')
#   INTEGRATE_SCRATCH      scratch worktree path (default: ${TMPDIR:-/tmp}/integrate-wt)
#   INTEGRATE_RED_BRANCH   local branch that keeps a failed integration (default: integration/red)
# Exports to PREPARE/VERIFY: INTEGRATE_REPO (the main checkout path).
# Why: the main checkout never holds unpushed commits while a long verify runs, so an end-of-turn hook has nothing
# to reclaim and nothing races the verify.
# Steps:
#   1. detached worktree from the checkout HEAD; each branch merged --no-ff there
#   2. conflicts in Markdown-only files are united (scripts/md-union.py); any other conflict aborts the merge
#   3. PREPARE, then VERIFY (log next to the scratch dir)
#   4. green: push that commit to the branch and fast-forward the checkout to it
#      red: the worktree is removed but the commit stays on the red branch for inspection
#   5. if the remote advanced during verify with docs-only changes, they are merged in without re-verifying; if it
#      advanced with code, nothing is pushed (re-run the integration)
# Exit codes: 0 ok, 2 bad checkout/usage, 3 code conflict, 4 port busy, 5 verify red, 6 remote moved.
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO="$(git rev-parse --show-toplevel)"
BRANCH="${INTEGRATE_BRANCH:-$(git -C "$REPO" rev-parse --abbrev-ref HEAD)}"
REMOTE="${INTEGRATE_REMOTE:-origin}"
WORKDIR="${INTEGRATE_WORKDIR:-.}"
DOCS_RE="${INTEGRATE_DOCS_RE:-(\.md$|^docs/)}"
SCRATCH="${INTEGRATE_SCRATCH:-${TMPDIR:-/tmp}/integrate-wt}"
RED="${INTEGRATE_RED_BRANCH:-integration/red}"
FAST=0; PUSH=1; BRANCHES=()
for a in "$@"; do case "$a" in --fast) FAST=1;; --no-push) PUSH=0;; -h|--help) sed -n 2,34p "$0"; exit 0;; *) BRANCHES+=("$a");; esac; done
CMD="${INTEGRATE_VERIFY:-}"
[ "$FAST" = 1 ] && CMD="${INTEGRATE_VERIFY_FAST:-$CMD}"
[ -n "$CMD" ] || { echo "set INTEGRATE_VERIFY to the verification command" >&2; exit 2; }
export INTEGRATE_REPO="$REPO"

cd "$REPO"
# One integration at a time: a second run waits for the first instead of colliding with it.
GITDIR="$(git rev-parse --absolute-git-dir)"
exec 9>"$GITDIR/integrate.lock"; flock 9
[ "$(git rev-parse --abbrev-ref HEAD)" = "$BRANCH" ] || { echo "checkout is not on $BRANCH" >&2; exit 2; }
if git status --porcelain --untracked-files=no | grep -q .; then echo "uncommitted changes in the checkout; commit them first" >&2; exit 2; fi
if [ -n "${INTEGRATE_PORT:-}" ] && (exec 3<>/dev/tcp/127.0.0.1/"$INTEGRATE_PORT") 2>/dev/null; then
  echo "port $INTEGRATE_PORT is busy (stray server): kill it or wait" >&2; exit 4
fi

BASE="$(git rev-parse HEAD)"
rm -rf "$SCRATCH"; git worktree prune
git worktree add --detach "$SCRATCH" "$BASE" -q
cleanup() { cd "$REPO"; git worktree remove --force "$SCRATCH" 2>/dev/null || true; }
trap cleanup EXIT

cd "$SCRATCH"
for r in "${BRANCHES[@]}"; do
  if git merge-base --is-ancestor "$r" HEAD; then echo "= $r already integrated"; continue; fi
  echo "+ merge $r"
  if ! git merge --no-ff --no-edit "$r" >/dev/null; then
    CONF="$(git diff --name-only --diff-filter=U)"
    if [ -n "$CONF" ] && ! echo "$CONF" | grep -qv '\.md$' && python3 "$HERE/md-union.py" $CONF >/dev/null; then
      git add $CONF && git commit -q --no-edit && echo "  Markdown conflicts united: $CONF"
    else
      git merge --abort || true
      echo "CODE CONFLICT merging $r ($CONF): resolve by hand in a separate worktree and re-run." >&2; exit 3
    fi
  fi
done
HEAD_SHA="$(git rev-parse HEAD)"; SHORT="${HEAD_SHA:0:7}"

[ -z "${INTEGRATE_PREPARE:-}" ] || ( cd "$WORKDIR" && bash -c "$INTEGRATE_PREPARE" )
LOG="$SCRATCH.log"
echo "> verify $([ $FAST = 1 ] && echo fast || echo full) of $SHORT (log: $LOG)"
set +e
( cd "$WORKDIR" && bash -c "$CMD" ) >"$LOG" 2>&1
RC=$?
set -e
tail -20 "$LOG"

cd "$REPO"
if [ $RC != 0 ]; then
  git branch -f "$RED" "$HEAD_SHA" >/dev/null
  echo "VERIFY RED at $SHORT (exit $RC): not pushed. Commit kept on local branch $RED; log: $LOG" >&2; exit 5
fi
if [ $PUSH = 1 ]; then
  git fetch -q "$REMOTE" "$BRANCH"; REMOTE_SHA="$(git rev-parse FETCH_HEAD)"
  if ! git merge-base --is-ancestor "$REMOTE_SHA" "$HEAD_SHA"; then
    NEW="$(git diff --name-only "$(git merge-base "$REMOTE_SHA" "$HEAD_SHA")" "$REMOTE_SHA")"
    if echo "$NEW" | grep -qvE "$DOCS_RE"; then
      git branch -f "$RED" "$HEAD_SHA" >/dev/null
      echo "GREEN at $SHORT but the remote advanced with code; not pushed: re-run the integration" >&2; exit 6
    fi
    cd "$SCRATCH"; git merge --no-edit -q "$REMOTE_SHA" || { cd "$REPO"; echo "could not merge remote docs-only changes; resolve by hand" >&2; exit 6; }
    HEAD_SHA="$(git rev-parse HEAD)"; SHORT="${HEAD_SHA:0:7}"; cd "$REPO"
    echo "  remote had docs-only changes; merged into $SHORT"
  fi
  PUSHED=0
  for i in 1 2 3 4; do git push -q "$REMOTE" "$HEAD_SHA:refs/heads/$BRANCH" && { PUSHED=1; break; }; sleep $((2**i)); done
  [ $PUSHED = 1 ] || { echo "push failed after retries; checkout not moved (commit $SHORT is verified green)" >&2; exit 6; }
  git fetch -q "$REMOTE" "$BRANCH"
  git merge --ff-only -q "$HEAD_SHA"
  git branch -D "$RED" >/dev/null 2>&1 || true
  echo "pushed $SHORT to $BRANCH; checkout advanced to it"
else
  echo "green at $SHORT (not pushed): git merge --ff-only $SHORT to bring it in"
fi
