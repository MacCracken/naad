# naad — Current State

> Refreshed every release. CLAUDE.md is preferences/process/procedures
> (durable); this file is **state** (volatile).

## Version

`VERSION` at the repo root is the source of truth for the current number. The
entries below are the release record.

**2.3.9** — the constructors of the parts have a form that takes an `Allocator`,
`..._a(al, ...)`: noise, filters, delays, the smoother, the ADSR, the additive synth, all
oscillators, the LFO and the FM and ring modulators, `naad_vec_zeros` and `naad_vec_copy`
([ADR-0012](../adr/0012-parts-take-an-allocator.md)). A program can give their memory back with
an arena, also beside threads, and a refusal is `NAAD_ERR_ALLOCATION`. ghurni filed it for
kiran. No result moves, over 1,792,114 values. `osc_new` and the four that build on it now report
a refusal of their own block too, where they stopped. Everything else still takes `alloc()`.
The tests take `thread` from the stdlib (`[test] stdlib`), the bundle doesn't. Suite:
**44 suites / 3914 assertions**.

**2.3.8** — exp and ln are ganita's correctly rounded ones, in all 19 places, so naad's results
have the same bits on x86_64, Windows and aarch64
([ADR-0011](../adr/0011-exp-and-ln-are-correctly-rounded.md)). Measured over 1,009,154 values
in 40 streams, 19 move on x86_64 and 2,803 on aarch64, by at most 1.8e-15 of a stream's peak.
The compressor, limiter, gate and de-esser take about 90 cycles a sample more for it.
`scripts/target-bits-check.sh` keeps the builtins out, in CI. kiran's issue is archived. Suite:
**43 suites / 3582 assertions**.

**2.3.7** — `fit_polynomial` is now `naad_fit_polynomial`, because kimiya has a
`fit_polynomial` of its own with seven arguments, and kiran links both. The rest of the
bundle's code is 2.3.6's, line for line, so no result moves. No consumer calls the function.
CI's collision gate checks kimiya too, 16 siblings now. Suite: **42 suites / 3541
assertions**.

**2.3.6** — cyrius 6.7.18 -> **6.7.24**, hisab 3.5.0 -> **3.6.0**, goonj 2.3.2 ->
**2.4.0**, ganita 1.5.1 and sakshi 2.7.1 with the toolchain. **cyrius 6.7.23 is now the
floor for consumers**, measured, because hisab 3.6.0 returns `f32`. On x86_64, one sample
of the biquad takes 128 instructions where it took 335, and one of white noise 122 where it
took 240, which closes the issue svara filed against the per-sample paths. All 49 paths
measured there take fewer cycles than 2.3.5 on 6.7.18. The last digits of some results move,
none by naad's own change. hisab 3.6.0 moves the additive DCT and every transform of 2,048
points and up. The largest move found is 1.0e-14 of a stream's peak, in the DCT at 38
partials. On aarch64 alone, cyrius's new `f64_exp` moves the vocoder, compressor, limiter,
gate, binaural and Gaussian grains, and the largest move found is 2.3e-14, in the vocoder.
Neither is a limit. The dB table behind the compressor is static storage now: as a heap block
kept in a global, it was lost when an allocation scope opened before its first use was reset.
CI now fails on a build warning. Suite: **42 suites / 3537 assertions**.

**2.3.5** — a refused allocation now stops in the constructor that made the request,
everywhere outside ADR-0010's list. Five constructors kept an allocation without touching
it, so a refusal built an object that stopped at the null page on first use:
`mod_matrix_new`, `physical_moog_new`, `wavetable_morph_new`, `granular_new` and
`eq_parametric_new`. 2.3.4 listed the first three. The other two were found by a sweep of
all 69 constructors and builders, 793 single refusals, which now finds none in naad.
Refusals goonj tolerates in its room geometry give bit-identical output. No output,
public name or dependency moves, over 96,121 values and 975 hostile cases. The two issues
2.3.4 resolved are archived. Suite: **42 suites / 3498 assertions**.

**2.3.4** — hisab 3.4.1 -> **3.5.0**, goonj 2.3.1 -> **2.3.2**, cyrius stays **6.7.18** (its
newest tag), and sakshi 2.5.10 is a stdlib leaf now. Output on valid input is
byte-identical to 2.3.3 over 90,521 values, and 975 hostile cases match too. Consumers filed
two issues against 2.3.3, and both are closed. `power_spectrum` is now
`naad_power_spectrum`, because abaco 2.8.0 has one and dhvani links both. And
`noise_new`, `filter_biquad_with_gain`, `filter_svf_new`, `modulation_lfo_new` and
`naad_vec_zeros` report a refused allocation, `NAAD_ERR_ALLOCATION` (-6) or 0, where they
used to fault. That narrows ADR-0006 to everything else, and
[ADR-0010](../adr/0010-five-constructors-report-a-refused-allocation.md) draws the line.
`naad_vec_zeros` also stops wrapping `n * 8`, a heap overrun on a public function. The
collision gate now reads `public` declarations and enum members, which it had never matched,
and CI checks the bundle against all 15 siblings dhvani links. The consumer floor stays
cyrius 6.7.2, measured. Three constructors still build an object around a refused raw
allocation and stop at first use, unchanged since 2.3.3; see *Known* below. Suite:
**42 suites / 3500 assertions**.

**2.3.3** — the hot modules' buffer forms are real loops, the lever
[ADR-0008](../adr/0008-the-dsp-core-stays-f64.md) measured. Output is byte-identical to
2.3.2 over 94,731 values, and each form is bit-identical to its per-sample path, held there
by `tests/buffer_forms.tcyr` and 149 mutants. Reverb is 2.6x faster in a block, and the delay
paths 2.6x to 3.6x. Compressor, limiter and de-esser were tried and left alone: their cost
is `f64_ln`. Consumers gain by calling the forms, since per-sample paths did not change.
What a form owes and what is accepted is in
[ADR-0009](../adr/0009-block-forms-are-a-second-copy.md). Suite: **41 suites / 3365
assertions**.

**f32 question closed.** The roadmap's P0 is measured and downgraded by its own rule:
f32 buys 0% on `filter_biquad_process_sample`, in Cyrius and in Rust. The core stays f64,
and svara and prani need not convert on naad's account. See
[ADR-0008](../adr/0008-the-dsp-core-stays-f64.md).

**2.3.2** — P(-1) audit, hardening, optimization and refactor sweep. Audio on valid input
is byte-identical to 2.3.1 over 94,731 values, and all 47 generators agree with the
compiled Rust oracle on valid input. Of the audits' 50 findings, 45 are fixed and 5 are
accepted, and the review of the merged diff found 8 more; none was visible to the old
suite. The class that mattered most was ownership: the port kept
pointers Rust moves ([ADR-0005](../adr/0005-copy-at-the-ownership-boundary.md)). A refused
allocation is measured fail-stop
([ADR-0006](../adr/0006-refused-allocation-stops-at-the-null-page.md)), and what stays
different is listed in [ADR-0007](../adr/0007-hostile-input-gaps-we-accept.md), with the
rule that a value derived from public fields is not cached unless the read compares it.
Suite: **40 suites / 2861 assertions**.

**2.3.1** — cyrius 6.7.9 -> **6.7.18**, hisab 3.4.0 -> **3.4.1**, goonj 2.1.0 -> **2.3.1**,
sakshi 2.5.8 -> **2.5.10** (transitive), ganita 1.2.15. Each is its project's newest tag.
Output on valid input is byte-identical to 2.3.0, and the consumer floor stays 6.7.2. A
344-case hostile sweep of the goonj-backed wrappers found no new crash or hang, and 11
NaN or `Inf` results moved with goonj's hardening. It also found an older abort, now
fixed: `naad_room_reverb_new`, `naad_convolution_from_room` and `naad_binaural_new` refuse
a sample rate goonj would clamp, recorded in
[ADR-0004](../adr/0004-bound-delay-lengths-before-the-cast.md). Suite: **40 suites / 2418
assertions**.

**2.3.0** — cyrius 6.6.20 -> **6.7.9**, hisab 3.3.7 -> **3.4.0**, goonj 2.0.6 ->
**2.1.0**, sakshi 2.5.7 -> **2.5.8** (transitive), ganita 1.2.15. No source or test
change, and output is byte-identical to 2.2.5 over the 94,731-value sweep. The minor is
for consumers: **cyrius 6.7.2 is now the floor**, measured, because sakshi 2.5.8's
`const` syscall numbers need it. Suite: **40 suites / 2399 assertions**.

**2.2.5** — cyrius 6.6.3 -> **6.6.20**, hisab 2.22.1 -> **3.3.7**, goonj 2.0.4 ->
**2.0.6**, sakshi 2.5.1 -> **2.5.7** (transitive), ganita 1.2.14. hisab 3.3.7 and goonj
2.0.6 are the last of each on 6.6.x; their next tags need cyrius 6.7.x.

`f64_to` saturates from 6.6.8, so +Inf arrives at a cast as `INT64_MAX` rather than
`INT64_MIN`. That inverted the hazard the 2.1.3 sweep fixed: a floor-only length guard
is now the half bound. `reverb_new`, chorus, flanger and `detect_pitch_autocorr`
aborted and `physical_ks_pluck` hung on non-finite or overflowing input, **with the
whole suite green**. All are closed, plus goonj's FDN clamp, in
[ADR-0004](../adr/0004-bound-delay-lengths-before-the-cast.md). The eight hisab call
sites moved to `Result`, and `dist/naad.deps` is gone (see Dependencies). Output moved
by at most 1.5e-12 of peak over a 94,731-value old-against-new sweep, and that largest
move is the FFT block path getting 240 times closer to direct convolution. Suite:
**40 suites / 2399 assertions**.

**2.2.2** — `naad_convolution_process_block` now STREAMS. It wrote only the first
`block_len` samples of the convolution and discarded the rest -- the IR still
ringing -- truncating the reverb tail at every block boundary. The oracle does
the same (`.take(block_len)`, no tail state), so this was an inherited upstream
defect rather than a port defect; fixing it is a deliberate divergence, recorded
in [ADR 0003](../adr/0003-convolution-block-path-streams.md). Overlap-SAVE was
chosen over overlap-add because it needs no new state: the history it wants is
the previous `ir_len - 1` inputs, which is exactly the `input_buffer` ring
`process_sample` already maintains. So there are no new public symbols, no struct
change, no extra allocation, `fft_len` is unchanged, and the two entry points now
share one history and may be interleaved. Suite: **40 suites / 2355 assertions**.

**2.2.1** — accessor coverage: 182 untested public functions to **zero**.

The roadmap's largest remaining gate. Every one of naad's **440** public
functions is now referenced by a test; suite **579 → 2340 assertions** across 40
suites. Re-measure with the script in "Tests" below rather than trusting this
number.

Test-only release — the sole `src/` edit is a comment. The untested set was not
random: five of the eight functions documented in 2.1.3 were in it, and the
2.1.3 sweep found 16 defects in code the parity suite passed clean. Ported
suites inherit the oracle's *positive* cases, and Rust's types made most
negative cases unwritable, so whole families (all four FM algorithms, every
`*_process_buffer`, the four voice-steal modes, the ADSR state machine) had no
assertions behind them.

⚠ The design constraint was **not writing vacuous tests**, since this repo has
shipped one (an RT60 compared through `f64_to`, which truncates, so it held for
every value in (−1.0, 1.0) for three releases). Expectations were re-derived
from `rust-old/` independently rather than transcribed from what naad prints —
transcribing would freeze any existing bug in as "correct". Fixtures were chosen
to make values exact (11025 Hz at 44.1 kHz ⇒ a 0.25 phase step; 10 Hz sample
rates ⇒ 10-sample envelope stages; dyadic coefficients), which is what lets 1434
of the new assertions be raw-bit `assert_eq` rather than tolerance checks.

An independent audit pass swept every added assertion: **0** `f64_to`
comparisons, **0** tautologies, **0** buffer-by-return-code assertions, and all
155 new IEEE-754 hex constants decoded and verified against their comments. One
genuine vacuity was found and fixed — a flag-accumulator loop that would have
held vacuously on an empty goonj result.

Found while writing the tests and now documented in `src/granular.cyr`:
`granular_rem_euclid` returns `+0.0` where Rust returns `−0.0` for a negative
exact multiple. Inert (both feed `f64_floor` then `f64_to`, and `frac` is `+0.0`
either way) and deliberately not corrected — recorded as a tested contract
rather than an accident.

**2.2.0** — the namespace wave, and parity restored on `fit_polynomial`.

Everything 2.1.3 identified as real but not patch-safe. Three breaking renames,
one algorithm replacement that retires an ADR, two deletions, six new public
functions, and the CI gates that had been available but unenforced.

**`dist/naad.cyr` now collides with nothing.** Measured against all 126 sibling
bundles on this machine plus the pinned stdlib snapshot: zero shared top-level
symbols, `fn`/`var`/`const`/`struct` alike. There were five before this release
(`FILTER_LOWPASS`..`FILTER_NOTCH` against nidhi, `VOICE_NONE` against garjan) —
all with *identical values*, which is precisely why nothing misbehaved and why
nothing would have until one side renumbered. Re-measure with
`./scripts/symbol-collision-check.sh` plus any sibling bundles as arguments.

`fit_polynomial` no longer calls `ganita_mat_least_squares`, which materialised
a full `m × m` orthogonal Q that polynomial least-squares does not need. It ports
hisab 1.4.0's thin QR directly (Q is `m × n`) — 2.4 MB instead of 80 TB for a
degree-2 fit over 100 000 samples. The ADR-0001 cap is gone, large inputs succeed
as they do in Rust, and ADR-0001's residual allocation-failure hole goes with it.
⚠ Coefficients move in the last few ulps for every input that already worked;
that is why it needed a minor release. [ADR-0001](../adr/0001-fit-polynomial-sample-cap.md)
is superseded by [ADR-0002](../adr/0002-port-thin-qr-in-tree.md).

`tests/naad.fcyr` became a real fuzz harness — it was a stub that called one
function with a fixed string. ⚠ **Its first version was worthless and only
measuring caught it**: driving the enum id and the numeric parameters from one
loop index correlated them, so an out-of-range id only ever paired with an
already-invalid sample rate and never reached the id guard. Reverting all three
2.1.3 id guards produced a clean run. The sweeps are now separated and reverting
any of them fails the harness. 1273 checks.

CI now enforces `cyrius audit`, `cyrius deny` and `cyrius fuzz` alongside the
changelog, symbol-collision and bundle-freshness gates — possible only because
`cyrius audit` started exiting 0 in 2.1.3.

Suite: **40 suites / 579 assertions, 0 failed.**

**2.1.3** — P-1 hardening sweep, and the `ERR_*` → `NAAD_ERR_*` de-collision
the roadmap had carried since 2.1.1.

Four lenses swept `src/` (memory safety, numeric robustness, resource
discipline, API hygiene); every finding was adversarially re-derived before it
was believed. **16 code defects fixed, 3 reproducing as SIGSEGV.** Each fix is
pinned by a test verified to *fail* without it — every guard was reverted one at
a time and the suite re-run, 19 times.

⚠ **The 505-assertion parity suite passed all 16.** It had to: none of its
assertions passed an out-of-range enum id, a negative count, a NaN, or a
non-power-of-two buffer length. That is the whole shape of the finding set, and
it is the structural gap this release closes — the code was in better shape than
the tests were.

Two mechanical classes account for nearly all of it, both predictable from the
port's semantics:

1. **Rust `usize`/enum guarantees erased by Cyrius's signed `i64`.** Where the
   oracle types a parameter `usize`, `u32` or an enum, a bad value is
   unrepresentable in Rust, so the Rust body validates nothing — and a guard
   transliterated from it is only **half a bound**.
2. **`f64_to` truncating where Rust's `as` SATURATES.** `as usize` maps NaN and
   negatives to 0; `f64_to` overflows to `INT64_MIN`, which is neither `> MAX`
   nor `== 0`, so one-sided clamps written in the Rust idiom let it through.
   ⚠ `INT64_MIN % 1024 == 0`, so power-of-two buffers mask it entirely — which
   is exactly why the suite was green.

Headline fixes: `osc_new` accepted any integer waveform and returned a valid
pointer with a null noise generator (the most-used constructor in the library);
`bspline_eval_1d` had no `degree < 0` guard; `fit_polynomial` faulted at
`nx >= 5793` inside ganita's internal `nx × nx` Q. Four hot paths were leaking
against a bump allocator with no free — convolution `process_block` at
~147 MB/s. `filter_biquad`'s unclosed coefficient chain produced a permanently
NaN filter, and an unvalidated LFO shape produced frozen DC: both wrong audio
with no crash and no error.

The `fit_polynomial` cap is a **deliberate divergence**, shipped with
[ADR-0001](../adr/0001-fit-polynomial-sample-cap.md) — the repo's first ADR.
hisab 1.4.0 used a thin QR and succeeds at every `nx`; verified by reading the
crate the oracle's `Cargo.lock` pins.

`cyrius audit` **exits 0 for the first time**: fmt, lint, docs, tests and bench
all clean. Suite: **40 suites / 557 assertions, 0 failed** (+52).

New guards against recurrence: `tests/hardening.tcyr` (41 negative-input
assertions, isolated because most abort the process pre-fix),
`tests/allocbudget.tcyr` (11 `alloc_used()` budgets — the first thing in the
repo to pin the "0 bytes/sample" claim the docs had carried since 2.1.0), and
`scripts/symbol-collision-check.sh` wired into CI alongside a bundle-freshness
gate.

**2.1.2** — toolchain + dependency bump, and the two divergences it exposed.
Four coordinated version moves: the Cyrius pin `6.3.19 → 6.5.35`, `hisab
2.6.7 → 2.11.2`, `goonj 2.0.0 → 2.0.4` (goonj 2.0.4 itself pins hisab 2.11.2,
so the two agree), and `sakshi 2.4.2 → 2.4.11` arriving transitively via hisab.
`cyrius deps` re-vendored `lib/`; every file there that the 6.5.35 snapshot
also ships is byte-identical to it (re-verify with
`for f in lib/*.cyr; do cmp -s "$f" ~/.cyrius/versions/$(grep -oP 'cyrius = "\K[^"]+' cyrius.cyml)/lib/$(basename "$f") || echo "$f"; done`
— only `lib/hisab.cyr` and `lib/goonj.cyr` are expected to print, since those
come from the git+tag deps, not the toolchain snapshot).

`dist/` was regenerated. `dist/naad.deps` had been **empty** — consumers were
never being told naad's stdlib requirements; it now carries all 15 stdlib
leaves the bundle needs (`grep -vc '^#' dist/naad.deps`).

Three code changes landed, each pinned by a test proven to discriminate:

- **Five acoustics guards widened** from `sample_rate == 0` to
  `sample_rate <= 0` (`src/acoustics_fdn.cyr:78`, `:228`,
  `src/acoustics_analysis.cyr:82`, `:126`, `src/acoustics_binaural.cyr:108`).
  The oracle types `sample_rate` as `u32`, so negatives are unrepresentable in
  Rust; the port widened it to signed `i64` and transliterated the guard
  verbatim. Worst case was an FDN reverb whose damping gains exceeded 1 and
  grew ~1000× per 48000 samples while the constructor reported success.
- **`fit_polynomial` null-check** in `src/dsp_spectral.cyr`: a `return` on a
  failed `ganita_mat_new`, plus a `degree < 0` guard. This is a real regression
  *introduced by this bump* — ganita 1.1.4 gave `ganita_mat_new` failure
  returns where it previously always handed back a usable header, and the null
  reached `ganita_mat_least_squares`, which dereferences it immediately. Proven
  by execution: removing both guards makes `tests/dsp_spectral.tcyr` exit 139
  (SIGSEGV).
- **12 `src/` files reformatted** by `cyrius fmt` for the 6.5.35 formatter. The
  reformatting is continuation-line indentation only: every fmt hunk changes no
  non-whitespace and is line-count-neutral. Nine of the twelve have
  whitespace-only diffs; the other three (`acoustics_analysis`,
  `acoustics_binaural`, `dsp_spectral`) also carry the code changes above, which
  is where their line counts move. The `cyrius audit` fmt gate is clean again.

Inherited behaviour change worth recording: **`ganita_f64_tanh` gained
saturation guards.** The guard in `lib/ganita.cyr` fires at `|x| > 20`, but the
*observable* delta starts at `|x| > ~709.78` and `±inf`, where the old path
returned NaN and the new one returns ±1.0 — measured, the guarded and unguarded
paths are bit-identical for every integer in `[20, 709]`, and the first
divergence is exactly `x = 710`. Affects
`soft_clip_tanh`, `effects_distortion_process_sample` under
`DISTORTION_SOFT_CLIP`, and `physical_moog_process_sample` (where the old NaN
persisted in filter state until reset). Rust's `tanh` saturates for all inputs
— `f32::tanh` in the first two, `f64::tanh` in the moog derivative
(`rust-old/src/synth/physical.rs:382`) — so this moved naad *toward* parity.

25 new assertions pin the tanh saturation contract, negative-sample-rate
rejection, `fit_polynomial`'s guards, DCT dispatch branch coverage, and the
naad/goonj error-code namespace. One vacuous assertion was de-vacuumed (it
compared through `f64_to`, which truncates, so it held for every RT60 in
`(-1.0, 1.0)`). Suite: **38 suites / 502 assertions, 0 failed.**

**2.1.1** — abaco↔naad namespace de-collision. abaco's `dsp` module and naad
both exported bare `amplitude_to_db` / `db_to_amplitude`; in Cyrius's flat
distlib namespace they collided, blocking dhvani from bundling both libs. Renamed
naad's two onto the `naad_` prefix (matching `naad_fdn_*` / `naad_analysis_*`):
`naad_amplitude_to_db` / `naad_db_to_amplitude`. `dist/naad.cyr` × `dist/abaco.cyr`
top-level symbol intersection: **2 → 0**. Pure rename, numerics unchanged (dsp_util
/ dynamics / eq suites green at the same counts). Reviewed and rejected taking an
abaco dependency: naad owns these primitives, and abaco's DSP formulas diverge
from the `rust-old/` oracle (window `N-1` vs `N`; pole vs `1-exp` EMA coeff).

**2.1.0** — post-port audit pass. The 2.0.0 Cyrius port (all 41 modules) is
complete; 2.1.0 is the first work-loop iteration: a deep multi-agent review
(correctness / memory-safety-security / performance / refactor, adversarially
verified vs `rust-old/`) confirmed 9 findings — all repaired. Highlights: two
real bugs fixed (dsp_spectral empty-input OOB/÷0; singular `fit_polynomial` NaN
coeffs) and per-sample heap allocations eliminated on 4 hot buffer paths
(filter/reverb/oscillator/acoustics_fdn — 0 bytes/sample, verified). The
13,465-line Rust source is frozen at `rust-old/` as the parity oracle.

## Toolchain

- **Cyrius pin**: `cyrius.cyml [package].cyrius` is the source of truth — read
  it rather than trusting a number copied into prose. (This line previously
  inlined `6.3.18`, which never matched the committed manifest.)
- **cyrius, hisab and goonj move together.** hisab and goonj each pin one exact cyrius, so
  read the tags' manifests before choosing a pin.
- **Moving a pin**: read `docs/development/ecosystem-migration.md` at the new cyrius
  tag, then `rm lib/*.cyr cyrius.lock; cyrius deps; cyrius deps --locked`, then
  `cyrius distlib`, and diff `lib/` against `~/.cyrius/versions/<pin>/lib`.
- Build: `cyrius build src/main.cyr build/naad`
- Test **everything**: bare `cyrius test` auto-discovers and runs every
  `tests/**/*.tcyr` (measured: 44 suites at 2.3.9). This is the only test step in
  `.github/workflows/ci.yml`.
- Test **one** suite: `cyrius test tests/<mod>.tcyr`. Both forms are real.
- **`cyrius fmt <file>.cyr` rewrites the file in place** and prints nothing.
  The non-destructive form is `cyrius fmt <file> --check`. There is no `-w`
  flag, whatever the `cyrius audit` hint text says.
- Quality commands (all verified against `cyrius help` at the current pin):
  `cyrius deps` · `cyrius build` · `cyrius test` · `cyrius fmt <f> --check` ·
  `cyrius lint <f>` · `cyrius doc --check <f>` · `cyrius vet src/main.cyr` ·
  `cyrius deny src/main.cyr` · `cyrius audit` · `cyrius bench <f.bcyr>` ·
  `cyrius fuzz` · `cyrius distlib` · `cyrius coverage`.
- **Parallel porting concurrency**: every `cyrius …` call re-resolves deps and
  races on `cyrius.lock` (verified: concurrent runs corrupt it). Serialize all
  toolchain calls behind `flock <scratch>/naad-build.lock cyrius …`.

## Dependencies

Both first-party deps are **git+tag pinned**; the exact resolved commits live
in `cyrius.lock`, which is the source of truth for what a build actually
consumed.

- **hisab** — `[deps.hisab]` in `cyrius.cyml`, git+tag, `modules =
  ["dist/hisab.cyr"]`. The symbols `src/` actually calls are `hvec3_new` /
  `HVec3_x`, `num_fft` / `num_ifft`, `num_dct` / `num_idct` and `calc_bspline`.
  (`f64_fmod` is the stdlib's, from `lib/math.cyr`, since hisab 3.6.0. The least-squares
  solver behind `naad_fit_polynomial` is naad's own thin QR since 2.2.0, ADR-0002. From
  `ganita` naad calls `f64_pow`, `f64_tan`, `f64_tanh` and, since 2.3.8, `ganita_f64_exp_cr`
  and `ganita_f64_ln_cr`.)
- **goonj** — `[deps.goonj]` in `cyrius.cyml`, git+tag, `modules =
  ["dist/goonj.cyr"]`. Acoustics engine consumed by the `acoustics_*` wrapper
  modules. Live and wired — it is *not* commented out.
- **sakshi** — not declared directly. It is a stdlib leaf (2.7.1) that goonj's
  `dist/goonj.deps` sidecar names, as it does `simd`. Through 2.3.3 it was a package hisab
  declared, with a commit row in `cyrius.lock`; hisab 3.4.2 dropped that. The vendored
  `lib/sakshi.cyr` is the same bytes either way, and byte-identical to the snapshot's.
- **goonj needs hisab >= 3.4.2 since its 2.3.2** (its BVH query calls `hisab_alloc_scope`).
- **Consumer floor: cyrius 6.7.23.** hisab 3.6.0 has functions that return `f32`, which
  6.7.22 and older refuse (`type 'f32' cannot be a fn return type`). Measured at 2.3.6 with
  a from-scratch consumer, hisab 3.6.0 and goonj 2.4.0: 6.7.23 and 6.7.24 build, run and
  pass the bundle suite; 6.7.2, 6.7.18, 6.7.21 and 6.7.22 fail at compile time. The floor
  was 6.7.2 from 2.3.0 through 2.3.5.
- **A refused allocation is fail-stop**, with these exceptions that report it:
  `noise_new`, `filter_biquad_with_gain`, `filter_svf_new`, `modulation_lfo_new` and
  `naad_vec_zeros` (ADR-0010); since 2.3.9 every form with `_a`, and `osc_new`, `subosc_new`,
  `hardsync_new`, `modulation_fm_new` and `modulation_ring_new` (ADR-0012). The rest is
  ADR-0006. Since 2.3.5 the stop is in the constructor that made the request, never at an
  object's first use. Storage a constructor keeps without touching goes through `_naad_alloc_or_stop`, `_naad_vec_new_or_stop` or
  `_naad_vec_zeros_or_stop`.
- **goonj ends the process on a refused allocation** at sizes that depend on input, with
  `goonj: allocation refused` (its ADR-0004, since 2.1.3).
- stdlib leaves are declared in `[deps].stdlib`. There is no `dist/naad.deps`:
  `cyrius distlib` 6.6.18 and later names only what the fold needs beyond its named
  deps, and hisab's and goonj's own `# Requires` blocks bring every leaf. Measured
  with a from-scratch consumer declaring only hisab, goonj and naad.

## Source

- Rust reference: 13,465 lines across 41 modules at `rust-old/` (frozen).
  ⚠ **The oracle is not bug-free — see "Known defects in `rust-old/`" below.**
  Read it as *what Rust did*, which is the parity bar, not as *what is correct*.
- Cyrius port: `src/main.cyr` (smoke) + per-module `src/*.cyr` (library,
  validated via `tests/*.tcyr`, not included by the smoke binary — same layout
  hisab/goonj use). Subdir modules (`synth/`, `oscillator/`, `acoustics/`) are
  flattened into `src/` with descriptive names.
- `[lib].modules` lists 39 entries against 40 files in `src/` — `src/main.cyr`
  is the smoke binary and is deliberately outside the bundle.

## Known defects in `rust-old/` — READ BEFORE RETIRING THE ORACLE

The parity bar is "matches what Rust did" (CLAUDE.md), and that is *not* the same
as "is correct". Where the two part company it is recorded here, so the eventual
port review that deletes `rust-old/` does not delete the evidence with it.

**When the folder is retired, this section must be carried into the retirement
record** — the same way ghurni handled it in
`docs/development/rust-old-retirement.md` when it dropped its own oracle in
2.0.4. A frozen oracle is recoverable from git; a *reason* is not, unless it was
written down.

### 1. `ConvolutionReverb::process_block` truncates the reverb tail

`rust-old/src/acoustics/convolution.rs` — **still live in the Rust source.**

```rust
for (i, o) in output.iter_mut().enumerate().take(block_len) {
    let wet = self.scratch_product[i].re as f32;
    *o = input[i] * dry + wet * self.mix;
}
```

The FFT route computes the full linear convolution, length
`ir_len + block_len - 1`, then `.take(block_len)` writes only the head and drops
the rest — which is the impulse response still ringing. There is no tail field on
the struct and nothing carries it forward, so **every block boundary truncates
the tail**: a discontinuity at the block rate, 86 Hz for 512-sample blocks. A
convolution reverb that restarts each block is not a convolution reverb.

Second, related: the FFT route never touches `position` / `input_buffer`, the
ring `process_sample` maintains, so the two entry points keep independent history
and cannot be interleaved on one object. Nothing in the Rust documents that.

Measured, 4-tap all-ones IR with one impulse then zeros, fully wet:

| | y[0] | y[1] | y[2] | y[3] |
|---|---|---|---|---|
| `process_sample` | 1 | 1 | 1 | 1 |
| `process_block` | 1 | 1−1ULP | **0** | **0** |

**The Cyrius port diverged and fixed it in 2.2.2** ([ADR
0003](../adr/0003-convolution-block-path-streams.md)), using overlap-save — which
needs no new state, because the history it wants is the previous `ir_len - 1`
inputs and that is exactly what the `input_buffer` ring already holds. So the two
sources now differ **on purpose** at this function.

Consequences for the port review:

- Do **not** "restore parity" here. `src/acoustics_convolution.cyr` is
  deliberately ahead of the oracle; the parity bar for this one function is
  ADR 0003 and the `process_block is continuous across block boundaries` group in
  `tests/acoustics_convolution.tcyr`, not `rust-old/`.
- The Rust bug is **unfixed upstream**. If that crate is ever revived or
  published, it carries the defect and should take this fix.
- Note *why* naad's own suite missed it for so long, because the shape recurs:
  `process_block_direct_matches_fft_path` compared the two paths and passed, but
  it runs **one block on a fresh object** — and one block is precisely the case
  where the truncating version is correct, since there is no earlier tail to
  carry. Any equivalence test between a streaming and a non-streaming path must
  span at least two calls.

## Consumers

Eight repos declare naad, all on cyrius 6.7.24 (2026-12-29). dhvani, garjan, ghurni, svara,
nidhi, prani and hoosh pin 2.3.6, and vansh pins 2.3.5. hoosh and vansh take it for svara.
None of them calls `fit_polynomial`, so 2.3.7 needs no change in any of them. kiran's port
links naad beside kimiya, which takes 2.3.7 or later. 2.3.8 needs no change either: a consumer
gets its bits by moving its pin. 2.3.9 only adds names. With it ghurni can drop its copies of
six constructors (its ADR-013), and garjan, svara and prani those they made the same day.

From 2.3.5, taking 2.3.6 means hisab 3.6.0, goonj 2.4.0 and cyrius 6.7.23 or later in the
same step. No public name or signature moved in 2.3.6, and svara 3.14.0's sweep is
byte-identical against its bundle on x86_64, over 558,719 values and its JSON. The consumers'
own suites were not run against it.

## Port progress

Per-module parity tracked in [`port-audit.md`](port-audit.md). Summary:

**41 / 41 modules ported — PORT COMPLETE** · **3914 assertions green across 44
suites**, covering **all 474 public fns** (0 untested; 68 `_`-prefixed internal
helpers are exercised through their public callers) · `dist/naad.cyr` bundle assembled and collision-audited to zero across
all **864** top-level symbols — `fn`, `var`, `const` and `struct` alike, against
hisab, goonj, sakshi, abaco and the whole pinned stdlib. The audit was fn-scoped
through 2.1.2, which is how the `ERR_*` `var` collision survived three releases;
`scripts/symbol-collision-check.sh` now enforces the wider scope in CI.
Re-measure rather than transcribing: `grep -cE '^(fn|var|const|struct) '
dist/naad.cyr`. Hot-path benchmarks captured; allocation budgets pinned by
`tests/allocbudget.tcyr`.

Re-measure rather than transcribing — the previous "443 fns / 463 assertions"
drifted precisely because they were hand-written:

```sh
grep -c '^fn ' dist/naad.cyr                       # top-level fns in the bundle
grep '^fn ' dist/naad.cyr | sed 's/(.*//' | sort -u | wc -l   # …and unique names
wc -l dist/naad.cyr                                # bundle size
# assertions + suites (the trailing `(` excludes the run-summary line)
cyrius test 2>&1 | grep -oP '^\d+(?= passed, \d+ failed \()' \
  | awk '{s+=$1} END {print "assertions:", s, "suites:", NR}'
```

The collision gate reads `fn`, `var`, `const`, `struct` and `enum` names, enum members
included, and CI runs it against the newest tag of 16 siblings: the 15 dhvani links, and
kimiya since 2.3.7.

| Layer | Modules | Status |
|-------|---------|--------|
| L0 base | error, dsp_util, dsp_spectral | ✅ |
| L0 leaves | panning, mod_matrix, tuning, voice, smoothing, delay, filter, noise, granular | ✅ |
| L1 | wavetable, dynamics, reverb, eq, envelope, additive, physical, formant, fm, vocoder, drum | ✅ |
| L2 | osc_core/unison/sub/sync | ✅ |
| L3 | modulation, effects, subtractive | ✅ |
| L-acoustics | base + ambisonics, directivity, room, binaural, convolution, fdn, analysis, coupled | ✅ |

Delivered in 6 dependency-ordered parallel workflow waves (Wave 1 leaves → Wave
2 L1 → Wave 3 oscillators+dynamics+fm → Wave 4 routing → Wave 5a/5b acoustics),
plus solo bites for the foundation (error, dsp_util), the dsp_spectral block, and
the wavetable morph. Each wave integrated + independently re-verified in main.

## Tests

One `tests/<module>.tcyr` suite per ported module, ported one-for-one from that
module's Rust `#[test]` blocks (serde round-trips + Display-string tests dropped
— no serde, integer codes). Bare `cyrius test` runs them all; `cyrius test
tests/<module>.tcyr` runs one.

`tests/bundle.tcyr` is the exception — it is not a per-module port but an
integration suite that includes `dist/naad.cyr` alongside `lib/hisab.cyr` and
`lib/goonj.cyr` to pin the bundle's behaviour in the real flat namespace,
including the naad/goonj error-code overlap.

`tests/buffer_forms.tcyr` is not per-module either: it holds every block loop to the
per-sample path it stands for, in raw bits. A change to a per-sample path has to reach its
form, and that suite is what says so
([ADR-0009](../adr/0009-block-forms-are-a-second-copy.md)).

`tests/portable_bits.tcyr` holds every coefficient that goes through exp or ln to a value
calculated outside naad, at arguments where x87 or the aarch64 software missed it
([ADR-0011](../adr/0011-exp-and-ln-are-correctly-rounded.md)). `cyrius test --aarch64` runs any
suite under qemu.

`tests/allocator.tcyr` runs every form with `_a` beside the plain one, out of bytes that
arrive full of 0x41: the same words and samples, nothing from `alloc()`, an error for every
request refused, and the same again after a thread has started
([ADR-0012](../adr/0012-parts-take-an-allocator.md)).

`tests/alloc_refused.tcyr` replaces the stdlib `alloc` with one that refuses chosen
requests, and holds the five constructors ADR-0010 names, and the five ADR-0012 added, to
`NAAD_ERR_ALLOCATION`. It also holds their callers to passing the code on. 21 constructor
cases, those behind the other `naad_vec_zeros` call sites, the five that kept untouched
storage and five that go through `_naad_or_stop`, must never report success with any one
request refused, with no exceptions since 2.3.5. Nothing else
in the suite may define `alloc`: cycc keeps the last definition for the whole unit.

## Benchmarks

`tests/hotpath.bcyr`, via `cyrius bench` (also run by `cyrius audit`). **These
numbers are host- and boot-dependent** — the harness measures the timer floor
per run and subtracts it per sample, and that floor moves with the clocksource.
Re-run rather than comparing against a transcribed figure. Most recent local run: 2.3.5 on
cyrius 6.7.18 and 2.3.6 on cyrius 6.7.24, alternated, best of 30, on a Ryzen 7 5800H that
was busy with other work. The nanoseconds are higher than on an idle machine, so read the
last column.

| Path | 2.3.5 | 2.3.6 | Ratio |
|------|------:|------:|------:|
| `osc_next_sample` (sine) | 91 ns | 52 ns | 0.57 |
| `filter_svf` lowpass | 48 ns | 25 ns | 0.52 |
| `filter_biquad` lowpass | 45 ns | 17 ns | 0.38 |
| `envelope_adsr` `next_value` | 25 ns | 13 ns | 0.52 |
| `noise` pink (Voss-McCartney) | 156 ns | 85 ns | 0.55 |
| `unison` (5 voices) | 371 ns | 258 ns | 0.70 |
| `subtractive` voice | 212 ns | 97 ns | 0.46 |
| `additive` (8 partials) | 865 ns | 475 ns | 0.55 |
| `reverb` | 1.46 µs | 0.80 µs | 0.55 |
| `moog` ladder | 3.28 µs | 1.88 µs | 0.57 |

The block rows are per block of 256 samples. The biquad row includes refilling the block.

| Path | 2.3.5 | 2.3.6 | Ratio | 2.3.6, per sample |
|------|------:|------:|------:|------:|
| biquad | 11.2 µs | 6.5 µs | 0.58 | 25 ns |
| osc (sine) | 21.8 µs | 11.9 µs | 0.55 | 47 ns |
| unison (5 voices) | 57.7 µs | 34.5 µs | 0.60 | 135 ns |
| additive (8 partials) | 189.1 µs | 98.3 µs | 0.52 | 384 ns |
| reverb | 124.0 µs | 74.8 µs | 0.60 | 292 ns |
| vocoder (16 bands) | 314.2 µs | 162.1 µs | 0.52 | 633 ns |

## Method

Foundation (error, dsp_util) ported solo to establish the template + prove the
toolchain. Remaining modules ported in **dependency-ordered parallel workflow
waves** (one agent per module, `flock`-serialized `cyrius test` to green),
integrated + independently re-verified in the main working tree. Modeled on
goonj's port ("six parallel workflows landed 30 of 37 modules").

## In flight

Nothing open in the port itself — 41 / 41 modules are done. The follow-ups
below are genuinely open; the scheduled view lives in
[`roadmap.md`](roadmap.md) under *Open gates*.

~~**Known, found at 2.3.4:** three constructors stop at first use when a kept raw
allocation is refused~~ — **fixed in 2.3.5**, along with two more the sweep found
(`granular_new`, `eq_parametric_new`). They stop in the constructor now, through
`_naad_alloc_or_stop` and `_naad_vec_new_or_stop`.

**Known limit, measured at 2.3.1:**

- **An IR below goonj's clamp still costs memory, and running out of it ends the process.**
  About 160 B per Hz of rate for room and convolution, about 18 B per Hz for binaural: a
  16 MHz room builds in 2.4 GiB, and a 32 MHz one fails under a 4 GiB limit. No lower bound
  than the clamp is set, by decision: it would refuse rates that work on a larger machine.

**Deferred by 2.1.2, both closed since:** the `ERR_*` → `NAAD_ERR_*` prefix pass in 2.1.3,
and the `fit_polynomial` `nx >= 5793` cliff in 2.2.0
([ADR-0002](../adr/0002-port-thin-qr-in-tree.md)).

**Closed in 2.1.3:** the 8 undocumented public fns (`cyrius audit` now exits 0),
the `ERR_*` prefix pass, and the missing gate for the top-level `var` collision
class (`scripts/symbol-collision-check.sh`, in CI, `fn`/`var`/`const`/`struct`
scoped — verified to fail when the 2.1.2 collision is reintroduced).

**Carried forward:**

- **Retiring `rust-old/`** — when the port review wraps and the folder is
  removed, carry "Known defects in `rust-old/`" (above) into the retirement
  record first. There is one entry today: `ConvolutionReverb::process_block`
  truncates the reverb tail and the Cyrius port deliberately diverges from it
  (ADR 0003). Deleting the oracle without that note would leave a divergence in
  the tree with its justification only in git history.

- ~~CI has no fmt / lint / deny / fuzz step~~ — **closed in 2.2.0.** CI now runs
  the changelog gate, `cyrius deps`, `cyrius build`, the symbol-collision and
  bundle-freshness gates, `cyrius audit`, `cyrius deny`, `cyrius fuzz` and
  `cyrius test`. (`cyrius fuzz` discovers `tests/*.fcyr`; no `fuzz/` directory
  is needed, which is what the earlier note got wrong.)
- ~~108 public fns have no caller outside their own definition~~ — **closed in
  2.2.1.** 0 of 440 public fns are untested. The families that had zero
  assertions (`unison_*`, `subosc_*`, `wavetable_osc_*`, `wavetable_morph_*`,
  `physical_*`, `modulation_lfo_*`, `hardsync_*`, `subtractive_*`, every
  `*_process_buffer`) are covered, as are all four FM algorithms, the four
  voice-steal modes and the ADSR state machine. 12 `_`-prefixed internal
  helpers remain unreferenced by design — they are exercised through their
  public callers. Re-measure rather than trusting the number: intersect `^fn `
  over `src/*.cyr` against the text of `tests/`.
- ~~`FILTER_*` and `VOICE_NONE` are unprefixed~~ — **closed in 2.2.0**, along
  with the six Tier-1 bare function names. Ecosystem-wide intersection is now
  zero. ~~The CI gate still only covers naad's own dependency bundles and the
  stdlib~~ — **closed in 2.3.4**, after abaco 2.8.0's `power_spectrum` showed what it
  missed. CI fetches the newest tag of the 15 siblings dhvani links
  (`scripts/fetch-sibling-bundles.sh`), and the gate reads `public` declarations and enum
  members, which it never had.
- ~~ADR-0001's residual hole~~ — **closed in 2.2.0** by the thin-QR port; naad
  no longer references `ganita_mat_*` at all. The upstream bug was filed against ganita
  on 2026-08-23 and is closed there too, in its 1.2.2.
- ~~`tuning_note_name` domain guard~~ and ~~zero-alloc siblings for ambisonics /
  binaural / panning~~ — **both closed in 2.2.0.**
- ~~Coordinated consumer refresh~~ — **done.** Every consumer pins 2.3.5, past the renames
  of 2.1.3, 2.2.0 and 2.3.4. The next one is under *Consumers* above.
- Broaden benchmarks (more hot paths). The Rust-vs-Cyrius comparison covers the biquad and
  the filter bank only
  ([`docs/benchmarks/f32-experiment/`](../benchmarks/f32-experiment/README.md)). Anything
  more has to be measured before `rust-old/` goes.
- Consumer-green: the six suites once more before `rust-old/` goes ([`roadmap.md`](roadmap.md)).
