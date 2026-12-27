# Overlapping requests

Each search supersedes its predecessor. Generate a fresh `Symbol()` in the handler even for a repeated query. Keep editable input separate.

```ts
type Item = { id: string; label: string }

type SearchState =
  | { status: 'idle' }
  | { status: 'loading'; id: symbol; query: string }
  | { status: 'ready'; query: string; items: readonly Item[] }
  | { status: 'failed'; query: string; reason: string }

type SearchEvent =
  | { type: 'start'; id: symbol; query: string }
  | { type: 'success'; id: symbol; items: readonly Item[] }
  | { type: 'failure'; id: symbol; reason: string }
  | { type: 'reset' }

function reduceSearch(state: SearchState, event: SearchEvent): SearchState {
  switch (event.type) {
    case 'start':
      return { status: 'loading', id: event.id, query: event.query }
    case 'success':
      if (state.status !== 'loading' || state.id !== event.id) return state
      return { status: 'ready', query: state.query, items: event.items }
    case 'failure':
      if (state.status !== 'loading' || state.id !== event.id) return state
      return { status: 'failed', query: state.query, reason: event.reason }
    case 'reset':
      return { status: 'idle' }
  }
  const unreachable: never = event
  return unreachable
}
```

Start A, then B. A's completion must leave B loading. Reset before B finishes and its reply must leave the view idle.

## Derived selection

| Required behavior | State to keep |
| --- | --- |
| Selection follows the latest item | Store the ID. Derive `items.find(item => item.id === selectedId) ?? null` in the ready view. |
| Removing an item clears selection permanently | Clear the ID when applying the collection update. |
| Confirmation shows the original choice | Capture a snapshot when confirmation begins. |
