## Roster note cache RC8

`python -X utf8 -B Development/test_roster_note_cache.py` verifies fresh native rows/permissions, per-note changes, copied results, membership/name/bank/external invalidation, guild leave/rejoin and partial/error recovery. GRM_NOTE_TEST_ARCHIVE selects exact installer runtime. Original-client FPS/DC acceptance remains separate.

# Testing

`python -X utf8 Development/test_shared_cache_notes.py` covers persisted C-state/no-unit intake, original timestamps, both build slots, separate GS/GLS/iLvl/professions, scope/freshness/PvE/write guards, startup/coalescing/recovery, explicit Public Note saves and the actual character-menu callback. The required integration gate populates its reviewed peer cache before this product regression. `GRM_SHARED_TEST_ARCHIVE` selects exact installer runtime; `GRM_SHARED_TEST_PEERS` optionally supplies a JSON map of current producer archives for a separate compatibility run.

Python 3.13 and the Lupa Lua 5.1 backend are used for portable checks.

```text
python -m pip install -r requirements-ci.txt
python Development/publication.py dependencies
python Development/publication.py ci
```

CI checks explicit publication inputs, installer roots, original-client TOCs, XML closure, Lua 5.1 syntax, deterministic/immutable archives and the behavioral commands declared in release-manifest.json. Cross-addon inputs are pinned by commit. Dependencies are checked out beside this repository under their canonical addon names.

Historical/native suites may additionally need the original WotLK ElvUI/FrameXML, old archives or private external data; these inputs are not bundled. Native UI cursor/render, protected combat behavior, cold login and raid/FPS acceptance remain separate checks. The publication workflow does not claim these from mocks.

Local performance RC: `python -B -m unittest discover -s Development -p test_lazy_documentation.py` proves cold metadata-only help, ten-language content and package failure/combat states. Additional behavior suites are listed in release-manifest.json. No native render/FPS/taint/server acceptance is inferred.


Guild query regressions: `python -X utf8 -B Development/test_native_guild_query.py`. Set GUILD_QUERY_TEST_ARCHIVE (DATASTORE_TEST_ARCHIVE for DataStore) to validate actual installer bytes.

Personal domain regressions: `python -B Development/test_personal_domains.py`. Set `GRM_PERSONAL_TEST_ARCHIVE` to test actual installer bytes. Synthetic native rows and actual provider callbacks/workers verify data/UI notifications, full/guild/unknown fallback, pending deadlines, rerun and error recovery. No SavedVariables are accessed.

Constant note-label regressions: `python -X utf8 -B Development/test_constant_note_labels.py`. Set `GRM_NOTE_TEST_ARCHIVE` for actual installer bytes. All thirteen labels, separators/case/boundaries, exact parse outputs, changing QDKP2 config, write guards and repeated-call table work are checked without user data or native API calls.

Settled context regressions: `python -X utf8 -B Development/test_settled_coalescing.py`; `GRM_NOTE_TEST_ARCHIVE` selects exact installer runtime. Ten actual Util/Roster methods cover burst work, earliest/final freshness, continuous progress, stop/restart, request-error fallback, asynchronous scan failure, reentrancy, optional Monitor and guild leave/join. Native clock/guild and Scan body are explicit fixtures; no user data or native speed claim.

Adler regressions: `python -X utf8 -B Development/test_adler_work.py`; `GRM_NOTE_TEST_ARCHIVE` selects exact installer runtime. Seven methods compare independent zlib vectors/binary/UTF8/random/group boundaries/long unsigned values, input conversion/error identity, byte-call work and actual generated/revision IDs. Full saved-roster replay is private and not bundled. Native speed, protected behavior and raid acceptance remain separate.

## Required interoperability regressions and independent releases

`python Development/regression.py` runs affected installer-to-installer contracts first, then this product's declared regressions. `publication.py ci` uses the same runner before packaging. `--integration-only` runs only the affected integration baseline. Missing/failed/skipped/empty checks block; successful evidence is bound to the exact candidate addon/ZIP, selected peers and architecture. The publisher validates it before release-service access.

Compatibility depends on API/capability/data contracts, never equality of addon release labels. `integration-lock.json` hashes are reproducible test inputs, not runtime version requirements. Each release tests its own affected routes against the reviewed peer installers; unrelated addons are not fetched or required to pass their separate product regressions. Producers and consumers can be developed/released independently while incompatible protocol/schema changes still fail. The candidate's own root/dependency/SavedVariables scopes must match `integration-architecture.json`; historical peer TOCs need not equal a newer architecture snapshot.

`python Development/release_integration.py --all-contracts` audits the complete16-product reference cohort. `--cohort map.json` audits16 explicit local candidate ZIPs. Complete audits do not certify a single-addon release. External Cell changes are tested with the actual scoped source in their repair report; unrelated own releases do not depend on Cell release labels.

All16 own products and their internal modules/storage/communication/absence decisions are documented in the maintained `D:/WotLK/Addons/_Knowledge/ADDON_ARCHITECTURE.md` and the checked-in machine architecture. Changed contracts require updates to the affected product's contract snapshot, the canonical architecture and actual producer/consumer, partner absence and recovery tests. Explicit RUIS presentation adapters and MRC private paladin hand-back remain the only documented task takeovers; no implicit foreign SavedVariables writes.

Shared InspectData snapshots/metrics reach GRM without a second inspect or foreign native talent read. Fresh GUID/class/snapshot identity, complete/reliable active talents, inactive tuple preservation, stable gear, combat/native permissions/opt-in/note ACK still apply. Ready Check's response window is mandatory even with legacy settings. RaidFails packs use payload ABI1 plus full catalog validation, not matching RC numbers. Native raid/UI/font/caret/combat/taint/server ACK/FPS/Swatter acceptance remains separate from offline PASS.


Whisper help/bridge regressions: `python -B -X utf8 Development/test_whisper_catalog.py`. `WHISPER_TEST_ARCHIVE` selects the exact candidate installer for these checks. These tests run isolated Lua5.1 and never send game/network messages.


Command regression: `python -B -X utf8 Development/test_whisper_startup.py`. Validates the actual command/help boundary and client load entries. Native client acceptance remains separate.


Whisper clarity/rights regression: `python -B -X utf8 Development/test_whisper_usability.py`; real Lua5.1, actual request owner, readable first pages and precise denial boundaries. Root help lists up to five modules. Structured requested topics may stream a complete labelled batch of up to sixteen messages; legacy explicit pages retain their previous paging.


Whisper clarity/rights regression: `python -B -X utf8 Development/test_whisper_natural.py`; real Lua5.1, actual request owner, readable first pages and precise denial boundaries. Root help lists up to five modules. Structured requested topics may stream a complete labelled batch of up to sixteen messages; legacy explicit pages retain their previous paging.
