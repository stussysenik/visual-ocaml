# Change: Visual OCaml Workstation Tool Bridge

## Objective

Make the workstation bridge explicit by introducing one shared session contract
 for the ladder prototype. The same store should be able to produce:

- a workstation frame for operator rendering
- deterministic diagnostics for inspection
- structured surface snapshots for replay and explainer tools

This matters because the repo thesis only becomes credible when live operation,
replay, and diagnostics stop being adjacent features and become different views
over the same application contract.

## Why Now

- The `visual-ocaml-multi-surface-workstation` change proved that the ladder,
  summary, inspector, and history panels can coexist in one shell.
- That change explicitly left a later bridge as the next serious step.
- The current code already has the right raw ingredients: explicit events, a
  pure store, replay scripts, deterministic frames, and diagnostics. What is
  missing is one public contract that packages those outputs for multiple tool
  contexts.

## Audit Of Related Finished Change

The completed `visual-ocaml-multi-surface-workstation` change left these items
partially addressed or deferred:

- a real bridge from workstation state into replay tooling
- a public contract for diagnostics and inspection consumers
- a cleaner path for explainer or research-facing tools

This change picks those up directly by making the bridge a first-class API.
Profiling hooks and host/backend expansion remain deferred.

## In Scope

- A public workstation session contract in the OCaml API
- Structured surface snapshots derived from the current ladder store
- Replay snapshots that carry the same session contract used by live inspection
- Tests proving the bridge stays deterministic and does not introduce bespoke
  replay-only rendering logic
- README and spec updates that make the bridge visible in repo direction

## Out Of Scope

- Profiling timers or trace export formats
- New renderer backends or host shells
- Live data ingestion or persistence
- A generalized multi-application bridge outside the prototype ladder

## Success Criteria

1. A caller can derive workstation screen output, structured surfaces, and
   diagnostics from one store through one public API.
2. Replay snapshots expose the same session contract instead of bespoke replay
   strings alone.
3. The project still builds and tests cleanly through `dune`.

## Verification

- `opam exec -- dune build`
- `opam exec -- dune test`
- `opam exec -- dune exec ./bin/smoke_test.exe`
