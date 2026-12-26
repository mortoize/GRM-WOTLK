## Native/shared talent transition prerequisite (PerformanceS17)

`python -X utf8 -B Development/test_player_talent_transition_work.py` follows the actual InspectData self worker/Read/Commit/metric pipeline, GRM listener/OnPlayerProfileChanged0.45s callback, native CaptureUnit, two-sample gate and native note write. Private coordinate equivalence prevents native index/zero-rank signatures and shared positive-coordinate signatures from inventing a build/gear transition; saved signatures remain unchanged. Current sample points and positive ranks must agree, class/spec/active slot remain exact, malformed/changed saved shared signatures stay conservative. Real rank/active changes and native write revalidation remain, as do incomplete recovery, both native builds/inactive spec, explicit ConfirmPlayerGear and zero/reordered-coordinate cases. GRM_PLAYER_TEST_SOURCE selects isolated ObservationGate.lua/SpecModel.lua/Profile.lua; GRM_SHARED_TEST_ARCHIVE/PEERS select exact installers. Time/native item/talent API and published metric values are controlled hosts; the main/login UI bootstrap is not invoked. This fixes a reproduced correctness prerequisite; the redundant automatic capture itself remains F02 follow-up. Native StabilityMonitor CPU/heap/latency/raid acceptance remains pending.

## Cached observation rejection work (PerformanceS16)

`python -X utf8 -B Development/test_cached_rejection_work.py` verifies archived PvP/build-mismatch rejection stops its own timer, fresh native commits/metric/profession callbacks wake intake, two-sample and write validation remain, and transient item-info/actual/base-stat/empty-stat/temporary inputs recover. Mixed successful/failed actual item-stat reads remain retryable even with valid base stats. Native/live samples keep their timers. Existing profile/note, inactive build, threshold7/8/9 of16, guild cancellation, partner/setting return and exact error checks use the real maintained GRM gate, InspectData producer/metric pipeline and GRM listener. Native item/time/UI hosts and published metric values are explicit controlled fixtures, not a game or score-formula measurement. GRM_GATE_TEST_SOURCE optionally selects an isolated ObservationGate.lua; GRM_SHARED_TEST_ARCHIVE/PEERS select actual installers. The existing shared-cache-notes/score regressions remain required. Native StabilityMonitor CPU/heap/latency/raid acceptance and F02 player duplicate capture remain separate.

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

Shared score-read regressions: `python -X utf8 -B Development/test_shared_score_work.py`. Actual InspectData/GRM Lua5.1 proves two-decode bundle intake, old-provider fallback, independent GS/GLS validation, unavailable/mismatched input and recovery. Uses the shared-cache suite reviewed producer inputs; `GRM_SHARED_TEST_ARCHIVE` and `GRM_SHARED_TEST_PEERS` select exact candidate installers. `GRM_SCORE_TEST_SOURCE` selects an isolated SharedProfiles module for negative controls. Native write acceptance remains separate.

Reference-worker regressions: `python -X utf8 -B Development/test_reference_worker.py`. Actual Lua5.1 provider callbacks, item-index/reference workers and Quest tooltip consumer cover bounded deadlines, cached item-domain skips with uncached ownership discovery, atomic snapshots, per-character/reverse-row reuse, error recovery and slice budgets. `GRM_PERSONAL_TEST_ARCHIVE` selects exact installer bytes; `GRM_REFERENCE_TEST_SOURCE` selects an isolated PersonalIntegrations module for negative controls. Native timing, memory and protected/server acceptance remain separate.

Registry invalidation regressions: `python -X utf8 -B Development/test_registry_invalidation.py`. Entire actual Lua5.1 PersonalData module covers data-domain/native invalidation work, exact notifications and fresh source reads, ownership/deletion/discovery/legacy guards, DB/provider replacement, incomplete/error recovery and invalidation during Refresh. `GRM_PERSONAL_TEST_ARCHIVE` selects exact installer bytes; `GRM_REGISTRY_TEST_SOURCE` selects an isolated PersonalData module for negative controls. Native timing/memory and server acceptance remain separate.

Item-index work regressions: `python -X utf8 -B Development/test_item_index_work.py`. Actual Lua5.1 registry/scope/archive/index modules verify fresh scoped banks, public Guilds/includeDeleted compatibility, imports/deletion/leave, immutable recipe/collection reuse with owner/domain/order guards, atomic errors/reruns, queries/counts and cooperative item/currency/collection/merge/bank loops. `GRM_PERSONAL_TEST_ARCHIVE` selects exact installer bytes; `GRM_INDEX_TEST_SOURCE` selects isolated PersonalScope/Archive/Index modules for negative controls. Contiguous rows/byItem still require a full merge; native cost/latency/heap acceptance is separate.


Automatic self reuse: `python -X utf8 -B Development/test_automatic_self_reuse.py`.
Actual GRM capture, SpecModel, GS/GLS preflight, InspectData queue/read/commit/metric/listener and native note gate run in Lua5.1. Main/login includes real Store/permissions/membership/view/requests/Profile initialization; Sync transport and presentation initialization are explicit host boundaries. Optional selfNativeBuildVersion1 allows only a newer successful live self revision after the newest relevant event; inactive builds/manual/refresh/prewrite remain native. Public score-reader overrides keep two arguments and three public return values and disable reuse. No public prepared flag or persistent copied-snapshot cache.

The reviewed locked legacy provider lacks this optional capability. `automatic_self_fixture.py` explicitly models only ABI1 by tracing the native calls already executed by its real Read, while retaining actual queue/commit/metric callbacks. With `GRM_SHARED_TEST_PEERS` selecting a real capable provider, this adapter is disabled and the complete actual producer/consumer pair is tested. `GRM_SHARED_TEST_ARCHIVE` selects exact GRM ZIP bytes; `GRM_PLAYER_TEST_SOURCE` selects isolated runtime overrides (Profile/SpecModel/ProfileScores/ObservationGate) for negative controls. Native item/talent/time/metric values are controlled hosts, not native CPU/heap/latency, score-formula or server-ACK evidence. Measure StabilityMonitor around the public CaptureUnit or outer event callback: replacing ReadNativeGearScore intentionally disables this optimization.


Native pending-candidate handoff: `python -X utf8 -B Development/test_native_candidate_handoff.py`.
Actual Main/login + self event/producer/roster-cache reconcile must retain a pending native player candidate when an active-only cache repeats exactly the same owner/GUID/class/group/talents/gear/GS/GLS/iLvl/profession input. No inactive data is copied into InspectData; the existing native timer re-reads both builds before commit and native write revalidation remains. Different/incomplete/foreign/cache-only/owner/context/clock inputs retain normal cached behavior. Only a small scalar pending projection is retained; commit/rejection/reset release it, including cancelled timer closures. Selectors/host limits are the same as automatic self reuse above. Native CPU/heap/latency/raid/combat/ACK acceptance is separate.

GLS remains optional: with an explicit absent GLS value, pending ownership can use a protected read-only recheck of the same live GS snapshot. Invalid/missing/throwing provider or changed parent/owner/context omits this projection. No new inspect or score calculation occurs. Commit (success/failure/error), rejection and reset release the projection before callbacks can re-enter.


Observation bundle: `python -X utf8 -B Development/test_observation_bundle.py`.
InspectData API3/metricPipeline1 adds optional observationBundleVersion1 / GetObservation(key, accept, context), returning record,state,scores from one native record acquisition. Existing GetScores two returns and field set remain. A static optional predicate rejects consumer-ineligible records before metric work; public GetScores overrides and missing-GetScores metric fallback remain honored. No new retained graph, inspect, score calculation, archive/wire field or SavedVariables owner.

GRM tests exercise actual named intake, GUID callback/private one-use scope/public ConsumeSharedRecord, native stability/note guards, malformed/absent/legacy capability and metric/identity/context/error/reentry/GC cases. A portable locked legacy provider models only the additive ABI using its actual GetCharacter/ReadMetric. Explicit actual new provider peers disable this model; OBSERVATION_PROVIDER_TEST_SOURCE selects actual Core.lua during source tests, GRM_SHARED_TEST_PEERS selects provider ZIPs, GRM_SHARED_TEST_ARCHIVE selects consumer ZIP. Producer tests use INSPECTDATA_TEST_ARCHIVE / INSPECTDATA_WITNESS_TEST_SOURCE through the existing actual-core fixture. Native item/talent/time/metric values are controlled hosts; native CPU/heap/latency/raid/combat/ACK remain separate.

Wrapping GetScores preserves that public hook and can restore the extra acquisition; wrapping ConsumeSharedRecord disables GUID request reuse while still using the named API. Measure StabilityMonitor at GetObservation / OnSharedObservation / ConsumeSharedGUID when observing the optimized path; compare profiler-free control and include predicate/context/pcall allocations.

## Raid repair regression (2026-12-12)

`python -X utf8 -B Development/test_capture_quality.py`

Deployment acceptance additionally requires actual candidate producer ZIPs via GRM_SHARED_TEST_PEERS and GRM_SHARED_TEST_ARCHIVE, then Development/test_capture_cohort.py and Development/test_capture_quality.py. No native raid/UI acceptance is implied.

## Tooltip repair (2026-12-12)

Reject transient foreign native observations as automatic Guild Note input, including a later guild join.


Required compiler compatibility: the exact installer payload and inline XML scripts are checked by both pinned Lupa Lua 5.1 and LuaJIT 2.1 backends. Missing backends fail validation. Every LuaJIT function has a separate GC/numeric constant budget of 32768. Run `python -B -m unittest discover -s Development -p test_lua_compat.py` for the focused publisher regression. Native acceptance on both game clients remains separate.

## 2.9.5-RC1 development candidate

Optional single-stream JSON encoder, byte-identical formatting/null/key order and cycle rejection; no store/note/revision changes.

`python -X utf8 -B Development/test_luajit_runtime.py` checks actual runtime code against frozen previous behavior in real Lua5.1/LuaJIT, including optional module absence. `LUAJIT_KERNEL_ARCHIVE` selects actual installer bytes. Full publication CI remains required; no native WoW/FPS acceptance claimed.

## 2.9.6-RC1: direct LuaJIT JSON string writer candidate

The private LuaJIT stream writes the quote delimiters and escaped content directly into its own buffer, removing separately concatenated quoted child strings. The original Lua5.1 encoder remains unchanged. This introduces no memo/cache of personal strings, note/store/revision writes, protocol/schema changes or new dependency. Sorted keys, control-byte escaping, NUL/UTF-8, numeric/null values, shared subtrees, cycle errors and invalid-value errors retain the previous behavior. Native game acceptance is pending; host encoder measurements do not establish whole-addon/FPS/raid/RSS improvements.

`python -X utf8 -B Development/test_json_string_writer.py` compares the actual encoder with the frozen 2.9.5 version on both engines, with the builtin buffer present, missing or denied. `LUAJIT_KERNEL_ARCHIVE` selects actual installer bytes; full CI repeats the focused regressions on the built ZIP. Required interoperability and full product checks remain mandatory.

The combined 2.9.6 candidate also fixes a pre-existing first-unit observation: persist `classFile` alongside its class-bound score evidence. Both-engine first-profile and opt-in/combat/permission/revoked-capture regressions run on source and actual ZIP. The failure reproduces on accepted 2.9.5 bytes with the current provider; no authorization/evidence guard is relaxed.

## Hungarian localization review — 2026-12-26

Run `python -X utf8 -B -m unittest discover -s Development -p test_hungarian_review.py`. Both Lua 5.1 and LuaJIT backends are mandatory. The tests execute actual locale selection and presentation functions; native rendering/raid acceptance remains separate. Set `HU_LOCALIZATION_ARCHIVE` to the actual installer ZIP to verify its locale code against the reviewed source oracle. The compiler validates `docs/hungarian-review.json` before generating output; stale cache values and excluded data/native-alias bindings fail closed. Update reviewed values only after source, meaning and call-site review, never by copying a failing catalog into the oracle.
