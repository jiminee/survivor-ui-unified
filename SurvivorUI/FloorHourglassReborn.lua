-- Survivor UI - Copyright (C) 2026 jiminee - GPL-3.0
-- Reborn development: jiminee.
-- Unified source: https://github.com/jiminee/survivor-ui-unified
-- Survivor UI - Reborn: a small gold hourglass at the foot of a spell's action button
-- while its cooldown is at the game's floor. This file is Reborn-only; the
-- Original edition retains its separate FloorHourglass.lua implementation.
--
if SurvivorUI_Standby then return end
if not (SurvivorUI_IsReborn and SurvivorUI_IsReborn()) then return end

-- Reborn's live AZS_SPELLS[].cdmax is the effective cooldown, including
-- reductions already applied by the game. Immunity floors reflect the
-- changelog's minimum recast intervals and capped buff durations:
-- 10-4 for five 4-second immunities, 10-3 for Cloak/Blur, and 12-5 for
-- Divine Shield. General and Hellfire floors plus OWN_WAY are based on the
-- reference implementation's reverse-engineered findings and need runtime
-- confirmation against the current game build.

local ART = "Interface\\AddOns\\SurvivorUI\\Art\\"

-- Reborn enforces a minimum cooldown of 20% of the spell's base
-- cooldown. AZS_SPELLS[].cdmax is rounded to one decimal by the API, so
-- compare against the calculated floor with a half-tenth tolerance.
local FLOOR_PCT = 0.20
local BASE_COOLDOWNS = {}
local FLOORS = {
	hellfire = 0.5,
	shield_wall = 6,
	ice_block = 6,
	dispersion = 6,
	aspect_of_the_turtle = 6,
	icebound_fortitude = 6,
	cloak_of_shadows = 7,
	blur = 7,
	divine_shield = 7,
}
-- Reborn reference implementation's special family-11 exclusions:
-- each its own least, over its proc rate (bloodrage 8, lightwell 6,
-- soul_fire 3, polymorph 3, seal_fate 2, hunters_mark 2); redemption and
-- faerie_fire have no cooldown (0 sent).
local OWN_WAY = {
	bloodrage = true, lightwell = true, soul_fire = true, polymorph = true,
	seal_fate = true, hunters_mark = true, redemption = true, faerie_fire = true,
}

local SIZE = 14         -- the hourglass's side, at the bar's own size
local BELOW = 3         -- how far it reaches under the button's bottom edge

local function Field(entry, name, index)
	if entry[name] ~= nil then
		return entry[name]
	end
	return entry[index]
end

-- The TOC loads SpellsDataReborn.lua before this file, so the shared
-- catalog is ready here. Keep one lookup for the session.
for _, spells in pairs(SURVIVORUI_REBORN_SPELLS) do
	for index = 1, table.getn(spells or {}) do
		local spell = spells[index]
		local key = spell and spell[1]
		local base = spell and tonumber(spell[4])
		if key and base and base > 0 then
			BASE_COOLDOWNS[key] = base
		end
	end
end

-- A spell's cooldown, by its key in AZS_SPELLS and the cdmax the game sent,
-- as near as the game's one-decimal value tells it, and its floor while at it.
function SurvivorUI_TrueCooldown(key, cdmax)
	cdmax = tonumber(cdmax) or 0
	if not key or cdmax <= 0 or OWN_WAY[key] then
		return cdmax, nil
	end
	local floor = FLOORS[key]
	if not floor then
		local base = BASE_COOLDOWNS[key]
		if base then
			floor = base * FLOOR_PCT
		end
	end
	if not floor then
		return cdmax, nil
	end
	if math.abs(cdmax - floor) < 0.051 then
		return floor, floor
	end
	return cdmax, nil
end

local function On()
	local db = SurvivorUIDB
	return not db or (db.counters ~= false and db.floorHourglass ~= false)
end

local function Running()
	if not (AZS_GetPhase and AZS_SPELLS) then
		return false
	end
	local phase = AZS_GetPhase()
	return phase and phase ~= "ready"
end

-- "holy_wrath" as the build list names it, "Holy Wrath" (BuildList.lua).
local function NameOf(key)
	if SurvivorUI_SpellKeyName then
		return SurvivorUI_SpellKeyName(key)
	end
	return (string.gsub(key or "?", "_", " "))
end

local function Tip()
	local mark = this
	mark.over = true
	-- Over the button, clear of a counter over it (DotCounter.lua): placed by
	-- hand, as the game's ANCHOR_TOP put it at the left, over the hero's frame.
	GameTooltip:SetOwner(mark, "ANCHOR_NONE")
	GameTooltip:ClearAllPoints()
	GameTooltip:SetPoint("BOTTOM", mark:GetParent(), "TOP", 0, 22)
	GameTooltip:AddLine(SurvivorUI_Native(NameOf(mark.key)), 1, 0.82, 0)
	local seconds = SurvivorUI_CooldownText and SurvivorUI_CooldownText(mark.floor) or (mark.floor.."s")
	GameTooltip:AddLine(SurvivorUI_TF("At its fastest: {1}, the game's floor. More haste or cooldown cards do nothing for this spell.", seconds), 1, 1, 1, 1)
	GameTooltip:Show()
end

local function Untip()
	if this.over then
		this.over = nil
		GameTooltip:Hide()
	end
end

local marks = {}        -- [action button] = its hourglass

local function Mark(button)
	local mark = marks[button]
	if mark then
		return mark
	end
	mark = CreateFrame("Frame", nil, button)
	mark:SetWidth(SIZE)
	mark:SetHeight(SIZE)
	mark:SetPoint("BOTTOM", button, "BOTTOM", 0, -BELOW)
	-- Over the button's cooldown sweep, which is a frame of its own.
	mark:SetFrameLevel(button:GetFrameLevel() + 4)
	mark.art = mark:CreateTexture(nil, "OVERLAY")
	mark.art:SetAllPoints(mark)
	mark.art:SetTexture(ART.."FloorHourglass")
	mark:EnableMouse(true)
	mark:SetScript("OnEnter", Tip)
	mark:SetScript("OnLeave", Untip)
	mark:SetScript("OnHide", Untip)
	mark:Hide()
	marks[button] = mark
	return mark
end

local frame = CreateFrame("Frame")
local wait = 0
frame:SetScript("OnUpdate", function()
	wait = wait + arg1
	if wait < 0.25 then
		return
	end
	wait = 0
	local lit = {}
	if On() and Running() then
		local count = table.getn(AZS_SPELLS)
		for index = 1, count do
			local entry = AZS_SPELLS[index] or {}
			local key = Field(entry, "key", 1)
			local _, floor = SurvivorUI_TrueCooldown(key, Field(entry, "cdmax", 5))
			local slot = SurvivorUI_SpellSlot and SurvivorUI_SpellSlot(index) or index
			local button = floor and getglobal("ActionButton"..slot)
			if button and button:IsVisible() then
				local mark = Mark(button)
				mark.key, mark.floor = key, floor
				mark:Show()
				lit[mark] = true
			end
		end
	end
	for _, mark in pairs(marks) do
		if not lit[mark] then
			mark:Hide()
		end
	end
end)
