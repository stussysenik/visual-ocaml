# Spec: Visual OCaml Multi-Surface Workstation

## Objective

Grow the ladder shell from a ladder-plus-inspector prototype into a deterministic
multi-surface workstation by adding a summary widget and a recent-actions
surface that stay inside the current pure scene pipeline.

This workstation slice is also a bridge contract: the same model and scene
should remain usable later for live operation, replay, diagnostics, and
explainer tooling without rewriting the application surface for each context.

## Commands

- Build: `opam exec -- dune build`
- Test: `opam exec -- dune test`
- Replay smoke test: `opam exec -- dune exec ./bin/smoke_test.exe`

## Functional Requirements

### 1. Summary Widget

The workstation must expose a table-like summary widget that reports current
ladder state, including:

1. render mode
2. mid price
3. selected price
4. zoom
5. current status

The widget must be derived from the current model without side effects.

### 2. Recent Actions Surface

The workstation must expose a recent-actions surface that:

- records explicit ladder actions with timestamps
- keeps entries bounded to a small deterministic window
- renders the newest action first

### 3. Fuller Workstation Shell

The workstation shell must:

- keep the ladder as the primary surface
- add the summary widget and recent-actions surface beside the ladder
- keep inspector diagnostics visible in the same render path

### 4. Bridge Readiness

The workstation slice must make later tool-bridging plausible by:

- keeping operator, history, and diagnostics surfaces derived from shared model
  or frame data
- avoiding a separate bespoke path for replay or inspection-only views
- preserving deterministic output suitable for later replay and profiling hosts

## Boundaries

- Always: derive all workstation surfaces from pure model or frame data
- Always: keep the recent-actions window bounded and deterministic
- Never: introduce imperative host-managed UI state for these surfaces
- Never: widen this slice into profiling or backend implementation work

## Open Questions

1. Should a later table/grid abstraction become part of the public scene API, or
   should richer widgets stay as pure composition helpers until a stronger
   pattern emerges?
2. When profiling hooks land, should recent-actions history become part of a
   more general replay timeline surface?
3. What is the smallest host contract that cleanly bridges live workstations,
   replay, profiling, and explainer tools without overfitting to the ladder?
