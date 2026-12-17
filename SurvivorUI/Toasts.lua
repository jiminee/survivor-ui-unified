-- Survivor UI - Copyright (C) 2026 jiminee - GPL-3.0
-- Reborn development: jiminee.
-- Unified source: https://github.com/jiminee/survivor-ui-unified
-- SurvivorUI - Custom achievement and trophy toasts.
--
-- Achievement and trophy notifications are handled separately from the
-- game's loot notifications. Native achievement and trophy toasts are
-- suppressed while the custom SurvivorUI notifications are enabled.
--
-- Saved settings:
--   toastsEnabled         true to enable custom achievement/trophy toasts
--   toastsAchievements    false to hide achievement notifications
--   toastsTrophies        false to hide trophy notifications
--   toastsScale           overall toast scale
--   toastsIconSize        notification icon size
--   toastsTextSize        text-size step (-4..8; default 0)
--   toastsDuration        seconds to show a notification
--   toastsMaximum         maximum number of simultaneous notifications
--   toastsSpacing         vertical spacing between notifications
--   toastsTrophy*         trophy-specific appearance settings
--   toastsAchievement*    achievement-specific appearance settings

if SurvivorUI_Standby or not (SurvivorUI_IsReborn and SurvivorUI_IsReborn()) then return end

-- Return the addon's saved settings table, creating it if needed.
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
local function Number(key, fallback, low, high)
	return math.max(low, math.min(high, tonumber(DB()[key]) or fallback))
end
-- AZSLootAnchor is owned by the game and is not movable. Move a separate
-- transparent frame instead, then place the native anchor where it was left.
local function ToastWidth()
	return 280 * Number("toastsScale", 1, 0.5, 1.5)
end
local function ToastHeight()
	return math.max(58, Number("toastsIconSize", 44, 24, 64) + 14) * Number("toastsScale", 1, 0.5, 1.5)
end
local function ToastGap()
	return Number("toastsSpacing", 44, 0, 100) * Number("toastsScale", 1, 0.5, 1.5)
end

local mover = CreateFrame("Frame", nil, UIParent)
local function MatchAnchorScale()
	local parentScale = UIParent:GetEffectiveScale()
	local anchorScale = anchor:GetEffectiveScale()
	if parentScale and parentScale > 0 and anchorScale then
		mover:SetScale(anchorScale / parentScale)
	end
end
MatchAnchorScale()
mover:SetWidth(ToastWidth())
mover:SetHeight(ToastHeight())
mover:SetFrameStrata("LOW")
mover:SetAlpha(0)
mover:SetMovable(true)
mover:SetClampedToScreen(true)
mover:EnableMouse(false)
mover:Show()

local function SyncMoverToAnchor()
	mover:ClearAllPoints()
	-- Toast cards are top-right anchored to AZSLootAnchor, so the mover
	-- should describe that same footprint rather than its center.
	mover:SetPoint("TOPRIGHT", anchor, "TOPRIGHT")
end
local function SyncAnchorToMover()
	anchor:ClearAllPoints()
	anchor:SetPoint("TOPRIGHT", mover, "TOPRIGHT")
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
	local count = math.max(1, table.getn(active))
	local height = count * ToastHeight() + math.max(0, count - 1) * ToastGap()
	mover:SetWidth(ToastWidth())
	mover:SetHeight(height)
end
local function SaveAnchor()
	-- MoverUI has already stopped and snapped the helper frame at this point.
	SyncAnchorToMover()
	local left, bottom = anchor:GetLeft(), anchor:GetBottom()
	if left and bottom then DB().toastsLeft, DB().toastsBottom = left, bottom end
end
if SurvivorUI_RegisterMover then
	SyncMoverToAnchor()
	SurvivorUI_RegisterMover(mover, "Toasts", SaveAnchor, mover, function()
		anchor:ClearAllPoints()
		anchor:SetPoint("RIGHT", UIParent, "RIGHT", -80, 150)
		SyncMoverToAnchor()
	end)
	local restore = CreateFrame("Frame")
	restore:RegisterEvent("PLAYER_ENTERING_WORLD")
	restore:SetScript("OnEvent", Reanchor)
end

-- Loot.lua creates native toast frames as UIParent children. Its Achievement
-- and Trophy cards have no affixes; loot cards always carry the affixes field.
local function SuppressNative()
	local children = { UIParent:GetChildren() }
	for i = 1, table.getn(children) do
		local child = children[i]
		if child and child ~= anchor and type(child.age) == "number"
			and child.label and child.name and child.icon and child.stats and child.stars
			and child.affixes == nil and not child.survivorUIToast then
			-- Keep the game's own Animate/Release cleanup path intact.
			child.age = 1000
		end
	end
end

local function Appearance(kind)
	local prefix = kind == "trophy" and "toastsTrophy" or "toastsAchievement"
	local index = Number(prefix .. "Color", 1, 1, table.getn(palette))
	return prefix, palette[index]
end
local function Restack()
	local gap = ToastGap()
	local y = 0
	for i = 1, table.getn(active) do
		local card = active[i]
		card:ClearAllPoints()
		card:SetPoint("TOPRIGHT", anchor, "TOPRIGHT", 0, -y)
		y = y + card:GetHeight() + gap
	end
	UpdateMoverBounds()
end
local function Release(card)
	card:SetScript("OnUpdate", nil)
	card:Hide()
	for i = 1, table.getn(active) do
		if active[i] == card then table.remove(active, i); break end
	end
end
local function Paint(card)
	local prefix, color = Appearance(card.kind)
	card:SetBackdropColor(0.035, 0.035, 0.045, Number(prefix .. "Opacity", 0.92, 0, 1))
	if DB()[prefix .. "Border"] ~= false then
		card:SetBackdropBorderColor(color[1], color[2], color[3], 1)
	else
		card:SetBackdropBorderColor(0, 0, 0, 0)
	end
end
local function NewCard(kind, icon, name)
	local scale = Number("toastsScale", 1, 0.5, 1.5)
	local iconSize = Number("toastsIconSize", 44, 24, 64) * scale
	local textSize = Number("toastsTextSize", 0, -4, 8)
	local width, height = 280 * scale, math.max(58, Number("toastsIconSize", 44, 24, 64) + 14) * scale
	local card = CreateFrame("Frame", nil, anchor)
	card.survivorUIToast, card.kind = true, kind
	card:SetWidth(width); card:SetHeight(height); card:SetFrameStrata("FULLSCREEN")
	card:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8",
		edgeSize = 1, insets = { left = 1, right = 1, top = 1, bottom = 1 } })
	card.icon = card:CreateTexture(nil, "ARTWORK")
	card.icon:SetTexture("Interface\\Icons\\" .. (icon or "INV_Misc_QuestionMark"))
	card.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	card.icon:SetWidth(iconSize); card.icon:SetHeight(iconSize)
	card.icon:SetPoint("LEFT", card, "LEFT", 8 * scale, 0)
	card.title = card:CreateFontString(nil, "OVERLAY")
	card.title:SetFont(SurvivorUI_FONT or "Fonts\\FRIZQT__.TTF", math.max(7, 11 + textSize) * scale, "OUTLINE")
	card.title:SetText(kind == "trophy" and "TROPHY" or "ACHIEVEMENT")
	card.title:SetTextColor(1, 0.82, 0.35)
	card.title:SetPoint("TOPLEFT", card.icon, "TOPRIGHT", 10 * scale, -5 * scale)
	card.title:SetWidth(width - iconSize - 30 * scale)
	card.name = card:CreateFontString(nil, "OVERLAY")
	card.name:SetFont(SurvivorUI_FONT or "Fonts\\FRIZQT__.TTF", math.max(8, 16 + textSize) * scale, "OUTLINE")
	card.name:SetText(name or "")
	card.name:SetTextColor(1, 1, 1)
	card.name:SetPoint("TOPLEFT", card.title, "BOTTOMLEFT", 0, -2 * scale)
	card.name:SetWidth(width - iconSize - 30 * scale)
	Paint(card)
	return card
end
local function ShowToast(kind, icon, name, force)
	if not force then
		if DB().toastsEnabled == false then return end
		if kind == "trophy" and DB().toastsTrophies == false then return end
		if kind == "achievement" and DB().toastsAchievements == false then return end
	end
	Reanchor()
	local maximum = Number("toastsMaximum", 4, 1, 8)
	while table.getn(active) >= maximum do Release(active[1]) end
	local card = NewCard(kind, icon, name)
	card.age, card.hold = 0, Number("toastsDuration", 5, 2, 15)
	card:SetAlpha(0)
	table.insert(active, card)
	Restack()
	card:SetScript("OnUpdate", function()
		this.age = this.age + arg1
		local alpha = math.min(1, this.age / 0.25)
		if this.age > this.hold then alpha = math.max(0, 1 - (this.age - this.hold) / 0.6) end
		if alpha <= 0 and this.age > this.hold then Release(this); Restack(); return end
		this:SetAlpha(alpha)
	end)
	card:Show()
end

-- AZS routes handlers in registration order. The game's handlers are already
-- registered when this addon loads, so only their just-created achievement /
-- trophy frames are retired; AZSLOOT frames are deliberately excluded.
AZS.On("AZSACHV", function(msg)
	if DB().toastsEnabled == false then return end
	SuppressNative()
	local f = AZS_Fields(msg)
	ShowToast("achievement", f.icon or "Achievement_Level_80", tostring(f.name or ""))
end)
AZS.On("AZSTROPHY", function(msg)
	if DB().toastsEnabled == false then return end
	SuppressNative()
	local f = AZS_Fields(msg)
	local name, copies = tostring(f.name or ""), math.floor(tonumber(f.n) or 1)
	if copies > 1 then name = name .. " x" .. copies end
	ShowToast("trophy", f.icon or "INV_Misc_QuestionMark", name)
end)

function SurvivorUI_ToastsSample()
	-- Use the real toast renderer, but bypass the master and per-kind switches
	-- so both styles can be inspected without creating game events.
	ShowToast("trophy", "INV_Misc_MonsterFang_01", "Ancient Fang x2", true)
	ShowToast("achievement", "Achievement_General", "First Blood", true)
end

function SurvivorUI_ToastsRefresh()
	Reanchor()
	for i = 1, table.getn(active) do Paint(active[i]) end
	Restack()
end
