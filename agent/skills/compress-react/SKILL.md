---
name: compress-react-state-space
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
- each external event maps to one clear, localized state transition,
- views receive canonical, non-redundant state instead of many loosely related props,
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
- deduplication or priority logic scattered across render paths instead of one transition helper,
- view components accepting `status` plus nullable side props instead of canonical state,
- async callbacks that read mutable/current state instead of capturing the state payload for that operation,
- adapter/provider details leaking into generic React code.

### 3. Define the canonical state shape first

Create or update the smallest state shape that makes invalid combinations unrepresentable. Use a discriminated union for real lifecycle modes; use a plain value/object when it is already canonical and non-redundant. Each variant or field should carry exactly the data valid for that state.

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

- Prefer the most compact correct model. Do not add a union, wrapper object, reducer, or view component solely to follow a pattern if the existing state can be made non-redundant with fewer lines.
- Do not keep redundant discriminators. If a state name already implies a mode or channel, do not store another field for that same fact unless multiple values exist and drive behavior.
- Do not introduce rich message objects (`severity`, `target`, `code`) unless the UI or logic genuinely branches on each field. Prefer `reason`/`context` strings when they are only displayed or logged.
- Do not store arrays just to later pick the latest/unique message. Store the one current/salient value.
- Preserve domain-critical data in the state variant that needs it. Do not ignore fields like a selected id, current entity, or operation input if side effects depend on them.

### 4. Replace parallel setters with one transition path

Move transition logic into one clear path. Use a reducer when there are multiple lifecycle variants, guarded transitions, async races, or enough events that action names clarify behavior. Prefer functional `setState` plus small immutable update helpers when that is shorter and still avoids redundant state or invalid combinations.

Reducer pattern, when a reducer earns its lines:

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

- Keep transitions pure and deterministic, whether implemented as a reducer, functional setter, or domain helper.
- Guard impossible or duplicate transitions at the transition boundary.
- If using a reducer, avoid `default` in switches; use the post-switch `never` exhaustiveness check.
- Inline one-use helpers unless a helper names an important domain projection or keeps immutable updates concise.
- Prefer derived selectors (`dataFromState`, `hasActiveOperation`) over stored duplicate state.
- Remove pattern scaffolding after correctness is restored: action types, unions, wrapper state, and view components should earn their lines.

### 5. Move effects to typed boundaries

Refactor async work so it applies typed domain transitions.

- Capture the state payload used to start an operation and pass that exact payload to completion handling.
- Use request ids or cancellation guards for stale async responses where needed.
- Normalize thrown/transport failures at the service boundary when callers need a typed result.
- Keep provider-specific status/details inside adapters; expose only normalized contract fields.
- If cancellation can fail but the UI must continue, return a typed cancel result instead of throwing and re-parsing `unknown` in React.

### 6. Simplify view props

Pass canonical state to render components instead of separate nullable props when it simplifies the boundary. Keep rendering inline when extracting a view component only adds indirection.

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

After, when extraction pays for itself:

```tsx
<ComponentView state={viewState} />
```

The view may switch on `state.status`, but it should not reconstruct lifecycle state. Keep derived UI choices local only when they are purely presentational. Do not extract a view just to pass a union if inline rendering is smaller and clear.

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
- Did view props or inline rendering get simpler?
- Did one-use scaffolding get removed?
- Are provider details still isolated?
- Is the code smaller or justifiably more explicit?

If the first pass adds a lot of scaffolding, do a compaction pass immediately:

- remove unused fields,
- collapse one-variant wrapper events,
- remove redundant discriminators,
- replace over-modelled messages with `reason`/`context` strings when adequate,
- inline one-use helpers,
- replace reducers with functional setters when the reducer is ceremony,
- keep the single salient value directly.

## Final Response Checklist

Report:

- the component boundary optimized,
- the new canonical state shape or variants,
- the invalid states removed,
- the files changed,
- tests/checks run,
- any behavior intentionally left unchanged.
