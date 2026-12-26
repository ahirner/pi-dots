---
name: de-slop-docs
description: "Audit and refine technical documentation, READMEs, architecture guides, and specifications. Removes conversational filler, AI slop, historical transition narratives, and scattered entity listings while enforcing conjunction-free headings, positive assertions, and single-point inventories."
---

# Documentation Refinement (de-slop-docs)

Audit and polish technical documentation to produce crisp, authoritative, self-contained guides. Eliminate AI generation artifacts, historical transition residues, speculative design notes, and defensive negative phrasing. Present systems by what they are and how they behave today.

## Target Documents

This skill evaluates any documentation file qualifying as an entry point, overview, or technical reference:

- Primary project entry points (`README.md` at root or package level)
- Architecture blueprints (`ARCHITECTURE.md`, `DESIGN.md`)
- Technical specifications, RFCs, and interface guides
- Conformance registries, compatibility logs, and audit reports

**Default target:** The primary project entry document (typically the root `README.md`). When no path is specified, locate the root entry document or the top-level document of the active workspace.

## Guiding Principles

### 1. Conjunction-Free Headings

Headings must designate a single cohesive concept. Avoid conjunctions (`and`, `&`, `or`, `with`) in titles and section headers. 

- Unify related ideas under a broader common term.
- Split disparate concerns into distinct, focused sections.

| Disapproved | Approved | Rationale |
| --- | --- | --- |
| `## Packaging & Deployment` | `## Distribution` | Captures both packaging and deployment under a unifying domain concept. |
| `### Boundary Translation & Resource Ownership` | `### Boundary translation`<br>`### Resource management` | Splits two disparate technical concerns into focused subsections. |
| `## Build and Test Pipeline` | `## Verification pipeline` | Unifies build, lint, and test stages under automated verification. |

### 2. Status Quo Focus

Documentation reflects current behavior. It is not a changelog, migration narrative, or developer diary. 

- Delete all references to preceding architectures, former implementations, and transition scaffolding.
- Remove phrases like "formerly", "replaces the previous version", "now uses", and "migrated from".
- Eliminate internal scratch notes, raw benchmark traces, and temporary experiment dumps.

| Disapproved | Approved | Rationale |
| --- | --- | --- |
| `The v2 engine replaces the hand-written regex parser that the previous version needed.` | `The engine parses structured tokens using the native grammar compiler.` | States what the engine does today without dredging up discarded code. |
| `Profiling commit 8f1b2c on an M5 Pro showed 14 paragraphs of alloc counts and raw flamegraph samples...` | `Validation runs under the test harness, asserting zero allocation growth after warmup.` | Condenses developer diary notes into a verifiable runtime invariant. |

### 3. Sequential Use-Case Structure

Structure content by use cases arranged in logical prerequisite sequence. A reader must understand foundational components before encountering complex compositions.

- Introduce foundational abstractions (interfaces, data shapes, runtime contracts) before composition flows.
- Keep sections self-contained so readers do not have to jump across the document to assemble context.
- Abstract Order: Unique Properties → Configuration → Composition/Usage → Verification → Extension.

### 4. Conceptual Library References

Reference subsystems at the architectural or library level. Avoid deep, brittle file paths that become stale when directories reorganize.

| Disapproved | Approved | Rationale |
| --- | --- | --- |
| `Implemented in src/internal/transport/v2/stream_reader.ts:182` | `The streaming transport adapter handles chunked reads.` | Describes the capability at the component level rather than pointing to line numbers. |
| `Check tests/fixtures/payloads/legacy/case_01.json` | `The test suite evaluates recorded payload captures.` | References the test fixture category without tying docs to individual filenames. |

### 5. Domain Practitioner Terminology

Write directly for engineers and researchers practicing in the field. Avoid condescending preamble and generic tutorials on standard industry tooling.

- Use precise domain terminology without defensive over-explanation.
- Skip introductory tutorials on common tools (e.g. basic git, shell syntax, HTTP fundamentals).
- Jump straight to project-specific contracts, constraints, and invariants.

### 6. Extensible Scope Abstraction

Capabilities must be framed at their true architectural scope rather than their initial transport or driver binding. Furthermore, concrete drivers, backends, or plugins must be declared in **one single inventory location**.

- Name the broader architectural capability rather than a narrow protocol (e.g. *ingestion* or *transport* rather than solely *HTTP fetch*; *storage sink* rather than solely *disk writer*).
- **Single-point inventory rule:** Concrete integrations (supported cloud providers, storage engines, protocol drivers) must appear in exactly one centralized configuration table or inventory section.

| Disapproved | Approved | Rationale |
| --- | --- | --- |
| Scattering mentions of `Postgres`, `MySQL`, `SQLite`, and `Mongo` across Architecture, Testing, and Deployment. | Architecture defines a generic `DatabaseAdapter`. The `Configuration` matrix inventories the supported engines, connection flags, and secrets. | Extending the system with a new engine modifies only the inventory table. |
| Describing a pipeline as "an HTTP fetcher component". | "An ingestion component retrieving documents over transport protocols (such as HTTP)." | Leaves room for socket, message queue, or filesystem ingestion without rewriting docs. |

### 7. Positive Affirmative Assertions

Remove trailing negative clauses, defensive disclaimers, and unnecessary exclusions. State what the system does affirmatively.

| Disapproved | Approved | Rationale |
| --- | --- | --- |
| `The compiler emits core Wasm and does not make ambient network requests or touch disk.` | `The compiler emits core Wasm in an isolated, pure environment.` | Positive declaration of isolation replaces trailing negative clauses. |
| `Do not edit vendored files to avoid drift.` | `Preserve vendored files byte-for-byte.` | Direct affirmative instruction. |
| `The adapter reads chunks and does not drop connection headers.` | `The adapter streams chunks while preserving incoming headers.` | Replaces negative phrasing with positive preservation semantics. |

### 8. Self-Contained Public Knowledge

Eliminate references to private infrastructure, unpublished repos, internal codenames, and undisclosed customer sites. 

- Replace internal tool names (e.g. private daemons, custom internal CI wrappers) with standard architectural roles (`the host orchestrator`, `the supervisor process`).
- Anonymize specific customer sites or deployment locations into representative categories (`multi-system deployment`, `high-volume retail branch`).
- Ensure all repository links reference active, publicly resolvable destinations.

### 9. Ground-Truth Technical Verification

Never guess semantics or document aspirational behavior. Verify technical claims against running code, test suites, and live endpoints before writing.

- Inspect logic directly in code to explain exact precedence and state transitions.
- Verify whether external URLs and references exist.
- Ensure commands, build steps, and environment flags reflect the active build system.

## Refinement Workflow

When refining a target document:

1. **Inventory Scope:** Identify the primary document qualifying for refinement.
2. **Scan Headings:** Strip conjunctions (`&`, `and`, `or`) and replace them with unified domain terms or separated headings.
3. **Excise Slop and AI Artifacts:** Delete narrative developer diaries, conversational filler, speculative musings, and raw profiling dumps. Replace sentences joined awkwardly (`;`) with normal sentences.
4. **Prune Historical Residues:** Remove references to predecessor architectures, legacy versions, and migration histories.
5. **Centralize Concrete Entities:** Find ambiguous terms and abstract those to less variants, yet explain them in intros if they are unique to the project and not clear for domain experts.
6. **Affirmative Phrasing:** Rewrite trailing negative clauses (`... and does not ...`) into direct positive statements.
7. **Verify Technical Truth:** Test the documented commands, check referenced links, and verify semantic contracts against source code.
