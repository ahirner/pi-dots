---
name: rust-verify-with-verus
description: Develop and verify Rust contracts using Verus. Use to plan layered specifications, turn errors into laws and repairs, reject more defects within a proof budget, simplify representations, audit premises, or prove time and space bounds.
---

# Proof-driven development

For a new specification or a gap between local proofs and public behavior,
start with [spec-planning](#spec-planning). Errors go through the
[error catalog](#error-catalog). Proofs that should reject more defects go
through the [topic expansion](#topic-expansion). Otherwise, review recent
changes for correctness, including uncommitted work. State the comparison base
and scope. A review leaves the repository unchanged. It can prove stronger laws
in a scratch copy and offer them as a patch.

Use the project's verifier and flags. Use Nix for missing tools. Keep review
artifacts and mutants in a scratch copy. Preserve user changes and staging
boundaries during implementation.

A defect is evidence about the reasoning first and the code second. A repair
waits until a law has rejected the defect. Simplifications that preserve
behavior can come at any time.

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
For stronger specifications and reusable lemmas, see [law patterns](references/law-patterns.md).

### Law table

Keep one table beside the proofs with a row per law. Record its guarantee, whether it
covers executable code or a model, its premises and the adjoining code that it
leaves unchecked. Name the code that establishes each premise. A premise that
states the main promise of the design leaves that promise unproved. Make it the
conclusion of a deeper law. Run the proofs in CI.

## Scaling laws

State the target before reading the implementation, as one formula per
resource over quantities that this repository's callers can name. See the
[incremental sync example](references/scaling-laws.md) for a worked bound.

1. Take the operation from the goal, at its public entry point.
2. Keep only terms that every correct implementation must pay. Justify each
   with an input family that forces it. Visits, queue lengths and cache sizes
   are never terms.
3. Prove the formula over any sequence of calls. Bound space by live data.
4. Count work inside the repository's own storage types, behind private fields,
   so that every access advances a ghost counter.

Code that exceeds the target is an entry for the [error catalog](#error-catalog),
even with correct results. Change the representation before adding a term.

## Mutants

A mutant is a deliberate defect in executable code. It tests whether a new or
changed law excludes what it claims to exclude, so laws, proofs and verifier
flags stay fixed. Judge mutants in a scratch copy and discard those that do not
compile. Pick defects and tooling that fit the repository. See the
[mutation examples](references/law-patterns.md#mutation-examples).

| Verdict | Condition |
| --- | --- |
| Rejected | A stated contract fails at an exit that the mutant can reach. |
| Broken | Only a proof step fails. The contract may still allow the mutant. |
| Inconclusive | The solver runs out of resources, or the failing exit lies before the mutated code. |
| Survivor | All proofs pass. The mutant is equivalent code or has one of the [causes](#causes). |

A function body can break only its own proof. One verifier run can therefore
carry one mutant in every function and check only the modules concerned. A
constant or function that specifications read changes the meaning of the laws.
Judge each of its mutants alone, against all proofs.

A rejected mutant needs no replay until that contract or its trusted assumptions
change. Mutants cannot reveal what a law assumes. Two proofs can reject the same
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

## Playbooks

### spec-planning

Use this before choosing a proof strategy when local contracts can all hold
while the user gets a wrong answer. The output is a theorem and a plan for
discharging its premises.

| Input | What to fix |
| --- | --- |
| Public behavior | Supported inputs, observable results, failures, effects and legal histories. |
| Endpoint | Last decision the theorem must cover and what may remain trusted. |
| Budget, if given | Workload, baseline and costs to compare, including inline proof code. |

1. **Find a distinction.** Choose two behaviors the current laws confuse.
   For example, swapping two Boolean fields preserves their types and changes
   the value read by name. Check published models against the distinction
   before adopting their rules. Name any assumptions the project must replace.
2. **State the outer law.** Define admission independently of success. A
   compiler must produce a translation for every admitted program, even one
   that loops. Choose one translation before quantifying over call histories.
   Relate initial states, preserve the relation across calls and distinguish
   waiting from divergence.
3. **Work backward.** For each premise in the [law table](#law-table), name
   the producer, first consumer and law that supplies it. Separate logical
   values, execution order and representation where they can change
   independently. Keep the mathematics in proof modules. Give each executable
   decision one owner.
4. **Challenge three different failures.** Audit inherited trust. A separate
   Verus root can keep adapter assumptions out of the model. Construct one
   interpretation satisfying the premises together. Exhibit reachable inputs
   for each consequential case. Then hold the laws fixed and derive the wrong
   observation for a changed transition. A failed helper proves none of these.
5. **Separate cost from safety.** Define eligible alternatives independently
   of the chooser. A wider register can preserve every observation and still
   lose on cost. Prove what a cheaper rival would break. State separately
   whether an algorithm can find the optimum.
6. **Close the plan.** Order the proofs by dependency. Give each a witness,
   a defect it must exclude and an acceptance criterion. Map the original
   workload to direct rules, proved translations and gaps. Mark the first
   unchecked connection to production.

Reopen a law when its domain, observations or trust change. Show the affected
case and cost before accepting the change. Route confirmed errors to the
[error catalog](#error-catalog) and existing laws to
[topic expansion](#topic-expansion).

### Error catalog

One run turns known errors into laws that fail on the current code, and repairs
the code until they hold.

| Input | Meaning | Examples |
| --- | --- | --- |
| **Errors**, required | Where true errors come from. | Open issues. Reports from users. Own programs judged by an independent oracle. |
| **Goal**, optional | The condition that ends the run. | No error of one cause is left, which is the default. |
| **Proof budget**, optional | The proof code that the run may add. Executable code that moves into checked files counts too. | 2 kB. |

1. **Collect.** Reduce each error to a witness that the oracle contradicts. To
   find more, put correct programs into contexts that must not change their
   meaning, such as another thread, a restart or a generic caller. Save the
   outcomes and sizes as the baseline.
2. **Catalog.** Trace each witness to the decision that goes wrong. Note the
   place, the [cause](#causes) and the law that would reject it. An accident of
   the oracle is no error.
3. **Choose the topic by cause, not by symptom.** The one sentence that all
   witnesses of a group violate is its theorem. Hold back some of them, or
   collect new ones after the repair.
4. **Give the fact one owner.** List every representation, comparison and
   conversion of it. Exclude invalid states through types. What a type
   guarantees needs no proof.
5. **Reject.** Move the present decision unchanged into checked code and state
   the law. Verus must fail at the intended clause, for the reason that the
   witness shows. Let CI record this commit before the repair. Where a proof is
   infeasible, a type or a failing test takes this role.
6. **Repair.** Delete the other representations, then change the owner until the
   law holds. Adding `requires`, `assume`, `admit` or `external_body`, or
   weakening `ensures`, changes the law instead. Connect the laws of the topic in
   the theorem from step 3.
7. **Observe again.** Judge the errors held back. Compare a large set of programs
   with the previous build. Keep the old decisions as permanent
   [mutants](#mutants), and lose no rejected one. Then run the largest
   independent suite.

Discard the attempt and return to step 3 when a repair adds a special case or a
law needs an exception.

#### Causes

| Why the checks accepted it | Correction |
| --- | --- |
| **No law** covers the decision. | Generalize the nearest law until it does. |
| **The law is too weak.** It allows a refusal, an empty answer or a wrong later state. | Add the converse. Extend it to every later state, including writes through an alias. |
| **The law is wrong.** It repeats the condition of the code, restates its cost or records an accident. | State the result independently. Settle the intended behavior first. |
| **An assumption fails.** A precondition, an exception or a trusted contract hides the error. | Remove it, or prove that real callers meet it. |
| **The decision is made outside checked code**, often by a second representation. | Keep one description and move it into checked code. Connect producer to consumer. |

### Topic expansion

One run makes the proofs of a topic reject more defects within a budget of proof
code. Known bugs of the topic count as mutants, and a law is worth the mutants
that it rejects.

| Input | Meaning | Examples |
| --- | --- | --- |
| **Topic**, required | A property of the program. It selects the executable files that decide it. | Numeric results. Compile time. Crash recovery. |
| **Goal**, required | A measurable condition that ends the run. | Reject every mutant that gives a wrong number. Keep all laws with a third less proof code. |
| **Proof budget**, optional | The most proof code at the end, and the most solver time if it matters. | 40 kB. Default: the size at the start. |

Ask for a missing topic or goal. Before the first change, write down the files,
the condition and the budget. They stay fixed for the run. Proof code is
everything that only Verus reads: contracts, specification functions, lemmas,
proof steps and trusted assumptions.

1. **Measure.** Judge every mutant of the files and save the verdicts. Use the
   mutation runner of the repository, or write one that takes its candidates
   from `cargo mutants --list --json` and follows [Mutants](#mutants). Record the
   size of executable code and proof code, and the solver cost of each function.
   Keep this baseline until the report.
2. **Explain the survivors.** Group them by function and find the cause in the
   [causes](#causes). Survivors in one function usually share it. Set
   aside equivalent code, such as `<` for `<=` in a minimum, and mutants that
   belong to another topic.
3. **State one law** for the group that matters most to the goal. Prefer a law
   over a chain of functions to a clause for each. Judge only the survivors,
   which takes seconds, and keep the law if it rejects them. When it rejects the
   current code, continue with step 5 of the [error catalog](#error-catalog).
4. **Keep every rejection.** Judge all mutants and compare them with the
   baseline. Inspect a lost one before restoring a clause, because the baseline
   can hold a false verdict.
5. **Shrink the proof code** as in [Reduction](#reduction), then repeat step 4.
   Change executable code to ease a proof only where no rejected mutant lies,
   and preserve its behavior and speed.
6. **Judge the gain.** Name what each newly rejected group would have done to a
   user: a wrong result, a slower one or nothing. A law that serves only another
   topic waits for the run on that topic.
7. **Repeat** from step 2 until the goal is met, or until only the mutants set
   aside remain. If the goal does not fit the budget, stop and report the price
   of each remaining law for the user to decide.
8. **Report** as in [Completion](#completion), and add the mutants rejected, lost
   and surviving, with their causes. Check in the list of survivors and let CI
   fail on one that is missing from it.

#### Held-out verifier

A suite that judges the whole program, such as a conformance suite, measures a
run honestly only while the run does not learn from it.

- Take defects from the laws, the specification and your own programs. Leave the
  cases of the suite and its list of failures unread.
- Give every commit a hypothesis about the result: no change for proofs and
  refactoring, a number of gained cases for a repair. A repair starts with the
  law or program that fails.
- Work on while the suite judges the previous commits. Submit the next ones
  together when its result is in, so that no measurement is cut short.
- Compare the sum of the hypotheses with the cases gained and lost. A difference
  refutes a commit. Find it, and state the violated law before the repair.
- The suite must report gains as well as losses. A case that you have read no
  longer counts as held out.

#### Reduction

Shorter names and denser lines save nothing. Delete in this order:

1. Definitions and lemmas without a user. A theorem without a caller can be a
   law.
2. Contracts of functions with one caller. Inline the function, and keep it only
   if the proof of the caller fails without the intermediate claim.
3. Loops that a library function with a specification replaces, such as a
   membership test.
4. Invariants that another representation makes unnecessary. A shared value needs
   no proof that its index is in range. A fact that stays true for the whole run
   needs an uninterpreted predicate, not a list in every contract.
5. Proof steps, clauses of lemmas and trusted conclusions that all proofs pass
   without. Keep the premises of trusted contracts, because they limit what is
   assumed.
6. Clauses of executable contracts. Record which clauses fail for each mutant. A
   clause can go if it never fails alone, no other proof uses it and no law
   promises it.
7. Special cases that a more general law covers.

Test the deletions one by one, then together, because each of two clauses can be
redundant only while the other remains.

#### Solver cost

- A proof that passes in one spelling and fails in another lacks a fact. State
  the fact.
- `--output-json --time-expanded` lists the cost of each function. Compare it
  under several seeds (`--smt-option smt.random_seed=1`). A shorter form that
  nears the resource limit under one seed is too fragile to keep.
- A law that slows another proof usually exposes a quantifier. Name its extreme
  cases, or choose a premise that needs no lemma.
- Call an unstable lemma explicitly instead of broadcasting it. Lemmas for a
  module-level `broadcast use` belong in another module or a child module.
