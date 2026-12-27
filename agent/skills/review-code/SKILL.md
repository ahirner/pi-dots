---
name: review-code
description: Review code changes, features, components or Git references for concrete defects and maintainability risks. Return prioritized findings grounded in the requested code.
---

# Review code

Keep reviews read-only. Preserve the checkout and index. Treat explicitly requested fixes as a separate step.

If no subject is provided, ask for it and stop. If the subject is ambiguous after a small discovery pass, ask one clarifying question instead of guessing.

## Review Posture

Prioritize issues that affect users or maintainers. Look for

- real bugs, data loss, corruption, duplicate processing, false success, crashes, races, auth/security failures, and behavior changes,
- code that is harder to evolve because it leaks implementation details, over-models state, hides failures behind cautious fallbacks, or spreads one responsibility across layers,
- dependency, visibility, test, and documentation bloat that creates maintenance risk.

Do not produce a style-nit review. Flag style only when it violates explicit project guidance or makes correctness/evolution worse.

## 1. Resolve the Review Subject

Start with `git status --short --branch` and record the current branch. Keep staged, unstaged, untracked, committed, and requested-ref code separate. Do not assume the subject means local changes just because this is a review skill.

- If it names a git object, range, ref, branch comparison, PR, or working-tree area, use the appropriate git/GitHub plumbing to inspect that exact scope.
- If it describes a feature, behavior, module, or component, locate the owning code first with repository search and history search.
- If it says `on main` or names another ref, inspect that ref without switching branches, using commands such as `git grep <term> <ref>`, `git log <ref> -- ...`, and `git show <ref>:<path>` as needed.
- If the feature is already committed, review the implementation as it exists on the requested ref. Use introducing commits as context.
- If the current branch differs from the requested ref, do not mix them unless the parameter asks for a comparison.

Before opening a large diff,

- extract concrete terms from the parameter,
- search files, commit messages, changed paths, and symbol history,
- identify owning files, public entry points, tests, docs, configuration, and likely call sites,
- stop and ask if multiple plausible subjects remain.

For a change review, establish the base and head.

## 2. Gather Context Beyond the Diff

Before evaluating a change,

- read the full relevant files unless they are generated, huge lockfiles, vendored files, or pure snapshots,
- read nearby tests, types, adapters, service boundaries, configuration, and call sites that exercise the reviewed subject,
- read local guidance such as `AGENTS.md`, `CONVENTIONS.md`, package manifests, test docs, and relevant README sections,
- inspect existing patterns before claiming a new abstraction does not fit,
- verify uncertain library behavior against the version in use when it affects a finding.

For generated/lock/dependency files, review intent and dependency effects instead of dumping their contents.

## 3. Hunt for High-Value Defects

- Trace error paths for silent success on dropped connections, swallowed errors, surprising fallback behavior, wrong exit status, or error context built unconditionally on hot paths.
- Check transitions for invalid state combinations, missing mode transitions, flush/order bugs, stale checkpoints/offsets, duplicate or skipped events, SSR/client hydration mismatches.
- Look for boundary leaks, UI/business/provider details crossing layers, targets knowing concrete store internals, public APIs that should be private, side-effecting code hidden behind pure-looking helpers.
- Check conversions for wrong key/ID mapping, assignment instead of comparison, stale or duplicated metadata, incorrect projection/schema handling, off-by-one ranges, null/empty/undefined cases.
- Trace concurrent operations for races, cancellation/disconnect handling, locks held too broadly, per-row setup that should happen once per flush/relation, leaked tasks/processes/files.
- Check trust boundaries for auth bypasses, incorrect authorization scope, injection paths, accidental data exposure, unsafe environment defaults.
- Look for unbounded N+1 or quadratic work, hot-path copies, repeated setup and bundle growth.
- Check for unused or duplicate dependencies, feature bloat, workspace drift and mixed package managers.
- Look for missing regression coverage, brittle tests and preconditions that mask actual failures.
- Check for stale documentation, duplicate setup, unclear ownership of environment variables and unnecessary ignores.

## 4. Verify Before Flagging

Before reporting a defect,

- trace the exact scenario, input, environment, ref, or branch needed to trigger it,
- prefer a tiny reproduction, targeted test, or command output when feasible,
- distinguish bugs in the reviewed subject from unrelated pre-existing issues,
- do not flag hypothetical problems unless the scenario is realistic and the reviewed subject makes it possible,
- if uncertain, write it as a question or risk, not a finding.

Run cheap, relevant checks when they materially improve confidence, for example `git diff --check`, narrow tests, typecheck/lint for touched packages, dependency checks, or project-specific verification. Attribute results only to the revision and working-tree state actually exercised.

Use Nix for missing tools. Leave running services alone and ask if a restart is necessary.

## 5. Output Format

Lead with findings in severity order. Omit empty sections.

```text
Findings
1. [Severity] Title
   Location: path:line or symbol
   Scenario: concrete conditions needed to trigger it
   Problem: why this is a bug or maintainability hazard
   Fix: smallest safe direction
   Test: focused test or check that would catch it

Quality pressure
- Non-blocking but important maintainability observations, only if they are actionable.

Scope reviewed
- Subject/ref/range and concrete files or symbols reviewed.
- Relevant out-of-scope local changes, if any.
```

| Severity | Impact |
| --- | --- |
| Critical | Security breach, corruption or data loss on a normal path |
| High | Realistic production failure, false success, duplicate work or crash |
| Medium | Reproducible edge case, significant performance regression or concrete maintenance hazard |
| Low | Limited correctness or clarity issue with an actionable fix |

Mention checks only to support findings or explain gaps.

If no high-confidence findings exist, say that directly and list the main risks checked. Avoid praise, flattery, and generic summaries.
