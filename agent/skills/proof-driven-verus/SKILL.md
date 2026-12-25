---
name: proof-driven-verus
description: Guide Rust development with Verus laws for correctness, simpler code or structural bounds on work and space. Defaults to correctness of recent changes.
---

# Proof-driven development with Verus

Take one optional argument, the goal in plain language. By default, check
recent changes for correctness, including uncommitted work. State the
comparison base and scope. Keep reviews read-only.

State the strongest useful law before choosing an algorithm. Make it
follow from the representation or a shared operation.

## Define the obligation

Trace shipped Rust from input to observable result. Distinguish checked
bodies, model theorems and trusted assumptions. Prove that producers
supply all relevant inputs, callers meet preconditions and consumers
preserve the conclusion.

- **Correctness.** Define the allowed results, effects and preserved facts
  independently of implementation branches. Include errors and order where
  observable. For histories, distinguish safety from progress and state
  assumptions needed for each.
- **Conciseness.** Find two paths that can disagree on one question. Give the
  decision one owner. Delete the second implementation and its redundant
  proof obligations while preserving coverage.
- **Performance.** Define problem size and necessary outputs independently
  of visits, allocations and cache state. State a worst-case or amortized
  work bound and a peak space bound at the chosen boundary. Derive them
  from structure, such as disjoint ranges or decreasing rank. Charge
  retries, misses and old entries examined. Bound retained state and
  scratch by independently defined live data. Account for fan-out and
  repeated calls before extending a local bound.

Before relaxing a bound, seek a smaller representation. Justify any
output term with a witness. Distinguish logical counts, capacity and
bytes. Use benchmarks separately for constant factors.

## Establish the law before repair

Run existing proofs and tests before changes. Isolate prerequisite
refactors. Minimize each failure against an independent oracle.

**Require the law to reject a known defect before repairing it.** Show
that the witness meets the premises and contradicts the exact clause Verus
rejects. Unsupported Rust, missing lemmas and timeouts are proof gaps.
If the defect verifies, strengthen the first missing link. Preserve the
failing law, diagnostic and witness separately from the repair. Keep
unresolved violations reproducible. Challenge a new law with a faulty
variant. Refactors can start from passing laws.

## Simplify and challenge

Keep contracts fixed through the change. Remove duplicate decisions,
state and traversals. Reuse Verus standard library (`vstd`) lemmas,
type invariants and trait contracts. If proofs grow without ruling out
more defects, revisit the representation. Delete redundant reasoning and
reverify. Never narrow inputs, weaken guarantees or increase trust to pass.

Verify the change and replay witnesses and prior mutations. Try a fresh
defect in executable Rust with specs, ghost code and verifier flags fixed.
Require the intended rejection. Try bypassing counted operations. A cost
mutant must preserve results and verify with only its bound disabled.

Run integration and upstream suites. Compare outcomes by case and
isolate regressions. Retire a test only when verification covers its
observable behavior and rejects the corresponding defect.

Report gaps, assumptions and gross and net changes in production,
inline proofs, dedicated proofs and tests.

## Examples

| Weak approach | Stronger approach |
| --- | --- |
| Prove every registered reader wakes. | Prove cached reads agree with fresh lookup after any relevant write. Miss a key, add it through an alias and reread immediately. |
| Prove two flag scanners agree. | Parse once. Derive mode and canonical spelling from the validated flags. Preserve rejection of duplicates. |
| Check a join against one operand. | Prove the least upper bound. Mutate `join(a, b)` to `join(a, a)` for a value unique to `b`. |
| Prove only that widening terminates. | Prove `viable(widen(a,b)) = viable(a) ∩ viable(b)` for integer carriers. For a fixed request, charge each selection change to a lost candidate. |
| Forward every private fact. | Prove a summary suffices under future updates. Send changes once per stable edge. Give late consumers the current summary. |
| Count only insertions. | Prove one visit per new entry in an append-only sequence. Replay a prefix to challenge work. Retain old snapshots to challenge space. |
| Infer delivery from a maximum over received samples. | Subscribe twice to one stream at 3 then 5. Require both views to show 5 before refresh. Suppress the second publication. |
| Infer gap-free resume from increasing IDs. | For a fixed filter, prove any visible prefix plus visible entries after its last ID reconstructs the filtered sequence. |

## Good laws examples

1. **Commuting updates give order independence.** Prove
   `step(step(s,x),y) = step(step(s,y),x)` for all states and inputs.
   [vstd’s fold theorem](https://github.com/verus-lang/verus/blob/ee52eaca819fcd2198b85fc5a058343fb9dff561/source/vstd/seq_lib.rs#L3539-L3586)
   then covers every permutation from the same initial state. Preserve
   multiplicities. Dropping duplicates also requires idempotence.

2. **Cardinality gives an amortized bound.** For finite sets of established
   facts `A` and incoming facts `B`, [inclusion–exclusion](https://github.com/verus-lang/verus/blob/ee52eaca819fcd2198b85fc5a058343fb9dff561/source/vstd/set_lib.rs#L1302-L1336)
   gives `|A ∪ B| − |A| = |B ∖ A|`. Under monotone growth, these increments
   sum to final size minus initial size. Prove each new fact enables at
   most one job to bound starts. Charge failed offers and scans separately.

3. **A left inverse gives injectivity.** For a consistent value `x` with
   an unambiguous prefix encoding `E`, prove for every suffix `t` that
   `parse(E(x) ++ t) = Some((len(E(x)), x))`.
   [Vest](https://github.com/secure-foundations/vest/blob/ed481bb379a65135a14a2637b2c04d43d66bfa4b/vest_lib/src/core/proof.rs#L24-L137)
   derives injectivity using the empty suffix. For a [pair](https://github.com/secure-foundations/vest/blob/ed481bb379a65135a14a2637b2c04d43d66bfa4b/vest_lib/src/combinators/tuple/proof.rs#L8-L28),
   take the second encoding as the suffix of the first. Exact consumption
   leaves the next parser at the right boundary.
