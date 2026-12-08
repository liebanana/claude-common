#!/usr/bin/env python3
# meta: id=pr-safety-scan kind=script group="Contribute back" status=ready tags=security,review,pr,public-repo intent="Scan the added lines of a PR diff for secrets, host paths, PII and project-specific terms before merging into a public repo"
"""
pr-safety-scan.py — deterministic pre-merge scan for a PUBLIC repo.

Reads a unified diff on stdin (e.g. `gh pr diff N`) and checks only ADDED lines for:
  secret      API keys / tokens / private keys / key=value secrets (patterns shared with redact.py)
  host-path   absolute home paths (/home/<user>, /Users/<user>, C:\\Users\\<user>)
  email       e-mail addresses (noreply / example domains allowed)
  chat-id     Telegram-style chat ids (chat_id followed by a long number)
  webhook     webhook / backend URLs that usually embed a credential or a private project ref
  private     host-specific private terms: project names, personal domains, employer names...

The private-term list is NOT in this repo (it would leak exactly what it protects). It is read from
the host's gitignored registry: `private_terms` (and optional `allow_terms`) in
sync/consumers.local.json, or the file named by $CLAUDE_COMMON_MANIFEST. Terms match as whole words,
case-insensitive. Generated files (index.json, CATALOG.md, research/INDEX.md) are skipped: they are
rebuilt from sources that are scanned. So is this scanner's own test, whose fixtures are fake on purpose.

Usage:  gh pr diff 12 | python3 scripts/pr-safety-scan.py [--registry FILE] [--json]
Exit:   0 = clean, 1 = findings, 2 = usage error.
"""
import json, os, re, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from redact import _PATTERNS as _SECRET_PATTERNS  # noqa: E402

# redact.py's key=value rule is tuned for scrubbing logs ("token xyz" too); in Markdown prose it flags
# "Token / effectiveness angle". Here a secret assignment needs an = or : and a 12+ char opaque value.
_KEY_VALUE_RE = re.compile(r"(?i)\b(?:[a-z0-9_]*(?:token|secret|passw(?:or)?d|api[_-]?key|access[_-]?key))[\"']?\s*[=:]\s*[\"']?"
                           r"(?![<{$]|\[|your|xxx|changeme|example|placeholder|redacted)[A-Za-z0-9_./+=-]{12,}")

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
GENERATED = {"index.json", "CATALOG.md", "research/INDEX.md"}
FIXTURES = {"tests/pr-safety-scan-test.sh"}  # deliberately fake findings

# redact.py's bare-hex rule exists to scrub logs; in a diff it flags every git SHA, so drop it here.
_SECRETS = re.compile("|".join(f"(?:{p})" for p in _SECRET_PATTERNS if p != r"\b[0-9a-f]{32,}\b")
                      + r"|-----BEGIN [A-Z ]*PRIVATE KEY-----")
CHECKS = [
    ("host-path", re.compile(r"(?<![\w$~])/home/[a-z_][\w.-]*|/Users/[A-Za-z][\w.-]*|[A-Za-z]:\\\\?Users\\\\?[A-Za-z]")),
    ("email", re.compile(r"[A-Za-z0-9._%+-]+@[A-Za-z0-9-]+(?:\.[A-Za-z0-9-]+)*\.[A-Za-z]{2,}")),
    ("chat-id", re.compile(r"(?i)chat[_ -]?id\W{0,4}-?\d{6,}")),
    ("webhook", re.compile(r"(?i)hooks\.slack\.com/services/\S+|discord(?:app)?\.com/api/webhooks/\S+"
                           r"|https?://\S+/webhook(?:-test)?/[A-Za-z0-9-]{8,}|\b[a-z0-9]{20}\.supabase\.co\b")),
]
EMAIL_OK = re.compile(r"(?i)@(?:users\.noreply\.github\.com|noreply\.[\w.]+|anthropic\.com|example\.(?:com|org|net))$|^noreply@")


def load_terms(path):
    if not path or not os.path.isfile(path):
        return [], []
    try:
        doc = json.load(open(path, encoding="utf-8"))
    except (OSError, ValueError):
        return [], []
    return [t for t in doc.get("private_terms", []) if t], [t for t in doc.get("allow_terms", []) if t]


def added_lines(diff):
    """Yield (file, new_line_no, text) for every added line of a unified diff."""
    path, n = None, 0
    for raw in diff.splitlines():
        if raw.startswith("+++ "):
            p = raw[4:].strip()
            path = None if p == "/dev/null" else re.sub(r"^b/", "", p)
        elif raw.startswith("@@"):
            m = re.search(r"\+(\d+)", raw)
            n = int(m.group(1)) if m else 0
        elif raw.startswith("+") and not raw.startswith("+++"):
            if path:
                yield path, n, raw[1:]
            n += 1
        elif not raw.startswith("-"):
            n += 1


def scan(diff, terms, allow):
    private = re.compile(r"(?i)(?<![\w-])(?:" + "|".join(re.escape(t) for t in terms) + r")(?![\w-])") if terms else None
    findings = []
    for path, n, text in added_lines(diff):
        if path in GENERATED or path in FIXTURES:
            continue
        probe = text
        for a in allow:
            probe = re.sub(re.escape(a), " ", probe, flags=re.I)
        hits = []
        if _SECRETS.search(probe) or _KEY_VALUE_RE.search(probe):
            hits.append(("secret", "(value withheld)"))  # never echo a secret
        for cls, rx in CHECKS:
            for m in rx.finditer(probe):
                if cls == "email" and EMAIL_OK.search(m.group(0)):
                    continue
                hits.append((cls, m.group(0)[:60]))
        if private:
            hits += [("private", m.group(0)) for m in private.finditer(probe)]
        findings += [{"file": path, "line": n, "class": c, "match": s} for c, s in hits]
    return findings


def main(argv):
    registry = os.environ.get("CLAUDE_COMMON_MANIFEST") or os.path.join(ROOT, "sync", "consumers.local.json")
    as_json = False
    args = list(argv)
    while args:
        a = args.pop(0)
        if a == "--registry" and args:
            registry = args.pop(0)
        elif a == "--json":
            as_json = True
        elif a in ("-h", "--help"):
            print(__doc__)
            return 0
        else:
            print(f"unknown arg: {a}", file=sys.stderr)
            return 2
    terms, allow = load_terms(registry)
    findings = scan(sys.stdin.read(), terms, allow)
    if as_json:
        print(json.dumps({"private_terms_loaded": len(terms), "findings": findings}))
    else:
        if not terms:
            print("[pr-safety-scan] note: no private_terms loaded; project-specific check skipped", file=sys.stderr)
        for f in findings:
            print(f"{f['file']}:{f['line']}: {f['class']}: {f['match']}")
    return 1 if findings else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
