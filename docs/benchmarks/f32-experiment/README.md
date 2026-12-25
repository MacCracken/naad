# The f32 experiment

The measurement behind [ADR-0008](../../adr/0008-the-dsp-core-stays-f64.md), run on cyrius
6.7.18 and rustc 1.99.1 on an AMD Ryzen 7 5800H, interleaved, best of 7, on a quiet
machine. Every Cyrius variant reproduces the same bits as its Rust twin of the same width.

| Scalar biquad, ns/sample | f64 | f32 |
|---|---:|---:|
| naad today: accessors, one call per sample | 22.7 | |
| Cyrius: typed fields and operators, one call per sample | 18.3 | 18.3 |
| Cyrius: one loop in locals | 9.5 | 9.5 |
| Rust: one call per sample | 6.3 | 6.5 |
| Rust: one loop | 2.8 | 2.8 |

| 64-filter bank, ns per filter per sample | f64 | f32 |
|---|---:|---:|
| Cyrius scalar | 10.5 | |
| Cyrius SSE (2 / 4 lanes) | 4.5 | 4.2 |
| Cyrius AVX2 (4 / 8 lanes) | 3.2 | 2.6 |
| Cyrius AVX2, kernel only | 2.0 | 1.4 |
| Rust, autovectorised, native | 0.41 | 0.34 |

| Other paths, ns | f64 | f32 |
|---|---:|---:|
| `sin` | 17.1 | 19.6 |
| `exp` | 11.1 | 21.4 |
| Delay line past the L2 cache, 1 M samples | 3.6 | 3.7 |

## Again on cyrius 6.7.24

The scalar rows, measured again on 2026-12-24 with naad 2.3.6: cycles per sample from the
CPU's counter, best of 25, alternating the two compilers. The machine was the same and
busy, so these are cycles rather than nanoseconds, and rustc was 1.100.1. The bits are the
same on both compilers.

| Scalar biquad, cycles/sample | 6.7.18 f64 | 6.7.18 f32 | 6.7.24 f64 | 6.7.24 f32 | Rust f64 | Rust f32 |
|---|---:|---:|---:|---:|---:|---:|
| naad: accessors, one call per sample | 141.0 | | 58.4 | | | |
| typed, one call per sample | 122.2 | 119.1 | 76.9 | 71.9 | 27.3 | 28.3 |
| one loop | 51.1 | 51.3 | 27.5 | 27.7 | 12.0 | 12.1 |

The first row is naad 2.3.5 on 6.7.18 and naad 2.3.6 on 6.7.24, so it holds both the
compiler's gain and naad's own. The other rows are the same source on both. The bank and
the other paths were not measured again.

## Running it

To run it, copy `biquad.cyr` and `kernels.cyr` beside a tree holding `lib/` and `dist/`, and
build them with `cyrius build`. Each takes a variant number and a sample count. `biquad.rs`
is the Rust twin, built `--release` for the scalar rows and with `-C target-cpu=native`
for the bank rows. Time each variant with its sample count, and subtract a run at 0.
