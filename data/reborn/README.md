# Azeroth Survivors Reborn Data

This directory contains the Reborn game data used by SurvivorUI.

The JSON files are sourced from the official Azeroth Survivors Reborn data API. They provide structured information about classes, spells, talents, equipment, legendary effects, set bonuses, zones, and other game data.

## Data Snapshot

| Detail | Value |
|---|---|
| **Last updated** | November 28, 2026 |
| **Game version** | 0.8.3 |
| **Official content revision** | `969baea2970bcf57` |
| **Primary data files** | 9, plus `index.json` |
| **Localization files** | 11 |

The game version indicates the version this data update is intended to correspond to. The content revision identifies the official API snapshot used. The date above describes the data snapshot, not the date this README was last edited.

## Directory Structure

```text
data/reborn/
├── README.md
├── index.json
├── classes.json
├── spells.json
├── talents.json
├── jewelry.json
├── amulets.json
├── legends.json
├── caps.json
├── set_bonuses.json
├── zones.json
└── i18n/
    ├── deDE.json
    ├── esES.json
    ├── frFR.json
    ├── itIT.json
    ├── jaJP.json
    ├── koKR.json
    ├── plPL.json
    ├── ptBR.json
    ├── ruRU.json
    ├── trTR.json
    └── zhCN.json
```

The `i18n/` directory contains the official localization data currently published by the API.

## Data Files

| File | Contents |
|---|---|
| `index.json` | Data manifest and content revision information |
| `classes.json` | Class definitions and related information |
| `spells.json` | Spell and ability definitions |
| `talents.json` | Talent definitions and talent tree information |
| `jewelry.json` | Jewelry item definitions |
| `amulets.json` | Amulet item definitions |
| `legends.json` | Legendary item definitions |
| `caps.json` | Game caps and related limits |
| `set_bonuses.json` | Equipment set bonuses |
| `zones.json` | Zone definitions and associated data |

## Localization

The `i18n/` directory contains the official localized data files currently included in this repository:

| File | Language |
|---|---|
| `deDE.json` | German |
| `esES.json` | Spanish |
| `frFR.json` | French |
| `itIT.json` | Italian |
| `jaJP.json` | Japanese |
| `koKR.json` | Korean |
| `plPL.json` | Polish |
| `ptBR.json` | Brazilian Portuguese |
| `ruRU.json` | Russian |
| `trTR.json` | Turkish |
| `zhCN.json` | Simplified Chinese |

These files are published separately from the primary data files. Add newly published localization files when updating the snapshot, while preserving the API's language-code filenames.

## Official Data API

The official data API is available at:

https://azreborn.com/data/v1/

The API documentation is available at:

https://azreborn.com/guides/data-api

The content reference documentation is available at:

https://azreborn.com/guides/content-reference

The `index.json` file provides information about the published data, including a content revision identifier.

### Content Revision

The content revision changes when published data changes.

Comparing the local `index.json` revision against the official revision is a convenient way to determine whether the local data snapshot may be outdated.

A changed revision does not necessarily mean every individual data file has changed. Individual files should still be compared before replacing local copies.

## Updating the Data

The following procedure can be used to update the local data snapshot.

1. Download the official JSON files from the Reborn data API.
2. Keep the original directory structure, including the `i18n/` directory.
3. Compare the downloaded files against the existing local files.
4. Review changes before replacing the local copies.
5. Copy updated JSON contents into the corresponding files in this directory.
6. Add newly published localization files when appropriate.
7. Update the Data Snapshot section above with the new data date, game version, and official content revision.
8. Review the resulting Git diff to verify the changes.

When updating files manually in VS Code, the contents of each downloaded JSON file can be copied directly into its matching local file.

Keep a backup or use Git to preserve the previous data snapshot before replacing files.

### Important: Game Version Compatibility

The official API may publish data ahead of the currently available game version.

New items, abilities, zones, or other definitions may therefore appear in the API before they are obtainable in-game.

A newer API revision should not automatically be interpreted as data corresponding exactly to the currently installed game version.

Review significant changes before incorporating them into a release intended for a particular game version.

## JSON Data and Lua Files

The JSON files are the source data published by the official API.

Some SurvivorUI Lua files may be generated from specific JSON files. For example:

- `SurvivorUI/TalentTreesReborn.lua` is generated from `talents.json`.

Not every JSON file necessarily has a corresponding generated Lua file. Do not assume that every API data file is consumed directly by the addon.

Do not create or update Lua files simply because a JSON file has changed. First verify that the Lua file exists, that it is generated from that source, and that the changed fields are represented in its output.

For generated Lua files, preserve the expected structure and formatting used by SurvivorUI.

---

*This README describes the organization and maintenance of the Reborn data files included with SurvivorUI.*
