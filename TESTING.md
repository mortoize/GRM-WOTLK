## Roster note cache RC8

`python -X utf8 -B Development/test_roster_note_cache.py` verifies fresh native rows/permissions, per-note changes, copied results, membership/name/bank/external invalidation, guild leave/rejoin and partial/error recovery. GRM_NOTE_TEST_ARCHIVE selects exact installer runtime. Original-client FPS/DC acceptance remains separate.

# Testing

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
