# Memory that can be given back: constructors that take an Allocator

**Status:** open.
**Placement:** unpinned.
**Discovered:** 2026-12-31, while giving ghurni such constructors for kiran.
**Severity:** Low here. Medium for a program that runs for hours and has threads.
**Affects:** naad 2.3.8 and all before it.
**Needed by:** ghurni and garjan, for which kiran asked (`UPSTREAM(L33)` in kiran).

## Summary

Every constructor takes its memory from `alloc()`, which keeps it until the program ends. A game builds a synth for every engine and every fire that somebody comes near to. `alloc_push` can lead `alloc()` into an arena, but refuses for good once the program has started a thread.

ghurni takes an `Allocator` from its next release on. Its synths are made of naad's parts, so it has to build those itself: a second copy of six constructors, which a test holds to naad's.

## What would do

`..._a(al, ...)` beside the constructors, as the stdlib, hisab, shabda and shravan 2.12.8 have it, with `default_alloc()` behind the present names. When `al` has nothing left they would return `NAAD_ERR_ALLOCATION`, also where the present ones stop at the null page (ADR-0006). First the ones that are asked for:

- by ghurni: `noise_new`, `filter_biquad_new`, `osc_new`, `additive_new`, `delay_line_new`, `modulation_lfo_new`;
- by garjan: `noise_new`, `filter_biquad_new`, `filter_svf_new`, `modulation_lfo_new`;
- by both, below those: `naad_vec_zeros`.
