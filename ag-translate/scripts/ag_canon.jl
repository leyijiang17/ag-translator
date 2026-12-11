# ag_canon.jl -- verification-harness prelude for the OSCAR side.
#
# NOT part of any translated output. `include` it in the cumulative
# verification script (after `using Oscar`) to emit checkpoint lines in the
# language-neutral format that `compare_checkpoints.py` reads:
#
#     @@CP <name> = <canonical value>
#
# The Sage twin (ag_canon.sage) must stay byte-for-byte compatible: same
# grammar, same sort orders. Why a canonical format at all: Sage and OSCAR
# print the *same* polynomial differently (Sage: degrevlex term order;
# OSCAR: a different display order), return Gröbner bases in different
# orders, and pretty-print containers differently -- so raw printed output
# can never be compared textually. See references/verification_protocol.md.
#
# Grammar (no spaces anywhere in a value):
#   integer / rational     3   -1/2          (rational in lowest terms)
#   boolean                true  false
#   vector / tuple / list  (a,b,c)           order preserved
#   matrix                 M[(a,b);(c,d)]    rows
#   polynomial             P{coef@(e1,e2,..),...}   terms sorted by exponent
#                          tuple, descending lexicographic; zero poly = P{}
#   ideal                  I{p;q;...}        REDUCED Groebner basis w.r.t.
#                          degrevlex in the ring's own variable order, every
#                          element monic, elements sorted as strings
#   set                    S{a;b;c}          elements sorted as strings
#   factorization          F{unit;f^e;g^e}   monic factors, sorted as strings
#   ray (up to scaling)    ag_ray(v) -> primitive integer vector (a,b,..)
#   nothing                none

using Oscar

ag_canon(x::Bool) = x ? "true" : "false"
ag_canon(x::Integer) = string(x)
ag_canon(x::ZZRingElem) = string(x)
ag_canon(x::Rational) = denominator(x) == 1 ? string(numerator(x)) : string(numerator(x), "/", denominator(x))
ag_canon(x::QQFieldElem) = is_integer(x) ? string(numerator(x)) : string(numerator(x), "/", denominator(x))
ag_canon(::Nothing) = "none"
ag_canon(x::AbstractString) = String(x)
ag_canon(x::Symbol) = String(x)
ag_canon(x::Union{Tuple,AbstractVector}) = "(" * join((ag_canon(y) for y in x), ",") * ")"

# Finite-field / residue elements: canonical = the integer representative.
ag_canon(x::FqFieldElem) = string(lift(ZZ, x))
ag_canon(x::zzModRingElem) = string(lift(x))
ag_canon(x::ZZModRingElem) = string(lift(x))

# Matrices (any Oscar matrix type).
function ag_canon(M::MatElem)
    rows = [ "(" * join((ag_canon(M[i, j]) for j in 1:ncols(M)), ",") * ")" for i in 1:nrows(M) ]
    return "M[" * join(rows, ";") * "]"
end

# Polynomials: univariate and multivariate.
function _ag_terms(f::MPolyRingElem)
    return [(Int.(e), c) for (e, c) in zip(exponents(f), coefficients(f))]
end
function _ag_terms(f::PolyRingElem)
    return [([i], coeff(f, i)) for i in 0:degree(f) if !iszero(coeff(f, i))]
end
function ag_canon(f::Union{MPolyRingElem,PolyRingElem})
    ts = _ag_terms(f)
    sort!(ts; by = t -> t[1], rev = true)
    return "P{" * join((ag_canon(c) * "@" * ag_canon(e) for (e, c) in ts), ",") * "}"
end
# Elements of quotient rings: canonicalize the normal-form representative.
ag_canon(f::MPolyQuoRingElem) = ag_canon(lift(f))

# Ideals: reduced Groebner basis (default degrevlex; `ag_canon(I; order="lex")`
# / `ag_cp(name, I; order="lex")` pick another of lex/deglex/degrevlex), monic, sorted.
function ag_canon(I::MPolyIdeal; order::AbstractString = "degrevlex")
    R = base_ring(I)
    ord = order == "lex" ? lex(R) : order == "deglex" ? deglex(R) : degrevlex(R)
    G = collect(groebner_basis(I; ordering = ord, complete_reduction = true))
    # monic w.r.t. the leading term of THIS ordering (not the default one): in lex the
    # leading term of y*w - z^2 is y*w, in degrevlex it is z^2, with opposite signs.
    G = [g * inv(leading_coefficient(g; ordering = ord)) for g in G if !iszero(g)]
    return "I{" * join(sort!([ag_canon(g) for g in G]), ";") * "}"
end

# Sets and rays.
ag_set(xs) = "S{" * join(sort!([ag_canon(x) for x in xs]), ";") * "}"
function ag_ray(v)
    w = [QQ(x) for x in v]
    d = reduce(lcm, (denominator(x) for x in w); init = ZZ(1))
    z = [numerator(x * d) for x in w]
    g = reduce(gcd, z; init = ZZ(0))
    return ag_canon(iszero(g) ? z : [x // g |> numerator for x in z])
end

# Factorizations (integers or polynomials): monic factors, sorted; any sign /
# scalar is folded into the unit so both systems agree on the normal form.
_ag_const(u::MPolyRingElem) = constant_coefficient(u)
_ag_const(u::PolyRingElem) = coeff(u, 0)
_ag_const(u) = u
function ag_factor(f)
    F = factor(f)
    u = _ag_const(unit(F))
    parts = String[]
    for (p, e) in F
        if p isa ZZRingElem || p isa Integer
            push!(parts, string(ag_canon(p), "^", e))
        else
            c = leading_coefficient(p)
            u = u * c^e
            push!(parts, string(ag_canon(p * inv(c)), "^", e))
        end
    end
    return "F{" * ag_canon(u) * ";" * join(sort!(parts), ";") * "}"
end

"""
    ag_cp(name, value)            -- value canonicalized by ag_canon
    ag_cp(name, value; set=true)  -- value is an iterable, compared as a SET
    ag_cp(name, value; ray=true)  -- value is a ray / (with set=true) a list of rays up to scaling
    ag_cp(name, value; factored=true) -- value is factored first (integers or polynomials)
    ag_cp(name, ideal; order="lex")   -- reduced Groebner basis w.r.t. another ordering
"""
function ag_cp(name::AbstractString, value; set::Bool = false, ray::Bool = false, factored::Bool = false, order::AbstractString = "degrevlex")
    s = if value isa MPolyIdeal && !set
        ag_canon(value; order = order)
    elseif ray
        set ? ag_set(ag_ray(v) for v in value) : ag_ray(value)
    elseif factored
        ag_factor(value)
    elseif set
        ag_set(value)
    else
        ag_canon(value)
    end
    println("@@CP ", name, " = ", s)
    flush(stdout)
end

# ---------------------------------------------------------------------------
# Oscar-nativeness audit (dynamic half of the Oscar-first policy; the static
# half is check_oscar_only.py). Call once at the END of a cumulative run.
# Flags top-level variables that hold Julia-native *mathematical* values
# where an Oscar object was expected. Plain Int / Bool / String / Symbol
# bookkeeping (counts, indices, flags) is deliberately NOT flagged.
# ---------------------------------------------------------------------------
function _ag_flag(x)
    x isa Rational && return "Rational (use QQ / QQFieldElem)"
    x isa BigInt && return "BigInt (use ZZ / ZZRingElem)"
    x isa BigFloat && return "BigFloat (use RealField / ArbField)"
    x isa AbstractFloat && return "floating point (use RealField() ball arithmetic if numerics are really intended)"
    x isa Complex && return "Complex (use ComplexField())"
    x isa AbstractMatrix && !(x isa MatElem) && return "Julia array matrix (use matrix(K, ...))"
    if x isa Union{Tuple,AbstractVector,AbstractSet}
        for y in x
            r = _ag_flag(y)
            r === nothing || return r
        end
    elseif x isa AbstractDict
        for (k, v) in x
            r = _ag_flag(k); r === nothing || return r
            r = _ag_flag(v); r === nothing || return r
        end
    end
    return nothing
end
function ag_audit_types(; verbose::Bool = true)
    bad = 0
    for n in names(Main; all = false)
        s = String(n)
        (startswith(s, "ag_") || startswith(s, "_ag_")) && continue
        isdefined(Main, n) || continue
        v = getfield(Main, n)
        (v isa Module || v isa Function || v isa Type) && continue
        r = _ag_flag(v)
        if r !== nothing
            println("@@AUDIT ", s, " :: ", typeof(v), " -- ", r)
            bad += 1
        end
    end
    println("@@AUDIT-SUMMARY ", bad == 0 ? "ok" : "$bad variable(s) flagged")
    return bad
end
