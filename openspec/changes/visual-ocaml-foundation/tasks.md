# Implementation Plan: Visual OCaml Foundation

## Overview

Land the smallest buildable vertical slice of the Visual OCaml standard:
documentation, design contract, pure scene DSL, and tests for determinism.

## Architecture Decisions

- Keep the renderer boundary out of scope for the first slice.
- Use semantic design tokens, not free-form style dictionaries.
- Emit backend-neutral render intents as the bridge to future Zig work.

## Task List

### Phase 1: Foundation

- [x] Task 1: Define the change in `openspec/` and capture boundaries.
  - Acceptance: scope, non-goals, and success criteria are explicit
  - Verify: read `proposal.md` and `spec.md`
  - Files: `openspec/changes/visual-ocaml-foundation/*`

- [x] Task 2: Define the visual contract in `DESIGN.md`.
  - Acceptance: semantic tokens and guiding principles are explicit
  - Verify: read `DESIGN.md`
  - Files: `DESIGN.md`

### Checkpoint: Contract

- [x] Commands are executable
- [x] OCaml package structure is buildable

### Phase 2: Pure Core

- [x] Task 3: Add a minimal OCaml library for scene, layout, theme, and SDF.
  - Acceptance: a consumer can express a dense view as pure typed data
  - Verify: `opam exec -- dune build`
  - Files: `src/*`, `dune-project`

- [x] Task 4: Add tests for determinism and basic safety constraints.
  - Acceptance: tests prove stable signatures, intent order, and input checks
  - Verify: `opam exec -- dune test`
  - Files: `test/*`

- [x] Task 5: Add a pure state-machine/store layer with explicit time and
  follow-up actions.
  - Acceptance: model updates are pure, effects are returned as data, and views
    derive from model state
  - Verify: `opam exec -- dune test`
  - Files: `src/*`, `test/*`, `README.md`

- [x] Task 6: Add the earliest meaningful interactive smoke test.
  - Acceptance: a deterministic ladder-style prototype exercises updates,
    replay, and render-mode changes
  - Verify: `opam exec -- dune test` and `opam exec -- dune exec ./bin/smoke_test.exe`
  - Files: `src/*`, `bin/*`, `test/*`

- [x] Task 7: Define the long-horizon vision for profiling, render modes, and
  safe design-system standards.
  - Acceptance: the repo has a durable architectural direction for CPU/GPU mode
    switching, profiling, and accessible enterprise UI defaults
  - Verify: read `VISION.md`, `DESIGN.md`, and `spec.md`
  - Files: `VISION.md`, `DESIGN.md`, `openspec/*`

### Checkpoint: Buildable Foundation

- [x] Build succeeds
- [x] Tests pass

## Risks and Mitigations

| Risk | Impact | Mitigation |
|------|--------|------------|
| Scene DSL grows into a pseudo-CSS system | High | Keep only semantic tokens and explicit ADTs |
| Backend needs leak into the core too early | High | Preserve intent IR as the only renderer boundary |
| Tooling drift on a blank repo | Medium | Pin build flow to `opam exec -- dune ...` |

## Open Questions

- When the Zig bridge starts, should the first contract be frame buffers,
  glyph atlases, or a command stream?
