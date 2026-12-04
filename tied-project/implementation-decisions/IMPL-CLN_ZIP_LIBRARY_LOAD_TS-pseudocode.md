# IMPL-CLN_ZIP_LIBRARY_LOAD_TS

Grammar-Version: v2

// [IMPL-CLN_ZIP_LIBRARY_LOAD_TS] [ARCH-CLN_ZIP_LIBRARY_LAYOUT_TS] [REQ-CLN_ZIP_LIBRARY_API] [REQ-CLN_ZIP_TS_IMPL_PSEUDOCODE_BACKFILL] Public ts/src/clnzip exports wrap internal classify plan prune without cmd imports.

## NEW_ZIP_TREE_PRUNER

// [IMPL-CLN_ZIP_LIBRARY_LOAD_TS] [ARCH-CLN_ZIP_LIBRARY_LAYOUT_TS] [REQ-CLN_ZIP_LIBRARY_API] How: map PrunerConfig to internal newZipTreePruner; optional silentReporter.

INPUT:
  PrunerConfig cfg

OUTPUT:
  Promise PublicZipTreePruner

POST:
  PublicZipTreePruner delegates pruneFiles and classifier to inner

EFFECTS:
  Async construct

## BUILD_REWRITE_PLAN_EXPORT

// [IMPL-CLN_ZIP_LIBRARY_LOAD_TS] [ARCH-CLN_ZIP_LIBRARY_LAYOUT_TS] [REQ-CLN_ZIP_LIBRARY_API] How: re-export buildWithClassifier for embedders.

INPUT:
  sourcePath string
  classifier Classifier

OUTPUT:
  Promise PlanResult

EFFECTS:
  Async delegate to plan/rewrite