# `filter_biquad_process_sample` and `noise_next_sample` cost far more per sample than their own block loops

**Status:** **RESOLVED in 2.3.6** (see *Resolution* at the end). Measured on naad 2.3.5 with cyrius 6.7.18 (x86_64 Linux ELF), 2026-11-16.
**Placement:** 2.3.6.
**Discovered:** 2026-11-16, by svara 3.8.6, while checking whether its tract could call naad's block forms (it can't).
**Severity:** Low (performance). Every value is right. A caller that has to go one sample at a time pays for the gap.
**Affects:** naad 2.3.3 (the release that made the block forms real loops) through 2.3.5.

## Summary

The per-sample paths each cost about 110 to 140 instructions a sample more than their own block forms:

| Call | per-sample call | its block form, per sample |
|---|---:|---:|
| `noise_next_sample`, white noise | 240 | 130 |
| `filter_biquad_process_sample` | 335 | 195 |

The per-sample figures also include about 20 instructions of the probe's own loop.

ADR-0009 says why the block forms are fast: fields read once, locals in the loop. It keeps the per-sample path as
the reference and leaves it as it was. That serves a caller that can work in blocks.

**svara can't.** Its tract feeds each output sample back into the next excitation (source-filter interaction). Its
subglottal resonator, a naad bandpass, sits inside that loop, and so does its nasal notch while the coupling is above
zero. Its glottal source draws one aspiration-noise sample per sample. Filling noise ahead would put the generator's
state ahead of the samples consumed, and svara's glottal save / restore reads that state. So svara calls both per
sample, on every sample it synthesizes.

## Reproduction

`repros/2026-11-16-per-sample-biquad-and-noise-cost-more-than-their-block-loops.sh`, run from naad's root, builds
`dist/naad.cyr` into a probe. It counts retired instructions with `perf_event_open`, from python3, and **exits 1
while either gap is 50 instructions or more**.

naad 2.3.5, cyrius 6.7.18, x86_64, 2026-11-16: exit 1, with the table above.

## Where the instructions go

### `filter_biquad_process_sample` (`src/filter.cyr:220`)

It reads seven fields and writes two through `#derive(accessors)`. On cyrius 6.7.18 an accessor is inlined but keeps a
jump: a getter costs 2 instructions more than `load64`, a setter 6 more than `store64`, about 26 a sample here. That is
filed as cyrius `docs/development/issues/2026-11-16-derived-accessor-costs-more-than-load-store.md`.

It also makes two calls to `flush_denormal` (`src/error.cyr:99`), which `#inline` declines because the body branches.
`_filter_biquad_run` (`src/filter.cyr:255`) writes the same test inline.

### `noise_next_sample` (`src/noise.cyr:86`)

White noise goes three calls deep: `noise_next_sample` → `noise_white` → `xorshift32_signed_f32` → `xorshift32`, with
an accessor read on the way. `noise_fill_buffer` runs the same steps on a local state.

## What it would give a per-sample caller

svara rebuilt the two functions in its own scratch probe, nothing else changed:
- the biquad on the block loop's body: fields at fixed offsets, the flush tests inline;
- white noise as the xorshift steps inline.

svara's whole observable output stayed byte-identical: 14 of 14 sweep sections, 558,721 values and its JSON. Its
retired instructions went to:

| svara probe | instructions |
|---|---:|
| glottal source, 2M samples | 0.911x |
| tract `process_sample`, 1M | 0.961x |
| the full chain, `synthesize_into` 500 × 1024 | 0.947x |
| phoneme /a/ × 100 | 0.951x |

Cycles were measured too, but under a host load near 8, so they are not quoted.

## Proposed fix

Write the per-sample path the way its block form's loop body is written:
- read the fields at fixed offsets, or into locals;
- inline the denormal test;
- generate white noise without the call chain.

ADR-0009's rule then holds in both directions: the form is bit-identical to calling the per-sample function once per
sample. `tests/buffer_forms.tcyr` already compares the two, so it would catch a drift either way.

If ADR-0009 means the per-sample path should stay the plain reference, a raw-pointer form would also do for svara's
noise:
- `noise_fill(self, ptr, n)`, which `noise_fill_buffer` already is inside, behind a vec;
- without a vec header, which svara cannot build without hand-building one.

That would not help the biquads, which sit inside svara's feedback loop.

## Consumer-side workaround

None shipped. svara could carry its own copies of these two functions, but that is the second copy ADR-0009 warns
against, owned by the wrong project. svara's roadmap marks the item blocked on this file.

## Resolution

Resolved in **2.3.6**, in two parts. The script above exits 0 on it. Instructions a sample:

| Call | 2.3.5, cyrius 6.7.18 | 2.3.5, cyrius 6.7.24 | 2.3.6, cyrius 6.7.24 | its block form in 2.3.6 |
|---|---:|---:|---:|---:|
| `noise_next_sample`, white noise | 240.0 | 148.0 | 122.0 | 85.1 |
| `filter_biquad_process_sample` | 335.0 | 170.0 | 128.0 | 101.1 |

- **The compiler did more than half.** Since cyrius 6.7.23 a derived accessor costs what `load64` and `store64` cost, so
  the fixed offsets proposed above are not needed and the code keeps its accessors. The gaps were still 63 and 69
  instructions after the move, so the script still failed.
- **naad did the rest.** `flush_denormal`, `xorshift32` and its two float forms, and `noise_white` are `#inline`.
  `filter_biquad_process_sample` stores each state word where it computes it, without a local between. `xorshift32`
  is written to fit the 64 tokens the compiler inlines, and CI fails on the warning it prints when a body is too long.
- **Pink noise keeps one call.** With the white step inlined into it, the pink block loop retired fewer instructions and
  took longer: 246 cycles a sample against 182 (Ryzen 7 5800H). It draws through `noise_white_noise_sample`.
- **No bits move.** 286,626 values are identical with and without the source change on the same toolchain and
  dependencies, `tests/buffer_forms.tcyr` finds both forms identical, and svara 3.14.0's sweep is byte-identical against
  the new bundle: 558,719 values and its JSON. Its 638 hostile cases give the same results too, but for 3 at a 3 GHz rate
  that ran into the sweep's time limit with both bundles.
- **What svara gets.** Its probes on cyrius 6.7.24, new bundle against the released one, retire 0.976x (glottal), 0.998x
  (tract), 0.992x (`synthesize_into`) and 0.993x (phoneme) of the instructions, and their cycles stay within the noise.
  The table under *What it would give* was measured on 6.7.18, where the accessors still cost more.
