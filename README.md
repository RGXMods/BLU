<div align="center">

<img src="media/Textures/logo.png" alt="BLU logo" width="144">

# RGX | Better Level-Up!

<p><img src="https://raw.githubusercontent.com/RGXMods/BLU/main/media/Textures/kiwi.gif" alt="RealmGX Kiwi" width="24" height="15"> <strong>The Kiwi Says:</strong> &ldquo;Bwwiiiee.&rdquo;</p>

Configurable sound cues for combat and progression in World of Warcraft Retail, WoW Forever, and Classic progression.

## Support development

**Support development:** these addons are a one-person project, funded entirely by the community. Times are tight right now — if they make your game better, a one-time tip genuinely helps keep them maintained.

Scan a code to leave a one-time tip.

| Chime | Cash App | Venmo | PayPal |
|---|---|---|---|
| <img src="https://raw.githubusercontent.com/RGXMods/RGX-Framework/main/docs/donation/chime.png" alt="Chime QR code" width="160"> | <img src="https://raw.githubusercontent.com/RGXMods/RGX-Framework/main/docs/donation/cash-app.png" alt="Cash App QR code" width="160"> | <img src="https://raw.githubusercontent.com/RGXMods/RGX-Framework/main/docs/donation/venmo.png" alt="Venmo QR code" width="160"> | <img src="https://raw.githubusercontent.com/RGXMods/RGX-Framework/main/docs/donation/paypal.png" alt="PayPal QR code" width="160"> |

[![Release](https://img.shields.io/github/v/release/RGXMods/BLU?style=for-the-badge&logo=github&color=05dffa)](https://github.com/RGXMods/BLU/releases)
[![WoW Retail](https://img.shields.io/badge/WoW-Retail-148eff?style=for-the-badge&logo=worldofwarcraft&logoColor=white)](https://worldofwarcraft.blizzard.com/)
[![License](https://img.shields.io/github/license/RGXMods/BLU?style=for-the-badge&color=2dc26b)](https://github.com/RGXMods/BLU/blob/main/LICENSE)

[![CurseForge](https://img.shields.io/badge/CurseForge-Download-f16436?style=flat-square&logo=curseforge&logoColor=white)](https://www.curseforge.com/wow/addons/betterlevelup)
[![Wago](https://img.shields.io/badge/Wago-Download-b96ad9?style=flat-square)](https://addons.wago.io/addons/blu)
[![Discord](https://img.shields.io/badge/Discord-RealmGX-5865f2?style=flat-square&logo=discord&logoColor=white)](https://discord.gg/N7kdKAHVVF)

**[Features](#features) | [Installation](#installation) | [Commands](#commands) | [Sound System](#sound-system) | [Support](#support)**

</div>

---

## What is BLU?

**BLU** gives moments you care about a sound of their own. Hear when combat starts or ends, give a PvP win its own cue, or make a level-up sound different from an achievement. Choose from bundled audio, compatible SharedMedia packs, or your own recordings.

**BLU** is the canonical addon for **Retail**, **WoW Forever**, and **Classic progression**. One download serves every client: the game selects the right setup from the TOCs inside the same `BLU` folder, so there is no flavor-specific archive to choose and every client keeps its supported features and UI.

### Languages

BLU follows your WoW client language. The options panel, slash-command replies, welcome message and minimap tooltip are translated into German, Latin American and European Spanish, French, Italian, Korean, Brazilian and European Portuguese, Russian, Simplified Chinese and Traditional Chinese, with English as the fallback for any untranslated string.

## Features

| | Feature | What it provides |
|---|---|---|
| | **50+ game sound libraries** | Favorites from Final Fantasy, Zelda, Mario, Skyrim, Pokemon, Warcraft, and many more |
| | **Combat cues** | Individual sounds for entering and leaving combat, Bloodlust and similar buffs when detected, and PvP victories. Pick a separate music track if you want one. |
| | **Extensive event coverage** | Levels, achievements, quests, reputation, renown, battle pets, delves, honor, housing, and Trading Post activity |
| | **Granular audio control** | Per-event choices, volume variants, previews, and selective muting of matching WoW sounds |
| | **Sound packs** | Automatic discovery plus APIs for simple and full three-volume third-party packs |
| | **Custom sounds** | Register your own `.ogg`, `.mp3`, or `.wav` files in game |
| | **Modern configuration** | Tabbed options, profiles, modular features, and built-in diagnostics |

> Each bundled selection includes Low, Medium, and High variants. Special collections may include several alternate cues.

## Supported events

BLU provides separate enable, sound-selection, and volume controls for its
supported event modules.

| Category | Available cues |
|---|---|
| **Achievements** | Achievement earned and achievement criteria progress |
| **Battle Pets** | Pet level-up and pet capture |
| **Boss Encounters** | Boss start (it wins over the generic combat start), encounter end, and victory |
| **Collections** | Appearance, mount, pet and toy unlocks |
| **Combat** | Combat start and end, supported Bloodlust-family buffs, PvP victory, and the Offensive, Defensive and Crowd Control subpages |
| **Delves** | Companion level-up, life lost, and life gained |
| **Hardcore** | Your own death, party deaths, raid deaths, and other nearby deaths |
| **Honor** | Honor rank increases |
| **Housing** | Favor/XP, level-up, rewards, and decor collection |
| **Leveling** | Character level-up |
| **Music** | Combat and boss music, with a switch that is independent of Combat |
| **Professions (Forever)** | Skill-ups and recipe learning |
| **Quests** | Accepted, turned in, complete-at-quest-giver, and objective progress |
| **Reputation** | Reputation standing, major-faction renown rank increases, per-faction cues, and new faction discovery where the client has it |
| **Trading Post** | Activity completion and purchases |

Event availability follows the selected client. The package carries every
client's manifest, so unused event groups stay out of the panel rather than
appearing as dead options. BLU's modular controls allow the rest to be disabled.

## Sound library

The bundled library includes sounds inspired by more than 50 games, including
Final Fantasy, The Legend of Zelda, Pokemon, Skyrim, Warcraft III, Mario,
Minecraft, Morrowind, Path of Exile, RuneScape, Sonic the Hedgehog, and The
Witcher 3. Some collections provide multiple alternate cues in addition to the
standard volume variants.

BLU organizes sounds by game and variant in nested selection menus. Preview
buttons let you test a selection before closing the options panel.

## Compatibility and requirements

BLU targets World of Warcraft Retail, WoW Forever, and Classic progression from
one package. The client picks `BLU.toc` for Retail, `BLU_Forever.toc` for WoW
Forever, and `BLU_Vanilla.toc` / `BLU_TBC.toc` / `BLU_Mists.toc` for the Classic
clients. The canonical version is maintained in [`BLU.toc`](BLU.toc); the
manifests and interface values are validated by the flavor contract.

- [RGX-Framework](https://github.com/RGXMods/RGX-Framework) is required.
- Install the one BLU package; do not install a flavor-specific copy.

## Installation

1. Install BLU from [CurseForge](https://www.curseforge.com/wow/addons/betterlevelup), [Wago](https://addons.wago.io/addons/blu), or [GitHub Releases](https://github.com/RGXMods/BLU/releases).
2. Install the required [RGX-Framework](https://github.com/RGXMods/RGX-Framework) dependency if your addon manager does not resolve it automatically.
3. Launch your WoW client and type `/blu`.
4. Choose a sound for each event and preview it directly from the options panel.

Every release ships one archive, `BLU-vX.Y.Z.zip`, for all supported clients.
The client reads the TOC that matches its flavor, so the same files work in
Retail, WoW Forever, Classic Era, Anniversary and Mists without a separate
download:

| Client | TOC the client reads | `## Interface:` |
|---|---|---|
| Retail | `BLU.toc` | `120107` |
| WoW Forever | `BLU_Forever.toc` | `16001` |
| Classic Era | `BLU_Vanilla.toc` | `11509` |
| Anniversary (TBC) | `BLU_TBC.toc` | `20506` |
| Mists | `BLU_Mists.toc` | `50504` |

### Upgrading from the old BLU_Forever or BLU_Classic addons

Keep the old addon folder installed and enabled for one login. World of
Warcraft only loads a SavedVariables file for an addon that is loaded, so BLU
can only read the old profiles while that folder is present. On that login BLU
imports each old profile into the picker as `<name> - Forever` or
`<name> - Classic`. It never replaces or switches the profile you are using and
never writes to the old file. After that login the old folder can be removed.

Manual installs belong in:

```text
World of Warcraft/_retail_/Interface/AddOns/BLU
World of Warcraft/_forever_/Interface/AddOns/BLU
World of Warcraft/_classic_era_/Interface/AddOns/BLU
World of Warcraft/_anniversary_/Interface/AddOns/BLU
World of Warcraft/_classic_/Interface/AddOns/BLU
```

For a manual installation, confirm the dependency is installed beside BLU:

```text
World of Warcraft/_retail_/Interface/AddOns/RGX-Framework
```

Restart WoW or run `/reload`, then verify both addons are enabled at character
select.

## Configuration

Open `/blu` and use the tabbed options panel to configure event modules,
profiles, sounds, and diagnostics.

1. Enable only the event modules you want BLU to handle.
2. Select and preview a sound for each event.
3. Choose the Low, Medium, or High variant where available.
4. BLU automatically mutes the matching default WoW cue while a replacement sound is selected; choosing **None** (or turning the module off) restores the Blizzard sound immediately.
5. Create or select a profile when you need a different setup.

Settings are stored in `BLUDB`. Profiles allow separate configurations without
requiring duplicate addon folders.

## Commands

| Command | Description |
|---|---|
| `/blu` | Open options |
| `/blu help` | Show command help |
| `/blu status` | Show addon status |
| `/blu enable` / `/blu disable` | Enable or disable BLU |
| `/blu debug` | Toggle diagnostics |
| `/blu refresh` | Rebuild external and custom sound registries |
| `/blu rescan` | Discover newly registered media |
| `/blu addcustom myfile` | Add a compatible custom sound |
| `/blu removecustom path` | Remove a registered custom sound |

## Sound system

BLU supports three sound sources:

1. **Bundled sounds:** Full Low, Medium, and High variants included with BLU.
2. **External sound packs:** Addons discovered automatically or registered
   through BLU's public sound-pack APIs.
3. **User custom sounds:** Compatible `.ogg`, `.mp3`, and `.wav` files added
   from the Sounds tab or slash commands.

### Custom Sounds

Open `/blu`, select the **Sounds** tab, and use **User Custom Sounds** to add a short filename such as `myfile.ogg`. BLU checks common AddOns locations and registers the first compatible match.

```text
/blu addcustom myfile
/blu addcustom myfile.ogg
/blu addcustom Interface\AddOns\myfile.ogg | My Custom Sound
```

Sound-pack authors can use `BLU:RegisterExternalSoundPack()` for simple files or `BLU:RegisterSoundPack()` for complete Low/Medium/High packs. See the [Sounds Guidelines](https://github.com/RGXMods/BLU/wiki/Sounds-Guidelines) for current layouts and examples.

BLU also ships an empty `sounds\user` folder inside its own folder, beside its built-in `sounds\wow_default` (the game's own sounds) and `sounds\game` (sounds from other games). Files you put in `sounds\user` work the same way, but a BLU update replaces that folder, so keep a copy or use `BLU_Sounds`.

Create a folder named `BLU_Sounds` in `Interface\AddOns\`, beside the BLU folder and not inside it, and put your sound files (`.ogg`, `.mp3`, `.wav`) there. BLU updates replace everything inside their own folder, but never touch `BLU_Sounds`. Name files `custom01` to `custom99` and they appear in the sound lists on their own; any other name is added from `/blu` > Sounds > Add Custom Sound (`myfile` or `myfile.ogg`) or with `/blu addcustom myfile`. Type the name however you remember it: the extension can be left off or wrong (a file that Windows shows as `boop.ogg` but is really `boop.ogg.ogg` is found too), spaces, underscores and hyphens count as the same, and a sound in a subfolder of `BLU_Sounds` (such as `sounds`, `media\sounds`, or `BLU_Sounds` unzipped inside itself) is found by its name alone. You can also paste the full path.

WoW only sees files that existed when the game started, so fully restart after adding files (a `/reload` is not enough). `/blu folder` shows the folder and how many custom sounds BLU found. When a name is not found, BLU says where to put the file. Files you put in BLU's own `user\sounds` folder with earlier versions still work, but move them to `BLU_Sounds`: anything inside the BLU folder is deleted when BLU updates.

### Sound-Pack Authors

`BLU:RegisterExternalSoundPack()` bridges simple single-file packs.
`BLU:RegisterSoundPack()` registers complete BLU-compatible packs with volume
variants. The [Sounds Guidelines](https://github.com/RGXMods/BLU/wiki/Sounds-Guidelines)
document the supported layouts and current API examples.

## Troubleshooting

- Confirm WoW's Master volume is enabled.
- Use `/blu rescan` after another addon registers new media.
- Use `/blu refresh` after adding or removing external/custom packs.
- Some audio may pause briefly the first time WoW caches it.
- Confirm BLU and RGX-Framework are both enabled if `/blu` does not open.
- Use `/blu debug` and include the resulting context in reproducible reports.

## Support

- [GitHub Issues](https://github.com/RGXMods/BLU/issues) for reproducible bugs
- [RealmGX Discord](https://discord.gg/N7kdKAHVVF) for help, feedback, and sound suggestions
- [Release history](docs/CHANGES.md) for detailed production and development changes

## Contributing

Bug reports, translations, feature ideas, and sound suggestions are welcome. Keep reports focused and include reproduction steps when possible.

Development is maintained in the
[canonical GitLab repository](https://gitlab.dicematrix.cloud/rgxmods/warcraft/BLU).
Public packages and release notes are
published through [RGXMods GitHub Releases](https://github.com/RGXMods/BLU/releases).

Stable releases use version tags and package the addon for distribution.
Development and release context is recorded in [the changelog](docs/CHANGES.md)
and [roadmap](docs/ROADMAP.md).

- Framework-first addon development: the [agent directives](docs/AGENT-DIRECTIVES.md)
  document the MCP tool loop, the declarative `RGXAddon` contract surface,
  forbidden raw-WoW patterns, and the release discipline enforced by `AGENTS.md`.

## License

BLU is available under the [MIT License](https://github.com/RGXMods/BLU/blob/main/LICENSE).

## Support development

Prefer a direct tip? [Buy Me a Coffee](https://www.buymeacoffee.com/donniedice) · [GitHub Sponsors](https://github.com/sponsors/donniedice)

---

<div align="center">

### RealmGX Mods

**Made by [DonnieDice](https://github.com/donniedice) for the [RealmGX](https://realmgx.com) community.**

[Simple Quest Plates](https://github.com/RGXMods/SimpleQuestPlates) | [Remove Nameplate Debuffs](https://github.com/RGXMods/RemoveNameplateDebuffs)

</div>
