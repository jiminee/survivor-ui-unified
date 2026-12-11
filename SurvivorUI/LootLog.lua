-- Survivor UI - Copyright (C) 2026 morderous - GPL-3.0 - github.com/morderous/survivor-ui
-- Modifications and Reborn development: jiminee.
-- Unified source: https://github.com/jiminee/survivor-ui-unified
-- Survivor UI: loot log.
--
-- A small list of what the run has dropped, newest on top.
-- Original keeps collection status and repeat counts; Reborn keeps each drop separately.
-- Original reads chat loot lines; Reborn uses AZSLOOT as its authoritative source.
--
-- Reborn tooltips use AZSLOOT details and, when uniquely matchable, the richer
-- end-of-run AZSENDITEM record. Hold Alt and drag to move; /sui loot hides it.
-- Its tab in the options: the background behind it, how many lines.
--
-- Original still groups repeated pieces. Reborn keeps every drop as its own
-- row, even when two randomized items share the same name.

if SurvivorUI_Standby then return end

local FLAT = "Interface\\ChatFrame\\ChatFrameBackground"
local FONT_BUMP = SurvivorUI_FONT_BUMP or 0

local WIDTH = 220               -- the rows, as This Run's
local MAX_LINES = 8
local REBORN_DEFAULT_LINES = 10
local REBORN_MAX_LINES = 15

-- The API and generated gear table identify Reborn without changing Original.
local function RebornLootMode()
	return type(AZS_GEAR) == "table"
		or (SurvivorUI_IsReborn() and type(AZS_Fields) == "function")
end

local function Settings()
	SurvivorUIDB = SurvivorUIDB or {}
	if SurvivorUIDB.lootLog == nil then
		SurvivorUIDB.lootLog = true
	end
	return SurvivorUIDB
end

local function RunSeconds()
	if AZS_GetRunTime then
		local seconds = AZS_GetRunTime()
		if seconds then
			return seconds
		end
	end
end

local function Clock(seconds)
	seconds = math.max(0, math.floor(seconds))
	return string.format("%d:%02d", math.floor(seconds / 60), math.mod(seconds, 60))
end

-- Marks as the game writes them: 20, 22.5.
local function Amount(value)
	local whole = math.floor(value + 0.05)
	if math.abs(value - whole) < 0.05 then
		return tostring(whole)
	end
	return string.format("%.1f", value)
end

------------------------------------------------------------------------------
-- The frame, in This Run's manner (RunPanel.lua): a dark box, a gold title,
-- then a row per item, filled with its quality's color in a black edge, its
-- name, count and run-based NEW/DUPE status in white over it.

local ROW_HEIGHT = 18
local BAND_HEIGHT = 20          -- the title's band, as wide as the rows
local TITLE_HEIGHT = BAND_HEIGHT + 4
local TOP = 4                   -- room over the band, and under the last row
local BAND_MIDDLE = -TOP - BAND_HEIGHT / 2
local EPIC = { 0.64, 0.21, 0.93 }

local log = CreateFrame("Frame", "SurvivorUILoot", UIParent)
log:SetWidth(WIDTH + 16)
log:SetHeight(TOP + TITLE_HEIGHT + TOP)
log:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 12, -12)
log:SetBackdrop({ bgFile = FLAT })
-- The left column's shade, This Run's.
log:SetBackdropColor(0.04, 0.04, 0.07, 0.55)
log:SetMovable(true)
log:EnableMouse(true)
log:RegisterForDrag("LeftButton")
log:Hide()

local function SavePlace()
	local settings = Settings()
	settings.lootLeft = math.floor(log:GetLeft() + 0.5)
	settings.lootTop = math.floor(log:GetTop() + 0.5)
end

-- Its first place, the left column's last: under Biggest Crits, or under
-- This Run while the crits are away, or the top left corner with neither
-- (RunPanel.lua). Followed as they come and go, until the list is moved.
local function DefaultPlace(again)
	local crits, run = getglobal("SurvivorUICrits"), getglobal("SurvivorUIRun")
	local under = UIParent
	if crits and crits:IsShown() then
		under = crits
	elseif run and run:IsShown() then
		under = run
	end
	if under == log.under and not again then
		return
	end
	log.under = under
	log:ClearAllPoints()
	if under == UIParent then
		log:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 12, -12)
	else
		log:SetPoint("TOPLEFT", under, "BOTTOMLEFT", 0, -10)
	end
end

log:SetScript("OnDragStart", function() if SurvivorUI_MoveKeyDown() then log:StartMoving() end end)
log:SetScript("OnDragStop", function() log:StopMovingOrSizing() SavePlace() end)

-- The title on a band in the panels' shade, as wide as the rows, the run's
-- marks at its other end.
local band = log:CreateTexture(nil, "BORDER")
band:SetTexture(FLAT)
band:SetVertexColor(0.04, 0.04, 0.07, 0.55)
band:SetPoint("TOPLEFT", log, "TOPLEFT", 8, -TOP)
band:SetPoint("TOPRIGHT", log, "TOPRIGHT", -8, -TOP)
band:SetHeight(BAND_HEIGHT)

log.title = log:CreateFontString(nil, "OVERLAY")
log.title:SetFont(SurvivorUI_FONT, 11 + FONT_BUMP, "OUTLINE")
log.title:SetPoint("LEFT", log, "TOPLEFT", 13, BAND_MIDDLE)
log.title:SetTextColor(1, 0.82, 0)
log.title:SetText(SurvivorUI_T("Loot list"))

log.marks = log:CreateFontString(nil, "OVERLAY")
log.marks:SetFont(SurvivorUI_FONT, 11 + FONT_BUMP, "OUTLINE")
log.marks:SetPoint("RIGHT", log, "TOPLEFT", WIDTH + 3, BAND_MIDDLE)
log.marks:SetTextColor(1, 0.82, 0)

-- Only the marks answer the mouse, so the outline (Hover.lua) sits on them.
local head = CreateFrame("Frame", nil, log)
head:SetPoint("RIGHT", log.marks, "RIGHT", 4, 0)
head:SetHeight(16)
head:SetWidth(20)
head:EnableMouse(true)
head:RegisterForDrag("LeftButton")
head:SetScript("OnDragStart", function() if SurvivorUI_MoveKeyDown() then log:StartMoving() end end)
head:SetScript("OnDragStop", function() log:StopMovingOrSizing() SavePlace() end)

-- Reborn's rows live in a clipped scroll child; Original keeps its old direct
-- row layout and therefore does not gain a scrollbar or different behavior.
local rebornScroll, rebornChild, rebornBar
if RebornLootMode() then
	log:SetWidth(WIDTH + 30)

	rebornScroll = CreateFrame("ScrollFrame", nil, log)
	rebornScroll:SetPoint("TOPLEFT", log, "TOPLEFT", 8, -TOP - TITLE_HEIGHT)
	rebornScroll:SetWidth(WIDTH)
	rebornScroll:SetHeight(ROW_HEIGHT * REBORN_DEFAULT_LINES)
	rebornScroll:EnableMouseWheel(true)

	rebornChild = CreateFrame("Frame", nil, rebornScroll)
	rebornChild:SetWidth(WIDTH)
	rebornChild:SetHeight(ROW_HEIGHT * REBORN_DEFAULT_LINES)
	rebornScroll:SetScrollChild(rebornChild)

	-- A slim vertical slider is the visible scrollbar for long Reborn runs.
	rebornBar = CreateFrame("Slider", nil, log)
	rebornBar:SetPoint("TOPLEFT", log, "TOPLEFT", WIDTH + 14, -TOP - TITLE_HEIGHT)
	rebornBar:SetWidth(8)
	rebornBar:SetHeight(ROW_HEIGHT * REBORN_DEFAULT_LINES)
	rebornBar:SetOrientation("VERTICAL")
	rebornBar:SetMinMaxValues(0, 0)
	rebornBar:SetValueStep(ROW_HEIGHT)
	rebornBar:SetValue(0)
	rebornBar:SetBackdrop({ bgFile = FLAT })
	rebornBar:SetBackdropColor(0.12, 0.12, 0.15, 0.85)
	rebornBar:SetThumbTexture(FLAT)
	local thumb = rebornBar:GetThumbTexture()
	if thumb then
		thumb:SetVertexColor(0.65, 0.72, 0.78, 1)
		thumb:SetWidth(8)
		thumb:SetHeight(24)
	end

	rebornBar:SetScript("OnValueChanged", function()
		rebornScroll:SetVerticalScroll(arg1)
	end)
	rebornScroll:SetScript("OnVerticalScroll", function()
		if rebornBar and math.abs(rebornBar:GetValue() - arg1) > 0.5 then
			rebornBar:SetValue(arg1)
		end
	end)
	rebornScroll:SetScript("OnMouseWheel", function()
		local maximum = math.max(0, rebornChild:GetHeight() - rebornScroll:GetHeight())
		local nextValue = rebornScroll:GetVerticalScroll() - arg1 * ROW_HEIGHT * 3
		rebornScroll:SetVerticalScroll(math.max(0, math.min(maximum, nextValue)))
	end)
end

------------------------------------------------------------------------------
-- The pieces the hero has worn in a run, by name, with their links: the game's
-- loot line names a drop without its details, so its tooltip comes from here
-- once the piece has been worn. Kept for the account, in SurvivorUIDB, since a
-- piece found on one hero is worn on another; a line with a link adds it too.

local function Known()
	local db = Settings()
	db.itemLinks = db.itemLinks or {}
	return db.itemLinks
end

local EVERY_SLOT = { 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19 }
-- The jewelry: neck, rings, trinkets, the only pieces a run changes.
local JEWELRY_SLOTS = { 2, 11, 12, 13, 14 }

local function LearnWorn(slots)
	if not (GetInventoryItemLink and SurvivorUIDB) then
		return
	end
	local known = Known()
	for index = 1, table.getn(slots) do
		local link = GetInventoryItemLink("player", slots[index])
		if link then
			local _, _, item = string.find(link, "|H(item:[%d:%-]+)|h")
			local _, _, name = string.find(link, "%[(.-)%]")
			if item and name then
				known[name] = item
			end
		end
	end
end

-- Every piece once, as the run begins: the gear stays as it is through a run.
-- Then only the jewelry, as it changes.
local learner = CreateFrame("Frame")
learner:RegisterEvent("PLAYER_ENTERING_WORLD")
learner:RegisterEvent("UNIT_INVENTORY_CHANGED")
learner:SetScript("OnEvent", function()
	if event == "PLAYER_ENTERING_WORLD" then
		LearnWorn(EVERY_SLOT)
	elseif arg1 == "player" then
		LearnWorn(JEWELRY_SLOTS)
	end
end)

local entries = {}              -- newest first: { item, name, color, count, drops, new, at }
local earned = { total = 0 }    -- the run's currency, oldest first: { amount, at, when, paid, boss }
-- Reborn has AZS_GEAR; its duplicate-drop currency is gold rather than Marks.
-- Gold messages below also switch this mode on, in case the gear table is late.
local currencyMode = type(AZS_GEAR) == "table" and "gold" or "marks"
local bars = {}

local function Bar(index)
	local bar = bars[index]
	if bar then
		return bar
	end
	-- Reborn rows are children of the scroll frame; Original rows stay on log.
	local parent = (RebornLootMode() and rebornChild) or log
	bar = CreateFrame("Button", nil, parent)
	bar:SetWidth(WIDTH)
	bar:SetHeight(ROW_HEIGHT)
	if parent == rebornChild then
		bar:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, -(index - 1) * ROW_HEIGHT)
	else
		bar:SetPoint("TOPLEFT", log, "TOPLEFT", 8, -TOP - TITLE_HEIGHT - (index - 1) * ROW_HEIGHT)
	end

	-- Each row a solid bar in a black edge, as up to v2.10.
	bar.border = bar:CreateTexture(nil, "BACKGROUND")
	bar.border:SetTexture(FLAT)
	bar.border:SetVertexColor(0, 0, 0, 1)
	bar.border:SetAllPoints(bar)

	bar.wash = bar:CreateTexture(nil, "BORDER")
	bar.wash:SetTexture(FLAT)
	bar.wash:SetPoint("TOPLEFT", bar, "TOPLEFT", 0, -1)
	bar.wash:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", 0, 1)

	-- Reborn shows the actual item icon beside its name.
	bar.icon = bar:CreateTexture(nil, "ARTWORK")
	bar.icon:SetWidth(14)
	bar.icon:SetHeight(14)
	bar.icon:SetPoint("LEFT", bar, "LEFT", 4, 0)

	bar.name = bar:CreateFontString(nil, "OVERLAY")
	bar.name:SetFont(SurvivorUI_FONT, 10 + FONT_BUMP, "OUTLINE")
	if parent == rebornChild then
		bar.name:SetPoint("LEFT", bar.icon, "RIGHT", 4, 0)
	else
		bar.name:SetPoint("LEFT", bar, "LEFT", 5, 0)
	end
	bar.name:SetWidth(WIDTH - 82)
	bar.name:SetHeight(11)
	bar.name:SetJustifyH("LEFT")
	bar.name:SetTextColor(1, 1, 1)

	-- The far-right field now describes this item's drop status, not its time.
	bar.status = bar:CreateFontString(nil, "OVERLAY")
	bar.status:SetFont(SurvivorUI_FONT, 10 + FONT_BUMP, "OUTLINE")
	bar.status:SetPoint("RIGHT", bar, "RIGHT", -5, 0)

	-- The item count after the name, never cut with it.
	bar.extra = bar:CreateFontString(nil, "OVERLAY")
	bar.extra:SetFont(SurvivorUI_FONT, 10 + FONT_BUMP, "OUTLINE")
	bar.extra:SetTextColor(1, 1, 1)

	-- Reborn tooltips use the complete AZS item fields; Original retains its
	-- existing item-link and worn-item tooltip behavior.
	bar:SetScript("OnEnter", function()
		if this.entry and this.entry.reborn then
			local entry = this.entry
			local color = this.color or { 1, 1, 1 }
			local detail = entry.endDetail or {}
			GameTooltip:SetOwner(this, "ANCHOR_RIGHT")
			GameTooltip:SetText(entry.name or "?", color[1], color[2], color[3])

			local quality = AZS_ItemWhat and AZS_ItemWhat(entry.rarity, entry.set)
			if quality and quality ~= "" then
				GameTooltip:AddLine(quality, color[1], color[2], color[3])
			end
			if entry.kind and entry.kind ~= "" then
				GameTooltip:AddLine(tostring(entry.kind), 0.75, 0.75, 0.8)
			end
			local slot = detail.slot or entry.slot
			if slot and slot ~= "" then
				local slotName = AZS_SlotName and AZS_SlotName(slot) or tostring(slot)
				if slotName ~= "" then
					GameTooltip:AddLine(slotName, 0.75, 0.75, 0.8)
				end
			end
			local ilvl = detail.ilvl or entry.ilvl
			if ilvl and ilvl ~= "" then
				GameTooltip:AddLine("Item Level: " .. tostring(ilvl), 1, 1, 1)
			end
			local stars = detail.stars or entry.stars
			if tonumber(stars) and tonumber(stars) > 0 then
				GameTooltip:AddLine("Stars: " .. tostring(stars), 1, 0.82, 0.2)
			end
			local setName = detail.set or entry.set
			if setName and setName ~= "" and setName ~= 0 and setName ~= "0" then
				GameTooltip:AddLine("Set: " .. tostring(setName), 0, 0.88, 0.69)
			end

			local implicit = detail.implicit
			if implicit and implicit ~= "" then
				for stat in string.gmatch(implicit, "[^^]+") do
					GameTooltip:AddLine(stat, 1, 1, 1, true)
				end
			end
			local stats = detail.stats or entry.stats
			if stats and stats ~= "" then
				local affixes = AZS_AffixText and AZS_AffixText(stats, "\n") or string.gsub(stats, "%^", "\n")
				if affixes ~= "" then
					GameTooltip:AddLine(affixes, 1, 1, 1, true)
				end
			end
			if detail.power ~= nil and tonumber(detail.power) then
				GameTooltip:AddLine(string.format("Power: %.1f", tonumber(detail.power)), 0.7, 0.7, 0.7)
			end
			-- The game reports class usability and upgrade status independently.
			local usable = detail.use
			if usable == nil then usable = entry.use end
			if tonumber(usable) == 0 then
				GameTooltip:AddLine("Not for your class", 1, 0.35, 0.3)
			elseif tonumber(usable) == 1 then
				GameTooltip:AddLine("Usable by your class", 0.35, 0.9, 0.5)
			end
			local upgrade = detail.up
			if upgrade == nil then upgrade = entry.up end
			if tonumber(upgrade) == 1 then
				GameTooltip:AddLine("Upgrade", 0.2, 1, 0.2)
			end
			if detail.worn and detail.worn ~= "" then
				GameTooltip:AddLine("Worn: " .. tostring(detail.worn), 0.7, 0.7, 0.7, true)
				if detail.wornpower and tonumber(detail.wornpower) then
					GameTooltip:AddLine(string.format("Worn power: %.1f", tonumber(detail.wornpower)), 0.7, 0.7, 0.7)
				end
			end
			GameTooltip:Show()
			return
		end

		local link = this.item or (this.itemName and Known()[this.itemName])
		GameTooltip:SetOwner(this, "ANCHOR_RIGHT")
		if link then
			GameTooltip:SetHyperlink(link)
		else
			local color = this.color or { 1, 1, 1 }
			GameTooltip:SetText(this.itemName or "?", color[1], color[2], color[3])
			if this.qualityName then
				GameTooltip:AddLine(string.upper(string.sub(this.qualityName, 1, 1))..string.sub(this.qualityName, 2), color[1], color[2], color[3])
			end
			GameTooltip:AddLine(SurvivorUI_T("Not yet seen equipped in a run: its details show here once you have worn it in one."), 0.62, 0.62, 0.68, 1)
		end
		GameTooltip:Show()
	end)
	bar:SetScript("OnLeave", function() GameTooltip:Hide() end)
	bar:RegisterForDrag("LeftButton")
	bar:SetScript("OnDragStart", function() if SurvivorUI_MoveKeyDown() then log:StartMoving() end end)
	bar:SetScript("OnDragStop", function() log:StopMovingOrSizing() SavePlace() end)
	bars[index] = bar
	return bar
end

-- "ffa335ee" into 0.64, 0.21, 0.93; purple, an epic's color, when unknown.
local function QualityColor(hex)
	if not hex or string.len(hex) ~= 8 then
		return EPIC
	end
	local function Part(from)
		return (tonumber(string.sub(hex, from, from + 1), 16) or 0) / 255
	end
	return { Part(3), Part(5), Part(7) }
end

-- The quality by its color, as the game's links have them.
local QUALITIES = {
	ff9d9d9d = "poor", ffffffff = "common", ff1eff00 = "uncommon", ff0070dd = "rare",
	ffa335ee = "epic", ffff8000 = "legendary", ffe6bf73 = "pvp", ffe6cc80 = "artifact",
}

-- Its background, unless switched off (the options, Loot list); and none at
-- all, the title's band too, with No backgrounds on (the options' No
-- backgrounds, Experimental) and the list not kept there: the rows keep their
-- quality fills. Painted as the world loads and as the options change it.
local function Ground()
	local db = Settings()
	local bare = db.noBackgrounds and not (db.noBackgroundsOff and db.noBackgroundsOff.loot)
	local back = db.lootBackground ~= false and not bare
	if log.back ~= back then
		log.back = back
		log:SetBackdropColor(0.04, 0.04, 0.07, back and 0.55 or 0)
	end
	if bare then
		band:Hide()
	else
		band:Show()
	end
end
SurvivorUI_Grounds = SurvivorUI_Grounds or {}
SurvivorUI_Grounds.loot = Ground

local function Draw(newest)
	local settings = Settings()
	-- Recheck after login: Reborn may populate AZS_GEAR after this file loads.
	if type(AZS_GEAR) == "table" then
		currencyMode = "gold"
	end
	local label = currencyMode == "gold" and "Gold: {1}" or "Marks: {1}"
	-- Reborn's ge field is the gold earned during this run, excluding the
	-- character's existing wallet balance and separate cache-cost tracking.
	-- AZS_END.gold is the end-screen value if the live run field is unavailable.
	local headerTotal = earned.total
	if currencyMode == "gold" then
		local runGold = type(AZS_RUN) == "table" and tonumber(AZS_RUN.ge) or nil
		local endGold = type(AZS_END) == "table" and tonumber(AZS_END.gold) or nil
		headerTotal = runGold or endGold or earned.total
	end
	log.marks:SetText(SurvivorUI_TF(label, Amount(headerTotal)))
	head:SetWidth(math.max(14, log.marks:GetStringWidth()) + 8)
	Ground()
	local reborn = RebornLootMode() and rebornScroll and rebornChild
	local visibleLines = tonumber(settings.lootLinesReborn) or REBORN_DEFAULT_LINES
	visibleLines = math.max(1, math.min(REBORN_MAX_LINES, math.floor(visibleLines + 0.5)))
	local total = table.getn(entries)
	local count = math.min(reborn and visibleLines or (settings.lootLines or MAX_LINES), total)
	local renderCount = reborn and total or count

	-- Size the viewport to the rows that exist, up to the user's line limit.
	-- With no drops, the list area is collapsed so only the header remains.
	if reborn then
		local shownLines = math.min(visibleLines, total)
		local viewportHeight = shownLines * ROW_HEIGHT
		rebornScroll:SetHeight(viewportHeight)
		rebornChild:SetHeight(math.max(viewportHeight, total * ROW_HEIGHT))
		rebornBar:SetHeight(viewportHeight)
		local maximum = math.max(0, total * ROW_HEIGHT - viewportHeight)
		rebornBar:SetMinMaxValues(0, maximum)
		local offset = math.min(rebornScroll:GetVerticalScroll() or 0, maximum)
		if newest then offset = 0 end
		rebornBar:SetValue(offset)
		rebornScroll:SetVerticalScroll(offset)
		if total > 0 then rebornScroll:Show() else rebornScroll:Hide() end
		-- Keep the scrollbar visible, but disable it when there is nothing to scroll.
		rebornBar:Show()
		if maximum > 0 then rebornBar:Enable() else rebornBar:Disable() end
	end

	for index = 1, renderCount do
		local entry = entries[index]
		local bar = Bar(index)
		local color = QualityColor(entry.color)
		bar.item = entry.item
		bar.itemName = entry.name
		bar.color = color
		bar.qualityName = QUALITIES[string.lower(entry.color or "")]
		bar.entry = entry

		if reborn then
			-- The row itself stays simple: the icon and the item name only.
			local icon = entry.icon or "INV_Misc_QuestionMark"
			if not string.find(icon, "\\", 1, true) then
				icon = "Interface\\Icons\\" .. icon
			end
			bar.icon:SetTexture(icon)
			bar.icon:Show()
			bar.extra:Hide()
			bar.status:Hide()
			bar.name:ClearAllPoints()
			bar.name:SetPoint("LEFT", bar.icon, "RIGHT", 4, 0)
			bar.name:SetWidth(WIDTH - 27)
			bar.name:SetText(entry.name)
			bar.name:SetTextColor(1, 1, 1)
			-- Rarity colors the subtle row fill; Set entries use #00E0B0.
			bar.wash:SetVertexColor(color[1], color[2], color[3], 0.75)
		else
			bar.icon:Hide()
			-- Preserve Original's count, NEW/DUPE, and row sizing unchanged.
			bar.wash:SetVertexColor(color[1], color[2], color[3], 0.75)
			local extra = ""
			if entry.count and entry.count > 1 then
				extra = "  x"..entry.count
			end
			bar.extra:SetText(extra)
			bar.extra:Show()
			local extraWidth = extra ~= "" and bar.extra:GetStringWidth() or 0
			local isKnown = type(entry.new) == "boolean"
			local isNew = entry.new == true
			local status = isKnown and SurvivorUI_T(isNew and "NEW" or "DUPE") or ""
			bar.status:SetText(status)
			bar.status:Show()
			if isKnown and isNew then
				bar.status:SetTextColor(0.50, 0.88, 0.63)
			else
				bar.status:SetTextColor(0.50, 0.83, 0.91)
			end
			local statusWidth = bar.status:GetStringWidth()
			local room = WIDTH - 48 - extraWidth - statusWidth - 8
			if bar.room ~= room then
				bar.room = room
				bar.name:SetWidth(room)
			end
			bar.name:ClearAllPoints()
			bar.name:SetPoint("LEFT", bar, "LEFT", 5, 0)
			bar.name:SetText(entry.name)
			bar.name:SetTextColor(1, 1, 1)
			local nameWidth = math.min(bar.name:GetStringWidth(), room)
			bar.extra:ClearAllPoints()
			bar.extra:SetPoint("LEFT", bar, "LEFT", 5 + nameWidth, 0)
		end
		bar:Show()
	end
	-- Hide pooled rows left over after a run reset or a shorter list.
	for index = renderCount + 1, table.getn(bars) do
		bars[index]:Hide()
	end
	log:SetHeight(TOP + TITLE_HEIGHT + (reborn and math.min(visibleLines, total) or count) * ROW_HEIGHT + TOP)
end

-- Reborn's loot event and its chat line can arrive in either order. Keep
-- short-lived per-item counters so the two reports describe one drop, rather
-- than adding the same drop to the list twice.
local lootEventColors = {}
local lootEventPending = {}
local lootChatPending = {}
local LOOT_PAIR_WINDOW = 2

-- Normalize item names before comparing chat text with AZSLOOT event names.
-- Some chat paths include WoW color escapes or hyperlink markup inside the
-- extracted name, while AZS_Fields(msg).name supplies plain text. Removing
-- presentation markup gives both paths the same cache key and row name.
-- This helper uses only the original game's Lua string functions, so it is
-- safe when the Reborn/AZS API is not present.
local function NormalizeLootName(name)
	if type(name) ~= "string" then
		return nil
	end

	-- Remove WoW's eight-digit color prefix and its reset marker.
	name = string.gsub(name, "|c%x%x%x%x%x%x%x%x", "")
	name = string.gsub(name, "|r", "")

	-- Remove hyperlink metadata while keeping the human-readable item name.
	name = string.gsub(name, "|H[^|]*|h", "")
	name = string.gsub(name, "|h", "")

	-- A full hyperlink can leave square brackets around the item name.
	name = string.gsub(name, "^%[(.*)%]$", "%1")

	-- Trim whitespace so cosmetic differences do not affect cache matching.
	name = string.gsub(name, "^%s+", "")
	name = string.gsub(name, "%s+$", "")
	return name
end

-- Store standard rarity colors in the same eight-character ARGB format
-- used by the game's item links and by QualityColor above.
local LOOT_RARITY_COLORS = {
	[0] = "ffffffff", -- Common
	[1] = "ff1eff00", -- Uncommon
	[2] = "ff0070dd", -- Rare
	[3] = "ffa335ee", -- Epic
	[4] = "ffff8000", -- Legendary
	[5] = "ffe6bf73", -- PvP
}

-- Resolve generated gear colors at event time, after Reborn has loaded them.
-- Generated rarities begin at 6 and each tier supplies a six-character RGB hex.
local function LootRarityColor(rarity, set)
	-- Set classification changes the display tint, not the stored rarity.
	if set and set ~= "" and set ~= 0 and set ~= "0" then
		return "ff00e0b0"
	end
	rarity = tonumber(rarity)
	if rarity == nil then
		return nil
	end
	local color = LOOT_RARITY_COLORS[rarity]
	if color then
		return color
	end
	local tiers = AZS_GEN and AZS_GEN.gearTiers
	local tier = tiers and tiers[rarity - 5]
	if tier and type(tier.color) == "string" and string.len(tier.color) == 6 then
		return "ff" .. string.lower(tier.color)
	end
end

-- Consume one matching report from the other source while it is still recent.
-- This keeps event-first and chat-first delivery from double-counting a drop.
local function TakeLootPair(queue, name, now)
	local pending = queue[name]
	if not pending then
		return false
	end
	if now - pending.at > LOOT_PAIR_WINDOW then
		queue[name] = nil
		return false
	end
	pending.count = pending.count - 1
	if pending.count <= 0 then
		queue[name] = nil
	end
	return true
end

-- Remember one report while waiting briefly for the matching report source.
local function MarkLootPair(queue, name, now)
	local pending = queue[name]
	if not pending or now - pending.at > LOOT_PAIR_WINDOW then
		pending = { count = 0, at = now }
		queue[name] = pending
	end
	pending.count = pending.count + 1
	pending.at = now
end

-- Apply event rarity to the row, whether the event came before or after chat.
local function SetLootEventColor(name, color)
	if not color then
		return
	end
	lootEventColors[name] = color
	for index = 1, table.getn(entries) do
		local entry = entries[index]
		if NormalizeLootName(entry.name) == name then
			entry.name = name
			entry.color = color
		end
	end
end

------------------------------------------------------------------------------
-- Reading the chat. The game's loot line does not come as the stock loot
-- event with an item link, so the addon reads what the chat window shows,
-- whatever brought it there: "You receive loot: [Judgement Pauldrons] New in
-- your collection!". The item's color and link are kept when the line has
-- them; a name in brackets is enough.

-- The line as the game writes it in each of its languages: English, Polish,
-- German, Portuguese, Spanish, French, Turkish, Russian, Chinese, Korean, and
-- from its 0.97 Romanian, Ukrainian and Japanese, then Czech.
local RECEIVE = {
	"You receive loot:", "Otrzymujesz łup:", "Du erhältst Beute:", "Você recebe saque:",
	"Recibes botín:", "Vous recevez du butin :", "Ganimet aldın:", "Вы получаете добычу:",
	"你获得了战利品：", "전리품을 받았습니다:",
	"Primești pradă:", "Ви отримуєте здобич:", "戦利品を入手：", "Získáváš kořist:",
}
local NEW = {
	"New in your collection", "Nowość w kolekcji", "Neu in deiner Sammlung", "Novo na sua coleção",
	"Nuevo en tu colección", "Nouveau dans votre collection", "Koleksiyonunda yeni",
	"Новое в вашей коллекции", "收藏新增", "수집품에 새로 추가",
	"Nou în colecția ta", "Нове у вашій колекції", "コレクションに新しく追加", "Novinka ve tvé sbírce",
}

-- What follows a recognized loot prefix, or nil.
-- Supports both direct loot messages and boss-drop messages.
local function Received(message)
	-- Keep support for the existing localized "You receive loot:" formats.
	for _, words in pairs(RECEIVE) do
		local _, last = string.find(message, words, 1, true)
		if last then
			return string.sub(message, last + 1)
		end
	end

    -- Support boss drops with or without square brackets.
    -- Example: "The Final Guardian drops Some Item."
    local _, last = string.find(message, " drops ", 1, true)
    if last then
        return string.sub(message, last + 1)
    end

	-- Keep the existing fallback for other English loot messages.
	local _, _, rest = string.find(message, "You receive [%a ]+: (.+)")
	return rest
end

local function IsNew(rest)
	for _, words in pairs(NEW) do
		if string.find(rest, words, 1, true) then
			return true
		end
	end
	return false
end

------------------------------------------------------------------------------
-- The run's marks. Two lines bring them, paid apart by the game (read in its
-- 0.138): a boss's, "You earn 20 marks (340 in all).", and a piece already
-- collected, its loot line ending "+0.5 marks". Neither names the boss, so the
-- bosses and guardians alive are watched (AZS_UNITS, as the boss bars), and one
-- gone a moment from a boss's line is that line's. A row a boss, the repeats
-- dropped with it inside; repeats on their own, a row of their own.

local FELL_WINDOW = 3           -- seconds between a boss's fall and its line
local DROP_WINDOW = 5           -- seconds a repeat joins the row before it
local HISTORY = 24              -- the rows the title's tooltip has room for

-- Each language's line: what the boss gave, and what the hero's class has now.
local EARNED = {
	"You earn ([%d%.,]+) marks %(([%d%.,]+) in all%)", "Zdobywasz znaki: ([%d%.,]+) %(łącznie ([%d%.,]+)%)",
	"Získáváš známky: ([%d%.,]+) %(celkem ([%d%.,]+)%)", "Du erhältst ([%d%.,]+) Marken %(insgesamt ([%d%.,]+)%)",
	"Você ganha ([%d%.,]+) marcas %(([%d%.,]+) no total%)", "Ganas ([%d%.,]+) marcas %(([%d%.,]+) en total%)",
	"Vous gagnez ([%d%.,]+) marques %(([%d%.,]+) au total%)", "Câștigi ([%d%.,]+) însemne %(([%d%.,]+) în total%)",
	"([%d%.,]+) nişan kazandın %(toplam ([%d%.,]+)%)", "Вы получаете знаки: ([%d%.,]+) %(всего ([%d%.,]+)%)",
	"Ви отримуєте знаки: ([%d%.,]+) %(усього ([%d%.,]+)%)", "你获得了([%d%.,]+)枚印记（共([%d%.,]+)枚）",
	"([%d%.,]+)マークを獲得（合計([%d%.,]+)）", "징표 ([%d%.,]+)개를 얻었습니다 %(총 ([%d%.,]+)개%)",
}

local function Number(text)
	return tonumber((string.gsub(text or "", ",", ".")))
end

-- The marks a boss's line gives and what the class has now, or nil.
local function MarksEarned(text)
	if not string.find(text, "%d") then
		return nil
	end
	for _, words in pairs(EARNED) do
		local _, _, amount, total = string.find(text, words)
		if amount then
			return Number(amount), Number(total)
		end
	end
end

-- Reborn reports duplicate drops directly with the loot name and gold amount.
-- Example: "Field Marshal's Gauntlets already collected: +125 gold.".
local function GoldEarned(text)
	local _, _, loot, amount = string.find(text or "", "(.+) already collected: %+([%d%.,]+) gold%.")
	if not (loot and amount) then
		return nil
	end
	-- Preserve the item's chat-link color before removing its display markup.
	-- Reborn's duplicate-gold line can be the only report for this drop, so
	-- this color is the fallback when no AZSLOOT rarity event was received.
	local _, _, chatColor = string.find(loot, "|c(%x%x%x%x%x%x%x%x)")
	-- Remove chat color wrappers, then trim the loot name for the history card.
	loot = string.gsub(loot, "|c%x%x%x%x%x%x%x%x", "")
	loot = string.gsub(loot, "|r", "")
	loot = string.gsub(loot, "^%s+", "")
	loot = string.gsub(loot, "%s+$", "")
	return loot, Number(amount), chatColor and string.lower(chatColor) or nil
end

local standing, fallen = {}, {} -- the bosses alive, [id] = name; those just gone, oldest first

-- One just gone: the name for a boss's line that came first, else kept for
-- the line to come.
local function Fell(name)
	local now = GetTime()
	for index = math.max(1, table.getn(earned) - 3), table.getn(earned) do
		local row = earned[index]
		if row.paid and not row.boss and now - row.when <= FELL_WINDOW then
			row.boss = name
			return
		end
	end
	table.insert(fallen, { name = name, when = now })
end

-- The oldest boss gone a moment ago that no line has taken.
local function Claim(now)
	while fallen[1] do
		local one = table.remove(fallen, 1)
		if now - one.when <= FELL_WINDOW then
			return one.name
		end
	end
end

local function Field(entry, name, index)
	if entry[name] ~= nil then
		return entry[name]
	end
	return entry[index]
end

local function LookAtBosses()
	if not SurvivorUI_Units then
		return
	end

	local seen = {}
	-- Read the current boss list through the addon's stale-data filter.
	local units = SurvivorUI_Units()
	for index = 1, table.getn(units) do
		local unit = units[index]
		local kind = Field(unit, "kind", 1)
		if (kind == "final" or kind == "boss" or kind == "guardian") and (tonumber(Field(unit, "hp", 4)) or 0) > 0 then
			seen[Field(unit, "id", 2)] = Field(unit, "name", 3)
		end
	end

	-- Reborn keeps guardian health in lair records instead of AZS_UNITS.
	if type(lairs) == "table" then
		for index = 1, table.getn(lairs) do
			local lair = lairs[index]
			if type(lair) == "table" then
				local id = tonumber(Field(lair, "id", 4)) or 0
				local hp = tonumber(Field(lair, "hp", 12)) or 0
				local hpm = tonumber(Field(lair, "hpm", 13)) or 0
				if id > 0 and hp > 0 and hpm > 0 then
					seen[id] = Field(lair, "name", 3)
				end
			end
		end
	end

	-- Any previously standing boss or guardian no longer present has fallen.
	for id, name in pairs(standing) do
		if not seen[id] then
			Fell(name)
		end
	end

	standing = seen
	local now = GetTime()
	while fallen[1] and now - fallen[1].when > FELL_WINDOW do
		table.remove(fallen, 1)
	end
end

-- Whichever line comes first opens the boss's row; two bosses' lines, two rows.
local function AddMarks(amount, paid)
	local now, row = GetTime(), earned[table.getn(earned)]
	if row and now - row.when <= DROP_WINDOW and not (paid and row.paid) then
		row.amount = row.amount + amount
	else
		row = { amount = amount, at = RunSeconds(), when = now }
		table.insert(earned, row)
	end
	if paid then
		row.paid = true
		row.boss = Claim(now)
	end
	earned.total = earned.total + amount
end

-- Reborn names the loot item on the gold line, so no boss-fall inference is needed.
-- Keep each payment as its own history row and add it to the run's total.
local function AddGold(amount, loot)
	currencyMode = "gold"
	local now = GetTime()
	table.insert(earned, {
		amount = amount, at = RunSeconds(), when = now,
		paid = true, loot = loot,
	})
	earned.total = earned.total + amount
end

-- What each class has, as the game last said: kept for the account, since the
-- game tells it only as a boss falls. A repeat after that line adds to it.
local function Stocks()
	local db = Settings()
	db.classMarks = db.classMarks or {}
	return db.classMarks
end

local function ClassKey()
	local _, class = UnitClass("player")
	return class or "?"
end

local function Stock(total, amount)
	local stocks, class = Stocks(), ClassKey()
	if total then
		stocks[class] = total
	elseif stocks[class] then
		stocks[class] = stocks[class] + amount
	end
end

-- The marks a row each, in a card in the manner of the XP bar's luck card.
local CARD_WIDTH, CARD_TOP, CARD_ROW = 230, 30, 15
local card = CreateFrame("Frame", "SurvivorUIMarksCard", UIParent)
card:SetFrameStrata("TOOLTIP")
card:SetWidth(CARD_WIDTH)
card:Hide()
if card.SetClampedToScreen then
	card:SetClampedToScreen(true)
end
card.back = card:CreateTexture(nil, "BACKGROUND")
card.back:SetTexture(FLAT)
card.back:SetVertexColor(0.05, 0.05, 0.07, 0.94)
card.back:SetAllPoints(card)
card.edge = card:CreateTexture(nil, "BORDER")
card.edge:SetTexture(FLAT)
card.edge:SetVertexColor(0.6, 0.49, 0, 1)
card.edge:SetPoint("TOPLEFT", card, "TOPLEFT", 0, 0)
card.edge:SetPoint("TOPRIGHT", card, "TOPRIGHT", 0, 0)
card.edge:SetHeight(2)

local function CardText(size, r, g, b)
	local text = card:CreateFontString(nil, "OVERLAY")
	text:SetFont(SurvivorUI_FONT, size + FONT_BUMP, "OUTLINE")
	text:SetTextColor(r, g, b)
	text:SetJustifyH("LEFT")
	return text
end

card.title = CardText(12, 1, 0.82, 0)
card.title:SetPoint("TOPLEFT", card, "TOPLEFT", 10, -9)
card.rows = {}
card.stock = CardText(10, 0.8, 0.8, 0.84)
card.stockValue = CardText(10, 1, 0.82, 0)
card.stockValue:SetPoint("TOPRIGHT", card.stock, "TOPLEFT", CARD_WIDTH - 20, 0)
card.stockValue:SetJustifyH("RIGHT")

local function CardRow(index)
	local row = card.rows[index]
	if row then
		return row
	end
	local y = -CARD_TOP - (index - 1) * CARD_ROW
	row = { at = CardText(9, 0.55, 0.55, 0.6), name = CardText(10, 1, 1, 1), amount = CardText(10, 1, 0.82, 0) }
	row.at:SetPoint("TOPLEFT", card, "TOPLEFT", 10, y - 1)
	row.name:SetPoint("TOPLEFT", card, "TOPLEFT", 44, y)
	row.name:SetWidth(CARD_WIDTH - 44 - 58)
	row.name:SetHeight(12)
	row.amount:SetPoint("TOPRIGHT", card, "TOPRIGHT", -10, y)
	row.amount:SetJustifyH("RIGHT")
	card.rows[index] = row
	return row
end

-- A run's marks in the card, { total, class, rows } with the rows oldest
-- first: the run's own, or a run the Run History kept (RunHistory.lua).
local function FillCard(marks)
	local rows = marks.rows or {}
	local count = table.getn(rows)
	local title = currencyMode == "gold" and "{1} gold this run" or "{1} marks this run"
	card.title:SetText(SurvivorUI_TF(title, Amount(marks.total or 0)))
	local first = math.max(1, count - HISTORY + 1)
	for index = first, count do
		local each = rows[index]
		local row = CardRow(index - first + 1)
		row.at:SetText(each.at and Clock(each.at) or "")
		row.name:SetText(each.loot or each.boss or SurvivorUI_T(each.paid and "A boss" or "Repeated loot"))
		row.amount:SetText("+"..Amount(each.amount))
		row.at:Show()
		row.name:Show()
		row.amount:Show()
	end
	local shown = count - first + 1
	for index = shown + 1, table.getn(card.rows) do
		local row = card.rows[index]
		row.at:Hide()
		row.name:Hide()
		row.amount:Hide()
	end
	-- Under them, what the hero's class has, once the game has said.
	local stock = currencyMode == "marks" and marks.class or nil
	local foot = 0
	if stock then
		foot = 20
		card.stock:ClearAllPoints()
		card.stock:SetPoint("TOPLEFT", card, "TOPLEFT", 10, -CARD_TOP - shown * CARD_ROW - 6)
		card.stock:SetText(SurvivorUI_T("Class total"))
		card.stockValue:SetText(Amount(stock))
		card.stock:Show()
		card.stockValue:Show()
	else
		card.stock:Hide()
		card.stockValue:Hide()
	end
	card:SetHeight(CARD_TOP + shown * CARD_ROW + foot + 6)
end

local function RunMarks()
	if type(AZS_GEAR) == "table" then
		currencyMode = "gold"
	end
	local classTotal = currencyMode == "marks" and Stocks()[ClassKey()] or nil
	return { total = earned.total, class = classTotal, rows = earned, currency = currencyMode }
end

head:SetScript("OnEnter", function()
	if table.getn(earned) == 0 then
		return
	end
	card:SetScale(log:GetEffectiveScale() / UIParent:GetEffectiveScale())
	card:ClearAllPoints()
	if SurvivorUI_RoomOnRight(log) then
		card:SetPoint("TOPLEFT", log, "TOPRIGHT", 6, 0)
	else
		card:SetPoint("TOPRIGHT", log, "TOPLEFT", -6, 0)
	end
	FillCard(RunMarks())
	card:Show()
end)
head:SetScript("OnLeave", function() card:Hide() end)
log:SetScript("OnHide", function() card:Hide() end)

-- The same line may reach more than one chat window, or both the event
-- and a chat window. Count each source separately so a routed duplicate
-- is ignored, while a genuine repeat from the same source is kept.
local recent = {}

local function Fresh(text, way)
	local now = GetTime()

	-- Discard old lines so the same loot can be counted again later.
	for line, seen in pairs(recent) do
		if now - seen.at >= 1 then
			recent[line] = nil
		end
	end

	local seen = recent[text]
	if not seen then
		seen = { at = now, sources = {} }
		recent[text] = seen
	end

	-- Count this occurrence from its particular source.
	local sources = seen.sources
	sources[way] = (sources[way] or 0) + 1

	-- Only accept it when this source has more occurrences than
	-- all the other sources combined.
	local other = 0
	for source, count in pairs(sources) do
		if source ~= way then
			other = other + count
		end
	end

	return sources[way] > other
end

local function Add(message, way)
	-- Reborn's AZSLOOT event is the authoritative individual-drop record.
	-- Its chat line is not another item and must not merge same-name drops.
	if RebornLootMode() then
		return
	end

	local rest = Received(message)
	if not rest then
		return
	end
	-- Extract the item name from brackets when available.
	local _, _, name = string.find(rest, "%[(.-)%]")

	-- Otherwise, accept a plain-text boss-drop item name.
	if not name then
		-- Remove the trailing period and surrounding whitespace.
		name = string.gsub(rest, "%s*%.%s*$", "")
		name = string.gsub(name, "^%s+", "")
		name = string.gsub(name, "%s+$", "")
	end
	if not name then
		return
	end
	-- Keep the row's display name clean, and use the same normalized value
	-- as the AZSLOOT cache even when the source text contained color escapes.
	name = NormalizeLootName(name)
	if not name or name == "" then
		return
	end
	local _, _, color = string.find(rest, "|c(%x%x%x%x%x%x%x%x)[^%[]*%[")
	-- Reborn's AZSLOOT rarity is authoritative; chat-link colors can be
	-- generic or misleading for Reborn gear, so use them only as a fallback.
	color = lootEventColors[name] or color
	local _, _, item = string.find(rest, "|H(item:[%d:%-]+)|h")
	local _, _, count = string.find(rest, "%]|?h?|?r?x(%d+)")

	if not Fresh(rest, way) then
		return
	end

	-- If AZSLOOT already added this drop, this chat line only supplies any
	-- hyperlink/count/new details that the event did not carry.
	local now = GetTime()
	local matchedEvent = TakeLootPair(lootEventPending, name, now)
	if not matchedEvent then
		MarkLootPair(lootChatPending, name, now)
	end

	if item then
		Known()[name] = item
	end
	-- A piece already collected: its marks, gold at the line's end, in every
	-- language with a plus before them.
	local _, _, worth = string.find(rest, "|cffffd100[^|]-%+([%d%.,]+)")
	if worth then
		AddMarks(Number(worth) or 0)
		Stock(nil, Number(worth) or 0)
	end
	-- The same piece again: its one row, counted, on top again.
	for index = 1, table.getn(entries) do
		local entry = entries[index]
		if NormalizeLootName(entry.name) == name then
			table.remove(entries, index)
			-- Normalize older row names before putting the row back on top.
			entry.name = name
			if matchedEvent then
				-- The event already counted this drop; only honor a larger stack count.
				entry.count = math.max(entry.count or 1, tonumber(count) or 1)
			else
				entry.count = (entry.count or 1) + (tonumber(count) or 1)
				entry.drops = (entry.drops or 1) + 1
			end
			entry.item = entry.item or item
			-- Always prefer the current Reborn rarity over an older row color.
			-- This also corrects a previously miscolored copy of the same item.
			entry.color = lootEventColors[name] or color or entry.color
			-- The latest loot line tells us whether the item is new to the collection.
			-- A later duplicate drop must be allowed to change NEW into DUPE.
			entry.new = IsNew(rest)
			entry.at = RunSeconds()
			table.insert(entries, 1, entry)
			Draw()
			return
		end
	end
	table.insert(entries, 1, {
		item = item, name = name, color = color, count = tonumber(count) or 1,
		drops = 1, new = IsNew(rest),
		at = RunSeconds(),
	})
	while table.getn(entries) > 30 do
		table.remove(entries)
	end
	Draw()
end

-- AZSLOOT is Reborn's authoritative live drop report. Each event creates its own
-- full record, including when a previous drop has the same item name.
local function AddEventLoot(loot)
	-- Keep one full record per event; randomized items with equal names remain distinct.
	if type(loot) ~= "table" then return end
	local name = NormalizeLootName(loot.name)
	if not name or name == "" then return end
	local color = LootRarityColor(loot.rarity, loot.set)
	table.insert(entries, 1, {
		reborn = true,
		name = name,
		color = color,
		icon = loot.icon,
		rarity = loot.rarity,
		ilvl = loot.ilvl,
		slot = loot.slot,
		stats = loot.stats,
		up = loot.up,
		use = loot.use,
		kind = loot.kind,
		stars = loot.stars,
		set = loot.set,
		drops = 1,
		at = RunSeconds(),
	})
	-- Every new drop returns the view to the newest entry at the top.
	Draw(true)
end

-- Listen for every Reborn loot event, not just events that can be matched to
-- a chat line. The event's name is enough to show the drop; rarity improves it.
if SurvivorUI_IsReborn() and type(AZS_Fields) == "function" then
	AZS.On("AZSLOOT", function(msg)
		-- Respect the Loot list option just like the chat-message path does.
		if not Settings().lootLog then return end
		local loot = AZS_Fields(msg)
		-- Ignore malformed loot events that do not contain parsed fields.
		if type(loot) ~= "table" then return end
		AddEventLoot(loot)
	end)

	-- End-of-run detail is attached only when exactly one live drop matches
	-- the end-screen item by both name and rarity; ambiguous copies stay untouched.
	AZS.On("AZSENDITEM", function(msg)
		local detail = AZS_Fields(msg)
		if type(detail) ~= "table" then return end
		local endItems = AZS_END_LOOT
		local itemIndex = tonumber(detail.i)
		if not (endItems and itemIndex and itemIndex > 0) then return end
		local endItem
		if type(endItems) == "table" then
			endItem = endItems[itemIndex]
		elseif type(endItems) == "string" then
			-- Resolve the indexed entry if the game still exposes the packed list.
			local current = 0
			for packed in string.gmatch(endItems, "[^/]+") do
				current = current + 1
				if current == itemIndex then
					endItem = packed
					break
				end
			end
		end
		local endName, endRarity
		if type(endItem) == "table" then
			endName = endItem.name or endItem[3]
			endRarity = endItem.rarity or endItem[1]
		elseif type(endItem) == "string" then
			-- Spoils stores compact entries as rarity~icon~name.
			local _, _, parsedRarity, _, parsedName = string.find(endItem, "^([^~]*)~([^~]*)~(.+)$")
			endRarity, endName = parsedRarity, parsedName
		end
		local name = NormalizeLootName(endName)
		local rarity = tonumber(endRarity)
		if not name or not rarity then return end
		local match, matches
		matches = 0
		for index = 1, table.getn(entries) do
			local entry = entries[index]
			if entry.reborn and NormalizeLootName(entry.name) == name
				and tonumber(entry.rarity) == rarity then
				match = entry
				matches = matches + 1
			end
		end
		if matches == 1 then
			match.endDetail = detail
			match.ilvl = detail.ilvl or match.ilvl
			match.slot = detail.slot or match.slot
			match.stats = detail.stats or match.stats
			match.stars = detail.stars or match.stars
			match.set = detail.set or match.set
			match.up = detail.up or match.up
			match.use = detail.use or match.use
			match.color = LootRarityColor(match.rarity, match.set) or match.color
			Draw()
		end
	end)
end

-- A duplicate-drop gold message also names a real dropped item. Use it as a
-- fallback row source if no AZSLOOT event was received for that drop.
local function AddGoldLoot(name, chatColor)
	if RebornLootMode() then return end
	name = NormalizeLootName(name)
	if not name or name == "" then
		return
	end
	local now = GetTime()
	local matchedEvent = TakeLootPair(lootEventPending, name, now)
	if not matchedEvent then
		MarkLootPair(lootChatPending, name, now)
	end
	-- AZSLOOT is authoritative; retain the chat color as a fallback for gold-only drops.
	local color = lootEventColors[name] or chatColor
	for index = 1, table.getn(entries) do
		local entry = entries[index]
		if NormalizeLootName(entry.name) == name then
			table.remove(entries, index)
			entry.name = name
			if not matchedEvent then
				entry.count = (entry.count or 1) + 1
				entry.drops = (entry.drops or 1) + 1
			end
			entry.color = color or entry.color
			-- This gold-message path is used for an already-collected item.
			entry.new = false
			entry.at = RunSeconds()
			table.insert(entries, 1, entry)
			Draw()
			return
		end
	end
	table.insert(entries, 1, {
		name = name, color = color, count = 1, drops = 1, new = false, at = RunSeconds(),
	})
	while table.getn(entries) > 30 do
		table.remove(entries)
	end
	Draw()
end

local lastSeconds

local function NewRun()
	entries = {}
	earned = { total = 0 }
	fallen = {}
	-- Do not let a delayed report from the previous run pair with a new drop.
	lootEventPending = {}
	lootChatPending = {}
	Draw()
end

-- Two ways in, whichever the game's line takes: the chat events, and every
-- line the main chat window shows.
local function Seen(text, way)
	if not (text and Settings().lootLog) then
		return
	end
	-- "<hero> enters <zone>. Move to begin.": a new run, an empty list.
	if string.find(text, "Move to begin", 1, true) then
		NewRun()
	else
		-- Reborn supplies the loot name and amount in one gold-payment message.
		local loot, gold, chatColor = GoldEarned(text)
		if loot and gold and Fresh(text, way) then
			AddGold(gold, loot)
			AddGoldLoot(loot, chatColor)
			Draw()
		-- Process both bracketed loot messages and plain-text boss drops.
		elseif string.find(text, "[", 1, true) or string.find(text, " drops ", 1, true) then
			Add(text, way)
		else
			local amount, total = MarksEarned(text)
			if amount and Fresh(text, way) then
				AddMarks(amount, true)
				Stock(total)
				Draw()
			end
		end
	end
end

local events = CreateFrame("Frame")
for _, name in pairs({ "CHAT_MSG_LOOT", "CHAT_MSG_SYSTEM", "CHAT_MSG_MONEY", "CHAT_MSG_TEXT_EMOTE", "CHAT_MSG_MONSTER_EMOTE" }) do
	events:RegisterEvent(name)
end
events:SetScript("OnEvent", function() Seen(arg1, "event") end)

-- Watch each chat window: ASR may route loot messages to a window
-- other than the default one.
local function Watch(frame)
	if not frame or frame.survivorLootWatched then
		return
	end

	-- Remember that this window has been hooked.
	frame.survivorLootWatched = true

	local stock = frame.AddMessage
	frame.AddMessage = function(self, text, r, g, b, id, hold)
		-- Use the window name as the source for duplicate detection.
		Seen(text, self:GetName() or "window")

		-- Read, a loot line can stay out of the chat: the list has it
		-- (the options, Chat; ChatFilter.lua).
		if text and Settings().lootLog and SurvivorUI_ChatFilter and SurvivorUI_ChatFilter("Loot")
			and (Received(text) or MarksEarned(text) or GoldEarned(text)) then
			return
		end

		return stock(self, text, r, g, b, id, hold)
	end
end

-- Install the hook on every available numbered chat window.
local function WatchWindows()
	for index = 1, NUM_CHAT_WINDOWS or 7 do
		Watch(getglobal("ChatFrame"..index))
	end

	-- Also cover the default frame if it is not one of the numbered windows.
	Watch(DEFAULT_CHAT_FRAME)
end

-- Shown during a run (or while it holds loot), hidden by /sui loot.
local watcher = CreateFrame("Frame")
local elapsed, looked = 0, 0
watcher:SetScript("OnUpdate", function()
	-- The bosses often: a boss's marks come a moment from its fall.
	looked = looked + arg1
	if looked >= 0.2 then
		looked = 0
		if Settings().lootLog then
			LookAtBosses()
		end
	end
	elapsed = elapsed + arg1
	if elapsed < 0.5 then
		return
	end
	elapsed = 0

	-- The game's clock going back means a new run.
	local seconds = RunSeconds()
	if seconds and lastSeconds and seconds + 3 < lastSeconds then
		NewRun()
	end
	lastSeconds = seconds

	if not Settings().lootLeft then
		DefaultPlace()
	end
	-- Keep the Loot Log visible whenever its setting is on, even before the
	-- first drop. Draw() leaves an empty list area, so the header and currency
	-- total are visible from the beginning of the run.
	if Settings().lootLog then
		-- Redraw periodically for changing currency and option settings.
		Draw()
		if not log:IsShown() then
			log:Show()
		end
	elseif log:IsShown() then
		log:Hide()
	end
end)

-- The game's own loot notices, the cards a boss's drop pops up mid-screen:
-- away while this list is on. The setting is the game's and is saved, so the
-- addon remembers that it was the one to turn it off.
local function ApplyGameHud()
	if not (AZS_SetHudShown and AZS_IsHudShown) then
		return
	end
	local settings = Settings()
	if settings.lootLog or settings.noGameLoot then
		if AZS_IsHudShown("loot") then
			AZS_SetHudShown("loot", false)
			settings.hidGameLoot = true
		end
	elseif settings.hidGameLoot then
		AZS_SetHudShown("loot", true)
		settings.hidGameLoot = nil
	end
end

-- For the options: off, the Default one, or nothing ("When off").
SurvivorUI_GameHud = SurvivorUI_GameHud or {}
SurvivorUI_GameHud.loot = ApplyGameHud

-- For the last runs (RunHistory.lua): the run's loot, the newest first, at
-- most this many: { name, color, count, drops, new, at, item } each.
function SurvivorUI_LootList(most)
	local list = {}
	for index = 1, math.min(most or 12, table.getn(entries)) do
		local entry = entries[index]
		table.insert(list, {
			name = entry.name, color = entry.color, count = entry.count, drops = entry.drops, new = entry.new,
			at = entry.at, item = entry.item or Known()[entry.name],
			icon = entry.icon, rarity = entry.rarity, ilvl = entry.ilvl, slot = entry.slot,
			stats = entry.stats, up = entry.up, use = entry.use, kind = entry.kind,
			stars = entry.stars, set = entry.set, endDetail = entry.endDetail,
		})
	end
	return list
end

-- And the run's currency, as the title's card has it: { total, class, rows, currency },
-- a row { amount, at, boss or loot, paid } each, the oldest first. Nil with the list
-- switched off, as nothing is read then.
function SurvivorUI_RunMarks()
	if not Settings().lootLog then
		return nil
	end
	local marks = RunMarks()
	local rows, count = {}, table.getn(earned)
	for index = math.max(1, count - HISTORY + 1), count do
		local each = earned[index]
		table.insert(rows, { amount = each.amount, at = each.at, boss = each.boss, loot = each.loot, paid = each.paid })
	end
	marks.rows = rows
	return marks
end

-- A kept run's marks in the same card, as big as `owner` and put by `place`
-- (RunHistory.lua); and the card away.
function SurvivorUI_MarksCardShow(marks, owner, place)
	card:SetScale(owner:GetEffectiveScale() / UIParent:GetEffectiveScale())
	card:ClearAllPoints()
	place(card)
	FillCard(marks)
	card:Show()
end

function SurvivorUI_MarksCardHide()
	card:Hide()
end

-- An item's quality by its link's color ("ffa335ee": "epic"), and the link
-- kept for a piece worn in a run, by its name.
function SurvivorUI_QualityName(hex)
	return QUALITIES[string.lower(hex or "")]
end

function SurvivorUI_KnownItem(name)
	return name and Known()[name]
end

function SurvivorUI_ToggleLoot()
	local settings = Settings()
	settings.lootLog = not settings.lootLog
	ApplyGameHud()
	DEFAULT_CHAT_FRAME:AddMessage("Survivor UI: "..(settings.lootLog
		and "loot list shown; the Default loot notices are put away."
		or (settings.noGameLoot and "loot list hidden, and the Default loot notices stay away." or "loot list hidden; the Default loot notices are back.")))
end

if SurvivorUI_RegisterMover then
	SurvivorUI_RegisterMover(log, "Loot list", SavePlace, nil, function()
		DefaultPlace(true)
	end)
end

local loader = CreateFrame("Frame")
loader:RegisterEvent("PLAYER_ENTERING_WORLD")
loader:SetScript("OnEvent", function()
	WatchWindows()
	ApplyGameHud()
	local settings = Settings()
	if settings.lootLeft then
		log.under = nil
		log:ClearAllPoints()
		log:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", settings.lootLeft, settings.lootTop)
	else
		DefaultPlace(true)
	end
end)
