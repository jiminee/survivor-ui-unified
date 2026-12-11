-- Survivor UI - Copyright (C) 2026 jiminee - GPL-3.0
-- Reborn development: jiminee.
-- Unified source: https://github.com/jiminee/survivor-ui-unified
-- Survivor UI: Reborn's Divine Steed / Dash button, kept apart from Original game's UI.
--
-- Reborn's Dash.lua owns the ability state and AZS_Dash() action. This module
-- mirrors the public AZS_DASH snapshot and calls that same action; it never
-- edits the game's spell, charge, cooldown or movement logic.

if SurvivorUI_Standby then return end

-- The Reborn API is the reliable game-mode gate. Do not even look up the
-- native AZSDashButton unless this addon is running in Reborn.
if not SurvivorUI_IsReborn() then return end

local FLAT = "Interface\\ChatFrame\\ChatFrameBackground"
local SIZE = 34
local GEM = 10
local PIPS = 4
local ACCENT = SurvivorUI_ACCENT or { 1, 0.82, 0 }
-- Reborn owns these translations; use them so our tooltip matches the native one.
local L = AZS_L or {}
local function T(value)
	return L[value] or value
end

local function DB()
	SurvivorUIDB = SurvivorUIDB or {}
	return SurvivorUIDB
end

local function OurButtonOn()
	return not SurvivorUI_Feature or SurvivorUI_Feature("dashButton")
end

local function NativeButtonOn()
	return not OurButtonOn() and not DB().noGameDash
end

local function DashState()
	return type(AZS_DASH) == "table" and AZS_DASH or nil
end

local function DashName(d)
	-- Use the same translated names as Reborn's native button.
	if d and d.k == "steed" then
		return T("Divine Steed")
	end
	return T("Dash")
end

local function DashIcon(d)
	if d and d.k == "steed" then
		return "Interface\\Icons\\Ability_Mount_RidingHorse"
	end
	return "Interface\\Icons\\Ability_Rogue_Sprint"
end

-- The custom button uses the same ability action as the game's own button.
local button = CreateFrame("Button", "SurvivorUIDashButton", UIParent)
button:SetWidth(SIZE)
button:SetHeight(SIZE)
button:SetFrameStrata("MEDIUM")
button:SetMovable(true)
button:SetClampedToScreen(true)
button:RegisterForClicks("LeftButtonUp")
button:Hide()

-- A quiet dark backing and a round, cropped icon keep it in SurvivorUI's style.
button.back = button:CreateTexture(nil, "BACKGROUND")
button.back:SetTexture(FLAT)
button.back:SetVertexColor(0.035, 0.035, 0.045, 0.96)
button.back:SetAllPoints(button)

button.icon = button:CreateTexture("SurvivorUIDashButtonIcon", "ARTWORK")
button.icon:SetWidth(SIZE - 4)
button.icon:SetHeight(SIZE - 4)
button.icon:SetPoint("CENTER", button, "CENTER", 0, 0)

local function SetIcon(path)
	-- Use the same circular portrait mask as Reborn's own dash button when available.
	if SetPortraitToTexture then
		SetPortraitToTexture(button.icon:GetName(), path)
	else
		button.icon:SetTexture(path)
		button.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	end
end

-- The accent rim is intentionally simple; it does not depend on Reborn art APIs.
button.rim = button:CreateTexture(nil, "OVERLAY")
button.rim:SetTexture(FLAT)
button.rim:SetVertexColor(ACCENT[1], ACCENT[2], ACCENT[3], 0.9)
button.rim:SetWidth(SIZE)
button.rim:SetHeight(1)
button.rim:SetPoint("TOP", button, "TOP", 0, 0)
button.rimBottom = button:CreateTexture(nil, "OVERLAY")
button.rimBottom:SetTexture(FLAT)
button.rimBottom:SetVertexColor(ACCENT[1], ACCENT[2], ACCENT[3], 0.9)
button.rimBottom:SetWidth(SIZE)
button.rimBottom:SetHeight(1)
button.rimBottom:SetPoint("BOTTOM", button, "BOTTOM", 0, 0)

button.cooldown = CreateFrame("Cooldown", nil, button)
button.cooldown:SetAllPoints(button.icon)
button.cooldown:SetFrameLevel(button:GetFrameLevel() + 2)
button.cooldown:Hide()

-- Charge gems sit below the icon, as on the native button.
button.pips = {}
for i = 1, PIPS do
	local holder = CreateFrame("Frame", nil, button)
	holder:SetWidth(GEM)
	holder:SetHeight(GEM)
	local gem = holder:CreateTexture(nil, "ARTWORK")
	gem:SetTexture(FLAT)
	gem:SetWidth(GEM - 1)
	gem:SetHeight(GEM - 1)
	gem:SetPoint("CENTER", holder, "CENTER")
	gem.holder = holder
	button.pips[i] = gem
end

button.key = button:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
button.key:SetPoint("TOP", button, "BOTTOM", 0, -17)
button.key:SetTextColor(0.86, 0.86, 0.9)
button.key:SetShadowColor(0, 0, 0, 1)
button.key:SetShadowOffset(1, -1)

-- Reborn's controller mode replaces the text hint with its A / RT glyphs.
if AZS_PAD and AZS_PAD.OnDevice then
	button.padGlyphs = CreateFrame("Frame", nil, button)
	button.padGlyphs:SetHeight(20)
	button.padGlyphs:SetFrameLevel(button:GetFrameLevel() + 5)
	button.padGlyphs:Hide()
	AZS_PAD.OnDevice(function(active)
		local glyphs = button.padGlyphs
		if active then
			glyphs:SetWidth(AZS_PAD.GlyphRow(glyphs, { { "A" }, { "RT" } }, 20, 10, 2))
			glyphs:ClearAllPoints()
			glyphs:SetPoint("CENTER", button.key, "CENTER", 0, 0)
			glyphs:Show()
		else
			glyphs:Hide()
		end
	end)
end

local phase, cardsUp, heldAt
local dashAvailable = false
local native

local function KeyText()
	-- A controller uses its button glyphs instead of a keyboard hint.
	if AZS_PAD and AZS_PAD.active then return "" end
	local key = GetBindingKey and GetBindingKey("AZS_DASH")
	if AZS_SETTINGS and AZS_SETTINGS.dashShift ~= false then
		local shift = T("Shift")
		return key and (shift .. " / " .. key) or shift
	end
	return key or ""
end

-- Keep the native tooltip's class descriptions available if Reborn enables
-- class-specific dash text again; CLASS_DASHES is currently false in Dash.lua.
local CLASS_DASHES = false
local CLASS_TEXT = {
	WARRIOR = "Leap ahead. The landing throws the enemies around you back and stuns them.",
	PALADIN = "Rush ahead, leaving holy ground that heals every hero in it.",
	HUNTER = "Leap backward and leave a Frost Trap where you stood.",
	ROGUE = "Step behind the nearest elite or enemy. Your next hit is a sure critical strike.",
	PRIEST = "Leap ahead and gain a shield as you land.",
	SHAMAN = "Rush ahead as a wolf. Every enemy you pass takes a spark of lightning.",
	MAGE = "Teleport ahead. A Mirror Image stays behind and bursts.",
	WARLOCK = "Lay a Demonic Circle and rush ahead. Press again while it stands to teleport back in a burst of shadow.",
	DRUID = "Pounce at the enemy ahead. Every enemy on your way bleeds.",
	DEATHKNIGHT = "Leap ahead and mark the nearest enemy where you land. If it dies while marked, a ghoul rises for you.",
	MONK = "Roll ahead, out of the press.",
	DEMONHUNTER = "Rush ahead in a streak of fel fire, and glide on.",
}

local function PaintCooldown(d)
	if (d.cd or 0) > 0 and (d.n or 0) < (d.m or 2) then
		local recharge = d.rc or 6
		local held = heldAt and (GetTime() - heldAt) or 0
		button.cooldown:SetCooldown((d.at or GetTime()) + held - (recharge - d.cd), recharge)
		button.cooldown:Show()
	else
		button.cooldown:Hide()
	end
end

local function Paint()
	local d = DashState()
	if not d or not d.seen or d.off == 1 then
		button:Hide()
		return
	end

	SetIcon(DashIcon(d))
	local most = math.min(d.m or 2, PIPS)
	local step = GEM + 3
	for i = 1, PIPS do
		local gem = button.pips[i]
		if i <= most then
			local x = (i - (most + 1) / 2) * step
			local y = -3 - (1 - math.abs(x) / (step * 2)) * 2
			gem.holder:ClearAllPoints()
			gem.holder:SetPoint("CENTER", button, "BOTTOM", x, y - GEM / 2)
			if i <= (d.n or 0) then
				gem:SetVertexColor(0.72, 0.56, 0.2, 1)
			else
				gem:SetVertexColor(0.12, 0.12, 0.14, 1)
			end
			gem.holder:Show()
		else
			gem.holder:Hide()
		end
	end

	-- Dim the icon when every charge is spent; restore it as soon as one returns.
	local shade = (d.n or 0) == 0 and 0.4 or 0.88
	button.icon:SetVertexColor(shade, shade, shade)
	button.key:SetText(KeyText())
	PaintCooldown(d)

	-- A gold rim while riding and a warmer one for the legendary dash.
	if d.k == "steed" and (d.rd or 0) > 0 then
		button.rim:SetVertexColor(1, 0.82, 0.3, 1)
		button.rimBottom:SetVertexColor(1, 0.82, 0.3, 1)
	elseif (d.lg or 0) == 1 then
		button.rim:SetVertexColor(1, 0.48, 0.08, 1)
		button.rimBottom:SetVertexColor(1, 0.48, 0.08, 1)
	else
		button.rim:SetVertexColor(ACCENT[1], ACCENT[2], ACCENT[3], 0.9)
		button.rimBottom:SetVertexColor(ACCENT[1], ACCENT[2], ACCENT[3], 0.9)
	end

	button:Show()
end

local function ApplyVisibility()
	local ours = OurButtonOn()
	if ours then
		Paint()
	else
		button:Hide()
	end

	-- The native button can re-show itself on every AZSDASH line. Hooking its
	-- OnShow script below makes the native/SurvivorUI choice persistent.
	if native then
		if NativeButtonOn() then
			if dashAvailable then native:Show() end
		else
			native:Hide()
		end
	end
end

button:SetScript("OnClick", function()
	if type(AZS_Dash) == "function" then AZS_Dash() end
end)
button:SetScript("OnEnter", function(self)
	local d = DashState() or {}
	local isSteed = d.k == "steed"
	GameTooltip:SetOwner(self, "ANCHOR_TOP")
	GameTooltip:SetText(DashName(d), 1, 0.82, 0)
	GameTooltip:AddLine(string.format(T("%d of %d charges · one back every %.1f sec"), d.n or 0, d.m or 2, d.rc or 6), 0.6, 0.6, 0.6)
	if isSteed then
		-- These are the two native Divine Steed explanation lines.
		GameTooltip:AddLine(T("Mount up and ride much faster for a few seconds. Your spells keep casting."), 1, 1, 1, true)
		GameTooltip:AddLine(T("Rides the mount you chose in the shop, else your class's or your people's own. Pressing again while riding does nothing, so a double tap spends one charge."), 0.8, 0.8, 0.8, true)
	elseif CLASS_DASHES then
		-- Match Dash.lua's class-specific description branch if it is enabled.
		local _, class = UnitClass("player")
		local description = CLASS_TEXT[class or "WARRIOR"] or CLASS_TEXT.WARRIOR
		GameTooltip:AddLine(T(description), 1, 1, 1, true)
	else
		GameTooltip:AddLine(T("A quick jump the way you move."), 1, 1, 1, true)
	end
	if not isSteed then
		GameTooltip:AddLine(T("Untouchable for a moment while you dash. Goes where you move, or where you face."), 0.8, 0.8, 0.8, true)
	end
	if (d.lg or 0) == 1 then
		GameTooltip:AddLine(T("Legendary dash"), 1, 0.5, 0)
	end
	GameTooltip:AddLine(string.format(T("Key: %s"), KeyText()), 0.5, 0.8, 1)
	GameTooltip:Show()
end)
button:SetScript("OnLeave", function() GameTooltip:Hide() end)

-- Keep the swipe moving while paused/choosing, matching the native button's
-- held-time correction for 3.3.5a cooldown frames.
button:SetScript("OnUpdate", function()
	local d = DashState()
	if d and heldAt then PaintCooldown(d) end
end)

local function HoldCooldown()
	local hold = phase == "paused" or phase == "choosing" or cardsUp
	if hold and not heldAt then
		heldAt = GetTime()
	elseif not hold and heldAt then
		-- Dash.lua adjusts the shared AZS_DASH.at itself; do not adjust it twice.
		heldAt = nil
	end
	local d = DashState()
	if d then PaintCooldown(d) end
end

-- Reborn broadcasts the same state updates consumed by its native button.
AZS.On("AZSDASH", function(msg)
	local fields = AZS_Fields and AZS_Fields(msg) or {}
	local d = DashState()
	if d then
		d.off = tonumber(fields.off) or 0
		d.seen = true
		-- The native handler refreshes its held-time anchor on each server line.
		if heldAt then heldAt = d.at or GetTime() end
	end
	dashAvailable = d and d.off ~= 1 or false
	ApplyVisibility()
end)
AZS.On("AZSEND", function()
	dashAvailable = false
	button:Hide()
	if native and NativeButtonOn() then native:Hide() end
end)
AZS.On("AZSRUN", function(msg)
	local fields = AZS_Fields and AZS_Fields(msg) or {}
	phase = fields.ph
	HoldCooldown()
end)
AZS.On("AZSCARDS", function(msg)
	cardsUp = (string.match(msg or "", ";c=(.*)$") or "") ~= ""
	HoldCooldown()
end)

-- Watch the native button only after the Reborn API gate above has passed.
local function FindNative()
	if native then return end
	native = getglobal("AZSDashButton")
	if not native then return end
	if native.HookScript then
		native:HookScript("OnShow", function()
			if not NativeButtonOn() then native:Hide() end
		end)
	end
	ApplyVisibility()
end

local watcher = CreateFrame("Frame")
watcher:RegisterEvent("ADDON_LOADED")
watcher:RegisterEvent("PLAYER_ENTERING_WORLD")
watcher:RegisterEvent("UPDATE_BINDINGS")
watcher:SetScript("OnEvent", function(self, event, arg1)
	if event == "ADDON_LOADED" then
		FindNative()
	elseif event == "PLAYER_ENTERING_WORLD" then
		FindNative()
		phase, cardsUp, heldAt = nil, nil, nil
		dashAvailable = false
		button:Hide()
		if native and not NativeButtonOn() then native:Hide() end
	elseif event == "UPDATE_BINDINGS" then
		if button:IsShown() then Paint() end
	end
end)
FindNative()

-- A dedicated saved position, independent of the action bar and native button.
local function Place(x, y)
	button:ClearAllPoints()
	button:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", x, y)
end

local function SavePlace()
	local left, bottom = button:GetLeft(), button:GetBottom()
	if not (left and bottom) then return end
	DB().dashButtonLeft = math.floor(left + 0.5)
	DB().dashButtonBottom = math.floor(bottom + 0.5)
end

local function RestorePlace()
	button:ClearAllPoints()
	local db = SurvivorUIDB
	if db and db.dashButtonLeft and db.dashButtonBottom then
		button:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", db.dashButtonLeft, db.dashButtonBottom)
	else
		button:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", 440, 48)
	end
end

local moveHandle = SurvivorUI_RegisterMover and SurvivorUI_RegisterMover(button, "Steed / Dash", SavePlace, nil, RestorePlace)
local placeLoader = CreateFrame("Frame")
placeLoader:RegisterEvent("PLAYER_ENTERING_WORLD")
placeLoader:SetScript("OnEvent", RestorePlace)

-- ModuleCheck's native-version checkbox calls this after its setting changes.
SurvivorUI_GameHud = SurvivorUI_GameHud or {}
SurvivorUI_GameHud.dash = ApplyVisibility
SurvivorUI_DashButtonApply = ApplyVisibility
