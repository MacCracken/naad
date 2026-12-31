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

### 1. Retire `rust-old/`

- [ ] **Why now.** The Rust original (13,465 lines) stays in the tree until the
  consumers are green on the port. That gate is nearly met. On 2026-12-24 all six pin
  naad 2.3.5 and cyrius 6.7.18 in their manifests: dhvani 2.11.3, garjan 2.8.0, ghurni
  2.8.0, svara 3.14.0, nidhi 2.3.0 and prani 2.3.3. Their suites were not run for this
  list. hoosh 3.0.2 and vansh 0.2.0 pin 2.3.5 as well, for svara, and are on cyrius
  6.7.24.
- **Approach.** As svara and shabdakosh did: the tree goes, and the last tag that holds
  it is where a parity question is asked (`git show <tag>:rust-old/<path>`). Comments
  and guides that cite the Rust files then name that tag.
- **First step.** Move "Known defects in `rust-old/`" from `state.md` into a retirement
  record, as an ADR. It has one entry today, the reverb tail that
  `ConvolutionReverb::process_block` cuts off
  ([ADR-0003](../adr/0003-convolution-block-path-streams.md)). Without it the port's
  difference would have its reason only in the history.
- **Done when** the record is in, the suites of the six consumers have been run once
  more against the bundle, no test or script reads `rust-old/`, the speed comparison with
  Rust has been widened past the biquad and the filter bank or dropped with a reason, and
  the maintainer has agreed. The removal is the maintainer's to make.

## Waiting

### Open gates

- [ ] **SIMD filter banks.** Waits for a consumer with a measured shortfall, and for an
  agreement with dhvani, which owns SIMD dispatch. A 64-filter bank goes from 10.5 to
  3.2 ns per filter with `f64v256_*` in structure-of-arrays form (cyrius 6.7.18): 3.3
  times, without a change of width.
- [ ] **The compiler.** Waits for cyrius. The biquad in one loop takes 27.5 cycles a sample
  on 6.7.24 against Rust's 12.0 on the same machine, which is code generation, the largest
  single factor left. It took 51.1 on 6.7.18
  ([measurements](../benchmarks/f32-experiment/README.md)). cyrius's changelog for 6.7.23
  puts float locals kept in registers across statements in 6.8.0. Measure again when the
  pin moves there.

### Downstream

- [ ] **Buffer forms in the consumers.** Waits for each consumer to do it. Most of what
  a block saves is there: in cycles, on 2.3.6, reverb 2.8 times, comb 3.5 times, delay
  allpass 2.7 times and a four-band eq 1.7 times. A render loop written per sample gets
  none of it. On 2026-12-24 only garjan of the six calls one of naad's
  (`filter_biquad_process_buffer`, in `src/weather.cyr`).
- [ ] **What naad still owes a consumer.** Building and testing against naad is what
  finds the gaps its own suites cannot. A consumer that finds one files it in
  `docs/development/issues/`. None is open there. Their pins are in "Retire `rust-old/`",
  and their state is in their own repositories.
- [ ] **An `Allocator` for what is built of the parts.** Waits for a consumer. The parts take
  one since 2.3.9; reverb, effects, dynamics, EQ, drums, vocoder, formant, FM, physical models,
  wavetables, granular and acoustics still call `alloc()`
  ([ADR-0012](../adr/0012-parts-take-an-allocator.md)). nidhi builds its reverb, compressor
  and limiter from here, and would be the first to gain.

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
