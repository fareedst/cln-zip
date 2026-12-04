# ARCH token guide (pseudo-code comments)

**Do not** open new ARCH tokens in this REQ unless LEAP proposal required.

| IMPL | `traceability.architecture` in YAML | Pseudo-code comment rule |
| --- | --- | --- |
| `IMPL-CLN_ZIP_ENTRY_CLASSIFIER_TS` | `ARCH-CLN_ZIP_ARCHIVE_PROBE_TS` | **Intentional** — mirrors [`IMPL-CLN_ZIP_ENTRY_CLASSIFIER_GO`](../../../implementation-decisions/IMPL-CLN_ZIP_ENTRY_CLASSIFIER_GO.yaml) linking layout ARCH for classify + plan. Blocks for classify/plan cite `ARCH-CLN_ZIP_ARCHIVE_PROBE_TS` + behavioral `ARCH-CLN_ZIP_ARCHIVE_PROBE` when stating cross-spine contract. |
| `IMPL-CLN_ZIP_ARCHIVE_PROBE_TS` | `ARCH-CLN_ZIP_ARCHIVE_PROBE_TS` | Probe / hide-unchanged semantics only. |
| Reporter family (`REPORTER`, `COLOR`, `DRY_RUN`) | `ARCH-CLN_ZIP_REPORTER_TS` | Shared layout ARCH; dry-run/color blocks still name their IMPL token in block leads. |
| `IMPL-CLN_ZIP_ARGV_PRESCAN_TS` | `ARCH-CLN_ZIP_ARGV_PRESCAN_TS` | |
| `IMPL-CLN_ZIP_GITIGNORE_ENGINE_TS` | `ARCH-CLN_ZIP_GITIGNORE_ENGINE_TS` | |
| `IMPL-CLN_ZIP_MACOS_BOUNDARY_TS` | `ARCH-CLN_ZIP_MACOS_BOUNDARY_TS` | |
| `IMPL-CLN_ZIP_PRUNER_PIPELINE_TS` | `ARCH-CLN_ZIP_PRUNER_PIPELINE_TS` | |
| `IMPL-CLN_ZIP_ZIP_IO_TS` | `ARCH-CLN_ZIP_ZIP_IO_TS` | |
| `IMPL-CLN_ZIP_LIBRARY_LOAD_TS` | `ARCH-CLN_ZIP_LIBRARY_LAYOUT_TS` | |
| `IMPL-CLN_ZIP_PROCESS_HOOKS_TS` | `ARCH-CLN_ZIP_PROCESS_HOOKS_TS` | |

**composed_with:** every block lead that references parallel spines must use **`IMPL-*_RUBY`** and **`IMPL-*_GO`** per Wave B (never unsuffixed brownfield IMPL).