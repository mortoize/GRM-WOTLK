> Current release candidate: `2.9.9-RC1`. Hungarian localization repaired and checked in Lua 5.1 and LuaJIT. Native rendering and live raid/server acceptance remain separate.

<div align="center">

**2.9.7-RC1**: Direct LuaJIT JSON string writing and reliable class binding for a first native observation. Lua 5.1/LuaJIT compatibility is preserved.

# Mortoize's GuildRosterManager

[![CI](https://github.com/mortoize/GRM-WOTLK/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/mortoize/GRM-WOTLK/actions/workflows/ci.yml) [![RC release](https://img.shields.io/github/v/release/mortoize/GRM-WOTLK?include_prereleases&sort=semver&label=release&style=flat)](https://github.com/mortoize/GRM-WOTLK/releases) [![Original WoW 3.3.5a](https://img.shields.io/badge/WoW-3.3.5a-d7b56d?style=flat)](#install-and-update) [![Ten languages](https://img.shields.io/badge/languages-10-76b8e7?style=flat)](#documentation-and-languages)

[![GitHub issues](https://img.shields.io/github/issues/mortoize/GRM-WOTLK?style=flat)](https://github.com/mortoize/GRM-WOTLK/issues) [![Buy Me a Coffee](https://img.shields.io/badge/Buy_Me_a_Coffee-support-ffdd00?style=flat&logo=buymeacoffee&logoColor=000)](https://buymeacoffee.com/mortoize)

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/branding/logo-dark.png">
  <source media="(prefers-color-scheme: light)" srcset="docs/branding/logo-light.png">
  <img src="docs/branding/logo-light.png" alt="Mortoize&#x27;s GuildRosterManager logo" width="720">
</picture>

**Bring guild roster tools and your own character snapshots into one readable workspace.**

[Download](https://github.com/mortoize/GRM-WOTLK/releases/download/v2.9.9-RC1/GRM-WOTLK-2.9.9-RC1.zip) · [Documentation](docs/README.md) · [Report an issue](https://github.com/mortoize/GRM-WOTLK/issues) · [Support development](https://buymeacoffee.com/mortoize)

[Features](#features) · [Quick start](#quick-start) · [Install](#install-and-update) · [Languages](#documentation-and-languages) · [Help](#help-and-support)

</div>

## Features

- Browse the guild roster, main/alt relationships and known character profiles.
- Keep public and protected notes subject to explicit native permissions.
- Review requests and supported whisper-command workflows.
- Browse own-character equipment, professions, Quests and Achievements.
- Use InspectData, GearLens and optional DataStore observations with source context.
- Rebuild profiles from saved native InspectData/GearLens observations and explicitly save generated Public Notes without a Shift modifier. [Behavior and safeguards](docs/SHARED-PROFILES-HU.md).

## Quick start

1. Open `/grm` and review the roster and available permissions.
2. Select a character to inspect its observed profile and source freshness.
3. Use the personal-character pages for read-only cross-character browsing.

## Install and update

**Original World of Warcraft 3.3.5a · build 12340 · Interface 30300 · Lua 5.1.**

<!-- installer-download:start -->
**Download the installable RC ZIP:** [GRM-WOTLK-2.9.5-RC2.zip](https://github.com/mortoize/GRM-WOTLK/releases/download/v2.9.9-RC1/GRM-WOTLK-2.9.9-RC1.zip)

Latest published installer: **2.9.5-RC2** — RC prerelease. [Release notes and SHA256 checksums](https://github.com/mortoize/GRM-WOTLK/releases/tag/v2.9.5-RC2). Use the installer ZIP; GitHub's automatic source archive is for development.
<!-- installer-download:end -->

Close WoW completely, extract every addon folder from the ZIP directly into `Interface/AddOns`, enable the addon and its dependencies, then restart the entire client. Keep your own WTF/SavedVariables when updating.

Required dependencies: **ElvUI, ElvUI_InspectData, ElvUI_GearLens**. Install their matching original-WotLK versions separately.

<details>
<summary>Included addon folders</summary>

- `ElvUI_GRM`
- `ElvUI_GRM_Documentation`

</details>

## Documentation and languages

[English](docs/enUS/README.md) · [Magyar](docs/huHU/README.md) · [Deutsch](docs/deDE/README.md) · [Français](docs/frFR/README.md) · [Español (España)](docs/esES/README.md) · [Español (Latinoamérica)](docs/esMX/README.md) · [Русский](docs/ruRU/README.md) · [한국어](docs/koKR/README.md) · [简体中文](docs/zhCN/README.md) · [繁體中文](docs/zhTW/README.md)

Read the [complete manual index](docs/README.md) for settings, examples and troubleshooting. Fresh installations follow the original client language; enGB uses enUS. A manual selection is saved. Hungarian keeps English WoW names and terminology. Additional language catalogs include machine translation; native-speaker review is welcome. CJK/Hangul content requires suitable in-game font coverage.

Open `/ec` → this addon → **Help** for the menu-based guide, language selector and search. The guide stays inside the native ElvUI configuration tree.

## Integrations

Required: ElvUI, InspectData and GearLens. Optional DataStore providers supply cached own-character observations. Personal views remain read-only; native guild writes require the relevant permission.

## Help and support

[Report a reproducible issue](https://github.com/mortoize/GRM-WOTLK/issues) with the addon version, steps and a focused Lua error. See [SUPPORT.md](SUPPORT.md) and [CONTRIBUTING.md](CONTRIBUTING.md) for reporting and translation contributions.

If the addons help you, [Buy Me a Coffee](https://buymeacoffee.com/mortoize) supports their development. Donations are optional.

<details>
<summary>For developers: source layout and validation</summary>

Runtime sources are in `Source/`; portable test/build helpers are in `Development/`. See [TESTING.md](TESTING.md), [CHANGELOG.md](CHANGELOG.md) and [the visual identity assets](docs/branding/README.md).

CI checks original Lua 5.1, the explicit TOC/XML/asset manifest and selected behavioral regressions. Its badge shows workflow status; native rendering, combat/taint and server/raid acceptance are separate checks.

</details>

## Credits and licenses

Original Mortoize code, publication tooling and new artwork use MIT. Inherited code, data, fonts, media and bundled libraries retain their own terms. See [LICENSE](LICENSE) and [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).

ElvUI7 feature candidate: see [required versions and upgrade/downgrade instructions](COMPATIBILITY.md). Native acceptance is pending.
