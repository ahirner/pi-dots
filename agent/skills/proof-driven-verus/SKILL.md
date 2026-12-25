---
name: proof-driven-verus
description: Guide Rust development with Verus laws for correctness, simpler code or scaling of time and space. Defaults to correctness of recent changes.
---

# Proof-driven development

Take one optional argument, the goal in plain language. By default, review
recent changes for correctness, including uncommitted work. State the
comparison base and scope. A review leaves the repository unchanged. It can
prove stronger laws in a scratch copy and offer them as a patch.

A defect is evidence about the reasoning first and the code second. Each
round closes the gap that let a defect pass, then simplifies the code until
the stronger law holds. Simplifications that preserve behavior can come at any
time. Bug fixes wait until step 4 has rejected the bug.

## Loop

1. **Observe.** Run existing proofs and tests. Reduce the defect to a witness
   that an independent oracle contradicts. Trace the fact from input to
   observable result.
2. **Diagnose.** Start from the unchecked code listed in the
   [law table](#law-table). Name why every check accepted the defect. Look for
   other code with the same cause.
3. **Model.** List each representation, owner, comparison and conversion of the
   fact. Tighten them first where redundant state, catch-all matches or
   implicit panics obstruct a law. Give the fact one owner and exclude invalid
   states through types. What a type guarantees needs no proof. Keep the
   witness failing until step 4 has recorded it.
4. **Reject.** State the law. Verus must reject the current code at the
   intended clause. The witness must meet the premises and contradict that
   clause. Record the failing law, diagnostic and witness separately from the
   repair. Where a proof is infeasible, a type, storage constraint or failing
   test takes this role.
5. **Consolidate.** While the law fails, delete the other representations with
   their comparisons and conversions. List what else changes.
6. **Repair.** Change the owner's executable code until the law holds, then
   delete the laws and lemmas that it makes redundant. Adding `requires`,
   `assume`, `admit` or `external_body`, or weakening `ensures`, changes the
   law instead and returns to step 2. Challenge the law with
   [mutants](#mutants).
7. **Observe again.** Run the largest independent suite immediately, before
   refining proofs or publishing. Every failure starts a new round at step 1.

Return to step 3 and discard the attempt when a second defect shares the
cause, a repair adds a special case, a law needs an exception, or code and
proofs grow while excluding the same defects. Pure refactors start at step 5
from passing laws.

## Diagnosis

| Why the checks accepted it | Correction |
| --- | --- |
| One fact has several representations, such as a check and a query. | Prove one description per thing. Delete the rest or derive them from it. |
| No law covers the decision. | Generalize the nearest law until it does. |
| An assumption hides it: a precondition, exception, undefined term or trusted contract. | Remove or define the assumption. Prove that real callers meet what remains. |
| The law accepts too much. | Add the converse. Refusing, returning nothing and always acting must fail. |
| The law holds only when asked. | Extend it to every later state, including writes through an alias. |
| The bound restates the current algorithm. | Derive a [scaling law](#scaling-laws) from the goal. |
| The decision runs outside checked code. | Move it into checked code before enlarging a model of it. Connect producer to consumer. |
| The oracle or test records an accident. | Settle the intended behavior, then correct the oracle. |

## Laws

State the strongest useful law before choosing an algorithm. Define allowed
results, effects and preserved facts without calling the decision or repeating
its condition.

- **Correctness.** Include errors and order where observable. Separate safety
  from progress and state the assumptions of each.
- **Conciseness.** Find two paths that can disagree on one question. Keep one.
  Prefer one law over whole histories to several about single steps. Promises
  beyond the requirements often cost the most code. List them with their cost
  for the user to decide.
- **Performance.** Demand how time and space scale with the problem, as in
  [scaling laws](#scaling-laws).

Reuse Verus standard library (`vstd`) lemmas, type invariants and trait
contracts. Unsupported Rust, missing lemmas and timeouts are proof gaps.

### Law table

Keep one table beside the proofs with a row per law: its guarantee, whether it
covers executable code or a model, its premises and the adjoining code that it
leaves unchecked. Name the code that establishes each premise. A premise that
states the main promise of the design leaves that promise unproved. Make it the
conclusion of a deeper law. Run the proofs in CI.

## Scaling laws

State the target before reading the implementation, as one formula per
resource over quantities that this repository's callers can name. For example:

`work(sync) ≤ c · (|changed rows| + |emitted events|)`

1. Take the operation from the goal, at its public entry point.
2. Keep only terms that every correct implementation must pay. Justify each
   with an input family that forces it. Visits, queue lengths and cache sizes
   are never terms.
3. Prove the formula over any sequence of calls. Bound space by live data.
4. Count work inside the repository's own storage types, behind private fields,
   so that every access advances a ghost counter.

Code that exceeds the target is a defect for the [loop](#loop), even with
correct results. Change the representation before adding a term.

## Mutants

A mutant is a deliberate defect in executable code. It tests whether a new or
changed law excludes what it claims to exclude, so the law and verifier flags
stay fixed. Pick defects and tooling that fit the repository. Examples:

- Break the decision by hand: return nothing, skip the effect, or add a
  redundant scan against a scaling law.
- Let a fresh agent choose defects from the code before it sees the law.
- List candidates with `cargo-mutants` if available, then verify each diff in a
  scratch copy. It skips code inside `verus! { }`.
  `cargo mutants --workspace --list --json --diff --in-diff changes.diff`

A survivor is equivalent code or a gap for step 2. A mutant rejected at the
clause it violates needs no replay until that contract or its trusted
assumptions change. Other failures, such as timeouts, are inconclusive.

Mutants cannot reveal what a law assumes. Two proofs can reject the same
mutants while one assumes what the other proves, so audit premises separately.
For a model, break its transitions and show a reachable state that exercises
the law.

## Completion

Reverify. Compare integration and upstream outcomes by case. Retire a test when
verification covers its observable behavior and rejects the corresponding
defect.

Report checked bodies, model theorems, trusted assumptions, lost guarantees,
solver cost, and gross and net changes in production, proofs and tests. For
scaling laws, report the growth before and after next to the target.

## Law patterns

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
