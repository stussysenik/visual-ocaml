# Spec: Visual OCaml Reference Workstation

## Objective

Build the first end-to-end application slice for Visual OCaml by making the
scene graph renderable through explicit stages and by presenting the ladder
prototype inside a small workstation shell that exposes staged diagnostics.

## Commands

- Build: `opam exec -- dune build`
- Test: `opam exec -- dune test`
- Replay smoke test: `opam exec -- dune exec ./bin/smoke_test.exe`

## Functional Requirements

### 1. Explicit Pipeline

The public API must expose stable, pure stages for:

1. `layout`
2. `render_ir`
3. `batch_plan`
4. `reference_cpu`

Each stage must be derived deterministically from a `frame`.

### 2. Reference CPU Rendering

The system must provide a terminal-oriented reference renderer that:

- renders surfaces, borders, labels, and simple SDF-backed bars
- uses stable, semantic glyph choices instead of random decoration
- returns rendered lines as pure data

### 3. Workstation Shell

The earliest workstation shell must:

- keep the ladder surface as the primary operator panel
- add a diagnostics/inspector panel built from the same scene model
- present render mode, frame signature, and stage counts inside the shell
- allow the existing command loop to keep working

### 4. Diagnostics

Diagnostics must include enough data to inspect staged work:

- scene intent count
- layout box count
- render command count
- batch count
- rendered line count

## Boundaries

- Always: keep rendering stages pure and explicit
- Always: keep host output derived from the same scene graph
- Never: reintroduce a second bespoke UI path for the shell surface
- Never: hide layout or rendering work inside imperative host code

## Open Questions

1. Should the reference renderer optimize for dense character output only, or
   should it later grow a raster buffer path beside it?
2. When real layout arrives, should text measurement stay monospace by default
   for deterministic testing?
