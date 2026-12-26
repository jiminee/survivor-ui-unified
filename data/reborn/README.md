# Azeroth Survivors Reborn Data

Selected official reference data used by SurvivorUI for **Azeroth Survivors Reborn**. The JSON files are maintained as inspectable source/reference data; the addon loads selected generated Lua catalogues rather than loading these JSON files directly.

## Reference snapshot

| Detail | Value |
|---|---|
| Associated game patch | 0.8.29 |
| Snapshot date | December 26, 2026 |
| Official API content revision | `1a7e6aa6c2730972` |
| API schema | 1 |

The game-patch association follows the authoritative Reborn game archive for 0.8.29. The official API `index.json` manifest publishes the content revision and schema, but does not itself contain a game-version field.

## Official data API

- Data files: https://azreborn.com/data/v1/
- API documentation: https://azreborn.com/guides/data-api

## Selected JSON files

| File | Records | Contents |
|---|---:|---|
| `classes.json` | 12 | Class definitions, class metadata, and class modifiers |
| `spells.json` | 249 | Spell IDs, icons, schools, hit values, cooldowns, ranges, and legendary flags |
| `talents.json` | 474 | Talent trees, positions, ranks, values, descriptions, requirements, and exclusivity |
| `jewelry.json` | 44 | Jewelry item definitions |
| `amulets.json` | 22 | Amulet definitions, eligibility, effects, and growth |
| `legends.json` | 243 | Legendary data resolved by spell |
| `caps.json` | 6 | Character stat caps |
| `set_bonuses.json` | 170 | Equipment set bonuses and associated metadata |
| `zones.json` | 62 | Zone order, difficulty factors, and bosses |
| `index.json` | — | Official API manifest, content revision, record counts, byte sizes, and fields |

The repository contains these selected reference files only. The upstream manifest also publishes `i18n/<locale>.json` resources; those translation files are intentionally not stored in this repository snapshot. The Original reference dataset under `data/original/` is unchanged.

## Generated SurvivorUI Unified Lua files

| Lua file | JSON source | v3.3.0 status | Purpose |
|---|---|---|---|
| `TalentTreesReborn.lua` | `talents.json` | Updated | Static Reborn talent-tree catalogue used by Run History |
| `SpellsDataReborn.lua` | `spells.json` | Unchanged | Reborn spell names and ranges used by the per-class Range Indicator |
| `JewelryDataReborn.lua` | `jewelry.json`, `amulets.json`, `legends.json`, `spells.json`, and `classes.json` | Updated | Reborn Jewelry Collection catalogue and spell-specific legendary amulet membership |

### Generation and runtime notes

- The talent catalogue groups records by class and tree, preserving the fields needed by Run History, including stable keys, names, icons, positions, and maximum ranks.
- The spell catalogue preserves the established selected spell set and its inclusion/exclusion rules. It is not expanded automatically to every non-zero-range API record.
- The jewelry catalogue keeps Reborn collection data separate from Original. Spell-specific legendary amulet membership is derived from `legends.json`; the broader `legendary` flag in `spells.json` is not treated as an equivalent list.
- The addon loads the generated Lua files; it does not load these JSON files directly.
- The v3.3.0 snapshot updates `classes.json`, `legends.json`, `set_bonuses.json`, `spells.json`, and `talents.json`, together with the API manifest. Spell and legendary record totals are now 249 and 243 respectively. The generated talent and jewelry catalogues were refreshed; the established selected spell catalogue did not require regeneration.
- `set_bonuses.json` remains reference data: SurvivorUI does not currently load it directly or provide a generated runtime set-bonus catalogue. Updating this JSON does not add runtime set-bonus support.
- `SurvivorUI.toc` includes the generated Lua catalogues in the addon's load order.

## Changes from the previous snapshot

| File | v3.3.0 update |
|---|---|
| `classes.json` | Updated class reference records |
| `spells.json` | Updated spell catalogue; 249 records |
| `talents.json` | Updated talent reference records; 474 records |
| `legends.json` | Updated spell-specific legendary catalogue; 243 records |
| `set_bonuses.json` | Updated set-bonus reference records; 170 records |
| `index.json` | Updated API content revision, record counts, and file metadata |

`jewelry.json`, `amulets.json`, `caps.json`, and `zones.json` are unchanged from the previous selected snapshot. The Original reference dataset is also unchanged.
