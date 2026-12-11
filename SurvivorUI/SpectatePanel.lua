-- Survivor UI - Copyright (C) 2026 jiminee - GPL-3.0
-- Reborn development: jiminee.
-- Unified source: https://github.com/jiminee/survivor-ui-unified
-- Survivor UI: Reborn's co-op spectating panel, styled in place.
--
-- Azeroth Survivors owns the spectator state, camera, navigation and revive
-- messaging. This module changes presentation only; it never replaces the
-- panel, its buttons, their scripts, or the game's visibility decisions.

if SurvivorUI_Standby then return end

-- This module is Reborn-only. Original does not expose the Reborn API and
-- must never have its native interface inspected or changed by this file.
if not SurvivorUI_IsReborn() then return end

local FLAT = "Interface\\ChatFrame\\ChatFrameBackground"
local ACCENT = SurvivorUI_ACCENT or { 1, 0.82, 0 }
local FONT = "Fonts\\FRIZQT__.TTF"

local function PaintFont(region, size, color)
	-- Keep the existing text and anchors; only replace its type treatment.
	if not region or not region.SetFont then return end
	region:SetFont(FONT, size, "OUTLINE")
	region:SetShadowColor(0, 0, 0, 0.9)
	region:SetShadowOffset(1, -1)
	if color then
		region:SetTextColor(color[1], color[2], color[3])
	end
end

local function PaintPanel(frame)
	if not frame or frame.survivorUIStyled then return end
	frame.survivorUIStyled = true

	-- Keep the game's size and positioning, while replacing its ornate card
	-- with SurvivorUI's quiet dark surface and a one-pixel accent border.
	frame:SetBackdrop({
		bgFile = FLAT,
		edgeFile = FLAT,
		edgeSize = 1,
		insets = { left = 1, right = 1, top = 1, bottom = 1 },
	})
	frame:SetBackdropColor(0.035, 0.04, 0.05, 0.96)
	frame:SetBackdropBorderColor(ACCENT[1], ACCENT[2], ACCENT[3], 0.9)

	-- A narrow accent rule gives the panel a clear top edge without changing
	-- its dimensions or the placement of any native content.
	local rule = frame:CreateTexture(nil, "BORDER")
	rule:SetTexture(FLAT)
	rule:SetVertexColor(ACCENT[1], ACCENT[2], ACCENT[3], 0.95)
	rule:SetHeight(2)
	rule:SetPoint("TOPLEFT", frame, "TOPLEFT", 1, -1)
	rule:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -1, -1)
	frame.survivorUIRule = rule

	-- The four direct font strings are created in this order by Spectate.lua:
	-- title, level, revive state and keyboard hint. Styling by order avoids
	-- depending on text that is only populated after the first downed event.
	local fontStrings = {}
	local regionCount = select("#", frame:GetRegions())
	for i = 1, regionCount do
		local region = select(i, frame:GetRegions())
		if region and region.GetObjectType and region:GetObjectType() == "FontString" then
			table.insert(fontStrings, region)
		end
	end
	local titleText = fontStrings[1]
	if titleText then PaintFont(titleText, 15, ACCENT) end
	if fontStrings[2] then PaintFont(fontStrings[2], 11, { 0.82, 0.84, 0.88 }) end
	if fontStrings[3] then PaintFont(fontStrings[3], 11, { 0.9, 0.86, 0.72 }) end
	if fontStrings[4] then PaintFont(fontStrings[4], 10, { 0.65, 0.67, 0.72 }) end

	-- The health bar is named by the game. Preserve its live value and the
	-- green-to-red health color chosen by Spectate.lua's Paint() function.
	local health = getglobal("AZSSpectateHealth")
	if health then
		health:SetStatusBarTexture(FLAT)
		local text = health:GetRegions()
		local n = select("#", health:GetRegions())
		for i = 1, n do
			local region = select(i, health:GetRegions())
			if region and region.GetObjectType and region:GetObjectType() == "FontString" then
				PaintFont(region, 11, { 0.96, 0.96, 0.96 })
			end
		end
	end

	-- Previous/next are unnamed native Button children. Restyle them in
	-- place, retaining their dimensions, anchors, click handlers, tooltips,
	-- and (most importantly) the game's own Show()/Hide() decisions.
	local children = { frame:GetChildren() }
	for _, child in ipairs(children) do
		if child and child.GetObjectType and child:GetObjectType() == "Button" then
			child:SetBackdrop({
				bgFile = FLAT,
				edgeFile = FLAT,
				edgeSize = 1,
				insets = { left = 1, right = 1, top = 1, bottom = 1 },
			})
			child:SetBackdropColor(0.07, 0.075, 0.09, 0.98)
			child:SetBackdropBorderColor(ACCENT[1], ACCENT[2], ACCENT[3], 0.75)

			-- Tint the existing arrow artwork; do not replace it or its scripts.
			local normal = child:GetNormalTexture()
			if normal then
				normal:SetVertexColor(ACCENT[1], ACCENT[2], ACCENT[3], 1)
			end
			local pushed = child:GetPushedTexture()
			if pushed then
				pushed:SetVertexColor(1, 1, 1, 1)
			end
		end
	end

	-- Accent changes are shared with SurvivorUI's other modules.
	if SurvivorUI_OnAccent then
		SurvivorUI_OnAccent(function()
			local a = SurvivorUI_ACCENT or ACCENT
			frame:SetBackdropBorderColor(a[1], a[2], a[3], 0.9)
			rule:SetVertexColor(a[1], a[2], a[3], 0.95)
			if titleText then titleText:SetTextColor(a[1], a[2], a[3]) end
			for _, child in ipairs(children) do
				if child and child.GetObjectType and child:GetObjectType() == "Button" then
					child:SetBackdropBorderColor(a[1], a[2], a[3], 0.75)
					local normal = child:GetNormalTexture()
					if normal then normal:SetVertexColor(a[1], a[2], a[3], 1) end
				end
			end
		end)
	end
end

local function FindPanel()
	-- AZSSpectateBar is created by Reborn's Spectate.lua. The watcher also
	-- handles the case where this module loads before that game module.
	local frame = getglobal("AZSSpectateBar")
	if not frame then return end
	PaintPanel(frame)
	if frame.HookScript and not frame.survivorUIShowHook then
		frame.survivorUIShowHook = true
		frame:HookScript("OnShow", function(self)
			PaintPanel(self)
		end)
	end
end

local watcher = CreateFrame("Frame")
watcher:RegisterEvent("ADDON_LOADED")
watcher:RegisterEvent("PLAYER_ENTERING_WORLD")
watcher:SetScript("OnEvent", function()
	FindPanel()
end)

-- A short-lived poll covers addon load orders where Spectate.lua creates its
-- panel after both ADDON_LOADED and PLAYER_ENTERING_WORLD have fired.
local elapsed = 0
watcher:SetScript("OnUpdate", function(self, delta)
	if getglobal("AZSSpectateBar") then
		FindPanel()
		self:SetScript("OnUpdate", nil)
		return
	end
	elapsed = elapsed + delta
	if elapsed > 20 then
		self:SetScript("OnUpdate", nil)
	end
end)

FindPanel()
