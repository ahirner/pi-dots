---
name: rust-optimize-ownership
description: Optimize Rust ownership, allocations and data layout. Trace copies and borrow conflicts to the representation that causes them, then simplify how callers store, access and transfer data.
---

# Rust memory optimization

Reduce copying and allocation by improving the flow of ownership. Favor changes that remove repeated work across callers and make the code simpler. A lower count of `.clone()` or `.collect()` calls is not itself a benefit.

Stay within the requested workspace. Inspect applicable instructions, the current diff, and relevant recent changes. Avoid unrelated repository exploration. Preserve user changes and staging boundaries. An audit returns findings only. Leave commits to explicit requests.

## Choose a focus

| Observed cost | Where to start |
| --- | --- |
| Clones just before forwarding or dropping a value | [Trace ownership](#trace-backward-from-borrowing-leaves) from the consumer. |
| Temporary collections, repeated growth or retained buffers | [Identify who needs the storage next](#reuse-the-data-already-available). |
| Repeated lookups, scattered reads or large scans | [Inspect data layout](references/data-layout.md) against the access pattern. |
| Unexplained latency or memory growth | Profile representative inputs in a symbolized release build. |

For each candidate, establish the cost and who needs the data.

- What allocation or copy occurs, and how often relative to the surrounding operation?
- Who owns the original, and is it used afterward?
- Which consumer really needs ownership, mutation, or a longer lifetime?
- What would replace the copy, including new allocations, lookups, lifetime coupling, or repeated traversal?

## Revisit the representation

If a copy or borrow conflict persists, ask whether the layout forces it.

| Symptom | Layout to consider | Effect on ownership |
| --- | --- | --- |
| Nodes cloned for later lookup | Stable IDs into shared storage | Borrow at lookup. Snapshot only fields whose earlier values must survive writes. |
| Many nested vectors built once and read repeatedly | Typed spans into a contiguous pool | Write directly into the pool and borrow slices on demand. |
| Reading one field blocks writes to another | Separate independently accessed fields | Borrow the input while mutating only the output. |

After changing layout, retrace ownership from writer to last reader. Remove transfers, allocations and lifetime constraints the new representation makes unnecessary.

Prefer a clear structural saving. Leave speculative or negligible changes alone. Attributes, allocation assertions, and lint suppressions do not remove work. Add them only for a separately justified invariant or request.

## Trace backward from borrowing leaves

Prioritize large or recursive values, work repeated per item/call, and containers copied shortly before their originals are dropped. Distinguish deep clones from cheap handle or iterator-state copies. For `to_string()`, distinguish copying existing text from a necessary `Display` conversion. Inspect whether the consumer can borrow existing text or receive an already owned string. Inspect the concrete types and actual consumers before deciding to edit.

Also look in hot predicates for hidden allocation, such as a fallible conversion used as a test whose error path formats its inputs.

Start at functions that inspect data, such as validators, classifiers, serializers, and lookup helpers. Follow incoming calls and track the particular argument through each edge.

1. Determine whether the leaf can accept `&T`, `&str`, `&[T]`, or borrowed iterator items. If it returns part of its input, consider a borrowed return.
2. Inspect the forwarding caller. Does it manufacture an owned value solely to pass it onward? Carry the borrow back through that caller.
3. Continue until the value reaches its original owner or a genuine ownership boundary, such as storage, independent mutation, an owned return contract, or a task that outlives the source.
4. When the original owner is finished with the data, move it instead. Borrowing everything can be as wasteful as cloning everything.
5. Check every affected caller. One may borrow while another must still construct an owned result. Keep necessary cloning at the owning boundary.

Use an available [rust-analyzer incoming-call hierarchy](https://rust-lang.github.io/rust-analyzer/ide/struct.Analysis.html#method.incoming_calls) to navigate larger call chains. Source search and signature inspection are sufficient fallbacks. A call graph is navigation, not ownership or lifetime proof.
Inspect argument flow and verify unresolved trait, callback, or macro-mediated paths in source. Do not install graph tooling or change the project's compiler merely to perform an ordinary pass. If graph export is explicitly requested, check tool compatibility and coverage first. Keep analysis dependencies out of production manifests.

## Resolve borrow conflicts by changing boundaries

An overly broad `&mut self` often hides independently borrowable fields. Prefer a function taking only the required fields, a meaningful struct split, or separate phases for preparation, inspection, and mutation. Keep pure analysis separate from graph loading, I/O, and output mutation.

Do not introduce `Rc`, `Arc`, `RefCell`, boxing, leaks, or unsafe lifetime workarounds just to bypass a borrow conflict or remove a clone. Shared ownership needs an independent lifetime or domain requirement. Existing shared ownership may be appropriate. Do not mechanically remove it either. Avoid a sweeping lifetime or `Cow` conversion when a narrower split solves the problem.

## Reuse the data already available

Before optimizing any table or field, search for its readers and delete write-only tracking completely rather than repacking it. Preserve any observable effects of computing the discarded values.

| Observed waste | Suitable ownership change |
| --- | --- |
| Deeply cloned body or subtree whose original is discarded | Consume the container, destructure owned fields, or move the body into its destination. |
| A node cloned only to replace its children | Construct the target variant directly from borrowed fields and rewritten children. |
| Phase-boundary table copying an existing indexed table through another table (`locs.map(\|l\| values[l])`) | Move the existing table or read through the shared index and values table directly instead of allocating a materialized copy. |
| Rebuilt vector used by validation and later stored | Compute it once, borrow it for validation, then move it into storage. |
| Repeated cloning of selected entries into a replacement map | Track the needed keys and retain or consume the existing map when the original is no longer needed. |
| Temporary `Vec<&T>` immediately traversed | Accept an iterator or visit borrowed children directly. |
| Collection built only to detect zero, one, or multiple matches | Inspect the iterator's first two matches, allocate only when the result actually needs a collection. |
| The same type cloned once per element | Represent a uniform borrowed type separately from a borrowed tuple/slice of individual types. |
| Cloned strings naming entries in a buffer kept alive throughout processing | Borrow names from the buffer, allocate only for results that outlive it. |
| Fresh output buffer returned unchanged on a fast path | Accept owned input internally and return that buffer on the fast path. |
| A loop builds intermediate data for a second loop | Fuse the traversals when evaluation order permits. Push element-wise operations down and keep loop control in the caller. |

See [ownership transfers](references/ownership-transfers.md) for partial moves, capacity reuse and disjoint borrows.

## Validation

Treat this as an ownership refactor. Preserve evaluation order, error propagation, short-circuiting, drop timing where observable, alias identity, and initialization exactly once. Moving from eager collection to lazy iteration can change which side effects and errors occur. Establish that the traversed work is pure or preserve its evaluation explicitly.

Preserve domain contracts, ordering, duplicate handling, bounds checks, index validity and public API compatibility. Keep externally visible representations intact unless a broader change is requested.

Do not replace an allocation with worse asymptotic work or keep a large backing buffer alive unnecessarily. Extract shared code with a clear responsibility and conversely, inline one-use wrappers hiding a call.

Use the project's toolchain and existing tests for the affected behavior. Add regression coverage only for a meaningful gap, such as alias reuse or changed evaluation sequencing. Do not add tests that merely inspect statically known shapes. Run formatting, compilation/lint checks, and relevant tests. Broaden testing when shared infrastructure or unresolved risk warrants it, then stop once the changed behavior is adequately covered. Use Nix for missing tools.

Compare a broad layout change with a local ownership fix against the same baseline. Weigh allocation count, peak and retained memory, traversal cost, lifetime complexity and maintainability.

State the concrete saving and its scope, such as one deep clone per function removed or one temporary vector per visited type removed. Separate that evidence from measured speed or memory improvements. Benchmark when the practical benefit is uncertain or a quantitative result is requested. Never invent a speedup. Report remaining limitations and any intentionally retained ownership boundary. If no change has a defensible benefit, say why.
