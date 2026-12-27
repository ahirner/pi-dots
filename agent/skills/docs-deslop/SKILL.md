---
name: docs-deslop
description: Refine technical documentation for accuracy, structure and concision. Remove historical baggage, private references, filler and duplicate inventories from READMEs, architecture guides and specifications.
---

# Deslop technical documentation

Audit and polish technical documentation to produce crisp, authoritative, self-contained guides. Eliminate AI generation artifacts, historical transition residues, speculative design notes, and defensive negative phrasing. Present systems by what they are and how they behave today.

## Scope

- Primary project entry points (`README.md` at root or package level)
- Architecture blueprints (`ARCHITECTURE.md`, `DESIGN.md`)
- Technical specifications, RFCs, and interface guides
- Conformance registries, compatibility logs, and audit reports

Default to the workspace README. Audits are read-only. Preserve unrelated work and leave edits unstaged unless requested.

## Headings

Prohibit conjunctions in titles and headings at every level, including `and`, `&`, `or` and joins using `with`.

- Unify related ideas under a broader common term.
- Split disparate concerns into distinct, focused sections.

| Disapproved | Approved | Rationale |
| --- | --- | --- |
| `## Packaging & Deployment` | `## Distribution` | Captures both packaging and deployment under a unifying domain concept. |
| `### Boundary Translation & Resource Ownership` | `### Boundary translation`<br>`### Resource management` | Splits two disparate technical concerns into focused subsections. |

## Current behavior

- Delete all references to preceding architectures, former implementations, and transition scaffolding.
- Remove phrases like "formerly", "replaces the previous version", "now uses", and "migrated from".
- Eliminate internal scratch notes, raw benchmark traces, and temporary experiment dumps.
- Delete rollout notes, commit references and entire transition narratives.

Preserve current compatibility requirements. A past measurement alone establishes no performance guarantee.

## Structure

- Introduce foundational abstractions (interfaces, data shapes, runtime contracts) before composition flows.
- Keep sections self-contained so readers do not have to jump across the document to assemble context.
- Order use cases by prerequisite.

Reference subsystems at the architectural or library level. Avoid deep, brittle file paths that become stale when directories reorganize.
Keep the exact paths needed to run commands or edit configuration.

| Disapproved | Approved | Rationale |
| --- | --- | --- |
| `Implemented in src/internal/transport/v2/stream_reader.ts:182` | `The streaming transport adapter handles chunked reads.` | Describes the capability at the component level rather than pointing to line numbers. |
| `Check tests/fixtures/payloads/legacy/case_01.json` | `The test suite evaluates recorded payload captures.` | References the test fixture category without tying docs to individual filenames. |

## Terminology

Write directly for engineers and researchers practicing in the field. Avoid condescending preamble and generic tutorials on standard industry tooling.

- Use precise domain terminology without defensive over-explanation.
- Skip introductory tutorials on common tools (e.g. basic git, shell syntax, HTTP fundamentals).
- Jump straight to project-specific contracts, constraints, and invariants.

Explain project-specific concepts on first use. Split awkward sentences joined by semicolons.

## Integration inventory

Keep one authoritative inventory. Examples may name the driver they use. List secret setting names only.

| Disapproved | Approved | Rationale |
| --- | --- | --- |
| Scattering mentions of `Postgres`, `MySQL`, `SQLite`, and `Mongo` across Architecture, Testing, and Deployment. | Architecture defines a generic `DatabaseAdapter`. The `Configuration` matrix inventories the supported engines, connection flags, and secrets. | Extending the system with a new engine modifies only the inventory table. |
| Describing a pipeline as "an HTTP fetcher component". | "An ingestion component retrieving documents over transport protocols (such as HTTP)." | Leaves room for socket, message queue, or filesystem ingestion without rewriting docs. |

## Positive assertions

Remove trailing negative clauses, defensive disclaimers, and unnecessary exclusions. State what the system does affirmatively.
Preserve explicit exclusions that define observable guarantees, including prohibitions on network access.

| Disapproved | Approved | Rationale |
| --- | --- | --- |
| `Do not edit vendored files to avoid drift.` | `Preserve vendored files byte-for-byte.` | Direct affirmative instruction. |
| `The adapter reads chunks and does not drop connection headers.` | `The adapter streams chunks while preserving incoming headers.` | Replaces negative phrasing with positive preservation semantics. |

## Self-Contained Public Knowledge

Eliminate references to private infrastructure, unpublished repos, internal codenames, and undisclosed customer sites.

- Replace internal tool names (e.g. private daemons, custom internal CI wrappers) with standard architectural roles (`the host orchestrator`, `the supervisor process`).
- Anonymize specific customer sites or deployment locations into representative categories (`multi-system deployment`, `high-volume retail branch`).
- Ensure all repository links reference active, publicly resolvable destinations.

Remove private identifiers from paths, diagrams and examples too. Explain inaccessible tools by their inputs and outputs. Flag missing procedures.

## Technical accuracy

Never guess semantics or document aspirational behavior. Check claims against source, tests, manifests and configuration.

- Inspect logic directly in code to explain exact precedence and state transitions.
- Verify whether external URLs and references exist.
- Ensure commands, build steps, and environment flags reflect the active build system.

Verify safe commands with the project toolchain. Use Nix for missing tools. Leave services alone, flag unresolved claims and repair broken anchors.
