# Incremental sync

For fixed-size rows, charge a constant per changed row and emitted event plus any fixed startup cost.

`work(sync) ≤ c₀ + c₁ · |changed rows| + c₂ · |emitted events|`

- Keep constants independent of input size. For unbounded payloads, count bytes.
- Charge retries, bulk copies and maintenance to ghost counters.
- For amortized bounds, account for initial state, resets and carried debt. See [law patterns](law-patterns.md) for monotone growth.

**Counterexample.** Grow the database with no changes or events. A mutant scanning every row returns correct results but eventually exceeds the fixed allowance. A second scan of changed rows alone can still satisfy the bound. Take a violating witness into the [error catalog](../SKILL.md#error-catalog).
