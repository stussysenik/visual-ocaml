# Spec: Visual OCaml Foundation

## Objective

Build the base standard for a deterministic visual system in pure OCaml. The
user-facing goal is an Elm-like authoring model with Ada-like safety and OCaml's
strength in typed functional design, aimed at high-density interfaces that can
eventually target native renderers across Windows, Linux, and macOS.

## Tech Stack

- OCaml 4.14.1
- `dune` for build orchestration
- `alcotest` for unit tests

## External Reference Points

The architecture should be attuned to the production patterns visible in Jane
Street's public ecosystem:

- `Base`: portability, explicit APIs, and avoiding ambient I/O assumptions
- `Incremental`: derived values should update efficiently and predictably
- `Bonsai`: components as pure functional state machines
- `Async`: effects and time should be explicit, not hidden in arbitrary
  callbacks
- `magic-trace`: design for observability and latency investigation from day one

## Commands

- Build: `opam exec -- dune build`
- Test: `opam exec -- dune test`

## Project Structure

- `src/` -> public OCaml library
- `test/` -> unit tests for determinism and safety checks
- `openspec/changes/visual-ocaml-foundation/` -> active principal-mode change
- `DESIGN.md` -> canonical visual and interaction contract
- `VISION.md` -> long-horizon product and architecture contract

## Code Style

Use small algebraic data types, explicit constructors, and semantic naming.
Prefer smart constructors that reject invalid values.

```ocaml
let frame ~width ~height root =
  if width <= 0 || height <= 0 then
    invalid_arg "frame expects positive width and height";
  { width; height; root }
```

## Testing Strategy

- Unit tests for pure logic and deterministic output
- Guard rails for invalid dimensions and invalid SDF inputs
- State-machine tests for explicit effects and stable render outputs
- Replay and stage-level profiling hooks should become standard in later slices
- Later phases can add benchmarks for intent generation and FFI throughput

## Boundaries

- Always: keep view description pure, semantic, and backend-neutral
- Always: represent time and effects explicitly in data, not hidden callbacks
- Always: keep CPU and GPU pipeline stages explicit and measurable
- Ask first: add dependencies beyond core OCaml build/test tooling
- Never: mix backend-specific GPU code into the scene DSL
- Never: promise hard nanosecond determinism from browser hosts

## Success Criteria

1. A scene can describe panels, text, and SDF primitives in pure OCaml.
2. The same model yields the same frame signature and render-intent order.
3. Theme colors are chosen through semantic surface tokens.
4. A pure state-machine can evolve model state and produce explicit follow-up
   actions without hidden side effects.
5. The project vision explicitly defines render modes, profiling expectations,
   and safe design-system principles.
6. The repository contains enough structure to support a later Zig backend
   without changing user-facing scene code.

## Open Questions

1. Should the first real backend target software rasterization for reference, or
   go straight to Zig-driven GPU submission?
2. How much of layout should stay Elm-UI-like versus becoming trading-desk
   specific earlier?
3. When we introduce incrementality, should it be a custom lightweight graph or
   a direct dependency on Jane Street's `incremental` library?
