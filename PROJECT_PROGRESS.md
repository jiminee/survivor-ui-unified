# SurvivorUI Unified — Project Progress & Roadmap

**Document created:** November 20, 2026  
**Last updated:** November 23, 2026
**Project status as of:** November 23, 2026
**Repository:** https://github.com/jiminee/survivor-ui-unified
**Current branch:** `main`

---

# 1. Project Overview

**SurvivorUI Unified** is a unified version of the SurvivorUI addon designed to support both:

- Original Azeroth Survivors
- Azeroth Survivors Reborn

The primary objective is to maintain one shared addon codebase rather than separate versions for each game.

Differences between the two games should be handled through compatibility logic and adapters wherever practical, while preserving the existing functionality and appearance of SurvivorUI.

The project includes gameplay information, UI customization, combat information, notifications, unit frames, action bars, and other quality-of-life features.

# 2. Development Principles

The following principles guide development:

- Keep the original upstream repository and branch untouched.
- Make changes locally. GitHub repositories are references and destinations for the user's own commits, not something to modify directly.
- Prefer complete downloadable file updates when code changes are needed.
- Include explanatory comments throughout updated code files, even for relatively straightforward logic.
- Avoid overwriting game-owned globals.
- Account for game data tables that may be replaced at runtime.
- Test changes in both game variants rather than assuming compatibility.
- Make Git commits at meaningful development milestones.
- Preserve working functionality while addressing compatibility issues.
- Verify the current source before proposing changes; do not reconstruct code from old conversation snippets when the current source is available.

---

# 3. Git Milestones and Published History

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

## Milestone 4 — Project Progress Documentation

Created the initial project progress and roadmap document in the repository root.

**Git commit:** `7987165` — Add project progress and roadmap

This is the last confirmed published checkpoint before the work documented in Section 4.

---

# 4. Development Since the Last Push

**Starting checkpoint:** `7987165` — Add project progress and roadmap
**Development period:** November 20–23, 2026

The following work was performed after the last published commit. These changes are currently recorded as local, uncommitted work.

## 4.1 Build List — Racial Abilities

Expanded Build List support for racial abilities in both Original and Reborn.

Work included:

- Adding racial ability entries to the Build List.
- Separating active racial abilities from passive racial abilities.
- Adding appropriate racial and passive rows.
- Handling the different ability counts and available data between Original and Reborn.
- Resolving Reborn racial ability information through its ability data rather than assuming the Original game's structure.
- Improving icon handling and tooltip display.
- Updating ability snapshots when the relevant game data changes.
- Refreshing data after zone changes.
- Improving class spell ordering.

The intention is to display racial abilities consistently with other abilities while respecting the differences between the two games.

## 4.2 Action Bar — Reborn Racial Ability

Added a separate Reborn racial ability display in the action bar.

- Reborn's active racial ability occupies a seventh display slot after the six regular class-spell buttons.
- The slot is display-only; it does not replace or modify the game's actual action-bar assignment.
- The ability is obtained from `AZS_ABILITIES`.
- Passive-only or unidentified racial abilities do not incorrectly appear as active abilities.
- The button refreshes when Reborn ability or zone data changes.
- The feature respects the action-bar master setting.

The Original game's native racial ability behavior remains separate.

## 4.3 Action Bar — Cooldown Numbers and Swipes

Implemented Reborn-specific action-bar cooldown handling.

This required more than simply matching spell names or assuming that a particular global button number represents a particular spell.

Work included:

- Resolving each native action-bar slot to its actual spell using the game's action-slot resolution approach.
- Accounting for action-bar paging.
- Matching the resolved spell against the live `AZS_SPELLS` data.
- Using the spell's key, spell ID, rank, remaining cooldown (`cd`), and maximum cooldown (`cdmax`).
- Using `AZS_SPELLS_AT` as the timestamp for the received spell snapshot.
- Accounting for time elapsed since the snapshot arrived.
- Handling pause and resume transitions without incorrectly advancing cooldowns.
- Preventing cooldown swipes from repeatedly resetting or blinking when new snapshots arrive.
- Refreshing cooldown information when action-bar slots, pages, or spell data change.

### Reborn racial cooldown

Racial ability cooldowns require separate handling because their ability snapshots are independent of `AZS_SPELLS`.

Work included:

- Tracking the racial ability snapshot's own arrival time.
- Resolving the active racial ability separately from the six class spells.
- Refreshing its cooldown after the ability is cast.
- Keeping the Reborn racial display and cooldown behavior consistent with the regular action-bar buttons.

The Original game's existing cooldown implementation is intended to remain unchanged.

**Testing note:** Cooldown behavior requires continued testing against live spell snapshots, spell casts, action-bar changes, and pause/resume transitions.

## 4.4 Minimap — Tracking Button and Clock

Updated minimap handling.

Work included:

- Hiding the minimap tracking button.
- Hiding the separate game clock underneath the minimap (`AZSMapClock`).
- Keeping the custom SurvivorUI minimap presentation independent of the hidden native elements.
- Maintaining the square minimap layout.

The custom clock also has time-zone handling and a 12/24-hour display option. Its time-zone setting is intended to keep the displayed clock and run-history dates consistent.

## 4.5 Loot Log — Row Appearance and Text

Fixed Loot Log row presentation.

Work included:

- Correcting row color behavior.
- Correcting text presentation.
- Refining the display so that row information is easier to read and visually consistent.

The changes are in `SurvivorUI/LootLog.lua`.

## 4.6 Run Tracker — Consistent Layout

Refined the Run Tracker to make its layout more consistent across:

- Original and Reborn.
- Campaign and Endless modes.

Work included:

- Aligning the Next Boss information between the different modes.
- Adjusting row positioning and spacing.
- Reducing unnecessary gaps between the Next Boss line and the timeline.
- Keeping the Endless countdown row visible throughout the encounter.
- Displaying `00:00` while a boss is active rather than removing the countdown row.
- Restarting the countdown behavior after the boss encounter.
- Making the Campaign and Endless labels use consistent vertical alignment.
- Matching the timeline's positioning and spacing more closely.

### Reborn Campaign Rift progress

Additional work addressed Reborn's Rift-based Campaign progression.

- Uses the live Rift percentage for the progress bar.
- Displays the next scheduled boss.
- Keeps the progress bar at 100% after a Rift completes, even if the game resets its live percentage when the boss appears.
- Retains the completed state until the corresponding boss is defeated.
- Uses consistent positioning and styling relative to the Original Campaign and Endless layouts.

## 4.7 Boss Bars — Guardian Support

Improved Reborn guardian detection and display.

Reborn keeps individual Guardians outside the ordinary `AZS_UNITS` list and exposes them through `AZS_GetGuardians`.

Work included:

- Retrieving the current Reborn Guardian records.
- Merging those records into a separate display list for Boss Bars.
- Avoiding duplicate entries by checking guardian IDs.
- Converting Guardian records into the fields expected by the existing Boss Bars display.
- Preserving the Original game's existing unit-list behavior.
- Avoiding modifications to the game's own data tables.

This allows Reborn Guardians to appear in Boss Bars even though they are not part of the ordinary Reborn unit list.

## 4.8 Debuffs — Boss Bars, Target Frame, and Nameplates

Expanded debuff presentation across the UI.

### Boss Bars

Improved the handling and display of boss and guardian debuff information.

### Target frame

Added a dedicated target debuff row.

- Displays up to eight debuff icons.
- Shows stack counts where applicable.
- Uses the Original game's `UnitDebuff` API on Original.
- Uses `AZS_GetDebuffs` and the target's game ID for Reborn boss, final boss, and guardian debuffs.
- Reads current target data rather than relying on stale Reborn table references.

### Nameplates

Added debuff display to SurvivorPlates.

- Displays debuff icons and stack counts.
- Uses the target's available debuff information.
- Handles Reborn boss and guardian debuffs through the game API.
- Supports elite debuffs when the elite is the target or otherwise identifiable.
- Places relevant debuffs within the nameplate's health-bar area without obscuring the health information.

The intention is to provide useful debuff information without relying on unavailable unit-token APIs in Reborn.

## 4.9 Banners — Reborn Categories

Expanded the Banners module to support Reborn's distinct notification types.

Work included:

- Detecting Reborn separately from Original.
- Giving Reborn its own saved category settings.
- Keeping Original banner settings and category behavior independent.
- Mapping Reborn banner event types into their corresponding categories.
- Adding category-specific colors.
- Preventing duplicate guardian-arrival notifications caused by both native banners and polling.
- Updating the live preview to show samples from the active game's categories.
- Adding Reborn category controls to the Banners options page.

Reborn categories include:

- Elites
- Guardians
- Bosses
- Rifts
- Curses
- Runes
- Run Updates
- Run Events
- Party
- Other

The `Other` category handles unrecognized Reborn banner types and is enabled by default.

### Localization

Added or expanded translations for Reborn banner messages and options.

Files changed:

- `SurvivorUI/Locale_ru.lua`
- `SurvivorUI/Locale_zh.lua`
- `SurvivorUI/Locale_zh_Options.lua`

## 4.10 Biggest Crits — Header and Column Layout

Refined the Biggest Crits panel presentation.

Work included:

- Adjusting the header text size.
- Refining column widths.
- Improving the visual balance and readability of the panel.

The goal is to make the panel's heading and information columns fit more naturally without unnecessary wasted space.

## 4.11 Build List — Jewelry Worn Delimiter

Fixed the delimiter and fitting behavior for Jewelry Worn information.

Work included:

- Using a consistent middle-dot separator (` · `).
- Measuring the available width after the jewelry item's name.
- Adjusting tag text size to fit the available space.
- Reducing the text size when necessary.
- Truncating excess tags with an `...+` indicator when they cannot all fit.
- Preserving the full information in the item's tooltip.
- Recalculating the layout when the name, font, or text-size setting changes.

This prevents worn-item information from overlapping the item name or extending beyond the row.

## 4.12 Player and Target Frames — Name Width

Refined the name display in the custom player and target frames.

Work included:

- Adjusting the available name width.
- Improving how longer player and target names fit within their frames.
- Keeping the name display balanced against the health and other frame information.

The objective is to make longer names readable without disrupting the overall unit-frame layout.

## 4.13 Additional Core UI Work

The expanded `SurvivorUI.lua` work also includes the integration and coordination of several of the above features:

- Custom player and target frames replacing the stock frames.
- Target debuff positioning and updating.
- The six class-spell buttons and separate Reborn racial display.
- Cooldown number presentation.
- Minimap presentation and clock handling.
- Update timing and compatibility behavior.

---

# 5. Files Modified Since the Last Push

The latest Git status reports 12 modified files:

| File | Main work areas |
|---|---|
| `SurvivorPlates/SurvivorPlates.lua` | Nameplate debuffs and related display |
| `SurvivorUI/Banners.lua` | Reborn banner categories and handling |
| `SurvivorUI/BossBars.lua` | Reborn guardian support and debuff handling |
| `SurvivorUI/BuildList.lua` | Racial/passive abilities and Jewelry Worn formatting |
| `SurvivorUI/Locale_ru.lua` | Russian banner translations |
| `SurvivorUI/Locale_zh.lua` | Chinese banner translations |
| `SurvivorUI/Locale_zh_Options.lua` | Chinese Banners options translations |
| `SurvivorUI/LootLog.lua` | Loot Log row appearance and text |
| `SurvivorUI/Options.lua` | Reborn Banners options and preview |
| `SurvivorUI/RunPanel.lua` | Biggest Crits panel layout |
| `SurvivorUI/SurvivorUI.lua` | Unit frames, action bar, cooldowns, minimap, and core UI |
| `SurvivorUI/Tracker.lua` | Cross-game and cross-mode Run Tracker layout |

**Latest reported diff:** 12 files changed, 1,309 insertions, 126 deletions.

---

# 6. Current Git Status — November 23, 2026

The last confirmed published commit is:

`7987165` — Add project progress and roadmap

The local Git checks performed on November 23 showed:

| Check | Result |
|---|---|
| Current branch | `main` |
| Remote | `origin/main` |
| Local vs remote commits | `0 0` |
| Branch divergence | None |
| `git diff --check` | No whitespace errors |
| Modified files | 12 |
| Uncommitted changes | Yes |

The local branch and remote branch were synchronized before the current 12-file set of changes was committed.

**Important:** The 12 modified files and this document update belong to the next development checkpoint. They have not yet been committed or pushed.

---

# 7. Remaining Roadmap

The following checklist tracks remaining work. Items should only be marked complete after the relevant behavior has been tested.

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
- [ ] Verify Reborn Guardian display.
- [ ] Test boss and guardian debuffs.
- [ ] Test nameplate debuffs.
- [ ] Test target and player frame behavior.
- [ ] Test Build List racial and passive abilities.
- [ ] Verify racial ability icons and tooltips.
- [ ] Test Loot Log in both variants.
- [ ] Test Chat panel.
- [ ] Test Party.
- [ ] Test Marks and World Marks.
- [ ] Test Dial and Dot Counter.
- [ ] Test Run Tracker in Original and Reborn.
- [ ] Test Run Tracker in Campaign and Endless.
- [ ] Verify action-bar cooldowns against live spell data.
- [ ] Verify Reborn racial cooldown behavior, including casts and pause/resume.

## D. Notifications and Configuration

- [ ] Verify Banners in both variants.
- [ ] Test guardian spawn and death notifications.
- [ ] Test Reborn banner categories individually.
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

- [ ] Verify the minimap tracking button remains hidden.
- [ ] Verify the native clock under the minimap remains hidden.
- [ ] Test the custom minimap clock.
- [ ] Test time-zone adjustment and 12/24-hour display.
- [ ] Verify micro-button hiding.
- [ ] Recheck tooltip layering and opacity.
- [ ] Check panel overlap during card selection.
- [ ] Review visual consistency between Original and Reborn.

## F. Panel and Layout Refinements

- [ ] Verify Biggest Crits header size and column widths.
- [ ] Verify Jewelry Worn delimiter and overflow behavior.
- [ ] Verify long player and target names.
- [ ] Recheck Loot Log row colors and text.
- [ ] Recheck Run Tracker row spacing and alignment.
- [ ] Review general UI consistency across both games.

## G. Testing and Release Preparation

- [ ] Perform a clean test session in Original Azeroth Survivors.
- [ ] Perform a clean test session in Azeroth Survivors Reborn.
- [ ] Check for Lua errors.
- [ ] Test normal gameplay and card-selection screens.
- [ ] Test all major UI panels and their options.
- [ ] Review the final Git diff.
- [ ] Run `git diff --check`.
- [ ] Update documentation with test results.
- [ ] Prepare release notes.
- [ ] Package a test/release build.

---

# 8. Future Development Log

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

# 9. Useful Git Commands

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

Compare local and remote commit counts:

```bash
git rev-list --left-right --count main...origin/main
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

# 10. Document Maintenance

This document is the central human-readable progress record for SurvivorUI Unified.

Update it whenever:

- A significant feature is completed.
- A compatibility issue is resolved.
- A new bug or limitation is discovered.
- A testing milestone is completed.
- A new development task is added.
- A release or major checkpoint is reached.

Keep completed work, work awaiting verification, and planned work clearly separated.

The Git commit history remains the authoritative record of code changes; this document provides the human-readable overview of the project's development.