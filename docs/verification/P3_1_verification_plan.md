# P3.1 - Keccak / SHAKE Verification Plan

## 1. Verification Strategy

Theory -> RTL -> Testbench -> ModelSim ->
Waveform -> Quartus -> Timing -> Hardware.

## 2. Keccak Round

Check:
- Theta operation.
- Rho rotation offsets.
- Pi permutation positions.
- Chi bitwise nonlinear mapping.
- Iota round constants.

Compare against an independent reference.

## 3. Keccak-f[1600]

Check:
- All 24 rounds.
- Correct round ordering.
- Correct state and lane mapping.
- Correct busy / done sequencing.

## 4. SHAKE Known-Answer Tests

32-byte outputs, written in hexadecimal.

### SHAKE128 of empty message

7f9c2ba4e88f827d616045507605853e
d73b8093f6efbc88eb1a6eacfa66ef26

### SHAKE256 of empty message

46b9dd2b0ba88d13233b3feb743eeb2
43fcd52ea62b81b82b50c27646ed5762f

### SHAKE128 of "abc"

5881092dd818bf5cf8a3ddb793fbcba7
4097d5c526a6d35f97b83351940f2cc8

### SHAKE256 of "abc"

483366601360a8771c6863080cc4114d
8db44530f8f1e1ee4f94ea37e78b5739

## 5. Boundary Tests

SHAKE128 message lengths:
- 0, 167, 168, 169 bytes.

SHAKE256 message lengths:
- 0, 135, 136, 137 bytes.

Also test outputs longer than one rate block.

## 6. Rejection Sampling

GF(7):
- Accept 0 through 6.
- Reject 7.

GF(127):
- Accept 0 through 126.
- Reject 127.

GF(509):
- Accept 0 through 508.
- Reject 509 through 511.

Preserve accepted sample ordering.

## 7. PASS Criteria

- Exact equality with reference outputs.
- No unknown X/Z in checked output.
- Correct output-valid timing.
- No missing or duplicated output data.
- Report every test failure.

## 8. Evidence

Store:
- ModelSim log and waveform screenshots.
- Quartus synthesis resources.
- Timing results and limitations.
- Hardware test observations.

## 9. References

NIST FIPS 202.
NIST Example Values:
https://csrc.nist.gov/projects/cryptographic-standards-and-guidelines/example-values

CROSS Specification v2.2:
https://www.cross-crypto.com/CROSS_Specification_v2.2.pdf
