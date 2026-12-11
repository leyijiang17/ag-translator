# A lattice polygon, a cone and its dual, and two toric surfaces.
# SageMath source (.sage, preparsed) used as input for the Sage -> OSCAR examples.

# ---- 1. a lattice polygon
P = Polyhedron(vertices=[(0, 0), (2, 0), (1, 2), (0, 1)])
print(P.n_vertices(), P.dim(), P.is_simple())
pts = P.integral_points()
print(len(pts), P.volume(), factorial(P.dim()) * P.volume())

# ---- 2. face numbers (vertices, edges)
fv = P.f_vector()
print(fv)

# ---- 3. a cone, its dual, and the dual's Hilbert basis
C = Cone([(-2, 5), (1, 0)])
Cd = C.dual()
print(C.is_smooth(), [tuple(r) for r in Cd.rays()])
H = Cd.Hilbert_basis()
print(len(H))

# ---- 4. toric surfaces
X = toric_varieties.P(2)
Y = toric_varieties.P1xP1()
print(X.dimension(), X.is_smooth(), X.is_complete(), Y.rational_class_group().rank())

# ---- 5. is P^2 projective?  (the author's question, asked via the Sage method)
proj = X.is_projective()
print(proj)

# ---- 6. normal fan of the polygon
NF = P.normal_fan()
print([tuple(r) for r in NF.rays()])
