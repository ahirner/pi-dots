---
name: typescript-simplify-react-state
description: Simplify React state in TypeScript components, hooks and providers. Eliminate invalid state combinations, redundant values and scattered transitions while preserving observable behavior.
---

# Simplify React state in TypeScript

Ask for a missing target. Keep audits read-only and edits unstaged unless requested.

## Core Outcome

The refactor succeeds when

- impossible UI/business states are unrepresentable,
- each external event maps to one clear, localized state transition,
- views receive canonical, non-redundant state instead of many loosely related props,
- hooks and services own side effects,
- adapters expose normalized domain results,
- the implementation is smaller or more obviously simpler unless correctness requires otherwise.

## Workflow

### 1. Locate the system boundary

Trace the flow through its

- owning hook/provider/context,
- state/types module,
- render component(s),
- service/adapter contracts,
- tests/stories exercising the flow.

Use repository search before editing. Prefer existing tests and stories as the behavioral contract.

### 2. Inventory the current state space

Write down the current state variables and derived values before editing.
Map each event to its valid modes, inputs and outcome. Look for

- multiple `useState` fields that must stay synchronized,
- string status plus optional payloads (`status`, `error`, `details`, `data`, etc.),
- booleans that create invalid combinations,
- arrays/maps that are reduced in multiple render paths when only one salient value is needed,
- helper functions used once or only compensating for a bad state shape,
- `reasonFromError(error: unknown)`-style modelling where a service should return a typed result instead,
- deduplication or priority logic scattered across render paths instead of one transition helper,
- view components accepting `status` plus nullable side props instead of canonical state,
- async callbacks that read mutable/current state instead of capturing the state payload for that operation,
- adapter/provider details leaking into generic React code.

### 3. Define the canonical state shape first

Create or update the smallest state shape that makes invalid combinations unrepresentable. Use discriminated unions for exclusive modes. Keep independent data separate.

- Prefer the most compact correct model. Do not add a union, wrapper object, reducer, or view component solely to follow a pattern if the existing state can be made non-redundant with fewer lines.
- Do not keep redundant discriminators. If a state name already implies a mode or channel, do not store another field for that same fact unless multiple values exist and drive behavior.
- Do not introduce rich message objects (`severity`, `target`, `code`) unless the UI or logic genuinely branches on each field. Prefer `reason`/`context` strings when they are only displayed or logged.
- Do not store arrays just to later pick the latest/unique message. Store the one current/salient value. Keep history when users can inspect it.
- Preserve domain-critical data in the state variant that needs it. Do not ignore fields like a selected id, current entity, or operation input if side effects depend on them.

### 4. Centralize transitions

Move transition logic into one clear path. Use a reducer when there are multiple lifecycle variants, guarded transitions, async races, or enough events that action names clarify behavior. Prefer functional `setState` plus small immutable update helpers when that is shorter and still avoids redundant state or invalid combinations.

- Keep transitions pure and deterministic, whether implemented as a reducer, functional setter, or domain helper.
- Guard impossible or duplicate transitions at the transition boundary.
- For a discriminated event union, check exhaustiveness with `never` after the switch. Omit a catch-all `default`.
- Inline one-use helpers unless a helper names an important domain projection or keeps immutable updates concise.
- Prefer derived selectors (`dataFromState`, `hasActiveOperation`) over stored duplicate state.

See [overlapping requests](references/examples.md) for stale replies and derived selection.

### 5. Move effects to typed boundaries

Refactor async work so it applies typed domain transitions.

- Capture the state payload used to start an operation and pass that exact payload to completion handling.
- Use request ids or cancellation guards for stale async responses where needed.
- Normalize thrown/transport failures at the service boundary when callers need a typed result.
- Keep provider-specific status and details inside adapters. Expose only normalized contract fields.
- If cancellation can fail but the UI must continue, return a typed cancel result instead of throwing and re-parsing `unknown` in React.

Guard nonrepeatable operations before starting the request. Reducers cannot undo external effects.

### 6. Simplify view props

Pass canonical state to render components instead of separate nullable props when it simplifies the boundary. Keep rendering inline when extracting a view component only adds indirection.

The view may switch on `state.status`, but it should not reconstruct lifecycle state. Keep derived UI choices local only when they are purely presentational.

### 7. Make recovery/error semantics explicit

For flows with reset, cancel, retry or completion,

- derive one `errorReason` and one `completionReason` from canonical state,
- avoid list deduplication in screens,
- include provider context only when it adds information and is not identical to the primary reason,
- route completion flows through one typed path.

### 8. Validate the refactor

Run the narrowest relevant tests first, then broader checks used by the project.

Exercise risky sequences such as a late reply after reset. Choose among

- unit tests for service/hook contracts,
- story/browser tests for visible state variants,
- lint/typecheck,
- existing project-specific test wrappers.

Use Nix for missing tools and ask before any server restart.

If the first pass adds scaffolding, simplify it immediately. Where applicable,

- remove unused fields,
- collapse one-variant wrapper events,
- remove redundant discriminators,
- replace over-modelled messages with `reason`/`context` strings when adequate,
- inline one-use helpers,
- replace reducers with functional setters when the reducer is ceremony,
- keep the single salient value directly.

Report the new shape, eliminated states and remaining risks.
