# Original Azeroth Survivors — Reference Data

This directory contains static reference data maintained for the Original version of Azeroth Survivors.

## Contents

| File | Description | Intended use |
|---|---|---|
| `spells.json` | Original spell-per-class reference catalogue, organized under nine class entries. | Source data for the Original spell-per-class range display and related SurvivorUI features. |

## `spells.json`

The `spells.json` file is a static JSON catalogue. Its top-level object contains:

- `source` — provenance information for the reference data.
- `game_version` — the game version associated with the catalogue.
- `description` — a short description of the dataset.
- `classes` — a dictionary containing nine class entries and their spell references.

The catalogue is used as a local reference by SurvivorUI. It is not a live game snapshot and does not describe the spells currently selected, equipped, or available to a particular player during a run.

## Relationship to the addon

SurvivorUI keeps the Original and Reborn spell catalogues separate:

- `SurvivorUI/SpellsData.lua` supplies the Original addon-side spell-per-class data.
- `SurvivorUI/SpellsDataReborn.lua` supplies the Reborn addon-side spell-per-class data.
- `data/original/spells.json` is the repository's inspectable Original reference dataset.
- Reborn's official reference datasets are maintained separately under `data/reborn/`.

This separation is intentional. Reborn class and spell data must not silently alter the Original spell list or its range presentation.

## Maintenance

When updating this dataset:

1. Preserve the top-level metadata fields and the `classes` dictionary structure unless the consuming code is updated at the same time.
2. Check class coverage and spell entries against the intended Original game version.
3. Verify each spell's displayed name, icon reference, and range against the source used to maintain the catalogue.
4. Keep this JSON reference and `SurvivorUI/SpellsData.lua` consistent when both represent the same catalogue.
5. Test the spell-per-class display in Original after any data or rendering changes.

Do not copy Reborn-only spells into this dataset merely because those classes or spells exist in Reborn. Treat any changes to the data format as a coordinated data-and-code update.

---

**Directory:** `data/original/`
**Dataset:** `spells.json`
**Class entries:** 9
**Last documentation update:** December 3, 2026
