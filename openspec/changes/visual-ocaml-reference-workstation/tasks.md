# Implementation Plan: Visual OCaml Reference Workstation

## Overview

Land the smallest renderer-backed workstation slice by adding explicit render
stages, a deterministic reference CPU renderer, and a shell surface that uses
those stages end to end.

## Task List

### Phase 1: Spec And Tests

- [x] Task 1: Define the reference workstation change in `openspec/`.
  - Acceptance: audited carryovers, scope, and success criteria are explicit
  - Verify: read `proposal.md`, `spec.md`, and `tasks.md`

- [x] Task 2: Add failing tests for staged pipeline output and rendered shell
  behavior.
  - Acceptance: tests describe deterministic stage counts and rendered shell
    lines
  - Verify: `opam exec -- dune test`

### Phase 2: Pipeline

- [x] Task 3: Add explicit pure pipeline stages to the public OCaml API.
  - Acceptance: a frame can produce layout boxes, render commands, and batches
  - Verify: `opam exec -- dune build` and `opam exec -- dune test`

- [x] Task 4: Add a reference CPU renderer for terminal-oriented output.
  - Acceptance: rendered lines are deterministic and derived from the staged
    pipeline
  - Verify: `opam exec -- dune test`

### Phase 3: Workstation Shell

- [x] Task 5: Replace the bespoke ladder shell output with a workstation shell
  rendered from scene data.
  - Acceptance: the shell shows ladder data plus pipeline diagnostics through
    one render path
  - Verify: `opam exec -- dune exec ./bin/smoke_test.exe`

### Checkpoint: Application Slice

- [x] Build succeeds
- [x] Tests pass
- [x] Smoke test output comes from the reference pipeline

## Deferred

- Native GPU backends
- Zig FFI
- Live data ingestion
