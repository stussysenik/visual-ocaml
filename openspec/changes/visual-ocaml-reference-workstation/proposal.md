# Change: Visual OCaml Reference Workstation

## Objective

Turn the current foundation into a minimally real application slice by adding an
explicit staged render pipeline, a reference CPU renderer, and a small
workstation shell that renders through that pipeline instead of bypassing it
with hand-written ASCII output.

## Why Now

- The foundation change is complete, but it stops at symbolic scene and intent
  data.
- The README next steps call out a reference CPU renderer, explicit render
  stages, profiling hooks, and a workstation shell as the next missing layers.
- A renderer-backed shell is the smallest honest proof that the current scene
  model can power an application rather than just a deterministic prototype.

## Audit Of Related Finished Change

The completed `visual-ocaml-foundation` change left these items intentionally
deferred:

- reference CPU rendering for scene-to-pixels or scene-to-surface verification
- explicit staged pipeline boundaries for `layout`, `render_ir`, and
  `batch_plan`
- a workstation shell above the ladder prototype

This change picks those items up directly. Zig FFI and native GPU submission
remain deferred.

## In Scope

- Explicit pipeline stages exposed from the OCaml core:
  `scene -> layout -> render_ir -> batch_plan -> reference_cpu`
- Deterministic reference rendering to a terminal-oriented surface
- Pipeline diagnostics that report staged counts from one frame
- A workstation-style shell that combines the ladder with an inspector panel
- Tests proving deterministic staged output and rendered shell behavior

## Out Of Scope

- Zig FFI
- Native GPU backends
- Web host integration
- Live market data, network input, or ambient side effects

## Success Criteria

1. A consumer can derive staged pipeline data from a frame without hidden I/O.
2. A reference CPU renderer produces deterministic terminal output for the same
   frame.
3. The interactive shell renders from the scene pipeline rather than a separate
   bespoke ASCII representation.
4. The project still builds and tests cleanly through `dune`.

## Verification

- `opam exec -- dune build`
- `opam exec -- dune test`
- `opam exec -- dune exec ./bin/smoke_test.exe`
