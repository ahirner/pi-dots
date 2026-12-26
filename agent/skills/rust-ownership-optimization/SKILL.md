---
name: rust-ownership-optimization
description: "Find and remove unnecessary Rust allocations, deep clones, and temporary collections by tracing ownership through callers. Use for clone/collect audits, allocation optimization passes, and refactors that simplify borrowing or reuse owned data without changing behavior."
---

# Rust Ownership Optimization

Reduce copying and allocation by improving the flow of ownership. Favor changes that remove repeated work across callers and make the code simpler. A lower count of `.clone()` or `.collect()` calls is not itself a benefit.

## Establish the ownership problem

Stay within the requested workspace. Inspect applicable instructions, the current diff, and relevant recent changes. Avoid unrelated repository exploration. Preserve user changes and staging boundaries. A request for findings calls for findings. A request to improve the code authorizes implementation, not an implicit commit.

Find candidate paths with focused searches and existing profiles, when available:

```sh
rg -n '\.clone\(\)|\.cloned\(\)|\.to_owned\(\)|\.to_string\(\)|\.to_vec\(\)|\.collect\b|vec!\[|Vec<Vec<|Box<\[' <source-paths>
```

Before optimizing any table or field, search for its readers and delete write-only tracking completely rather than repacking it.

Prioritize large or recursive values, work repeated per item/call, and containers copied shortly before their originals are dropped. Distinguish deep clones from cheap handle or iterator-state copies. For `to_string()`, distinguish copying existing text from a necessary `Display` conversion. Inspect whether the consumer can borrow existing text or receive an already owned string. Inspect the concrete types and actual consumers before deciding to edit.

For each candidate, establish:

- What allocation or copy occurs, and how often relative to the surrounding operation?
- Who owns the original, and is it used afterward?
- Which consumer really needs ownership, mutation, or a longer lifetime?
- What would replace the copy, including new allocations, lookups, lifetime coupling, or repeated traversal?

Prefer a clear structural saving. Leave speculative or negligible changes alone. Attributes, allocation assertions, and lint suppressions do not remove work. Add them only for a separately justified invariant or request.

## Redesign data structures where time is spent

Lay data out for how it is traversed (data-oriented design). Profile a symbolized release build on representative inputs and attribute inclusive time to callers. Measured hot structures come first. Apply the first four rules without a measurement too, wherever the code gets no larger. Highest yield first:

1. **Do not add caches, and delete existing ones.** Redesign the repeated work behind them so it gets faster. Memoized answers to per-item queries usually become one pass that computes every answer over dense indices. Keep the old query path as a test oracle when one exists.
2. **Replace hash tables with flat arrays, and pointers or handles with indices.** When keys come from outside, keep one map at the boundary that assigns dense indices. Everything after it indexes `Vec`s.
3. **Match AoS vs. SoA to access depth (co-hot vs. sweep-hot).** Pack *co-hot* fields (looked up together for one ID) into one compact struct and evict cold or sparse fields (e.g., `Option<&str>` populated on a tiny fraction of entries) to a side table so they do not bloat cache lines. Keep *separately swept* fields SoA (e.g., tight fixed-point, liveness, or CSR scans). Flatten per-owner `Vec`/`Box<[]>` fields into an append-only slice pool whose typed spans have private fields minted only by that pool; never share one public-field span struct across multiple pools.
4. **Use a bitset for iterated or bulk-cleared sets, and inline bitflags (`u8`/`u16`/`u32`) for point-queried per-entity bools.** Separate bitsets that are never iterated turn one entity lookup into N pointer chases; packing them into a bitmask inside the co-hot struct collapses multi-flag checks into one masked test (`flags.intersects(MASK)`). Give each flag layout one definition that every reader and writer shares.
5. **Use stack-allocated lists with an inline capacity** for small heap lists, and **pack common data into the upper bits of an index**. These add code, so apply them only on a measured hot path.

Also look in hot predicates for hidden allocation, such as a fallible conversion used as a test whose error path formats its inputs. Confirm unchanged behavior with before and after timings plus any deterministic output records.

## Trace backward from borrowing leaves

Start at functions that inspect data, such as validators, classifiers, serializers, and lookup helpers. Follow incoming calls and track the particular argument through each edge:

1. Determine whether the leaf can accept `&T`, `&str`, `&[T]`, or borrowed iterator items. If it returns part of its input, consider a borrowed return.
2. Inspect the forwarding caller. Does it manufacture an owned value solely to pass it onward? Carry the borrow back through that caller.
3. Continue until the value reaches its original owner or a genuine ownership boundary, such as storage, independent mutation, an owned return contract, or a task that outlives the source.
4. When the original owner is finished with the data, move it instead. Borrowing everything can be as wasteful as cloning everything.
5. Check every affected caller. One may borrow while another must still construct an owned result. Keep necessary cloning at the owning boundary.

Use an available [rust-analyzer incoming-call hierarchy](https://rust-lang.github.io/rust-analyzer/ide/struct.Analysis.html#method.incoming_calls) to navigate larger call chains. Source search and signature inspection are sufficient fallbacks. A call graph is navigation, not ownership or lifetime proof.
Inspect argument flow and verify unresolved trait, callback, or macro-mediated paths in source. Do not install graph tooling or change the project's compiler merely to perform an ordinary pass. If graph export is explicitly requested, check tool compatibility and coverage first. Keep analysis dependencies out of production manifests.

## Resolve borrow conflicts by changing boundaries

An overly broad `&mut self` often hides independently borrowable fields. Prefer a function taking only the required fields, a meaningful struct split, or separate phases for preparation, inspection, and mutation. Keep pure analysis separate from graph loading, I/O, and output mutation.

For example, a module loader can finish recursive dependency loading before constructing bindings that borrow its export tables:

```rust
load_dependencies(&mut graph, &module)?;
let bindings = bind_module(&module, &graph.exports)?;
emit(&mut graph.output, bindings)?;
```

The schematic split lets one owner retain the tables while readers borrow them and output mutates independently. Preserve dependency and initialization order when introducing such phases.

Do not introduce `Rc`, `Arc`, `RefCell`, boxing, leaks, or unsafe lifetime workarounds just to bypass a borrow conflict or remove a clone. Shared ownership needs an independent lifetime or domain requirement. Existing shared ownership may be appropriate. Do not mechanically remove it either. Avoid a sweeping lifetime or `Cow` conversion when a narrower split solves the problem.

## Reuse the data already available

Choose the smallest change that addresses the actual lifecycle:

| Observed waste | Suitable ownership change |
| --- | --- |
| Deeply cloned body or subtree whose original is discarded | Consume the container, destructure owned fields, or move the body into its destination. |
| Clone-then-clear/mutate node (`let mut out = expr.clone(); out_args.clear();`) | Construct the target variant directly from borrowed fields and rewritten children. |
| Phase-boundary table copying an existing indexed table through another table (`locs.map(\|l\| values[l])`) | Move the existing table or read through the shared index and values table directly instead of allocating a materialized copy. |
| Rebuilt vector used by validation and later stored | Compute it once, borrow it for validation, then move it into storage. |
| Repeated cloning of selected entries into a replacement map | Track the needed keys and retain or consume the existing map when the original is no longer needed. |
| Temporary `Vec<&T>` immediately traversed | Accept an iterator or visit borrowed children directly. |
| Collection built only to detect zero, one, or multiple matches | Inspect the iterator's first two matches, allocate only when the result actually needs a collection. |
| The same type cloned once per element | Represent a uniform borrowed type separately from a borrowed tuple/slice of individual types. |
| Cloned strings naming entries in a buffer kept alive throughout processing | Borrow names from the buffer, allocate only for results that outlive it. |
| Cloned nodes kept solely for later lookup | Refer to the original storage by borrow or stable index, with explicit index-validity invariants. |
| Fresh output buffer returned unchanged on a fast path | Accept owned input internally and return that buffer on the fast path. |
| Looped construction of data followed by looped access | Push down element-wise operations and coalesce loop/control-flow further up the call stack |

Choose the transfer operation according to what must remain usable:

| Ownership situation | Transfer options and constraints |
| --- | --- |
| The whole owner is finished | Destructure it, use an owning `into_iter()`/`into_values()`, or an appropriate `into_inner()`. Confirm the receiver is owned: iteration over a reference still borrows. Moving elements does not by itself guarantee reuse of the container's allocation. |
| An optional field is ready to leave its owner | `Option::take()` leaves `None`; `take_if()` transfers conditionally; `Option::replace()` installs the next value and returns the previous one. |
| A field must be moved through a mutable reference | `mem::take()` supplies `Default`; `mem::replace()` supplies an explicit valid replacement; `mem::swap()` exchanges two existing values or reusable buffers. Check whether constructing the replacement allocates. |
| Elements leave, but the source container will be reused | Consider `Vec::drain()` or `HashMap::drain()`, which transfer elements while retaining the source allocation. Check the mutable borrow duration and what happens to unconsumed elements when the iterator is dropped. |
| Only selected owned entries are needed | Consider `pop`, `remove`, `remove_entry`, or a set's `take`. Vector `remove` shifts later elements; `swap_remove` changes order and indices. Preserve any stable-index assumptions. |
| Matching elements move out while others remain | Consider the container's `extract_if()` where supported by the project's minimum Rust version. Its early-drop behavior differs from `drain`; consult that container's contract. If no removed values are needed, `retain()` may suffice. |

Temporary empty states, error paths, and destruction must remain valid. In particular, `mem::take(&mut vec)` transfers its buffer away, whereas draining allows the source to reuse its capacity. Choose based on which owner needs the allocation next, not merely which expression is shortest. See the standard-library contracts for [memory take](https://doc.rust-lang.org/std/mem/fn.take.html), [optional take](https://doc.rust-lang.org/std/option/enum.Option.html#method.take), [vector drain](https://doc.rust-lang.org/std/vec/struct.Vec.html#method.drain), and [map drain](https://doc.rust-lang.org/std/collections/struct.HashMap.html#method.drain).

Do not replace an allocation with worse asymptotic work or keep a large backing buffer alive unnecessarily. Extract shared code with a clear responsibility and conversely, inline one-use wrappers hiding a call.

## Preserve semantics and validate the change

Treat this as an ownership refactor. Preserve evaluation order, error propagation, short-circuiting, drop timing where observable, alias identity, and initialization exactly once. Moving from eager collection to lazy iteration can change which side effects and errors occur. Establish that the traversed work is pure or preserve its evaluation explicitly.

Keep value representations and domain contracts intact. Preserve ordering, duplicate handling, bounds checks, and public API compatibility unless a broader change is requested.

Use the project's toolchain and existing tests for the affected behavior. Add regression coverage only for a meaningful gap, such as alias reuse or changed evaluation sequencing. Do not add tests that merely inspect statically known shapes. Run formatting, compilation/lint checks, and relevant tests. Broaden testing when shared infrastructure or unresolved risk warrants it, then stop once the changed behavior is adequately covered.

State the concrete saving and its scope, such as one deep clone per function removed or one temporary vector per visited type removed. Separate that evidence from measured speed or memory improvements. Benchmark when the practical benefit is uncertain or a quantitative result is requested. Never invent a speedup. Report tests, remaining limitations, and any intentionally retained ownership boundary. If no change has a defensible benefit, say so instead of manufacturing cleanup.
