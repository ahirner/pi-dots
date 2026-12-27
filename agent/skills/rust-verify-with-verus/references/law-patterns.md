# Law patterns

| Weak | Strong |
| --- | --- |
| Each operation has its own bound. | One law covers the class, such as monotone operations reaching their extremes at the ends of the input ranges. |
| A join covers one operand. | It is the least upper bound. Replacing `join(a, b)` with `join(a, a)` fails for a value unique to `b`. |
| Increasing IDs imply complete resumption. | Any visible prefix plus the entries after its last ID reconstructs the filtered sequence. |

1. **Commuting updates give order independence.** Prove
   `step(step(s,x),y) = step(step(s,y),x)` for all states and inputs.
   [vstd’s fold theorem](https://github.com/verus-lang/verus/blob/ee52eaca819fcd2198b85fc5a058343fb9dff561/source/vstd/seq_lib.rs#L3539-L3586)
   then covers every permutation.
2. **Cardinality gives an amortized bound.** For established facts `A` and
   incoming facts `B`, [inclusion–exclusion](https://github.com/verus-lang/verus/blob/ee52eaca819fcd2198b85fc5a058343fb9dff561/source/vstd/set_lib.rs#L1302-L1336)
   gives `|A ∪ B| − |A| = |B ∖ A|`. Under monotone growth, the increments sum
   to final size minus initial size.
3. **A left inverse gives injectivity.** For an unambiguous prefix encoding
   `E`, prove `parse(E(x) ++ t) = Some((len(E(x)), x))` for every suffix `t`.
   [Vest](https://github.com/secure-foundations/vest/blob/ed481bb379a65135a14a2637b2c04d43d66bfa4b/vest_lib/src/core/proof.rs#L24-L137)
   derives injectivity from the empty suffix and composes
   [pairs](https://github.com/secure-foundations/vest/blob/ed481bb379a65135a14a2637b2c04d43d66bfa4b/vest_lib/src/combinators/tuple/proof.rs#L8-L28)
   by using the second encoding as the suffix of the first.

## Mutation examples

- Return nothing, skip an effect or violate the [scaling law](scaling-laws.md).
- Have an independent reviewer choose a defect before seeing the law.
- With `cargo-mutants`, list candidate changes and [verify each mutant](../SKILL.md#mutants) in a scratch copy. Inspect `verus! { }` bodies separately for missed decisions.

```sh
cargo mutants --workspace --list --json --diff --in-diff changes.diff
```
