# ARCH token classification — compact mnemonic proposal (v0)

**Status:** Proposal (cln-zip pilot). TIED store agents should mine cross-repo history, extend the catalog below, and promote a canonical glossary into methodology `tied-project/vocab/` after sponsor review.

**Traceability:** [REQ-TIED_MULTI_LANGUAGE_CLIENT](../../tied-bundle/docs/multi-language-client-implementation.md) · [PROC-MULTI_LANGUAGE_CLIENT](../../tied-bundle/docs/multi-language-client-implementation.md) · client [multi-language-implementation.md](multi-language-implementation.md) (behavioral vs layout ARCH)

**Intent:** Make each `ARCH-*` token name carry a **fixed-size classification payload** so indexes, grep, linters, and analytics can treat architecture decisions as typed data without opening every detail file.

---

## Name grammar

```text
ARCH-{DOMAIN}_{FEATURE…}_{KC6}[_{PAR}][_{LANG}]
```

| Segment | Required | Notes |
| --- | --- | --- |
| `DOMAIN` | yes | Product or program prefix after `ARCH-` (e.g. `CLN_ZIP`, `TIED`) |
| `FEATURE…` | yes | Human slug; one or more `_` parts (`REPORTER`, `LIBRARY_LAYOUT`) |
| `KC6` | yes (new enrollments) | **Six characters**, uppercase letters only — encodes kind + coupling (below) |
| `PAR` | optional | Parity witness tag: `PA`, `PB`, or `PC` when ARCH exists mainly to anchor Class A/B/C proof |
| `LANG` | optional | **Terminal only:** `_RUBY`, `_GO`, `_TS`, … per [multi-language-client-implementation.md](../../tied-bundle/docs/multi-language-client-implementation.md) |

**Parse order (right to left):**

1. Strip `_{LANG}` if it matches the project spine list.
2. Strip `_{PA|PB|PC}` if present.
3. Strip trailing `_{KC6}` if it matches `[A-Z]{6}` and the first three letters are a registered **kind** code.
4. Remainder is `DOMAIN` + `FEATURE` for display and stem grouping.

**Stem grouping:** Two tokens that share the same path after removing `_{KC6}`, optional `_{PAR}`, and `_{LANG}` are **classification siblings** (e.g. behavioral `…_LIBRARY_LAYOUT_BHCDOM` vs layout `…_LIBRARY_LAYOUT_LAYGEN_RUBY`).

**Brownfield:** Unsuffixed legacy tokens (no `KC6`) remain valid until a LEAP rename wave adds the mnemonic.

---

## KC6 encoding (compact mnemonics)

`KC6` is one underscore-delimited segment of **exactly six ASCII letters**, split **3 + 3**:

```text
KC6 = KIND3 + COU3
```

| Positions | Field | Meaning |
| --- | --- | --- |
| 1–3 | `KIND3` | Architectural **kind** (what layer the decision fixes) |
| 4–6 | `COU3` | **Coupling** (how the decision relates to data, control, and environment) |

**Examples:**

| KC6 | Read as | Typical polyglot shape |
| --- | --- | --- |
| `BHCPRS` | K: behavioral contract · C: presentation | `ARCH-…_BHCPRS` (no `LANG`) |
| `BHDCTL` | K: behavioral decomposition · C: control | unsuffixed |
| `BHDSAF` | K: behavioral decomposition · C: safety | unsuffixed |
| `BHCDOM` | K: behavioral contract · C: domain | unsuffixed |
| `BHCENV` | K: behavioral contract · C: environment | unsuffixed; mechanism still in IMPL |
| `LAYGEN` | K: layout · C: generic | `…_LAYGEN_RUBY` |
| `RTMDOM` | K: runtime substrate · C: domain | `…_RTMDOM_GO` |
| `METGEN` | K: methodology · C: generic | `ARCH-TIED_…_METGEN` |

Full token examples (cln-zip):

```text
ARCH-CLN_ZIP_REPORTER_BHCPRS
ARCH-CLN_ZIP_ARGV_PRESCAN_BHCCTL
ARCH-CLN_ZIP_PRUNER_PIPELINE_BHDSAF
ARCH-CLN_ZIP_ARCHIVE_PROBE_BHDDOM
ARCH-CLN_ZIP_MACOS_BOUNDARY_BHCENV
ARCH-CLN_ZIP_LIBRARY_LAYOUT_BHCDOM
ARCH-CLN_ZIP_LIBRARY_LAYOUT_LAYGEN_RUBY
ARCH-CLN_ZIP_ZIP_IO_RTMDOM_GO
ARCH-TIED_MULTI_LANGUAGE_CLIENT_LAYOUT_METGEN
```

---

## Registered KIND3 codes (v0)

| KIND3 | Kind | Encode when |
| --- | --- | --- |
| `BHC` | Behavioral **contract** | Spine-neutral observable contract: CLI semantics, I/O channels, invariants, embedder surface — one record per cross-spine obligation |
| `BHD` | Behavioral **decomposition** | Spine-neutral **structure of behavior**: pipelines, stages, roles, boundaries between modules (not file paths) |
| `LAY` | **Layout** / embedding | Per-spine module graph, load order, package paths, directory mapping |
| `RTM` | **Runtime substrate** | Per-spine stdlib/OS/library strategy to realize a behavioral contract (raw ZIP, async runtime, etc.) |
| `MET` | **Methodology** / repo posture | TIED layout, polyglot ownership, validation tooling — not product behavior |

**Reserved for catalog expansion (do not assign until corpus review):** `INT` (integration seam), `SEC` (security boundary), `OBS` (observability), `CFG` (configuration surface), `TST` (test harness / witness layout), `OPS` (operator/deploy), `DAT` (persistence/schema).

---

## Registered COU3 codes (v0)

| COU3 | Coupling | Encode when |
| --- | --- | --- |
| `PRS` | Presentation / policy | Output channels, formatting, color, dry-run *mode*, sorting for display — invariant to archive bytes |
| `CTL` | Control / orchestration | Argv shaping, ordering of stages, dispatch — not byte-level domain rules |
| `DOM` | Domain / content-bound | Rules over paths, entries, signatures, fixtures, formats |
| `SAF` | Safety / transactional | Fail-closed, atomicity, isolation, validation gates |
| `ENV` | Environment contract | Platform product boundary, required external capabilities — **semantics only**; syscalls belong in IMPL / `RTM` |
| `GEN` | Generic / unspecified | Default for `LAY`, `RTM`, `MET` when coupling adds no analytic value |

**Reserved for catalog expansion:** `IPC`, `NET`, `AUT` (authn/z), `PRV` (privacy), `CMP` (compliance), `PER` (performance budget), `I18` (locale), `EXT` (extension/plugin).

When a decision spans multiple couplings, pick the **dominant** coupling for the `decision` field; record secondary tags in detail YAML (`taxonomy.secondary_coupling: [CTL, SAF]`) until a second mnemonic convention exists.

---

## Parity tags (optional)

| PAR | REQ parity class | Use on ARCH when |
| --- | --- | --- |
| `PA` | Class A (mandatory all spines) | Token is primarily the structural anchor for a cross-spine metric |
| `PB` | Class B (optional / spine-specific) | ARCH documents an optional spine-only contract |
| `PC` | Class C (shared fixture equivalence) | ARCH ties shared bytes / golden I/O to behavioral records |

Example: `ARCH-CLN_ZIP_ARCHIVE_PROBE_BHDDOM_PA`

---

## Validation rules (for linters)

1. `KC6` must match `^[A-Z]{6}$` and `KIND3` must be in the registered kind table.
2. `COU3` must be in the registered coupling table (or `GEN`).
3. If `LANG` is present, `KIND3` should be `LAY`, `RTM`, or (rarely) `BHC`/`BHD` for Class B spine-only contracts — otherwise **warn**.
4. If `LANG` is absent and `KIND3` is `LAY` or `RTM` — **warn** (likely missing spine suffix).
5. Feature slugs must not equal reserved segments: spine codes, `PA`/`PB`/`PC`, or any registered `KIND3`/`COU3`/`KC6`.

**Detail YAML mirror (optional):** `taxonomy.kc6: BHCPRS` must match the token suffix when both are present.

---

## Retroactive mapping (cln-zip inventory — illustrative)

| Legacy token | Proposed KC6 | Notes |
| --- | --- | --- |
| `ARCH-CLN_ZIP_REPORTER` | `BHCPRS` | |
| `ARCH-CLN_ZIP_ARGV_PRESCAN` | `BHCCTL` | |
| `ARCH-CLN_ZIP_PRUNER_PIPELINE` | `BHDSAF` | pipeline = decomposition + safety |
| `ARCH-CLN_ZIP_ARCHIVE_PROBE` | `BHDDOM` | |
| `ARCH-CLN_ZIP_GITIGNORE_ENGINE` | `BHCDOM` | engine contract |
| `ARCH-CLN_ZIP_PROCESS_HOOKS` | `BHCCTL` | hook surface |
| `ARCH-CLN_ZIP_MACOS_BOUNDARY` | `BHCENV` | scrub Ruby-only prose to IMPL on LEAP |
| `ARCH-CLN_ZIP_LIBRARY_LAYOUT` (behavioral) | `BHCDOM` | after Wave B split |
| `ARCH-CLN_ZIP_LIBRARY_LAYOUT_{RUBY,GO,TS}` | `LAYGEN` | |
| `ARCH-CLN_ZIP_REPORTER_{GO,TS}` | `LAYGEN` | layout/placement for classify |
| `ARCH-CLN_ZIP_ZIP_IO_{GO,TS}` | `RTMDOM` | |
| `ARCH-TIED_MULTI_LANGUAGE_CLIENT_LAYOUT` | `METGEN` | methodology |

---

## Brief for the TIED store agent (cross-repo catalog research)

The next agent working in the **TIED methodology store** (and representative client repos) should **not** invent ad hoc `KC6` values. It should **mine history**, cluster decisions, then **extend** the KIND3/COU3 tables and reserved lists above with evidence counts and example tokens.

### What to search

| Source | Commands / paths |
| --- | --- |
| ARCH indexes | `architecture-decisions.yaml` in store + top N client repos |
| ARCH detail bodies | `tied-project/architecture-decisions/ARCH-*.yaml`, inherited `tied-bundle/architecture-decisions/` |
| Polyglot docs | `multi-language-client-implementation.md`, client `vocab/multi-language-implementation.md` |
| LEAP / Wave B artifacts | `working/**/PLAN.md`, `library-layout-split-spec.md`, `arch-token-guide.md` |
| Impl pairing | `related_decisions`, `composed_with`, behavioral vs `_*_{GO,TS,RUBY}` siblings |
| Code annotations | `grep -r '\[ARCH-'` — find tokens only in comments vs enrolled in YAML |
| Anti-patterns | Detail `decision:` fields naming `OptionParser`, `rubyzip`, `go test`, file paths without matching `LAY`/`RTM` token |

### What is most important to identify

1. **Disposition accuracy (polyglot)** — For each unsuffixed ARCH, is the text spine-neutral? If not, classify as split candidate (behavioral `BHC*` + layout `LAYGEN_{LANG}` + optional `RTM*`).
2. **Kind confusion** — Pipelines and “engines” split across `BHC` vs `BHD`; document a **decision rule** with 5+ real examples per bucket.
3. **Coupling dominance** — Same feature area (e.g. CLI, I/O, security) repeated across repos; ensure `COU3` separates presentation from domain from safety **reliably**.
4. **Missing spine twins** — Behavioral `BHC*` exists but no `LAYGEN`/`RTMDOM` per active spine where `implementation_approach` names runtime APIs.
5. **Methodology vs product** — `ARCH-TIED_*`, `ARCH-MODULE_VALIDATION`, language selection — confirm `METGEN` or new `MET*` / `CFG*` codes.
6. **Cross-cutting surfaces** — Reporter, logging, metrics, auth, config flags — frequency of each; propose new `KIND3` only when `BHC`/`BHD` + `COU3` cannot discriminate.
7. **Proof role** — Which ARCH rows exist only to support Class A metrics? Tag `PA` frequency and whether `PA` should be required on all mandatory parity ARCH.
8. **Stem families** — Group by FEATURE stem; each family should have at most one unsuffixed `BHC*`/`BHD*` contract per concern plus `LAY`/`RTM` siblings.

### What to clarify before encoding

| Question | Why it matters for `KC6` |
| --- | --- |
| Is the decision **observable by users/tests** without naming runtime? | If yes → `BHC`/`BHD`; if only paths/APIs → `LAY`/`RTM` |
| Would two spines **pass the same test metric** with different internals? | Behavioral kind + shared REQ; internals → `RTM` |
| Is the text about **ordering** or **bytes**? | `CTL` vs `DOM` |
| Is failure mode **transactional**? | Prefer `SAF` as dominant COU3 even when `DOM` rules exist |
| Is “macOS only” product policy or Ruby load path? | `BHCENV` vs `LAYGEN_RUBY` |

### Deliverables from catalog research

1. **Extended registry** — Markdown table: `KC6` → definition → min count across repos → 3 example tokens → counterexamples.
2. **Assignment rubric** — One-page flowchart for agents authoring new ARCH (when to use each `KIND3`/`COU3`).
3. **Lint spec** — Regex + warn/fail matrix for `tied_project_lint` or `validate_tokens.sh` extension.
4. **Migration policy** — New-only vs mandatory backfill; relationship to Wave B renames in polyglot clients.
5. **Promotion path** — Copy finalized glossary to TIED store `tied-project/vocab/arch-token-classification.md` and link from `tied-bundle/vocab/routing.md` on refresh.

### Corpus features to extract (make ARCH names analytic)

Treat each legacy ARCH record as a row and extract:

- `has_lang_suffix`, `inherited_from_bundle`, `status`, count of `traceability.implementation` by spine
- Language tokens per 100 words in `decision` and `implementation_approach.summary`
- Count of `REQ-*` vs `IMPL-*` in cross_references
- Presence of file paths, class names, stdlib names
- Pairing: same FEATURE stem with and without `_GO`/`_TS`/`_RUBY`

**Goal:** Every proposed new `KIND3`/`COU3` must map to a **cluster of at least ~5** real ARCH records across repos, or stay in **Reserved** until the cluster appears.

---

## Why six characters

- **Fixed width** — `_[A-Z]{6}` is a single-token suffix; easy column in CSV exports of `architecture-decisions.yaml`.
- **Kind + coupling in one segment** — avoids `_K1_C2` ambiguity with multi-part feature slugs like `LIBRARY_LAYOUT`.
- **Room to grow** — New kinds use new `KIND3`; new coupling axes use new `COU3`; avoid overloading `KC6` with parity or language (those stay separate segments).
- **Human skim** — `BHCPRS` reads as “behavioral contract, presentation” after one page of training.

---

## Self-check

- [ ] New ARCH enrollments include `KC6` before optional `LANG`.
- [ ] `decision` text contains no spine API names when `KIND3` is `BHC` or `BHD`.
- [ ] Layout and runtime decisions use `LAYGEN` / `RTMDOM` (or appropriate `COU3`) plus terminal `LANG`.
- [ ] TIED store catalog research updated reserved lists before assigning new `KIND3`/`COU3`.
- [ ] Client routing row points here when keywords `ARCH`, `KC6`, `behavioral ARCH`, `taxonomy` match.