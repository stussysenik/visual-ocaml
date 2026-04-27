# Change: Visual OCaml Foundation

## Objective

Establish the base standard for a pure-OCaml visual paradigm focused on
deterministic, dense, cross-platform interfaces. The first change should define
the scene model, semantic design tokens, and backend-neutral render intents
before any Zig or GPU work begins.

## Why Now

- The repo is greenfield, so the interface contract must be set before
  implementation fragments appear.
- The long-term goal is not just a renderer but a visual language that OCaml can
  own cleanly.
- Deterministic rendering depends on stable typed inputs more than on backend
  choice.

## In Scope

- A pure OCaml library with typed scene, layout, typography, and SDF primitives
- A semantic theme contract for dense interfaces
- A deterministic intent pipeline suitable for future Zig FFI handoff
- A pure state-machine/store layer inspired by Bonsai and Incremental
- Tests and commands that make the foundation executable

## Out of Scope

- DirectX, Vulkan, Metal, or OpenGL bindings
- Zero-copy FFI implementation
- Window management, input systems, or live market ingestion

## Success Criteria

1. The project builds and tests through `dune`.
2. The public API expresses UI as pure typed values instead of imperative widget
   mutation.
3. The design system uses semantic tokens rather than arbitrary raw colors.
4. The next phase can add a renderer backend without redesigning the OCaml core.

## Verified

- `opam exec -- dune build`
- `opam exec -- dune test`
- Pure store/state-machine transitions with explicit follow-up effects
- Ladder-style interactive smoke test with replay and live terminal commands
- Frame diagnostics for deterministic inspection of intent counts

## Deferred

- Zig FFI and zero-copy transfer design: deferred because the pure OCaml scene
  and intent contract must stabilize first
- Native GPU backends: deferred because renderer concerns should not distort the
  initial scene DSL
- Browser nanosecond claims: deferred because WebAssembly and WebGPU are useful
  hosts, but not trustworthy sources of hard deterministic timing guarantees
