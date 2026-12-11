#!/usr/bin/env python3
"""
Static "native-first" lint for translated code.

Julia target (default): enforces the Oscar-first policy
(references/oscar_first_policy.md) -- the translated file should depend on
`Oscar` and nothing else, and mathematical objects should be Oscar objects,
not Julia-native stand-ins (Rational{Int}, Matrix{Float64}, BigInt, ...).

Sage target (--target sage): the mirror image -- prefer Sage-native parents and
elements over numpy / sympy / fractions / math.

Usage:
    python3 check_oscar_only.py translated.jl
    python3 check_oscar_only.py translated.jl --strict      # warnings fail too
    python3 check_oscar_only.py translated.sage --target sage
    python3 check_oscar_only.py translated.jl --json

Exit status: 0 = clean (or only warnings without --strict), 1 = errors found.

Escape hatch: a line carrying a trailing comment `# non-Oscar: <reason>`
(`# non-Sage: <reason>` for --target sage) is reported as "justified" instead
of as a finding. Use it only when no Oscar/Sage function exists; the reason is
mandatory so that a reviewer can see why.

This is a *static* check on source text (comments and string literals are
stripped first). Its dynamic twin is `ag_audit_types()` in ag_canon.jl, which
inspects the types actually bound after a run.
"""
import argparse
import json
import re
import sys
from pathlib import Path

# ---------------------------------------------------------------- Julia rules
# (rule id, severity, regex on comment/string-stripped code, message)
JULIA_RULES = [
    ("J001", "ERROR", r"^\s*(using|import)\s+(?!Oscar\b)(?!\.)([A-Za-z_][\w]*)",
     "`using/import {1}`: depend on Oscar only. Everything an Oscar script needs is exported by `using Oscar` "
     "(det, rank, nullspace, transpose, is_prime, factor, ... are re-exported)."),
    ("J002", "ERROR", r"\b(LinearAlgebra|Primes|Combinatorics|IterTools|Polynomials|SparseArrays|Statistics|"
                      r"StaticArrays|Graphs|LightGraphs|Symbolics|SymPy|DataStructures|Pkg)\s*\.",
     "qualified access to a non-Oscar package; use the Oscar function instead."),
    ("J003", "WARN", r"\b(Nemo|AbstractAlgebra|Hecke|Singular|GAP|Polymake)\b\s*(\.|$)",
     "direct use of an Oscar dependency; prefer the Oscar-exported name (or `Oscar.<Dep>.<name>` if it is not exported)."),
    ("J010", "ERROR", r"\bBigInt\b", "BigInt: use `ZZ` / `ZZRingElem`."),
    ("J011", "ERROR", r"\bBigFloat\b|\bbig\s*\(", "BigFloat/big(): use `RealField(prec)` / `ArbField(prec)` ball arithmetic, or QQ if exact."),
    ("J012", "ERROR", r"\bRational\s*\{|\bRational\s*\(", "Julia `Rational`: use `QQ` / `QQFieldElem` (e.g. `QQ(1, 2)`)."),
    ("J013", "ERROR", r"\b(Matrix|Array)\s*\{", "Julia array matrix/array type: use `matrix(K, ...)`, `zero_matrix(K, m, n)`, "
                      "`identity_matrix(K, n)`."),
    ("J014", "WARN", r"\b(zeros|ones|fill)\s*\(\s*(Int|Float64|Rational|BigInt)?\s*,?\s*\d", "Julia array constructor: use `zero_matrix(K, m, n)` for matrices."),
    ("J015", "WARN", r"\bFloat(16|32|64)\b|\bAbstractFloat\b", "floating point: exact algebra should use ZZ/QQ/number fields; use `RealField()` if numerics are genuinely needed."),
    ("J016", "WARN", r"\bComplex\s*\{|\bComplexF(32|64)\b", "Julia Complex: use `ComplexField()` / a number field / `QQBar`."),
    ("J020", "WARN", r"(?<![\w.])\d+\s*//\s*\d+(?![\w.])",
     "`a//b` on bare integer literals builds a Julia `Rational{Int}`: write `QQ(a, b)`."),
    ("J021", "WARN", r"(?<![\w.\])])\b\d+\s*\^\s*\d{2,}\b",
     "bare-Int power can overflow silently (2^100 == 0 in Julia): write `ZZ(2)^100`."),
    ("J022", "WARN", r"\b(factorial|binomial)\s*\(\s*\d{2,}",
     "factorial/binomial on a bare Int overflows quickly: write `factorial(ZZ(n))` / `binomial(ZZ(n), ZZ(k))`."),
    ("J023", "ERROR", r"(?<![\w.])\d{16,}(?![\w.])", "integer literal too large for Int64: write `ZZ(\"digits\")`."),
    # Julia/other-package names that have an Oscar spelling
    ("J030", "ERROR", r"\bisprime\s*\(", "`isprime` (Primes.jl): use `is_prime`."),
    ("J031", "ERROR", r"\bnextprime\s*\(|\bprevprime\s*\(", "Primes.jl name: use `next_prime` / `prev_prime`."),
    ("J032", "ERROR", r"\btotient\s*\(", "`totient`: use `euler_phi`."),
    ("J033", "ERROR", r"\beigvals\s*\(|\beigen\s*\(|\beigvecs\s*\(", "LinearAlgebra eigen*: use `eigenvalues` / `eigenspace` / `eigenvalues(QQBar, A)`."),
    ("J034", "ERROR", r"\bpermutations\s*\(|\bcombinations\s*\(", "Combinatorics.jl: use Oscar's `permutations`-free helpers (`symmetric_group`, `subsets`, `partitions`)."),
    ("J036", "WARN", r"[A-Za-z_\]\)]'(?!\s*['\"])", "adjoint `'` is not defined for Oscar matrices: use `transpose(A)`."),
    ("J037", "WARN", r"\bRandom\b|\bseed!\s*\(", "reproducible randomness: use `Oscar.randseed!(n)` and `rand(R, ...)`."),
    ("J038", "WARN", r"\bdiv\s*\(.*\)|\b[a-z_0-9)\]]\s*÷\s*", "`div`/`÷` truncates toward zero; Python `//` floors: use `fdiv`."),
    ("J039", "WARN", r"(?<![\w.])%(?![\w.=])|\brem\s*\(", "`%`/`rem` take the sign of the dividend; Python `%` follows the divisor: use `mod`."),
    ("J040", "ERROR", r"\bBase\.Rational\b|\bRationals\b", "Julia rationals: use QQ."),
]

# ---------------------------------------------------------------- Sage rules
SAGE_RULES = [
    ("S001", "ERROR", r"^\s*(import|from)\s+(numpy|scipy|sympy|mpmath|fractions|decimal|pandas)\b",
     "non-Sage numeric/CAS library: use Sage's own parents (ZZ, QQ, RR, matrix, PolynomialRing, ...)."),
    ("S002", "WARN", r"\bmath\.(sqrt|floor|ceil|factorial|gcd|comb|pow|log|exp)\b",
     "`math.*`: use Sage's `sqrt`, `floor`, `ceil`, `factorial`, `gcd`, `binomial`, `log`, `exp` (exact-aware)."),
    ("S003", "WARN", r"\bFraction\s*\(", "`fractions.Fraction`: use `QQ(a, b)` or the exact rational literal `a/b` in a .sage file."),
    ("S004", "WARN", r"\bfloat\s*\(|\bint\s*\(", "Python float/int cast on a mathematical value: prefer `RR(...)`/`ZZ(...)`; keep `int()` only for indices."),
    ("S005", "WARN", r"\b(np|sp)\.", "numpy/scipy usage: use Sage matrix/vector objects."),
]

LINE_COMMENT_RE = {"julia": "#", "sage": "#"}


def strip_noncode(text, lang):
    """Blank out comments and string literals (keeping line structure and any
    trailing `# non-...:` pragma, returned separately)."""
    out_lines, pragmas = [], {}
    in_block = False      # Julia #= ... =#
    in_triple = None      # """ or '''
    for lineno, raw in enumerate(text.splitlines(), 1):
        i, n = 0, len(raw)
        code = []
        pragma = None
        while i < n:
            if in_block:
                j = raw.find("=#", i)
                if j < 0:
                    i = n
                else:
                    in_block, i = False, j + 2
                continue
            if in_triple:
                j = raw.find(in_triple, i)
                if j < 0:
                    i = n
                else:
                    in_triple, i = None, j + 3
                    code.append('""')
                continue
            c = raw[i]
            if lang == "julia" and raw.startswith("#=", i):
                in_block, i = True, i + 2
                continue
            if c == "#":
                comment = raw[i + 1:]
                m = re.match(r"\s*non-(Oscar|Sage)\s*:\s*(.*)$", comment)
                if m:
                    pragma = m.group(2).strip() or "(no reason given)"
                i = n
                continue
            if raw.startswith('"""', i) or (lang == "sage" and raw.startswith("'''", i)):
                in_triple = raw[i:i + 3]
                i += 3
                continue
            if c == '"' or (lang == "sage" and c == "'"):
                q, i = c, i + 1
                while i < n and raw[i] != q:
                    i += 2 if raw[i] == "\\" else 1
                i += 1
                code.append('""')
                continue
            # Julia transpose-vs-char ambiguity: a lone ' after an identifier is an adjoint, keep it.
            code.append(c)
            i += 1
        out_lines.append("".join(code))
        if pragma is not None:
            pragmas[lineno] = pragma
    return out_lines, pragmas


def lint(path, target):
    lang = "julia" if target == "julia" else "sage"
    rules = JULIA_RULES if target == "julia" else SAGE_RULES
    text = Path(path).read_text(errors="replace")
    code_lines, pragmas = strip_noncode(text, lang)
    findings, justified = [], []
    for lineno, line in enumerate(code_lines, 1):
        if not line.strip():
            continue
        for rid, sev, pat, msg in rules:
            m = re.search(pat, line)
            if not m:
                continue
            msg_f = msg.replace("{1}", m.group(m.lastindex) if m.lastindex else "")
            rec = {"file": str(path), "line": lineno, "rule": rid, "severity": sev,
                   "message": msg_f, "code": text.splitlines()[lineno - 1].strip()}
            if lineno in pragmas:
                rec["justification"] = pragmas[lineno]
                justified.append(rec)
            else:
                findings.append(rec)
    return findings, justified


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("files", nargs="+")
    ap.add_argument("--target", choices=["julia", "sage"], default="julia")
    ap.add_argument("--strict", action="store_true", help="treat warnings as errors")
    ap.add_argument("--json", action="store_true")
    args = ap.parse_args()

    all_f, all_j = [], []
    for f in args.files:
        if not Path(f).exists():
            print(f"ERROR: no such file: {f}", file=sys.stderr)
            return 2
        a, b = lint(f, args.target)
        all_f += a
        all_j += b

    n_err = sum(r["severity"] == "ERROR" for r in all_f)
    n_warn = sum(r["severity"] == "WARN" for r in all_f)
    if args.json:
        print(json.dumps({"errors": n_err, "warnings": n_warn, "findings": all_f, "justified": all_j}, indent=2))
    else:
        for r in all_f:
            print(f"{r['file']}:{r['line']}: [{r['severity']}] {r['rule']} {r['message']}\n    {r['code']}")
        for r in all_j:
            print(f"{r['file']}:{r['line']}: [justified] {r['rule']} -- {r['justification']}\n    {r['code']}")
        label = "Oscar-only" if args.target == "julia" else "Sage-native"
        print(f"\n{label} check: {n_err} error(s), {n_warn} warning(s), {len(all_j)} justified exception(s)")
    fail = n_err > 0 or (args.strict and n_warn > 0)
    return 1 if fail else 0


if __name__ == "__main__":
    sys.exit(main())
