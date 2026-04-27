# Change: Visual OCaml Multi-Surface Workstation

## Objective

Extend the reference workstation into a more honest operator shell by adding a
table-like summary widget and a bounded recent-actions surface that are both
rendered from the same scene pipeline as the ladder.

This slice matters because trader-facing UI is the final abstraction layer
between system state and operator action. Better surfaces do not magically
create alpha, but they can improve decision quality, reduce avoidable workflow
friction, and make quantitative state easier to trust and inspect.

## Why Now

- The `visual-ocaml-reference-workstation` change proved the render pipeline can
  drive a shell, but the shell still behaves like a single-surface prototype
  with a thin inspector.
- The deferred next steps explicitly call for richer widgets and a fuller
  workstation before profiling and backend expansion.
- A summary table and action history panel are the smallest vertical slice that
  exercises coordinated multi-surface UI without widening into backend work.

## Audit Of Related Finished Change

The completed `visual-ocaml-reference-workstation` change intentionally left
these items deferred:

- richer widgets beyond stacked labels and bars
- a fuller workstation with multiple coordinated surfaces
- profiling hooks
- raster/native backend work

This change picks up the first two items directly. Profiling hooks and
raster/native backends remain deferred.

## In Scope

- A table-like summary widget derived from the ladder model
- A bounded recent-actions surface derived from explicit store updates
- A three-surface workstation shell that keeps the ladder primary
- Tests proving deterministic history and rendered workstation output
- A clearer bridge seed for later replay, profiling, and explainer surfaces

## Out Of Scope

- Stage timers or profiling/tracing APIs
- Raster-oriented reference rendering
- WebGPU/native host backends
- Live market data or host-side persistence

## Success Criteria

1. The workstation report includes a summary widget and recent-actions surface
   rendered through the reference CPU pipeline.
2. Ladder actions append deterministic history entries without introducing
   hidden effects.
3. The project still builds, tests, and replays cleanly through `dune`.

## Verification

- `opam exec -- dune build`
- `opam exec -- dune test`
- `opam exec -- dune exec ./bin/smoke_test.exe`
