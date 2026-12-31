# Architecture Decision Records

Decisions about naad — what we chose, the context, and the consequences we accept. Use these when a future reader would reasonably ask *"why did we do it this way?"*

## Conventions

- **Filename**: `NNNN-kebab-case-title.md`, zero-padded to four digits. Never renumber.
- **One decision per ADR.** If a decision supersedes a prior one, add a new ADR and set the old one's status to `Superseded by NNNN`.
- **Status lifecycle**: `Proposed` → `Accepted` → (optionally) `Superseded` or `Deprecated`.
- Use [`template.md`](template.md) as the starting point.

## ADR vs. architecture note vs. guide

| Kind | Lives in | Answers |
|---|---|---|
| ADR | `docs/adr/` | *Why did we choose X over Y?* |
| Architecture note | `docs/architecture/` | *What non-obvious constraint is true about the code?* |
| Guide | `docs/guides/` | *How do I do X?* |

## Index

| ADR | Title | Status |
|---|---|---|
| [0001](0001-fit-polynomial-sample-cap.md) | `fit_polynomial` caps its sample count, diverging from the oracle | Superseded by 0002 |
| [0002](0002-port-thin-qr-in-tree.md) | Port hisab's thin QR into `fit_polynomial` rather than call ganita | Accepted |
| [0003](0003-convolution-block-path-streams.md) | Convolution's block path streams instead of truncating | Accepted |
| [0004](0004-bound-delay-lengths-before-the-cast.md) | Bound delay lengths in f64 before the cast | Accepted |
| [0005](0005-copy-at-the-ownership-boundary.md) | Copy at the ownership boundary | Accepted |
| [0006](0006-refused-allocation-stops-at-the-null-page.md) | A refused allocation stops at the null page | Accepted, narrowed by 0010 |
| [0007](0007-hostile-input-gaps-we-accept.md) | Hostile-input gaps we accept | Accepted |
| [0008](0008-the-dsp-core-stays-f64.md) | The DSP core stays f64 | Accepted |
| [0009](0009-block-forms-are-a-second-copy.md) | Block forms are a second copy, held to the per-sample bits | Accepted |
| [0010](0010-five-constructors-report-a-refused-allocation.md) | Five constructors report a refused allocation | Accepted (narrows 0006), extended by 0012 |
| [0011](0011-exp-and-ln-are-correctly-rounded.md) | Exp and ln are correctly rounded | Accepted |
| [0012](0012-parts-take-an-allocator.md) | Parts take an Allocator | Accepted (extends 0010) |
