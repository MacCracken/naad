# 0011 — Exp and ln are correctly rounded

**Status**: Accepted
**Date**: 2026-12-31

## Context

kiran compared 47 sounds on x86_64, Windows and aarch64, and filed
[`2026-12-30-the-same-bits-on-arm`](../development/issues/archived/2026-12-30-the-same-bits-on-arm.md):
5 of them had other last digits on aarch64. The cause is two builtins. `f64_exp` and `f64_ln`
are x87 instructions on x86_64 and table-driven software elsewhere. Both keep within 1 ulp and
neither is correctly rounded, so now and then they land on different neighbours. The cyrius
guide says so, and offers no promise of equal bits.

Nothing else in naad does that. Over 1,009,154 samples and coefficients in 40 streams from every
generator, the only streams that differed between x86_64 and aarch64 were de-esser, compressor,
limiter, the Gaussian window, the dB and cent conversions and the time constants, all of which
go through one of the two. `f64_sin`, `f64_cos`, `f64_pow`, `f64_tan` and `f64_tanh` are the
same software on every target, and no product and sum are fused into one rounding.

It also makes a result depend on the toolchain. cyrius 6.7.21 replaced the aarch64 `f64_exp`,
and 2.3.6 had to list which of naad's streams moved for it.

## Decision

**naad calls `ganita_f64_exp_cr` and `ganita_f64_ln_cr` wherever it called `f64_exp` and
`f64_ln`**: 13 and 6 places, in ten modules. A correctly rounded result is one value, so it can
depend neither on the target nor on the release of the library that calculates it.

That includes the two places that run for every sample: the level in dB of the compressor, the
limiter, the gate and the de-esser, and the Gaussian window of a grain.

`scripts/target-bits-check.sh`, which CI runs, fails when `src/` calls a builtin whose bits
depend on the target: `f64_exp`, `f64_exp2`, `f64_ln`, `f64_log2` or `f64_atan`.

What goonj and hisab calculate for naad stays theirs. goonj calls both builtins for absorption,
air and room impulses. Four of its room reverbs, 80,000 samples, came out the same on both
targets, which is no promise.

## Consequences

- **Positive** — the 40 streams have the same bits on x86_64, Windows and aarch64.
- **Positive** — closer to the exact value on both. Against 80 decimal digits, x87 missed
  1 of about 4,000 time constants tried and the aarch64 software 1 of about 1,000, and 1 of
  about 18 logarithms. Now none can miss.
- **Negative, a changed sound on x86_64 too** — where x87 had missed. 19 of the 1,009,154 values
  move there, by 1.8e-15 of their stream's peak at the most, and 2,803 on aarch64, by 1.7e-15
  at the most. That is the last digit of an f64, some 260 dB below the f32 a consumer plays.
- **Negative** — a dB conversion takes about 90 cycles more. Cycles a sample on a Ryzen 7 5800H
  that was busy with other work (load 23), least of 25 runs, the bare loop's 25 taken off:

  | Path | before | now |
  |---|---:|---:|
  | `dynamics_compressor_process_sample` | 369 | 455 |
  | `dynamics_limiter_process_sample` | 350 | 439 |
  | `dynamics_noise_gate_process_sample` | 223 | 306 |
  | `eq_deesser_process_sample` | 765 | 870 |

  At 48 kHz, 90 cycles a sample are 0.13 % of one core at 3.2 GHz. A constructor pays about 100
  cycles more for each coefficient, once.
- **Neutral** — the suite holds each call site to values calculated outside naad, at arguments
  that x87 missed, that the aarch64 software missed, or both
  (`tests/portable_bits.tcyr`).

## Alternatives considered

- **The software of the other targets on x86_64 as well** (`_f64_exp_polyfill` and
  `_f64_ln_polyfill`, which the guide offers for this). Equal bits, and 15 to 45 cycles a sample
  less than the correctly rounded pair in the four paths above. But the guide keeps the right to
  change them from one cyrius to the next, as 6.7.21 did, and they are not exact. For less than
  0.1 % of a core that is a poor trade in naad, whose paths make one such call a sample.
- **Only what is calculated once per object**, as the issue proposes, with the builtins left in
  the per-sample paths. The compressor is where most differing values were outside the bare conversions (697), so
  the difference would have stayed where it shows most.
- **`ganita_f64_log10_cr` for the dB conversion.** One rounding less, but it would move the last
  digit of most conversions, on every target, for a question nobody asked.
