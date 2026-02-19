"""
Generate test vectors for Pairing.sol Groth16-style verification.

The equation to verify:
  0 = -A_1*B_2 + alpha_1*beta_2 + X_1*gamma_2 + C_1*delta_2
where X_1 = x1*G1 + x2*G1 + x3*G1 = (x1+x2+x3)*G1

In the exponent (discrete log):
  -a_proof * b_proof + alpha_s * beta_s + (x1+x2+x3) * gamma_s + c_s * delta_s = 0 (mod curve_order)

We pick scalars so this holds, then compute the actual EC points.
"""

from py_ecc.bn128 import G1, G2, multiply, add, curve_order

# --- Trusted setup scalars ---
alpha_scalar = 5
beta_scalar = 3
gamma_scalar = 7
delta_scalar = 11

# --- Public inputs ---
x1 = 2
x2 = 3
x3 = 4

# --- Proof scalar for C ---
c_scalar = 6

# --- Compute a_proof * b_proof ---
# Need: a_proof * b_proof = alpha*beta + (x1+x2+x3)*gamma + c*delta
rhs = (alpha_scalar * beta_scalar
       + (x1 + x2 + x3) * gamma_scalar
       + c_scalar * delta_scalar) % curve_order
# rhs = 15 + 63 + 66 = 144

a_proof_scalar = 12
b_proof_scalar = 12  # 12 * 12 = 144

assert (a_proof_scalar * b_proof_scalar) % curve_order == rhs, \
    f"Equation doesn't balance: {a_proof_scalar}*{b_proof_scalar} != {rhs}"

# --- Compute EC points ---
# G1 points
alpha_G1 = multiply(G1, alpha_scalar)
A_G1 = multiply(G1, a_proof_scalar)
C_G1 = multiply(G1, c_scalar)

# G2 points (this is why we need Python - no G2 ecMul precompile)
beta_G2 = multiply(G2, beta_scalar)
gamma_G2 = multiply(G2, gamma_scalar)
delta_G2 = multiply(G2, delta_scalar)
B_G2 = multiply(G2, b_proof_scalar)


def format_g1(point, name):
    x, y = point
    print(f"    // {name} = {name}_scalar * G1")
    print(f"    uint256 constant {name}_x = {int(x)};")
    print(f"    uint256 constant {name}_y = {int(y)};")
    print()


def format_g2(point, name):
    x, y = point
    # py_ecc FQ2: coeffs = (real, imaginary)
    # EIP-197 precompile order: imaginary, real (for each coordinate)
    x_real = int(x.coeffs[0])
    x_imag = int(x.coeffs[1])
    y_real = int(y.coeffs[0])
    y_imag = int(y.coeffs[1])
    print(f"    // {name} = {name}_scalar * G2")
    print(f"    uint256 constant {name}_x1 = {x_imag};  // x imaginary")
    print(f"    uint256 constant {name}_x2 = {x_real};  // x real")
    print(f"    uint256 constant {name}_y1 = {y_imag};  // y imaginary")
    print(f"    uint256 constant {name}_y2 = {y_real};  // y real")
    print()


print("// ============================================")
print("// Test vectors for Groth16 pairing verification")
print("// ============================================")
print(f"// Equation balance: -{a_proof_scalar}*{b_proof_scalar} + {alpha_scalar}*{beta_scalar} + ({x1}+{x2}+{x3})*{gamma_scalar} + {c_scalar}*{delta_scalar} = {-a_proof_scalar*b_proof_scalar + alpha_scalar*beta_scalar + (x1+x2+x3)*gamma_scalar + c_scalar*delta_scalar}")
print()

print("    // === Trusted Setup (constructor params) ===")
print()
format_g1(alpha_G1, "alpha")
format_g2(beta_G2, "beta")
format_g2(gamma_G2, "gamma")
format_g2(delta_G2, "delta")

print("    // === Proof (checkPairing params) ===")
print()
format_g1(A_G1, "A")
format_g2(B_G2, "B")
format_g1(C_G1, "C")

print(f"    // === Public Inputs ===")
print(f"    // x1 = {x1}, x2 = {x2}, x3 = {x3}")
