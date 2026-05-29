---
name: react-state-space-refactor
description: "Refactor and optimize the React state space of a named system component. Use when the user asks to reduce sprawling React state, replace invalid state combinations with a reducer/discriminated union, or repeat a state-space refactoring pattern for any React component, hook, provider, or flow. Invoke with exactly one argument: the system component to optimize."
---

# React State Space Refactor

Optimize the state model for one system component.

## Parameter

This skill has exactly one parameter: `<system-component>`.

Examples:

```text
/skill:react-state-space-refactor order review session
/skill:react-state-space-refactor recognition provider
/skill:react-state-space-refactor basket confirmation flow
```

If the user provides more instructions, treat them as clarification only after identifying the single component boundary. If no component is provided, ask for it and stop.

## Core Outcome

Convert a sprawling React state space into a small canonical model where:

- impossible UI/business states are unrepresentable,
- each external event maps to one reducer/action transition,
- views receive the canonical state variant instead of many loosely related props,
- side effects live at hook/service boundaries, not in render components,
- adapters expose normalized domain results, not provider-specific details,
- the implementation is smaller or more obviously simpler unless correctness requires otherwise.

## Workflow

### 1. Locate the system boundary

Given `<system-component>`, discover the smallest useful boundary:

- owning hook/provider/context,
- state/types module,
- render component(s),
- service/adapter contracts,
- tests/stories exercising the flow.

Use repository search before editing. Prefer existing tests and stories as the behavioral contract.

### 2. Inventory the current state space

Write down the current state variables and derived values before editing.

Look especially for these smells:

- multiple `useState` fields that must stay synchronized,
- string status plus optional payloads (`status`, `error`, `details`, `data`, etc.),
- booleans that create invalid combinations,
- arrays/maps that are reduced in multiple render paths when only one salient value is needed,
- helper functions used once or only compensating for a bad state shape,
- `reasonFromError(error: unknown)`-style modelling where a service should return a typed result instead,
- deduplication or priority logic outside the reducer,
- view components accepting `status` plus nullable side props instead of a state variant,
- async callbacks that read mutable/current state instead of capturing the state payload for that operation,
- adapter/provider details leaking into generic React code.

### 3. Define the canonical state union first

Create or update a discriminated union for the component lifecycle. Each variant should carry exactly the data valid in that state.

Pattern:

```ts
type ComponentState =
  | { status: 'loading'; previous: Data | null }
  | { status: 'ready'; data: Data }
  | { status: 'submitting'; data: Data; context: string | null }
  | { status: 'blocked'; data: Data; context: string | null }
  | { status: 'failed'; data: Data | null; reason: string }
  | { status: 'done'; result: Result };
```

Rules:

- Do not keep redundant discriminators. If a state name already implies a mode or channel, do not store another field for that same fact unless multiple values exist and drive behavior.
- Do not introduce rich message objects (`severity`, `target`, `code`) unless the UI or logic genuinely branches on each field. Prefer `reason`/`context` strings when they are only displayed or logged.
- Do not store arrays just to later pick the latest/unique message. Store the one current/salient value.
- Preserve domain-critical data in the state variant that needs it. Do not ignore fields like a selected id, current entity, or operation input if side effects depend on them.

### 4. Replace parallel setters with a reducer

Move transition logic into a pure reducer.

Pattern:

```ts
type ComponentEvent =
  | { type: 'loadStarted' }
  | { type: 'loadSucceeded'; data: Data }
  | { type: 'submitStarted'; data: Data }
  | { type: 'context'; context: string }
  | { type: 'blocked'; context?: string }
  | { type: 'failed'; reason: string }
  | { type: 'done'; result: Result };

const reducer = (state: ComponentState, event: ComponentEvent): ComponentState => {
  switch (event.type) {
    case 'loadStarted':
      return { status: 'loading', previous: dataFromState(state) };
    case 'loadSucceeded':
      return { status: 'ready', data: event.data };
    case 'submitStarted':
      if (state.status === 'submitting') return state;
      return { status: 'submitting', data: event.data, context: null };
    case 'context':
      if (state.status !== 'submitting' && state.status !== 'blocked') return state;
      return { ...state, context: event.context };
    case 'blocked':
      if (state.status !== 'submitting') return state;
      return { status: 'blocked', data: state.data, context: event.context ?? state.context };
    case 'failed':
      return { status: 'failed', data: dataFromState(state), reason: event.reason };
    case 'done':
      return { status: 'done', result: event.result };
  }

  const _exhaustiveCheck: never = event;
  return _exhaustiveCheck;
};
```

Rules:

- Keep reducer transitions pure and deterministic.
- Guard impossible or duplicate transitions inside the reducer.
- Avoid `default` in switches; use the post-switch `never` exhaustiveness check.
- Inline one-use helpers unless a helper names an important domain projection.
- Prefer derived selectors (`dataFromState`, `hasActiveOperation`) over stored duplicate state.

### 5. Move effects to typed boundaries

Refactor async work so it dispatches domain events.

- Capture the state payload used to start an operation and pass that exact payload to completion handling.
- Use request ids or cancellation guards for stale async responses where needed.
- Normalize thrown/transport failures at the service boundary when callers need a typed result.
- Keep provider-specific status/details inside adapters; expose only normalized contract fields.
- If cancellation can fail but the UI must continue, return a typed cancel result instead of throwing and re-parsing `unknown` in React.

### 6. Simplify view props

Pass the active state union to render components instead of separate nullable props.

Before:

```tsx
<ComponentView
  data={data}
  status={status}
  failure={failure}
  integrationError={integrationError}
  details={details}
/>
```

After:

```tsx
<ComponentView state={viewState} />
```

The view may switch on `state.status`, but it should not reconstruct lifecycle state. Keep derived UI choices local only when they are purely presentational.

### 7. Make recovery/error semantics explicit

For flows with reset, cancel, retry, or completion behavior:

- derive one `errorReason` and one `completionReason` from canonical state,
- avoid list deduplication in screens,
- include provider context only when it adds information and is not identical to the primary reason,
- route completion flows through one typed path.

### 8. Verify contract and size

Run the narrowest relevant tests first, then broader checks used by the project.

For React systems, prefer:

- unit tests for service/hook contracts,
- story/browser tests for visible state variants,
- lint/typecheck,
- existing project-specific test wrappers.

Before finalizing, compare the diff against the original goal:

- Did the number of invalid combinations go down?
- Did view props get simpler?
- Did one-use scaffolding get removed?
- Are provider details still isolated?
- Is the code smaller or justifiably more explicit?

If the first reducer pass adds a lot of scaffolding, do a compaction pass immediately:

- remove unused fields,
- collapse one-variant wrapper events,
- remove redundant discriminators,
- replace over-modelled messages with `reason`/`context` strings when adequate,
- inline one-use helpers,
- let the reducer store the single salient value directly.

## Final Response Checklist

Report:

- the component boundary optimized,
- the new canonical state variants,
- the invalid states removed,
- the files changed,
- tests/checks run,
- any behavior intentionally left unchanged.
