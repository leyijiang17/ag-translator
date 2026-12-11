# A small OSCAR script used as input for the OSCAR -> Sage direction.
using Oscar

# ---- 1. exact numbers and a Smith normal form
n = ZZ(2)^100
q = fdiv(n, ZZ(7))
r = mod(n, ZZ(7))
println(n, " ", q, " ", r)
A = matrix(ZZ, [3 2 1 0; 0 1 2 3])
println(snf(A))

# ---- 2. a polynomial ring and an ideal (Groebner basis with complete reduction)
R, (x, y, z) = polynomial_ring(QQ, [:x, :y, :z])
I = ideal(R, [x^2 + y, x*y - z])
G = collect(groebner_basis(I; complete_reduction=true))
println(length(G), " ", dim(I))

# ---- 3. variable access by position (1-based in Julia) and a derivative
v2 = gen(R, 2)
d = derivative(x^2*y + z, 1)
println(v2, " ", d)

# ---- 4. decomposition and the left kernel
J = ideal(R, [x*y, x*z])
comps = [Q for (Q, P) in primary_decomposition(J)]
println(length(comps), " ", length(minimal_primes(J)))
B = matrix(QQ, [1 2; 2 4; 3 6])
println(kernel(B))

# ---- 5. a lattice polygon: Ehrhart polynomial (not available in plain Sage)
P = convex_hull([0 0; 2 0; 0 2])
println(f_vector(P), " ", lattice_points(P) |> length)
println(ehrhart_polynomial(P))
