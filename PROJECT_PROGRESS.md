# SurvivorUI Unified — Project Progress & Roadmap

**Document created:** November 20, 2026  
**Project status as of:** November 20, 2026  
**Repository:** https://github.com/jiminee/survivor-ui-unified

---

## 1. Project Overview

**SurvivorUI Unified** is a unified version of the SurvivorUI addon designed to support both:

- Original Azeroth Survivors
- Azeroth Survivors Reborn

The primary objective is to maintain one shared addon codebase rather than separate versions for each game.

Differences between the two games should be handled through compatibility logic and adapters wherever practical, while preserving the existing functionality and appearance of SurvivorUI.

## 2. Development Principles

The following principles guide development:

- Keep the original upstream repository and branch untouched.
- Make changes locally. GitHub repositories are references and destinations for the user's own commits, not something to modify directly.
- Prefer complete downloadable file updates when code changes are needed.
- Include explanatory comments throughout updated code files, even for relatively straightforward logic.
- Avoid overwriting game-owned globals.
- Account for game data tables that may be replaced at runtime.
- Test changes in both Original and Reborn instead of assuming compatibility.
- Make Git commits at meaningful development milestones.
- Preserve working functionality while addressing compatibility issues.

---

# 3. Completed Milestones

## Milestone 1 — Unified Project Foundation

Established the unified project using the existing SurvivorUI foundation.

Initial work included:

- Creating the unified repository.
- Establishing the direction of supporting both game variants in one addon.
- Beginning the compatibility layer and identifying differences between Original and Reborn.
- Retaining the addon interface declaration at `## Interface: 11200` during the compatibility work.

### Initial Reborn data

The following official Reborn data files were added:

- `data/reborn/index.json`
- `data/reborn/classes.json`
- `data/reborn/spells.json`
- `data/reborn/talents.json`

**Git commit:** `8bc2f8f` — Add official Reborn data files

## Milestone 2 — Reborn Data Expansion

Seven additional Reborn data files were added:

- `data/reborn/README.md`
- `data/reborn/amulets.json`
- `data/reborn/caps.json`
- `data/reborn/jewelry.json`
- `data/reborn/legends.json`
- `data/reborn/set_bonuses.json`
- `data/reborn/zones.json`

These files were initially uploaded through GitHub and subsequently integrated into the local development history.

**Git commit:** `c12332b` — Add files via upload

## Milestone 3 — Reborn Compatibility and UI Improvements

A major development checkpoint covering 15 modified addon files.

**Git commit:** `d2992d8` — Integrate Reborn compatibility and UI improvements

Files included:

| File | Work area |
|---|---|
| `AbilityTooltip.lua` | Reborn Ability Tooltip |
| `Banners.lua` | Banner compatibility and integration |
| `BossBars.lua` | Compatibility and UI improvements |
| `BuildList.lua` | Jewelry panel and tooltip fixes |
| `Chat.lua` | Chat panel UI |
| `Dial.lua` | Compatibility improvements |
| `DotCounter.lua` | Compatibility improvements |
| `Guardians.lua` | Compatibility improvements |
| `LootLog.lua` | Loot Log panel |
| `Marks.lua` | Compatibility improvements |
| `Options.lua` | Options integration and UI improvements |
| `Party.lua` | Compatibility improvements |
| `SurvivorUI.lua` | Core initialization and hiding base-game micro buttons |
| `Tracker.lua` | Reborn Run Tracker adaptation |
| `WorldMarks.lua` | Compatibility improvements |

The local milestone was merged with the remote Reborn data expansion to preserve both histories.

**Verification note:** Confirm that the merge commit and subsequent push are present on GitHub before considering this milestone fully published.

---

# 4. Feature Development History

This section records feature-specific work discussed or implemented during SurvivorUI development. Some items originated in the earlier SurvivorUI work and should be checked against the current unified source before being considered fully integrated.

## 4.1 Banners

The Banners module received several improvements:

- Guardian arrival notifications.
- Guardian death notifications.
- Cache notification handling.
- Suppression of duplicate native cache error notifications.
- A separate Banners options page.
- Single and Stack layout options.
- Configurable banner duration.
- Configurable text size.
- Font selection and global font support.
- Live preview.
- Category-specific controls.
- Localization support.

Additional UI details:

- The former Center layout was renamed Single.
- The text-size slider was replaced with a stepper to improve live preview updates.
- The font dropdown should reflect the selected global font when global font use is enabled.
- The explicit Default: Fritz Quadrata option must remain distinct from the global font.
- Chinese and Japanese font fallback behavior must account for the game's Noto Sans SC substitution.

Temporary debugging code and debug chat messages were also targeted for removal.

## 4.2 Build List

Improvements included:

- Fixing the Jewelry panel.
- Improving racial and passive ability rows.
- Correcting tooltip visibility and opacity.
- Adjusting tooltip layering so tooltips appear above other UI panels during card selection.
- Investigating missing passive ability icons.

The original game did not appear to expose a straightforward spell icon for every passive. A fallback icon strategy was therefore considered.

The original SurvivorUI fallback icon, `SurvivorIcon`, was identified as the preferred fallback for passives in the original game's Build List panel.

**Remaining:** Verify the final implementation in both game variants, including Reborn's ability data and icon handling.

## 4.3 Loot Log

The Loot Log panel received compatibility and UI work as part of the unified development milestone.

**Remaining:** Test its behavior in both Original and Reborn.

## 4.4 Run Tracker

The Run Tracker was adapted for Reborn.

Additional refinements identified:

- Align the Next Boss line between Original Endless and Reborn Endless.
- Reduce the gap between the Next Boss line and the tracker.
- Reduce the gap between the line and the bar.
- Match bar thickness across both game variants.
- Keep the Next Boss row visible while a boss is alive.
- Consider displaying `00:00` during the boss encounter, then restarting the countdown after the boss dies.

These final layout and behavior details should be verified in-game.

## 4.5 Ability Tooltip

Reborn Ability Tooltip work was included in the compatibility milestone.

**Remaining:** Complete testing of Reborn ability information, tooltip content, icons, and fallback behavior.

## 4.6 Chat Panel

Chat panel UI work was included in the compatibility milestone.

**Remaining:** Verify layout, interaction, and compatibility in both game variants.

## 4.7 Minimap and Clocks

Initial minimap investigation established that:

- `AZS_SetHudShown` corresponds to the top element identified in the original screenshot.
- SurvivorUI already hides that element correctly.
- Another clock is visible and may belong to the base game.

**Remaining:** Identify the second clock and determine whether it belongs to the base game or another addon component before changing its visibility or position.

---

# 5. Compatibility Investigation

The following technical areas were identified as important to the unified architecture.

## 5.1 Game Detection and API Differences

- Verify game-version detection.
- Identify API differences between Original and Reborn.
- Avoid unnecessary rewrites where Reborn already provides legacy compatibility shims.
- Verify that compatibility helpers behave correctly in both environments.

## 5.2 Game-Owned Globals and Data Tables

Important findings:

- Do not overwrite game-owned globals such as `AZS_UNITS`.
- `AZS_UNITS` may be replaced as a table, so relying only on an update event can leave stale references.
- `AZS_PARTY` snapshots should be copied rather than assuming the original table remains stable.
- Verify extended meter APIs and runtime table replacement behavior.

## 5.3 Events and Initialization

Verify:

- Event registration and delivery in both games.
- Compatibility of addon-message handling, including `CHAT_MSG_ADDON` and `AZS.On` pathways.
- Correct module initialization and load order.
- Core initialization in `SurvivorUI.lua`.

## 5.4 Localization

Check the existing localization structure where applicable:

- `Locale.lua`
- `LocaleData.lua`
- `Locale_ru.lua`
- `Locale_zh.lua`
- `Locale_zh_Options.lua`

New strings should follow the existing localization conventions rather than introducing a separate system.

---

# 6. Current Roadmap

The following checklist tracks remaining and planned work.

## A. Compatibility and Data Layer

- [ ] Finish auditing game detection.
- [ ] Verify API differences between Original and Reborn.
- [ ] Verify event registration and event delivery.
- [ ] Verify addon-message handling.
- [ ] Verify `AZS_UNITS` table replacement handling.
- [ ] Verify `AZS_PARTY` snapshot handling.
- [ ] Verify extended meter APIs.
- [ ] Confirm Reborn data files load correctly.
- [ ] Confirm game-owned globals are not overwritten.

## B. Core UI and Initialization

- [ ] Review `SurvivorUI.lua` initialization.
- [ ] Verify module load order.
- [ ] Check all modules for Lua errors.
- [ ] Verify shared frame creation and layout.
- [ ] Verify visibility and scaling behavior.
- [ ] Confirm all required files are included in the TOC.

## C. Gameplay and Information Modules

- [ ] Complete Reborn Ability Tooltip testing.
- [ ] Test Boss Bars in both variants.
- [ ] Test guardian arrival and death behavior.
- [ ] Test Build List and Jewelry panel.
- [ ] Verify racial and passive ability icons.
- [ ] Test Loot Log.
- [ ] Test Chat panel.
- [ ] Test Party.
- [ ] Test Marks and World Marks.
- [ ] Test Dial and Dot Counter.
- [ ] Finish Run Tracker alignment and countdown behavior.

## D. Notifications and Configuration

- [ ] Verify Banners in both variants.
- [ ] Test guardian spawn and death notifications.
- [ ] Test cache notification behavior.
- [ ] Verify native notification suppression.
- [ ] Verify live preview updates.
- [ ] Verify all banner settings.
- [ ] Verify global font and explicit font selection.
- [ ] Verify Fritz Quadrata default behavior.
- [ ] Verify Chinese/Japanese font fallback.
- [ ] Verify localization.
- [ ] Confirm temporary debugging code has been removed.

## E. Minimap and General UI Polish

- [ ] Identify the second minimap-area clock.
- [ ] Determine whether it belongs to the base game or another addon.
- [ ] Verify micro-button hiding.
- [ ] Recheck tooltip layering and opacity.
- [ ] Check panel overlap during card selection.
- [ ] Review visual consistency between Original and Reborn.

## F. Testing and Release Preparation

- [ ] Perform a clean test session in Original Azeroth Survivors.
- [ ] Perform a clean test session in Azeroth Survivors Reborn.
- [ ] Check for Lua errors.
- [ ] Test normal gameplay and card-selection screens.
- [ ] Review the final Git diff.
- [ ] Run `git diff --check`.
- [ ] Update documentation with test results.
- [ ] Prepare release notes.
- [ ] Package a test/release build.

---

# 7. Future Development Log

Use this section to record new milestones as development continues.

For each completed milestone, record:

- **Date**
- **Milestone name**
- **Problem or objective**
- **Changes made**
- **Files affected**
- **Testing performed**
- **Known issues or follow-up work**
- **Git commit hash**

Suggested format:

### Milestone — [Name]

**Date:** YYYY-MM-DD  
**Commit:** `commit-hash`

**Objective:**
- Describe the problem or feature.

**Changes:**
- Describe what was changed.
- List important files.

**Testing:**
- Original:
- Reborn:

**Follow-up:**
- List anything still outstanding.

---

# 8. Useful Git Commands

Run these commands from the repository directory.

Check current branch and working tree:

```bash
git status
```

Review recent commits:

```bash
git --no-pager log --oneline --graph --decorate -12
```

Review changed files:

```bash
git diff --stat
```

Check for whitespace errors:

```bash
git diff --check
```

Create a checkpoint after completing a group of changes:

```bash
git add -A
git status
git commit -m "Describe the completed work"
git push origin main
```

**Important:** Review `git status` before committing. Make sure unrelated files are not accidentally included.

---

# 9. Document Maintenance

This document is intended to be the central progress record for SurvivorUI Unified.

Update it whenever:

- A significant feature is completed.
- A compatibility issue is resolved.
- A new bug or limitation is discovered.
- A testing milestone is completed.
- A new development task is added.
- A release or major checkpoint is reached.

Keep completed work, work awaiting verification, and planned work clearly separated.

The Git commit history remains the authoritative record of code changes; this document provides the human-readable overview of the project's development.
