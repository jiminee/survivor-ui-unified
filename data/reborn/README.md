# Azeroth Survivors Reborn Data

Reference data used by SurvivorUI for **Azeroth Survivors Reborn**. JSON files are pulled from the official public data API; the generated Lua catalogues are derived from those JSON files for use by the addon.

## Reference snapshot

| Detail | Value |
|---|---|
| Last confirmed game version | 0.8.16 (last confirmed reference; the API manifest does not publish a game-version field) |
| Snapshot date | December 11, 2026 |
| Official API content revision | `b6790479082f1642` |
| API schema | 1 |

The content revision is the `content` value in the official `index.json` manifest. The API manifest does not identify a game release version, so the version above is retained as the last confirmed reference rather than inferred from the content hash.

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
| `caps.json` | 5 | Character stat caps |
| `set_bonuses.json` | 152 | Equipment set bonuses |
| `zones.json` | 62 | Zone order, difficulty factors, and bosses |
| `index.json` | — | API manifest, revision, record counts, byte sizes, and fields |

The API manifest also lists translated `i18n/<locale>.json` files; those are not included in this repository snapshot.

## Generated SurvivorUI Lua files

| Lua file | JSON source | Purpose |
|---|---|---|
| `TalentTreesReborn.lua` | `talents.json` | Static Reborn talent-tree catalogue used by Run History |
| `SpellsDataReborn.lua` | `spells.json` | Reborn spell names and ranges used by the per-class Range Indicator |

### Generation notes

- The talent catalogue groups records by class and tree, preserving stable key, name, icon, zero-based row and column, and maximum rank.
- The spell catalogue preserves the existing selected spell set and its established inclusion/exclusion rules. It is not expanded automatically to every non-zero-range API record.
- The addon loads the generated Lua files; it does not load the JSON files directly.

## Snapshot scope

This repository contains selected official API JSON files and selected SurvivorUI development/reference files. It is not a complete mirror of every file published by the API. The official `index.json` manifest remains authoritative for published file names, counts, sizes, and fields.
