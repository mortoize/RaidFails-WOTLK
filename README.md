> Current development candidate: `0.10.8-RC1`: standalone embedded Wrath API1 helper and guarded CLEU/unit queries. Legacy operation remains complete; native raid/performance acceptance is pending. ElvUI presentation compatibility remains documented in [compatibility](COMPATIBILITY.md).

<div align="center">

**0.10.6-RC1**: Bounded streaming file export on Windows x64 LuaJIT; classic clients keep the copyable export. Lua 5.1/LuaJIT compatibility is preserved.

# Mortoize's Raid Fails

[![CI](https://github.com/mortoize/RaidFails-WOTLK/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/mortoize/RaidFails-WOTLK/actions/workflows/ci.yml) [![RC release](https://img.shields.io/github/v/release/mortoize/RaidFails-WOTLK?include_prereleases&sort=semver&label=release&style=flat)](https://github.com/mortoize/RaidFails-WOTLK/releases) [![Original WoW 3.3.5a](https://img.shields.io/badge/WoW-3.3.5a-d7b56d?style=flat)](#install-and-update) [![Ten languages](https://img.shields.io/badge/languages-10-76b8e7?style=flat)](#documentation-and-languages)

[![GitHub issues](https://img.shields.io/github/issues/mortoize/RaidFails-WOTLK?style=flat)](https://github.com/mortoize/RaidFails-WOTLK/issues) [![Buy Me a Coffee](https://img.shields.io/badge/Buy_Me_a_Coffee-support-ffdd00?style=flat&logo=buymeacoffee&logoColor=000)](https://buymeacoffee.com/mortoize)

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/branding/logo-dark.png">
  <source media="(prefers-color-scheme: light)" srcset="docs/branding/logo-light.png">
  <img src="docs/branding/logo-light.png" alt="Mortoize&#x27;s Raid Fails logo" width="720">
</picture>

**Review encounter incidents, mechanic context and reasoned decisions in one workspace.**

[Download](https://github.com/mortoize/RaidFails-WOTLK/releases/download/v0.10.5-RC1/RaidFails-WOTLK-0.10.5-RC1.zip) · [Documentation](docs/README.md) · [Report an issue](https://github.com/mortoize/RaidFails-WOTLK/issues) · [Support development](https://buymeacoffee.com/mortoize)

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
**Download the installable RC ZIP:** [RaidFails-WOTLK-0.10.4-RC1.zip](https://github.com/mortoize/RaidFails-WOTLK/releases/download/v0.10.5-RC1/RaidFails-WOTLK-0.10.5-RC1.zip)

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

ElvUI7 feature candidate: see [required versions and upgrade/downgrade instructions](COMPATIBILITY.md). Native acceptance is pending.
