---
name: review-hard
description: "Perform a strict, bug-first code review of the free-form review subject supplied as the single parameter. Use for hard/high-quality reviews, reviewer-grade scrutiny, or checking whether a feature/component/change is maintainable and correct."
---

# Hard Code Review

Review the subject named by the single parameter with reviewer-grade skepticism. The subject is free-form: it may describe a change set, ref, commit range, PR, path, feature, behavior, module, or already-committed implementation. Do not edit, stage, commit, switch branches, or fix code while this skill is active unless the user explicitly asks after the review.

## Parameter

This skill has exactly one parameter: `<review-subject>`.

The parameter is the source of truth. Interpret it as the full review scope, not as one item from a fixed list. Examples such as “staged changes”, “last 2 commits”, “Redis replication source on main”, or “the checkout payment feature” are illustrative only.

If no subject is provided, ask for it and stop. If the subject is ambiguous after a small discovery pass, ask one clarifying question instead of guessing.

## Review Posture

Focus on issues that would matter to a strong maintainer:

- real bugs, data loss, corruption, duplicate processing, false success, crashes, races, auth/security failures, and behavior changes,
- code that is harder to evolve because it leaks implementation details, over-models state, hides failures behind cautious fallbacks, or spreads one responsibility across layers,
- dependency, visibility, test, and documentation bloat that creates maintenance risk.

Do not produce a style-nit review. Flag style only when it violates explicit project guidance or makes correctness/evolution worse.

## 1. Resolve the Review Subject

Start with `git status --short --branch` and record the current branch. Keep staged, unstaged, untracked, committed, and requested-ref code separate. Do not assume the subject means local changes just because this is a review skill.

Resolve the free-form parameter into a concrete review scope:

- If it names a git object, range, ref, branch comparison, PR, or working-tree area, use the appropriate git/GitHub plumbing to inspect that exact scope.
- If it describes a feature, behavior, module, or component, locate the owning code first with repository search and history search.
- If it says `on main` or names another ref, inspect that ref without switching branches, using commands such as `git grep <term> <ref>`, `git log <ref> -- ...`, and `git show <ref>:<path>` as needed.
- If the feature is already committed, review the implementation as it exists on the requested ref; use introducing commits only as context, not as the whole review by default.
- If the current branch differs from the requested ref, do not mix them unless the parameter asks for a comparison.

Prefer a small discovery pass before a large diff:

- extract concrete terms from the parameter,
- search files, commit messages, changed paths, and symbol history,
- identify owning files, public entry points, tests, docs, configuration, and likely call sites,
- stop and ask if multiple plausible subjects remain.

At the end of resolution, know the concrete scope: ref/range, paths, symbols, tests, and docs considered. Include it in the final answer as “Scope reviewed”.

## 2. Gather Context Beyond the Diff

Diffs alone are not enough. Before flagging issues:

- read the full relevant files unless they are generated, huge lockfiles, vendored files, or pure snapshots,
- read nearby tests, types, adapters, service boundaries, configuration, and call sites that exercise the reviewed subject,
- read local guidance such as `AGENTS.md`, `CONVENTIONS.md`, package manifests, test docs, and relevant README sections,
- inspect existing patterns before claiming a new abstraction does not fit,
- use `code_search` or web/search tools only when API/library behavior is uncertain and affects the finding.

For generated/lock/dependency files, review intent and dependency effects instead of dumping their contents.

## 3. Hunt for High-Value Defects

Prioritize reviewed-subject scenarios that actually break:

- **Failure semantics:** silent success on dropped connections, swallowed errors, surprising fallback behavior, wrong exit status, or error context built unconditionally on hot paths.
- **State and ordering:** invalid state combinations, missing mode transitions, flush/order bugs, stale checkpoints/offsets, duplicate or skipped events, SSR/client hydration mismatches.
- **Boundary leaks:** UI/business/provider details crossing layers, targets knowing concrete store internals, public APIs that should be private, side-effecting code hidden behind pure-looking helpers.
- **Data correctness:** wrong key/ID mapping, assignment instead of comparison, stale or duplicated metadata, incorrect projection/schema handling, off-by-one ranges, null/empty/undefined cases.
- **Concurrency and resources:** races, cancellation/disconnect handling, locks held too broadly, per-row setup that should happen once per flush/relation, leaked tasks/processes/files.
- **Security:** auth bypasses, incorrect authorization scope, injection paths, accidental data exposure, unsafe environment defaults.
- **Performance:** obvious unbounded N+1 work, O(n²) on unbounded inputs, hot-path cloning/allocation, repeated expensive setup, bundle/static-size regressions.
- **Dependency hygiene:** unused dependencies, duplicate versions, avoidable feature bloat, missing workspace-shared dependencies, package manager drift.
- **Tests:** missing one focused test for the realistic failure; too many broad or brittle tests; tests that pass only because of unnecessary setup/preconditions.
- **Docs/config:** stale AGENTS/README guidance, duplicated setup instructions, env ownership confusion, defensive ignores for files that are not actually dirty.

## 4. Verify Before Flagging

Be certain before calling something a bug:

- trace the exact scenario, input, environment, ref, or branch needed to trigger it,
- prefer a tiny reproduction, targeted test, or command output when feasible,
- distinguish bugs in the reviewed subject from unrelated pre-existing issues,
- do not flag hypothetical problems unless the scenario is realistic and the reviewed subject makes it possible,
- if uncertain, write it as a question or risk, not a finding.

Run cheap, relevant checks when they materially improve confidence, for example `git diff --check`, narrow tests, typecheck/lint for touched packages, dependency checks, or project-specific verification. Use Nix for missing tools. Do not start, stop, or restart dev servers; if a server restart is needed, ask.

## 5. Output Format

Return only useful review information.

```text
Scope reviewed
- Subject/ref/range and concrete files or symbols reviewed.
- Relevant out-of-scope local changes, if any.

Findings
1. [Severity] Title
   Location: path:line or symbol
   Scenario: concrete conditions needed to trigger it
   Problem: why this is a bug or maintainability hazard
   Fix: smallest safe direction
   Test: focused test or check that would catch it

Quality pressure
- Non-blocking but important maintainability observations, only if they are actionable.

Checks run
- Commands/checks run and results.
- Checks not run, if relevant.
```

Severity guidance:

- **Critical:** security/data loss/corruption in a normal path.
- **High:** realistic production breakage, duplicate/skipped work, false success, crash, auth failure, or severe maintainability trap.
- **Medium:** real edge-case bug, meaningful performance regression, or maintainability issue likely to slow future changes.
- **Low:** small correctness or clarity issue with limited impact.

If no high-confidence findings exist, say that directly and list the main risks checked. Avoid praise, flattery, and generic summaries.
