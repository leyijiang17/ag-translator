# SageMath ↔ OSCAR glossary — core: rings, numbers, fields, linear algebra

Scope: the base layer everything in algebraic geometry sits on — integers/rationals, finite fields, residue rings, number fields, matrices and vectors. Read `sage_oscar_pitfalls.md` first (indexing, integer semantics, coercion, return shapes) and, when the target is Julia, `oscar_first_policy.md`.

**Verified against SageMath 10.10 and OSCAR 1.5.0 (Julia 1.12.7).** Tags: `MATCH` direct, `IDIOM` short pattern, `GAP` one side lacks it, `TRAP` same-looking, different result, `VERIFY` not executed, `CONFIRMED` both sides run and agree — `✔ core:<id>` names the checkpoint in `evals/glossary_checks/core.{sage,jl}` that proves it (re-run with `evals/glossary_checks/run_all.sh core`). OSCAR names change between releases: if a `CONFIRMED` row fails on your install, trust the failure and update the row.

The OSCAR column is written in the Oscar-first style: `ZZ`/`QQ` objects, `matrix(K, …)`, no `LinearAlgebra`/`Primes`.

## Integers, rationals, number theory

| Sage | OSCAR | Notes |
|---|---|---|
| `ZZ`, `QQ`, `Integer(n)`, `ZZ(n)`, `QQ(a, b)` / `a/b` | `ZZ`, `QQ`, `ZZ(n)`, `QQ(a, b)` | `MATCH`. Elements are `ZZRingElem` / `QQFieldElem`. Bare Julia `Int` literals inside OSCAR expressions are fine; standalone big arithmetic must be wrapped (policy). |
| `2^100` | `ZZ(2)^100` | `TRAP` (Julia `2^100 == 0`), `CONFIRMED` ✔ core:int_pow, traps:trap_int_overflow |
| `1/2 + 1/3`, `7/2` | `QQ(1,2) + QQ(1,3)`, `ZZ(7)//ZZ(2)` | `CONFIRMED` ✔ core:rat_arith, core:rat_from_ints. `ZZ/ZZ` errors; `ZZ//ZZ` is exact (returns `QQFieldElem`). |
| `a // b` (floor) | `fdiv(a, b)` | `TRAP` (`div`/`÷` truncate), `CONFIRMED` ✔ core:floordiv_neg |
| `a % b` | `mod(a, b)` | `TRAP` (`%`/`rem` take the sign of the dividend), `CONFIRMED` ✔ core:mod_neg |
| `is_prime(n)` / `n.is_prime()` | `is_prime(n)` | `MATCH`, `CONFIRMED` ✔ core:is_prime. Accepts `ZZ(n)` (and plain `Int`). |
| `factor(n)` | `factor(ZZ(n))` | `MATCH`, `CONFIRMED` ✔ core:factor_int. Returns `Fac{ZZRingElem}`; iterate `for (p, e) in factor(n)`; `unit(F)` for the sign. |
| `divisors(n)` | `divisors(ZZ(n))` | `MATCH`, `CONFIRMED` ✔ core:divisors (order differs; compare as sets). |
| `prime_divisors(n)` / `n.prime_factors()` | `prime_divisors(ZZ(n))` | `MATCH`, `CONFIRMED` ✔ core:prime_divisors |
| `euler_phi(n)` | `euler_phi(ZZ(n))` | `MATCH`, `CONFIRMED` ✔ core:euler_phi (not Primes' `totient`) |
| `moebius(n)` | `moebius_mu(ZZ(n))` | `MATCH` (rename), `CONFIRMED` ✔ core:moebius |
| `valuation(n, p)` | `valuation(ZZ(n), p)` | `MATCH`, `CONFIRMED` ✔ core:valuation |
| `gcd(a, b)`, `lcm(a, b)`, `gcd([…])` | `gcd(a, b)`, `lcm(a, b)`, `gcd([…])` | `MATCH`, `CONFIRMED` ✔ core:gcd |
| `xgcd(a, b)` → `(g, s, t)` | `gcdx(a, b)` → `(g, s, t)` | `MATCH` (rename), `CONFIRMED` ✔ core:bezout_ok. Check the identity `g == a*s + b*t`, not literal `s, t`. |
| `crt(a, m, b, n)` | `crt(a, m, b, n)` | `MATCH`, same argument order, `CONFIRMED` ✔ core:crt |
| `inverse_mod(a, n)` | `invmod(a, n)` | `MATCH` (rename), `CONFIRMED` ✔ core:inverse_mod |
| `power_mod(a, e, n)` | `powermod(a, e, n)` | `MATCH` (rename), `CONFIRMED` ✔ core:power_mod |
| `binomial(n, k)`, `factorial(n)` | `binomial(ZZ(n), ZZ(k))`, `factorial(ZZ(n))` | `MATCH`; `CONFIRMED` ✔ core:binomial, core:factorial. **Must** be `ZZ`-wrapped: `factorial(25)` on an `Int` overflows. |
| `next_prime(n)` | `next_prime(ZZ(n))` | `MATCH`, `CONFIRMED` ✔ core:next_prime |
| `n.isqrt()`, `sqrt(n)` (perfect square) | `isqrt(n)`, `sqrt(n)`; `is_square(n)` | `MATCH`, `VERIFY` (probed live, not in the check suite) |
| `abs`, `sign`, `numerator`, `denominator` | same names | `MATCH` (probed) |
| `partitions`, `subsets`, `permutations(L)` | `partitions(n)`, `subsets(S, k)`; no direct `permutations` | `VERIFY`/`IDIOM`: OSCAR exports `partitions`, `subsets`, `number_of_partitions`; for permutations of a list generate via `symmetric_group` or a short recursive helper — don't import `Combinatorics`. |

## Finite fields, residue rings, number fields

| Sage | OSCAR | Notes |
|---|---|---|
| `GF(p)`, `GF(7)(10)` | `GF(p)`, `GF(7)(10)` | `MATCH`, `CONFIRMED` ✔ core:gf_elt. Type is `FqField` / `FqFieldElem`. |
| `GF(p^k, 'a')` / `GF(q, 'a')` | `GF(p, k, :a)` | `IDIOM` (prime and degree are separate arguments; name is a Symbol), `CONFIRMED` ✔ core:gf_order (`order(F) == p^k`). |
| `Zmod(n)(a)`, `IntegerModRing(n)` | `Zn, _ = residue_ring(ZZ, n); Zn(a)` | `IDIOM` (returns `(ring, map)`), `CONFIRMED` ✔ core:zmod_elt |
| `K.<a> = NumberField(f)` | `K, a = number_field(f, :a)` where `f` is a polynomial over `QQ` | `IDIOM` (no preparser; `f` built with `polynomial_ring(QQ, :x)`), `CONFIRMED` ✔ core:nf_degree |
| `QuadraticField(d, 'w')` | `quadratic_field(d)` → `(K, sqrt(d))` | `MATCH`, `CONFIRMED` ✔ core:nf_class_number (class number of ℚ(√−5) = 2 on both) |
| `CyclotomicField(n)` | `cyclotomic_field(n)` | `MATCH`, probed live |
| `K.degree()` | `degree(K)` | `MATCH`, `CONFIRMED` ✔ core:nf_degree |
| `K.ring_of_integers()`, `.discriminant()` | `maximal_order(K)`, `discriminant(maximal_order(K))` | `MATCH`, `CONFIRMED` ✔ core:nf_maxorder_disc |
| `K.class_number()` | `class_number(K)` | `MATCH`, `CONFIRMED` ✔ core:nf_class_number |
| `QQbar`, `QQbar(2).sqrt()` | `QQBar`, `sqrt(QQBarFieldElem(2))` | `MATCH` (probed live); eigenvalues: `eigenvalues(QQBar, A)` (see below). |
| `RR`, `CC`, `RealField(prec)`, `n(x)` | `RealField()`, `ArbField(prec)`, `ComplexField()` | `IDIOM`/`GAP`: OSCAR has certified **ball** arithmetic, not floats; only translate if numerics are really intended, and expect interval-valued output. |
| `SR`, `var('x')`, symbolic calculus | — | `GAP`. No symbolic ring in OSCAR; flag and skip. |

## Matrices and vectors

Sage vectors are module elements (`vector(QQ, […])`); OSCAR's idiomatic vector over a field is a `Vector{QQFieldElem}` (`QQ.([1,2,3])`); use `free_module`/`vector_space` only when module structure is needed. `A*v` works with either a `Vector{QQFieldElem}` or a plain `Int` vector. `v*A` (row vector on the left) has no direct spelling: use `transpose(A) * v` or `matrix(QQ, 1, n, v) * A`.

| Sage | OSCAR | Notes |
|---|---|---|
| `matrix(QQ, [[1,2],[3,4]])` | `matrix(QQ, [1 2; 3 4])` | `MATCH` (rows given as a Julia matrix literal). `matrix(QQ, m, n, [flat list])` also exists on both. Type `QQMatrix` / `ZZMatrix`. |
| `identity_matrix(QQ, n)`, `zero_matrix(QQ, m, n)` | same names | `MATCH` |
| `A*B`, `A^2`, `A.inverse()` / `~A` | `A*B`, `A^2`, `inv(A)` | `MATCH`, `CONFIRMED` ✔ core:mat_mul, core:mat_inverse |
| `A.transpose()` / `A.T` | `transpose(A)` | `MATCH`; **`A'` is not defined** for OSCAR matrices. `CONFIRMED` ✔ core:mat_transpose |
| `A.det()`, `A.rank()`, `A.trace()` | `det(A)`, `rank(A)`, `tr(A)` | `MATCH`, `CONFIRMED` ✔ core:mat_det, mat_rank, mat_trace. Re-exported by Oscar: no `using LinearAlgebra`. |
| `A.charpoly()`, `A.minpoly()` | `charpoly(A)`, `minpoly(A)` | `MATCH`, `CONFIRMED` ✔ core:mat_charpoly (polynomial in `x` over `QQ` on both) |
| `A.nrows()`, `A.ncols()` | `nrows(A)`, `ncols(A)` | `MATCH` |
| `A[i,j]`, `A.row(i)`, `A.column(j)` | `A[i+1,j+1]`, `A[i+1,:]`, `A[:,j+1]` | `IDIOM` (**1-based**; row/column come back as `Vector`s), `CONFIRMED` ✔ core:mat_row0, mat_col1 |
| `A.stack(B)`, `A.augment(B)`, `block_matrix` | `vcat(A,B)`, `hcat(A,B)` | `MATCH`, `CONFIRMED` ✔ core:mat_vstack, mat_hstack |
| `A.tensor_product(B)` | `kronecker_product(A, B)` | `MATCH` (rename), `CONFIRMED` ✔ core:mat_kron |
| `A.solve_right(b)` / `A\b` | `solve(A, b; side=:right)` | `IDIOM`, `CONFIRMED` ✔ core:mat_solve_right. Pass a vector (`QQ.([1,1])`), not `matrix(QQ,[1;1])`. |
| `A*v` | `A*v` | `MATCH`, `CONFIRMED` ✔ core:mat_vec_mul |
| `A.right_kernel_matrix()` (rows) | `transpose(kernel(A; side=:right))` | `TRAP`/`IDIOM`: OSCAR's right kernel is **columns**; Sage's basis matrix is **rows**. `CONFIRMED` ✔ core:kernel_right |
| `A.left_kernel_matrix()` | `kernel(A)` (default `side=:left`, rows) | `MATCH`, `CONFIRMED` ✔ core:kernel_left. |
| `A.kernel()` (module, **left**) → `nullspace(A)` ✗ | `kernel(A)` | `TRAP`: do not map Sage's `kernel()` to OSCAR's `nullspace`, which is the **right** kernel `(dim, columns)`. ✔ traps:trap_nullspace_is_right_kernel |
| `A.rref()` / `echelon_form()` over a field | `rref(A)[2]` | `TRAP` (OSCAR returns `(rank, M)`), `CONFIRMED` ✔ core:rref |
| `A.smith_form()` → `(D,U,V)` | `snf_with_transform(A)` → `(S,T,U)`; `snf(A)` for the diagonal only | `IDIOM`, `CONFIRMED` ✔ core:snf_diag, core:snf_transform_ok. Transforms differ; verify `D == U*B*V` / `S == T*B*U`. |
| `A.elementary_divisors()` | `[snf(A)[i,i] for i in 1:min(nrows(A),ncols(A))]` | `IDIOM`, `CONFIRMED` ✔ core:elementary_divisors |
| `A.hermite_form()` / `echelon_form()` over `ZZ` | `hnf(A)` | `MATCH` (row-style HNF, same result on the test matrix), `CONFIRMED` ✔ core:hnf |
| `A.change_ring(K)` | `change_base_ring(K, A)` | `MATCH` (argument order flipped), `CONFIRMED` ✔ core:mat_change_ring_gf |
| `A.eigenvalues()` over `QQ` (algebraic numbers) | `eigenvalues(QQBar, A)` | `IDIOM` (plain `eigenvalues(A)` returns only the **rational** ones); order differs, compare as sets/minimal polynomials. `VERIFY` (probed, not in the suite) |
| `A.apply_map(f)` | `map_entries(f, A)` | `MATCH`, probed live |
| `A.LU()` | `lu(A)` → `(rank, perm, L, U)` | `TRAP`-ish (Sage returns `(P, L, U)`): `VERIFY` shape before use |
| `VectorSpace(QQ, n)`, `FreeModule(ZZ, n)` | `vector_space(QQ, n)`, `free_module(ZZ, n)` | `MATCH`, probed live; elements via `F([1,2,3])` |
| `MatrixSpace(QQ, m, n)` | `matrix_space(QQ, m, n)` | `MATCH`, probed live |
| `v.dot_product(w)` | `dot(v, w)` (re-exported) | `MATCH`, probed live |
| `v.cross_product(w)` | — | `GAP`: no `cross`; write the three components by hand. |
