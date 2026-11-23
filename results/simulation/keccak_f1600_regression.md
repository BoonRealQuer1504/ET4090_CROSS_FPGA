# CROSS Keccak-f\[1600] Regression Report

## 1\. Hardware and Tools

* Target FPGA: Cyclone IV E EP4CE115F29C7
* HDL: Verilog-2001
* Simulator: ModelSim Intel FPGA Starter 10.5b
* Architecture: 24 rounds, one round per clock

## 2\. Design Under Test

* rtl/keccak/cross\_keccak\_round.v
* rtl/keccak/cross\_keccak\_f1600.v

RTL unchanged from P3.2.

## 3\. Verification Files

* scripts/gen\_keccak\_vectors.py
* scripts/gen\_keccak\_round\_trace.py
* tb/keccak/tb\_cross\_keccak\_regression.v
* sim/scripts/run\_keccak\_regression.do

## 4\. Reference Method

Python reference cross-checked against four
standard SHAKE known-answer tests.

Six 1600-bit initial states are used:

* All-zero state
* Single-bit state
* Byte pattern state
* Three deterministic pseudorandom states

Expected outputs include all 24 intermediate
states for each initial state.

## 5\. Test Results

|Test|Expected|Status|
|-|-|-|
|Python SHAKE KAT cross-check|PASS|PASS|
|Six input vectors generated|6|PASS|
|Intermediate states generated|144|PASS|
|Six full permutation traces|PASS|PASS|
|Busy-start ignored|PASS|PASS|
|Reset during processing|PASS|PASS|
|Restart after reset|PASS|PASS|
|Done one-cycle pulse|PASS|PASS|
|Total round-state comparisons|168|PASS|

## 6\. Waveform Evidence

File:
results/evidence/keccak/keccak\_regression\_wave.png

Status: PENDING

## 7\. Current Result

P3.3 regression: PENDING

## 8\. Limitations

* This is RTL functional simulation.
* No Quartus synthesis or timing verification yet.
* Randomized inputs are deterministic test patterns,
not cryptographic random seeds.
* Round traces use the Python reference implementation;
official XKCP traces remain an additional check.
* SHAKE absorb/squeeze is not integrated yet.
* Physical board verification remains future work.

## 9\. References

* NIST FIPS 202, Section 3.
* CROSS paper 2025-1161.pdf, Section 3.4.
* XKCP Keccak-f\[1600] intermediate values:
https://github.com/XKCP/XKCP/blob/master/tests/TestVectors/KeccakF-1600-IntermediateValues.txt

