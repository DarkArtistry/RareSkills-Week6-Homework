# RareSkills ZKP Week 6 Homework - Groth16 Pairing Verifier

A Solidity implementation of a Groth16-style pairing verification contract on the BN128 (alt_bn128) curve, using Ethereum precompiled contracts.

## Overview

The contract verifies the Groth16 pairing equation:

```
0 = -A_1 * B_2 + alpha_1 * beta_2 + X_1 * gamma_2 + C_1 * delta_2
```

where `X_1 = x_1 * G1 + x_2 * G1 + x_3 * G1`.

This is equivalent to checking (in multiplicative G_T notation):

```
e(-A, B) * e(alpha, beta) * e(X, gamma) * e(C, delta) = 1
```

## Precompiled Contracts Used

| Address | Precompile | Purpose |
|---------|-----------|---------|
| `0x06` | ecAdd | G1 point addition |
| `0x07` | ecMul | G1 scalar multiplication |
| `0x08` | ecPairing | Bilinear pairing check (multiple pairs) |

## Contract

`src/Pairing.sol` - The `Pairings` contract stores trusted setup parameters (alpha, beta, gamma, delta) and exposes `checkPairing()` to verify a proof (A, B, C) against public inputs (x1, x2, x3).

### Constructor

Takes the trusted setup points:
- `alpha` (G1) - 2 coordinates
- `beta` (G2) - 4 coordinates
- `gamma` (G2) - 4 coordinates
- `delta` (G2) - 4 coordinates

### Verification

`checkPairing(A, B, C, x1, x2, x3)` computes X from public inputs, negates A, and passes all 4 pairing pairs to the ecPairing precompile in a single call.

## Test Vector Generation

G2 scalar multiplication has no EVM precompile, so G2 points must be computed off-chain.

`script/generate_test_data.py` uses `py_ecc` to generate a valid proof with simple scalars:

```
-12*12 + 5*3 + (2+3+4)*7 + 6*11 = 0
```

### Running the script

```shell
pip install py_ecc
python3 script/generate_test_data.py
```

## Tests

```shell
forge test -vvv
```

| Test | Description |
|------|-------------|
| `testValidProof` | Valid proof passes verification |
| `testInvalidProof_WrongX` | Tampered public input fails |
| `testInvalidProof_WrongC` | Wrong C point fails |
| `testInvalidProof_WrongA` | Wrong A point fails |
| `testFuzzGas` | Fuzzes x1, x2, x3 and logs gas usage |

### Gas Results

```
Ran 5 tests for test/Pairing.t.sol:PairingTest
[PASS] testFuzzGas(uint256,uint256,uint256) (runs: 256, μ: 261025, ~: 261653)
[PASS] testInvalidProof_WrongA() (gas: 254190)
[PASS] testInvalidProof_WrongC() (gas: 254234)
[PASS] testInvalidProof_WrongX() (gas: 254218)
[PASS] testValidProof() (gas: 254171)
Suite result: ok. 5 passed; 0 failed; 0 skipped; finished in 458.95ms (468.58ms CPU time)
```

| Test | Gas |
|------|-----|
| `testValidProof` | 254,171 |
| `testInvalidProof_WrongA` | 254,190 |
| `testInvalidProof_WrongC` | 254,234 |
| `testInvalidProof_WrongX` | 254,218 |
| `testFuzzGas` (256 runs) | mean: 261,025 / median: 261,653 |

The ecPairing precompile (~181k) dominates the cost. The remaining ~73k covers 3x ecMul, 2x ecAdd, payload encoding, and storage reads.

## Build

```shell
forge build
```
