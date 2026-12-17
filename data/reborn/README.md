# Azeroth Survivors Reborn Data

Reference data used by SurvivorUI for **Azeroth Survivors Reborn**. JSON files are pulled from the official public data API; selected generated Lua catalogues are derived from those JSON files for use by the addon.

## Reference snapshot

| Detail | Value |
|---|---|
| Game version | 0.8.23 |
| Snapshot date | December 16, 2026 |
| Official API content revision | `e48abcf2e461e40b` |
| API schema | 1 |

The content revision is the `content` value in the official `index.json` manifest. The manifest does not publish a game-version field; 0.8.23 is the game patch associated with this manually confirmed snapshot.

## Official data API

- Data files: https://azreborn.com/data/v1/
- API documentation: https://azreborn.com/guides/data-api

## JSON files

| File | Records | Contents |
|---|---:|---|
| `classes.json` | 12 | Class definitions and class metadata |
| `spells.json` | 244 | Spell IDs, icons, schools, hit values, cooldowns, ranges, and legendary flags |
| `talents.json` | 474 | Talent trees, positions, ranks, values, descriptions, requirements, and exclusivity |
| `jewelry.json` | 44 | Jewelry item definitions |
| `amulets.json` | 22 | Amulet definitions, eligibility, effects, and growth |
| `legends.json` | 240 | Legendary data resolved by spell |
| `caps.json` | 6 | Character stat caps |
| `set_bonuses.json` | 164 | Equipment set bonuses |
| `zones.json` | 62 | Zone order, difficulty factors, and bosses |
| `index.json` | — | API manifest, revision, record counts, byte sizes, and fields |

## Translations

The complete set of translated API files included in this snapshot:

| Locale | Records |
|---|---:|
| `deDE` | 1,548 |
| `frFR` | 1,545 |
| `esES` | 1,558 |
| `ptBR` | 1,558 |
| `ruRU` | 1,671 |
| `itIT` | 1,552 |
| `plPL` | 1,531 |
| `trTR` | 1,531 |
| `jaJP` | 1,673 |
| `zhCN` | 1,673 |
| `koKR` | 1,673 |

These files are the game's API translation tables. They are retained as reference data; the addon does not currently load these JSON files directly. They are separate from SurvivorUI's own localization files and translation handling.

## Generated SurvivorUI Unified Lua files

| Lua file | JSON source | Purpose |
|---|---|---|
| `TalentTreesReborn.lua` | `talents.json` | Static Reborn talent-tree catalogue used by Run History |
| `SpellsDataReborn.lua` | `spells.json` | Reborn spell names and ranges used by the per-class Range Indicator |

### Generation notes

- The talent catalogue groups records by class and tree, preserving stable key, name, icon, zero-based row and column, and maximum rank.
- The spell catalogue preserves the established selected spell set and its inclusion/exclusion rules. It is not expanded automatically to every non-zero-range API record.
- The addon loads the generated Lua files; it does not load the JSON files directly.
- In 0.8.23, `spells.json` adds Hammer Lightning (Paladin, 28 yd) and Grove Tranquility (Druid, 11.5 yd). Both are included in `SpellsDataReborn.lua`. The corresponding legendary amulet membership is added to `JewelryDataReborn.lua`; its `ClassSpells` total is now 240. `talents.json` is unchanged, so `TalentTreesReborn.lua` does not require regeneration.
- The 0.8.23 snapshot adds six set-bonus records and publishes the `when` and `conditions` fields on set-bonus records. The reference JSON is updated, but this does not by itself add runtime addon support for those data.

## Snapshot scope

This repository contains selected official API JSON files, the complete published set of Reborn `i18n` JSON files for this snapshot, and selected SurvivorUI development/reference files. It is not a complete mirror of every file published by the API. The official `index.json` manifest remains authoritative for published file names, counts, sizes, and fields.
