# TRAPS: trap_int_overflow,trap_floor_div,trap_mod,trap_rational_div,trap_nullspace_is_right_kernel,trap_rref_shape,trap_jacobian_orientation,trap_saturation_shape,trap_primary_decomposition_shape,trap_groebner_unreduced,trap_f_vector,trap_simplex_ambient,trap_toric_is_projective,trap_vertex_order,trap_print_term_order
#
# Documented TRAPS: a call that LOOKS like a faithful translation but returns
# something different.  Sage side; partner traps.jl evaluates the tempting
# "obvious" Oscar/Julia spelling.  run_all.sh passes the names on the line
# above to compare_checkpoints.py --expect-diff, so each trap is *expected to
# differ*; if one ever starts to agree, the glossary's TRAP row is stale.
import os
load(os.path.join(os.environ.get("AG_SCRIPTS", "../../scripts"), "ag_canon.sage"))

ag_cp("trap_int_overflow", 2^100)                       # Julia: 2^100 == 0 (Int64 overflow)
ag_cp("trap_floor_div", -7//2)                          # Oscar div() truncates toward zero
ag_cp("trap_mod", -7 % 3)                               # Julia % is rem(): sign of dividend
ag_cp("trap_rational_div", str(1/2))                    # Julia 1/2 is the Float64 0.5
B = matrix(ZZ, [[1, 2, 3], [4, 5, 6]])
ag_cp("trap_nullspace_is_right_kernel", B.kernel().basis_matrix())      # Sage kernel() is the LEFT kernel
A = matrix(QQ, [[1, 2, 3], [4, 5, 6]])
ag_cp("trap_rref_shape", A.rref())                      # Oscar rref returns (rank, matrix)
R.<x, y, z> = PolynomialRing(QQ)
f = x^2*y + 3*z - y^3 + x
ag_cp("trap_jacobian_orientation", jacobian([f, x*y], [x, y, z]))       # Sage: functions x variables
Isat = R.ideal([x^2 + y, x*y - z])
ag_cp("trap_saturation_shape", Isat.saturation(R.ideal([x])))          # Sage returns (ideal, exponent)
J = R.ideal([x*y, x*z])
ag_cp("trap_primary_decomposition_shape", J.primary_decomposition())    # Sage: list of primary ideals only
Iu = R.ideal([x^2*y + z, x*y^2 + z, x*z + y])
ag_cp("trap_groebner_unreduced", list(Iu.groebner_basis()), set=True)   # Sage: reduced, monic
P = Polyhedron(vertices=[(0, 0), (1, 0), (0, 1), (1, 1)])
ag_cp("trap_f_vector", P.f_vector())                    # Sage: (1, 4, 4, 1)
ag_cp("trap_simplex_ambient", polytopes.simplex(3).ambient_dim())      # Sage: standard simplex in R^4
X = toric_varieties.P(2)
ag_cp("trap_toric_is_projective", X.is_projective())    # Sage: False (it only means 'embedded in a projective space')
ag_cp("trap_vertex_order", P.vertices_list())           # ORDER differs even though the set agrees
ag_cp("trap_print_term_order", str(f))                  # printed term order differs (degrevlex vs lex)
