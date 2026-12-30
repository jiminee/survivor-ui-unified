# SurvivorUI Unified — Project Progress & Roadmap

**Document created:** November 20, 2026
**Last updated:** December 29, 2026
**Project status as of:** December 29, 2026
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

---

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

This is a historical documentation commit, not the latest published release. Published release history is summarized in Section 5 and Section 6.

---

# 4. Development Since the Last Push

**Starting checkpoint:** `7987165` — Add project progress and roadmap
**Development period:** November 20–December 16, 2026

This section records development milestones across the v2.0.0, v2.0.1, and v3.0.0 work. Published releases are identified separately from unpublished candidate work.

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

## 4.14 Run History — Reborn Talent Trees

Added a separate Reborn talent-history path while retaining the existing Original talent parser and renderer.

Work included:

- Added `TalentTreesReborn.lua`, generated from `data/reborn/talents.json`.
- Added catalogue entries for 12 classes, 36 trees, and 474 talents.
- Used stable talent keys rather than translated talent names.
- Serialized Reborn picks in the distinct `R<tree>:<key>:<rank>` format.
- Kept Original's existing name-based pick format and rendering path.
- Used the catalogue's supplied icon names when rendering Reborn talent picks.
- Inferred a tree's hub point only when the saved loadout contains at least one ranked talent in that tree; the inspected meter loadout did not expose a separate hub-only investment.
- Confirmed that the serializer writes the numeric suffix from `treeKey` directly. The saved tree IDs are zero-based, while the catalogue is a one-based Lua array; `opened[index - 1]` performs that conversion for the displayed tree-point totals.

Reborn racial snapshots in Run History also use `AZS_ABILITIES` to distinguish active and passive racial abilities. The active racial icon is resolved from its API ability record, including when it does not occupy a regular spell-list slot. This avoids assuming Original's racial action-bar slot.

**Review result:** The inspected serializer, talent parser, hub-point index conversion, and Reborn racial icon path are internally consistent. In-game verification of saved and displayed Reborn talent histories remains outstanding.

## 4.15 Chat — Reborn Layout and Filtering

Expanded chat support for Reborn while preserving Original's existing chat-event path.

Work included:

- Styled Reborn chat edit boxes individually, including their font and height.
- Kept chat-frame selection and shared exterior panel layout coordinated.
- Allowed the Reborn chat panel to use its intended off-screen movement behavior without changing Original's default screen clamping.
- Wrapped Reborn chat-frame `OnEvent` handlers instead of replacing the compatibility-sensitive global `ChatFrame_OnEvent`.
- Forwarded the full event argument list to the captured chat-frame handler.
- Applied Combat Log filtering to the visible `ChatFrame2:AddMessage()` path rather than suppressing `COMBAT_LOG_EVENT_UNFILTERED`, so combat systems and trackers can still receive the underlying event.
- Retained the Original game's legacy global event-handler path.

**Review result:** The source approach is deliberate and avoids the known Reborn argument-truncation risk. In-game checks are still required for installer timing, tab switching, filter scope, and unrelated Combat Log messages.

## 4.16 Jump Counting — Reborn

Added Reborn-specific jump counting by hooking `JumpOrAscendStart`, matching the game's own jump-start path. Original retains its existing `Jump()` lookup interception.

**Testing:** Source review completed; in-game count verification remains outstanding.

## 4.17 Reborn Dash Button

Added `SurvivorUI/DashButton.lua`, a custom Reborn button for the Divine Steed/Dash action.

Work includes:

- Uses the game's `AZS_Dash()` action rather than replacing the underlying ability.
- Displays the current ability icon, charges, and cooldown information.
- Shows the applicable keyboard or controller binding.
- Supports saved positioning through the SurvivorUI mover system.
- Hides the native button when the custom button is selected, keeping the custom feature setting distinct from the native-button preference.
- Avoids creating the custom button in Original or Reborn standby states where the required API is unavailable.

**Testing:** Source review completed. In-game checks remain for native-button discovery, cooldown swipe behavior across pause/choosing/card-selection transitions, and keyboard/controller labels.

## 4.18 Reborn Spectator Panel Styling

Added `SurvivorUI/SpectatePanel.lua` to restyle the existing Reborn spectator panel.

The module styles the native `AZSSpectateBar` and retains its existing buttons, scripts, navigation, countdown, and visibility decisions. The restyle adds a dark flat appearance, accent border, heading and status presentation, and dynamic health-bar colors.

**Testing:** Source review completed; visual verification of the native frame's child regions and buttons remains outstanding.

## 4.19 Reborn Talent Data Module

Added `SurvivorUI/TalentTreesReborn.lua`, containing the generated Reborn talent-tree catalogue.

The module contains 12 class definitions, 36 trees, and 474 talent entries. Its keys, row/column positions, maximum ranks, and bare icon names are consumed by the Reborn Run History renderer. The TOC includes the module.

**Review result:** The catalogue structure and icon-name convention are internally consistent with the inspected Run History code. The generated catalogue is static addon data; it is not treated as a runtime game API.

## 4.20 Nameplate Debuff Layout

Refactored nameplate debuff geometry into shared layout helpers in `SurvivorPlates/SurvivorPlates.lua`.

- The inside-debuff layout helper is shared by the live display and its preview.
- The outside-debuff layout helper centralizes debuff size, spacing, and vertical lift.
- The reviewed calculations preserve the previous named-target and skull-overlay spacing behavior.

**Review result:** The inspected calculations are consistent. In-game visual verification remains part of the general nameplate test pass.

## 4.21 Build List and Options Preview Integration

Continued Reborn-specific Build List and Options work.

Work includes:

- A shared racial/passive resolver for Original and Reborn Build List rows.
- Reborn racial/passive data sourced from `AZS_ABILITIES`, with active racial spell-slot matching only when the matching ability is actually present in `AZS_SPELLS`.
- Neutral racial/passive row backgrounds while retaining ability rarity text colors.
- Reborn gear-tag parsing that handles a middle-dot delimiter without requiring surrounding spaces.
- Reborn Run Tracker preview data for Rift progress, boss state/health, elites, and Endless boss promotion.
- Build List preview rows populated from the shared racial/passive resolver.
- Reborn-specific Divine Steed/Dash configuration.
- Reborn palette and layout synchronization in the relevant Banners and nameplate previews.

**Review result:** The shared resolver and preview data flow are consistent with the inspected source. Live preview and in-game layout behavior still require testing.

## 4.22 Loot Log and Localization

- Added a type guard around `AZS_Fields(msg)` before reading Reborn loot-event fields, so malformed or unparsed event data is ignored safely.
- Added localized concise Guardian arrival/defeat wording and Reborn Dash/Steed option text in the Russian and Chinese locale files.
- Kept the new option description in the Chinese Options locale file.

## 4.23 Addon Load Registration

Updated `SurvivorUI/SurvivorUI.toc` to:

- Declare `AzerothSurvivorsAPI` as an optional dependency.
- Register `DashButton.lua`, `SpectatePanel.lua`, and `TalentTreesReborn.lua`.

The reviewed file order places the new modules in the addon's load sequence. The TOC is included in the local change set.

## 4.24 Character Pane — Reborn Adaptation

Added a separate Reborn Character Pane implementation while retaining the shared/original path.

- Added `SurvivorUI/CharacterPaneReborn.lua` for Reborn-specific character-pane data and presentation.
- Updated `SurvivorUI/CharacterPane.lua` to integrate the appropriate implementation by game variant.
- The separate module keeps Reborn-specific data handling from being imposed on Original.

**Testing:** The files are part of the current local change set. Full in-game verification remains outstanding unless recorded separately.

## 4.25 Jewelry — Reborn Data and Legendary Amulets

Expanded the Jewelry module for Reborn's data model and class-specific legendary effects.

- Added `SurvivorUI/JewelryDataReborn.lua` as the Reborn-specific jewelry/legendary data module.
- Updated `SurvivorUI/Jewelry.lua` to adapt the collection and display logic for Reborn.
- Updated the local Reborn `jewelry.json`, `legends.json`, and `set_bonuses.json` reference datasets.
- Continued separating Original behavior and data from Reborn-specific definitions.

**Testing:** Treat implementation and data integration as pending in-game verification until tested in Reborn and regression-checked in Original.

## 4.26 Spell-per-Class Range Reference Data

Separated the static spell-per-class catalogues for the two game variants.

- Added `SurvivorUI/SpellsData.lua` for Original spell-per-class reference data.
- Added `SurvivorUI/SpellsDataReborn.lua` for Reborn spell-per-class reference data.
- Added `data/original/spells.json`, a static Original reference dataset grouped under nine class entries.
- Updated `SurvivorUI/Options.lua` to select the appropriate spell catalogue for the active game.
- The Options display work includes the spell range value within each spell pill and layout adjustments for the range text.
- Reborn coverage includes the additional playable classes Monk, Death Knight, and Demon Hunter, with class-icon compatibility handled separately from the spell data.

The JSON file is a repository reference catalogue, not a live snapshot of a player's available spells. Keep the Original and Reborn datasets distinct so Reborn spell definitions do not change Original's catalog.

**Testing/follow-up:** Verify class coverage, spell ranges, icon presentation, scrolling, and long class labels in both games. A previously observed Original compatibility issue with `SetWordWrap` on a font string must be avoided; use APIs supported by the Original client.

## 4.27 Cursor Art — Additional Classes

Added class-specific cursor artwork for Monk, Death Knight, and Demon Hunter at Large, Medium, and Small sizes.

- Added the `.tga` and `.blp` assets for each class and size under `SurvivorUI/Art/Cursor/`.
- Updated `SurvivorUI/Cursor.lua` to integrate the additional class artwork.

The cursor assets are local project files and should be included in the next intended repository update. Verify each size and class in-game.

## 4.28 Spoils Button

Added `SurvivorUI/SpoilsButton.lua` as a separate module for the Spoils button feature. Confirm its load registration and in-game behavior as part of the current release-preparation checks.

## 4.29 Additional UI and Compatibility Maintenance

The current local changes also include updates to:

- `SurvivorUI/ChatFilter.lua` — Reborn chat-filter compatibility and cleanup.
- `SurvivorUI/BuildList.lua` — class ability and Build List presentation.
- `SurvivorUI/LootLog.lua` — Loot Log behavior and compatibility.
- `SurvivorUI/MapPins.lua` and `SurvivorUI/WorldMarks.lua` — minimap and world range-indicator presentation.
- `SurvivorUI/Meter.lua` — meter integration.
- `SurvivorUI/MinimapButton.lua` — minimap button behavior.
- `SurvivorUI/Mover.lua` — frame movement and chat-panel behavior.
- `SurvivorUI/RunHistory.lua` — run-history compatibility and data handling.
- `SurvivorUI/SurvivorUI.lua` and `SurvivorUI/SurvivorUI.toc` — core integration and module registration.
- `SurvivorPlates/SurvivorPlates.lua` — nameplate compatibility and display behavior.

These entries record the scope of the current local change set; they are not a claim that every changed path has completed final in-game regression testing.

## 4.30 Reborn Reference Data — Localization

Added a set of Reborn localization JSON files under `data/reborn/i18n/` for the following locales: German (`deDE`), Spanish (`esES`), French (`frFR`), Italian (`itIT`), Japanese (`jaJP`), Korean (`koKR`), Polish (`plPL`), Brazilian Portuguese (`ptBR`), Russian (`ruRU`), Turkish (`trTR`), and Simplified Chinese (`zhCN`).

Updated Reborn reference datasets also include `spells.json`, `talents.json`, and `zones.json`, in addition to the equipment-related files noted above. See `data/reborn/README.md` for the directory inventory and source/update guidance.

## 4.31 Reborn Rift Boss Nameplate Identification

Updated `SurvivorPlates/SurvivorPlates.lua` for the Reborn API change that adds the `riftBoss` field to `AZS_GetWorldAnchors`. The Rift boss identification path now uses the updated world-anchor information. The user confirmed this behavior works in-game.

## 4.32 Settings Import and Export

Added `SurvivorUI/ImportExport.lua` and registered it in the addon TOC. The Options UI now calls `SurvivorUI_ExportSettingsPackage()` rather than maintaining the export serializer inline.

The settings package is version 1 and is restricted to approved SurvivorUI and SurvivorPlates configuration. It excludes general game settings, run history/progress, Jewelry history, and internal migration state. The export allowlist was audited and expanded to cover the populated UI settings and approved SurvivorPlates options. Import includes edition/version validation and a confirmation/reload flow.

Source integration checks were completed, including module registration/order and removal of the former inline serializer. A complete in-game export/import round trip remains to be confirmed.

## 4.33 Configuration Profiles

Added `SurvivorUI/Profiles.lua`, registered it in the TOC, and added `SurvivorUIProfilesDB` to SavedVariables. Profile controls and management behavior are integrated into Options, with Russian and Chinese localization.

Profiles are separate for Original and Reborn. Each edition supports the Default profile and up to three custom profiles. The system creates Default automatically, remembers the last-used profile per edition, and provides named confirmation prompts for profile updates and deletion. The selected profile receives a distinct visual highlight.

Fixed a reload issue where a non-default profile did not appear in the list until Default was selected. The Profiles options page now refreshes the list when shown. The user confirmed this fix works after reload.

## 4.34 New-Installation Defaults

Updated first-install defaults for both Original and Reborn:
- Kill Pace is off.
- Jewelry Collection is off.
- White Outline is off.
- Chat Panel default font size is 10.

The requested Range Indicator defaults still need source verification: Guardian aggro on, Character and Minimap off, and Guardian reset off in Original. Do not treat those Range Indicator defaults as complete until verified.

## 4.35 Release Attribution Planning

The intended project author attribution is `jiminee`, with the GitHub source link included. The original author's name and source attribution must remain; the new attribution is additive. This is a release-preparation task and has not yet been implemented.

## 4.36 Reborn Minimap Icon Artwork and Categories

Introduced a coordinated set of custom Reborn minimap pin and ping icons, giving important world objects and encounters clearer, consistent visual identities.

Work included:

- Added dedicated icon artwork for the Reborn minimap's pin and ping presentations.
- Added distinct visual identities for key categories, including bosses, final bosses, elites, Guardian Lairs, caches, chests, portals, Rift Crystals, vaults, and downed players.
- Kept Boss and Final Boss artwork distinct.
- Updated Guardian artwork to use the Lair Awake design.
- Added category controls for Lairs, Bosses, Elites, Chests, Party, and Rift.
- Refined icon masking and flicker behavior.

The new icon set is a central visual update in the v2.0.0 release. Existing fallback behavior remains important when custom SurvivorUI textures are unavailable.

## 4.37 Reborn World Marks and Chest Markers

Expanded Reborn World Marks to identify and communicate more of the activity visible in the world.

Work included:

- Added enemy markers and labels for Elite, Guardian, Boss, Final Boss, and Rift Boss classifications.
- Added Guardian Lair awake/asleep indicators.
- Added dedicated chest marker handling for Cache, Boss Chest, and Cursed Chest.
- Improved off-screen directional arrows and marker positioning.
- Refined raid-mark handling and default marker behavior.
- Added and localized the related marker descriptions and settings.

The chest-marker path was already functional before the latest icon pass; the subsequent work aligned its presentation and localization with the broader marker system.

## 4.38 Nameplate Icon Updates

Updated SurvivorPlates icon presentation to align with the newer Reborn minimap artwork.

- Updated the Final Boss icon presentation.
- Updated Guardian icon presentation to use the Lair Awake artwork.
- Kept the existing Boss and Elite icon identities.
- Retained the separate Rift Boss classification path using the Reborn `riftBoss` world-anchor field.

The Rift Boss identification behavior had previously been confirmed working in-game. The visual icon changes are recorded separately from that API compatibility fix.

## 4.39 Reborn End Run Prompt Styling

Added `SurvivorUI/EndRunPrompt.lua` to restyle the Reborn End Run Prompt using the established SurvivorUI visual treatment, consistent with the Spoils button styling work.

The change styles the existing game prompt rather than replacing its underlying game behavior. No new localization was required for this styling change.

## 4.40 Target Debuff Size Control and Layout Fix

Refined the Target debuff size control so that changing the slider affects the debuff icons themselves rather than resizing the Target Frame or Player Frame.

Work included:

- Corrected the sizing target and layout behavior for Target debuffs.
- Used the working Buffs-bar sizing behavior as the implementation reference.
- Updated the relevant edit-card, Options, mover, and core UI coordination.
- Reviewed and cleaned up the related Options revisions after testing.

Files involved in the task included `EditCard.lua`, `Options.lua`, `Mover.lua`, and `SurvivorUI.lua`.

The intended result is an independently resizable Target debuff display without unintended changes to either unit frame's dimensions.

## 4.41 Localization for the New Marker and Icon Work

Updated the Russian and Simplified Chinese localization for the newly added or revised marker and icon settings.

The localization pass covered the relevant World Marks and minimap category labels, descriptions, and Guardian-related wording. The End Run Prompt styling did not require localization.

## 4.42 v2.0.1 — Reborn Minimap Pin Sizing, Visibility, and Elite Projection

**Date:** December 13, 2026
**Release status:** Tested development changes; v2.0.1 is not yet published.

Continued the Reborn minimap and nameplate refinement work after the v2.0.0 release. The user tested the current candidate changes and confirmed the behavior; no further code review was requested.

**Changes:**
- Added shared Chest and Rift pin sizing so the relevant minimap markers respond to the same size control.
- Connected the Chest and Rift size control to the Live Preview as well as the actual minimap markers.
- Added Party pin sizing.
- Added Downed Player marker handling and sizing.
- Refined Rift marker visibility behavior.
- Updated the relevant minimap pin artwork.
- Adjusted the Rift icon inset so the icon renders slightly larger within its rim.
- Changed Elite nameplate anchor projection to use the Elite's position attachment, while retaining overhead attachment for other anchor types. This addresses the onscreen/offscreen projection behavior; it did not resolve the separate same-named Elite/Guardian classification issue.

**Files represented by the tested candidate changes:**
- `SurvivorUI/MapPins.lua`
- `SurvivorUI/Options.lua`
- `SurvivorPlates/SurvivorPlates.lua`
- Russian and Simplified Chinese Options localization files, where applicable.

**Testing:**
- Chest and Rift size slider: user confirmed that both the actual minimap markers and Live Preview now update correctly.
- The broader candidate changes in the temp-files versions of MapPins and Options, including Party sizing, Downed Player handling, Rift visibility, and replacement artwork: user confirmed tested.
- Elite position projection: user tested the change. It did not fix the separate same-named Elite/Guardian issue, but the position-based projection correctly addresses the onscreen/offscreen behavior and is being retained.
- No claim is made here that a complete Original/Reborn regression pass has been performed.

**Not included in this milestone:**
- The World Marks / SurvivorPlates mutual-exclusion behavior was already present in v2.0.0 and is not a new v2.0.1 change.
- Nameplate icon mappings were already included in v2.0.0.
- Same-named Elite/Guardian classification remains unresolved.
- The proposed Rift Boss Tracker row-background adjustment is not recorded as implemented.

**Follow-up:**
- Integrate the tested candidate changes into the user's local unified working copy.
- Update the SurvivorUI TOC version to 2.0.1 in that local working copy.
- Review the actual local working-tree diff and package contents.
- Prepare v2.0.1 release notes and package.
- The user performs all Git operations and publishes the release.

## 4.43 v3.0.0 — Reborn Features, Notifications, Loot Tracking, and Reference Data

**Date:** December 14–16, 2026
**Release status:** Development candidate; not yet published.

**Changes:**
- Added Reborn achievement and trophy toast notifications, including configurable appearance, positioning, and preview.
- Added Reborn trophy tracking to the Loot Log, with accumulated trophy counts associated with individual runs.
- Added event-currency information to the Reborn Loot Log run header. Snowballs are mapped to the Winter Veil event (winter_veil); this should not be described as support for every event currency.
- Added Banners and Toasts to the Modules options.
- Removed Soul Shards and Lightwell from the Reborn Modules options list without deleting their underlying implementations.
- Added Reborn Volcanic affix support and dedicated artwork while preserving Original's existing Sanguine implementation.
- Added minimap pin settings and Reborn toast settings, including positions, to the Settings Import/Export allowlist.
- Kept the Import/Export package format at version 1; this is independent of the addon release version.
- Confirmed the Reborn Loot Log keeps a maximum of 30 records per run.
- Updated Reborn JSON reference data and its documentation.
- Updated generated Reborn spell and jewelry data. Corrected the Druid jewelry spell list to contain both Swipe (Bear) and Mangle (Bear).

**Data verification:**
- Reborn JSON datasets parse successfully.
- Dataset counts agree with data/reborn/index.json.
- The README and index agree on API content revision e48abcf2e461e40b.
- All 183 curated spell entries checked match the JSON source.
- data/reborn/talents.json is unchanged from the previous release; regeneration of TalentTreesReborn.lua was not required.
- The latest uploaded JewelryDataReborn.lua contains one Swipe (Bear) entry and one Mangle (Bear) entry.

**Integration checks:**
- Both addon TOCs specify version 3.1.0.
- The reviewed SurvivorUI TOC includes the new Loot Log and Toasts modules and the expected generated-data and configuration load order.
- Affixes.lua references SurvivorUI/Art/AffixVolcanic. The local working copy must be checked to confirm both AffixVolcanic.blp and AffixVolcanic.tga are present.
- The runtime release ZIP should contain LICENSE, SurvivorUI/, and SurvivorPlates/. The data/ reference folder is not required by the runtime addon package.

**Testing and review scope:**
- JSON parsing, dataset counts, README/index revision agreement, curated spell consistency, the corrected Druid jewelry list, TOC version values, and previously reviewed TOC load ordering were checked.
- The 30-record per-run Loot Log cap was confirmed in the uploaded Reborn Loot Log source.
- The full Lua code-level review and Original compatibility audit were explicitly excluded at the user's direction.
- No complete Original/Reborn regression pass is claimed.
- Local artwork presence and final package contents have not yet been verified.

**Follow-up:**
- Inspect the user's local working-tree status and diff.
- Confirm both Volcanic artwork files are present and included in the release package.
- Complete the remaining targeted in-game checks in Section 7.
- Prepare the v3.1.0 release notes and package.
- The user performs all Git operations and publishes releases.

## 4.44 v3.1.0 — Reborn UI Refinements, Combat Meter, Notifications, and Data

**Date:** December 16–18, 2026
**Release status:** Published as v3.1.0 on December 19, 2026.

The candidate work recorded below was subsequently published in v3.1.0.

**Changes recorded for this candidate:**
- Added a dedicated Gameplay category to Reborn Banners and placed it before Other in the category controls.
- Added the Gameplay category tooltip and Russian/Chinese option localization. The intentionally broad tooltip wording is: “Gameplay-related event banners.”
- Expanded Reborn banner classification for additional gameplay event types while retaining Other for unrecognized types.
- Added the Reborn Amplified damage breakdown view to the Damage Meter, using a magenta/pink accent to distinguish it from existing meter views.
- Refined Reborn Run Tracker middle-row alignment so visible elements are centered as a group, including when individual elements are hidden. Updated the Tracker Live Preview to reflect the same layout behavior.
- Updated the Reborn reference-data snapshot to game patch 0.8.24 / API content revision 4df2cd41ac14a2c2. This was superseded by the 0.8.25 snapshot recorded in Section 4.45.
- Updated reference-data documentation to distinguish selected JSON files stored in the repository from translation resources listed in the upstream API manifest.
- Both addon TOCs declare version 3.1.0.
- Retained the known-good SurvivorPlates baseline containing guardian, boss, and rift-boss HP lookup handling after portal transitions. The later fallback-projection experiments for oversized/off-screen Reborn enemy models are not part of this release baseline; they were rolled back after failing to resolve the issue and introducing choppy tracking.

**Data verification:**
- The current data/reborn folder contains the selected 0.8.24 JSON files and no i18n directory.
- set_bonuses.json contains 166 records, including shaman_mop_4 and shaman_mop_8, and the fields card_pool, copies, and growth.
- The upstream index.json still lists eleven i18n/*.json resources. These are API manifest entries only; the corresponding translation files are intentionally excluded from the repository snapshot.
- The generated spell and jewelry catalogues are documented as unchanged from the preceding snapshot; no regeneration is indicated by the 0.8.24 data changes.

**Review scope and testing:**
- Source-level checks confirmed the TOC version values and the current Reborn data snapshot metadata and contents described above.
- The known-good SurvivorPlates source baseline is retained; the later fallback-projection experiment is excluded.
- Do not claim a complete Original/Reborn regression pass unless the user completes and confirms it.
- Do not infer that all candidate features have passed full in-game testing solely from source review.

**Follow-up:**
- Complete targeted in-game checks for the Gameplay banner category, additional banner mappings, Amplified meter view, and Tracker Live Preview/layout.
- Confirm relevant Russian and Chinese localization entries in the user's local working copy.
- Inspect the user's local working-tree status and diff; the temporary repository is a deliverable/reference location, not a complete inventory of local changes.
- Complete package verification using the required archive-root layout: LICENSE, SurvivorUI/, and SurvivorPlates/, with no enclosing versioned directory.
- The user performs all Git operations and publishes the release.

## 4.45 v3.2.0 — Reborn Data, Interface Options, Map Pins, and Nameplate Fixes

**Date:** December 19–21, 2026
**Release:** Published as v3.2.0 on December 22, 2026 (commit `de7181d`).

**Candidate scope recorded from the user's local working-tree inventory:**
- Updated the Reborn reference-data snapshot from game patch 0.8.24 to 0.8.25. Changed data files include data/reborn/README.md, classes.json, index.json, legends.json, set_bonuses.json, spells.json, and talents.json.
- Updated Reborn UI, configuration, and gameplay integration across Banners.lua, BossBars.lua, BuildList.lua, Dial.lua, ImportExport.lua, Jewelry.lua, MapPins.lua, Meter.lua, Mover.lua, Options.lua, Party.lua, SurvivorUI.lua, Tracker.lua, and WorldMarks.lua.
- Updated SurvivorPlates behavior and its TOC. The native-nameplate handoff correction handles the game client's width clamping so native nameplate text is restored when SurvivorPlates is disabled and native nameplates are enabled.
- Added Reborn boss-portal pin artwork: SurvivorUI/Art/RebornPinBossPortal.tga and SurvivorUI/Art/RebornPinBossPortal.blp.
- Updated Russian and Simplified Chinese localization files for changed options and interface text.
- Added/updated import-export handling for the noGameNameplates setting.
- Both addon TOCs declare version 3.2.0.

**Files in the user's reported local change set:**
- SurvivorPlates/SurvivorPlates.lua and SurvivorPlates/SurvivorPlates.toc.
- SurvivorUI/Banners.lua, BossBars.lua, BuildList.lua, Dial.lua, ImportExport.lua, Jewelry.lua, Locale_ru.lua, Locale_ru_Options.lua, Locale_zh.lua, Locale_zh_Options.lua, MapPins.lua, Meter.lua, Mover.lua, Options.lua, Party.lua, SurvivorUI.lua, SurvivorUI.toc, Tracker.lua, and WorldMarks.lua.
- data/reborn/README.md, classes.json, index.json, legends.json, set_bonuses.json, spells.json, and talents.json.
- New artwork: SurvivorUI/Art/RebornPinBossPortal.blp and SurvivorUI/Art/RebornPinBossPortal.tga.

**Review and testing:**
- The user reviewed the local code changes in VS Code.
- The local whitespace check initially identified trailing whitespace in SurvivorPlates/SurvivorPlates.lua; the user corrected it and reran git --no-pager diff --check, which returned clean.
- The new TGA was identified as a 64×64 RGBA image. The companion BLP's presence was confirmed, but its internal encoding has not been independently validated.
- The native-nameplate handoff fix was confirmed working in-game by the user on December 21, 2026.
- This record does not claim a complete Original/Reborn regression pass, complete Lua syntax validation, or a full independent source audit.
- The release package has not yet been built and verified.

**Release outcome:**
- The user committed and pushed v3.2.0 as `de7181d`, created and pushed the annotated `v3.2.0` tag, and published the release.
- The release package contained only `LICENSE`, `SurvivorUI/`, and `SurvivorPlates/` at its root.
- The user performs all Git operations and release publication.

## 4.46 v3.3.0 — Reborn UI, Party, Card Selection, and Reference Data

**Date:** December 22–26, 2026
**Candidate:** v3.3.0; both addon TOCs declare version 3.3.0.
**Status:** Source review and release documentation are complete; the user's final Git review remains.

**Objective:**
- Continue Reborn-specific interface and gameplay integration while preserving Original behavior and edition-specific implementations.

**Candidate source inventory (22 changed paths):**
- `SurvivorUI/SurvivorUI.toc`
- `SurvivorUI/RunPanel.lua`
- `SurvivorUI/RunHistory.lua`
- `SurvivorUI/Meter.lua`
- `SurvivorUI/SurvivorUI.lua`
- `SurvivorUI/Jewelry.lua`
- `SurvivorUI/JewelryDataReborn.lua`
- `SurvivorUI/TalentTreesReborn.lua`
- `SurvivorUI/Banners.lua`
- `SurvivorUI/SoulShards.lua`
- `SurvivorUI/CardsNoticeReborn.lua`
- `SurvivorUI/CardsNotice.lua`
- `SurvivorUI/BossBars.lua`
- `SurvivorUI/FloorHourglass.lua`
- `SurvivorUI/FloorHourglassReborn.lua`
- `SurvivorUI/Party.lua`
- `SurvivorUI/Locale_zh_Options.lua`
- `SurvivorUI/Locale_ru_Options.lua`
- `SurvivorUI/Options.lua`
- `SurvivorUI/ImportExport.lua`
- `SurvivorPlates/SurvivorPlates.toc`
- `SurvivorPlates/SurvivorPlates.lua`

**Reborn reference data:**
- Updated the selected `data/reborn/` snapshot for game patch 0.8.29, using API schema 1 and content revision `1a7e6aa6c2730972`.
- Updated JSON files: `classes.json`, `index.json`, `legends.json`, `set_bonuses.json`, `spells.json`, and `talents.json`.
- Updated `JewelryDataReborn.lua` and `TalentTreesReborn.lua`. `SpellsDataReborn.lua` remains unchanged.
- The selected JSON snapshot contains 12 classes, 249 spells, 474 talents, 44 jewelry entries, 22 amulets, 243 legendary entries, 6 stat caps, 170 set bonuses, and 62 zones.
- The Original reference data is unchanged. The Reborn `i18n/` JSON directory is not part of the selected repository snapshot.

**Changes:**
- Refined Reborn card-selection presentation while preserving native card dimensions, button actions, hover behavior, and disabled styling. The Reborn layout moves Banish beneath each card and repositions the spell tray; the Original `CardsNotice.lua` path remains available as its compatibility/fallback implementation.
- Expanded Reborn Party support for the player plus up to nine other warband members (10 total including the player) and added the player-frame shield overlay.
- Corrected Reborn class-specific Jewelry Collection icon resolution using the game's generated class spell catalogue, without changing the shared Meter icon resolver.
- Added punctuation- and whitespace-normalized spell-name matching for Damage Meter icon lookup, resolving catalogue-name mismatches such as Thori'dal.
- Updated Reborn spell identity handling across meter and Run History records so numeric spell IDs remain available for icon resolution, fixing pet damage icon lookup.
- Kept separate Original and Reborn Floor Hourglass implementations, with edition-aware loading and behavior.
- Refined Reborn banner presentation. The `update` event always displays and is not user-toggleable or assigned to a banner category.
- Improved Reborn elite-versus-guardian identification across SurvivorPlates and BossBars, and improved nameplate re-show handling to reduce flicker when new enemies spawn. Intermittent nameplate flicker remains an accepted limitation.
- Corrected Reborn resource-display gating so unsupported Soul Shards and Combo Points are suppressed; this also fixes the Soulfire tooltip issue.
- Updated Reset All import/export handling so both ordinary UI settings and saved layout fields are reset, including Toasts positions.
- Added Reborn-only suppression of Blizzard-managed positioning for ChatFrame1 and ChatFrame2 to prevent the native layout manager from overriding SurvivorUI's chat placement.
- Corrected Reborn SurvivorPlates field access against the 0.8.29 API record shapes: `AZS_LAIRS` positional indexes and named Guardian/Boss getter records are handled according to their actual schemas. The `/splates diagnose` command remains available.
- Retained the tall-boss positioning diagnostic path; small camera-angle-dependent differences are accepted rather than treated as a release blocker.
- Consolidated constants in the main Lua chunk to avoid the client's 200-local-variable limit.

**Testing and review:**
- The user confirmed that the reduced-local-count build starts without the prior Lua chunk local-variable-limit error.
- The user confirmed the Reborn Floor Hourglass indicator appears on the action bar as intended.
- The user confirmed the Party shield overlay works.
- The user confirmed the Reborn Jewelry icon resolver fixes the missing class-specific spell icons.
- The user confirmed the Damage Meter icon lookup handles the Thori'dal catalogue-name mismatch and that pet damage icon lookup is fixed.
- The user accepted the Reborn card-selection styling and the persistent update-banner presentation.
- The SurvivorPlates field-index correction was checked against the authoritative 0.8.29 API record schemas; all seven targeted source checks passed. This is source-level verification, not a Lua parser or in-game validation.
- The chat-frame positioning change was reviewed against AzerothSurvivorsUI's corresponding managed-frame-position handling. The user could not reproduce the movement locally and accepted the source-level correction; this is not an in-game reproduction claim.
- The user accepts the remaining small camera-angle differences for tall bosses and the intermittent nameplate flicker for this release.
- A complete Original/Reborn regression pass and full Lua syntax validation are not claimed.

**Release preparation:**
- Release documentation is prepared: README, Reborn data README, this progress record, full release notes, Discord announcement, and concise changelog. The Chinese README remains unchanged by design.
- Complete the user's final local Git review. The assistant does not modify the main repository or perform Git operations.
- After the user commits and pushes the approved candidate and creates the annotated tag, build and verify the release ZIP from that tag. Its root must contain exactly `LICENSE`, `SurvivorUI/`, and `SurvivorPlates/`; do not include `data/`, a wrapper directory, or macOS metadata.

---

## 4.47 v4.0.0 — Run History, Loot, Notifications, and Reborn 0.8.30

**Date:** December 27–29, 2026
**Candidate:** v4.0.0; both addon TOCs declare version 4.0.0.
**Status:** Candidate source review completed for this pass. The Toasts native-suppression correction was confirmed working in-game by the user. Documentation review is underway; final Git review has not started.

**Objective:**
- Expand Run History and historical run data, improve Reborn Loot and notification presentation, add Treasure Goblin map integration, and continue compatibility work while preserving Original behavior.

**Changes recorded for the candidate:**
- Expanded Run History dropdown, Mythic difficulty presentation, embedded tracker, conditional Loot List, historical Loot List, and historical Damage Meter views.
- Decoupled Run History Loot collection from the live Loot List module toggle.
- Improved Run History talent allocation, jewelry icons and descriptions, death recap, fallen-to details, race capitalization, localization, and Lua local-variable usage.
- Improved combat-feed spell attribution by retaining resolved spell IDs for attributed sources; extended DoT handling across Damage Meter, Biggest Crits, Record Crits, and Combat Text.
- Corrected icon issues including Beast Cleave and stale target-debuff icons.
- Added Treasure Goblin world markers, off-screen arrows, minimap pins, and 0.8.30 position handling; added Reborn Goblin nameplate support.
- Added Guardian and Final Boss nameplate live-preview icons.
- Added the auto-skip Jewelry Upgrades minimap button and a right-click Party kick option using the game's native behavior.
- Added Reborn Loot pickup cards and expanded Toasts options for Loot, Trophy, and Achievement.
- Kept the Toasts options on one scrollable page with vertically arranged independent toggles in Loot, Trophy, Achievement order. Loot retains rarity coloring and item-specific information.
- Refined Trophy row backgrounds and embedded Run History Build List dividers.
- Updated Reborn cooldown-floor integration and shared spell-catalogue/load-order handling.
- Updated selected Reborn JSON reference data to game patch 0.8.30, API schema 1, content revision `7186fccba35c4151`.
- Retained `/splates diagnose` for the ongoing tall-boss positioning investigation.

**Testing and review boundaries:**
- The user confirmed the Run History embedded Build List passive-row divider fix works in Original and Reborn.
- The user confirmed the Toasts native Achievement/Trophy suppression correction works in-game.
- Other feature-specific testing and accepted limitations remain as recorded in the relevant task discussions; this milestone does not claim a complete Original/Reborn regression pass or full Lua syntax validation.
- The candidate's Treasure Goblin marker artwork reference remains a release-review item. The asset will be checked during final Git review; no replacement is assumed here.
- Damage Meter source-name feed attribution may retain only the most recently observed spell ID for a shared source name; this bounded fallback ambiguity was reviewed and not changed.
- Historical Loot enrichment intentionally avoids assigning details when duplicate name/rarity matches make the target row ambiguous.
- The two tall-boss cases remain under investigation; the diagnostic command is intentionally retained.

**Release preparation:**
- Root README and this progress record are updated in the documentation deliverable.
- `data/reborn/README.md` remains accurate for the 0.8.30 reference snapshot and requires no change.
- Full v4.0.0 release notes are prepared.
- Final Git review remains pending. The user performs all Git operations; no main-repository changes, commits, pushes, or tags have been made by the assistant.
- ZIP creation and release publication remain gated on verified commit and annotated remote tag.

---

# 5. Current Local Change Set

Latest published state:
- v3.3.0 — published; commit `d622c39e1e3f53117cfbbce600350a0de0acba36`, annotated tag `v3.3.0`.

Current candidate:
- v4.0.0 — both addon TOCs declare version 4.0.0.
- The current temp-repository root snapshot is a flattened source overlay, not a complete addon directory tree.
- Candidate scope is summarized in Section 4.47 and includes Run History, combat attribution, Goblin map/nameplate integration, Loot cards, Toasts, Party, Trophy rows, cooldown-floor integration, and Reborn 0.8.30 reference data.
- The candidate references `SurvivorUI/Art/RebornPinTreasureGoblin`; asset availability remains to be confirmed during final Git review.
- `/splates diagnose` is intentionally retained for the two tall-boss positioning cases.

The main repository remains read-only to the assistant. The user performs all Git operations. Temp-repository deliverables are review artifacts only and are not a substitute for the user's local working tree.

---

# 6. Current Git and Review Status — December 29, 2026

The latest published release is v3.3.0 (commit `d622c39e1e3f53117cfbbce600350a0de0acba36`, annotated tag `v3.3.0`). The v4.0.0 candidate source review is complete for the current pass. Documentation review is the current gate; final Git review has not started.

The assistant has not modified the main unified repository and has not performed Git operations there. The user performs all Git operations, commits, pushes, tagging, and release publication.

## Review and Testing Status

Confirmed:
- The user confirmed the Run History embedded Build List passive-row divider fix works in both Original and Reborn.
- The user confirmed the Toasts native Achievement/Trophy suppression correction works in-game.
- Both candidate TOCs declare version 4.0.0.
- The selected Reborn reference snapshot is associated with game patch 0.8.30 and API content revision `7186fccba35c4151`.

Reviewed with bounded caveats:
- Goblin native-marker ownership and update lifecycle were checked against the authoritative Reborn 0.8.30 archive. The custom marker artwork reference still needs verification against the final local repository tree.
- Damage Meter feed attribution's fallback stores one resolved spell ID per source name; repeated abilities attributed to the same source may replace the fallback ID. This was not changed.
- Historical Loot enrichment deliberately avoids assigning details when duplicate name/rarity matches are ambiguous.
- Original/Reborn separation was reviewed in the inspected paths, but this is not a complete compatibility audit.

Verification boundaries:
- `/splates diagnose` remains available for the two tall-boss positioning cases; do not remove it as routine release cleanup.
- A complete Original/Reborn regression pass and full Lua syntax validation are not claimed.
- The missing Goblin marker asset check remains open until final Git review.

Remaining release steps:
- Complete review of README, Reborn README status, PROJECT_PROGRESS, and v4.0.0 release notes.
- Perform the final local Git review, including the missing Goblin marker asset check and confirmation that `/splates diagnose` remains.
- User stages only intended files, runs the final whitespace check, commits, and pushes.
- User creates and pushes the annotated version tag.
- Verify the remote annotated tag and peeled commit before packaging.
- Build and inspect the ZIP from the verified pushed tag; its root must contain exactly `LICENSE`, `SurvivorUI/`, and `SurvivorPlates/`.
- Publish and verify the GitHub Release and asset, then update the addon catalog separately using the Addon Submission Guide.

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
- [ ] Verify Target debuff sizing changes only the debuff icons and does not resize either unit frame.
- [ ] Test Build List racial and passive abilities.
- [ ] Verify racial ability icons and tooltips.
- [ ] Test Loot Log in both variants.
- [ ] Test Chat panel, Reborn tab switching, and edit-box focus styling.
- [ ] Test Reborn chat filters and confirm unrelated Combat Log messages remain visible.
- [ ] Test Party.
- [ ] Test Marks and World Marks, including Elite, Guardian, Boss, Final Boss, Rift Boss, and chest marker variants.
- [ ] Test the v2.0.1 candidate's Chest/Rift shared sizing and Live Preview synchronization; user confirmed working. The broader Party/Downed Player/Rift visibility/artwork candidate changes were also user-tested. A full category-by-category regression remains separate.
- [ ] Verify updated Final Boss and Guardian nameplate icons while retaining Boss and Elite icons.
- [ ] Test Dial and Dot Counter.
- [ ] Test Run Tracker in Original and Reborn.
- [ ] Test Run Tracker in Campaign and Endless.
- [ ] Test Reborn Run History talent serialization, hub-point totals, and rendered icons.
- [ ] Verify action-bar cooldowns against live spell data.
- [ ] Verify Reborn racial cooldown behavior, including casts and pause/resume.

## D. Notifications and Configuration

- [ ] Verify Banners in both variants.
- [ ] Test guardian spawn and death notifications in both variants.
- [ ] Verify Reborn Guardian defeat names after delayed and simultaneous lair updates.
- [ ] Test Reborn banner categories individually.
- [ ] Test cache notification behavior.
- [ ] Verify native notification suppression.
- [ ] Verify live preview updates.
- [ ] Test Settings Import/Export in both Original and Reborn, including a complete export/import round trip.
- [ ] Test profile creation, selection, update, deletion, and persistence independently in Original and Reborn.
- [ ] Verify first-install defaults, including all Range Indicator options.
- [ ] Verify all banner settings.
- [ ] Verify global font and explicit font selection.
- [ ] Verify Fritz Quadrata default behavior.
- [ ] Verify Chinese/Japanese font fallback.
- [ ] Verify localization.
- [ ] Test the Reborn Dash button, cooldown transitions, and bindings.
- [ ] Visually test the Reborn Spectator Panel styling.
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
- [ ] Verify Reborn Gameplay banner classification, category tooltip, and localized options.
- [ ] Test the Reborn Amplified damage breakdown view and its data population.
- [ ] Verify Reborn Tracker middle-row group centering with optional elements visible and hidden; confirm Live Preview matches.
- [ ] Confirm retained SurvivorPlates portal-transition HP lookup behavior remains intact; do not reintroduce the rolled-back fallback-projection experiment.
- [ ] Verify Original and Reborn spell-per-class catalogues, range pills, class icons, and scroll behavior.
- [ ] Verify Reborn Character Pane and Jewelry, including class-specific legendary amulets.
- [ ] Verify Monk, Death Knight, and Demon Hunter cursor artwork at Large, Medium, and Small sizes.
- [ ] Verify Spoils button behavior and TOC load registration.
- [ ] Verify Reborn End Run Prompt styling and TOC load registration.
- [ ] Verify Original and Reborn Range Indicator marker placement and range behavior.
- [ ] Test Elite position-based projection for onscreen/offscreen behavior; same-named Elite/Guardian classification remains unresolved.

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


### Milestone — Reborn UI, Run History, and Utility Features

**Date:** November 23–27, 2026
**Commit:** Pending; local changes have not yet been committed.

**Objective:**
- Extend the unified addon with additional Reborn-specific UI, data, and quality-of-life support while preserving Original behavior.

**Changes:**
- Added Reborn Run History talent catalogue, serialization, and rendering.
- Added Reborn racial/passive snapshot handling.
- Added the custom Dash button and Spectator Panel styling.
- Improved Reborn chat layout and filtering.
- Added Reborn jump counting.
- Expanded Guardian banner name tracking and localized wording.
- Refined Build List, Run Tracker previews, nameplate debuff layout, Loot Log validation, and TOC registration.

**Testing:**
- Original: Source review performed; a full clean in-game regression pass remains outstanding.
- Reborn: Source review performed; Guardian arrival has previously been observed working. Guardian defeat and the new UI modules still require in-game verification.
- Syntax/runtime status: Do not infer full-file syntax or runtime success from the source review alone.

**Follow-up:**
- Complete the outstanding in-game checks listed in Section 6 and Section 7.
- Review the final staged diff and update this log with actual test results before release.
- Commit and push locally only after final review; no repository changes have been made by the assistant.


### Milestone — Expanded Reborn Support and Reference Data

**Date:** November 28–December 3, 2026
**Commit:** Pending; local changes have not been committed.

**Objective:**
- Continue adapting SurvivorUI for Reborn while keeping Original-specific data and behavior separate.

**Changes:**
- Added Reborn Character Pane and Jewelry data modules.
- Added separate Original and Reborn spell-per-class catalogues and Original JSON reference data.
- Added Monk, Death Knight, and Demon Hunter cursor assets.
- Added Spoils button module.
- Continued work across Build List, chat filtering, Loot Log, Range Indicator, minimap, meter, mover, Run History, nameplates, and core integration.
- Added Reborn reference-data localization files and updated data snapshots/documentation.

**Testing:**
- The local changes have been reviewed and iterated during development, but the full cross-game regression checks listed above remain outstanding.

**Follow-up:**
- Finish the targeted in-game checks, review the staged diff, and then commit/push locally after confirming the remote is still synchronized.


### Milestone — Configuration Management, New-Install Defaults, and Rift Boss API Update

**Date:** December 8, 2026
**Commit:** Pending; the latest confirmed push remains `f8e1761`.

**Objective:**
- Complete configuration-management features and adapt Reborn Rift boss identification to the updated API.

**Changes:**
- Added settings import/export as a dedicated module, with an allowlisted version-1 package format and import validation.
- Added Original/Reborn-specific configuration profiles, including Default and up to three custom profiles per edition.
- Fixed profile-list refresh after reload.
- Changed first-install defaults for Kill Pace, Jewelry Collection, White Outline, and Chat Panel font size.
- Updated Reborn Rift boss identification to use the `riftBoss` world-anchor field.
- Recorded the planned additive release attribution for `jiminee`, retaining the original author's attribution and source.

**Files affected:**
- `SurvivorUI/ImportExport.lua`
- `SurvivorUI/Profiles.lua`
- `SurvivorUI/Options.lua`
- `SurvivorUI/SurvivorUI.lua`
- `SurvivorUI/SurvivorUI.toc`
- `SurvivorPlates/SurvivorPlates.lua`
- Related localization and configuration files.

**Testing:**
- Reborn Rift boss identification: user-confirmed working in-game.
- Profile list refresh after reload: user-confirmed working.
- Settings import/export: source integration reviewed; complete in-game round trip remains outstanding.
- New-install defaults: the four listed defaults were changed; Range Indicator defaults remain to be verified.

**Follow-up:**
- Verify Range Indicator defaults in source.
- Complete settings import/export round-trip testing.
- Perform the outstanding Original and Reborn regression checks.
- Implement release attribution without removing original author/source credits.
- Review local Git status and staged changes before the next user-performed push.


### Milestone — v2.0.1 Reborn Minimap Pin Sizing and Elite Projection

**Date:** December 14, 2026
**Commit:** 1332831
**Release:** Published as v2.0.1.

**Changes:**
- Published the tested Chest/Rift shared sizing and Live Preview synchronization, Party pin sizing, Downed Player handling, Rift visibility/artwork refinements, and Elite position-based projection documented in Section 4.42.

**Testing:**
- The user confirmed the Chest/Rift sizing and Live Preview behavior.
- The user tested the broader MapPins/Options candidate changes and Elite projection.
- A complete Original/Reborn regression pass was not claimed.

**Follow-up:**
- Same-named Elite/Guardian classification remains unresolved.
- The user performs all Git operations and release publication.


### Milestone — v3.0.0 Reborn Features and Reference Data

**Date:** December 14–16, 2026
**Release:** Published as v3.0.0 (commit `035f0c6`).

**Changes:**
- Added Reborn Toasts, Loot Log trophy tracking, event-currency header display, Volcanic affix support, and associated options and import/export settings.
- Updated Reborn JSON reference data and generated spell/jewelry data.
- Corrected the Druid jewelry spell list and confirmed the 30-record-per-run Loot Log cap.
- See Section 4.43 for the detailed change and verification record.

**Testing:**
- Data and integration checks are recorded in Section 4.43.
- No complete Original/Reborn regression pass is claimed.
- Full Lua code-level review and Original compatibility audit were excluded at the user's direction.

**Follow-up:**
- Verify local artwork and working-tree contents.
- Complete remaining targeted in-game checks and release packaging.
- The user performs all Git operations and publishes the release.


### Milestone — v3.2.0 Reborn Data, UI, Map Pins, and Nameplate Fixes

**Date:** December 19–21, 2026
**Commit:** `de7181d`.
**Release:** Published as v3.2.0.

**Objective:**
- Update Reborn support to game patch 0.8.25 and complete the current interface/nameplate refinements while preserving Original behavior.

**Changes:**
- Updated the selected Reborn JSON reference snapshot to 0.8.25.
- Updated Reborn options, interface modules, MapPins/WorldMarks, and import/export support.
- Added Reborn boss-portal pin artwork.
- Updated Russian and Simplified Chinese translations alongside relevant interface changes.
- Corrected native nameplate text restoration when SurvivorPlates is switched off while native nameplates are enabled.

**Files affected:**
- The candidate file inventory is recorded in Section 4.45.

**Testing:**
- User reviewed the local changes in VS Code.
- git diff --check returned clean after a whitespace correction.
- Native nameplate handoff behavior was confirmed working in-game on December 21.
- Complete cross-edition regression, full Lua syntax validation, BLP internal validation, and final ZIP verification are not claimed.

**Follow-up:**
- The v3.2.0 release is complete; subsequent candidate work is tracked in Sections 4.46 and 4.47.
- User performs all Git operations and publishes the release.


### Milestone — Reborn Minimap Icons, World Marks, and UI Refinements

**Date:** December 9–12, 2026
**Release:** Included in v2.0.0, published December 13, 2026.

**Objective:**
- Complete a coordinated visual and usability pass for Reborn markers and prompts, and correct Target debuff resizing behavior ahead of the v2.0.0 release.

**Changes:**
- Added a coordinated set of Reborn minimap pin and ping icons for important enemies, objectives, chests, portals, and player states.
- Added minimap category controls and refined icon masking/flicker behavior.
- Expanded Reborn World Marks for enemy classifications, Guardian Lair states, and chest types; improved off-screen arrows and marker placement.
- Updated nameplate Final Boss and Guardian icon artwork while retaining the existing Boss and Elite identities.
- Localized the new and revised marker/icon settings in Russian and Simplified Chinese.
- Added Reborn End Run Prompt styling consistent with the addon's existing visual design.
- Fixed Target debuff sizing so the size control changes the debuff display rather than the Target or Player Frame; reviewed related Options cleanup.

**Files affected:**
- Minimap icon assets and related minimap/options code.
- `SurvivorUI/WorldMarks.lua` and related localization files.
- `SurvivorPlates/SurvivorPlates.lua`.
- `SurvivorUI/EndRunPrompt.lua` and TOC registration.
- `EditCard.lua`, `Options.lua`, `Mover.lua`, and `SurvivorUI.lua` for Target debuff sizing.

**Testing:**
- World Mark functionality was exercised in-game during development.
- The End Run Prompt styling was tested in-game and confirmed working.
- Target debuff sizing was tested through multiple iterations; the final Options cleanup was reviewed after the updated files were supplied.
- A complete Original/Reborn release regression pass remains outstanding.

**Follow-up:**
- Complete the targeted checks in Section 7, especially minimap icon/category behavior, World Marks, nameplate icons, and Target debuff sizing.
- Confirm all new assets and modules are included in the release package and TOC as applicable.
- v2.0.0 was subsequently published on December 13, 2026 (commit `092e71b7e72caf3142587f85153479edd377b0f0`).
- Follow-up minimap sizing/visibility and Elite projection work is tracked separately in Section 4.42 for v2.0.1.
- The user alone performs all Git operations and publishes releases.

---

# 9. Useful Git Commands

Run these commands from the repository directory.

Check current branch and working tree:

```bash
git status --short
```

Review recent commits:

```bash
git --no-pager log --oneline --graph --decorate -12
```

Review changed files:

```bash
git --no-pager diff --stat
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
git add <intended-paths>
git diff --cached --check
git --no-pager diff --cached --name-status
git status --short
# Stage only after documentation, release notes, package verification, and final review.
# The user performs the commit and push after confirming the staged scope.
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
