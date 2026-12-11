# Glossary check: polytopes, cones, fans, toric varieties.  OSCAR side.
# Partner: polyhedral.sage.
using Oscar
include(joinpath(get(ENV, "AG_SCRIPTS", joinpath(@__DIR__, "..", "..", "scripts")), "ag_canon.jl"))

# ---- polytopes (compared as SETS: vertex/facet order differs between systems)
P = convex_hull([0 0; 2 0; 1 2; 0 1])                 # one point per ROW
ag_cp("verts", [collect(p) for p in vertices(P)]; set=true)
ag_cp("n_verts", n_vertices(P))
ag_cp("dim", dim(P))
ag_cp("f_vector", f_vector(P))
ag_cp("volume", volume(P))
ag_cp("normalized_volume", normalized_volume(P))
ag_cp("lattice_points", [collect(p) for p in lattice_points(P)]; set=true)
ag_cp("inequalities", [vcat(collect(normal_vector(h)), [negbias(h)]) for h in facets(Halfspace, P)]; set=true)
# triangle from inequalities A*x <= b  (rows -a):  -x <= 0, -y <= 0, x + y <= 1
Tri = polyhedron([-1 0; 0 -1; 1 1], [0, 0, 1])
ag_cp("ieq_constructor_verts", [collect(p) for p in vertices(Tri)]; set=true)
ag_cp("is_simple", is_simple(P))
ag_cp("is_simplicial", is_simplicial(P))
ag_cp("is_lattice_polytope", is_lattice_polytope(P))
P2 = convex_hull([0 0; 1 0; 0 1])
ag_cp("minkowski_sum", [collect(p) for p in vertices(minkowski_sum(P, P2))]; set=true)
ag_cp("cube3_verts", [collect(p) for p in vertices(cube(3))]; set=true)
ag_cp("cross3_verts", [collect(p) for p in vertices(cross_polytope(3))]; set=true)
ag_cp("cube3_polar_verts", [collect(p) for p in vertices(polarize(cube(3)))]; set=true)
ag_cp("simplex3_verts", [collect(p) for p in vertices(simplex(3))]; set=true)

# ---- cones (rays compared up to positive scaling)
C = positive_hull([1 0; 1 1])                         # one ray per ROW
ag_cp("cone_rays", [collect(r) for r in rays(C)]; ray=true, set=true)
ag_cp("cone_dual_rays", [collect(r) for r in rays(polarize(C))]; ray=true, set=true)
ag_cp("cone_dim", dim(C))
ag_cp("cone_is_smooth", is_smooth(C))
ag_cp("cone_is_simplicial", is_simplicial(C))
ag_cp("cone_is_pointed", is_pointed(C))
ag_cp("cone_hilbert_basis", [collect(h) for h in hilbert_basis(C)]; set=true)
D = positive_hull([-2 5; 1 0])
ag_cp("dual_hilbert_basis", [collect(h) for h in hilbert_basis(polarize(D))]; set=true)
C1 = positive_hull([1 1; 0 1])
ag_cp("cone_intersection_rays", [collect(r) for r in rays(intersect(C, C1))]; ray=true, set=true)

# ---- fans and toric varieties
ag_cp("normal_fan_rays", [collect(r) for r in rays(normal_fan(P2))]; ray=true, set=true)
X = projective_space(NormalToricVariety, 2)
ag_cp("p2_rays", [collect(r) for r in rays(X)]; ray=true, set=true)
ag_cp("p2_dim", dim(X))
ag_cp("p2_is_smooth", is_smooth(X))
ag_cp("p2_is_complete", is_complete(X))
ag_cp("p2_cox_ngens", ngens(cox_ring(X)))
ag_cp("p2_chow_ideal", modulus(chow_ring(X)))
ag_cp("p2_class_group_rank", rank(class_group(X)))
P1 = projective_space(NormalToricVariety, 1)
Y = P1 * P1                                           # product of toric varieties is `*`
ag_cp("p1xp1_rays", [collect(r) for r in rays(Y)]; ray=true, set=true)
ag_cp("p1xp1_class_group_rank", rank(class_group(Y)))
