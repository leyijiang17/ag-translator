# Oscar-first policy (applies to every translation whose TARGET is Julia/OSCAR)

**The rule:** translated Julia code should depend on `Oscar` and on nothing else. Mathematical objects are OSCAR objects (`ZZRingElem`, `QQFieldElem`, `QQMatrix`, `MPolyIdeal`, `Polyhedron`, ...), and mathematical operations are OSCAR functions. Plain Julia is for *plumbing* only: control flow, containers, printing.

**Why this is a rule and not a style preference.** OSCAR's own developer documentation is explicit that "OSCAR is written in Julia, but is not Julia": Julia's matrices are arrays parameterized by the entry type, which is the wrong model for algebra (matrices over `Z/nZ`, empty matrices, entries that need a parent), so OSCAR supplies its own types and asks that code use them. Concretely, Julia-native stand-ins fail in ways a translator can't see by eye:

- `2^100` is `0` in Julia (silent `Int64` overflow); `ZZ(2)^100` is correct.
- `Rational{Int}` overflows and is not a `QQFieldElem`, so it won't mix correctly with OSCAR matrices/polynomials.
- A `Matrix{Rational{Int}}` has no `rank`/`kernel`/`snf` that behave like OSCAR's, and no ring structure.
- Every extra `using` is another dependency the end user must install and another name-collision source.

Applying the rule also makes Sage→OSCAR translations *more verifiable*: OSCAR objects carry their parent, so a type mismatch surfaces as an error instead of a silently different number.

## What counts as "plumbing" (allowed from plain Julia)

`for`/`if`/`while`, `function`, `let`; `Vector`, `Tuple`, `Dict`, `Set`, `Pair`; `length`, `push!`, `map`, `filter`, `sum`/`prod` over OSCAR elements, `sort`, `unique`, `zip`, `enumerate`, `reverse`, `all`/`any`, comprehensions; `println`, string interpolation; `Int` **only** for counts, indices, loop bounds, polynomial exponents, and small coefficients that are immediately absorbed into an OSCAR expression (`3*x`, `x^2`, `QQ.([1,2,3])`).

## What must be OSCAR

| Sage / Python idea | Do **not** write | Write |
|---|---|---|
| integer arithmetic that can be big (`factorial(25)`, `2^100`, `binomial(100,50)`) | `2^100`, `factorial(25)` | `ZZ(2)^100`, `factorial(ZZ(25))`, `binomial(ZZ(100), ZZ(50))` |
| exact rational (`1/2`, `7/2`) | `1//2`, `Rational{Int}`, `1/2` (a `Float64`!) | `QQ(1, 2)`, `ZZ(7)//ZZ(2)` |
| matrix `matrix(QQ, [[1,2],[3,4]])` | `[1 2; 3 4]`, `Matrix{Rational{Int}}` | `matrix(QQ, [1 2; 3 4])` |
| vector `vector(QQ, [1,2,3])` | `[1//2, 2, 3]` | `QQ.([1, 2, 3])` (a `Vector{QQFieldElem}`) — or `free_module`/`vector_space` if module structure is needed |
| identity / zero matrices | `Matrix(I, n, n)`, `zeros(n, n)` | `identity_matrix(QQ, n)`, `zero_matrix(QQ, m, n)` |
| transpose `A.T` / `A.transpose()` | `A'`, `LinearAlgebra.transpose` | `transpose(A)` (`A'` is **not defined** for OSCAR matrices) |
| primes/factoring (`is_prime`, `factor`, `next_prime`, `euler_phi`) | `Primes.isprime`, `nextprime`, `totient` | `is_prime`, `factor`, `next_prime`, `euler_phi` |
| `det`, `rank`, `tr`, `nullspace`, `charpoly`, `inv` | `using LinearAlgebra` | just `using Oscar` — **these names are re-exported by Oscar** (verified: `det(matrix(QQ,...))` works with no other `using`) |
| eigenvalues | `eigvals(Matrix(A))` | `eigenvalues(QQBar, A)` |
| finite field / residue ring | `Mod`, hand-rolled `% p` | `GF(p)`, `GF(p, k, :a)`, `residue_ring(ZZ, n)` |
| number field / `QQbar` | `Complex{Float64}` roots | `number_field(f, :a)`, `quadratic_field(d)`, `cyclotomic_field(n)`, `QQBar` |
| real/complex numerics (`RR`, `CC`, `n(x)`) | `Float64`, `BigFloat`, `Complex` | `RealField()` / `ArbField(prec)` / `ComplexField()` (ball arithmetic) — and only if numerics are truly intended |
| random (`randint`, `set_random_seed`) | `using Random`, `Random.seed!` | `rand(ZZ, 1:10)`, `Oscar.randseed!(n)` |
| graphs/polytopes/groups/ideals | `Graphs.jl`, hand-made structs | `Graph`, `convex_hull`/`polyhedron`, `symmetric_group`/`permutation_group`, `ideal` |

## Imports

`using Oscar` and nothing else. Never `using Nemo`, `AbstractAlgebra`, `Hecke`, `Singular`, `GAP`, `Polymake`, `LinearAlgebra`, `Primes`, `Combinatorics`, `Random`, `Pkg` — either Oscar already exports what you need, or the function is reachable as `Oscar.<name>`. (`using Oscar: ZZ` style selective imports are fine.)

## Escape hatch (rare, must be justified)

If a Sage feature has **no** OSCAR function *and* cannot be assembled from OSCAR objects, fall back in this order:

1. build it from OSCAR primitives (a short helper `function ...` using OSCAR types);
2. use plain Julia (`Base`) on OSCAR objects;
3. only then a non-Oscar package — and never silently.

Mark any such line with a trailing comment `# non-Oscar: <reason>` (e.g. `# non-Oscar: no OSCAR equivalent of SageMath's SR symbolic integrate`). `scripts/check_oscar_only.py` reports these as *justified exceptions* instead of findings, so they stay visible in review. If the only route is a symbolic/numeric feature OSCAR deliberately doesn't have (Sage's `SR`, `integrate`, `solve`, plotting, modular forms, L-functions), that is a **GAP**: say so in the report instead of importing a package to fake it.

## How the policy is enforced (all three, every run)

1. **While translating:** consult the glossary rows (they give the Oscar-native spelling) and the table above.
2. **Static lint:** `python3 scripts/check_oscar_only.py <translated.jl>` — flags `using`/`import` of anything but Oscar, `BigInt`/`Rational{`/`Matrix{`/`Float64`, bare-`Int` overflow patterns, Primes/LinearAlgebra-only names (`isprime`, `eigvals`, ...), `%`/`div`/`'` pitfalls. Errors must be fixed; warnings need either a fix or a one-line reason. Exit 1 on errors.
3. **Dynamic audit:** the cumulative verification run ends with `ag_audit_types()` (from `scripts/ag_canon.jl`), which inspects every top-level variable's *actual type* and flags `Rational`, `BigInt`, floats, `Complex`, and Julia array-matrices — the things a static pass can't see when they arrive through a helper's return value.

Report the lint/audit result in the final summary next to the verification status ("Oscar-only: clean" / "2 justified `# non-Oscar` lines"). A translation can be *mathematically verified* and still *fail the policy*; both are required.

## Mirror image: Oscar → Sage

When the target is Sage, the same idea runs the other way: use Sage's native parents and elements (`ZZ`, `QQ`, `matrix`, `PolynomialRing`, `Polyhedron`, ...), not `numpy`/`sympy`/`fractions`/`math`. `python3 scripts/check_oscar_only.py <file.sage> --target sage` lints for that (`# non-Sage: <reason>` is its escape hatch).
