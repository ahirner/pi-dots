# Ownership transfers

Check the container contract and minimum Rust version. Keep the source valid on early return and failure.

| What must remain usable? | Transfer | Check |
| --- | --- | --- |
| Only the result | Destructure or consume with `into_iter` or `into_values` | Iterating a reference still borrows. Moving elements may still allocate a new buffer. |
| Optional field | `take`, `take_if`, `replace` | Can later paths accept `None`? |
| Owner behind a mutable reference | `mem::take`, `mem::replace`, `mem::swap` | Taking a vector transfers its allocation. Check replacement cost. |
| Source capacity | `Vec::drain` or `HashMap::drain` | Early drop discards remaining drained elements. |
| Remaining vector elements | `pop`, `remove`, `swap_remove` | `remove` shifts later indices. `swap_remove` changes order. |
| Other map entries | `remove_entry` for one key, `retain` to discard matches, `extract_if` to move matches out | Check which entries remain if iteration stops early. |

## Narrowing a borrow

Finish recursive loading before borrowing exports. Preserve initialization order and error paths.

```rust
load_dependencies(&mut graph, &module)?;
let bindings = bind_module(&module, &graph.exports)?;
emit(&mut graph.output, bindings)?;
```
