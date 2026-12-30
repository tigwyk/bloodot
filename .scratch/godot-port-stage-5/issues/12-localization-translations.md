# 12: Localization, `.po` translations, TranslationServer, and `tr`/`tr_n`

**What to build:** Deterministic localization support: `.po` parser/writer, `Translation` resource loading, supported `TranslationServer`/`TranslationDomain` locale/domain/fallback lookup, pluralization, `tr`/`tr_n` from scripts/scenarios, and project localization settings integrated with resource/cache/export metadata.

**Blocked by:** None (pure `.po`/translation work can start immediately; target/feature metadata integration follows ticket 08).

**Status:** resolved

- [x] Pure `.po` parser/writer supports Godot-compatible headers, msgid/msgstr, msgctxt contexts, msgid_plural/msgstr[n] plurals, comments, quoted/multiline strings, escapes, malformed/truncated diagnostics, canonical deterministic output, and bounded limits.
- [x] Supported `Translation` (and any declared translation resource subset) loads `.po`/project translation resources through the existing resource loader/cache; properties/methods/reflection expose locale, messages/contexts/plurals, and file/remap/UID handling with stable `translation.*` diagnostics.
- [x] Supported `TranslationServer`/`TranslationDomain` behavior covers locale normalization/language/country/script queries, add/remove/get translations, current/fallback locales, domains, `translate`/`translate_plural`, and documented unsupported locale/plural features failing explicitly.
- [x] Script/scenario/project integration provides `tr`/`tr_n` lookup with contexts/plurals/fallbacks, project localization settings/translations loading, and deterministic `translation.*` trace/scenario actions; unsupported translations/locales fail with stable diagnostics.
- [x] Oracle-derived fixtures/scenarios compare `.po` behavior and public `TranslationServer`/`tr` lookup where pinned Godot supports it; Bloodot-runtime cases are labeled honestly; focused pure tests cover parser/writer/malformed/limits/determinism.
- [x] Runtime/resource export/import metadata integrates translations appropriately; metadata/surface/provenance/docs/CLI/scenario/fixture entries are additive and all Stage 1/2/3/4 tests, goldens, provenance checks, and package boundaries remain valid.

## Comments

Resolved by merged ticket 12 (`f6d2b82`); `.po` parser/writer, TranslationServer/Domain bindings, scenario/fixture/golden, and metadata are integrated. Full `BLOOD_NO_VERDICT_CACHE=1 blood test` passed 600/600 on the integrated Stage 5 tip.
