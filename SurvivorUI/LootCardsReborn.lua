-- Survivor UI - Copyright (C) 2026 jiminee - GPL-3.0
-- Reborn development: jiminee.
-- Unified source: https://github.com/jiminee/survivor-ui-unified
-- SurvivorUI - Reborn world-drop pickup card styling.
--
-- Reborn owns the cards, their contents, positioning, animation and pickup
-- behavior. This module changes only their presentation after the game's
-- AZS_OnWorldProjected pass has created or repainted them.

if SurvivorUI_Standby or not (SurvivorUI_IsReborn and SurvivorUI_IsReborn()) then return end

local FLAT = "Interface\\Buttons\\WHITE8X8"
local font = SurvivorUI_FONT or "Fonts\\FRIZQT__.TTF"
local hooked

local function StyleFont(fs, fallbackSize)
	if not fs or not fs.GetFont or not fs.SetFont then return end
	local current, size, flags = fs:GetFont()
	if not current then return end
	size = tonumber(size) or fallbackSize
	local wantedFlags = "OUTLINE"
	if current ~= font or not flags or not string.find(flags, "OUTLINE", 1, true) then
		fs:SetFont(font, size, wantedFlags)
	end
	if fs.SetShadowOffset then fs:SetShadowOffset(0, 0) end
end

local function SetBorder(frame, color)
	if not frame or not frame.SetBackdropBorderColor then return end
	local r, g, b = color[1], color[2], color[3]
	if frame.survivorUIBorderR ~= r or frame.survivorUIBorderG ~= g
		or frame.survivorUIBorderB ~= b then
		frame:SetBackdropBorderColor(r, g, b, 0.9)
		frame.survivorUIBorderR, frame.survivorUIBorderG, frame.survivorUIBorderB = r, g, b
	end
end

local function StyleCard(card)
	-- These named fields are assigned by LootBags.lua's NewCard(). Requiring
	-- the complete signature keeps unrelated game and addon frames untouched.
	if not (card.frame and card.icon and card.ring and card.name and card.kind
		and card.level and card.verdict and card.stats and card.take and card.pick
		and card.wash and card.flash) then
		return
	end

	if not card.survivorUILootCard then
		-- SurvivorUI's flat, dark treatment: a one-pixel edge instead of the
		-- AzerothSurvivorsUI tooltip's ornate nine-slice border.
		card.frame:SetBackdrop({
			bgFile = FLAT, edgeFile = FLAT, edgeSize = 1,
			insets = { left = 1, right = 1, top = 1, bottom = 1 },
		})
		card.frame:SetBackdropColor(0.035, 0.035, 0.045, 0.96)

		-- Replace the ASUI aura frames around the item icon and pickup keycap
		-- with SurvivorUI's simple, square outlines. Rarity tint is retained.
		card.ring:SetBackdrop({ edgeFile = FLAT, edgeSize = 1 })
		if card.take.capEdge then
			card.take.capEdge:SetBackdrop({ edgeFile = FLAT, edgeSize = 1 })
		end
		card.survivorUILootCard = true
	end

	local r, g, b = card.name:GetTextColor()
	if type(r) == "number" and type(g) == "number" and type(b) == "number" then
		SetBorder(card.frame, { r, g, b })
	end

	StyleFont(card.name, 14)
	StyleFont(card.kind, 11)
	StyleFont(card.level, 11)
	StyleFont(card.verdict, 11)
	StyleFont(card.stats, 12)
	StyleFont(card.take.letter, 13)
	StyleFont(card.take.label, 13)
end

local function StyleCards()
	-- LootBags.lua creates one anonymous layer directly under UIParent and
	-- pools its cards as direct children. The victory-detail card uses the
	-- same constructor and is therefore covered by the same signature.
	local roots = { UIParent:GetChildren() }
	for i = 1, table.getn(roots) do
		local root = roots[i]
		if root and root.GetChildren then
			local children = { root:GetChildren() }
			for j = 1, table.getn(children) do
				StyleCard(children[j])
			end
		end
	end
end

local function Install()
	local project = AZS_OnWorldProjected
	if type(project) ~= "function" or project == hooked then return false end
	local previous = project
	local wrapper
	wrapper = function(...)
		previous(...)
		StyleCards()
	end
	hooked = wrapper
	AZS_OnWorldProjected = wrapper
	return true
end

-- The game may load LootBags.lua after this file. Wait for its projection
-- hook, then style cards immediately after every native create/repaint pass.
if not Install() then
	local watcher = CreateFrame("Frame")
	local elapsed = 0
	watcher:SetScript("OnUpdate", function()
		elapsed = elapsed + arg1
		if elapsed < 0.2 then return end
		elapsed = 0
		if Install() then watcher:SetScript("OnUpdate", nil) end
	end)
end
