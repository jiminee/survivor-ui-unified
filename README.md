# SurvivorUI Unified – Azeroth Survivors and Azeroth Survivors: Reborn Interface

[![Latest Release](https://img.shields.io/github/v/release/jiminee/survivor-ui-unified?label=Latest%20Release&color=2ea44f)](https://github.com/jiminee/survivor-ui-unified/releases/latest)
[![License: GPL-3.0](https://img.shields.io/badge/License-GPL--3.0-blue.svg)](LICENSE)

**SurvivorUI** is a comprehensive interface addon suite for [Azeroth Survivors](https://github.com/samwhosung/benilla), bringing a cleaner, more customizable, and information-rich interface to your runs.

Originally created for Azeroth Survivors by **morderous**, the project has since expanded with extensive development, integration, and new functionality for **Azeroth Survivors Reborn**.

The unified project supports both game editions, preserving the original experience while introducing Reborn-specific integrations and additional features.

## Screenshots

![SurvivorUI in-game screenshot](docs/screenshots/screenshot.png)

![Import / Export feature](docs/screenshots/screenshot-importexport.png)

![Profiles feature](docs/screenshots/screenshot-profiles.png)

![Loot tracking feature](docs/screenshots/screenshot-loot.png)

SurvivorUI consists of two independent addons:

- **SurvivorUI** – The main interface, featuring unit frames, action bars, run tracking, combat information, customization, and more.
- **SurvivorPlates** – Custom enemy and friendly nameplates with health bars, status indicators, and additional combat information.

You can use either addon independently or install both for the complete interface experience.

These are fan-made addons and are not affiliated with the game or its developers.

---

## Project Development

SurvivorUI builds upon the original work while continuing development for both supported editions.

### Original

The original Azeroth Survivors implementation remains part of the unified project.

Existing functionality has been maintained and expanded with additional interface improvements, customization options, quality-of-life features, and data-driven improvements.

### Azeroth Survivors Reborn

Reborn integration introduces edition-aware functionality and adaptations for the Reborn API, including Reborn-specific combat information, notification categories, tracker refinements, and updated 0.8.30 reference data.

This includes:

- Dedicated Reborn compatibility and API integrations.
- Reborn-specific spell and class data, updated for game patch 0.8.30.
- Reborn card-selection presentation that preserves the game's native card behavior while refining the layout.
- Expanded Reborn party support for the player and up to nine other warband members, with party inspection and shield information.
- Reborn-specific cooldown-floor indicators and improved spell identity/icon resolution in Jewelry Collection and run records.
- Adapted talent and ability lookups.
- Reborn run tracking and combat information.
- Improved enemy, guardian, and boss detection.
- Reborn-specific nameplate and boss bar functionality.
- Additional Reborn-only interface options and modules.

Original and Reborn functionality are handled separately where necessary, allowing each edition to retain its intended behavior without introducing unwanted changes to the other.

---

## Features

### SurvivorUI

A complete interface replacement and enhancement suite.

**Interface and Customization**
- Dark, minimalist interface design.
- Customizable player and target frames.
- Custom action bar with cooldown indicators.
- Customizable buffs and debuffs.
- Square minimap and redesigned chat panel.
- Redesigned character pane and tooltips.
- Custom fonts and interface styling.
- Hide unnecessary default interface elements.
- Movable and resizable interface panels.
- Global and individual panel scaling.
- Extensive options panel with live previews.
- Customizable panel visibility, colors, sizes, and layouts.

**Combat Information**
- Custom combat text with damage source icons.
- Damage meter with damage, DPS, healing, and party damage.
- Critical strike tracking and Biggest Crits.
- Detailed damage breakdowns.
- Damage taken tracking.
- DoT, fear, and totem counters.
- Custom boss health bars and debuff tracking.
- Enemy and guardian information.

**Run Tracking**
- Run timer and boss progression tracker.
- Boss arrival and defeat timestamps.
- Run statistics and performance information.
- Kill pace comparisons against previous runs.
- Per-boss performance tracking.
- Loot tracking.
- Kills, gold, and cache information.
- Run History with saved run information.
- Build and ability tracking.
- Jewelry and equipment tracking.

**Build and Collection**
- Ability and spell tracking.
- Spell ranks and damage contributions.
- Jewelry tracking in the build list.
- Legendary amulet tracking.
- Jewelry Collection with discovered and undiscovered items.
- Class-specific legendary amulet information.
- In-game Guide covering game mechanics, abilities, and jewelry.

**Additional Features**
- Performance monitoring and addon diagnostics.
- Import and Export of supported addon settings.
- Multiple language support.
- Customizable nameplates.
- Extensive options for both Original and Reborn.

### SurvivorPlates

A standalone nameplate enhancement addon.

- Custom health bars and enemy name displays.
- Different visual styles for normal enemies, elites, guardians, and bosses.
- Individual colors and sizes for enemy types.
- Distinctive boss and guardian indicators.
- Target highlighting and debuff tracking.
- Friendly nameplates for pets, summons, totems, and co-op players.
- Crowd-control indicators.
- Customizable visibility, scaling, and interaction behavior.

---

## Reborn-Specific Features

The following additions and adaptations are developed specifically for Azeroth Survivors Reborn.

- **Reborn Run Tracker:** Adapted run tracking and encounter-progression information.
- **Reborn Spell Data:** Dedicated spell catalog and class-specific ability information.
- **Talent Integration:** Reborn talent tree data and compatibility.
- **Range Indicator:** Spell-range and guardian aggro information, with character and minimap indicators.
- **Guardian and Boss Detection:** Adapted detection for Reborn's enemy types and encounters.
- **Dash Button:** Optional Divine Steed / Dash button functionality.
- **Reborn Nameplates:** Adapted guardian, elite, and boss recognition.
- **Reborn Options:** Edition-specific settings and module controls.
- **Reborn Loot and Trophy Tracking:** Revamped Loot and Trophy tracking, including detailed Loot pickup cards.
- **Reborn Toasts:** Configurable Loot, Trophy, and Achievement notifications with native-notification handoff controls.
- **Reborn Compatibility:** API-specific adaptations while keeping Original functionality separate.

Reborn functionality continues to evolve alongside the game and its API.

---

## Installation

1. Download the latest release from the [Releases page](https://github.com/jiminee/survivor-ui-unified/releases).
2. Extract the downloaded archive.
3. Copy the `SurvivorUI` and `SurvivorPlates` folders into your game's `AddOns` directory.
4. Launch the game and enable the addons.

Both addons are independent. Install one or both depending on your preference.

### Configuration

Open the SurvivorUI options using either:

- The **S button** beside the minimap.
- `/sui opt` in the chat.

The options panel provides access to interface modules, appearance, positioning, sizing, and other customization settings.

For nameplate settings, use the Nameplates section.

---

## Commands

The following are some of the main available commands.

| Command | Description |
|---|---|
| `/sui` | Display available commands |
| `/sui opt` | Open the options panel |
| `/sui layout` | Restore the default interface layout |
| `/sui center` | Recenter the action bar and frames |
| `/sui tracker` | Toggle the run tracker |
| `/sui run` | Toggle the run panel |
| `/sui meter` | Toggle the custom damage meter |
| `/sui bosses` | Toggle boss bars |
| `/sui build` | Toggle the build list |
| `/sui loot` | Toggle the loot list |
| `/sui collection` | Open the Jewelry Collection |
| `/sui pace` | Toggle kill pace |
| `/sui damage` | Toggle custom combat text |
| `/sui hover` | Toggle the hover outline |
| `/sui guide` | Open the in-game Guide |
| `/splates none` | Toggle nameplates |
| `/splates scale 1.3` | Change nameplate scaling |

Additional commands and options are available in-game.

---

## Import and Export

SurvivorUI includes a settings Import/Export feature.

You can export supported addon configuration settings into a portable text string and import them into another installation.

This makes it easier to:
- Back up your preferred interface configuration.
- Transfer settings between characters or installations.
- Share configurations with other players.
- Restore a previously exported configuration.

Imported settings are validated before being applied. The import process also checks edition compatibility and requires confirmation before replacing supported settings.

Importing settings does not replace your run history, collections, or other excluded SavedVariables data.

A reload is required after importing settings.

---

## Compatibility

SurvivorUI supports:

- **Azeroth Survivors Original**
- **Azeroth Survivors Reborn**

Some features are shared between editions, while others are edition-specific.

Reborn-specific functionality is separated from Original behavior wherever necessary to maintain compatibility.

Check the latest release notes for version-specific changes and compatibility information.

---

## What's New in v4.0.0

- Expanded Run History with improved tracker, Loot List, Damage Meter, talent-tree, jewelry, death-recap, and Build List presentation.
- Added historical Loot and Damage Meter information to Run History, including Loot collection independent of the live Loot List setting.
- Improved damage-source spell identity and icon handling, including DoT attribution and pet/Beast Cleave icon fixes.
- Added Treasure Goblin minimap pins and world markers, with Reborn 0.8.30 position handling and SurvivorPlates integration.
- Added an auto-skip Jewelry Upgrades minimap button and a right-click Party kick option using the game's native behavior.
- Added Reborn Loot pickup cards and configurable Loot, Trophy, and Achievement notifications, with a scrollable Toasts options page and item-specific Loot presentation.
- Refined Trophy row separation and embedded Run History Build List dividers.
- Improved target debuff icon refresh, minimap and WorldMarks behavior, and Reborn cooldown-floor spell-data integration.
- Updated selected Reborn reference data to game patch 0.8.30.

---

## Credits

**Original SurvivorUI and Survivor Plates**

Originally created by **morderous**.

The original implementation established the foundation for the interface and its core functionality. This work remains credited to its original author.

**Azeroth Survivors Reborn Integration and Continued Development**

Developed and maintained by **jiminee**.

This includes Reborn integration, compatibility work, new features, interface improvements, additional data and API integrations, and continued development of the unified project.

The unified project preserves attribution to the original work while recognizing the subsequent development and contributions.

---

## License

This project is licensed under the **GNU General Public License v3.0 (GPL-3.0)**.

The original addon versions up to v2.6 were released under the MIT License. From v2.7 onward, the project uses GPL-3.0.

See [LICENSE](LICENSE) for the full license text.

Third-party assets and fonts retain their respective original licenses and attributions. See the accompanying license files and credits in the repository.

---

## Support and Contributions

SurvivorUI is free and open source.

If you encounter a bug, have a suggestion, or want to contribute to development, please use the repository's [Issues](https://github.com/jiminee/survivor-ui-unified/issues) page.

Contributions, testing, and feedback from the Azeroth Survivors community are welcome.

Thank you to everyone who has helped test, improve, and support the project!
