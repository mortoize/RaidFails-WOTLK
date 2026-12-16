<div align="center">

Accepted RC **0.10.4-RC1**: compatible LuaJIT archive byte writer. The user accepted normal operation; quantified FPS/RAM and broader native acceptance remain separate.

Accepted Lua 5.1/LuaJIT optimization **0.10.3-RC2**. Normal operation accepted by the user; broader native/performance claims remain separate.

# Mortoize's Raid Fails

[![CI](https://github.com/mortoize/RaidFails-WOTLK/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/mortoize/RaidFails-WOTLK/actions/workflows/ci.yml) [![RC release](https://img.shields.io/github/v/release/mortoize/RaidFails-WOTLK?include_prereleases&sort=semver&label=release&style=flat)](https://github.com/mortoize/RaidFails-WOTLK/releases) [![Original WoW 3.3.5a](https://img.shields.io/badge/WoW-3.3.5a-d7b56d?style=flat)](#install-and-update) [![Ten languages](https://img.shields.io/badge/languages-10-76b8e7?style=flat)](#documentation-and-languages)

[![GitHub issues](https://img.shields.io/github/issues/mortoize/RaidFails-WOTLK?style=flat)](https://github.com/mortoize/RaidFails-WOTLK/issues) [![Buy Me a Coffee](https://img.shields.io/badge/Buy_Me_a_Coffee-support-ffdd00?style=flat&logo=buymeacoffee&logoColor=000)](https://buymeacoffee.com/mortoize)

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/branding/logo-dark.png">
  <source media="(prefers-color-scheme: light)" srcset="docs/branding/logo-light.png">
  <img src="docs/branding/logo-light.png" alt="Mortoize&#x27;s Raid Fails logo" width="720">
</picture>

**Review encounter incidents, mechanic context and reasoned decisions in one workspace.**

[Download](https://github.com/mortoize/RaidFails-WOTLK/releases/download/v0.10.4-RC1/RaidFails-WOTLK-0.10.4-RC1.zip) · [Documentation](docs/README.md) · [Report an issue](https://github.com/mortoize/RaidFails-WOTLK/issues) · [Support development](https://buymeacoffee.com/mortoize)

[Features](#features) · [Quick start](#quick-start) · [Install](#install-and-update) · [Languages](#documentation-and-languages) · [Help](#help-and-support)

</div>

## Features

- Collect supported mechanic incidents with encounter-specific modules.
- Inspect player involvement, assignments and observation limits.
- Review pending decisions before approving any DKP deduction.
- Keep raid-run history and use explicit archiving and retention controls.
- Explore the interface with the self-contained DEMO view.

## In-game preview

[![Mortoize's Raid Fails — original WotLK client screenshot](docs/screenshots/raid-fails-demo-incidents-en.png)](docs/screenshots/raid-fails-demo-incidents-en.png)

Original, unmodified native-client capture from an earlier development candidate. [Screenshots, capture versions and explanations](docs/SCREENSHOTS.md).

## Quick start

1. Open `/mrf` and start with DEMO to explore the review workspace.
2. Review the raid/boss rules and mechanic-role settings before a real pull.
3. After an encounter, inspect evidence and context before approving a decision.

## Install and update

**Original World of Warcraft 3.3.5a · build 12340 · Interface 30300 · Lua 5.1.**

<!-- installer-download:start -->
**Download the installable RC ZIP:** [RaidFails-WOTLK-0.10.4-RC1.zip](https://github.com/mortoize/RaidFails-WOTLK/releases/download/v0.10.4-RC1/RaidFails-WOTLK-0.10.4-RC1.zip)

Latest published installer: **0.10.4-RC1** — RC prerelease. [Release notes and SHA256 checksums](https://github.com/mortoize/RaidFails-WOTLK/releases/tag/v0.10.4-RC1). Use the installer ZIP; GitHub's automatic source archive is for development.
<!-- installer-download:end -->

Close WoW completely, extract every addon folder from the ZIP directly into `Interface/AddOns`, enable the addon and its dependencies, then restart the entire client. Keep your own WTF/SavedVariables when updating.

No separate mandatory addon dependency. ElvUI is optional for the integrated help reader.

<details>
<summary>Included addon folders</summary>

- `Mortoizes_RaidFails`
- `Mortoizes_RaidFails_EyeOfEternity`
- `Mortoizes_RaidFails_ICC`
- `Mortoizes_RaidFails_Naxxramas`
- `Mortoizes_RaidFails_ObsidianSanctum`
- `Mortoizes_RaidFails_Onyxia`
- `Mortoizes_RaidFails_RubySanctum`
- `Mortoizes_RaidFails_TrialOfTheCrusader`
- `Mortoizes_RaidFails_Ulduar`
- `Mortoizes_RaidFails_VaultOfArchavon`
- `Mortoizes_RaidFails_Documentation`

</details>

## Documentation and languages

[English](docs/enUS/README.md) · [Magyar](docs/huHU/README.md) · [Deutsch](docs/deDE/README.md) · [Français](docs/frFR/README.md) · [Español (España)](docs/esES/README.md) · [Español (Latinoamérica)](docs/esMX/README.md) · [Русский](docs/ruRU/README.md) · [한국어](docs/koKR/README.md) · [简体中文](docs/zhCN/README.md) · [繁體中文](docs/zhTW/README.md)

Read the [complete manual index](docs/README.md) for settings, examples and troubleshooting. Fresh installations follow the original client language; enGB uses enUS. A manual selection is saved. Hungarian keeps English WoW names and terminology. Additional language catalogs include machine translation; native-speaker review is welcome. CJK/Hangul content requires suitable in-game font coverage.

Open `/ec` → this addon → **Help** for the menu-based guide, language selector and search. Without ElvUI, the Markdown manual remains available; ElvUI is not required for the addon's main function.

## Integrations

ElvUI supplies the configuration tree when installed. DBM and GuildDKP are optional integrations. Observation support and an incident label alone do not establish personal responsibility.

## Help and support

[Report a reproducible issue](https://github.com/mortoize/RaidFails-WOTLK/issues) with the addon version, steps and a focused Lua error. See [SUPPORT.md](SUPPORT.md) and [CONTRIBUTING.md](CONTRIBUTING.md) for reporting and translation contributions.

If the addons help you, [Buy Me a Coffee](https://buymeacoffee.com/mortoize) supports their development. Donations are optional.

<details>
<summary>For developers: source layout and validation</summary>

Runtime sources are in `Source/`; portable test/build helpers are in `Development/`. See [TESTING.md](TESTING.md), [CHANGELOG.md](CHANGELOG.md) and [the visual identity assets](docs/branding/README.md).

CI checks original Lua 5.1, the explicit TOC/XML/asset manifest and selected behavioral regressions. Its badge shows workflow status; native rendering, combat/taint and server/raid acceptance are separate checks.

</details>

## Credits and licenses

Original Mortoize code, publication tooling and new artwork use MIT. Inherited code, data, fonts, media and bundled libraries retain their own terms. See [LICENSE](LICENSE) and [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).

<details>
<summary>Historical source documentation (earlier releases)</summary>

## 0.9.1-RC1 — 2026-12-06

1–3 teljes RAID run (alap: 2), az aktív raid beszámít. Minden megtartott raid összes pullja és bizonyítéka együtt marad; review nem teszi korlátlanná a régi történetet. Tartós run-ID, reload/DC utáni folytatás. Raidváltás vagy 30 másodperc igazolt raidcsoport-kilépés lezár; az instance-ből kisétálás/Release nem zárja le a még létező raidcsoportot. Azonos instance külön látogatásához End current raid gomb. Régi run-ID nélküli történet a felhasználó engedélye alapján egyszer eldobódik; az éppen megszakadt pull és a beállítások megmaradnak. Schema 3: visszalépéshez migráció előtti SavedVariables-mentés is kell. Archive olvasó/író és régi UI-kijelölések biztonságos megszakítása törléskor.

Offline release; not deployed. Detailed proof: `_Knowledge/PerformanceRepair_20261206`.

Mortoizes_RaidFails 0.9.0-RC3 — 2026-12-05

Selected archived encounters are loaded together before totals or export. An unavailable selected archive blocks aggregate review/actions/export and displays its status. Loading no longer opens an empty export textbox. Native inputs, focus, layout, authority and data ownership remain unchanged. No automatic history purge or deployment. Earlier notes follow.

Mortoizes_RaidFails 0.8.2-RC2 — 2026-12-03

RC2 release coordination; runtime behavior remains the validated predecessor behavior.
RC2 package; native client verification is separate. Previous dated notes follow.

## 0.8.1-RC2.1 — 2026-12-03

Own death keeps combat-log observation running while living members fight. Confirmed all-online-members death or own Release closes the local pull as WIPE. Release takes effect immediately, including the finalization grace; a later native Kill cannot rewrite this local result. Positive ghost state is distinct from death, and stale pulls cannot reopen it. Native KILL already confirmed before Release stays KILL. No new dependency, remote wipe, schema or wire change. Pair with Raid Cooldowns 0.1.2-RC5.1. Evidence: Development/RC21/REPORT_HU.md. No live deployment.

# Mortoize's Raid Fails 0.8.0-beta1

Evidence-based raid observations, encounter-end review and **DKP penalties** for original WoW 3.3.5a (12340, Interface 30300, Lua 5.1). English-only interface and spell names.

## Automatic raid modules

Install the core **and all nine companion folders** from the release ZIP. Close and restart the client after adding these addon directories; `/reload` does not reliably discover new addons. Keep existing WTF/SavedVariables. Child modules have no saved data of their own.

Each raid is a native LoadOnDemand addon: ICC, Ulduar, Naxxramas, Trial of the Crusader, Vault of Archavon, Ruby Sanctum, Obsidian Sanctum, Eye of Eternity and Onyxia. The appropriate module loads on physical instance entry or synchronously before its DBM/manual encounter starts. It installs data only, so the late encounter fallback can load during combat without protected-frame changes. A disabled/missing/mismatched module produces an explicit error rather than an empty supported pull.

The core keeps the complete lightweight catalog for settings, historic review and demo. Opening these does not load every raid. **ElvUI > Mortoize's Raid Fails > Raid modules** shows each module's status and a manual Load module now action outside combat and with no active pull. Modules already loaded remain until client reload; only the current encounter's routes process events. No map-browser changes, idle preload, module minimap buttons or new external dependencies are introduced.

## Tank mechanics and assigned soaks

Expected tank damage is retained as mechanic context rather than a personal review candidate. This release adds interpretation for 23 mechanics, covering all 21 currently active historical tank-exemption events plus Big Bang and Ice Tomb context. The seven other historical events remain catalog-only. A native assigned TANK/MAINTANK role and fresh threat for the exact source GUID identify the active tank; class, talents, the spell victim or the boss target alone are insufficient. On clients without usable role/threat evidence the result is **Unknown mechanic context**, without an automatic Pending charge.

Open **ElvUI > Mortoize's Raid Fails > Mechanic roles** before a pull. Choose a mechanic and its **Assigned tank / soaker** participants, including Marrowgar co-tanks or a non-tank Algalon Big Bang soaker. Exact character GUIDs and the selected mechanic/NPC scope are saved. Clear assignments when the strategy changes. Edits require review authority, outside combat and with no active pull; they are captured for the next pull and never alter past decisions. Each mechanic allows at most 40 saved participants.

**Active tank may hold position** defaults ON separately for Sindragosa Blistering Cold, Rotface Slime Spray and heroic Festergut Malleable Goo. It expresses the chosen tank strategy; turn it off for a different strategy. A pre-cast tank snapshot handles Icy Grip and Spray target redirection, with expiry, taunt/death/new-pull invalidation. Festergut tank ownership is read from Festergut while the Goo source is Putricide. Blood Mirror links identify the assigned secondary tank for Delirious Slash. Recognized defensive auras are retained as supporting evidence; a defensive alone does not grant an exemption or prove that every required cooldown was used correctly.

Overview/Pending counts and public candidate reports omit expected, assigned, prevented and neutral mechanic records. **Incidents > Context** and the inspector retain the event, classification reason, tank/source evidence and defensive snapshot; Export includes the pull assignments and per-event classification. Unknown context can receive a reasoned manual attribution after additional review; expected/assigned/prevented effects cannot directly approve a penalty against their recipient. Existing external-result and manual-attribution contracts remain available for separate actual task deviations.

Successful MISS/DODGE/PARRY/IMMUNE/ABSORB/RESIST outcomes are context. Selected historical numeric review gates also prevent ordinary Bloodbolt Splash, Pungent Blight and other below-threshold hits from creating personal Pending noise. A lethal hit still does not prove personal responsibility. Defile, Shadow Trap, Twilight Cutter and Sindragosa Frost Bomb receive no general tank exemption.

Old history and previous manual decisions are preserved without retroactive tank inference. Unknown context is visible evidence of a coverage limitation, not proof of correct play. These changes do not validate all encounter strategies or every detector in the catalog.

## Shared Mortoize design

Named gold sections group the existing controls. Selected context and active input use Mortoize blue; windows, fonts and controls follow the native ElvUI profile. Focus uses the original editor and blinking caret, restoring the resting border after blur, disable, hide or pooled reuse. Export highlights its viewport rather than the scrolling text. ElvUI settings retain the external tree and searchable English help, with named native inline sections and addon-local input pools.

The minimap launcher uses its own full 32 px shield badge. Left click opens Raid Fails; Right click opens a short menu; Alt + Left opens Settings; Shift + Left opens the latest encounter summary. **Appearance / launcher** controls visibility and lets Right click retain the old Open Raid Fails action. The tooltip reflects that preference. Drag release, middle click and combined modifiers do not trigger actions. Existing broker identity, minimap position and active dock ownership are retained. LDB/LibDBIcon remain optional; without them use `/mrf`.

## Open and explore

- `/mrf`: main review workspace.
- `/mrf after`: compact summary for the selected/latest recorded encounter.
- `/mrf demo`: reset three fictional encounters; saved real history is untouched.
- `/mrf cleardemo`: remove the temporary fictional encounters.
- `/mrf help`: searchable English guide inside ElvUI settings.

Demo data is memory-only, marked DEMO and never eligible for deductions. Load/reset is refused in combat or during an active encounter. Use **More > Encounter summary** to inspect the compact view of a demo pull.

## Main workspace

**Overview** groups the selected encounters by player or mechanic. Observed involvement, approved penalty decisions and pending decisions are separate counts. Click a player/mechanic to filter Incidents. Fight context and Assignments remain available within Overview. Context timelines are retained, bounded records, not complete combat logs.

**Incidents** keeps the event list beside a persistent inspector. The inspector shows the observed effect, evidence, assignment context, decision history and involved players. Choose a player explicitly, then **Approve penalty** with an amount to **deduct** and a required reason, or choose **No penalty** without requiring a reason. The field reads **Reason (required for penalty only)**; optional explanations for No penalty are retained. Show full roster permits reasoned manual attribution to another encounter participant. No victim is selected for a penalty automatically.

If the incident has no approved penalty, **No penalties - close incident** records No penalty for its remaining undecided involved players without requiring a reason, then closes only that incident's review. Existing exclusions, evidence, audits and other incidents remain. The last per-player No penalty decision also closes the incident review when all involved players are reviewed and no penalties remain. The full workspace returns to the incident list; the encounter-end view returns to its summary. Existing approved penalties must be reviewed individually before this shortcut is available. This does not finish or archive the entire encounter.

An incident remains pending until every eligible involved player has a decision: Pending 0/3, Partial 1/3, Reviewed 3/3. A manual decision does not rewrite the original observation into an automatically proven failure. Context-only, retracted and post-end records cannot receive approved penalties.

**DKP penalties** shows signed deductions, raw approved amounts, the amount removed by the cap, final deductions and Not deducted status. The existing 0-100 per-rule amount and per-player/per-encounter cap remain unchanged. Selecting several pulls sums each encounter's capped amounts; it does not apply one cap to the entire raid.

The quick pull selector and incident filters open a private opaque ElvUI list with at most ten visible rows and a scrollbar. The list prefers the space below the field, stays inside the viewport, and uses the space above only near the bottom edge. Repeated boss pulls include duration and date/time. Mouse wheel, scrollbar, selection, Escape and owner hide/resize/drag close the appropriate popup without changing another addon's menus. Popup rows and scrollbar controls use explicit low frame levels above the opaque background; no high-level Raise is used.

Use **Choose pulls** to select one or more retained encounters, including kills and wipes. Current and historic pulls remain identifiable. Real and demo history are separate. Only available retained pulls are included; a selection is not proof that the whole raid evening was recorded.

With exactly one encounter selected, **No penalties - close encounter** is available directly in the bottom action row. When no penalties have been approved, one click records No penalty for every remaining undecided involved player across that entire fight, including incidents hidden by search/filters, and closes the review window. No reason or confirmation dialog is required. Existing exclusions and their reasons/audits are preserved. Other encounters are unchanged. The action is hidden for multi-pull selections and disabled for approved penalties, completed closure, combat or missing authority/finalization. Evidence remains subject to normal history retention.

The default main window is **760 x 520 UI units**, with 24-unit overview rows at the standard 13-point profile font. Hover a player/mechanic for the retained description or click to inspect matching incidents. The main window can be resized and remembers its position and dimensions. Existing oversized saved dimensions are reduced once; previous dimensions are retained, and later user resizing is preserved.

The incident inspector, Choose pulls, More actions, export and reasoned-close windows share one **adjacent side dock**, with one panel open at a time. The dock prefers the right side, uses the left near the screen edge, and adjusts the cluster to fit smaller viewports. Drag either title to move the cluster; resizing or closing the owner carries/closes its dock. The incident list remains visible while reviewing. Opaque native ElvUI backgrounds and explicit parent/frame levels prevent the main panel's controls showing through a secondary window. Settings and Help still open native ElvUI configuration.

Profile fonts are never uniformly scaled down to fit. Unsaved amount/reason drafts are kept in memory per encounter, incident and player. Corrected external evidence invalidates stale drafts and requires review again.

## Immediately after an encounter

When **ElvUI > Mortoize's Raid Fails > After encounter > Open review when needed** is enabled, eligible kill/wipe results open the compact review workspace after finalization and outside combat. The existing saved preference is retained; fresh installations keep auto-open OFF.

The compact window shows boss, mode, result, duration, pending decisions and observed incidents. Its Review buttons open the same evidence and per-player decision workflow in place. DKP penalties shows approved deductions; Full review opens the main inspector for that encounter. Both workspaces share real review data and audits. Later and the close button preserve pending work. **No penalties - close encounter** also closes the whole fight here in one click without a reason or dialog when there are no approved penalties. If penalties have already been approved, the existing Close without penalties action still opens the explicitly labelled reason dialog before clearing them; that separate path also remains under More in the full workspace.

Entering combat defers the compact window. A new pull hides review dialogs and cancels the old automatic popup; its review data remains in history. Kill and wipe use the same workflow. A wipe does not automatically establish a Wipe-causing mistake.

## ElvUI styling and help

Windows use the local WotLK fork's Default template; buttons, inputs, dropdowns and scrollbars use its skin helpers. Fonts and font style/size come from the ElvUI profile. Mortoize gold `d7b56d` and blue `76b8e7` retain their section/context meaning; statuses also have text labels. A standalone fallback is retained because ElvUI remains optional in the TOC.

Settings opens this addon's ElvUI category without closing an already-open configuration. Help is an eleven-chapter tree with a readable parent page and search on the reader pages. Configuration opening is deferred during combat. ElvUI_OptionsUI remains load-on-demand and is deliberately absent from TOC dependencies.

## DKP limitations

**This release does not deduct DKP.** Approve penalty records a review decision; it does not send a financial transaction. Apply penalties is disabled and states that the GuildDKP penalty adapter is unavailable. Existing policy ON/OFF state and per-pull policy snapshots are preserved. Officer Note permission alone does not supply an adapter. No guild note or balance is modified.

Rules retain Monitor, Severity and a directly typed deduction amount. Severity starts at Minor 10, Medium 25, Major 50 or Wipe-causing 100; manual 0-100 overrides and encounter caps are preserved. Changes apply to the next pull. Global deduction-policy OFF remains an immediate stop for the active pull.

## Reports, exports and history

More contains Export selection and Report encounter. Reporting requires one selected encounter and uses the configured output; it does not approve penalties. Default reports remain Self / after encounter / kills and wipes. Public automatic reports remain RL-only; assistants may report manually. At most six sanitized 255-byte lines are sent, one per second. A new pull cancels queued output. Demo reports are Self only.

Export selection includes each selected pull's evidence, decisions, revisions, assignment context, bounded timeline and dropped-data counters. It opens copyable text inside the game. No unrestricted file writing is attempted.

Ordinary retained history defaults to 20 pulls (5-50 configurable). Pending reviews and approved unresolved penalties retain their existing protection. At 200 retained real pulls collection stops instead of silently deleting reviews. Limits remain 500 incidents, 24 evidence rows per incident, 2000 context events and 200 assignment results per pull. Missing/truncated/reload-gap coverage is displayed explicitly.

## Engine and integrations

The catalog contains 137 rules: 113 working observation detectors and 24 catalog-only entries. Mechanic interpretation now separates expected/assigned effects from personal review candidates. Observation does not prove culpability; monitoring configuration does not implement missing detectors. Raid event/spell/NPC data now lives in the matching native raid module; all full definitions remain equivalent to 0.7.0-beta1 after loading. DBM owns encounter lifecycle and combat logging; Raid Fails never starts/stops the combat-log file. Without DBM, `/mrf start <DBM mod ID>` and `/mrf stop` retain their manual behavior.

SavedVariables names, schema, policy snapshots, local API 2 and legacy Cooldowns schema-1 compatibility are preserved. Corrections, retractions and their audits remain supported. There is no network review synchronization, financial adapter, direct guild-note write or replacement LibFail global. Raid Cooldowns owns assignment planning and evaluation.

## Verification

Run `python Development/test_external_reports.py`, `python Development/test_ui_redesign.py`, `python Development/test_researched_observations.py` and `python Development/test_cached_toc.py` from the repository root. The new UI suite exercises native widget creation, actual local ElvUI skin functions, partial reviews, drafts, combat/authority gates, shared compact/full data, multi-pull caps, archive preflight and adaptive layout. Offline layout previews are generated from Lua-created frame geometry with the bundled ElvUI font.

**Offline checks and layout previews are not native-client screenshots.** Live rendering, real-client input/focus, dragging/resizing and raid performance require an in-game smoke test. See `Development/RELEASE_0.5.0_HU.md` for the release checklist.

</details>

Development candidate 0.10.5-RC1 adds explicit `/mrf exportfile` and `/mrf exportfile stop`. Windows x64 LuaJIT writes a new owned file; other clients retain copyable export. Original settings/history are retained. Native game acceptance is pending; published download links intentionally identify the accepted 0.10.4-RC1 installer.
