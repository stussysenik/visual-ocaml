# Visual OCaml Design Contract

## Objective

The system should feel native to OCaml rather than like CSS recreated in ML.
The core unit is a typed scene value, not a mutable widget. Layout, typography,
and surfaces must be explicit, semantic, and deterministic.

## Principles

1. Purity first. A view is a pure function from model to scene.
2. Density without noise. Interfaces should support trading-scale information
   density while staying legible.
3. Semantic tokens over raw styling. Code should choose `Panel` or `Accent`,
   not arbitrary hex values.
4. SDF everywhere practical. Shapes, glyphs, and vector emphasis should share
   a mathematically stable rendering vocabulary.
5. Platform neutrality. The design system should survive Windows, Linux, and
   macOS without leaking platform widget assumptions into the core.
6. Accessibility is structural. Focus order, keyboard behavior, contrast, and
   fallback content are part of the design contract.

## Visual Language

- Tone: calm, exact, high-trust
- Spacing: compact but never cramped; prefer 4px rhythm multiples
- Corners: restrained radius; default soft rectangle, not bubbly cards
- Typography: mono for market identity, humanist sans for structure if a second
  family is introduced later
- Motion: deterministic and sparse; no decorative animation in the core

## Accessibility And Compliance

- Interactive elements must support deterministic keyboard traversal and visible
  focus indication.
- Dense data visualizations should have textual or tabular fallback paths where
  practical.
- Semantic labels should be first-class in host integrations rather than
  optional metadata.
- Token contrast should be validated before themes are treated as complete.
- Host integrations should prefer native semantics where available and only fall
  back to custom roles when required.

This area should borrow Carbon's bias toward accessible enterprise defaults
while staying native to Visual OCaml's own scene model.

## Base Tokens

### Surfaces

- `Canvas`: application background
- `Panel`: primary container surface
- `Panel_alt`: secondary contrast surface
- `Ink`: primary text and rules
- `Muted`: secondary text and low-emphasis signals
- `Accent`: focus, active selection, and highlight
- `Positive`: constructive market movement
- `Negative`: adverse market movement

### Type Scales

- `Display`: major metric or market identity
- `Title`: section headers
- `Body`: default readable text
- `Caption`: dense metadata
- `Mono`: compact code/market labels

## Non-Goals

- Recreating HTML/CSS
- Theme sprawl before the semantic contract is stable
- Baking a renderer backend into the scene DSL
