# Azeroth Survivors Reborn — Reference Data

This directory contains official JSON reference data published by **Azeroth Survivors Reborn**.

The files describe the game's classes, spells, talents, equipment, legendary effects, stat caps, set bonuses, and zones. They serve as reference data for SurvivorUI development, enhanced tooltips, stat calculations, equipment information, and other addon features.

These files describe game content and mechanics. They do not contain a particular player's inventory, equipped items, talent selections, or current run state.

## Data source

**Official data directory:**  
https://azreborn.com/data/v1/

**Official documentation:**  
https://azreborn.com/guides/data-api

**Data index:**  
https://azreborn.com/data/v1/index.json

The official index describes the available data files, record counts, file sizes, fields, and content revision. Its revision value can be used to detect when the published data has changed.

## Repository contents

This directory contains the following 10 official JSON files:

| File | Description | Intended use |
|---|---|---|
| `index.json` | Index of published data files, including record counts, sizes, fields, and content revision. | Discover available data and detect updates. |
| `classes.json` | Class identifiers, names, colors, playable races, starting health and damage modifiers, and spell lists. | Class identification and class-specific features. |
| `spells.json` | Spell definitions across all classes, including spell IDs, icons, school masks, base damage, cooldowns, and range. | Spell identification and enhanced ability tooltips. |
| `talents.json` | Talent definitions for every class, including talent trees, ranks, descriptions, values, prerequisites, and exclusive groups. | Talent descriptions, rank limits, and talent-based calculations. |
| `jewelry.json` | Ring and trinket definitions and their effects. | Equipment descriptions and jewelry-related effects. |
| `amulets.json` | Amulet definitions, rarity, class availability, rank-one effect values, and growth information. | Amulet descriptions and rank-dependent effect calculations. |
| `legends.json` | Legendary amulet definitions associated with individual spells, including their effects and growth information. | Spell-specific legendary effects and enhanced tooltips. |
| `caps.json` | Hero stat limits, including cooldown reduction, critical strike chance, damage reduction, echo, and haste, along with talents that can raise those limits. | Stat-cap calculations and accurate stat displays. |
| `set_bonuses.json` | Equipment set bonuses, including class restrictions, set tier, required piece count, and bonus descriptions. | Set-bonus identification and equipment-related effects. |
| `zones.json` | Zone definitions in menu order, including difficulty factors and associated bosses. | Zone identification and run-tracking features. |

## How these files are used

Together, these files provide a shared reference for SurvivorUI and other community tools.

Examples include:

- Identifying a spell by its internal key or game spell ID.
- Displaying official spell and talent descriptions.
- Determining the maximum rank of a talent.
- Identifying talent prerequisites and mutually exclusive choices.
- Looking up jewelry and amulet effects.
- Calculating amulet values at higher ranks.
- Identifying legendary effects associated with specific spells.
- Checking stat caps and talents that increase those caps.
- Identifying equipment set bonuses and their requirements.
- Associating zones with their difficulty factors and bosses.

### Base values versus live values

Published reference data is not necessarily the final value displayed or experienced during a run.

For example, spell damage, cooldowns, and range are published as base values. The game can modify them through hero level, upgrade cards, jewelry, talents, and character stats.

Similarly, talent descriptions may contain placeholders such as `{v}`. These represent values that must be interpreted using the talent's published value and the ranks invested.

Tools that need accurate live values should use the appropriate runtime data or apply the game's documented modifier rules rather than treating JSON values as final combat values.

### Amulet rank scaling

The amulet files include rank-one effect values and growth information.

Amulet effects can change as their rank increases. The official documentation describes the scaling rules, including special cases for certain legendary amulets.

Do not assume every effect scales in the same way. Refer to the official documentation when implementing rank-dependent calculations.

### Equipment and set bonuses

The jewelry, amulet, legendary, and set-bonus files describe available equipment and its published effects.

These definitions can be used to identify equipment effects and explain their intended behavior. They do not establish which items a player currently owns or has equipped.

For live equipment calculations, combine these definitions with the game's runtime equipment and stat information.

## How to acquire or update the files

All 10 files can be obtained directly from the official public data directory:

https://azreborn.com/data/v1/

To obtain a file:

1. Open the official data directory.
2. Open the desired JSON file.
3. Save the response using the exact filename.
4. Place the file in this repository's `data/reborn/` directory.

Direct file URLs:

- [index.json](https://azreborn.com/data/v1/index.json)
- [classes.json](https://azreborn.com/data/v1/classes.json)
- [spells.json](https://azreborn.com/data/v1/spells.json)
- [talents.json](https://azreborn.com/data/v1/talents.json)
- [jewelry.json](https://azreborn.com/data/v1/jewelry.json)
- [amulets.json](https://azreborn.com/data/v1/amulets.json)
- [legends.json](https://azreborn.com/data/v1/legends.json)
- [caps.json](https://azreborn.com/data/v1/caps.json)
- [set_bonuses.json](https://azreborn.com/data/v1/set_bonuses.json)
- [zones.json](https://azreborn.com/data/v1/zones.json)

The files are public reference data. They do not need to be unlocked or acquired through gameplay.

## Updating and maintenance

These files should be treated as snapshots of the official published data, not permanent definitions.

When the game receives updates, the official JSON files may change to reflect new content or balance changes.

Recommended update procedure:

1. Check the official `index.json`.
2. Compare its content revision with the revision used for the current local data.
3. If the revision has changed, retrieve the updated JSON files.
4. Review changes to existing records and any newly added records.
5. Update this directory while preserving the official filenames.
6. Record the update date and source revision in the repository history.

The official API documents that the `index.json` content revision changes when any published file changes. Published files are cached for approximately one hour.

Within the official `v1` schema, new fields and files may be added. Breaking schema changes are handled through a new version rather than silently removing or renaming existing fields.

## Data interpretation notes

- Names and descriptions are published in English.
- The official API provides separate localization files for supported languages.
- Class references in other files use the class `key` from `classes.json`.
- Spell references use the spell `key` from `spells.json`.
- A `null` value represents a field that does not apply.
- Spell school values use the 3.3.5a school mask.
- Icons are published as icon filenames and can be resolved through the WoW icon CDN.
- Legendary amulets are associated with spells; they are not interchangeable with the regular amulet entries.
- The official data describes available game content, not a particular player's inventory, equipment, talent selections, or current run.

For detailed interpretation rules, consult the official Data Files documentation before implementing calculations.

## Repository contents and upload history

**Repository location:** `data/reborn/`

All 10 JSON reference files in this directory are treated as having been uploaded together on **November 18, 2026**.

| File | Upload date |
|---|---|
| `index.json` | November 18, 2026 |
| `classes.json` | November 18, 2026 |
| `spells.json` | November 18, 2026 |
| `talents.json` | November 18, 2026 |
| `jewelry.json` | November 18, 2026 |
| `amulets.json` | November 18, 2026 |
| `legends.json` | November 18, 2026 |
| `caps.json` | November 18, 2026 |
| `set_bonuses.json` | November 18, 2026 |
| `zones.json` | November 18, 2026 |

**Upload date:** November 18, 2026  
**Source:** Official Azeroth Survivors Reborn Data API  
**Source URL:** https://azreborn.com/data/v1/

The upload date refers to this repository's recorded data snapshot, not necessarily the original publication date of each file by the game developers.

## Intended use in SurvivorUI

This data directory provides the official reference information needed to develop more accurate SurvivorUI features.

Potential applications include:

- Enhanced spell and talent tooltips.
- Accurate talent rank and prerequisite information.
- Spell damage and cooldown reference values.
- Equipment and jewelry descriptions.
- Legendary amulet effect descriptions.
- Set-bonus information.
- Stat-cap awareness.
- Zone and boss identification.
- Cross-referencing official definitions with live runtime values.

Whenever possible, official definitions should be cross-referenced with live game data to account for upgrades, talents, equipment, and other dynamic modifiers.

---

**Primary reference:** https://azreborn.com/guides/data-api  
**Data source:** https://azreborn.com/data/v1/  
**Repository:** https://github.com/jiminee/survivor-ui-unified
