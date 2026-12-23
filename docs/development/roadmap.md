# naad — Roadmap

> What to do next, in order, and what each waiting item waits for. Live state is in
> [`state.md`](state.md), shipped work in the [CHANGELOG](../../CHANGELOG.md), and the
> reasons in [`docs/adr/`](../adr/). The port from Rust is complete; its per-module
> ledger is a closed record at [`port-audit.md`](port-audit.md).

**Build and test:** `cyrius deps`, `cyrius build src/main.cyr build/naad`,
`cyrius test`, `cyrius audit` (format, lint, docs, tests, benchmarks), `cyrius fuzz`,
`cyrius deny src/main.cyr`, `cyrius distlib --check`. When more than one agent works
here, put `flock <scratch>/naad-build.lock` before each, because they all resolve
dependencies again. Check format with `cyrius fmt <file> --check`: without the option it
rewrites the file.

**Rules a change must meet.** `CLAUDE.md` has them. The one that decides most here: the
bar is what the Rust original does, bit for bit where a test says so, and a difference
needs an ADR.

## Start here

### 1. Make the per-sample filter and noise as cheap as the block loops

- [ ] **Wrong today.** Two calls cost far more for one sample than their own block forms
  do, in retired instructions (naad 2.3.5, cyrius 6.7.18, 2026-11-16):

  | Call | One sample at a time | Its block form, per sample |
  |---|---:|---:|
  | `filter_biquad_process_sample` | 335 | 195 |
  | `noise_next_sample`, white | 240 | 130 |

  svara cannot use the block forms: it feeds each output sample back into the next. In a
  scratch copy of svara the change below took its full chain to 0.947 of its
  instructions and its glottal source to 0.911, with byte-identical output. No listener
  will notice, since svara is already about 150 times faster than real time, but it
  closes svara's oldest blocked item. All the measurements are in
  `docs/development/issues/2026-11-16-per-sample-biquad-and-noise-cost-more-than-their-block-loops.md`.
- **Approach.** Write the two bodies the way the block loops are written: fields read
  once at fixed offsets, the denormal test inline, the noise steps inline instead of
  three calls deep. [ADR-0009](../adr/0009-block-forms-are-a-second-copy.md) keeps the
  per-sample path as the reference, so no bit may change.
- **First step.** Run the issue's script from the root. It needs python3, and
  `kernel.perf_event_paranoid` at 2 or lower. It exits 1 today:

  ```sh
  bash docs/development/issues/repros/2026-11-16-per-sample-biquad-and-noise-cost-more-than-their-block-loops.sh
  ```

  Then change `filter_biquad_process_sample` (`src/filter.cyr`) and `noise_next_sample`
  (`src/noise.cyr`). About 26 of the biquad's instructions were the price of derived
  accessors, which cyrius removed in 6.7.23, so measure on the pin you ship with and say
  which it was.
- **Done when** the script exits 0, every suite passes with `tests/buffer_forms.tcyr`
  still finding both forms identical, svara's 14-section sweep is byte-identical against
  the new bundle, and the issue is archived. svara takes it by raising its naad tag.

### 2. Retire `rust-old/`

- [ ] **Why now.** The Rust original (13,465 lines) stays in the tree until the
  consumers are green on the port. That gate is nearly met. On 2026-12-22 all six pin
  naad 2.3.5 and cyrius 6.7.18 in their manifests: dhvani 2.11.3, garjan 2.8.0, ghurni
  2.8.0, svara 3.14.0, nidhi 2.3.0 and prani 2.3.3. Their suites were not run for this
  list.
- **Approach.** As svara and shabdakosh did: the tree goes, and the last tag that holds
  it is where a parity question is asked (`git show <tag>:rust-old/<path>`). Comments
  and guides that cite the Rust files then name that tag.
- **First step.** Move "Known defects in `rust-old/`" from `state.md` into a retirement
  record, as an ADR. It has one entry today, the reverb tail that
  `ConvolutionReverb::process_block` cuts off
  ([ADR-0003](../adr/0003-convolution-block-path-streams.md)). Without it the port's
  difference would have its reason only in the history.
- **Done when** the record is in, the suites of the six consumers have been run once
  more against the bundle, no test or script reads `rust-old/`, and the maintainer has
  agreed. The removal is the maintainer's to make.

## Waiting

### Open gates

- [ ] **SIMD filter banks.** Waits for a consumer with a measured shortfall, and for an
  agreement with dhvani, which owns SIMD dispatch. A 64-filter bank goes from 10.5 to
  3.2 ns per filter with `f64v256_*` in structure-of-arrays form: 3.3 times, without a
  change of width.
- [ ] **The compiler.** Waits for cyrius. 9.5 ns against Rust's 2.8 ns on the same loop
  is code generation, the largest single factor left. Measure again when the pin moves
  to 6.7.23 or later.

### Downstream

- [ ] **Buffer forms in the consumers.** Waits for each consumer to do it. Most of the
  gain of the 2.3.3 block loops is there (reverb 2.6 times, delay 2.6 to 3.6 times, eq
  2.3 times), and a render loop written per sample gets none of it. On 2026-12-22 only
  garjan calls one of naad's (`filter_biquad_process_buffer`, in `src/weather.cyr`).
- [ ] **What naad still owes a consumer.** Building and testing against naad is what
  finds the gaps its own suites cannot. A consumer that finds one files it in
  `docs/development/issues/`; the item above is the only one open. Their pins are in
  "Retire `rust-old/`", and their state is in their own repositories.

## Looked at and not worth it

- **Moving the DSP core to f32.** Filed by prani on 2026-08-31, measured and closed by
  its own rule. On `filter_biquad_process_sample` it buys 0 %, in Cyrius and in Rust.
  Eight SIMD lanes against four buy 18 % in all, a delay line is no faster, and f32
  `sin` and `exp` are 15 % and 93 % slower. What staying f64 gives up is exact parity
  with the oracle. [ADR-0008](../adr/0008-the-dsp-core-stays-f64.md) has the argument,
  and what would reopen it, and
  [`docs/benchmarks/f32-experiment/`](../benchmarks/f32-experiment/README.md) the
  numbers. svara and prani need not convert on naad's account.
- **Prefixing the constants that already carry a family name** (`WAVEFORM_*`, `NOISE_*`,
  `MODULATION_LFO_*`): no name collides with any sibling, so it buys longer names and no
  safety. Looked at in 2.2.0.

## Out of scope

- New DSP features beyond the Rust surface — parity first, enhancements later. No
  consumer asks for any.
- SIMD/`f64v4` hot-path vectorization (host `dhvani` owns SIMD dispatch).
- Migrating downstream consumers *for* them — naad's obligation is to be buildable and
  green against their port, not to do it.

## Small corrections to make

- `state.md`, "Consumers": it says six repos are "all on older pins" and points at a
  table that was measured against 2.3.2. All six pin 2.3.5 now. The "Coordinated
  consumer refresh" note under "In flight" is done for the same reason.
- `state.md`, "Deliberately deferred by 2.1.2": both entries were closed, the `ERR_*`
  prefix in 2.1.3 and the `fit_polynomial` limit in 2.2.0.
- `state.md`, "Carried forward": "Worth filing against ganita" was filed on 2026-08-23
  and fixed in ganita 1.2.2. naad no longer calls that function. "Broaden benchmarks
  (more hot paths) + capture a Rust-vs-Cyrius comparison" was never on this roadmap: the
  comparison has to be made before `rust-old/` goes, or be dropped with a reason.
- `CLAUDE.md` ("Milestones through v1.0") and `README.md` ("milestones") describe this
  file as it was. It holds open work.
