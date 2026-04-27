# Spec: Visual OCaml Workstation Tool Bridge

## Objective

Define the smallest credible bridge contract between the operator workstation
and later replay, diagnostics, and explainer tooling. The ladder prototype
should expose one shared session value rather than separate ad hoc outputs for
live rendering, replay scripts, and inspection consumers.

## Commands

- Build: `opam exec -- dune build`
- Test: `opam exec -- dune test`
- Replay smoke test: `opam exec -- dune exec ./bin/smoke_test.exe`

## Functional Requirements

### 1. Shared Session Contract

The public `Prototype_ladder` API must expose a session value that includes:

1. the workstation frame
2. rendered workstation screen lines
3. workstation-level diagnostics
4. structured surface snapshots
5. a concise summary string

The session must be derived from one store without hidden I/O or imperative
host state.

### 2. Structured Surface Snapshots

The session must expose named surface snapshots for the current workstation,
including:

- ladder
- market summary
- inspector
- recent actions

These snapshots may be textual, but they must come from the same model and
diagnostic data used by the workstation shell rather than a replay-only code
path.

### 3. Tool Context Metadata

The session contract must be able to tag outputs for multiple tool contexts,
including at least:

- live workstation use
- replay steps
- diagnostics inspection

The context metadata must not require separate application logic for each tool.

### 4. Replay Parity

Replay snapshots must carry the shared session contract so that a replay
consumer can inspect the same surfaces and diagnostics that are available from
the live workstation path.

### 5. Boundaries

- Always: keep the bridge derived from one pure store
- Always: expose structured data in addition to rendered text
- Always: preserve deterministic replay behavior
- Never: add backend-specific or host-specific bridge logic here
- Never: widen this slice into profiling implementation work

## Open Questions

1. Should later profiling hooks extend the session contract directly, or should
   profiling remain a sibling artifact keyed by frame signature?
2. When explainer tools become real, should they consume the same named surface
   snapshots or a richer typed surface schema?
3. At what point should this ladder-specific session contract become a generic
   workstation abstraction in the core library?
