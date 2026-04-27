# Implementation Plan: Visual OCaml Multi-Surface Workstation

## Overview

Land the next workstation slice by making the shell genuinely multi-surface
through one summary widget and one bounded recent-actions surface.

## Task List

### Phase 1: Spec And Tests

- [x] Task 1: Define the multi-surface workstation change in `openspec/`.
  - Acceptance: scope, carryovers, and boundaries are explicit
  - Verify: read `proposal.md`, `spec.md`, and `tasks.md`

- [x] Task 2: Add failing tests for recent-actions history and rendered
  workstation surfaces.
  - Acceptance: tests prove bounded action history and shell output for the new
    surfaces
  - Verify: `opam exec -- dune test`

### Phase 2: Workstation Surfaces

- [x] Task 3: Extend the ladder model with deterministic recent-action history.
  - Acceptance: ladder actions append bounded entries as explicit model data
  - Verify: `opam exec -- dune build` and `opam exec -- dune test`

- [x] Task 4: Add a summary widget and recent-actions surface to the workstation
  shell.
  - Acceptance: the report shows ladder, summary, inspector, and recent-actions
    data through one render path
  - Verify: `opam exec -- dune exec ./bin/smoke_test.exe`

### Checkpoint: Application Slice

- [x] Build succeeds
- [x] Tests pass
- [x] Smoke test output comes from the expanded workstation shell

## Deferred

- Profiling hooks and trace integration
- Raster-oriented reference backend
- Native/WebGPU backend expansion
