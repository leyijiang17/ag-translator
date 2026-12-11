# Documented TRAPS, OSCAR/Julia side. See traps.sage for the list and rationale.
# Every line below is the tempting "obvious" spelling, NOT the recommended one;
# the pragma comments mark the deliberate non-Oscar-native lines.
using Oscar
include(joinpath(get(ENV, "AG_SCRIPTS", joinpath(@__DIR__, "..", "..", "scripts")), "ag_canon.jl"))

ag_cp("trap_int_overflow", string(2^100))                # non-Oscar: demonstrates Int64 overflow
ag_cp("trap_floor_div", div(ZZ(-7), ZZ(2)))              # truncates: -3, not Python's -4 (use fdiv)
ag_cp("trap_mod", string(-7 % 3))                        # non-Oscar: demonstrates rem-vs-mod (use mod)
ag_cp("trap_rational_div", string(1/2))                  # non-Oscar: Float64 0.5 (use QQ(1, 2))
B = matrix(ZZ, [1 2 3; 4 5 6])
ag_cp("trap_nullspace_is_right_kernel", nullspace(B)[2]) # right kernel as COLUMNS
A = matrix(QQ, [1 2 3; 4 5 6])
ag_cp("trap_rref_shape", rref(A))                        # (rank, matrix)
R, (x, y, z) = polynomial_ring(QQ, [:x, :y, :z])
f = x^2*y + 3*z - y^3 + x
ag_cp("trap_jacobian_orientation", jacobian_matrix([f, x*y]))   # variables x functions
Isat = ideal(R, [x^2 + y, x*y - z])
ag_cp("trap_saturation_shape", saturation(Isat, ideal(R, [x])))  # the ideal only
J = ideal(R, [x*y, x*z])
ag_cp("trap_primary_decomposition_shape", primary_decomposition(J))  # (primary, prime) PAIRS
Iu = ideal(R, [x^2*y + z, x*y^2 + z, x*z + y])
ag_cp("trap_groebner_unreduced", collect(groebner_basis(Iu)); set=true)  # NOT reduced/monic by default
P = convex_hull([0 0; 1 0; 0 1; 1 1])
ag_cp("trap_f_vector", f_vector(P))                      # (4, 4): no empty face / no P itself
ag_cp("trap_simplex_ambient", ambient_dim(simplex(3)))   # 3: conv(0, e1, e2, e3)
X = projective_space(NormalToricVariety, 2)
ag_cp("trap_toric_is_projective", is_projective(X))      # true
ag_cp("trap_vertex_order", [collect(p) for p in vertices(P)])
ag_cp("trap_print_term_order", string(f))
