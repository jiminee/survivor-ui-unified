# Azeroth Survivors Reborn Data

Reference data used by SurvivorUI for **Azeroth Survivors Reborn**. JSON files are pulled from the official public data API; selected generated Lua catalogues are derived from those JSON files for use by the addon.

## Reference snapshot

| Detail | Value |
|---|---|
| Game version | 0.8.24 |
| Snapshot date | December 18, 2026 |
| Official API content revision | `4df2cd41ac14a2c2` |
| API schema | 1 |

The content revision is the `content` value in the official `index.json` manifest. The manifest does not publish a game-version field; 0.8.24 is the game patch associated with this manually confirmed snapshot.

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
| `set_bonuses.json` | 166 | Equipment set bonuses and their associated metadata |
| `zones.json` | 62 | Zone order, difficulty factors, and bosses |
| `index.json` | — | API manifest, revision, record counts, byte sizes, and fields |

## Generated SurvivorUI Unified Lua files

| Lua file | JSON source | Purpose |
|---|---|---|
| `TalentTreesReborn.lua` | `talents.json` | Static Reborn talent-tree catalogue used by Run History |
| `SpellsDataReborn.lua` | `spells.json` | Reborn spell names and ranges used by the per-class Range Indicator |
| `JewelryDataReborn.lua` | `jewelry.json`, `amulets.json`, `legends.json`, `spells.json`, `classes.json` | Reborn jewelry collection catalogue and spell-specific legendary amulet membership |

### Generation notes

- The talent catalogue groups records by class and tree, preserving stable key, name, icon, zero-based row and column, and maximum rank.
- The spell catalogue preserves the established selected spell set and its inclusion/exclusion rules. It is not expanded automatically to every non-zero-range API record.
- The jewelry catalogue keeps Reborn collection data separate from Original. Spell-specific legendary amulet membership is derived from `legends.json`; the broader `legendary` flag in `spells.json` is not treated as an equivalent list.
- The addon loads the generated Lua files; it does not load the JSON files directly.
- In the 0.8.23 snapshot, `spells.json` added Hammer Lightning (Paladin, 28 yd) and Grove Tranquility (Druid, 11.5 yd). Both were included in `SpellsDataReborn.lua`, and the corresponding legendary amulet membership was added to `JewelryDataReborn.lua`. Those source files are unchanged in this 0.8.24 snapshot, so these generated Lua catalogues do not require regeneration for this update.
- The 0.8.24 snapshot adds two Shaman Mists of Pandaria set-bonus records: `shaman_mop_4` and `shaman_mop_8`. It also publishes three additional fields on set-bonus records: `card_pool`, `copies`, and `growth`. The set-bonus JSON remains reference data; SurvivorUI does not currently load it directly or provide a generated runtime set-bonus catalogue. Updating this JSON does not by itself add runtime set-bonus support.
- The official API manifest lists eleven locale translation JSON resources under `i18n/`; those files are not part of this repository's selected reference-data snapshot and are not required by the addon.
- `classes.json`, `spells.json`, `talents.json`, `jewelry.json`, `amulets.json`, `legends.json`, `caps.json`, and `zones.json` are unchanged from the previous snapshot. The set-bonus catalogue and API manifest are updated.

## Snapshot scope

This repository contains the selected official API JSON files used as SurvivorUI reference data. The upstream `index.json` manifest also lists the API's published `i18n` translation resources, but those translation JSON files are intentionally not included in this repository snapshot because SurvivorUI does not load them. The manifest is retained as the official API reference for published file names, counts, sizes, and fields; its file list must not be interpreted as an inventory of files stored in this repository.