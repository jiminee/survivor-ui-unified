# Azeroth Survivors Reborn Data

Selected official reference data used by SurvivorUI for **Azeroth Survivors Reborn**. These JSON files are maintained as inspectable source/reference data; the addon loads selected generated Lua catalogues rather than loading the JSON files directly.

## Reference snapshot

| Detail | Value |
|---|---|
| Associated game patch | 0.8.30 |
| Snapshot date | December 28, 2026 |
| Official API content revision | `7186fccba35c4151` |
| API schema | 1 |

The game-patch association follows the authoritative Reborn game archive for 0.8.30. The official API `index.json` manifest publishes the content revision and schema, but does not itself contain a game-version field.

## Official data API

- Data files: https://azreborn.com/data/v1/
- API documentation: https://azreborn.com/guides/data-api

## Selected JSON files

| File | Records | Contents |
|---|---:|---|
| `classes.json` | 12 | Class definitions, metadata, and class modifiers |
| `spells.json` | 249 | Spell IDs, icons, schools, hit values, cooldowns, ranges, and legendary flags |
| `talents.json` | 474 | Talent trees, positions, ranks, values, descriptions, requirements, and exclusivity |
| `jewelry.json` | 44 | Jewelry item definitions |
| `amulets.json` | 22 | Amulet definitions, eligibility, effects, and growth |
| `legends.json` | 243 | Legendary data resolved by spell |
| `caps.json` | 6 | Character stat caps |
| `set_bonuses.json` | 170 | Equipment set bonuses and associated metadata |
| `zones.json` | 62 | Zone order, difficulty factors, and bosses |
| `index.json` | — | Official API manifest, content revision, record counts, byte sizes, and fields |

The repository retains these selected reference files only. The upstream manifest also publishes `i18n/<locale>.json` resources; those translation files are intentionally excluded because SurvivorUI does not use them. The Original reference dataset under `data/original/` is unchanged.

## Generated SurvivorUI Unified Lua files

| Lua file | JSON source | 0.8.30 update | Purpose |
|---|---|---|---|
| `TalentTreesReborn.lua` | `talents.json` | Unchanged | Static Reborn talent-tree catalogue used by Run History |
| `SpellsDataReborn.lua` | `spells.json` | Unchanged | Reborn spell names and ranges used by the per-class Range Indicator |
| `JewelryDataReborn.lua` | `jewelry.json`, `amulets.json`, `legends.json`, `spells.json`, and `classes.json` | Unchanged | Reborn Jewelry Collection catalogue and spell-specific legendary amulet membership |

### Generation and runtime notes

- `TalentTreesReborn.lua` contains the tree presentation fields used by Run History: stable keys, names, icons, positions, and maximum ranks. The three changed talent records affect descriptive text or numeric values only; none of the fields represented in this Lua catalogue changed.
- `SpellsDataReborn.lua` preserves the established selected spell set and its inclusion/exclusion rules. The only changed spell field is Consecration's `hit` value (48→44); its range and all selected spell entries remain unchanged.
- `JewelryDataReborn.lua` is sourced from the jewelry, amulet, legendary, spell, and class catalogues. None of those source files changed in this snapshot, so the generated jewelry catalogue remains unchanged.
- The addon loads the generated Lua files; it does not load these JSON files directly.
- `set_bonuses.json` and `zones.json` remain reference data. SurvivorUI does not currently load either JSON file directly or provide generated runtime catalogues for them.
- `SurvivorUI.toc` requires no change for this data update.

## Changes from the previous snapshot

| File | 0.8.30 update |
|---|---|
| `index.json` | Updated API content revision, byte sizes, field metadata, and manifest metadata. Record counts are unchanged. |
| `spells.json` | Consecration's `hit` value changed from 48 to 44. No spells were added or removed. |
| `talents.json` | Sanctified Light's text now clarifies that Divine Storm's healing does not strike; Improved Consecration's value changed from 0.0025 to 0.0023; Shadow Weaving's value changed from 0.0015 to 0.0025. No talents were added or removed. |
| `set_bonuses.json` | All 170 records now include a `jumps` field. Every value is an empty array; no set-bonus record content otherwise changed. |
| `zones.json` | Twelve zone records updated. Eleven changed their health, late, and gold factors; Siege of Orgrimmar also changed its final boss health from 2,000 to 3,968. |
| `classes.json`, `jewelry.json`, `amulets.json`, `legends.json`, `caps.json` | Unchanged. |

No generated Lua catalogue, addon load-order entry, Original data, or runtime module needs to change for this snapshot.
