-- Survivor UI - Copyright (C) 2026 jiminee - GPL-3.0
-- Reborn development: jiminee.
-- Unified source: https://github.com/jiminee/survivor-ui-unified
-- Survivor UI: the game's End Run for Everyone vote window.
--
-- Azeroth Survivors owns the vote frame, its text, buttons and voting logic.
-- This module only restyles the existing controls; it does not replace their
-- scripts, change their visibility, or alter the vote state.

if SurvivorUI_Standby or not SurvivorUI_IsReborn or not SurvivorUI_IsReborn() then return end

local FLAT = "Interface\\ChatFrame\\ChatFrameBackground"
local FONT_BUMP = SurvivorUI_FONT_BUMP or 0
local ACCENT = SurvivorUI_ACCENT or { 1, 0.82, 0 }
local TEXT = { 0.9, 0.9, 0.92 }
local MUTED = { 0.62, 0.62, 0.67 }

local function StyleBackdrop(frame)
	frame:SetBackdrop({
		bgFile = FLAT,
		edgeFile = FLAT,
		edgeSize = 1,
		insets = { left = 1, right = 1, top = 1, bottom = 1 },
	})
	frame:SetBackdropColor(0.05, 0.05, 0.07, 0.97)
	frame:SetBackdropBorderColor(0.3, 0.3, 0.36, 1)
end

-- Keep the game's button objects and click handlers. Only replace their art
-- and font, adding hover feedback without replacing any existing scripts.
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

local function RaiseVote(vote)
	-- As with SpoilsButton, keep this game-owned prompt above SurvivorUI's
	-- FULLSCREEN panels. FULLSCREEN_DIALOG (the Options window) stays above it.
	local highest = UIParent:GetFrameLevel()
	local siblings = { UIParent:GetChildren() }
	for index = 1, table.getn(siblings) do
		local sibling = siblings[index]
		if sibling and sibling ~= vote and sibling:GetFrameStrata() == "FULLSCREEN" then
			highest = math.max(highest, sibling:GetFrameLevel())
		end
	end
	vote:SetFrameStrata("FULLSCREEN")
	vote:SetFrameLevel(highest + 20)
end

local function Apply()
	local vote = AZSEndVoteFrame
	if not vote or vote.SurvivorUIEndVoteStyled then
		return vote ~= nil
	end
	if not vote.text or not vote.note or not vote.yes or not vote.no then
		return false
	end

	-- Mark only after every expected game-owned control has been found.
	StyleBackdrop(vote)
	RaiseVote(vote)

	vote.text:SetFont(SurvivorUI_FONT or GameFontHighlight:GetFont(), 12 + FONT_BUMP, "OUTLINE")
	vote.text:SetTextColor(TEXT[1], TEXT[2], TEXT[3])
	vote.note:SetFont(SurvivorUI_FONT or GameFontNormalSmall:GetFont(), 9 + FONT_BUMP, "OUTLINE")
	vote.note:SetTextColor(MUTED[1], MUTED[2], MUTED[3])

	StyleButton(vote.yes)
	StyleButton(vote.no)

	vote.SurvivorUIEndVoteStyled = true
	return true
end

-- Handover.lua creates AZSEndVoteFrame when the game addon loads. Try now
-- (in case it already exists), then after each addon-load boundary.
local watcher = CreateFrame("Frame")
watcher:RegisterEvent("ADDON_LOADED")
watcher:RegisterEvent("PLAYER_LOGIN")
watcher:SetScript("OnEvent", function(self, eventName)
	if Apply() then
		watcher:UnregisterAllEvents()
		watcher:SetScript("OnEvent", nil)
	elseif eventName == "PLAYER_LOGIN" then
		-- No vote window was created by login; keep only the late-addon retry.
		watcher:UnregisterEvent("PLAYER_LOGIN")
	end
end)

if Apply() then
	watcher:UnregisterAllEvents()
	watcher:SetScript("OnEvent", nil)
end
