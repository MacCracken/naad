# Security Policy

## Supported Versions

The current minor line and the most recent tagged release are supported. The
pre-2.0 tags are the original Rust line — preserved at `rust-old/` as the port's
parity oracle, never built, and not supported.

Two sources of truth, deliberately not copied into this file:

- **`VERSION`** at the repository root — what "current" is.
- **`git tag --sort=v:refname`** — what has actually shipped and can therefore
  receive a patch.

This is prose rather than a table because a pinned table is present-tense policy
with no as-of stamp, so it goes stale on the next release and nobody notices.
Both failure modes are already on the shelf: this file previously listed
`0.1.x` as the only supported line — a version that appears in `CHANGELOG.md`
but was never git-tagged, so it declared the shipping line unsupported and the
only supported line unpatchable — and, as of 2026-08, the sibling
[hisab](https://github.com/MacCracken/hisab) advertised `2.9.x (current)` in
its own table while its `VERSION` read `2.11.2`.

## Attack surface

naad is a library of pure DSP primitives. Outside `src/main.cyr` — the smoke
binary, which is deliberately not in the `[lib].modules` bundle — the sources
contain **no `syscall` and no I/O of any kind**: no sockets, no filesystem
access, no FFI, no parsing of untrusted container or file formats, not even a
diagnostic write to stderr. Every entry point takes numbers and in-memory
buffers and hands numbers and buffers back.

The realistic exposure is therefore **numeric input a consumer forwarded from
somewhere less trusted** — sample rates, buffer lengths and indices, polynomial
degrees, frequencies, times, RT60s and filter coefficients — reaching functions
that index buffers or convert `f64` to an integer. Non-finite (`NaN`, `±Inf`),
negative, and out-of-range parameters are the input class that matters.

Two porting hazards account for every defect found so far, and are the first
place to look. The 2.1.3 sweep found sixteen more instances of the same two
shapes — three of them reproducing as SIGSEGV — so treat them as the standing
checklist rather than as historical anecdotes:

- **A guard transliterated from the oracle can be half a bound.** The Rust
  original types many counts as unsigned, so negatives are unrepresentable and a
  bare `== 0` test really is a full check there. The Cyrius port widened those
  parameters to signed `i64` and carried the guards across verbatim. 2.1.2
  widened five `sample_rate == 0` guards to `sample_rate <= 0`
  (`src/acoustics_fdn.cyr`, `src/acoustics_analysis.cyr`,
  `src/acoustics_binaural.cyr`). The worst case was not a crash: an FDN reverb
  constructed with a negative sample rate **returned success** and computed
  damping gains above 1, so its output grew without bound while the constructor
  reported nothing wrong. A wrong answer under a success return code is treated
  as a security-relevant defect here, not as a numerics bug.

- **A stdlib constructor's failure return being stored through.** 2.1.2 also
  fixed a null-pointer dereference in `fit_polynomial` (`naad_fit_polynomial` since 2.3.7)
  (`src/dsp_spectral.cyr`): the stdlib matrix constructor gained failure returns
  where it had previously always yielded a usable header, and the null reached a
  least-squares call that dereferenced it immediately. A `degree < 0` guard was
  added on the same path. Until 2.2.0, `tests/dsp_spectral.tcyr` exited 139
  (SIGSEGV) with both taken out. Since then naad's own solver stands there, and
  it gives a negative degree the same empty answer with or without the guard.

A third hazard was added by the 2.1.3 sweep:

- **`f64_to` does not saturate the way Rust's `as` casts do.** `as usize` maps
  negatives to 0, and `f64_to` keeps them negative. Below cyrius 6.6.8 it also
  overflowed to `INT64_MIN`, which is neither `> MAX` nor `== 0`, so a one-sided
  clamp written in the Rust idiom let it straight through to an index. 2.1.3 fixed
  five such sites
  (`wavetable_read_interpolated`, both morph paths, `granular_next_sample`,
  `db_to_amplitude_lut`). ⚠ **`INT64_MIN % 1024 == 0`**, so a power-of-two
  buffer masks the defect entirely — and audio buffers are habitually
  power-of-two. A reproducer needs a non-power-of-two length.

  From 6.6.8 `f64_to` gives `INT64_MAX` on positive overflow, which inverts the
  hazard: a floor-only length guard is now the half bound. 2.2.5 closed the five
  paths this opened (`reverb_new`, chorus, flanger, `physical_ks_pluck`,
  `detect_pitch_autocorr`) and refuses rooms goonj would clamp. See
  [ADR-0004](docs/adr/0004-bound-delay-lengths-before-the-cast.md).

⚠ **An untrusted sample rate needs a bound of its own.** Room, convolution and binaural
impulse responses are sized from it. naad refuses a rate goonj would clamp, but below
that an IR costs about 160 B per Hz for room and convolution and about 18 B per Hz for
binaural, and running out of that memory ends the process. A 32 MHz room fails under a
4 GiB limit.

A refused allocation inside naad stops at the null page. That was measured at 2.3.2, not
assumed: all 926 faults across 638 refusal points and 450 zero-argument calls landed
there, with no silent wrong answer and no hang. See
[ADR-0006](docs/adr/0006-refused-allocation-stops-at-the-null-page.md). Since 2.3.4, five
constructors report the refusal instead: `noise_new`, `filter_biquad_with_gain`,
`filter_svf_new` and `modulation_lfo_new` return `NAAD_ERR_ALLOCATION`, and
`naad_vec_zeros` returns 0
([ADR-0010](docs/adr/0010-five-constructors-report-a-refused-allocation.md)). Since 2.3.5
every other refusal stops inside the constructor that made the request. Before that, five
constructors could build an object that stopped at its first sample instead. Since 2.3.9
the five that make an oscillator report it as well, and so does every form that takes an
Allocator, `..._a(al, ...)`
([ADR-0012](docs/adr/0012-parts-take-an-allocator.md)).

2.3.4 also closed a heap overrun in `naad_vec_zeros(n)`, which is public: `n * 8` was
never bounded, so `n = 2^61 + 1` allocated 8 bytes and zeroed 2^61 slots past them. It
now refuses any `n` outside `[0, VEC_CAP_MAX]`. Every naad caller already bounded its size.

2.1.3 also closed the largest availability issue: `lib/alloc.cyr` is a bump
allocator with **no individual free**, so a per-call allocation on a streaming
path is a permanent leak. `naad_convolution_process_block` was allocating three
FFT scratch buffers per block — about 147 MB/s of unreclaimable memory for a
0.5 s IR at 48 kHz, or ~8.6 GiB over a one-minute render. Three per-sample paths
leaked similarly. `tests/allocbudget.tcyr` now bounds them.

The memory-safety defect predating all of these is 2.1.0's out-of-bounds read in
`fft_magnitudes` / `power_spectrum` (`naad_power_spectrum` since 2.3.4): empty input fell through the FFT's
early-return into a scale loop that did a `load64` on a zero-byte allocation
with a `1/0 = +inf` scale factor.

`naad_fit_polynomial` (`fit_polynomial` until 2.3.7) has no sample cap since 2.2.0. Before
that it rejected inputs of about 5 800 samples or more, because the stdlib solver behind it
allocated an `nx × nx` matrix and never checked it. naad carries its own thin QR now, and
calls no solver of the stdlib's. See [ADR-0002](docs/adr/0002-port-thin-qr-in-tree.md).

What to expect from a report:

- **Memory safety is the top severity** — an out-of-bounds read or write, or a
  dereference of a constructor's failure return.
- **Rejecting bad input is a contract, not a nicety.** Degenerate values must
  produce an error code or a documented degenerate result — never a wild access,
  a hang, or a plausible-looking wrong answer.
- **Parity with `rust-old/` is the correctness bar.** A silent divergence from
  what the Rust original did is in scope even where both are memory-safe.
- **Out of scope**: resource use on inputs a consumer legitimately chose (a long
  render really does allocate a long render), and Cyrius's bump allocator not
  reclaiming within a run. Both are documented behaviour.

## Reporting

- Contact: **security@agnos.dev**
- Do not open a public issue, and do not post a working trigger in a public
  channel.
- Include a description, affected version, and reproduction steps.
- 48-hour acknowledgement SLA.
- 90-day coordinated disclosure.
