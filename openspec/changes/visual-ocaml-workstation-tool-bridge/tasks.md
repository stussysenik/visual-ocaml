# Implementation Plan: Visual OCaml Workstation Tool Bridge

## Overview

Land the smallest bridge slice by making one workstation session contract public
and reusing it across live reporting and replay snapshots.

## Task List

### Phase 1: Spec And Tests

- [x] Task 1: Define the workstation bridge change in `openspec/`.
  - Acceptance: objective, scope, boundaries, and deferred items are explicit
  - Verify: read `proposal.md`, `spec.md`, and `tasks.md`

- [x] Task 2: Add failing tests for the shared session contract.
  - Acceptance: tests prove a store can emit named surfaces plus replay
    snapshots that carry the same session contract
  - Verify: `opam exec -- dune test`

### Phase 2: Public Bridge API

- [x] Task 3: Add a public session contract to `Prototype_ladder`.
  - Acceptance: callers can derive frame, screen, diagnostics, summary, and
    structured surfaces from one API
  - Verify: `opam exec -- dune build` and `opam exec -- dune test`

- [x] Task 4: Reuse the shared session contract in live reports and replay
  snapshots.
  - Acceptance: `report` and `replay_script` both flow through the same bridge
    contract
  - Verify: `opam exec -- dune exec ./bin/smoke_test.exe`

### Checkpoint: Bridge Slice

- [x] Build succeeds
- [x] Tests pass
- [x] Replay and live reporting share one workstation contract

## Deferred

- Profiling timers and trace export
- Backend-specific host integration
- Generalizing the bridge beyond the ladder prototype
