# The twisted cubic: ideals, Groebner bases, saturation, a toric kernel, Hilbert data.
# SageMath source (.sage, preparsed) used as input for the Sage -> OSCAR examples.

# ---- 1. exact integer arithmetic
n = 2^100
q = n // 7
r = n % 7
print(n, q, r)
print(factor(360))

# ---- 2. the twisted cubic in P^3
R.<x,y,z,w> = PolynomialRing(QQ)
I = R.ideal([x*z - y^2, x*w - y*z, y*w - z^2])
print(I.dimension(), I.is_prime())

# ---- 3. Groebner bases: degrevlex (the ring's own order) and lex
G = I.groebner_basis()
Rlex = PolynomialRing(QQ, 'x,y,z,w', order='lex')
Glex = Rlex.ideal(I.gens()).groebner_basis()
print(len(G), len(Glex))

# ---- 4. membership, normal form, elimination, derivative in the second variable
f = z*(x*w - y*z) + y*(y*w - z^2)
g = x^2 + y*z
print(f in I, g.reduce(I))
E = I.elimination_ideal([x])
d = g.derivative(R.gen(1))
print(E.dimension(), d)

# ---- 5. saturation, and a non-radical ideal with its decomposition
m = R.ideal([x, y, z, w])
J = I * R.ideal([x, y])
Jsat = J.saturation(m)[0]
K = R.ideal([x^2, x*y])
comps = K.primary_decomposition()
mins = K.minimal_associated_primes()
print(Jsat.dimension(), len(comps), len(mins))

# ---- 6. the twisted cubic is a toric ideal: lattice kernel of its exponent matrix
A = matrix(ZZ, [[3, 2, 1, 0], [0, 1, 2, 3]])
Kr = A.right_kernel_matrix()
print(Kr.nrows(), Kr.ncols(), A.elementary_divisors())

# ---- 7. Hilbert data of the (homogeneous) ideal
hp = I.hilbert_polynomial()
deg = hp.leading_coefficient() * factorial(I.dimension() - 1)
print(hp, deg)
