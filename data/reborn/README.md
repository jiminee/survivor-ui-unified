# Azeroth Survivors Reborn Data

Selected reference data used by SurvivorUI for **Azeroth Survivors Reborn**. The JSON files are maintained as inspectable source/reference data; the addon loads selected generated Lua catalogues rather than loading these JSON files directly.

## Reference snapshot

| Detail | Value |
|---|---|
| Associated game patch | 0.8.25 |
| Snapshot date | December 20, 2026 |
| Official API content revision | `1a61c6a1c1348744` |
| API schema | 1 |

The game patch association follows the current authoritative Reborn game reference archive. The official API `index.json` manifest publishes the content revision and schema, but does not itself contain a game-version field.

## Official data API

- Data files: https://azreborn.com/data/v1/
- API documentation: https://azreborn.com/guides/data-api

## Selected JSON files

| File | Records | Contents |
|---|---:|---|
| `classes.json` | 12 | Class definitions, class metadata, and class modifiers |
| `spells.json` | 244 | Spell IDs, icons, schools, hit values, cooldowns, ranges, and legendary flags |
| `talents.json` | 474 | Talent trees, positions, ranks, values, descriptions, requirements, and exclusivity |
| `jewelry.json` | 44 | Jewelry item definitions |
| `amulets.json` | 22 | Amulet definitions, eligibility, effects, and growth |
| `legends.json` | 240 | Legendary data resolved by spell |
| `caps.json` | 6 | Character stat caps |
| `set_bonuses.json` | 170 | Equipment set bonuses and associated metadata |
| `zones.json` | 62 | Zone order, difficulty factors, and bosses |
| `index.json` | — | Official API manifest, content revision, record counts, byte sizes, and fields |

The repository contains these selected reference files only. The upstream manifest may list additional API resources that are not stored in this directory; those resources are not required by SurvivorUI and are intentionally excluded from this repository.

## Generated SurvivorUI Unified Lua files

| Lua file | JSON source | Purpose |
|---|---|---|
| `TalentTreesReborn.lua` | `talents.json` | Static Reborn talent-tree catalogue used by Run History |
| `SpellsDataReborn.lua` | `spells.json` | Reborn spell names and ranges used by the per-class Range Indicator |
| `JewelryDataReborn.lua` | `jewelry.json`, `amulets.json`, `legends.json`, `spells.json`, and `classes.json` | Reborn jewelry collection catalogue and spell-specific legendary amulet membership |

### Generation and runtime notes

- The talent catalogue groups records by class and tree, preserving the fields needed by Run History, including stable keys, names, icons, positions, and maximum ranks.
- The spell catalogue preserves the established selected spell set and its inclusion/exclusion rules. It is not expanded automatically to every non-zero-range API record.
- The jewelry catalogue keeps Reborn collection data separate from Original. Spell-specific legendary amulet membership is derived from `legends.json`; the broader `legendary` flag in `spells.json` is not treated as an equivalent list.
- The addon loads the generated Lua files; it does not load these JSON files directly.
- This snapshot changes class damage-taken modifiers, a spell hit value, a talent value/description, and the effect metadata for the Blur legendary. None of those changed fields alter the selected fields emitted by the existing generated Lua catalogues, so `SpellsDataReborn.lua`, `TalentTreesReborn.lua`, and `JewelryDataReborn.lua` do not require regeneration for this update.
- `set_bonuses.json` adds four records (`monk_mop_4`, `monk_mop_8`, `rogue_mop_4`, and `rogue_mop_8`) and revises five existing records. Set-bonus data remains reference data: SurvivorUI does not currently load it directly or provide a generated runtime set-bonus catalogue. Updating this JSON does not add runtime set-bonus support.
- `SurvivorUI.toc` does not require a change for this data update.

## Changes from the previous snapshot

| File | Record-level changes |
|---|---|
| `classes.json` | Updated `taken_pct` for Rogue, Death Knight, and Demon Hunter |
| `spells.json` | Updated `sigil_of_flame.hit` from 55 to 385 |
| `talents.json` | Updated `bm_ironskin.value` and its description |
| `legends.json` | Updated the `legendary:blur` template, form, and effects |
| `set_bonuses.json` | Added four Monk/Rogue records; revised two Hunter, two Mage, and one Shaman record |
| `index.json` | Updated API content revision, record counts, and file metadata |

All other selected Reborn JSON catalogues are unchanged from the previous snapshot. The Original reference dataset under `data/original/` is also unchanged.
