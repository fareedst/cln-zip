# Changelog

## 2026-12-11 — REQ-CLN_ZIP_STAGE_TEMP_CLEANUP close-out

TypeScript in-place prune removes co-located `.archive.*` staging directories after every rewrite attempt via `withCoLocatedArchiveStage` (SC-STAGE-01 success + SC-STAGE-02 failure-path tests). Verification: `cd ts && npm test`; close_out gate allowed; envelope blocking gaps = 0.

## 2026-12-11 — REQ-CLN_ZIP_CLI_GRAMMAR_CATALOG close-out

Operator CLI grammar catalog at `docs/cln-zip-cli-reference.md` (mode lattice, grouped shipped flags, vector-backed recipes, Appendix A for PLAN-only flags) with drift gate `test/cli_reference_doc_test.rb` (SC-CGC-01..07). Hub links from README, project overview, and workflows. Verification: drift test + `./scripts/verify-spines.sh`; `tied_verify` promoted REQ/IMPL; close_out gate allowed; envelope blocking gaps = 0.

## 2026-12-11 — REQ-CLN_ZIP_HELP_FULL_CATALOG close-out

`--help` on Ruby, Go, and TypeScript emits the full OptionParser-aligned flag catalog; `--examples` stays on shared help-spec. TypeScript `npm run build` copies `help-spec.yaml` into `dist/`. Companion: `REQ-CLN_ZIP_DEV_ALL_RUN` (`scripts/dev-all.sh run` tri-spine CLI fan-out with mutate gate). Verification: help token checks S-01..S-06, `./scripts/verify-spines.sh`; close_out gate allowed; envelope blocking gaps = 0.

## 2026-12-11 — REQ-CLN_ZIP_ARCHIVE_QUERY close-out

Composable archive query pipeline (discover → select → protect → inspect → execute → verify) with list/find/dry-run/write modes, keep/path/attribute rules, explainable rule ids, shared help-spec, and tri-spine selection engines. Verification: `ruby test/archive_query_test.rb`, help examples, `./scripts/verify-spines.sh`; close_out gate allowed with advisory inquiry findings.

## 2026-12-03 — REQ-CLN_ZIP_TS_IMPL_PSEUDOCODE_BACKFILL close-out

Brownfield LEAP: full `essence_pseudocode` sidecars for all twelve `IMPL-*_TS` tokens, `essence_pseudocode_path` wiring, repaired `traceability.tests` paths, and three-way block-lead comments in TS tests. Verification: `verify-spines.sh` + pseudocode gates (no runtime change).

## 2026-12-03 — REQ-CLN_ZIP_RUBY_SUFFIX_WAVE_B close-out

Wave B `_RUBY` LEAP: 11 Ruby IMPL suffixed, `ARCH-CLN_ZIP_LIBRARY_LAYOUT` split, `composed_with` triads, `scripts/check-token-refs.sh`. Bundled with TypeScript tri-spine (`REQ-CLN_ZIP_TS_SPINE`) at `d440a2d`. Verification: `verify-spines` + stale-token gate.

## 2026-12-03 — REQ-CLN_ZIP_GO_SPINE close-out

Complete Go implementation spine (CLI, reporter, library API, Class C fixtures) with dual harness documentation. Ruby test battery unchanged; `scripts/verify-both.sh` is the parity gate.