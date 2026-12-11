# SageMath ↔ OSCAR glossary — polytopes, cones, fans, toric varieties

Scope: polyhedral geometry (polytopes, cones, normal fans) and toric varieties — the area where Sage's `sage.geometry` / `sage.schemes.toric` and OSCAR's polymake-backed `PolyhedralGeometry` / `NormalToricVariety` overlap. For OSCAR↔Macaulay2 on the same objects see `toric_glossary.md`. Prerequisites: `sage_oscar_pitfalls.md` §6 (orientation and convention traps).

**Verified against SageMath 10.10 and OSCAR 1.5.0.** Tags as in the core glossary. `✔ polyhedral:<id>` is a checkpoint in `evals/glossary_checks/polyhedral.{sage,jl}`; `✔ traps:<id>` a documented divergence (re-run: `evals/glossary_checks/run_all.sh polyhedral traps`). Points, rays and vertices are compared **as sets**, rays **up to positive scaling** — neither system preserves vertex order.

Conventions to hold in mind throughout:

- **OSCAR takes one point/ray per ROW** of a matrix: `convex_hull([0 0; 2 0; 1 2; 0 1])`, `positive_hull([1 0; 1 1])`. A Sage list of tuples becomes the rows. (Macaulay2 uses columns — don't mix the two glossaries up.)
- Sage geometry objects live in typed lattices (`N`, `M`): `r` prints as `N(1, 0)`; use `list(r)` (or `tuple(r)`) to get plain coordinates. OSCAR's `PointVector`/`RayVector` become plain vectors with `collect(r)`.
- Sage's `Polyhedron` backend (PPL/cdd) and OSCAR's (polymake) order vertices and facets differently. Compare sets.

## Polytopes and polyhedra

| Sage | OSCAR | Notes |
|---|---|---|
| `Polyhedron(vertices=[(0,0),(2,0),(1,2),(0,1)])` | `convex_hull([0 0; 2 0; 1 2; 0 1])` | `MATCH` (points as **rows**), `CONFIRMED` ✔ polyhedral:verts. `convex_hull(QQ, pts)` also accepted. |
| `Polyhedron(ieqs=[[b, a1, a2], …])` (`b + a·x ≥ 0`) | `polyhedron(A, b)` with rows `−a` and right-hand sides `b` (`A·x ≤ b`) | `IDIOM`, `CONFIRMED` ✔ polyhedral:inequalities (conversion row `[b, a…]` ↔ `(−a, b)`). Equalities: Sage `eqns=`; OSCAR `polyhedron((A, b), (C, d))` — `VERIFY`. |
| `Polyhedron(vertices=…, rays=…)` | `convex_hull(V, R)` (vertices, then rays) | `VERIFY` (not run). A pure cone is `positive_hull`. |
| `P.vertices_list()` | `[collect(v) for v in vertices(P)]` | `MATCH`, `CONFIRMED` ✔ polyhedral:verts (compare as sets — ✔ traps:trap_vertex_order) |
| `P.n_vertices()` | `n_vertices(P)` (also `number_of_vertices`) | `MATCH`, `CONFIRMED` ✔ polyhedral:n_verts |
| `P.dim()`, `P.ambient_dim()` | `dim(P)`, `ambient_dim(P)` | `MATCH`, `CONFIRMED` ✔ polyhedral:dim |
| `P.f_vector()` | `f_vector(P)` | `TRAP`: Sage's is `(1, f₀,…, f_{d-1}, 1)`, OSCAR's drops the empty face and `P`: translate as `P.f_vector()[1:-1]` ↔ `f_vector(P)`. `CONFIRMED` ✔ polyhedral:f_vector, traps:trap_f_vector |
| `P.volume()` | `volume(P)` | `MATCH` (Euclidean volume as exact rational), `CONFIRMED` ✔ polyhedral:volume |
| normalized volume `d!·vol` | `normalized_volume(P)` | `MATCH`; in Sage write `factorial(P.dim()) * P.volume()` (the built-in lattice-measure option needs the *optional* `latte_int`/`pynormaliz`). `CONFIRMED` ✔ polyhedral:normalized_volume |
| `P.integral_points()` | `lattice_points(P)` | `MATCH` (rename), `CONFIRMED` ✔ polyhedral:lattice_points |
| `P.inequalities_list()` | `facets(Halfspace, P)` → `normal_vector(h)`, `negbias(h)` | `IDIOM` (see convention above), `CONFIRMED` ✔ polyhedral:inequalities |
| `P.is_simple()`, `P.is_simplicial()` | `is_simple(P)`, `is_simplicial(P)` | `MATCH`, `CONFIRMED` ✔ polyhedral:is_simple, is_simplicial |
| `P.is_lattice_polytope()` | `is_lattice_polytope(P)` | `MATCH`, `CONFIRMED` ✔ polyhedral:is_lattice_polytope |
| `P.is_compact()` | `is_bounded(P)` | `MATCH` (rename), probed live |
| `P.minkowski_sum(Q)` | `minkowski_sum(P, Q)` | `MATCH`, `CONFIRMED` ✔ polyhedral:minkowski_sum |
| `P.polar()` | `polarize(P)` | `MATCH` (rename; origin in the interior), `CONFIRMED` ✔ polyhedral:cube3_polar_verts |
| `polytopes.hypercube(3)` | `cube(3)` | `MATCH` (`[-1,1]³`), `CONFIRMED` ✔ polyhedral:cube3_verts. `[0,1]ⁿ`: `cube(n, 0, 1)`. |
| `polytopes.cross_polytope(3)` | `cross_polytope(3)` | `MATCH`, `CONFIRMED` ✔ polyhedral:cross3_verts |
| `polytopes.simplex(3)` | `simplex(3)` ✗ | `TRAP`: Sage's is the standard simplex in **ℝ⁴**; OSCAR's `simplex(3)` is `conv(0,e₁,e₂,e₃) ⊂ ℝ³`. For the OSCAR object in Sage write `Polyhedron(vertices=[(0,0,0),(1,0,0),(0,1,0),(0,0,1)])`. `CONFIRMED` ✔ polyhedral:simplex3_verts, traps:trap_simplex_ambient |
| `P.ehrhart_polynomial()` | `ehrhart_polynomial(P)` | `GAP` on Sage's side without the optional `latte_int` (`FeatureNotPresentError`); the OSCAR function ran live (`x^2+2x+1` on the unit square). For Oscar→Sage flag the dependency. |
| `P.faces(k)`, `P.facets()` | `faces(P, k)`, `facets(P)` | `MATCH` in concept, `VERIFY` result structure (Sage returns face objects; OSCAR polyhedra / index sets) |
| `P.normal_fan()` | `normal_fan(P)` | `MATCH`, inward normals on both; `CONFIRMED` ✔ polyhedral:normal_fan_rays (tested on the asymmetric triangle) |

## Cones

| Sage | OSCAR | Notes |
|---|---|---|
| `Cone([(1,0),(1,1)])` | `positive_hull([1 0; 1 1])` | `MATCH` (rays as **rows**), `CONFIRMED` ✔ polyhedral:cone_rays |
| `C.rays()` | `rays(C)` | `MATCH` (compare up to scaling as sets) |
| `C.dual()` | `polarize(C)` | `MATCH` (rename: for cones this is the dual cone), `CONFIRMED` ✔ polyhedral:cone_dual_rays. There is no `dual_cone`. |
| `C.dim()` | `dim(C)` | `MATCH`, `CONFIRMED` ✔ polyhedral:cone_dim |
| `C.is_smooth()`, `C.is_simplicial()` | `is_smooth(C)`, `is_simplicial(C)` | `MATCH`, `CONFIRMED` ✔ polyhedral:cone_is_smooth, cone_is_simplicial |
| `C.is_strictly_convex()` | `is_pointed(C)` | `MATCH` (rename), probed live |
| `C.Hilbert_basis()` | `hilbert_basis(C)` | `MATCH` (rename, lowercase), `CONFIRMED` ✔ polyhedral:cone_hilbert_basis, dual_hilbert_basis (the Telen cone `(-2,5),(1,0)`: dual basis `(5,2),(0,1),(1,1),(2,1)` on both) |
| `C.intersection(D)` | `intersect(C, D)` | `MATCH`, `CONFIRMED` ✔ polyhedral:cone_intersection_rays |
| `C.facets()` | `facets(C)` | `MATCH` in concept, `VERIFY` result structure |
| `C.polyhedron()` | `polyhedron(C)` | `VERIFY` |

## Fans

| Sage | OSCAR | Notes |
|---|---|---|
| `Fan([C1, C2])` (from cones) / `Fan(cones=[[0,1],[1,2]], rays=[…])` | `polyhedral_fan(IncidenceMatrix([[1,2],[2,3]]), rays_matrix)` | `IDIOM`, `VERIFY` on the Sage↔OSCAR pair (the OSCAR half — incidence first, **1-based** ray indices, one ray per row — is `CONFIRMED` in `toric_glossary.md` against Macaulay2). Cone ray indices **shift by 1**. |
| `F.rays()` | `rays(F)` | `MATCH`, `CONFIRMED` for fans of toric varieties ✔ polyhedral:p2_rays |
| `F.generating_cones()` | `maximal_cones(F)` | `MATCH` in concept, probed live |
| `F.is_smooth()`, `F.is_complete()`, `F.is_simplicial()` | `is_smooth(F)`, `is_complete(F)`, `is_simplicial(F)` | `MATCH`, `VERIFY` on the fan object (the variety-level versions are `CONFIRMED` below) |
| `F.is_polytopal()` | `is_projective(X)` on the toric variety | `IDIOM`: a complete fan is the normal fan of a polytope iff its toric variety is projective. |

## Toric varieties

| Sage | OSCAR | Notes |
|---|---|---|
| `toric_varieties.P(2)` | `projective_space(NormalToricVariety, 2)` | `MATCH`, `CONFIRMED` ✔ polyhedral:p2_rays (same rays `(1,0),(0,1),(−1,−1)`) |
| `toric_varieties.P1xP1()` | `projective_space(NormalToricVariety, 1) * projective_space(NormalToricVariety, 1)` | `MATCH`, `CONFIRMED` ✔ polyhedral:p1xp1_rays (product of toric varieties is `*`; `product(…)` does not exist) |
| `ToricVariety(fan)` | `normal_toric_variety(fan)` | `MATCH` (rename; the capitalized `NormalToricVariety(…)` constructor is not usable), `VERIFY` on this pair |
| `X.fan().rays()` | `rays(X)` | `MATCH`, `CONFIRMED` ✔ polyhedral:p2_rays |
| `X.dimension()` | `dim(X)` | `MATCH`, `CONFIRMED` ✔ polyhedral:p2_dim |
| `X.is_smooth()`, `X.is_complete()` | `is_smooth(X)`, `is_complete(X)` | `MATCH`, `CONFIRMED` ✔ polyhedral:p2_is_smooth, p2_is_complete |
| `X.is_orbifold()` | `is_simplicial(X)` / `is_orbifold(X)` | `MATCH` (both exist in OSCAR), probed live |
| `X.is_projective()` | `is_projective(X)` | **`TRAP`**: Sage returns `False` for ℙ² (it asks whether `X` is *embedded* in a projective space), OSCAR returns `true`. Sage idiom for the real question: `X.fan().is_polytopal()`. ✔ traps:trap_toric_is_projective |
| `X.is_fano()` | `is_fano(X)` | `GAP` in Sage 10.10 for `CPRFanoToricVariety` (no `is_fano`; those are Fano by construction); OSCAR's is `CONFIRMED` in `toric_glossary.md` |
| `X.is_affine()` | `is_affine(X)` | `MATCH`, probed live |
| `X.coordinate_ring()` | `cox_ring(X)` | `MATCH` (Cox ring; Sage's ring has `z0,z1,…`, OSCAR's `x1,x2,…`), `CONFIRMED` ✔ polyhedral:p2_cox_ngens |
| `X.cohomology_ring().defining_ideal()` | `modulus(chow_ring(X))` | `MATCH` (for simplicial complete `X`; ideals agree after renaming variables by position), `CONFIRMED` ✔ polyhedral:p2_chow_ideal |
| `X.rational_class_group().rank()` | `rank(class_group(X))` | `MATCH` for the rank, `CONFIRMED` ✔ polyhedral:p2_class_group_rank, p1xp1_class_group_rank. **`GAP` in Sage for torsion**: Sage only has the *rational* class group and no `Picard_group()`; OSCAR's `class_group`/`picard_group` return full `FinGenAbGroup`s (use them when torsion matters). |
| `X.divisor([a,b,c])` | `toric_divisor(X, [a,b,c])` | `MATCH` (rename, **argument order differs from Macaulay2's** `toricDivisor(list, X)`), Oscar half `CONFIRMED` in `toric_glossary.md`; Sage half probed live (`X.divisor([1,2,3]) = V(z0)+2V(z1)+3V(z2)`). `VERIFY` as a pair. |
| `D.is_Cartier()`, `D.is_ample()` | `is_cartier(D)`, `is_ample(D)` | `MATCH` (rename), `VERIFY` as a pair |
| `X.Chow_group()`, `X.Kaehler_cone()`, `X.Mori_cone()` | `chow_ring(X)`; no direct cone objects | `GAP`/`IDIOM`: translate the *question* (degrees of Chow groups ↔ graded pieces of `chow_ring`); don't invent `kaehler_cone`. |

When the source mixes toric geometry with ideals (Cox-ring computations, toric ideals), switch to `sage_oscar_glossary_commalg.md` for the ideal side; for a toric ideal in particular OSCAR offers `toric_ideal(A)` on an exponent matrix (see `toric_glossary.md`) and Sage's equivalent is `ToricIdeal(A)` — `VERIFY` both before use.
