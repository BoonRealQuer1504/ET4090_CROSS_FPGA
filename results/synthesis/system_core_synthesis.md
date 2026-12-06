# P5.1 - System Core Quartus evaluation

Device: EP4CE115F29C7.
Target clock: 50 MHz, period 20 ns.
Host interfaces use virtual pins.

| Metric | Actual result | Requirement |
|---|---:|---|
| Logic Elements | 19,564/114,480 | Fits |
| M9Ks | 171/432 | Fits |
| Minimum reported Fmax / Restricted Fmax | 63.09 MHz | >= 50 MHz |
| Worst setup slack | 4.149 ns | >= 0 ns |
| Worst hold slack | 0.173 ns | >= 0 ns |

## Actual report excerpts

```text
; Total logic elements               ; 19,564 / 114,480 ( 17 % )                   ;
; Total registers                    ; 8119                                        ;
; Total memory bits                  ; 1,281,534 / 3,981,312 ( 32 % )              ;
; Embedded Multiplier 9-bit elements ; 1 / 532 ( < 1 % )                           ;
; Total logic elements                        ; 19,564 / 114,480 ( 17 % )      ;
; Total registers*                            ; 8,119 / 117,053 ( 7 % )        ;
; M9Ks                                        ; 171 / 432 ( 40 % )             ;
; Total block memory bits                     ; 1,281,534 / 3,981,312 ( 32 % ) ;
; Embedded Multiplier 9-bit elements          ; 1 / 532 ( < 1 % )              ;
; Total logic elements                        ; 19564 / 114480 ( 17 % ) ; 0 / 114480 ( 0 % )             ;
; Total registers                             ; 8119                    ; 0                              ;
; Embedded Multiplier 9-bit elements          ; 1 / 532 ( < 1 % )       ; 0 / 532 ( 0 % )                ;
; Total memory bits                           ; 1281534                 ; 0                              ;
; Embedded Multiplier 9-bit elements    ; 1           ; 2                   ; 532               ;
Info: Analyzing Slow 1200mV 85C Model
Info (332146): Worst-case setup slack is 4.149
Info (332146): Worst-case hold slack is 0.384
Info (332146): Worst-case recovery slack is 13.827
Info (332146): Worst-case removal slack is 4.977
Info (332146): Worst-case minimum pulse width slack is 9.416
Info: Analyzing Slow 1200mV 0C Model
Info (332146): Worst-case setup slack is 5.623
Info (332146): Worst-case hold slack is 0.337
Info (332146): Worst-case recovery slack is 14.391
Info (332146): Worst-case removal slack is 4.472
Info (332146): Worst-case minimum pulse width slack is 9.442
Info: Analyzing Fast 1200mV 0C Model
Info (332146): Worst-case setup slack is 12.170
Info (332146): Worst-case hold slack is 0.173
Info (332146): Worst-case recovery slack is 16.649
Info (332146): Worst-case removal slack is 2.541
Info (332146): Worst-case minimum pulse width slack is 9.197
Info (332102): Design is not fully constrained for setup requirements
Info (332102): Design is not fully constrained for hold requirements
```

## Open checks
- Verify one physical SHAKE/Keccak instance.
- Verify one Tree Memory Unit.
- Review critical warnings and unconstrained paths.
- Positive slack is not complete board-level timing sign-off.
- This is a subsystem evaluation.

Numerical timing gate: PASS.
