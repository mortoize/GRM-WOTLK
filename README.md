# GRM-WOTLK

Guild roster and personal character views with explicit native-write permissions.

**Original World of Warcraft 3.3.5a · build 12340 · Interface 30300 · Lua 5.1.**
Current version: **2.8.1-RC2** (prerelease).

<!-- installer-download:start -->
**Download the installable ZIP:** [GRM-WOTLK-2.8.1-RC2.zip](https://github.com/mortoize/GRM-WOTLK/releases/download/v2.8.1-RC2/GRM-WOTLK-2.8.1-RC2.zip)

[Release notes and SHA256 checksums](https://github.com/mortoize/GRM-WOTLK/releases/tag/v2.8.1-RC2). This is an RC/beta prerelease. The ZIP is a permanent release asset and downloads without an account. GitHub's `releases/latest` shortcut excludes prereleases; use the links above. The automatic **Source code (zip)** download is the development source, not the installer.
<!-- installer-download:end -->

## Install and update

Download the installer ZIP from [Releases](https://github.com/mortoize/GRM-WOTLK/releases). Extract its addon folders directly into `Interface/AddOns`. Keep existing WTF/SavedVariables. Close WoW completely before replacing files and restart afterward.
The automatic GitHub source archive is a development checkout; it is not the installer.

Required dependencies: ElvUI, ElvUI_InspectData, ElvUI_GearLens.
Install the matching WotLK versions of dependencies separately. Optional integrations are documented in the actual TOCs; they are not all mandatory.

Installer folders: `ElvUI_GRM`.

## Source and validation

Runtime sources: `Source/`. Portable test/build helpers: `Development/`.
See [TESTING.md](TESTING.md), [CONTRIBUTING.md](CONTRIBUTING.md), [CHANGELOG.md](CHANGELOG.md) and [the Hungarian guide](docs/README.hu.md).
CI validates original Lua 5.1, the explicit TOC/XML/asset manifest and selected behavioral regressions. Native rendering, combat/taint and FPS/raid acceptance are reported separately.

## License and credits

Original Mortoize code and publication tooling use MIT. Inherited code, data, fonts, media and bundled libraries retain their own notices and terms. See [LICENSE](LICENSE) and [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md). This is not a blanket relicensing of third-party components.

Report reproducible issues without posting account data or complete private saved variables. See [SUPPORT.md](SUPPORT.md).
