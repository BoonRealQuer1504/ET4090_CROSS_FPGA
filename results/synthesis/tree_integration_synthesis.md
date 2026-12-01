# P4.EVAL - Integrated Tree Unit

## Architecture

- Seed Tree Controller
- Merkle Tree Controller
- Tree Disclosure Controller
- Transaction-level resource ownership
- One shared SHAKE/Keccak instance
- One dual-bank Memory Unit

## Functional regression

| Test | Result |
|---|---|
| Seed Tree regression | PASS |
| Merkle Tree regression | PASS |
| Tree Disclosure regression | PASS |
| Disclosure transactions | 144/144 PASS |
| Invalid padding tests | 48/48 PASS |
| Ownership switching | PASS |
| Invalid owner rejection | PASS |
| Ownership reset recovery | PASS |

## Quartus compilation

Device: EP4CE115F29C7
Target clock: 50 MHz

```text
; Flow Status                        ; Successful - Wed Dec 02 00:04:08 2026       ;
```

## Resource usage

```text
; Total logic elements               ; 18,242 / 114,480 ( 16 % )                   ;
; Total registers                    ; 7800                                        ;
; Total memory bits                  ; 1,280,510 / 3,981,312 ( 32 % )              ;
; Embedded Multiplier 9-bit elements ; 0 / 532 ( 0 % )                             ;
; Total logic elements                        ; 18,242 / 114,480 ( 16 % )      ;
; Total registers*                            ; 7,800 / 117,053 ( 7 % )        ;
; M9Ks                                        ; 170 / 432 ( 39 % )             ;
; Embedded Multiplier 9-bit elements          ; 0 / 532 ( 0 % )                ;
; Total logic elements                        ; 18242 / 114480 ( 16 % ) ; 0 / 114480 ( 0 % )             ;
; Total registers                             ; 7800                    ; 0                              ;
; Embedded Multiplier 9-bit elements          ; 0 / 532 ( 0 % )         ; 0 / 532 ( 0 % )                ;
; Total memory bits                           ; 1280510                 ; 0                              ;
; Compilation Hierarchy Node                      ; Logic Cells ; Dedicated Logic Registers ; I/O Registers ; Memory Bits ; M9Ks ; DSP Elements ; DSP 9x9 ; DSP 18x18 ; Pins ; Virtual Pins ; LUT-Only LCs ; Register-Only LCs ; LUT/Register LCs ; Full Hierarchy Name                                                                                                                         ; Entity Name                ; Library Name ;
; Name                                                                                                                                ; Type ; Mode             ; Clock Mode   ; Port A Depth ; Port A Width ; Port B Depth ; Port B Width ; Port A Input Registers ; Port A Output Registers ; Port B Input Registers ; Port B Output Registers ; Size   ; Implementation Port A Depth ; Implementation Port A Width ; Implementation Port B Depth ; Implementation Port B Width ; Implementation Bits ; M9Ks ; MIF  ; Location                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                        ; Mixed Width RDW Mode ; Port A RDW Mode        ; Port B RDW Mode        ; ECC Mode ; ECC Pipeline Registers ; Fits in MLABs ;
```

## Timing analysis

```text
Info: Analyzing Slow 1200mV 85C Model
Info (332146): Worst-case setup slack is 4.371
Info (332146): Worst-case hold slack is 0.383
Info: Analyzing Slow 1200mV 0C Model
Info (332146): Worst-case setup slack is 5.429
Info (332146): Worst-case hold slack is 0.337
Info: Analyzing Fast 1200mV 0C Model
Info (332146): Worst-case setup slack is 12.187
Info (332146): Worst-case hold slack is 0.172
Info (332102): Design is not fully constrained for setup requirements
Info (332102): Design is not fully constrained for hold requirements
```


## Evaluation scope

This is a standalone synthesis and place-and-route
evaluation of the integrated Tree Unit.

Virtual pins represent internal host interfaces.

The ownership test exercises controller selection,
invalid configuration handling and reset recovery.

Functional reference regressions are performed
through the shared resource fabric.

Physical-board operation and complete signing and
verification interoperability are not established
by this evaluation alone.
