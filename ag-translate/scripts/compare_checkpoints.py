#!/usr/bin/env python3
"""
Compare two runs' checkpoint lines (the `@@CP name = value` format emitted by
ag_canon.jl / ag_canon.sage) and report per-checkpoint match / mismatch.

Usage:
    python3 compare_checkpoints.py <run_a.out> <run_b.out> [--json]
    python3 compare_checkpoints.py <run_a.out> <run_b.out> --only name1,name2

    python3 compare_checkpoints.py <run_a.out> <run_b.out> --expect-diff trap_a,trap_b

`--expect-diff` names checkpoints that are DOCUMENTED TRAPS: the two systems are
known to disagree there (same-looking call, different result -- see the TRAP
rows in the Sage<->OSCAR glossaries). They count as OK only while they still
differ; if one starts to agree (a system changed behavior) it is reported so the
glossary row can be retired.

Exit status: 0 if every checkpoint present in BOTH runs matches (or differs as
expected) and none is missing from either side; 1 otherwise (mismatch or
missing); 2 on usage / parse errors. A checkpoint missing on one side is a failure, not a pass:
"one side crashed before reaching it" must never look like agreement.

Also surfaces the Oscar-nativeness audit lines (`@@AUDIT ...`) from either
run, since those are part of the verification verdict for Julia-target
translations (see references/oscar_first_policy.md).
"""
import argparse
import json
import re
import sys
from pathlib import Path

CP = re.compile(r"^@@CP (\S+) = (.*)$")
AUDIT = re.compile(r"^@@AUDIT (.*)$")


def parse(path):
    cps, audits = {}, []
    dup = []
    for line in Path(path).read_text(errors="replace").splitlines():
        m = CP.match(line)
        if m:
            name, val = m.group(1), m.group(2)
            if name in cps:
                dup.append(name)
            cps[name] = val
            continue
        m = AUDIT.match(line)
        if m and not m.group(1).startswith("-SUMMARY"):
            audits.append(m.group(1))
    return cps, audits, dup


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("a")
    ap.add_argument("b")
    ap.add_argument("--json", action="store_true")
    ap.add_argument("--only", help="comma-separated checkpoint names to compare")
    ap.add_argument("--expect-diff", default="", help="comma-separated checkpoint names that are documented traps (must differ)")
    args = ap.parse_args()

    try:
        a, audit_a, dup_a = parse(args.a)
        b, audit_b, dup_b = parse(args.b)
    except OSError as e:
        print(f"ERROR: {e}", file=sys.stderr)
        return 2

    names = list(dict.fromkeys(list(a) + list(b)))
    if args.only:
        wanted = set(args.only.split(","))
        names = [n for n in names if n in wanted]

    expect_diff = {s for s in args.expect_diff.split(",") if s}
    rows, ok = [], True
    for n in names:
        if n not in a:
            rows.append({"name": n, "status": "missing-in-A", "a": None, "b": b[n]})
            ok = False
        elif n not in b:
            rows.append({"name": n, "status": "missing-in-B", "a": a[n], "b": None})
            ok = False
        elif n in expect_diff:
            if a[n] != b[n]:
                rows.append({"name": n, "status": "trap-differs", "a": a[n], "b": b[n]})
            else:
                rows.append({"name": n, "status": "TRAP-GONE", "a": a[n], "b": b[n]})
                ok = False
        elif a[n] == b[n]:
            rows.append({"name": n, "status": "match", "a": a[n], "b": b[n]})
        else:
            rows.append({"name": n, "status": "MISMATCH", "a": a[n], "b": b[n]})
            ok = False

    if args.json:
        print(json.dumps({"ok": ok, "checkpoints": rows,
                          "audit_a": audit_a, "audit_b": audit_b,
                          "duplicate_names": sorted(set(dup_a + dup_b))}, indent=2))
    else:
        for r in rows:
            print(f"[{r['status']:>12}] {r['name']}")
            if r["status"] not in ("match",):
                print(f"      A: {r['a']}")
                print(f"      B: {r['b']}")
        n_ok = sum(r["status"] in ("match", "trap-differs") for r in rows)
        n_trap = sum(r["status"] == "trap-differs" for r in rows)
        print(f"\n{n_ok}/{len(rows)} checkpoints as expected ({n_trap} documented traps differ, as they should)")
        for who, au in (("A", audit_a), ("B", audit_b)):
            for line in au:
                print(f"[audit {who}] {line}")
        for d in sorted(set(dup_a + dup_b)):
            print(f"[warning] checkpoint name reused: {d} (last value wins)")
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
