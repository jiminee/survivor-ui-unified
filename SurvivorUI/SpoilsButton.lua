-- Survivor UI - Copyright (C) 2026 jiminee - GPL-3.0
-- Reborn development: jiminee.
-- Unified source: https://github.com/jiminee/survivor-ui-unified
-- Survivor UI: the game's short results countdown and its "Show results" button.
--
-- Azeroth Survivors creates this small, unnamed frame in Spoils.lua. Its frame,
-- button and countdown remain owned by the game; this module only finds them
-- and gives them SurvivorUI's look and stacking order.

if SurvivorUI_Standby then return end

local FLAT = "Interface\\ChatFrame\\ChatFrameBackground"
local FONT_BUMP = SurvivorUI_FONT_BUMP or 0
local ACCENT = SurvivorUI_ACCENT or { 1, 0.82, 0 }
local TEXT = { 0.9, 0.9, 0.92 }
local MUTED = { 0.6, 0.6, 0.65 }

-- The game keeps the results frame local, so identify it by its fixed layout
-- and the localized label on its one action button, not by a guessed global.
local function IsResultsButton(button)
	if not button or button:GetObjectType() ~= "Button" then
		return false
	end
	if math.abs(button:GetWidth() - 182) > 1 or math.abs(button:GetHeight() - 26) > 1 then
		return false
	end
	local label = button:GetText()
	local localized = AZS_L and AZS_L["Show results"]
	return label ~= nil and (label == localized or label == "Show results")
end

-- The clock is the only FontString made directly on the game's card backdrop.
local function ClockOn(frame)
	local regions = { frame:GetRegions() }
	for index = 1, table.getn(regions) do
		local region = regions[index]
		if region and region:GetObjectType() == "FontString" then
			return region
		end
	end
end

-- Find the game's unnamed 368-by-42 results frame among UIParent's children.
local function FindResults()
	local roots = { UIParent:GetChildren() }
	for index = 1, table.getn(roots) do
		local frame = roots[index]
		if frame and frame:GetObjectType() == "Frame"
			and math.abs(frame:GetWidth() - 368) < 1
			and math.abs(frame:GetHeight() - 42) < 1 then
			local children = { frame:GetChildren() }
			local button, backdrop, clock
			for childIndex = 1, table.getn(children) do
				local child = children[childIndex]
				if IsResultsButton(child) then
					button = child
				elseif child and child:GetObjectType() == "Frame" then
					local text = ClockOn(child)
					if text then
						backdrop, clock = child, text
					end
				end
			end
			if button and backdrop and clock then
				return frame, button, backdrop, clock
			end
		end
	end
end

-- Keep the panel above SurvivorUI's FULLSCREEN panels. The Options window is
-- FULLSCREEN_DIALOG, a higher strata, so it stays above without being changed.
local function RaiseResults(frame, backdrop, button)
	local highest = UIParent:GetFrameLevel()
	local siblings = { UIParent:GetChildren() }
	for index = 1, table.getn(siblings) do
		local sibling = siblings[index]
		if sibling and sibling ~= frame and sibling:GetFrameStrata() == "FULLSCREEN" then
			highest = math.max(highest, sibling:GetFrameLevel())
		end
	end
	frame:SetFrameStrata("FULLSCREEN")
	frame:SetFrameLevel(highest + 20)
	-- The backdrop and button are children created before the parent was raised.
	-- Set their levels explicitly so the backdrop stays behind the button.
	backdrop:SetFrameLevel(frame:GetFrameLevel())
	button:SetFrameLevel(frame:GetFrameLevel() + 1)
end

-- Replace the game's tooltip-style card art with the same flat, dark surface
-- used by SurvivorUI's own panels; the game still owns the frame and its text.
local function StyleBackdrop(backdrop)
	backdrop:SetBackdrop({
		bgFile = FLAT,
		edgeFile = FLAT,
		edgeSize = 1,
		insets = { left = 1, right = 1, top = 1, bottom = 1 },
	})
	backdrop:SetBackdropColor(0.05, 0.05, 0.07, 0.97)
	backdrop:SetBackdropBorderColor(0.3, 0.3, 0.36, 1)
end

-- Hide the game's red three-slice textures, while leaving its button and click
-- handler intact. A flat backdrop and the existing FontString supply the look.
local function StyleButton(button)
	local regions = { button:GetRegions() }
	for index = 1, table.getn(regions) do
		local region = regions[index]
		if region and region:GetObjectType() == "Texture" then
			region:Hide()
		end
	end
	button:SetBackdrop({
		bgFile = FLAT,
		edgeFile = FLAT,
		edgeSize = 1,
		insets = { left = 1, right = 1, top = 1, bottom = 1 },
	})
	button:SetBackdropColor(0.12, 0.12, 0.15, 1)
	button:SetBackdropBorderColor(ACCENT[1] * 0.6, ACCENT[2] * 0.6, ACCENT[3] * 0.6, 1)

	local label = button:GetFontString()
	if label then
		label:SetFont(SurvivorUI_FONT or GameFontHighlight:GetFont(), 10 + FONT_BUMP, "OUTLINE")
		label:SetTextColor(TEXT[1], TEXT[2], TEXT[3])
	end

	-- Add a restrained hover response without replacing the game's click script.
	if button.HookScript then
		button:HookScript("OnEnter", function(self)
			self:SetBackdropColor(ACCENT[1] * 0.18, ACCENT[2] * 0.18, ACCENT[3] * 0.18, 1)
			self:SetBackdropBorderColor(ACCENT[1], ACCENT[2], ACCENT[3], 1)
		end)
		button:HookScript("OnLeave", function(self)
			self:SetBackdropColor(0.12, 0.12, 0.15, 1)
			self:SetBackdropBorderColor(ACCENT[1] * 0.6, ACCENT[2] * 0.6, ACCENT[3] * 0.6, 1)
		end)
	end
end

-- Use SurvivorUI's font and muted text color for the live countdown string.
local function StyleClock(clock)
	clock:SetFont(SurvivorUI_FONT or GameFontHighlight:GetFont(), 10 + FONT_BUMP, "OUTLINE")
	clock:SetTextColor(MUTED[1], MUTED[2], MUTED[3])
end

-- Apply once the game has created its local results frame. No game scripts,
-- button commands, visibility logic, or timer updates are replaced.
local function Apply()
	local frame, button, backdrop, clock = FindResults()
	if not frame then
		return false
	end
	if frame.SurvivorUIResultsStyled then
		return true
	end
	frame.SurvivorUIResultsStyled = true
	RaiseResults(frame, backdrop, button)
	StyleBackdrop(backdrop)
	StyleButton(button)
	StyleClock(clock)
	return true
end

-- Try immediately, then retry at addon/login boundaries in case the game addon
-- creates the results frame after SurvivorUI's files have loaded.
local watcher = CreateFrame("Frame")
watcher:RegisterEvent("ADDON_LOADED")
watcher:RegisterEvent("PLAYER_LOGIN")
watcher:SetScript("OnEvent", function()
	if Apply() then
		watcher:UnregisterAllEvents()
	end
end)
if Apply() then
	watcher:UnregisterAllEvents()
end
