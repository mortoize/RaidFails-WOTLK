## 0.10.11-RC1 optional diagnostics

Run `python -X utf8 -B Development/test_wrath_backlog.py` from source and again with `MRF_WRATH_HELPER_ARCHIVE` set to the installer. Both Lua VMs run. The Lua Lab version 1 meter receives only fixed counters and sampled durations. cleuGetter counts calls to the helper. cleuMatch confirms the adapter output against the callback, including any internal helper fallback. The meter cannot distinguish a fallback inside the unchanged helper. Baseline, candidate and verify retain the same decisions for this addon. Measurement overhead is included. No live performance claim.

The assignment and expected-tank branches both return immediately. A controlled real damage rule yields one read. A forced duplicate and nested callback validate repetition boundaries. defRepeat counts repeated requests on the same GUID, unit, encounter, live state and epoch within one callback. A repeat does not prove equal evidence. defRows includes the end probe. The meter never stores a result for a later event or writes to the incident. Do not infer a missing defense from defUnknown.

# Testing

## 0.10.9-RC1: remaining Wrath capabilities and bounded aura pilot

`python -X utf8 -B Development/test_wrath_backlog.py` exercises the actual complete TOC, runtime incident/classification, exports, owned UI build/detail rendering, pack/documentation loaders and native/legacy group callbacks under Lua5.1 and LuaJIT. It includes all14defensive IDs,40scan/8output bounds, ordering/duplicates, true empty data, partial/error/full legacy restart, GUID/pull/epoch/provider invalidation and same-arity incorrect shared CLEU results. Positive controls precede targeted detached-provider mutations.

Set `MRF_WRATH_HELPER_ARCHIVE` to the actual installer; publication CI runs this suite and the existing helper suite from package bytes. API1/minor2 is embedded, but runtime compatibility remains method/contract-based, with complete legacy behavior when absent or partial. The session-only aura pilot is off by default: `/mrf wrath native`, `/mrf wrath legacy`, `/mrf wrath status`; reload resets it. Other narrow supported native adapters remain capability-selected. No global shim, aura-cache, new timer, LoC-based judgment, graph/wire/storage change or foreign state takeover is added.

Whole incident host work measured the native table path as extra work at equal getter counts; this supports a qualification pilot, not native C/FPS acceptance. A current aura sample is current context, not proof it existed at the original combat-log timestamp. Native schema/cost/event/render acceptance remains a separate gate; no manual game test is required to continue the remaining implementation list.

## 0.10.8-RC3: callback-local shared helper and unit-query correctness

`python -X utf8 -B Development/test_wrath_helper.py` loads the actual main TOC and LoD raid payloads on both real Lua5.1/LuaJIT engines. It checks standalone LibStub/API1 bootstrapping, partial/missing/error/stale provider fallback, full arity/nils, native-only rejection, nested and identical events, and role/threat/defensive GUID/pull/world/roster rebinds through actual incident/evidence consumers. Every527owned route is compared under legacy/native and five invalid-provider profiles, with identical full pull state and manual-review boundaries.

Set `MRF_WRATH_HELPER_ARCHIVE` to the actual installer ZIP to run the same suite from package bytes. Publication CI runs both source and actual ZIP. The five embedded library files are pinned by commit/SHA in `Development/wrath-helper-lock.json`; no WA/ElvUI runtime dependency is introduced. There is no shared aura cache, dispatcher, timer or native-only context qualification in this first helper version. These model regressions do not certify native C timing, raid mechanics, rendering or FPS.

Python 3.13 and the Lupa Lua 5.1 backend are used for portable checks.

```text
python -m pip install -r requirements-ci.txt
python Development/publication.py dependencies
python Development/publication.py ci
```

CI checks explicit publication inputs, installer roots, original-client TOCs, XML closure, Lua 5.1 syntax, deterministic/immutable archives and the behavioral commands declared in release-manifest.json. Cross-addon inputs are pinned by commit. Dependencies are checked out beside this repository under their canonical addon names.

Historical/native suites may additionally need the original WotLK ElvUI/FrameXML, old archives or private external data; these inputs are not bundled. Native UI cursor/render, protected combat behavior, cold login and raid/FPS acceptance remain separate checks. The publication workflow does not claim these from mocks.

Local performance RC: `python -B -m unittest discover -s Development -p test_lazy_documentation.py` proves cold metadata-only help, ten-language content and package failure/combat states. Additional behavior suites are listed in release-manifest.json. No native render/FPS/taint/server acceptance is inferred.

## Required interoperability regressions and independent releases

`python Development/regression.py` runs affected installer-to-installer contracts first, then this product's declared regressions. `publication.py ci` uses the same runner before packaging. `--integration-only` runs only the affected integration baseline. Missing/failed/skipped/empty checks block; successful evidence is bound to the exact candidate addon/ZIP, selected peers and architecture. The publisher validates it before release-service access.

Compatibility depends on API/capability/data contracts, never equality of addon release labels. `integration-lock.json` hashes are reproducible test inputs, not runtime version requirements. Each release tests its own affected routes against the reviewed peer installers; unrelated addons are not fetched or required to pass their separate product regressions. Producers and consumers can be developed/released independently while incompatible protocol/schema changes still fail. The candidate's own root/dependency/SavedVariables scopes must match `integration-architecture.json`; historical peer TOCs need not equal a newer architecture snapshot.

`python Development/release_integration.py --all-contracts` audits the complete16-product reference cohort. `--cohort map.json` audits16 explicit local candidate ZIPs. Complete audits do not certify a single-addon release. External Cell changes are tested with the actual scoped source in their repair report; unrelated own releases do not depend on Cell release labels.

All16 own products and their internal modules/storage/communication/absence decisions are documented in the maintained `D:/WotLK/Addons/_Knowledge/ADDON_ARCHITECTURE.md` and the checked-in machine architecture. Changed contracts require updates to the affected product's contract snapshot, the canonical architecture and actual producer/consumer, partner absence and recovery tests. Explicit RUIS presentation adapters and MRC private paladin hand-back remain the only documented task takeovers; no implicit foreign SavedVariables writes.

Shared InspectData snapshots/metrics reach GRM without a second inspect or foreign native talent read. Fresh GUID/class/snapshot identity, complete/reliable active talents, inactive tuple preservation, stable gear, combat/native permissions/opt-in/note ACK still apply. Ready Check's response window is mandatory even with legacy settings. RaidFails packs use payload ABI1 plus full catalog validation, not matching RC numbers. Native raid/UI/font/caret/combat/taint/server ACK/FPS/Swatter acceptance remains separate from offline PASS.


PerformanceS29 B12: test_cleu_normalization.py is required by CI. It uses the
actual maintained modules and native ingress, an exact frozen own Normalize
oracle and a portable subset of the existing native UI fixture. No historical
test script or raw logs are required. The old/new stopped-GC Lua5.1 allocation
comparison proves removal of the temporary suffix table; retained normalized
events/evidence remain independent. Original8prefix, all supported event shapes,
nil/unknown/coercion/extra tails and ENDING grace are compared. Host allocations
and CPU are separate from native StabilityMonitor CLEU/ENDING/frame-tail results.


PerformanceS30 B13 reader prerequisite: test_archive_interest.py uses portable
actual UI/archive/retention modules via archive_fixture.py. No installed client
or historical script imports. Internal ui/after/explicit/export interest keeps
current requests ahead of abandoned work; explicit expand survives an open UI,
pauses in combat/current encounter and retries admission.200explicit descriptors
plus one urgent reserve match the old maximum200waiting+1active. Only one partial
graph stays alive; preempted explicit intent restarts later.
An own factory wrapper isolates the existing StorageCodec closure-local
references. Its entire previous implementation body/format/license is hash
locked and unchanged. Synchronous other reads cannot corrupt a yielded job, and
cancelled partial graphs collect. Current DB/history/root/raw header/field-mask
identity is required before resume and publish; malformed sources stay retained
with explicit errors. Stop/reentry never consumes replacement jobs.
Default MaterializeHistory/Copy/Export(noWindow) remain synchronous/full.
Export formatting and final SetText/layout are still separate open B13 work;
native StabilityMonitor CPU/heap/latency remains unmeasured.


PerformanceS31: test_export_work.py is mandatory. Exact frozen own formatter and
layout loops prove default full-string/arity/legacy behavior. Managed UI export
uses the same row formatter with a private legacy projection, caller-owned
Lua5.1 coroutine, bounded32KiB batches/balanced merges and complete final value.
Native source Notify advances the RAM data epoch; pure NotifyView preserves
dirty/archive notifications without falsely cancelling work on repaint.
Scope/owner/DB/history/root/native revision/geometry guards, cold export read
interest, corruption/capacity/combat/Stop/prune/reentry and completed-result
freshness are required. Prepared scalar wrap metrics skip the old full-text
layout scan; text edits invalidate them. Final SetText is read back once before
copy-ready; truncation/publication errors do not claim readiness. Current
ShowExport hooks retain the original one-value call and compatible fallback.
Full actual TOC+locale paths are exercised without installed-game reads.
Final concat/SetText/read-back remain indivisible; no hard2ms/native FPS or
CPU/heap/latency claim. Inspect host max/total/retained bytes and modeled wait
together; native StabilityMonitor and raid/combat/UI acceptance remain separate.


PerformanceS32 B14: test_presentation_signature.py is required. Actual full TOC,
native250ms operational tick, all eleven mutable profile scalar values, nil /
boolean / numeric / string / NaN, missing/returning ElvUI, replaced equivalent
containers, external signature reset and unknown mutable tostring owners are
covered. Warm unchanged polls skip signature conversion and allocation; baseline
already avoided full restyle. Scalar memo owns no profile tables/unknown values.
Authority/combat/ENDING/reports/raidrun/resize/view/locale/export behavior remains;
native StabilityMonitor CPU/heap/GC/render/caret/combat acceptance is separate.

Required compiler compatibility: the exact installer payload and inline XML scripts are checked by both pinned Lupa Lua 5.1 and LuaJIT 2.1 backends. Missing backends fail validation. Every LuaJIT function has a separate GC/numeric constant budget of 32768. Run `python -B -m unittest discover -s Development -p test_lua_compat.py` for the focused publisher regression. Native acceptance on both game clients remains separate.

## 0.10.3-RC1 development candidate

Private per-job LuaJIT buffer for bounded32KiB export chunks; same cooperative checkpoints, balanced joining, cancellation and source revision guards.

`python -X utf8 -B Development/test_luajit_runtime.py` checks actual runtime code against frozen previous behavior in real Lua5.1/LuaJIT, including optional module absence. `LUAJIT_KERNEL_ARCHIVE` selects actual installer bytes. Full publication CI remains required; no native WoW/FPS acceptance claimed.


## 0.10.4-RC1: private LuaJIT archive writer

The existing opt-in archive keeps its original LibSerialize binary format and normal SavedVariables loader. Each owned codec/job gets an independent optional string.buffer byte writer, retaining shared references, cycles, errors, filters and cooperative traversal. The successful flush immediately frees buffer space. Missing/partial/unavailable constructors use the existing Lua5.1 writer. No new file backend, automatic migration, global library modification or profiler/JIT/GC change.

`python -X utf8 -B Development/test_archive_buffer.py` compares the actual codec with the frozen 0.10.3 body on both engines, including error/reuse, numeric/string boundaries, interleaved coroutine writers, legacy readers and actual archive commit/failure preservation. `MRF_ARCHIVE_BUFFER_ARCHIVE=<installer.zip>` selects exact installer bytes and its actual archive/core chain. Full publication CI runs this again on the built ZIP. The codec body hash outside the owned writer dispatch remains fixed. Host encoder benchmarks are not whole-addon/FPS/raid or process-memory acceptance.

## 0.10.5-RC1: streaming file export candidate

Explicit `/mrf exportfile` streams the original selected history into a newly created file under `MortoizeData/Mortoizes_RaidFails/Exports`. The original SavedVariables loader and archive reader keep ownership; no settings/history migration occurs. Windows x64 LuaJIT uses a private, ABI-checked kernel32 backend with one OVERLAPPED operation, 32 KiB formatting chunks, a 64 KiB native IO region and a 64 MiB file limit. Classic clients retain the copyable export. No full export string or EditBox is created by the file path; the source history, largest formatted row and GC costs still exist.

The actor guards scope/source ownership, read-back length/checksum, no-overwrite naming, errors and cancellation. Final FlushFileBuffers and rename can block; neither FPS nor full power-loss durability is promised. Normal cancellation drains before freeing native memory. A still-pending PLAYER_LOGOUT operation retains its manually allocated native region until process exit and may leave an owned `.partial` file. No native game acceptance is claimed yet.

`python -X utf8 -B Development/test_file_export.py` runs exact copy-export comparisons and lifecycle/error regressions through the actual TOC on both real engines. `MRF_FILE_EXPORT_ARCHIVE=<installer.zip>` selects installer bytes. Required Linux publication CI runs source and actual ZIP checks. The separate mandatory Windows job runs `Development/windows_file_export_ci.py`: source and actual ZIP model regressions plus real Windows IO, alias coexistence, terminal cancellation cleanup and the complete 380023-byte export actor. Missing Windows evidence cannot satisfy the Release publish dependency. Optional private Lua Lab coexistence is local-only and is not required CI evidence.

Native game review: use a retained or DEMO encounter, `/mrf exportfile`, verify the path reported in chat and the text; test `/mrf exportfile stop` and `/reload`, retaining the original history/settings. Host Windows evidence does not replace that review.

## Hungarian localization review — 2026-12-26

Run `python -X utf8 -B -m unittest discover -s Development -p test_hungarian_review.py`. Both Lua 5.1 and LuaJIT backends are mandatory. The tests execute actual locale selection and presentation functions; native rendering/raid acceptance remains separate. Set `HU_LOCALIZATION_ARCHIVE` to the actual installer ZIP to verify its locale code against the reviewed source oracle. The compiler validates `docs/hungarian-review.json` before generating output; stale cache values and excluded data/native-alias bindings fail closed. Update reviewed values only after source, meaning and call-site review, never by copying a failing catalog into the oracle.
