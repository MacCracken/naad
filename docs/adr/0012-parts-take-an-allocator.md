# 0012 — Parts take an Allocator

**Status**: Accepted (extends [0010](0010-five-constructors-report-a-refused-allocation.md))
**Date**: 2026-12-31

## Context

Every constructor took its memory from `alloc()`, which keeps it until the program ends. A game
builds a synth for each sound that somebody hears and has no use for it a moment later. kiran led
`alloc()` into an arena with `alloc_push` and reset that at the end of a sound. But `alloc_push`
refuses for good once the program has started a thread, by the stdlib's design, and kiran has a
job pool.

ghurni gave its synths constructors that take an `Allocator` in 2.8.2. They are made of naad's
parts, which only knew `alloc()`, so it had to build six of them itself, a second copy of each. It
filed [the issue](../development/issues/archived/2026-12-31-constructors-that-take-an-allocator.md)
here. garjan, svara and prani need the same.

## Decision

**The constructors of the parts have a form `..._a(al, ...)` that takes everything from the
Allocator `al`.** The name without `_a` calls it with `default_alloc()`. The stdlib, hisab,
shravan, ghurni and dhvani name theirs so.

- `error`: `naad_vec_zeros_a`, `naad_vec_copy_a`
- `noise`: `noise_new_a`
- `filter`: `filter_biquad_new_a`, `filter_biquad_with_gain_a`, `filter_svf_new_a`
- `modulation`: `modulation_lfo_new_a`, `modulation_lfo_from_waveform_a`, `modulation_fm_new_a`,
  `modulation_ring_new_a`
- `delay`: `delay_line_new_a`, `comb_filter_new_a`, `allpass_delay_new_a`
- `smoothing`: `smoothing_new_a`
- `envelope`: `envelope_adsr_new_a`, `envelope_adsr_with_sample_rate_a`
- `additive`: `additive_partial_new_a`, `additive_new_a`
- `osc_*`: `osc_new_a`, `subosc_new_a`, `hardsync_new_a`, `unison_new_a`

**A refused allocation is `NAAD_ERR_ALLOCATION` from each of them,** and 0 from the two that return
a vec. None of them ends the process.

**The plain names answer a refusal as before, with one change.** Those ADR-0010 names report it.
`delay_line_new`, `comb_filter_new`, `allpass_delay_new`, `additive_new`, `additive_partial_new`,
`smoothing_new`, both ADSR constructors, `unison_new` and `naad_vec_copy` stop at the null page,
through `_naad_or_stop`, since naad's own callers keep what they return without a check.
`osc_new`, `modulation_fm_new`, `modulation_ring_new`, `subosc_new` and `hardsync_new` could report
a refused part already and stopped only at their own block. They report both now.

**None of these parts takes memory later,** so none has to keep its Allocator, and no struct
changes.

## Consequences

- **Positive** — a program can give a part's memory back with the reset of an arena, whatever
  threads run. ghurni's copies can go once its pin moves here.
- **Positive** — no output changes: 1,792,114 values, from every constructor above and from
  fourteen generators built of them, have the bits of 2.3.8.
- **Negative** — each of these constructors has two names.
- **Negative** — nothing is freed one by one, and a constructor that is refused half way leaves
  what it had taken. The memory comes back with the reset, so an arena is what this is for.
- **Neutral** — what is built of the parts still takes `alloc()`: reverb, effects, dynamics, EQ,
  drums, vocoder, formant, FM, physical models, wavetables, granular, the subtractive voice, the
  other two envelopes, the modulation matrix, voices, tuning, the spectral functions and all of
  acoustics. So do `filter_svf_process_sample` and `unison_next_sample_stereo`, which make their
  result (each has a form that doesn't), and the two DCT functions of the additive synth, whose
  scratch is hisab's as well.

`tests/allocator.tcyr` holds each form to the plain one, word for word and sample for sample, out
of bytes that arrive full of 0x41, refuses each request in turn, and does it once more after a
thread has started.

## Alternatives considered

- **All 69 constructors at once.** Nobody has asked for the others, and those over goonj take
  goonj's memory too. With the parts done, each is a few lines when somebody does.
- **A global that holds the current Allocator.** Two threads that build at once would share it,
  which is what stops `alloc_push`.
- **Let every plain name report a refusal.** Their callers in naad would store the code as if it
  were the part. That is a sweep of its own, which ADR-0010 did not choose either.
