-- Survivor UI - Copyright (C) 2026 jiminee - GPL-3.0
-- Reborn development: jiminee.
-- Unified source: https://github.com/jiminee/survivor-ui-unified
-- SurvivorUI - Custom Loot, Trophy and Achievement toasts.
--
-- Loot keeps the game's rarity colors, item level, slot, upgrade verdict,
-- affixes and stars. Its native toast is hidden through the HUD ownership API
-- while the custom Loot toast is active; Trophy and Achievement use frame retirement.

if SurvivorUI_Standby or not (SurvivorUI_IsReborn and SurvivorUI_IsReborn()) then return end
local function DB()
	SurvivorUIDB = SurvivorUIDB or {}
	return SurvivorUIDB
end
local anchor = AZSLootAnchor
if not anchor or not AZS or not AZS.On or not AZS_Fields then return end

local active = {}
local palette = {
	{ 1.00, 0.82, 0.00 }, { 1.00, 0.55, 0.12 }, { 0.25, 0.72, 1.00 }, { 0.35, 0.90, 0.48 },
	{ 0.78, 0.48, 1.00 }, { 1.00, 0.38, 0.38 }, { 0.92, 0.92, 0.96 }, { 0.45, 0.48, 0.55 },
}
local rarityColors = {
	[0] = { 1, 1, 1 }, [1] = { 0.12, 1, 0 }, [2] = { 0, 0.44, 0.87 },
	[3] = { 0.64, 0.21, 0.93 }, [4] = { 1, 0.5, 0 }, [5] = { 0.9, 0.75, 0.45 },
}
local FLAT = "Interface\\Buttons\\WHITE8X8"
local function Number(key, fallback, low, high)
	return math.max(low, math.min(high, tonumber(DB()[key]) or fallback))
end
local function ToastWidth()
	return 280 * Number("toastsScale", 1, 0.5, 1.5)
end
local function ToastHeight(kind)
	local scale = Number("toastsScale", 1, 0.5, 1.5)
	if kind == "loot" then return math.max(62, Number("toastsIconSize", 44, 24, 64) + 18) * scale end
	return math.max(58, Number("toastsIconSize", 44, 24, 64) + 14) * scale
end
local function ToastGap()
	return Number("toastsSpacing", 44, 0, 100) * Number("toastsScale", 1, 0.5, 1.5)
end

-- AZSLootAnchor belongs to the game. Move a transparent helper instead.
local mover = CreateFrame("Frame", nil, UIParent)
local function MatchAnchorScale()
	local parentScale, anchorScale = UIParent:GetEffectiveScale(), anchor:GetEffectiveScale()
	if parentScale and parentScale > 0 and anchorScale then mover:SetScale(anchorScale / parentScale) end
end
MatchAnchorScale()
mover:SetWidth(ToastWidth()); mover:SetHeight(ToastHeight())
mover:SetFrameStrata("LOW"); mover:SetAlpha(0); mover:SetMovable(true)
mover:SetClampedToScreen(true); mover:EnableMouse(false); mover:Show()
local function SyncMoverToAnchor()
	mover:ClearAllPoints(); mover:SetPoint("TOPRIGHT", anchor, "TOPRIGHT")
end
local function SyncAnchorToMover()
	anchor:ClearAllPoints(); anchor:SetPoint("TOPRIGHT", mover, "TOPRIGHT")
end
local function Reanchor()
	if DB().toastsLeft and DB().toastsBottom then
		anchor:ClearAllPoints()
		anchor:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", DB().toastsLeft, DB().toastsBottom)
	end
	SyncMoverToAnchor()
end
local function UpdateMoverBounds()
	MatchAnchorScale()
	local count, height = table.getn(active), 0
	for i = 1, count do height = height + active[i]:GetHeight() end
	height = height + math.max(0, count - 1) * ToastGap()
	mover:SetWidth(ToastWidth()); mover:SetHeight(math.max(ToastHeight(), height))
end
local function SaveAnchor()
	SyncAnchorToMover()
	local left, bottom = anchor:GetLeft(), anchor:GetBottom()
	if left and bottom then DB().toastsLeft, DB().toastsBottom = left, bottom end
end
if SurvivorUI_RegisterMover then
	SyncMoverToAnchor()
	SurvivorUI_RegisterMover(mover, "Toasts", SaveAnchor, mover, function()
		anchor:ClearAllPoints(); anchor:SetPoint("RIGHT", UIParent, "RIGHT", -80, 150)
		SyncMoverToAnchor()
	end)
	local restore = CreateFrame("Frame")
	restore:RegisterEvent("PLAYER_ENTERING_WORLD"); restore:SetScript("OnEvent", Reanchor)
end

-- The native Loot HUD is available only when SurvivorUI's master is off and
-- the game's own option is on. Restore it only when SurvivorUI owns hiding it.
local function CustomLootEnabled()
	return DB().toastsEnabled ~= false and DB().toastsLoot ~= false
end
local function SyncNativeLoot()
	if type(AZS_SetHudShown) ~= "function" or type(AZS_IsHudShown) ~= "function" then return end
	local owner = AZS_API_HUD and AZS_API_HUD.loot
	local nativeWanted = DB().toastsEnabled == false and DB().noGameLoot ~= true
	if not nativeWanted then
		if AZS_IsHudShown("loot") == true then AZS_SetHudShown("loot", false) end
	elseif owner == "SurvivorUI" then
		AZS_SetHudShown("loot", true)
	end
end
SyncNativeLoot()
local lootHudEvents = CreateFrame("Frame")
lootHudEvents:RegisterEvent("PLAYER_ENTERING_WORLD")
lootHudEvents:SetScript("OnEvent", SyncNativeLoot)

-- The native card is created first. age == 0 limits retirement to this event.
local function SuppressNative(kind)
	local loot = kind == "loot"
	local children = { UIParent:GetChildren() }
	for i = 1, table.getn(children) do
		local child = children[i]
		if child and child ~= anchor and child.age == 0
			and child.label and child.name and child.icon and child.stats and child.stars
			and ((loot and child.affixes ~= nil) or (not loot and child.affixes == nil))
			and not child.survivorUIToast then
			child.age = 1000
		end
	end
end
local function Appearance(kind)
	local prefix = kind == "trophy" and "toastsTrophy" or "toastsAchievement"
	return prefix, palette[Number(prefix .. "Color", 1, 1, table.getn(palette))]
end

local hoveredLoot
local Restack
local function Release(card)
	card:SetScript("OnUpdate", nil); card:Hide()
	if card == hoveredLoot then hoveredLoot = nil end
	for i = 1, table.getn(active) do if active[i] == card then table.remove(active, i); break end end
end
Restack = function()
	local gap, y = ToastGap(), 0
	for i = 1, table.getn(active) do
		local card = active[i]
		card:ClearAllPoints(); card:SetPoint("TOPRIGHT", anchor, "TOPRIGHT", 0, -y)
		y = y + card:GetHeight() + gap
	end
	UpdateMoverBounds()
end
local function Paint(card)
	if card.kind == "loot" then
		local color = card.rarityColor
		card:SetBackdropColor(0.035, 0.035, 0.045, Number("toastsLootOpacity", 0.92, 0, 1))
		card:SetBackdropBorderColor(color[1], color[2], color[3], 1)
	else
		local prefix, color = Appearance(card.kind)
		card:SetBackdropColor(0.035, 0.035, 0.045, Number(prefix .. "Opacity", 0.92, 0, 1))
		if DB()[prefix .. "Border"] ~= false then card:SetBackdropBorderColor(color[1], color[2], color[3], 1)
		else card:SetBackdropBorderColor(0, 0, 0, 0) end
	end
end
local function NewCard(kind, icon, name)
	local scale = Number("toastsScale", 1, 0.5, 1.5)
	local iconSize, textSize = Number("toastsIconSize", 44, 24, 64) * scale, Number("toastsTextSize", 0, -4, 8)
	local width, height = 280 * scale, ToastHeight(kind)
	local card = CreateFrame("Frame", nil, anchor)
	card.survivorUIToast, card.kind = true, kind
	card:SetWidth(width); card:SetHeight(height); card:SetFrameStrata("FULLSCREEN")
	card:SetBackdrop({ bgFile = FLAT, edgeFile = FLAT, edgeSize = 1,
		insets = { left = 1, right = 1, top = 1, bottom = 1 } })
	card.icon = card:CreateTexture(nil, "ARTWORK")
	card.icon:SetTexture("Interface\\Icons\\" .. (icon or "INV_Misc_QuestionMark"))
	card.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	card.icon:SetWidth(iconSize); card.icon:SetHeight(iconSize)
	card.icon:SetPoint("LEFT", card, "LEFT", 8 * scale, 0)
	card.title = card:CreateFontString(nil, "OVERLAY")
	card.title:SetFont(SurvivorUI_FONT or "Fonts\\FRIZQT__.TTF", math.max(7, 11 + textSize) * scale, "OUTLINE")
	local title = kind == "trophy" and "Trophy" or "Achievement"
	card.title:SetText(SurvivorUI_OT and SurvivorUI_OT(title) or title)
	card.title:SetTextColor(1, 0.82, 0.35)
	card.title:SetPoint("TOPLEFT", card.icon, "TOPRIGHT", 10 * scale, -5 * scale)
	card.title:SetWidth(width - iconSize - 30 * scale)
	card.name = card:CreateFontString(nil, "OVERLAY")
	card.name:SetFont(SurvivorUI_FONT or "Fonts\\FRIZQT__.TTF", math.max(8, 16 + textSize) * scale, "OUTLINE")
	card.name:SetText(name or ""); card.name:SetTextColor(1, 1, 1)
	card.name:SetPoint("TOPLEFT", card.title, "BOTTOMLEFT", 0, -2 * scale)
	card.name:SetWidth(width - iconSize - 30 * scale)
	Paint(card)
	return card
end

local function LootColor(f)
	local r, g, b
	if AZS_ItemRgb then r, g, b = AZS_ItemRgb(f.rarity, f.set) end
	if type(r) ~= "number" then
		local fallback = rarityColors[tonumber(f.rarity) or 0] or rarityColors[0]
		r, g, b = fallback[1], fallback[2], fallback[3]
	end
	return { r, g, b }
end
local function FitSingleLine(fontString, text, width)
	text = tostring(text or "")
	fontString:SetWordWrap(false)
	fontString:SetWidth(width)
	fontString:SetText(text)
	if (fontString:GetStringWidth() or 0) <= width then return end
	local reset = string.sub(text, -2) == "|r" and "|r" or ""
	if reset ~= "" then text = string.sub(text, 1, -3) end
	while text ~= "" do
		-- Remove one UTF-8 character without leaving a partial multibyte sequence.
		text = string.gsub(text, "[\\128-\\191]+$", "")
		text = string.sub(text, 1, -2)
		fontString:SetText(text .. "..." .. reset)
		if (fontString:GetStringWidth() or 0) <= width then return end
	end
	fontString:SetText("..." .. reset)
end

local function LootLabel(f)
	local language = AZS_L or {}
	local what = AZS_ItemWhat and AZS_ItemWhat(f.rarity, f.set) or "Gear"
	local label
	if f.ilvl then
		local touch = AZS_TouchInfo and AZS_TouchInfo()
		label = touch and "" or what .. " · "
		local slot = AZS_SlotName and AZS_SlotName(f.slot) or ""
		if slot ~= "" then label = label .. slot .. " · " end
		local itemLevel = language["Item Level %d"] or "Item Level %d"
		label = label .. string.format(itemLevel, tonumber(f.ilvl) or 0)
			.. (AZS_ItemMythic and AZS_ItemMythic(f.ilvl) or "")
		if tonumber(f.up) == 1 then label = label .. "  |cff33ff33" .. (language["Upgrade"] or "Upgrade") .. "|r"
		elseif tonumber(f.use) == 0 then label = label .. "  |cffff5040" .. (language["Not for your class"] or "Not for your class") .. "|r" end
	else
		label = string.format(language["%s gear"] or "%s gear", what)
	end
	return label
end
local function ExpandLoot(card)
	if card.expanded then return end
	card.expanded, card.hovered, hoveredLoot = true, true, card
	card.stats:ClearAllPoints()
	local head = 10 * card.scale + card.label:GetStringHeight() + card.name:GetStringHeight()
	card.stats:SetPoint("TOPLEFT", card, "TOPLEFT", 6 * card.scale, -head)
	card.stats:SetPoint("RIGHT", card, "RIGHT", -6 * card.scale, 0)
	card.stats:SetWidth(card:GetWidth() - 12 * card.scale)
	card.stats:SetText(AZS_AffixText and AZS_AffixText(card.affixes, "\n") or card.affixes)
	card:SetHeight(math.max(card.baseHeight, head + card.stats:GetStringHeight() + 8 * card.scale))
	Restack()
end
local function CollapseLoot(card)
	if not card.expanded then return end
	card.expanded, card.hovered = nil, nil
	if card == hoveredLoot then hoveredLoot = nil end
	card:SetHeight(card.baseHeight)
	card.stats:ClearAllPoints()
	card.stats:SetPoint("TOPLEFT", card.name, "BOTTOMLEFT", 0, -2 * card.scale)
	card.stats:SetPoint("RIGHT", card, "RIGHT", -6 * card.scale, 0)
	FitSingleLine(card.stats, AZS_AffixText and AZS_AffixText(card.affixes, ", ") or card.affixes,
		card:GetWidth() - card.iconSize - 22 * card.scale)
	Restack()
end
local function NewLootCard(f)
	local scale = Number("toastsScale", 1, 0.5, 1.5)
	local iconSize = Number("toastsIconSize", 44, 24, 64) * scale
	local textSize = Number("toastsTextSize", 0, -4, 8)
	local width, height, color = 280 * scale, ToastHeight("loot"), LootColor(f)
	local card = CreateFrame("Frame", nil, anchor)
	card.survivorUIToast, card.kind = true, "loot"
	card.scale, card.iconSize, card.baseHeight, card.rarityColor = scale, iconSize, height, color
	card.affixes = tostring(f.stats or "")
	card:SetWidth(width); card:SetHeight(height); card:SetFrameStrata("FULLSCREEN")
	card:SetBackdrop({ bgFile = FLAT, edgeFile = FLAT, edgeSize = 1,
		insets = { left = 1, right = 1, top = 1, bottom = 1 } })
	card.flash = card:CreateTexture(nil, "BACKGROUND")
	card.flash:SetTexture("Interface\\Cooldown\\star4"); card.flash:SetBlendMode("ADD")
	card.flash:SetPoint("CENTER", card, "LEFT", 4 * scale + iconSize / 2, 0)
	card.flash:SetVertexColor(color[1], color[2], color[3])
	card.flash:SetWidth(iconSize * 1.8); card.flash:SetHeight(iconSize * 1.8)
	card.icon = card:CreateTexture(nil, "ARTWORK")
	card.icon:SetWidth(iconSize); card.icon:SetHeight(iconSize)
	card.icon:SetPoint("LEFT", card, "LEFT", 4 * scale, 0)
	card.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	card.icon:SetTexture("Interface\\Icons\\" .. (f.icon or "INV_Misc_QuestionMark"))
	card.ring = CreateFrame("Frame", nil, card)
	card.ring:SetPoint("TOPLEFT", card.icon, "TOPLEFT", -2 * scale, 2 * scale)
	card.ring:SetPoint("BOTTOMRIGHT", card.icon, "BOTTOMRIGHT", 2 * scale, -2 * scale)
	card.ring:SetBackdrop({ edgeFile = FLAT, edgeSize = 2 * scale })
	card.ring:SetBackdropBorderColor(color[1], color[2], color[3], 1)
	if AZS_StarRow then
		card.stars = AZS_StarRow(card, card.icon, "TOPLEFT", 1, -1, 13 * scale)
		if card.stars then card.stars:Paint(f.stars) end
	end
	card.label = card:CreateFontString(nil, "OVERLAY")
	card.label:SetFont(SurvivorUI_FONT or "Fonts\\FRIZQT__.TTF", 12 * scale, "OUTLINE")
	card.label:SetTextColor(color[1], color[2], color[3], 0.8)
	card.label:SetFont(SurvivorUI_FONT or "Fonts\\FRIZQT__.TTF", 12 * scale, "OUTLINE")
	card.label:SetPoint("TOPLEFT", card.icon, "TOPRIGHT", 12 * scale, -3 * scale)
	local textWidth = width - iconSize - 26 * scale
	FitSingleLine(card.label, LootLabel(f), textWidth)
	card.name = card:CreateFontString(nil, "OVERLAY")
	card.name:SetFont(SurvivorUI_FONT or "Fonts\\FRIZQT__.TTF", math.max(8, 16 + textSize) * scale, "OUTLINE")
	card.name:SetTextColor(color[1], color[2], color[3])
	card.name:SetPoint("TOPLEFT", card.label, "BOTTOMLEFT", 0, -2 * scale)
	FitSingleLine(card.name, tostring(f.name or ""), textWidth)
	card.stats = card:CreateFontString(nil, "OVERLAY")
	card.stats:SetFont(SurvivorUI_FONT or "Fonts\\FRIZQT__.TTF", 12 * scale, "OUTLINE")
	card.stats:SetTextColor(0.3, 1, 0.3)
	card.stats:SetPoint("TOPLEFT", card.name, "BOTTOMLEFT", 0, -2 * scale)
	FitSingleLine(card.stats, AZS_AffixText and AZS_AffixText(card.affixes, ", ") or card.affixes, textWidth)
	card.baseHeight = height
	card:SetHeight(card.baseHeight)
	card:SetScript("OnEnter", function() ExpandLoot(this) end)
	card:SetScript("OnLeave", function() CollapseLoot(this) end)
	Paint(card)
	return card
end
local function ShowToast(kind, data, name, force)
	if not force then
		if DB().toastsEnabled == false then return end
		if kind == "loot" and DB().toastsLoot == false then return end
		if kind == "trophy" and DB().toastsTrophies == false then return end
		if kind == "achievement" and DB().toastsAchievements == false then return end
	end
	Reanchor()
	local maximum = Number("toastsMaximum", 4, 1, 8)
	while table.getn(active) >= maximum do Release(active[1]) end
	local card = kind == "loot" and NewLootCard(data) or NewCard(kind, data, name)
	card.age, card.hold = 0, Number("toastsDuration", 5, 2, 15)
	card:SetAlpha(0); table.insert(active, card); Restack()
	card:SetScript("OnUpdate", function()
		if not this.hovered then this.age = this.age + arg1 end
		if this.flash then
			local progress = math.min(1, this.age / 1.5)
			local size = this.iconSize * (1 + 2.2 * progress)
			this.flash:SetWidth(size); this.flash:SetHeight(size); this.flash:SetAlpha(1 - progress)
		end
		local alpha = math.min(1, this.age / 0.25)
		if this.age > this.hold then alpha = math.max(0, 1 - (this.age - this.hold) / 0.6) end
		if alpha <= 0 and this.age > this.hold then Release(this); Restack(); return end
		this:SetAlpha(alpha)
	end)
	card:Show()
end

AZS.On("AZSLOOT", function(msg)
	if not CustomLootEnabled() then return end
	local f = AZS_Fields(msg)
	SuppressNative("loot")
	ShowToast("loot", f)
end)
AZS.On("AZSACHV", function(msg)
	if DB().toastsEnabled == false then return end
	SuppressNative("achievement")
	if DB().toastsAchievements == false then return end
	local f = AZS_Fields(msg)
	ShowToast("achievement", f.icon or "Achievement_Level_80", tostring(f.name or ""))
end)
AZS.On("AZSTROPHY", function(msg)
	if DB().toastsEnabled == false then return end
	SuppressNative("trophy")
	if DB().toastsTrophies == false then return end
	local f = AZS_Fields(msg)
	local name, copies = tostring(f.name or ""), math.floor(tonumber(f.n) or 1)
	if copies > 1 then name = name .. " x" .. copies end
	ShowToast("trophy", f.icon or "INV_Misc_QuestionMark", name)
end)
function SurvivorUI_ToastsSample()
	local loot = {
		rarity = 3, icon = "INV_Chest_Cloth_17", name = "Ancient Fang",
		ilvl = 80, slot = "head", stats = "Critical Strike^!Haste^#Power", stars = 3, up = 1, use = 1,
	}
	ShowToast("loot", loot, nil, true)
	ShowToast("trophy", "INV_Misc_MonsterFang_01", "Ancient Fang x2", true)
	ShowToast("achievement", "Achievement_General", "First Blood", true)
end
function SurvivorUI_ToastsRefresh()
	SyncNativeLoot()
	Reanchor()
	for i = 1, table.getn(active) do Paint(active[i]) end
	Restack()
end
