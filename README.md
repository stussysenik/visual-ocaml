# Visual OCaml

Visual OCaml is a pure OCaml foundation for deterministic, dense interfaces.
It treats the screen as typed data first and rendering as a backend concern
second, so the same scene description can later target CPU reference renderers,
WebGPU hosts, or native GPU backends without changing the application model.
The long-term point is to improve trader-facing operator surfaces by making
state, replay, and diagnostics part of one shared runtime instead of separate
tooling silos.

The long-horizon direction lives in [VISION.md](./VISION.md). The current repo
focus is the smallest useful prototype that proves the architecture.

## Current Scope

- A typed scene graph for panels, text, and SDF-backed primitives
- An explicit staged pipeline for `layout`, `render_ir`, and `batch_plan`
- A deterministic reference CPU renderer for terminal-oriented verification
- A pure store/state-machine layer with explicit time and follow-up actions
- A semantic design system for dense enterprise interfaces
- Frame signatures and intent diagnostics for deterministic inspection
- A multi-surface workstation shell around the ladder prototype with replay,
  render-mode cycling, a summary widget, and recent action history
- A shared workstation session contract that packages rendered output,
  diagnostics, and structured surface snapshots for live, replay, and
  inspection consumers

## Commands

- Build: `opam exec -- dune build`
- Test: `opam exec -- dune test`
- Replay smoke test: `opam exec -- dune exec ./bin/smoke_test.exe`
- Interactive smoke test: `opam exec -- dune exec ./bin/interactive_smoke.exe`

## Prototype

The earliest product in the repo is `Visual_ocaml.Prototype_ladder`. It is not
a production workstation yet. It is now a deterministic shell rendered through
the reference CPU pipeline and exercises:

- pure updates
- selection movement
- mid-price nudging
- zoom changes
- render-mode cycling
- replay scripts
- bounded recent-action history
- frame diagnostics
- a shared workstation session artifact for live, replay, and inspection tools
- a table-like market summary widget
- explicit staged rendering

The terminal host accepts:

- `k` move selection up
- `j` move selection down
- `h` move mid price down
- `l` move mid price up
- `-` zoom out
- `+` zoom in
- `m` cycle render mode
- `r` reset
- `q` quit

## Example

```ocaml
open Visual_ocaml

let store = Prototype_ladder.create ()
let frame = Store.frame ~width:960 ~height:640 store
let diagnostics = Diagnostics.of_frame frame
```

## Principles

- Keep semantics pure and immutable in OCaml.
- Keep time and effects explicit.
- Keep CPU and GPU pipeline stages measurable.
- Use SDFs as the default spatial vocabulary for dense displays.
- Prefer accessible enterprise defaults over ad hoc styling.

## Next Steps

1. Generalize the current summary/history surfaces into reusable grid, table,
   and overlay widgets.
2. Extend the shared workstation session contract with profiling hooks and
   explainer-facing structure instead of adding separate tool paths.
3. Add profiling hooks inspired by `magic-trace` for native hosts.
4. Add a raster-oriented reference backend beside the terminal renderer.
5. Expand the workstation beyond the current ladder, summary, inspector, and
   recent-actions surfaces.
