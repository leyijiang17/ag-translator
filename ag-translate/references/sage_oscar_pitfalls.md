# SageMath ↔ OSCAR: structural pitfalls (read before translating either way)

The OSCAR↔Macaulay2 translation is mostly a *vocabulary* problem. Sage↔OSCAR is different: the vocabularies overlap heavily (both name things after the math — `groebner_basis`, `is_prime`, `radical`), so the dangerous failures are **same-looking call, different meaning**. They fall into the classes below. Every item marked ✔ is backed by an executable check in `evals/glossary_checks/` (Sage 10.10 vs OSCAR 1.5.0); `traps` ones are *expected to differ* there.

Confidence tags used across the Sage↔OSCAR glossaries: `MATCH` (same math, name/shape maps directly), `IDIOM` (needs a short pattern), `GAP` (one side has no equivalent), `TRAP` (looks like a rename but the result differs), `VERIFY` (from docs/knowledge, not executed), `CONFIRMED` (both sides run live and agree — names the check id).

## 1. Python 0-based vs Julia 1-based (the Sage→OSCAR analogue of M2's rows-vs-columns)

Silent when it goes wrong, because both languages happily index *something*.

| Sage / Python | OSCAR / Julia | Note |
|---|---|---|
| `v[0]`, `A[0,1]`, `A[0]` (row) | `v[1]`, `A[1,2]`, `A[1,:]` | `A[1,:]` is a `Vector`; use `A[1:1,:]` for a 1×n matrix |
| `v[1:3]` (elements 1,2) | `v[2:3]` | Python slices are half-open `[a,b)`; Julia ranges are closed `a:b` and shifted by one. `v[a:b]` → `v[a+1:b]` |
| `v[-1]`, `v[:-1]` | `v[end]`, `v[1:end-1]` | |
| `range(n)` as values 0…n-1 | `0:n-1` | If it is used only to **index**, iterate the container instead (`for g in gens(R)`) |
| `R.gen(0)`, `R.0`, `R.gens()[0]` | `gen(R, 1)`, `R[1]`, `gens(R)[1]` ✔ | |
| `f.degree(x)`, `f.derivative(x)` | `degree(f, x)` or `degree(f, 1)`; `derivative(f, x)` ✔ | variable given by value or by **1-based** index |
| `resultant(f, g, x)` | `resultant(f, g, 1)` (1-based variable index) ✔ | passing the variable itself fails in OSCAR |
| fan cones `Fan(cones=[[0,1],[1,2]], rays=…)` | `IncidenceMatrix([[1,2],[2,3]])` | ray indices shift by 1 |
| `for i, x in enumerate(L)` (i from 0) | `for (i, x) in enumerate(L)` (i from **1**) | |

Generic recipe: translate *accesses*, never "adjust the loop variable blindly" — if the index is also used as a mathematical value (an exponent, a degree), keep the value and shift only at the access.

## 2. Integer and division semantics ✔

Sage literals are `Integer`/`Rational` (preparser). Julia literals are `Int64`/`Float64`.

| Sage | Do **not** write | Write |
|---|---|---|
| `2^100` | `2^100` (→ `0`, overflow) ✔ `trap_int_overflow` | `ZZ(2)^100` |
| `1/2`, `7/2` (exact rationals) | `1/2` (→ `0.5` Float64) ✔ `trap_rational_div`; `ZZ(1)/ZZ(2)` errors "Not an exact division" | `QQ(1, 2)`, `ZZ(7)//ZZ(2)` (`ZZ//ZZ` is exact and returns `QQFieldElem`) |
| `a // b` (floor) | `div(a, b)` / `a ÷ b` (truncates: `-7÷2 = -3`) ✔ `trap_floor_div` | `fdiv(a, b)` (`-7//2 → -4`, matches Sage) |
| `a % b` | `a % b` / `rem` (sign of dividend: `-7 % 3 = -1`) ✔ `trap_mod` | `mod(a, b)` (`→ 2`, matches Sage) |
| `divmod(a, b)` | | `(fdiv(a, b), mod(a, b))` |
| exact division `a/b` known to be integral | | `divexact(a, b)` |
| `n.isqrt()`, `sqrt(n)` perfect square | | `isqrt(n)`, `sqrt(n)` |
| `Integer(x)`, `int(x)` | | `ZZ(x)`; `Int(x)` only for a genuine small count/index |
| `x.numerator()` / `.denominator()` | | `numerator(x)`, `denominator(x)` |
| `floor(QQ)`, `ceil`, `round` | | same names (`floor(QQ(7,2)) → 3`; result type is `QQFieldElem`) |

`ZZ(5) == 5` is `true` and `ZZ(5) + 3` stays a `ZZRingElem`, so small `Int` literals *inside* OSCAR expressions are fine; they are only a problem when they form a standalone computation that can overflow.

## 3. The parent / coercion model

Sage coerces automatically between rings (`ZZ[x]` element + `1/2` → `QQ[x]`). OSCAR does **not**: mixed-ring arithmetic raises "Cannot promote to common type" ✔.

| Sage | OSCAR |
|---|---|
| `f + 1/2` where `f ∈ ZZ[x,y]` | `change_base_ring(QQ, f) + QQ(1, 2)` (explicit) |
| `R(5)`, `R(1/2)` | `R(5)`, `R(QQ(1, 2))` |
| `matrix(QQ, …) * vector(ZZ, …)` | make the types agree: `A * QQ.(v)` (an `Int` vector also works: `A * [1, 2]`) |
| `B.change_ring(GF(7))` | `change_base_ring(GF(7), B)` ✔ (works on matrices **and** polynomials) |
| `K.<a> = NumberField(x^2-2)` (elements of K usable anywhere) | `K, a = number_field(x^2 - 2, :a)`; elements live in `K`, convert explicitly |

When a Sage line "just works" across two rings, ask which ring the *result* lives in and make the conversion explicit in OSCAR.

## 4. Term orders live in different places ✔

- **Sage:** the order is a property of the polynomial ring (`PolynomialRing(QQ, 'x,y', order='lex')`), and it silently drives printing, `lm()/lt()/lc()`, `groebner_basis()`, `reduce`.
- **OSCAR:** the ring has no order. Pass it where it matters: `groebner_basis(I; ordering=lex(R))`, `leading_monomial(f; ordering=lex(R))`, `normal_form`, `leading_ideal(I; ordering=...)`. Default is `degrevlex`, which equals Sage's default, so default-order code translates with **no** `ordering=` argument.

| Sage `order=` / `TermOrder(...)` | OSCAR |
|---|---|
| `'degrevlex'` (default) | `degrevlex(R)` (default) |
| `'lex'`, `'deglex'` | `lex(R)`, `deglex(R)` |
| `TermOrder('wdegrevlex', (1,2,3))` | `wdegrevlex(R, [1,2,3])` (also `wdeglex`) |
| `'lex(2),degrevlex(1)'` block order | `lex([x,y]) * degrevlex([z])` |
| `R.change_ring(order='lex')` then `.ideal(...)` | not needed — keep one ring, pass `ordering=` |

Consequences: (a) a Sage script that builds *several rings differing only in order* collapses to one OSCAR ring plus `ordering=` arguments; (b) iterating `terms`, `exponents`, `coefficients` follows `degrevlex` on both sides (✔ `poly_exps_ordered`), but **printing differs** (Sage prints in the ring's order, OSCAR prints in its own display order — ✔ `trap_print_term_order`), so never compare printed polynomials.

**Gröbner bases are not the same object by default** ✔ `trap_groebner_unreduced`: Sage's `I.groebner_basis()` returns the *reduced, monic* basis; OSCAR's `groebner_basis(I)` returns *a* Gröbner basis (an `IdealGens`, not necessarily reduced/monic). Translate with `groebner_basis(I; complete_reduction=true)` when the explicit list matters, and `collect(...)` to get a plain `Vector`.

## 5. Return-shape differences (same function, different packaging)

| Operation | Sage returns | OSCAR returns |
|---|---|---|
| `rref` | the matrix | `(rank, matrix)` tuple ✔ `trap_rref_shape` |
| `saturation(I, J)` | `(ideal, exponent)` tuple ✔ `trap_saturation_shape` | the ideal |
| `primary_decomposition` | list of primary ideals | list of `(primary, associated prime)` **pairs** ✔ `trap_primary_decomposition_shape` |
| `smith_form()` | `(D, U, V)` with `D = U·B·V` | `snf_with_transform(B)` → `(S, T, U)` with `S = T·B·U`; the transforms are **not unique**, compare the diagonal and the identity, not `U` ✔ `snf_transform_ok` |
| `xgcd` / `gcdx` | `(g, s, t)` | `(g, s, t)` (Bézout coefficients are not unique in general: check `g == a*s + b*t`) |
| `nullspace` / `kernel` | `A.kernel()` = **left** kernel (a module); `right_kernel_matrix()` = rows | `nullspace(A)` = `(dim, columns of the RIGHT kernel)` ✔ `trap_nullspace_is_right_kernel`; `kernel(A)` = left kernel as rows; `kernel(A; side=:right)` = right kernel as **columns** |
| matrix `row(i)`, `column(j)` | vectors | `A[i,:]`, `A[:,j]` (Julia `Vector`s) |
| `f_vector()` of a polytope | `(1, f0, …, fd-1, 1)` (includes ∅ and P) ✔ `trap_f_vector` | `[f0, …, fd-1]` |
| `Jacobian` | `jacobian(fs, vars)`: **rows = functions** | `jacobian_matrix(fs)`: **rows = variables** ✔ `trap_jacobian_orientation` — `transpose(jacobian_matrix(fs))` matches Sage |
| `rank` of a free module / `Chow_group` / `class_group` | rational rank / abstract group | `rank(class_group(X))`; the group itself is a `FinGenAbGroup` |

## 6. Orientation and convention differences in geometry

- **Points/rays as rows.** OSCAR's `convex_hull([0 0; 1 0; 0 1])` and `positive_hull([1 0; 1 1])` take **one point/ray per row**; Sage takes a list of tuples. A literal Sage list of points becomes the *rows* of an OSCAR matrix. (This is the opposite convention from Macaulay2, which uses columns — don't copy habits between the two glossaries.)
- **Inequalities.** Sage stores `[b, a1,…,an]` meaning `b + a·x ≥ 0`; OSCAR halfspaces are `a·x ≤ b` (`normal_vector(h)`, `negbias(h)`). Conversion: Sage row `[b, a…]` ↔ OSCAR `(−a, b)` ✔ `inequalities`.
- **Standard shapes differ.** `polytopes.simplex(3)` is the standard simplex **in ℝ⁴** (dimension 3); OSCAR's `simplex(3)` is `conv(0, e₁, e₂, e₃)` in ℝ³ ✔ `trap_simplex_ambient`. For the latter in Sage write `Polyhedron(vertices=[(0,0,0),(1,0,0),(0,1,0),(0,0,1)])`. `polytopes.hypercube(3)` and OSCAR `cube(3)` are both `[-1,1]³`.
- **Vertex/facet order is not preserved** ✔ `trap_vertex_order` — always compare as sets.
- **Toric `is_projective` is a false friend.** Sage's `X.is_projective()` on a toric variety returns `False` even for ℙ² ✔ `trap_toric_is_projective` (it only means "embedded in a projective space as an AlgebraicScheme"); OSCAR's `is_projective(X)` is the real combinatorial test. The Sage-side idiom for the real question is `X.fan().is_polytopal()` (together with completeness).
- **Normal fans agree on sign** (both use inward normals, ✔ `normal_fan_rays`), and `polarize(C)` of a cone equals Sage's `C.dual()` ✔ `cone_dual_rays`.

## 7. Syntax that has no 1:1 spelling

| Sage / Python | OSCAR / Julia |
|---|---|
| `R.<x,y,z> = PolynomialRing(QQ)` / `QQ['x,y,z']` (preparser injects `R`, `x,y,z`) | `R, (x, y, z) = polynomial_ring(QQ, [:x, :y, :z])` ✔ (use **Symbols**) |
| `R = PolynomialRing(QQ, 'x', 5)` / `R.gens()` | `R, x = polynomial_ring(QQ, :x => 1:5)` (`x[1]`…`x[5]`) |
| `S.<t> = QQ[]` | `S, t = polynomial_ring(QQ, :t)` |
| graded ring / weights | `graded_polynomial_ring(QQ, [:a,:b,:c])` or `grade(R, weights)` — **required** for Hilbert series etc. in OSCAR (Sage computes them on any homogeneous ideal) |
| `I.groebner_basis()` (method) | `groebner_basis(I)` (function) — methods become functions throughout |
| `f in I`, `I == J`, `I <= J` | `f in I`, `I == J`, `is_subset(I, J)` ✔ |
| `QuotientRing`, `R.quotient(I)`, `Q(x)` | `Q, pr = quo(R, I)`; `Q(x)` ✔ (`quo` returns `(ring, projection)`) |
| `load("other.sage")`, `attach` | `include("other.jl")` |
| `print(x)`, `show(x)`, `pretty_print` | `println(x)` (never for verification — see the checkpoint format) |
| `lambda t: t^2`, list comprehensions, `sorted(…)` | `t -> t^2`, comprehensions, `sort(…)` |
| `None`/`True`/`False`, `and`/`or`/`not` | `nothing`/`true`/`false`, `&&`/`||`/`!` |
| `set_random_seed(n)`, `randint(a,b)` | `Oscar.randseed!(n)`, `rand(ZZ, a:b)` |
| Python `**` | `^` (Sage's preparser already maps `^` to power; in a plain `.py` file `^` is XOR) |

## 8. Things Sage has that OSCAR deliberately does not (report as `GAP`, never fake)

Symbolic ring `SR` / `var('x')`, symbolic `solve`/`integrate`/`diff`/`limit`/`series`, plotting (`plot`, `show` of graphics), `Graph` plotting, most numerics (`RR`/`CC` with `n()`, numpy/scipy bridges), modular forms, L-functions, elliptic-curve arithmetic beyond what Hecke offers, coding theory, cryptography, `sage.all` combinatorics breadth. These are out of scope for this skill: flag the block `GAP`/not translated and say why. Conversely, OSCAR-only features that Sage lacks or gates behind optional packages: `ehrhart_polynomial` / normalized lattice volume (needs the optional `latte_int` in Sage), multivariate `is_irreducible` (Sage: test `len(f.factor())==1` and multiplicity 1).

## 9. Running and verifying (environment notes)

- Sage input is a `.sage` file (preparsed). A `.py` file is *not* preparsed and must `from sage.all import *`; a Sage notebook's cells are `.sage`.
- `scripts/run_sage.sh` finds Sage (PATH, `$AG_SAGE`, or a conda env named `sage`) and puts the env's `bin/` on `PATH` — a conda Sage launched by absolute path without that fails at import with `FileNotFoundError: 'gap'`.
- OSCAR needs ~20 s to `using Oscar`; keep the cumulative-script design (one process per verification pass), don't spawn a Julia per checkpoint.
- Never compare printed output. Use `ag_cp("name", value)` from `scripts/ag_canon.{sage,jl}` and `scripts/compare_checkpoints.py` (see `verification_protocol.md`).
