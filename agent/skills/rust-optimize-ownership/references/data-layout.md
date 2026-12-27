# Data layout

Compare construction, updates and traversal on the same workload. Include sparse, dense and skewed inputs.

| Access pattern | Candidate | Tradeoff |
| --- | --- | --- |
| Most entries queried together | One pass over all entries, using the old query as an oracle | For sparse queries include cache hits, invalidation and rebuild cost. |
| Dense stable keys | Index a `Vec`, interning external keys once | Count reverse mapping. Deletion or compaction must preserve identity. |
| Several fields read together | Compact struct with cold fields in a side table | Check padding and extra lookups. |
| One field scanned across entities | Separate contiguous array | Keep updates aligned across arrays. |
| Many small child lists | Write directly into one pool and borrow slices by typed span | Only the pool constructs spans. Check pool identity, overflow and retention. |
| Bulk set iteration or clearing | Bitset | Sparse ranges can waste scans. |
| Flags queried per entity | Inline bitmask with one shared definition | Check record size and bulk operations. |

For measured hot paths, size inline lists from the length distribution. Account for extra space in every record. Before packing index bits, prove bounds, sentinel behavior and overflow handling.

[Retrace ownership](../SKILL.md#revisit-the-representation) field by field. A retry queue can share immutable readings by ID but must snapshot mutable labels. Enqueue before and after a rename, then flush. Both records should see the same readings and their respective labels.
