-- Survivor UI - Copyright (C) 2026 jiminee - GPL-3.0
-- Reborn development: jiminee.
-- Unified source: https://github.com/jiminee/survivor-ui-unified
-- Survivor UI: Portable settings packages: approved fields, serialization, validation and import.

if SurvivorUI_Standby then return end

-- Version 1 is the first released package format. Keep this in step with the
-- header written below and the version accepted by the importer.
local EXPORT_VERSION = 1

-- Build a lookup set from a readable list of approved field names.
-- string.gfind is retained for compatibility with the game's Lua version.
local function ExportApprovedSet(names)
	local approved = {}
	for name in string.gfind(names, "%S+") do
		approved[name] = true
	end
	return approved
end

-- Only explicitly approved SurvivorUI settings are exported. New saved
-- variables are not included automatically.
local EXPORT_UI_FIELDS = ExportApprovedSet([[
accent barLock
bannersAchievement bannersBoss bannersFont bannersGuardian bannersHold
bannersLayout bannersLoot bannersParty bannersTextSize bannersUseGlobalFont
bannersRebornElite bannersRebornGuardian bannersRebornBoss
bannersRebornRift bannersRebornCurse bannersRebornGameplay
bannersRebornRunes bannersRebornRunUpdates bannersRebornRunEvents
bannersRebornParty bannersRebornOther
toastsEnabled toastsLoot toastsAchievements toastsTrophies toastsLootOpacity toastsScale toastsIconSize
toastsTextSize toastsDuration toastsMaximum toastsSpacing
toastsTrophyOpacity toastsTrophyBorder toastsTrophyColor
toastsAchievementOpacity toastsAchievementBorder toastsAchievementColor
bossBars bossBarsBosses bossBarsBossHealth bossBarsBossSize bossBarsDebuffAlign
bossBarsDebuffMost bossBarsDebuffOrder bossBarsDebuffSize bossBarsDebuffs
bossBarsEliteHealth bossBarsEliteSize bossBarsElites bossBarsFriends
bossBarsGuardianHealth bossBarsGuardianSize bossBarsGuardians
bossBarsMineFirst bossBarsMost bossHealth
bossBarsRiftBosses bossBarsRiftBossHealth bossBarsRiftBossSize
buildCooldown buildInfoOff buildLasting buildList buildRange buildRank
buildShows buildSymbols gameBuildToo racials romanRanks cardsShow cardsMode
chatSize clock12 coinRain coinSound counterSize counters customBanners
critBox critLines critStats ctIcons ctLayout ctMeterColors ctShort
debuffCounterColor debuffCounterFormat debuffCounterSize
dotCounter fearCounter shoutCounter totemCounter totemCounterColor
totemCounterFormat totemCounterSize features floorHourglass globalFont
guardians guardiansBarArrows guardiansBarHeight guardiansCount
guardiansDocked guardiansFree guardiansNorth guideMapButton heroMarkerColor
hideCharFriendsButtons jewelryMapButton paneStatsStep
historyKeep historyKeepWins historyLongest historyPhotos historyWhich
hover classMarks itemLinks lootBackground lootLines lootLinesReborn lootLog
jewelry jewelryColor jewelryEmpty jewelryNames jewelryRank jewelrySlot
jewelryWorn jewelryWithPane jumpRecord jumpRecordHold jumpRecordIcon jumpRecordSize
kitMarks levelUpColor levelUpSparks  leashMinimap leashReset leashWake leashWarn
linkFrames mapButtonColors mapButtonGap mapButtonOrder mapButtonSize mapButtonWay
markCounter markPartyIcons
meter meterFold meterFoldUnder meterRanks meterView meterWindows
minimapClock moveKey noBackgrounds noBackgroundsOff
noGameBosses noGameBuild noGameClock noGameDash noGameFlag
noGameLevels noGameLoot noGameMeter noGameNameplates noGameRevive noGameTally
nowMeter nowMeterLines nowMeterMode nowMeterWidth
numberFont numberFontSize optionsAdvanced
pace paceBanner paceBannerHold paceClassOnly paceEffects paceMinRuns paceWindow
pieceFonts panelScale partScale partyBuffSide partyBuffs partyDown partyRange perf
pinBosses pinCaches pinCacheSize pinChestRiftSize pinEdge pinElites pinEmpty pinGoblins
pinFollow pinLairSize pinLairs pinParty pinPartySize pinRift pinTimers
playerHealth rangeMinimap rangeSpells rangeWorld recordFxByClass
reviveBar shieldText shortCooldowns
statColors statHidden statOrder statsByClass statsGroupTitles
statsHeader statsHideZero statsInPane statsMode
statsPanel statsPanelSize statsWindowSize summonsPermanent summonsTimers
tally tallyCoinShine tallyLayout tallyPlace tallySplit coinShineSplit
targetHealth timeZone tooltipSize
tracker trackerAffixWords trackerAffixes trackerApart trackerCoin
trackerCoinShine trackerCompact trackerDialAffixes trackerDialCompass
trackerDialDifficulty trackerDialRing trackerDialYards trackerDifficulty
trackerElites trackerElitesHide trackerElitesMax trackerHealth
trackerHealthLook trackerLineUp trackerLook trackerTagWords trackerTags
trackerTagsCentered trackerTitle worldTreasureGoblins
xpBar xpBarEta xpBarLuck xpBarOddsLook xpBarOddsSide xpBarRate xpBarRibbon
characterLeft characterTop rebornCharacterPaneLeft rebornCharacterPaneTop
chatLeft chatBottom chatWidth chatHeight critsLeft critsTop critsBottom
dashButtonBottom dashButtonLeft guardiansLeft guardiansTop
mapRight mapTop mapButtonX mapButtonY nowMeterLeft nowMeterTop
playerLeft playerTop recordLeft recordTop rowX rowY runLeft runTop runBottom
shardsX shardsTop statsLeft statsTop tallyLeft tallyTop tallyX
targetLeft targetTop tipRight tipBottom trackerRight trackerTop
xpBarX xpBarTop meterRight meterBottom bossLeft bossTop
lootLeft lootTop wornLeft wornTop buildLeft buildTop
buffsLeft buffsBottom targetDebuffsLeft targetDebuffsBottom
dealtLeft dealtTop critLeft critTop takenLeft takenTop healLeft healTop
jumpRecordTop jumpRecordX levelUpTop levelUpX reviveTop reviveX partyBottom
summonsBottom summonsLeft
]])

-- These settings describe panel positions, dimensions, and arrangements.
-- A normal settings import leaves them untouched; Load Settings & Layout
-- restores them along with the rest of the configuration.
local EXPORT_UI_LAYOUT_FIELDS = ExportApprovedSet([[
rowX rowY runLeft runTop runBottom trackerRight trackerTop meterRight meterBottom
bossLeft bossTop lootLeft lootTop toastsLeft toastsBottom wornLeft wornTop
chatLeft chatBottom chatWidth chatHeight mapRight mapTop tipRight tipBottom
critsLeft critTop critsTop critsBottom buildLeft buildTop buffsLeft buffsBottom
tallyLeft tallyX tallyTop playerLeft playerTop targetLeft targetTop
targetDebuffsLeft targetDebuffsBottom guardiansLeft guardiansTop
recordLeft recordTop dealtLeft dealtTop critLeft critTop takenLeft takenTop
healLeft healTop mapButtonX mapButtonY xpBarX xpBarTop shardsX shardsTop
nowMeterLeft nowMeterTop nowMeterWidth nowMeterLines meterWindows
panelScale partScale statsPanelSize statsWindowSize
dashButtonBottom dashButtonLeft jumpRecordTop jumpRecordX
levelUpTop levelUpX reviveTop reviveX partyBottom summonsBottom summonsLeft
]])

-- SurvivorPlates is part of the SurvivorUI configuration, even though it has
-- its own SavedVariables table and addon folder.
-- The package can also carry Overlapping, which is a native game CVar
-- rather than a SurvivorPlates SavedVariable.
local EXPORT_PLATE_PACKAGE_FIELDS = ExportApprovedSet([[
hidden show scale names targetPlate insideDebuffs ccMark clickThrough
overlapping
]])

-- SurvivorPlates SavedVariables only. Native CVars such as Overlapping
-- are handled separately and must not be stored in this table.
local EXPORT_PLATES_FIELDS = ExportApprovedSet([[
hidden show scale names targetPlate insideDebuffs ccMark clickThrough
]])

-- Only real plate categories are portable. The obsolete companion field and
-- old migration fields are deliberately excluded.
local EXPORT_PLATE_SHOW_FIELDS = ExportApprovedSet([[
normal elite goblin guardian rift boss pet totem party
]])

-- Copy only approved fields, leaving the live saved variables untouched.
local function ExportApprovedSettings(source, approved)
	local settings = {}

	if type(source) ~= "table" then
		return settings
	end

	for key, value in pairs(source) do
		if approved[key] then
			settings[key] = value
		end
	end

	return settings
end

-- Filter SurvivorPlates' nested visibility table separately.
local function ExportPlateSettings(source)
	local settings = ExportApprovedSettings(source, EXPORT_PLATES_FIELDS)

	if type(settings.show) == "table" then
		settings.show = ExportApprovedSettings(
			settings.show, EXPORT_PLATE_SHOW_FIELDS
		)
	end

	return settings
end

-- Encode strings as hexadecimal so delimiters and arbitrary text cannot
-- interfere with the package's semicolon-separated token format.
local function ExportHex(value)
	local encoded = {}
	for index = 1, string.len(value) do
		encoded[index] = string.format("%02X", string.byte(value, index))
	end
	return table.concat(encoded)
end

local function ImportError(message)
    if SurvivorUI_T then
        message = SurvivorUI_T(message)
    end
    error(message, 0)
end

-- Translate a message before inserting its variable values.
-- Fixed arguments avoid varargs syntax unsupported by the Original client.
local function ImportErrorF(template, value1, value2)
    local message = SurvivorUI_TF
        and SurvivorUI_TF(template, value1, value2)
        or template
    error(message, 0)
end

-- Serialize only strings, numbers, booleans and tables. Tables are guarded
-- against cycles and excessive nesting. Pasted Lua is never executed.
local function ExportValue(value, tokens, seen, depth)
	depth = depth or 0

	if depth > 12 then
		ImportError("Settings contain tables nested too deeply.")
	end

	local kind = type(value)

	if kind == "string" then
		table.insert(tokens, "S" .. ExportHex(value))
	elseif kind == "number" then
		if value ~= value or value - value ~= 0 then
			ImportError("Settings contain an invalid number.")
		end
		table.insert(tokens, "N" .. string.format("%.17g", value))
	elseif kind == "boolean" then
		table.insert(tokens, value and "B1" or "B0")
	elseif kind == "table" then
		if seen[value] then
			ImportError("Settings contain a circular table reference.")
		end

		seen[value] = true

		local count = 0
		for key in pairs(value) do
			local keyType = type(key)
			if keyType ~= "string" and keyType ~= "number" then
				ImportError("Settings contain an unsupported table key.")
			end
			count = count + 1
		end

		table.insert(tokens, "T" .. count)

		for key, entry in pairs(value) do
			ExportValue(key, tokens, seen, depth + 1)
			ExportValue(entry, tokens, seen, depth + 1)
		end

		table.insert(tokens, "E")
		seen[value] = nil
	else
		ImportErrorF("Settings contain an unsupported value type: {1}", kind)
	end
end

-- Public entry point used by Options.lua.
function SurvivorUI_ExportSettingsPackage()
	local settings = {
		ui = ExportApprovedSettings(SurvivorUIDB, EXPORT_UI_FIELDS),
		plates = ExportPlateSettings(SurvivorPlatesDB),
	}
	if SurvivorUI_IsReborn() and type(AZS_Setting) == "function" then settings.ui.autoSkipJewels = AZS_Setting("autoSkipJewels") == true end

	-- Reborn-only Toast settings and placement never travel in Original packages.
	if not SurvivorUI_IsReborn() then
		settings.ui.worldTreasureGoblins = nil
		settings.ui.pinGoblins = nil
		settings.ui.jewelryMapButton = nil
		for _, key in ipairs({ "toastsEnabled", "toastsLoot", "toastsAchievements", "toastsTrophies", "toastsLootOpacity", "toastsScale",
			"toastsIconSize", "toastsTextSize", "toastsDuration", "toastsMaximum", "toastsSpacing",
			"toastsTrophyOpacity", "toastsTrophyBorder", "toastsTrophyColor",
			"toastsAchievementOpacity", "toastsAchievementBorder", "toastsAchievementColor",
			"toastsLeft", "toastsBottom" }) do settings.ui[key] = nil end
	end

    -- Save the native Overlapping choice separately from SurvivorPlatesDB.
    if type(SurvivorPlates_OverlapSettingThere) == "function"
        and SurvivorPlates_OverlapSettingThere()
        and type(SurvivorPlates_Overlapping) == "function" then
        settings.plates.overlapping = SurvivorPlates_Overlapping()
    end

	local tokens = {}
	ExportValue(settings, tokens, {}, 0)

	local reborn = SurvivorUI_IsReborn()
	local edition = reborn and "reborn" or "original"
	local header = "SURVIVORUI_SETTINGS:" .. EXPORT_VERSION .. ":" .. edition

	return header .. ";" .. table.concat(tokens, ";")
end

------------------------------------------------------------------------------
-- Import: parse the package as data, validate every field, then replace only
-- the approved settings after the user confirms. No pasted text is executed.

local MAX_PACKAGE_LENGTH = 500000
local MAX_TOKENS = 50000
local MAX_TABLE_ENTRIES = 10000
local MAX_DEPTH = 12

local function IsFiniteNumber(value)
	return type(value) == "number" and value == value
		and value ~= math.huge and value ~= -math.huge
end

-- Split on semicolons without silently accepting empty or missing tokens.
local function ImportTokens(package)
	if type(package) ~= "string" then
		ImportError("Paste a settings package first.")
	end
	if string.len(package) == 0 then
		ImportError("Paste a settings package first.")
	end
	if string.len(package) > MAX_PACKAGE_LENGTH then
		ImportError("The settings package is too large.")
	end

	local tokens, position = {}, 1
	while position <= string.len(package) do
		local delimiter = string.find(package, ";", position, true)
		local finish = delimiter and (delimiter - 1) or string.len(package)
		local token = string.sub(package, position, finish)
		token = string.gsub(token, "^%s*(.-)%s*$", "%1")
		if token == "" then
			ImportError("The package contains an empty token.")
		end
		table.insert(tokens, token)
		if table.getn(tokens) > MAX_TOKENS then
			ImportError("The settings package contains too many values.")
		end
		if not delimiter then
			break
		end
		position = delimiter + 1
		if position > string.len(package) then
			ImportError("The package ends with an incomplete token.")
		end
	end
	return tokens
end

local function ImportHex(value)
	if math.mod(string.len(value), 2) ~= 0 then
		ImportError("A string in the package has invalid hexadecimal data.")
	end
	local decoded = {}
	for index = 1, string.len(value), 2 do
		local pair = string.sub(value, index, index + 1)
		if not string.find(pair, "^[%x][%x]$") then
			ImportError("A string in the package has invalid hexadecimal data.")
		end
		decoded[table.getn(decoded) + 1] = string.char(tonumber(pair, 16))
	end
	return table.concat(decoded)
end

local function ParseImportNumber(value)
	local raw = string.sub(value, 2)
	if raw == "" or not string.find(raw, "^[-+]?[%d%.]+[eE]?[-+]?%d*$") then
		ImportError("The package contains an invalid number.")
	end
	local number = tonumber(raw)
	if not IsFiniteNumber(number) then
		ImportError("The package contains an invalid number.")
	end
	return number
end

local function ParseImportValue(tokens, cursor, depth)
	depth = depth or 0
	if depth > MAX_DEPTH then
		ImportError("The package contains tables nested too deeply.")
	end

	local token = tokens[cursor.position]
	if not token then
		ImportError("The package ended before all values were read.")
	end
	cursor.position = cursor.position + 1

	local kind = string.sub(token, 1, 1)
	local value = string.sub(token, 2)

	if kind == "S" then
		return ImportHex(value)
	elseif kind == "N" then
		return ParseImportNumber(token)
	elseif token == "B1" then
		return true
	elseif token == "B0" then
		return false
	elseif kind == "T" then
		if value == "" or not string.find(value, "^%d+$") then
			ImportError("The package contains an invalid table length.")
		end
		local count = tonumber(value)
		if not count or count > MAX_TABLE_ENTRIES then
			ImportError("A table in the package is too large.")
		end

		local result = {}
		for index = 1, count do
			local key = ParseImportValue(tokens, cursor, depth + 1)
			local entry = ParseImportValue(tokens, cursor, depth + 1)
			local keyType = type(key)
			if keyType ~= "string" and keyType ~= "number" then
				ImportError("The package contains an unsupported table key.")
			end
			if keyType == "number" and not IsFiniteNumber(key) then
				ImportError("The package contains an invalid table key.")
			end
			if result[key] ~= nil then
				ImportError("The package contains a duplicate table key.")
			end
			result[key] = entry
		end

		if tokens[cursor.position] ~= "E" then
			ImportError("A table in the package is missing its end marker.")
		end
		cursor.position = cursor.position + 1
		return result
	end

	ImportError("The package contains an unknown value type.")
end

local function ValidateSettingsMap(settings, approved, label)
	if type(settings) ~= "table" then
		ImportErrorF("The package's {1} section is not a table.", label)
	end
	local count = 0
	for key in pairs(settings) do
		if type(key) ~= "string" or not approved[key] then
			ImportErrorF("The package contains an unapproved {1} setting: {2}", label, tostring(key))
		end
		count = count + 1
	end
	return count
end

local function ParseSettingsPackage(package)
	local tokens = ImportTokens(package)
	local header = tokens[1]
	local version, edition
	if header then
		local first, last, versionText, editionText = string.find(
			header, "^SURVIVORUI_SETTINGS:(%d+):([%a]+)$"
		)
		if first then
			version = tonumber(versionText)
			edition = editionText
		end
	end
	if not version then
		ImportError("This is not a SurvivorUI settings package.")
	end
	if version ~= EXPORT_VERSION then
		ImportError("This settings package uses an unsupported version.")
	end

	local reborn = SurvivorUI_IsReborn()
	local currentEdition = reborn and "reborn" or "original"
	if edition ~= "original" and edition ~= "reborn" then
		ImportError("The package has an unknown game edition.")
	end
	if edition ~= currentEdition then
        ImportErrorF("This package was exported from {1}, but this game is {2}.",
            edition, currentEdition)
	end

	local cursor = { position = 2 }
	local settings = ParseImportValue(tokens, cursor, 0)
	if cursor.position <= table.getn(tokens) then
		ImportError("The package contains extra data after its settings.")
	end
	if type(settings) ~= "table" then
		ImportError("The package's root value is not a table.")
	end
	if settings.ui == nil or settings.plates == nil then
		ImportError("The package must contain both SurvivorUI and SurvivorPlates settings.")
	end
	for key in pairs(settings) do
		if key ~= "ui" and key ~= "plates" then
			ImportError("The package contains an unknown settings section.")
		end
	end

	if not reborn and type(settings.ui) == "table" then
		if settings.ui.autoSkipJewels ~= nil or settings.ui.jewelryMapButton ~= nil then ImportError("Auto-Skip Jewelry Upgrades is only supported in Reborn.") end
		if settings.ui.worldTreasureGoblins ~= nil then
			ImportError("Treasure Goblin markers are only supported in Reborn.")
		end
		if settings.ui.pinGoblins ~= nil then
			ImportError("Treasure Goblin minimap pins are only supported in Reborn.")
		end
		for _, key in ipairs({ "toastsEnabled", "toastsLoot", "toastsAchievements", "toastsTrophies", "toastsLootOpacity", "toastsScale",
			"toastsIconSize", "toastsTextSize", "toastsDuration", "toastsMaximum", "toastsSpacing",
			"toastsTrophyOpacity", "toastsTrophyBorder", "toastsTrophyColor",
			"toastsAchievementOpacity", "toastsAchievementBorder", "toastsAchievementColor",
			"toastsLeft", "toastsBottom" }) do
			if settings.ui[key] ~= nil then ImportError("Toasts settings are only supported in Reborn.") end
		end
	end
	local approvedUI = {}
	for key in pairs(EXPORT_UI_FIELDS) do approvedUI[key] = true end
	if reborn then approvedUI.autoSkipJewels = true end
	local uiCount = ValidateSettingsMap(settings.ui, approvedUI, "SurvivorUI")
	if settings.ui.autoSkipJewels ~= nil and type(settings.ui.autoSkipJewels) ~= "boolean" then ImportError("Auto-Skip Jewelry Upgrades must be true or false.") end
	local plateCount = ValidateSettingsMap(settings.plates, EXPORT_PLATE_PACKAGE_FIELDS, "SurvivorPlates")
    if settings.plates.overlapping ~= nil
        and type(settings.plates.overlapping) ~= "boolean" then
        ImportError("The Overlapping setting must be true or false.")
    end
	if settings.plates.show ~= nil then
		ValidateSettingsMap(settings.plates.show, EXPORT_PLATE_SHOW_FIELDS, "SurvivorPlates visibility")
	end

	return settings, uiCount, plateCount, edition
end

-- Compare nested settings without changing either table.
local function SettingsEqual(first, second)
	if first == second then
		return true
	end

	if type(first) ~= type(second) then
		return false
	end

	if type(first) ~= "table" then
		return false
	end

	for key, value in pairs(first) do
		if not SettingsEqual(value, second[key]) then
			return false
		end
	end

	for key, value in pairs(second) do
		if not SettingsEqual(value, first[key]) then
			return false
		end
	end

	return true
end

-- Count changed approved settings, including settings that will be cleared.
local function CountChangedSettings(current, incoming, approved)
	local count = 0

	if type(current) ~= "table" then
		current = {}
	end

	for key in pairs(approved) do
		if not SettingsEqual(current[key], incoming[key]) then
			count = count + 1
		end
	end

	return count
end

-- Count only the settings selected for this import.
-- Layout fields are counted only when the user chooses Load Settings & Layout.
local function CountChangedUISettings(current, incoming, includeLayout)
	if type(current) ~= "table" then
		current = {}
	end

	local count = 0
	for key in pairs(EXPORT_UI_FIELDS) do
		if includeLayout or not EXPORT_UI_LAYOUT_FIELDS[key] then
			if not SettingsEqual(current[key], incoming[key]) then
				count = count + 1
			end
		end
	end

	return count
end

-- SurvivorPlates visibility categories are counted individually.
local function CountChangedPlateSettings(current, incoming)
	if type(current) ~= "table" then
		current = {}
	end
	if type(incoming) ~= "table" then
		incoming = {}
	end

	local count = CountChangedSettings(
		current, incoming, EXPORT_PLATES_FIELDS
	)

	local currentShow = current.show
	local incomingShow = incoming.show

	count = count - (not SettingsEqual(currentShow, incomingShow) and 1 or 0)

	count = count + CountChangedSettings(
		currentShow, incomingShow, EXPORT_PLATE_SHOW_FIELDS
	)

    -- Count Overlapping separately: it is a native CVar, not a SavedVariable.
    if incoming.overlapping ~= nil
        and type(SurvivorPlates_Overlapping) == "function"
        and type(SurvivorPlates_OverlapSettingThere) == "function"
        and SurvivorPlates_OverlapSettingThere()
        and SurvivorPlates_Overlapping() ~= incoming.overlapping then
        count = count + 1
    end

	return count
end

-- Validate without changing any SavedVariables. Options uses the counts in
-- its confirmation prompt so the user knows what the package will replace.
function SurvivorUI_ValidateSettingsPackage(package, includeLayout)
	includeLayout = includeLayout == true
	local ok, settings = pcall(ParseSettingsPackage, package)
	if not ok then
		return nil, tostring(settings)
	end

    local uiChanges = CountChangedUISettings(
        SurvivorUIDB, settings.ui, includeLayout
    )
	if settings.ui.autoSkipJewels ~= nil and type(AZS_Setting) == "function"
		and AZS_Setting("autoSkipJewels") ~= settings.ui.autoSkipJewels then
		uiChanges = uiChanges + 1
	end

	local plateChanges = CountChangedPlateSettings(
		SurvivorPlatesDB, settings.plates
	)

	return true, uiChanges, plateChanges
end

local function ReplaceApprovedSettings(target, incoming, approved)
	if type(target) ~= "table" then
		target = {}
	end
	for key in pairs(approved) do
		target[key] = nil
	end
	for key, value in pairs(incoming) do
		target[key] = value
	end
	return target
end

-- Replace only the selected SurvivorUI settings. A normal import preserves
-- every current layout field, while a full layout import replaces them too.
local function ReplaceImportedUISettings(target, incoming, includeLayout)
	if type(target) ~= "table" then
		target = {}
	end

	for key in pairs(EXPORT_UI_FIELDS) do
		if includeLayout or not EXPORT_UI_LAYOUT_FIELDS[key] then
			target[key] = nil
		end
	end

	for key, value in pairs(incoming) do
		if includeLayout or not EXPORT_UI_LAYOUT_FIELDS[key] then
			target[key] = value
		end
	end

	return target
end

-- Apply only after the complete package has parsed and passed validation.
-- The nested SurvivorPlates visibility allowlist is reset independently so
-- excluded/legacy categories in that table are left alone.
function SurvivorUI_ImportSettingsPackage(package, includeLayout)
	includeLayout = includeLayout == true
	local ok, settings = pcall(ParseSettingsPackage, package)
	if not ok then
		return nil, tostring(settings)
	end

    local uiChanges = CountChangedUISettings(SurvivorUIDB, settings.ui, includeLayout)
	if settings.ui.autoSkipJewels ~= nil and type(AZS_Setting) == "function" and AZS_Setting("autoSkipJewels") ~= settings.ui.autoSkipJewels then uiChanges = uiChanges + 1 end
	local plateChanges = CountChangedPlateSettings(SurvivorPlatesDB, settings.plates)
    local ui = ReplaceImportedUISettings(SurvivorUIDB, settings.ui, includeLayout)
	local importedAutoSkipJewels = settings.ui.autoSkipJewels
	ui.autoSkipJewels = nil
	local plates = SurvivorPlatesDB
	if type(plates) ~= "table" then plates = {} end

	for key in pairs(EXPORT_PLATES_FIELDS) do
		if key ~= "show" then
			plates[key] = nil
		end
	end
    for key, value in pairs(settings.plates) do
        if key ~= "show" and key ~= "overlapping" then
            plates[key] = value
        end
    end

	local currentShow = plates.show
	if type(currentShow) ~= "table" then currentShow = {} end
	for key in pairs(EXPORT_PLATE_SHOW_FIELDS) do
		currentShow[key] = nil
	end
	if type(settings.plates.show) == "table" then
		for key, value in pairs(settings.plates.show) do
			currentShow[key] = value
		end
	end
	plates.show = currentShow

	SurvivorUIDB = ui
	SurvivorPlatesDB = plates
	if importedAutoSkipJewels ~= nil and SurvivorUI_IsReborn() and type(AZS_SetSetting) == "function" and type(AZS_ApplyUpgradeSettings) == "function" then
		AZS_SetSetting("autoSkipJewels", importedAutoSkipJewels)
		AZS_ApplyUpgradeSettings()
	end
    -- Apply the native Overlapping choice when the package contains it.
    -- Older packages omit this field and leave the current choice unchanged.
    if settings.plates.overlapping ~= nil
        and type(SurvivorPlates_SetOverlapping) == "function" then
        SurvivorPlates_SetOverlapping(settings.plates.overlapping)
    end
	return true, uiChanges, plateChanges
end

------------------------------------------------------------------------------
-- Reset every approved configuration field while keeping records, collections
-- and saved profiles. The existing allowlists are the single source of truth
-- for what constitutes a portable user setting.
function SurvivorUI_ResetAllSettings()
	SurvivorUIDB = type(SurvivorUIDB) == "table" and SurvivorUIDB or {}
	for key in pairs(EXPORT_UI_FIELDS) do
		SurvivorUIDB[key] = nil
	end
	-- Clear layout-only approved settings too (including the Toasts positions).
	for key in pairs(EXPORT_UI_LAYOUT_FIELDS) do
		SurvivorUIDB[key] = nil
	end

	SurvivorPlatesDB = type(SurvivorPlatesDB) == "table" and SurvivorPlatesDB or {}
	for key in pairs(EXPORT_PLATES_FIELDS) do
		SurvivorPlatesDB[key] = nil
	end

	-- Apply SurvivorPlates' established first-install defaults now; its
	-- remaining defaults and SurvivorUI's defaults are completed on reload.
	if type(SurvivorPlates_Defaults) == "function" then
		SurvivorPlates_Defaults()
	end
	-- Overlapping is a native game setting, not a SavedVariable.
	if type(SurvivorPlates_SetOverlapping) == "function" then
		SurvivorPlates_SetOverlapping(true)
	end

	if ReloadUI then
		ReloadUI()
	end
	return true
end
