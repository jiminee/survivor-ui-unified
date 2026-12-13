# Azeroth Survivors Reborn Data

Reference data used by SurvivorUI for **Azeroth Survivors Reborn**. JSON files are pulled from the official public data API; selected generated Lua catalogues are derived from those JSON files for use by the addon.

## Reference snapshot

| Detail | Value |
|---|---|
| Game version | 0.8.17 |
| Snapshot date | December 12, 2026 |
| Official API content revision | `7e06f1bb52e5e799` |
| API schema | 1 |

The content revision is the `content` value in the official `index.json` manifest. The manifest does not publish a game-version field; the 0.8.17 version is the game patch associated with this manually confirmed snapshot.

## Official data API

- Data files: https://azreborn.com/data/v1/
- API documentation: https://azreborn.com/guides/data-api

## JSON files

| File | Records | Contents |
|---|---:|---|
| `classes.json` | 12 | Class definitions and class metadata |
| `spells.json` | 242 | Spell IDs, icons, schools, hit values, cooldowns, ranges, and legendary flags |
| `talents.json` | 474 | Talent trees, positions, ranks, values, descriptions, requirements, and exclusivity |
| `jewelry.json` | 44 | Jewelry item definitions |
| `amulets.json` | 22 | Amulet definitions, eligibility, effects, and growth |
| `legends.json` | 238 | Legendary data resolved by spell |
| `caps.json` | 6 | Character stat caps |
| `set_bonuses.json` | 158 | Equipment set bonuses |
| `zones.json` | 62 | Zone order, difficulty factors, and bosses |
| `index.json` | — | API manifest, revision, record counts, byte sizes, and fields |

## Translations

The complete set of translated API files included in this snapshot:

| Locale | Records |
|---|---:|
| `deDE` | 1,540 |
| `frFR` | 1,537 |
| `esES` | 1,550 |
| `ptBR` | 1,550 |
| `ruRU` | 1,663 |
| `itIT` | 1,544 |
| `plPL` | 1,523 |
| `trTR` | 1,523 |
| `jaJP` | 1,665 |
| `zhCN` | 1,665 |
| `koKR` | 1,665 |

These files are the game's API translation tables. They are retained as reference data; the addon does not currently load these JSON files directly. They are separate from SurvivorUI's own localization files and translation handling.

## Generated SurvivorUI Lua files

| Lua file | JSON source | Purpose |
|---|---|---|
| `TalentTreesReborn.lua` | `talents.json` | Static Reborn talent-tree catalogue used by Run History |
| `SpellsDataReborn.lua` | `spells.json` | Reborn spell names and ranges used by the per-class Range Indicator |

### Generation notes

- The talent catalogue groups records by class and tree, preserving stable key, name, icon, zero-based row and column, and maximum rank.
- The spell catalogue preserves the established selected spell set and its inclusion/exclusion rules. It is not expanded automatically to every non-zero-range API record.
- The addon loads the generated Lua files; it does not load the JSON files directly.
- In 0.8.17, `spells.json` and `talents.json` are unchanged, so these generated Lua files do not require regeneration.
- The 0.8.17 update adds the `multi` stat cap and six set-bonus records. The reference JSON is updated, but this does not by itself add runtime addon support for those data.

## Snapshot scope

This repository contains selected official API JSON files, the complete published set of Reborn `i18n` JSON files for this snapshot, and selected SurvivorUI development/reference files. It is not a complete mirror of every file published by the API. The official `index.json` manifest remains authoritative for published file names, counts, sizes, and fields.
