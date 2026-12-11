# Multi-language implementation (canonical)

**Scope:** TIED methodology terms for **polyglot client repositories** (multiple implementation languages in one repo). Canonical source lives in `tied-project/vocab/`; clients receive a read-only snapshot under `tied-bundle/vocab/` via `tied-install.sh`. Not for CLI **multi-target** argv features.

**Traceability:** [REQ-TIED_MULTI_LANGUAGE_CLIENT](../requirements/REQ-TIED_MULTI_LANGUAGE_CLIENT.yaml) · [ARCH-TIED_MULTI_LANGUAGE_CLIENT_LAYOUT](../architecture-decisions/ARCH-TIED_MULTI_LANGUAGE_CLIENT_LAYOUT.yaml) · [IMPL-TIED_MULTI_LANGUAGE_CLIENT_GUIDE](../implementation-decisions/IMPL-TIED_MULTI_LANGUAGE_CLIENT_GUIDE.yaml)

**See also:** [`routing.md`](routing.md) · [`domain-references.md`](domain-references.md) · [`pseudocode-and-citdp.md`](pseudocode-and-citdp.md) · [`../../tied-bundle/docs/multi-language-client-implementation.md`](../../tied-bundle/docs/multi-language-client-implementation.md)

---

## Preferred terms vs synonyms

| Preferred | Avoid | Notes |
| --- | --- | --- |
| **implementation spine** | language fork, duplicate REQ | One language’s ARCH (layout) → IMPL → tests → code chain for a feature |
| **behavioral ARCH** | layout ARCH (alone) | Language-agnostic contract ARCH (CLI, I/O, invariants); **no** `_RUBY` / `_GO` suffix |
| **language suffix** | language tag | `_RUBY`, `_GO`, `_TS`, … on per-language ARCH/IMPL tokens |
| **Wave B** | ruby rename | Optional `REQ-CLN_ZIP_RUBY_SUFFIX_WAVE_B`: brownfield unsuffixed Ruby IMPL → `*_RUBY`; behavioral ARCH often **unsuffixed** |
| **verify-spines** | verify-both | `scripts/verify-spines.sh` — Ruby, Go, and TypeScript harness in one fail-fast script |
| **dev-all run** | cln-all, run-all | `scripts/dev-all.sh run` — **tri-spine CLI fan-out**: same product argv on Ruby/Go/TS with labeled output; empty → help; mutating argv refused unless `--allow-mutate` ([REQ-CLN_ZIP_DEV_ALL_RUN](../working/REQ-CLN_ZIP_DEV_ALL_RUN/PLAN.md)) |
| **tri-spine** | triple stack | Three active implementation spines in one client repo |
| **Voice** | per-language vocab | Shared domain vocabulary under `tied-project/vocab/` |
| **parity class A** | mandatory parity | REQ criterion every active language must test |
| **parity class B** | optional parity | Optional language-only criterion |
| **parity class C** | shared fixture parity | Shared fixtures for cross-language equivalence |
| **multi-target disambiguation** | polyglot multi-target | `REQ-*_MULTI_TARGET_*` = plural **CLI argv** targets, not polyglot repos |

---

## Relations

- **LEAP:** behavioral drift → REQ / behavioral ARCH first; language-only → language IMPL.
- **CITDP:** one working folder per feature; test strategy lists each spine.
- **Mode B:** per-language `test_path` ([adversarial-inquiry-client-checklist.md](../../docs/adversarial-inquiry-client-checklist.md)).
- **ARCH KC6:** optional six-letter kind+coupling suffix in ARCH token names — [arch-token-classification-proposal.md](arch-token-classification-proposal.md).

## Alphabetical index

| Term | Section |
| --- | --- |
| ARCH KC6 | Relations |
| behavioral ARCH | Preferred terms vs synonyms |
| dev-all run | Preferred terms vs synonyms |
| implementation spine | Preferred terms vs synonyms |
| language suffix | Preferred terms vs synonyms |
| multi-target disambiguation | Preferred terms vs synonyms |
| parity class A | Preferred terms vs synonyms |
| parity class B | Preferred terms vs synonyms |
| parity class C | Preferred terms vs synonyms |
| tri-spine | Preferred terms vs synonyms |
| tri-spine CLI fan-out | Preferred terms vs synonyms (dev-all run) |
| verify-spines | Preferred terms vs synonyms |
| Voice | Preferred terms vs synonyms |