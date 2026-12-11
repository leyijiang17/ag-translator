# SageMath ↔ OSCAR glossary — commutative algebra and schemes

Scope: polynomial rings, polynomials, ideals, Gröbner bases and the standard ideal operations, quotient rings, graded data (Hilbert functions), and affine/projective schemes. Prerequisites: `sage_oscar_pitfalls.md` (term orders live on the ring in Sage but in the call in OSCAR; return shapes; coercion) and, for Julia targets, `oscar_first_policy.md`. Base rings and linear algebra: `sage_oscar_glossary_core.md`.

**Verified against SageMath 10.10 and OSCAR 1.5.0.** Tags as in the core glossary. `✔ commalg:<id>` is a checkpoint in `evals/glossary_checks/commalg.{sage,jl}` (re-run: `evals/glossary_checks/run_all.sh commalg`); `✔ traps:<id>` is a documented divergence that is *expected* to differ.

In all OSCAR snippets assume
```julia
R, (x, y, z) = polynomial_ring(QQ, [:x, :y, :z])
I = ideal(R, [x^2 + y, x*y - z])
```
and in Sage `R.<x,y,z> = PolynomialRing(QQ); I = R.ideal([x^2+y, x*y-z])`.

## Rings and variables

| Sage | OSCAR | Notes |
|---|---|---|
| `R.<x,y,z> = PolynomialRing(QQ)` (also `QQ['x,y,z']`) | `R, (x,y,z) = polynomial_ring(QQ, [:x,:y,:z])` | `IDIOM` (destructure the returned pair; use **Symbols**). `CONFIRMED` throughout `commalg`. Same default term order (`degrevlex`). |
| `PolynomialRing(QQ, 'x', 5)` | `R, x = polynomial_ring(QQ, :x => 1:5)` | `IDIOM` (`x[1]…x[5]`), probed live |
| `S.<t> = QQ[]` (univariate) | `S, t = polynomial_ring(QQ, :t)` | `IDIOM`, probed live; result type is `QQPolyRingElem` |
| `PolynomialRing(QQ, 'x,y', order='lex')` | plain ring + `ordering=lex(R)` where it matters | `IDIOM` — see pitfalls §4. Do **not** build one ring per order. |
| `R.gens()`, `R.ngens()`, `R.gen(0)` | `gens(R)`, `ngens(R)`, `gen(R, 1)` (or `R[1]`) | `MATCH` with 1-based index, probed live |
| `R.base_ring()` | `base_ring(R)` / `coefficient_ring(R)` | `MATCH`, probed live |
| `R(5)`, `R(1/2)` | `R(5)`, `R(QQ(1,2))` | `MATCH` (rational via `QQ(a,b)`) |
| graded/weighted ring | `graded_polynomial_ring(QQ, [:a,:b,:c])`, `grade(R, weights)` | `IDIOM`: **needed** for `hilbert_series`/`hilbert_polynomial`/projective schemes in OSCAR (Sage computes these on any homogeneous ideal). |
| `TermOrder('lex')`, `'deglex'`, `'degrevlex'` | `lex(R)`, `deglex(R)`, `degrevlex(R)` | `MATCH` as call-level arguments |
| `TermOrder('wdegrevlex', (1,2,3))` | `wdegrevlex(R, [1,2,3])` | `MATCH` |
| `'lex(2),degrevlex(1)'` | `lex([x,y]) * degrevlex([z])` | `MATCH` (block ordering by product), probed live |

## Polynomials

| Sage | OSCAR | Notes |
|---|---|---|
| `f.exponents()`, `f.coefficients()`, `f.monomials()` | `collect(exponents(f))`, `collect(coefficients(f))`, `collect(monomials(f))` | `MATCH`; same iteration order (`degrevlex`) on both sides. `CONFIRMED` ✔ commalg:poly_exps_ordered, commalg:poly_coeffs_ordered. `terms(f)` for terms. |
| `f.lm()`, `f.lc()`, `f.lt()` | `leading_monomial(f)`, `leading_coefficient(f)`, `leading_term(f)` | `MATCH`, `CONFIRMED` ✔ commalg:lead_monomial, lead_coeff |
| lead under another order: `R.change_ring(order='lex')(f).lm()` | `leading_monomial(f; ordering=lex(R))` | `IDIOM`, `CONFIRMED` ✔ commalg:lead_monomial_lex |
| `f.degree(x)`, `f.total_degree()`, `f.degrees()` | `degree(f, x)` / `degree(f, 1)`, `total_degree(f)`, `degrees(f)` | `MATCH`, `CONFIRMED` ✔ commalg:degree_x, total_degree |
| `f(1,2,3)`, `f.subs({x:1,…})` | `f(1,2,3)`, `evaluate(f, [1,2,3])` | `MATCH` (positional call is the same), `CONFIRMED` ✔ commalg:eval. Partial substitution `f.subs(x=1)`: `evaluate(f, [1], [x])`-style — `VERIFY` before use. |
| `f.derivative(x)` | `derivative(f, x)` (or `derivative(f, 1)`) | `MATCH`, `CONFIRMED` ✔ commalg:derivative_x |
| `jacobian([f,g], [x,y,z])` (rows = functions) | `transpose(jacobian_matrix([f,g]))` | `TRAP` (OSCAR's rows = variables), `CONFIRMED` ✔ commalg:jacobian, traps:trap_jacobian_orientation. `jacobian_ideal(f)` also exists. |
| `f.resultant(g, x)` | `resultant(f, g, 1)` | `IDIOM` (1-based variable index; the variable itself is rejected), `CONFIRMED` ✔ commalg:resultant_x |
| `gcd(f,g)`, `lcm(f,g)` | `gcd(f,g)`, `lcm(f,g)` | `MATCH`, `CONFIRMED` ✔ commalg:gcd, lcm |
| `factor(f)` / `f.factor()` | `factor(f)` → `Fac`; iterate `for (p, e) in factor(f)`; `unit(F)` | `MATCH`, `CONFIRMED` ✔ commalg:factor (unit/sign placement can differ — compare after monic normalization) |
| irreducibility of a multivariate `f` | `is_irreducible(f)` | `MATCH` on the OSCAR side; **Sage has no multivariate `is_irreducible`** → in the Sage direction use `len(f.factor()) == 1 and f.factor()[0][1] == 1`. `CONFIRMED` ✔ commalg:is_irreducible |
| `f.is_homogeneous()`, `f.is_zero()` | `is_homogeneous(f)`, `is_zero(f)` | `MATCH`, probed live (for an *ideal* in a graded ring OSCAR has no `is_homogeneous`; use `all(is_homogeneous, gens(J))`) |
| `f.change_ring(GF(7))` | `change_base_ring(GF(7), f)` | `MATCH` (argument order flipped), `CONFIRMED` ✔ commalg:coeff_gf7 |
| `f.map_coefficients(g)` | `map_coefficients(g, f)` | `MATCH` (argument order flipped), `CONFIRMED` ✔ commalg:map_coeffs_sq |
| `f.homogenize('w')` | `homogenizer(R, "w")(f)` | `IDIOM` (a callable; result lives in a **graded** ring with `w` as the **last** variable), `CONFIRMED` ✔ commalg:homogenize. OSCAR has no function named `homogenization`. |
| `str(f)`, `print(f)` | `string(f)`, `println(f)` | `TRAP` for comparison: printed term order differs ✔ traps:trap_print_term_order — never compare printed polynomials |
| `x == y`, `f == g` | same | `MATCH` |
| `sum([...])`, `prod([...])` | same | `MATCH`, probed live |

## Ideals and Gröbner bases

| Sage | OSCAR | Notes |
|---|---|---|
| `R.ideal([f,g])`, `ideal([f,g])` | `ideal(R, [f,g])` (also `ideal([f,g])`) | `MATCH`. |
| `I.gens()`, `I.ngens()` | `gens(I)`, `number_of_generators(I)` (also `ngens(I)`) | `MATCH`, probed live |
| `I.groebner_basis()` | `collect(groebner_basis(I; complete_reduction=true))` | `TRAP` + `IDIOM`: Sage's is **reduced & monic**; OSCAR's default is only *a* Gröbner basis (an `IdealGens`, e.g. non-reduced leading terms). Use `complete_reduction=true` for the reduced one. `CONFIRMED` ✔ commalg:ideal_gb_degrevlex, traps:trap_groebner_unreduced |
| GB w.r.t. lex: ring with `order='lex'` | `groebner_basis(I; ordering=lex(R), complete_reduction=true)` | `IDIOM`, `CONFIRMED` ✔ commalg:ideal_gb_lex |
| `I.interreduced_basis()` | — | `VERIFY`: reduce by hand or use `complete_reduction=true` |
| `R.ideal([g.lm() for g in I.groebner_basis()])` (lead ideal) | `leading_ideal(I)` (+ `ordering=`) | `MATCH`, `CONFIRMED` ✔ commalg:lead_ideal |
| `I.dimension()` | `dim(I)` | `MATCH` (Krull dimension), `CONFIRMED` ✔ commalg:ideal_dim. Codimension: `codim(I)` (Sage: `R.ngens() - I.dimension()`). |
| `I.is_prime()` | `is_prime(I)` | `MATCH`, `CONFIRMED` ✔ commalg:ideal_is_prime |
| `I.radical() == I` | `is_radical(I)` | `IDIOM` (Sage has no `is_radical`), `CONFIRMED` ✔ commalg:ideal_is_radical. `is_primary(I)` exists in OSCAR; Sage's `I.is_primary(P)` takes the prime. |
| `I.radical()` | `radical(I)` | `MATCH`, `CONFIRMED` ✔ commalg:ideal_radical |
| `f in I` | `f in I` (`ideal_membership(f, I)`) | `MATCH`, `CONFIRMED` ✔ commalg:ideal_member |
| `f.reduce(I)` / `I.reduce(f)` | `normal_form(f, I)` | `MATCH` (rename), `CONFIRMED` ✔ commalg:normal_form (compare canonically — printed term order differs) |
| `I.elimination_ideal([x])` | `eliminate(I, [x])` | `MATCH` (rename; both eliminate the listed variables), `CONFIRMED` ✔ commalg:elim |
| `I.saturation(J)[0]` | `saturation(I, J)` | `TRAP` (Sage returns `(ideal, exponent)`), `CONFIRMED` ✔ commalg:sat, traps:trap_saturation_shape |
| `I.quotient(J)` | `quotient(I, J)` | `MATCH`, `CONFIRMED` ✔ commalg:quot |
| `I + J`, `I * J`, `I^n` | `I + J`, `I * J`, `I^n` | `MATCH`, `CONFIRMED` ✔ commalg:sum, product, power2 |
| `I.intersection(J)` | `intersect(I, J)` | `MATCH` (rename), `CONFIRMED` ✔ commalg:intersect |
| `I <= J`, `I == J` | `is_subset(I, J)`, `I == J` | `MATCH`, probed live (no `I <= J` in OSCAR) |
| `I.minimal_associated_primes()` | `minimal_primes(I)` | `MATCH` (rename), `CONFIRMED` ✔ commalg:min_primes (compare as sets; order differs) |
| `I.primary_decomposition()` | `[Q for (Q, P) in primary_decomposition(I)]` | `TRAP` (OSCAR returns `(primary, prime)` pairs), `CONFIRMED` ✔ commalg:primary_comps, traps:trap_primary_decomposition_shape |
| `I.associated_primes()` | `[P for (Q, P) in primary_decomposition(I)]` | `IDIOM`, probed live (`associated_primes(I)` has no method for polynomial-ring ideals in 1.5.0) |
| `I.syzygy_module()` | `syzygy_generators(gens(I))` | `IDIOM`, `VERIFY`: OSCAR returns free-module elements, Sage a matrix; probed, not in the suite. (`syzygy_module` is not exported.) |
| `I.free_resolution()` | `free_resolution(I)`; Betti table `betti_table(free_resolution(I))` | `MATCH` in concept, `VERIFY` presentation: Sage prints `S^1 <-- S^2 <-- S^1 <-- 0` and has no `.betti()` in 10.10; OSCAR gives a `BettiTable` (graded ring required for the table). |
| `I.is_homogeneous()` | `all(is_homogeneous, gens(I))` | `IDIOM`, probed live |
| `I.variety()`, `I.vector_space_dimension()` | `vector_space_dimension(quo(R, I)[1])` | `VERIFY`; finite-dimensional quotients only |

## Quotient rings and graded data

| Sage | OSCAR | Notes |
|---|---|---|
| `Q = R.quotient(I)`; `Q(x)` | `Q, pr = quo(R, I)`; `Q(x)` | `IDIOM` (returns `(ring, projection)`), `CONFIRMED` ✔ commalg:quo_elem. Canonical form of a quotient element = its normal-form representative (`lift`). |
| `Q.defining_ideal()` | `modulus(Q)` | `MATCH`, probed live (used for the toric Chow ring, ✔ polyhedral:p2_chow_ideal) |
| `J.hilbert_polynomial()` (homogeneous `J`) | `hilbert_polynomial(quo(S, J)[1])` with `S` graded | `MATCH`, `CONFIRMED` ✔ commalg:hilb_poly |
| `J.hilbert_numerator()` | `hilbert_series(quo(S, J)[1])[1]` | `MATCH` (OSCAR returns `(numerator, factored denominator)`), `CONFIRMED` ✔ commalg:hilb_numerator. Sage's `J.hilbert_series()` is the **reduced** rational function = OSCAR's `hilbert_series_reduced(…)`. |
| degree of `V(J)` (projective) | `degree(J)` / `degree(projective_scheme(S, J))` | `IDIOM` on the Sage side: `J.hilbert_polynomial().leading_coefficient() * factorial(J.dimension()-1)`. `CONFIRMED` ✔ commalg:proj_degree |
| projective dimension `J.dimension() - 1` | `dim(projective_scheme(S, J))` | `IDIOM`, `CONFIRMED` ✔ commalg:proj_dim |

## Schemes and varieties

| Sage | OSCAR | Notes |
|---|---|---|
| `AffineSpace(QQ, 3, 'p,q,r')` | `affine_space(QQ, 3)` / `spec(R)` | `MATCH` in concept; Sage's scheme owns its coordinate ring, OSCAR's `spec(quo(R, I)[1])` builds the affine scheme from a quotient ring. |
| `A3.subscheme([f])` | `spec(quo(R, ideal(R, [f]))[1])` | `IDIOM`, `CONFIRMED` ✔ commalg:cone_dim, cone_is_smooth (dimension 2, singular on both) |
| `ProjectiveSpace(QQ, 2, 'u,v,w')` | `projective_space(QQ, [:u,:v,:w])` | `MATCH` |
| `P2.subscheme([f])` | `projective_scheme(S, ideal(S, [f]))` with `S` graded | `IDIOM`, `CONFIRMED` ✔ commalg:conic_dim, conic_is_smooth, conic_degree |
| `X.dimension()`, `X.is_smooth()`, `X.degree()` | `dim(X)`, `is_smooth(X)`, `degree(X)` | `MATCH`, `CONFIRMED` (same ✔ ids) |
| `X.defining_ideal()`, `X.defining_polynomials()` | `defining_ideal(X)` | `VERIFY` name (probed `ProjectiveScheme` display only) |
| `X.singular_subscheme()` | `singular_locus(X)` | **`GAP` in Sage 10.10** (no `singular_subscheme` on these classes; use `X.Jacobian()`/`X.Jacobian_matrix()`); OSCAR's exists and was probed live. |
| `Spec(R)` | `spec(R)` | `MATCH`, probed live |
