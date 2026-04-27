# Vision

## Core Claim

Visual OCaml should become a pure-OCaml platform for dense, deterministic,
inspectable interfaces for quantitative work. The main promise is not "pretty
dashboards" and not "nanosecond browsers." The promise is that state, time,
layout, and rendering are explicit enough that correctness, latency, and
operator experience can be reasoned about together.

## Operator Value Thesis

The UI is the final abstraction layer between quantitative systems and operator
decisions. If that layer is vague, slow, or hard to inspect, traders lose time,
make worse decisions, and trust the system less. If that layer is explicit,
dense, and replayable, they can act faster, understand state changes earlier,
and make better use of capital.

The claim is not that UI alone creates alpha. The claim is that better operator
surfaces improve decision quality, reduce workflow friction, and reduce
avoidable execution and interpretation errors. For quantitative desks, that is
economically meaningful.

## Product We Are Actually Building

The first real product is a quantitative workstation runtime:

- immutable application state
- explicit event/update flow
- typed scene construction
- backend-neutral render commands
- switchable rendering modes
- replay and profiling hooks

That runtime should power two families of tools:

1. Operator tools:
   ladders, heatmaps, surfaces, inspectors, timelines
2. Internal science tools:
   replay systems, explainers, model introspection, narrative analysis

The workstation comes first because it forces honesty about density,
interactivity, and performance.

## Bridge Requirement

This platform only justifies itself if the tools are bridged together. A useful
internal runtime must let the same application contract drive:

- live operator workstations
- replay and deterministic debugging
- diagnostics and profiling surfaces
- internal explainers and science tools

The important output is not a ladder demo. The important output is one shared
tool contract that can run live, be replayed later, and be inspected without
rewriting the app for each context.

## Architectural Layers

### 1. Semantic Core

Pure OCaml only:

- domain data
- actions
- updates
- explicit effects
- time as data

### 2. Visual Language

An Elm UI or Hiccup-like language in OCaml:

- panels
- stacks
- grids
- text
- tables
- overlays
- quantitative widgets

### 3. Render Pipeline

Rendering is an explicit staged pipeline:

1. `model`
2. `scene`
3. `layout`
4. `render_ir`
5. `batch_plan`
6. `backend_submit`
7. `present`

Each stage should be measurable.

### 4. Host Shells

- `host_web` for broad internal sharing and rapid iteration
- `host_native` for lower-jitter workstation use
- `host_replay` for deterministic debugging and analysis

## Chameleon Render Modes

The same app logic should run across multiple render modes.

### Reference CPU

- simplest path
- correctness oracle
- deterministic golden tests

### Throughput CPU

- explicit batching
- careful memory layout
- useful fallback and CI mode

### WebGPU Host

- good for broad internal availability
- useful for demos and internal science tools
- timing limits must be surfaced honestly

### Native GPU Host

- workstation-grade path
- Windows/Linux first
- lower-jitter production target

### Diagnostic Mode

Every mode should be able to report:

- scene node count
- layout time
- IR generation time
- batch count
- draw count
- CPU frame time
- GPU timings when available
- fallback paths and reallocations

## SDF-First Spatial Model

SDFs are the default spatial vocabulary:

- scalable text and vector forms
- shared treatment of text, markers, outlines, and overlays
- backend parity without ad hoc raster logic everywhere

The goal is not mystical avoidance of rasterization. The goal is to push
rasterization to the final stage of a typed, inspectable spatial pipeline.

## Profiling Standard

Profiling should be part of the platform contract.

The native inspiration is Jane Street's `magic-trace`: high-resolution traces,
hypothesis generation, and direct visibility into "what happened when." Visual
OCaml should make it normal to inspect update cycles, render preparation, and
layout work with explicit trace points instead of guesswork.

The standard toolbox should include:

- stage timers
- frame signatures
- replayable event traces
- allocation counters for hot paths
- native trace integration where available

## Safe Enterprise Design System

The design system should be inspired by Carbon's rigor:

- accessible defaults
- clear focus behavior
- semantic hierarchy
- strong tokens
- enterprise clarity over novelty

But it must remain native to OCaml and to dense quantitative surfaces, not
become a copy of a web component catalog.

## Static Analysis Direction

We want more than style checking. The long-term analysis target is:

- scene purity checks
- effect boundary checks
- batchability checks
- unsupported backend feature detection
- accessibility completeness checks for interactive widgets
- trace-based verification of performance claims

## Earliest Useful Prototype

The earliest useful prototype is not a full app shell. It is a deterministic
interactive smoke test:

- a ladder-like surface
- explicit state updates
- render-mode cycling
- replay script support
- stable frame signatures

That proves the semantic and rendering split before native or browser host work.

## Standard For Success

We are succeeding when:

- a new engineer can ship a useful internal tool with `model`, `action`,
  `update`, and `view`
- a strong engineer can inspect each render stage separately
- a performance engineer can prove where time and allocations go
- a designer can trust the system's accessible enterprise defaults
- app logic does not change when switching render modes
