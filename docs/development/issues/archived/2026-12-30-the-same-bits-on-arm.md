# The same bits on ARM: `f64_exp` differs there in the last digit

**Status:** **RESOLVED in 2.3.8**, 2026-12-31 (see *Resolution* at the end).
**Placement:** 2.3.8.
**Discovered:** 2026-12-30, comparing 47 sounds on three targets in kiran (phase 7.1).
**Severity:** Low: nobody hears it. It keeps a program from comparing what it made by its bits.
**Affects:** naad 2.3.7 (tag `2.3.7`, also `main`), which calls `f64_exp` in 13 places.
**Needed by:** nobody urgently. kiran compares such sounds only on x86_64.

## Summary

Of 47 sounds that kiran makes with garjan, ghurni and naad, 42 have the same bits on x86_64 ELF, x86_64 PE and aarch64. Five differ on aarch64 in the last digit of an f64: rain at its strongest, thunder, two kinds of water, and footsteps on sand. All five go through `f64_exp`, which is another implementation there.

## What would do

`ganita_f64_exp_cr`, which is correctly rounded and so the same everywhere, for what is worked out once for a sound: coefficients, decays, lengths. It takes longer, which matters only where it is called for every sample.

## Resolution

Repaired in **2.3.8** ([ADR-0011](../../../adr/0011-exp-and-ln-are-correctly-rounded.md)). `f64_ln` had
the same fault and is replaced too. All 19 calls, 13 of exp and 6 of ln, take the correctly rounded
functions, those for every sample included: a compressor takes 455 cycles a sample, from 369.
40 streams from every generator, 1,009,154 values, have the same bits on x86_64, Windows and aarch64,
where 2,790 differed. 19 of them moved on x86_64, by at most 1.8e-15 of their stream's peak.
`tests/portable_bits.tcyr` holds each call site, and `scripts/target-bits-check.sh` keeps the
builtins from coming back.

garjan's own calls are its own issue. A program that takes both needs both releases.
