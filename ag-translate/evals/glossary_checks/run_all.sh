#!/usr/bin/env bash
# Run every glossary check pair (Sage side + OSCAR side) and compare the
# canonical checkpoints. This is the executable evidence behind the CONFIRMED
# tags in references/sage_oscar_glossary_*.md, and a regression test for when
# Sage or OSCAR is upgraded (OSCAR in particular renames functions often).
#
# Usage:  ./run_all.sh [core|commalg|polyhedral|traps ...]     (default: all)
# Needs `sage` (see scripts/run_sage.sh for discovery) and `julia` with Oscar.
set -uo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
SCRIPTS="$HERE/../../scripts"
export AG_SCRIPTS="$SCRIPTS"
OUT="${TMPDIR:-/tmp}/ag_glossary_checks.$$"
mkdir -p "$OUT"
cd "$HERE"

groups=("$@")
[ ${#groups[@]} -eq 0 ] && groups=(core commalg polyhedral traps)

# Documented traps: same-looking call, different result (see the TRAP rows).
trap_names() { sed -n 's/^# TRAPS: //p' "$1.sage" | tr -d ' '; }

rc=0
for g in "${groups[@]}"; do
  echo "=== $g"
  "$SCRIPTS/run_sage.sh" "$g.sage" > "$OUT/$g.sage.out" 2>&1 || { echo "Sage side failed:"; tail -5 "$OUT/$g.sage.out"; rc=1; }
  "$SCRIPTS/run_julia.sh" "$g.jl"  > "$OUT/$g.jl.out"   2>&1 || { echo "OSCAR side failed:"; tail -5 "$OUT/$g.jl.out"; rc=1; }
  python3 "$SCRIPTS/compare_checkpoints.py" "$OUT/$g.sage.out" "$OUT/$g.jl.out" --expect-diff "$(trap_names "$g")" | grep -v '^\[       match\]' || true
  python3 "$SCRIPTS/compare_checkpoints.py" "$OUT/$g.sage.out" "$OUT/$g.jl.out" --expect-diff "$(trap_names "$g")" >/dev/null || rc=1
done
echo; [ $rc -eq 0 ] && echo "ALL GLOSSARY CHECKS PASSED" || echo "SOME GLOSSARY CHECKS FAILED (outputs in $OUT)"
exit $rc
