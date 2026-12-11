# ag_canon.sage -- verification-harness prelude for the SageMath side.
#
# NOT part of any translated output. `load("ag_canon.sage")` it in the
# cumulative verification script to emit checkpoint lines in the
# language-neutral format that `compare_checkpoints.py` reads:
#
#     @@CP <name> = <canonical value>
#
# This is the twin of ag_canon.jl; the two MUST stay byte-for-byte
# compatible. The grammar is documented at the top of ag_canon.jl.

import sys as _ag_sys
from sage.rings.integer import Integer as _AgInteger
from sage.rings.rational import Rational as _AgRational
from sage.structure.element import Matrix as _AgMatrix, Vector as _AgVector
from sage.rings.ideal import Ideal_generic as _AgIdeal
from sage.rings.polynomial.multi_polynomial import MPolynomial as _AgMPoly
from sage.rings.polynomial.polynomial_element import Polynomial as _AgPoly
from sage.rings.polynomial.polydict import ETuple as _AgETuple   # f.exponents() entries


def _ag_lc(p):
    return p.lc() if hasattr(p, "lc") else p.leading_coefficient()


def ag_canon(x, order="degrevlex"):
    if x is None:
        return "none"
    if isinstance(x, bool):
        return "true" if x else "false"
    if isinstance(x, str):
        return x
    if isinstance(x, (_AgInteger, int)):
        return str(x)
    if isinstance(x, _AgRational):
        return str(x.numerator()) if x.denominator() == 1 else "%s/%s" % (x.numerator(), x.denominator())
    if isinstance(x, _AgMatrix):
        return "M[" + ";".join(
            "(" + ",".join(ag_canon(x[i, j]) for j in range(x.ncols())) + ")"
            for i in range(x.nrows())) + "]"
    if isinstance(x, _AgIdeal):
        # reduced Groebner basis w.r.t. `order` (default degrevlex), in the ring's own variable order
        R = x.ring()
        R2 = R if R.term_order().name() == order else R.change_ring(order=order)
        G = R2.ideal([R2(g) for g in x.gens()]).groebner_basis()
        G = [g / _ag_lc(g) for g in G if not g.is_zero()]
        return "I{" + ";".join(sorted(ag_canon(g) for g in G)) + "}"
    if isinstance(x, _AgMPoly):
        ts = sorted(((tuple(int(e) for e in m), c) for m, c in x.dict().items()), reverse=True)
        return "P{" + ",".join(ag_canon(c) + "@" + ag_canon(e) for e, c in ts) + "}"
    if isinstance(x, _AgPoly):
        ts = sorted(((int(i), c) for i, c in enumerate(x.list()) if c != 0), reverse=True)
        return "P{" + ",".join(ag_canon(c) + "@(" + str(i) + ")" for i, c in ts) + "}"
    if hasattr(x, "parent") and type(x.parent()).__name__.startswith("QuotientRing"):
        return ag_canon(x.lift())   # quotient-ring element: canonicalize its representative
    if isinstance(x, (tuple, list, _AgVector, _AgETuple)):
        return "(" + ",".join(ag_canon(y) for y in x) + ")"
    # finite-field / residue-ring elements: canonical = integer representative
    if hasattr(x, "lift") and hasattr(x, "parent") and x.parent().is_finite():
        return str(x.lift())
    return str(x)


def ag_set(xs):
    return "S{" + ";".join(sorted(ag_canon(x) for x in xs)) + "}"


def ag_ray(v):
    w = [QQ(c) for c in v]
    d = lcm([c.denominator() for c in w]) if w else ZZ(1)
    z = [ZZ(c * d) for c in w]
    g = gcd(z) if z else ZZ(0)
    return ag_canon([c // g for c in z] if g != 0 else z)


def ag_set_rays(vs):
    return "S{" + ";".join(sorted(ag_ray(v) for v in vs)) + "}"


def ag_factor(f):
    """Integers or polynomials: monic factors (sign/scalar folded into the unit)."""
    F = factor(f)
    unit = F.unit()
    if isinstance(unit, (_AgMPoly, _AgPoly)):   # polynomial factorizations carry the unit as a constant polynomial
        unit = unit.constant_coefficient()
    parts = []
    for p, e in F:
        if isinstance(p, (_AgInteger, int)):
            parts.append("%s^%s" % (ag_canon(p), e))
        else:
            c = _ag_lc(p)
            unit = unit * c ** e
            parts.append("%s^%s" % (ag_canon(p / c), e))
    return "F{" + ag_canon(unit) + ";" + ";".join(sorted(parts)) + "}"


def ag_cp(name, value, set=False, ray=False, factored=False, order="degrevlex"):
    """ag_cp(name, value)            -- value canonicalized by ag_canon
       ag_cp(name, value, set=True)  -- value is an iterable, compared as a SET
       ag_cp(name, value, ray=True)  -- a ray (or, with set=True, a list of rays) up to scaling
       ag_cp(name, value, factored=True) -- value is factored first
       ag_cp(name, ideal, order="lex")   -- reduced Groebner basis w.r.t. another ordering"""
    if ray:
        s = ag_set_rays(value) if set else ag_ray(value)
    elif factored:
        s = ag_factor(value)
    elif set:
        s = ag_set(value)
    else:
        s = ag_canon(value, order=order)
    print("@@CP %s = %s" % (name, s))
    _ag_sys.stdout.flush()
