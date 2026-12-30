-- Survivor UI - Copyright (C) 2026 jiminee - GPL-3.0
-- Reborn development: jiminee.
-- Unified source: https://github.com/jiminee/survivor-ui-unified
-- Survivor UI - Reborn loot event integration.
--
-- Reborn-only ingestion and end-of-run item enrichment for the shared Loot list.
-- Load after Original/LootLog.lua; shared panel and helpers are exposed there.

if SurvivorUI_Standby then return end
if not (SurvivorUI_IsReborn and SurvivorUI_IsReborn()) then return end

local shared = SurvivorUI_LootShared
if type(shared) ~= "table" then
	return
end

local activeTab, SelectTab
local pendingFirstLootTabSwitch = false

-- Reborn loot persists only while the same run ID remains active.
local function CurrentLootRunId()
	if type(AZS_API_RunId) == "function" then
		local id = AZS_API_RunId()
		if id ~= nil then return tostring(id) end
	end
end

-- Current-run event currency is supplied by Reborn's AZSEVENT updates.
-- Keep the run ID with the snapshot so a previous run's amount cannot linger.
local eventCurrencyRunId, eventCurrencyKey, eventCurrencyCount
local UpdateCurrencyHeader

local function SyncLootRun()
	local runId = CurrentLootRunId()
	if not runId then return false end
	local db = shared.Settings()
	if db.lootEntriesRunId ~= runId then
		shared.ResetEntries()
		db.lootEntriesRunId = runId
		return true
	end
	return false
end

-- Reconcile the saved list before accepting new events. If this run already
-- has loot (for example after /reload), its first-population switch is spent.
do
	local runId = CurrentLootRunId()
	if runId then
		SyncLootRun()
		if table.getn(shared.GetEntries()) > 0 then
			shared.Settings().lootFirstPopulationRunId = runId
		end
	end
end

local function MaybeSelectLootOnFirstPopulation()
	local runId = CurrentLootRunId()
	if not runId then return end
	local db = shared.Settings()
	if db.lootFirstPopulationRunId == runId then return end
	db.lootFirstPopulationRunId = runId
	-- Record the first drop even while hidden, but never switch a disabled panel.
	if not db.lootLog then return end
	if SelectTab then
		if activeTab ~= "loot" then SelectTab("loot") end
	else
		pendingFirstLootTabSwitch = true
	end
end

local function AddEventLoot(loot)
	SyncLootRun()
	-- Keep one full record per event; randomized items with equal names remain distinct.
	if type(loot) ~= "table" then return end
	local name = shared.NormalizeLootName(loot.name)
	if not name or name == "" then return end
	local color = shared.LootRarityColor(loot.rarity, loot.set)
	local entries = shared.GetEntries()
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
		at = shared.RunSeconds(),
	})
    -- Keep a maximum of 30 records per run.
	while table.getn(entries) > 30 do
		table.remove(entries)
	end
	-- Collection belongs to Run History even when the live panel is disabled.
	-- Only refresh the visible panel when its setting is enabled.
	if shared.Settings().lootLog then shared.Draw(true) end
	MaybeSelectLootOnFirstPopulation()
end

-- AZSLOOT is Reborn's authoritative live drop report. Each event creates its own
-- full record, including when a previous drop has the same item name.
if type(AZS_Fields) == "function" and AZS and AZS.On then
	AZS.On("AZSEVENT", function(msg)
		local event = AZS_Fields(msg)
		if type(event) ~= "table" then return end
		eventCurrencyRunId = CurrentLootRunId()
		eventCurrencyKey = event.key
		eventCurrencyCount = tonumber(event.n)
		if shared.Settings().lootLog and UpdateCurrencyHeader then UpdateCurrencyHeader() end
	end)

	AZS.On("AZSLOOT", function(msg)
		-- Always collect drops for the run snapshot; lootLog controls only the live panel.
		local loot = AZS_Fields(msg)
		if type(loot) ~= "table" then return end
		AddEventLoot(loot)
	end)

	-- Attach end-of-run detail only when exactly one live drop matches by name
	-- and rarity; ambiguous copies remain untouched.
	AZS.On("AZSENDITEM", function(msg)
		SyncLootRun()
		local detail = AZS_Fields(msg)
		if type(detail) ~= "table" then return end
		local endItems = AZS_END_LOOT
		local itemIndex = tonumber(detail.i)
		if not (endItems and itemIndex and itemIndex > 0) then return end
		local endItem
		if type(endItems) == "table" then
			endItem = endItems[itemIndex]
		elseif type(endItems) == "string" then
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
			local _, _, parsedRarity, _, parsedName = string.find(endItem, "^([^~]*)~([^~]*)~(.+)$")
			endRarity, endName = parsedRarity, parsedName
		end
		local name = shared.NormalizeLootName(endName)
		local rarity = tonumber(endRarity)
		if not name or not rarity then return end
		local entries = shared.GetEntries()
		local match, matches = nil, 0
		for index = 1, table.getn(entries) do
			local entry = entries[index]
			if entry.reborn and shared.NormalizeLootName(entry.name) == name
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
			match.color = shared.LootRarityColor(match.rarity, match.set) or match.color
			if shared.Settings().lootLog then shared.Draw() end
		end
	end)
end

------------------------------------------------------------------------------
-- Reborn Loot / Trophy tabs. The shared LootLog.lua remains untouched:
-- its named panel and existing loot scroll are reused, while this file owns
-- the tab controls, the trophy viewport, and current-run trophy accumulation.

local FLAT = "Interface\\ChatFrame\\ChatFrameBackground"
local PILL = "Interface\\AddOns\\SurvivorUI\\Art\\Pill"
local ROW_HEIGHT = 18
local PILL_HEIGHT, PILL_GAP, PILL_PAD = 14, 2, 6
local LOOT_COLOR = { 0.95, 0.42, 0.28 }
local TROPHY_COLOR = { 0.65, 0.35, 0.90 }

local log = getglobal("SurvivorUILoot")
local lootScroll, lootBar

local function FindLootViewport()
	if not (log and log.GetChildren) then
		return
	end
	local children = { log:GetChildren() }
	for index = 1, table.getn(children) do
		local child = children[index]
		if child and child.GetObjectType then
			local kind = child:GetObjectType()
			if kind == "ScrollFrame" then
				lootScroll = child
			elseif kind == "Slider" then
				lootBar = child
			end
		end
	end
	return lootScroll and lootBar
end

-- SavedVariables hold only the active run's trophies. A different run ID
-- replaces the collection; there is deliberately no cross-run trophy history.
local function CurrentRunId()
	if type(AZS_API_RunId) == "function" then
		local id = AZS_API_RunId()
		if id ~= nil then
			return tostring(id)
		end
	end
end

local function EmptyTrophies(runId)
	return { runId = runId, order = {}, items = {} }
end

local function TrophyData()
	local db = shared.Settings()
	local data = db.lootTrophies
	if type(data) ~= "table" then
		data = EmptyTrophies(CurrentRunId())
		db.lootTrophies = data
	end
	if type(data.order) ~= "table" or type(data.items) ~= "table" then
		data = EmptyTrophies(CurrentRunId())
		db.lootTrophies = data
	end
	return data
end

local function SyncTrophyRun()
	local runId = CurrentRunId()
	if not runId then
		return false
	end
	local data = TrophyData()
	if data.runId ~= runId then
		shared.Settings().lootTrophies = EmptyTrophies(runId)
		return true
	end
	return false
end

activeTab = "trophy"
local DrawTrophies
local trophyPanelHeight
local trophyRows = {}
local trophyScroll, trophyChild, trophyBar, trophyThumb, trophyEmpty
local lootEmpty
local tabButtons = {}

-- Reborn event currencies shown beside the existing run-Gold total.
local EVENT_CURRENCIES = {
	winter_veil = {
		name = "Snowballs",
		icon = "Interface\\Icons\\INV_Ammo_Snowball",
	},
}

local function BuildCurrencyHeader()
	if not log or not log.marks then return false end

	-- Re-anchor the shared Gold amount to the panel's right edge. Right
	-- justification makes wider totals grow leftward instead of moving the
	-- right edge; the shared Original layout remains untouched.
	log.marks:ClearAllPoints()
	log.marks:SetJustifyH("RIGHT")
	log.marks:SetPoint("RIGHT", log, "TOPRIGHT", -13, -14)

	-- The shared Gold text remains owned by LootLog.lua. These Reborn-only
	-- textures sit beside it without changing the shared file or Original UI.
	log.rebornGoldIcon = log:CreateTexture(nil, "OVERLAY")
	log.rebornGoldIcon:SetTexture("Interface\\Icons\\INV_Misc_Coin_01")
	log.rebornGoldIcon:SetWidth(14)
	log.rebornGoldIcon:SetHeight(14)
	log.rebornGoldIcon:SetPoint("RIGHT", log.marks, "LEFT", -3, 0)

	log.rebornEventText = log:CreateFontString(nil, "OVERLAY")
	log.rebornEventText:SetFont(SurvivorUI_FONT, 11 + (SurvivorUI_FONT_BUMP or 0), "OUTLINE")
	log.rebornEventText:SetTextColor(1, 1, 1)
	log.rebornEventText:SetJustifyH("RIGHT")
	-- Leave a little more room between the event currency and Gold.
	log.rebornEventText:SetPoint("RIGHT", log.rebornGoldIcon, "LEFT", -9, 0)

	log.rebornEventIcon = log:CreateTexture(nil, "OVERLAY")
	log.rebornEventIcon:SetWidth(14)
	log.rebornEventIcon:SetHeight(14)
	log.rebornEventIcon:SetPoint("RIGHT", log.rebornEventText, "LEFT", -3, 0)

	-- On /reload, reuse Reborn's current event snapshot. The run ID guard
	-- below prevents a previous run's currency from appearing in a new run.
	if type(AZS_EVENT) == "table" then
		eventCurrencyRunId = CurrentLootRunId()
		eventCurrencyKey = AZS_EVENT.key
		eventCurrencyCount = tonumber(AZS_EVENT.n)
	end

	UpdateCurrencyHeader = function()
		local runId = CurrentLootRunId()
		local currency = EVENT_CURRENCIES[eventCurrencyKey]
		if not (runId and eventCurrencyRunId == runId and currency
			and eventCurrencyCount ~= nil and eventCurrencyCount >= 0) then
			log.rebornEventIcon:Hide()
			log.rebornEventText:Hide()
			return
		end

		log.rebornEventIcon:SetTexture(currency.icon)
		log.rebornEventText:SetText(tostring(math.floor(eventCurrencyCount)))
		log.rebornEventIcon:Show()
		log.rebornEventText:Show()
	end

	log.rebornGoldIcon:Show()
	UpdateCurrencyHeader()

	-- Tooltips identify the two run-earned currencies without adding labels
	-- to the compact header.
	local function AddHeaderTooltip(frame, title, detail)
		frame:EnableMouse(true)
		frame:SetScript("OnEnter", function()
			GameTooltip:SetOwner(this, "ANCHOR_TOP")
			GameTooltip:SetText(title, 1, 0.82, 0)
			if detail then GameTooltip:AddLine(detail, 1, 1, 1, true) end
			GameTooltip:Show()
		end)
		frame:SetScript("OnLeave", function() GameTooltip:Hide() end)
	end

    log.rebornGoldTip = CreateFrame("Frame", nil, log)
    log.rebornGoldTip:SetFrameLevel(log:GetFrameLevel() + 5)
    log.rebornGoldTip:ClearAllPoints()
    log.rebornGoldTip:SetPoint("LEFT", log.rebornGoldIcon, "LEFT", 0, 0)
    log.rebornGoldTip:SetPoint("RIGHT", log.rebornGoldText, "RIGHT", -13, 0)
    log.rebornGoldTip:SetHeight(24)
    AddHeaderTooltip(log.rebornGoldTip, SurvivorUI_T("Gold"), SurvivorUI_T("Gold earned during this run"))

    log.rebornEventTip = CreateFrame("Frame", nil, log)
    log.rebornEventTip:SetFrameLevel(log:GetFrameLevel() + 5)
    log.rebornEventTip:ClearAllPoints()
    log.rebornEventTip:SetPoint("LEFT", log.rebornEventIcon, "LEFT", -2, 0)
    log.rebornEventTip:SetPoint("RIGHT", log.rebornEventText, "RIGHT", 2, 0)
    log.rebornEventTip:SetHeight(24)
    AddHeaderTooltip(log.rebornEventTip, SurvivorUI_T("Event currency"), SurvivorUI_T("Snowballs collected during this run"))

	-- LootLog.lua owns the shared renderer and retains its Original behavior.
	-- Wrap its draw entry point only in this Reborn module so "Gold:" is
	-- removed after every redraw without modifying the shared implementation.
	if type(shared.Draw) == "function" and not shared.RebornCurrencyDrawWrapped then
		local draw = shared.Draw
		shared.Draw = function(newest)
			draw(newest)
			local label = log.marks:GetText()
			if type(label) == "string" then
				log.marks:SetText(string.gsub(label, "^[^:]+:%s*", ""))
			end
		end
		shared.RebornCurrencyDrawWrapped = true
	end

	return true
end

local function UpdateLootEmpty()
	if not lootEmpty then return end
	local entries = shared.GetEntries()
	local empty = table.getn(entries) == 0
	if activeTab == "loot" and empty then
		lootEmpty:Show()
	else
		lootEmpty:Hide()
	end
	-- The shared renderer collapses the LOOT scrollbar track to zero height
	-- when empty. Keep a one-row track visible to match the empty-state row.
	if activeTab == "loot" and empty and lootBar then
		lootBar:SetHeight(ROW_HEIGHT)
		lootBar:Show()
		lootBar:Disable()
		local thumb = lootBar:GetThumbTexture()
		if thumb then
			thumb:SetHeight(math.min(ROW_HEIGHT, 24))
		end
	end
end

local function PaintTab(button)
	local selected = activeTab == button.tabKey
	local color = button.tabColor
	local alpha = selected and 0.92 or (button.hot and 0.4 or 0.2)
	for part = 1, 3 do
		button.parts[part]:SetVertexColor(color[1], color[2], color[3], alpha)
	end
	if selected then
		button.label:SetTextColor(0.06, 0.06, 0.08)
	elseif button.hot then
		button.label:SetTextColor(1, 1, 1)
	else
		button.label:SetTextColor(color[1], color[2], color[3])
	end
end

SelectTab = function(key)
	if key == "loot" then
		activeTab = "loot"
		if trophyScroll then trophyScroll:Hide() end
		if trophyBar then trophyBar:Hide() end
		if lootScroll then lootScroll:Show() end
		if lootBar then lootBar:Show() end
		if log.title then log.title:Show() end
		shared.Draw()
		UpdateLootEmpty()
	else
		activeTab = "trophy"
		if lootScroll then lootScroll:Hide() end
		if lootBar then lootBar:Hide() end
		if trophyScroll then trophyScroll:Show() end
		if trophyBar then trophyBar:Show() end
		if log.title then log.title:Show() end
		UpdateLootEmpty()
		DrawTrophies()
	end
	for index = 1, table.getn(tabButtons) do
		PaintTab(tabButtons[index])
	end
end

local function MakeTab(parent, key, label, color, x, width)
	local button = CreateFrame("Button", nil, parent)
	button.tabKey, button.tabColor = key, color
	button:SetWidth(width)
	button:SetHeight(PILL_HEIGHT)
	button:SetPoint("TOPLEFT", parent, "TOPLEFT", x, 0)
	button.parts = {}
	local cap = PILL_HEIGHT / 2
	for part = 1, 3 do
		button.parts[part] = button:CreateTexture(nil, "BACKGROUND")
		button.parts[part]:SetTexture(PILL)
		button.parts[part]:SetHeight(PILL_HEIGHT)
	end
	button.parts[1]:SetTexCoord(0, 0.25, 0, 1)
	button.parts[1]:SetWidth(cap)
	button.parts[1]:SetPoint("LEFT", button, "LEFT", 0, 0)
	button.parts[2]:SetTexCoord(0.25, 0.75, 0, 1)
	button.parts[2]:SetPoint("LEFT", button.parts[1], "RIGHT", 0, 0)
	button.parts[2]:SetPoint("RIGHT", button.parts[3], "LEFT", 0, 0)
	button.parts[3]:SetTexCoord(0.75, 1, 0, 1)
	button.parts[3]:SetWidth(cap)
	button.parts[3]:SetPoint("RIGHT", button, "RIGHT", 0, 0)

	button.label = button:CreateFontString(nil, "OVERLAY")
	button.label:SetFont(SurvivorUI_FONT, 8 + (SurvivorUI_FONT_BUMP or 0))
	button.label:SetPoint("CENTER", button, "CENTER", 0, 0)
	button.label:SetText(label)
	button.noHoverOutline = true
	button:SetScript("OnEnter", function()
		this.hot = true
		PaintTab(this)
		GameTooltip:SetOwner(this, "ANCHOR_TOPLEFT")
		GameTooltip:SetText(this.tabKey == "loot" and "Loot" or "Trophies",
			this.tabColor[1], this.tabColor[2], this.tabColor[3])
		GameTooltip:AddLine(this.tabKey == "loot"
			and "Items acquired during this run."
			or "Trophies accumulated during this run.", 0.8, 0.8, 0.8, 1)
		GameTooltip:Show()
	end)
	button:SetScript("OnLeave", function()
		this.hot = nil
		PaintTab(this)
		GameTooltip:Hide()
	end)
	button:SetScript("OnClick", function()
		SelectTab(this.tabKey)
	end)
	tabButtons[table.getn(tabButtons) + 1] = button
	PaintTab(button)
	return button
end

local function TrophyRow(index)
	local row = trophyRows[index]
	if row then
		return row
	end
	row = CreateFrame("Frame", nil, trophyChild)
	row:SetWidth(220)
	row:SetHeight(ROW_HEIGHT)
	row:SetPoint("TOPLEFT", trophyChild, "TOPLEFT", 0, -(index - 1) * ROW_HEIGHT)

	row.back = row:CreateTexture(nil, "BACKGROUND")
	row.back:SetTexture(FLAT)
	row.back:SetVertexColor(0.04, 0.04, 0.07, 0.45)
	row.back:SetAllPoints(row)

	row.icon = row:CreateTexture(nil, "ARTWORK")
	row.icon:SetWidth(14)
	row.icon:SetHeight(14)
	row.icon:SetPoint("LEFT", row, "LEFT", 4, 0)

	row.name = row:CreateFontString(nil, "OVERLAY")
	row.name:SetFont(SurvivorUI_FONT, 10 + (SurvivorUI_FONT_BUMP or 0), "OUTLINE")
	row.name:SetPoint("LEFT", row.icon, "RIGHT", 4, 0)
	row.name:SetPoint("RIGHT", row, "RIGHT", -42, 0)
	row.name:SetJustifyH("LEFT")
	row.name:SetTextColor(1, 1, 1)

	row.count = row:CreateFontString(nil, "OVERLAY")
	row.count:SetFont(SurvivorUI_FONT, 10 + (SurvivorUI_FONT_BUMP or 0), "OUTLINE")
	row.count:SetPoint("RIGHT", row, "RIGHT", -5, 0)
	row.count:SetJustifyH("RIGHT")
	row.count:SetTextColor(1, 0.82, 0)
	trophyRows[index] = row
	return row
end

local function TrophyIcon(icon)
	if type(icon) ~= "string" or icon == "" then
		return "Interface\\Icons\\INV_Misc_QuestionMark"
	end
	if not string.find(icon, "\\", 1, true) then
		return "Interface\\Icons\\" .. icon
	end
	return icon
end

DrawTrophies = function()
	if not (trophyScroll and trophyChild and log) then
		return
	end
	-- The shared loot watcher redraws its own list periodically. Keep its
	-- viewport hidden while the Trophy tab is selected.
	if lootScroll then lootScroll:Hide() end
	if lootBar then lootBar:Hide() end
	local data = TrophyData()
	local count = table.getn(data.order)
	local settings = shared.Settings()
	local visibleLines = tonumber(settings.lootLinesReborn) or 10
	visibleLines = math.max(1, math.min(15, math.floor(visibleLines + 0.5)))
	local shown = math.max(1, math.min(visibleLines, math.max(1, count)))
	local viewportHeight = shown * ROW_HEIGHT
	local contentHeight = math.max(viewportHeight, count * ROW_HEIGHT)

	trophyScroll:SetHeight(viewportHeight)
	trophyChild:SetHeight(contentHeight)
	trophyBar:SetHeight(viewportHeight)
	if trophyThumb then
		local thumbHeight = math.min(viewportHeight,
			math.max(8, viewportHeight * viewportHeight / contentHeight))
		trophyThumb:SetHeight(thumbHeight)
	end
	local maximum = math.max(0, contentHeight - viewportHeight)
	trophyBar:SetMinMaxValues(0, maximum)
	local offset = math.min(trophyScroll:GetVerticalScroll() or 0, maximum)
	trophyBar:SetValue(offset)
	trophyScroll:SetVerticalScroll(offset)
	if maximum > 0 then trophyBar:Enable() else trophyBar:Disable() end

	if count == 0 then
		trophyEmpty:SetText("No trophies yet.")
		trophyEmpty:Show()
	else
		trophyEmpty:Hide()
	end

	for index = 1, count do
		local item = data.items[data.order[index]]
		local row = TrophyRow(index)
		if math.mod(index, 2) == 0 then
			row.back:SetVertexColor(0.24, 0.14, 0.36, 0.90)
		else
			row.back:SetVertexColor(0.10, 0.16, 0.22, 0.90)
		end
		row.icon:SetTexture(TrophyIcon(item.icon))
		row.name:SetText(item.name or data.order[index])
		row.count:SetText("x" .. tostring(item.count or 1))
		row:Show()
	end
	for index = count + 1, table.getn(trophyRows) do
		trophyRows[index]:Hide()
	end

	-- The shared renderer also resizes the parent panel periodically.
	-- Keep the Trophy panel height authoritative while this tab is selected.
	trophyPanelHeight = 4 + 24 + PILL_HEIGHT + 2 + viewportHeight + 4
	log:SetHeight(trophyPanelHeight)
end

local function BuildTrophyView()
	if not (log and FindLootViewport()) then
		return false
	end

	-- The shared renderer calls Show() on its LOOT viewport during periodic
	-- refreshes. Hide it synchronously if TROPHY is the selected tab.
	lootScroll:SetScript("OnShow", function()
		if activeTab == "trophy" then this:Hide() end
	end)
	lootBar:SetScript("OnShow", function()
		if activeTab == "trophy" then this:Hide() end
	end)

	-- Preserve the original main header; the tabs occupy a separate sub-header
	-- directly beneath it.
	if log.title then
		log.title:Show()
	end
	local tabs = CreateFrame("Frame", nil, log)
	tabs:SetPoint("TOPLEFT", log, "TOPLEFT", 12, -28)
	tabs:SetWidth(110)
	tabs:SetHeight(PILL_HEIGHT)

	-- Give LOOT the same comfortable text inset as TROPHY.
	local lootWidth = 20 + PILL_PAD * 2
	local trophyWidth = 36 + PILL_PAD * 2
	MakeTab(tabs, "trophy", "TROPHY", TROPHY_COLOR, 0, trophyWidth)
	MakeTab(tabs, "loot", "LOOT", LOOT_COLOR, trophyWidth + PILL_GAP, lootWidth)

	trophyScroll = CreateFrame("ScrollFrame", nil, log)
	trophyScroll:SetPoint("TOPLEFT", log, "TOPLEFT", 8, -44)
	trophyScroll:SetWidth(220)
	trophyScroll:SetHeight(ROW_HEIGHT)
	trophyScroll:EnableMouseWheel(true)

	trophyChild = CreateFrame("Frame", nil, trophyScroll)
	trophyChild:SetWidth(220)
	trophyChild:SetHeight(ROW_HEIGHT)
	trophyScroll:SetScrollChild(trophyChild)

	trophyBar = CreateFrame("Slider", nil, log)
	trophyBar:SetPoint("TOPLEFT", log, "TOPLEFT", 234, -44)
	trophyBar:SetWidth(8)
	trophyBar:SetHeight(ROW_HEIGHT)
	trophyBar:SetOrientation("VERTICAL")
	trophyBar:SetMinMaxValues(0, 0)
	trophyBar:SetValueStep(ROW_HEIGHT)
	trophyBar:SetValue(0)
	trophyBar:SetBackdrop({ bgFile = FLAT })
	trophyBar:SetBackdropColor(0.12, 0.12, 0.15, 0.85)
	trophyBar:SetThumbTexture(FLAT)
	trophyThumb = trophyBar:GetThumbTexture()
	if trophyThumb then
		trophyThumb:SetVertexColor(0.65, 0.72, 0.78, 1)
		trophyThumb:SetWidth(8)
		trophyThumb:SetHeight(ROW_HEIGHT)
	end

	trophyBar:SetScript("OnValueChanged", function()
		trophyScroll:SetVerticalScroll(arg1)
	end)
	trophyScroll:SetScript("OnVerticalScroll", function()
		if trophyBar and math.abs(trophyBar:GetValue() - arg1) > 0.5 then
			trophyBar:SetValue(arg1)
		end
	end)
	trophyScroll:SetScript("OnMouseWheel", function()
		local maximum = math.max(0, trophyChild:GetHeight() - trophyScroll:GetHeight())
		local nextValue = trophyScroll:GetVerticalScroll() - arg1 * ROW_HEIGHT * 3
		trophyScroll:SetVerticalScroll(math.max(0, math.min(maximum, nextValue)))
	end)

	trophyEmpty = trophyChild:CreateFontString(nil, "OVERLAY")
	trophyEmpty:SetFont(SurvivorUI_FONT, 10 + (SurvivorUI_FONT_BUMP or 0), "OUTLINE")
	trophyEmpty:SetPoint("CENTER", trophyScroll, "CENTER", 0, 0)
	trophyEmpty:SetTextColor(0.75, 0.75, 0.8)
	trophyEmpty:SetText("No trophies yet.")

	lootEmpty = log:CreateFontString(nil, "OVERLAY")
	lootEmpty:SetFont(SurvivorUI_FONT, 10 + (SurvivorUI_FONT_BUMP or 0), "OUTLINE")
	lootEmpty:SetPoint("TOPLEFT", log, "TOPLEFT", 8, -44)
	lootEmpty:SetWidth(220)
	lootEmpty:SetHeight(ROW_HEIGHT)
	lootEmpty:SetJustifyH("CENTER")
	lootEmpty:SetTextColor(0.75, 0.75, 0.8)
	lootEmpty:SetText("No loot yet.")
	lootEmpty:Hide()

	-- The shared renderer resets the parent height on its periodic refresh.
	-- Restore the Trophy height during the same size-change event, avoiding
	-- a visible one-frame resize while TROPHY is selected.
	log:SetScript("OnSizeChanged", function()
		if activeTab == "trophy" and trophyPanelHeight
			and log:GetHeight() ~= trophyPanelHeight then
			log:SetHeight(trophyPanelHeight)
		end
	end)

	-- Open on TROPHY: it is the primary view and the first tab.
	if lootScroll then lootScroll:Hide() end
	if lootBar then lootBar:Hide() end
	trophyScroll:Show()
	trophyBar:Show()
	DrawTrophies()
	return true
end

-- A trophy award carries a stable key, icon, display name and quantity.
-- The same key accumulates in its original acquisition-order row.
local lastAdjustedLootHeight

local function AdjustLootSubheader()
	if not (log and lootScroll) then return end
	-- Trophy rendering already includes the sub-header in its own height.
	if activeTab == "trophy" then return end
	-- Shift the existing LOOT viewport down without changing its row height.
	if not lootScroll.trophySubheaderAdjusted then
		local point, relativeTo, relativePoint, x, y = lootScroll:GetPoint(1)
		lootScroll:ClearAllPoints()
		lootScroll:SetPoint(point, relativeTo, relativePoint, x, y - 16)
		lootScroll.trophySubheaderAdjusted = true
	end
	if lootBar and not lootBar.trophySubheaderAdjusted then
		local point, relativeTo, relativePoint, x, y = lootBar:GetPoint(1)
		lootBar:ClearAllPoints()
		lootBar:SetPoint(point, relativeTo, relativePoint, x, y - 16)
		lootBar.trophySubheaderAdjusted = true
	end
	-- Draw() resets the panel to its base height. Extend each newly observed
	-- base height once; never treat our own expanded height as a new base.
	local currentHeight = log:GetHeight()
	if currentHeight ~= lastAdjustedLootHeight then
		local emptyLoot = table.getn(shared.GetEntries()) == 0
		local extraHeight = 16 + (emptyLoot and ROW_HEIGHT or 0)
		log:SetHeight(currentHeight + extraHeight)
		lastAdjustedLootHeight = currentHeight + extraHeight
	end
	UpdateLootEmpty()
end

local function AddTrophyRecord(trophy)
	-- A run transition discards the previous run before this award is added.
	SyncTrophyRun()
	local runId = CurrentRunId()
	if not runId then
		return false
	end
	if type(trophy) ~= "table" or type(trophy.key) ~= "string" or trophy.key == "" then
		return false
	end
	local data = TrophyData()
	if data.runId ~= runId then
		data = EmptyTrophies(runId)
		shared.Settings().lootTrophies = data
	end
	local quantity = tonumber(trophy.n)
	if quantity == nil then quantity = 1 end
	quantity = math.floor(quantity)
	if quantity < 1 then return false end

	local item = data.items[trophy.key]
	if not item then
		item = { name = trophy.name or trophy.key, icon = trophy.icon, count = 0 }
		data.items[trophy.key] = item
		table.insert(data.order, trophy.key)
	end
	if type(trophy.name) == "string" and trophy.name ~= "" then
		item.name = trophy.name
	end
	if type(trophy.icon) == "string" and trophy.icon ~= "" then
		item.icon = trophy.icon
	end
	item.count = (tonumber(item.count) or 0) + quantity
	if shared.Settings().lootLog and activeTab == "trophy" then
		DrawTrophies()
	end
	return true
end

local function AddTrophy(msg)
	return AddTrophyRecord(AZS_Fields(msg))
end

-- On-demand Reborn UI test hooks. These use the same insertion paths as the
-- live event handlers, without fabricating or dispatching AZS network events.
function SurvivorUI_LootTestAdd()
	if not shared.Settings().lootLog then
		DEFAULT_CHAT_FRAME:AddMessage("SurvivorUI: enable Loot Log before running the loot test.")
		return
	end
	AddEventLoot({
		name = "SurvivorUI Test Loot",
		icon = "INV_Misc_QuestionMark",
		rarity = 3,
		ilvl = 100,
		slot = "Test",
	})
	DEFAULT_CHAT_FRAME:AddMessage("SurvivorUI: added a test item to the LOOT tab.")
end

function SurvivorUI_TrophyTestAdd()
	if not shared.Settings().lootLog then
		DEFAULT_CHAT_FRAME:AddMessage("SurvivorUI: enable Loot Log before running the trophy test.")
		return
	end
	if not CurrentRunId() then
		DEFAULT_CHAT_FRAME:AddMessage("SurvivorUI: start an active run before running the trophy test.")
		return
	end
	if AddTrophyRecord({
		key = "test:survivorui:trophy",
		name = "SurvivorUI Test Trophy",
		icon = "INV_Misc_QuestionMark",
		n = 1,
	}) then
		DEFAULT_CHAT_FRAME:AddMessage("SurvivorUI: added one test trophy to the TROPHY tab.")
	end
end

if BuildTrophyView() then
	BuildCurrencyHeader()
	AdjustLootSubheader()
	UpdateLootEmpty()
	for index = 1, table.getn(tabButtons) do
		PaintTab(tabButtons[index])
	end
	if pendingFirstLootTabSwitch then
		pendingFirstLootTabSwitch = false
		if activeTab ~= "loot" then SelectTab("loot") end
	end
	if type(AZS_Fields) == "function" and AZS and AZS.On then
		AZS.On("AZSTROPHY", function(msg)
			AddTrophy(msg)
		end)
	end

	-- Detect a new run even before its first trophy event. This also restores
	-- the saved current-run collection after /reload when the run ID matches.
	local runWatcher = CreateFrame("Frame")
	local elapsed = 0
	runWatcher:SetScript("OnUpdate", function()
		if shared.Settings().lootLog then AdjustLootSubheader() end
		elapsed = elapsed + arg1
		if elapsed < 0.5 then return end
		elapsed = 0
		if SyncLootRun() and shared.Settings().lootLog then shared.Draw() end
		if shared.Settings().lootLog and UpdateCurrencyHeader then UpdateCurrencyHeader() end
		-- The shared draw may run from other callbacks too; keep the Reborn
		-- header free of its "Gold:" label after this periodic safety refresh.
		local label = log.marks and log.marks:GetText()
		if type(label) == "string" then
			log.marks:SetText(string.gsub(label, "^[^:]+:%s*", ""))
		end
		if shared.Settings().lootLog then
			if SyncTrophyRun() and activeTab == "trophy" then
				DrawTrophies()
			end
			if activeTab == "trophy" then
				DrawTrophies()
			else
				AdjustLootSubheader()
				UpdateLootEmpty()
			end
		else
			-- Keep run-scoped trophy state in sync without drawing the hidden panel.
			SyncTrophyRun()
		end
	end)
end
