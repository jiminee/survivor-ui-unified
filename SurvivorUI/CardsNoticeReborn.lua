-- Survivor UI - Copyright (C) 2026 jiminee - GPL-3.0
-- Reborn development: jiminee.
-- Unified source: https://github.com/jiminee/survivor-ui-unified
-- Reborn card-selection layout and spell-tray styling.
-- Keep AzerothSurvivors' native button dimensions, widths, button actions and
-- hover/disabled styling. Move Banish below each card and move the spell tray
-- down by the same amount. Give known-spell tray slots square icons and the
-- same tooltip-border treatment as the adjacent buttons, with working spell tips.
-- Original continues to use CardsNotice.lua and never enters this file.

if SurvivorUI_Standby then return end
if not (SurvivorUI_IsReborn and SurvivorUI_IsReborn()) then return end

-- Reborn 0.8.28 Cards.lua:
-- BANISH_GAP = -10, BANISH_H = 52, BANISH_TRAY = 8.
-- The native Banish anchor consequently places the button 10 px over the
-- card. A positive 8 px gap puts the button below the card instead: an 18 px shift.
local BANISH_GAP_BELOW = 8
local TRAY_TOP_WITH_BANISH = -514 -- native -496, shifted down 18 px

-- Match Cards.lua's CARD_BACKDROP so the spell slots share the Skip, Reroll
-- and Banish buttons' square-cornered tooltip-border treatment.
local HAS_AZERITE = IsAddOnLoaded and IsAddOnLoaded("AzerothSurvivorsUI")
local SPELL_SLOT_BACKDROP = HAS_AZERITE and {
	bgFile = "Interface\\Buttons\\WHITE8X8",
	edgeFile = "Interface\\AddOns\\AzerothSurvivorsUI\\Assets\\border-tooltip",
	edgeSize = 32, tile = true,
	insets = { left = 8, right = 8, top = 16, bottom = 16 },
} or {
	bgFile = "Interface\\Buttons\\WHITE8X8",
	edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
	edgeSize = 16, tile = true,
	insets = { left = 4, right = 4, top = 4, bottom = 4 },
}

local function AnchorBanish(button, card)
	if not button or not card then
		return
	end
	local point, relative, relativePoint, x, y = button:GetPoint(1)
	if point ~= "TOP" or relative ~= card or relativePoint ~= "BOTTOM"
		or x ~= 0 or y ~= -BANISH_GAP_BELOW then
		button:ClearAllPoints()
		button:SetPoint("TOP", card, "BOTTOM", 0, -BANISH_GAP_BELOW)
	end
end

local function AnchorTray(cards, tray, banishing)
	if not cards or not tray then
		return
	end
	local targetY = banishing and TRAY_TOP_WITH_BANISH or -464
	local point, relative, relativePoint, x, y = tray:GetPoint(1)
	if point ~= "TOP" or relative ~= cards or relativePoint ~= "TOP"
		or x ~= 0 or y ~= targetY then
		tray:ClearAllPoints()
		tray:SetPoint("TOP", cards, "TOP", 0, targetY)
	end
end

local function ShowSpellTooltip(slot)
	-- Cards.lua stores the spell ID, rank and key separately on each tray slot.
	local spellID = tonumber(slot.spell) or 0
	if spellID <= 0 then
		return
	end

	local name = (AZS_SpellName and AZS_SpellName(spellID))
		or GetSpellInfo(spellID) or slot.key
	GameTooltip:SetOwner(slot, "ANCHOR_TOP")
	GameTooltip:ClearLines()
	GameTooltip:AddLine(name or "", 1, 1, 1)
	local rank = tonumber(slot.spellRank) or 0
	if rank > 0 then
		GameTooltip:AddLine(string.format(AZS_L["Rank %d"], rank), 0.6, 0.6, 0.6)
	end

	-- Match Spells.lua's enhanced spell tooltip: show the server-supplied live
	-- effect text for this spell, indexed by the slot's separate spell key.
	local tip = AZS_SPELLTIPS and slot.key and AZS_SPELLTIPS[slot.key]
	if tip and tip ~= "" then
		for line in string.gmatch(tip .. "\n", "(.-)\n") do
			GameTooltip:AddLine(line, 1, 0.82, 0, true)
		end
	end
	GameTooltip:Show()
end

-- Cards.lua calls slot.mark:Show()/Hide() when the focused card ranks up
-- the matching spell. Reuse the slot's own backdrop for the selection outline,
-- so its corners, edge texture and insets match the rounded slot border.
local function CreateRoundedSelectionMark(slot)
	if slot.azsRoundedSelectionMark then
		return
	end

	local nativeMark = slot.mark
	if not nativeMark or nativeMark:GetObjectType() ~= "Texture" then
		return
	end
	nativeMark:Hide()

	-- Build a two-layer rounded highlight from the same edge art as the
	-- slot. The outer layer sits beyond the ordinary rim, so selection reads
	-- as a glow rather than a second border drawn directly over the slot rim.
	local glow = CreateFrame("Frame", nil, slot)
	glow:SetPoint("TOPLEFT", slot, "TOPLEFT", -3, 3)
	glow:SetPoint("BOTTOMRIGHT", slot, "BOTTOMRIGHT", 3, -3)
	glow:SetFrameLevel(slot:GetFrameLevel() + 1)
	local glowBackdrop = {
		bgFile = SPELL_SLOT_BACKDROP.bgFile,
		edgeFile = SPELL_SLOT_BACKDROP.edgeFile,
		edgeSize = 22, tile = true,
		insets = { left = 4, right = 4, top = 4, bottom = 4 },
	}
	glow:SetBackdrop(glowBackdrop)
	glow:SetBackdropColor(0, 0, 0, 0)
	-- SetBackdrop builds the rounded edge from texture regions. Give those
	-- edge regions the native mark's additive blend mode, while leaving the
	-- transparent center/background untouched.
	local glowRegions = { glow:GetRegions() }
	for _, region in ipairs(glowRegions) do
		if region:GetObjectType() == "Texture"
			and region:GetTexture() == glowBackdrop.edgeFile then
			region:SetBlendMode("ADD")
		end
	end
	glow:Hide()

	-- A sharper inner edge keeps the selected slot legible against the
	-- brighter outer halo. Both layers retain the slot's rounded corners.
	local outline = CreateFrame("Frame", nil, slot)
	outline:SetAllPoints(slot)
	outline:SetFrameLevel(slot:GetFrameLevel() + 2)
	outline:SetBackdrop(SPELL_SLOT_BACKDROP)
	outline:SetBackdropColor(0, 0, 0, 0)
	-- Apply the same additive edge blending to the inner rim. Keep the
	-- transparent backdrop center untouched, matching the outer glow.
	local outlineRegions = { outline:GetRegions() }
	for _, region in ipairs(outlineRegions) do
		if region:GetObjectType() == "Texture"
			and region:GetTexture() == SPELL_SLOT_BACKDROP.edgeFile then
			region:SetBlendMode("ADD")
		end
	end
	outline:Hide()

	-- Cards.lua only uses SetVertexColor, Show and Hide on slot.mark. Keep
	-- that interface intact while applying a brighter shared gold to both
	-- rounded rims so the selection reads clearly.
	local mark = {}
	function mark:SetVertexColor(r, g, b, a)
		glow:SetBackdropBorderColor(1, 0.98, 0.58, 1)
		outline:SetBackdropBorderColor(1, 0.98, 0.58, 1)
	end
	function mark:Show()
		glow:Show()
		outline:Show()
	end
	function mark:Hide()
		glow:Hide()
		outline:Hide()
	end

	local r, g, b, a = nativeMark:GetVertexColor()
	mark:SetVertexColor(r, g, b, a)
	slot.mark = mark
	slot.azsRoundedSelectionMark = true
	if nativeMark:IsShown() then
		mark:Show()
	end
end

local function StyleSpellSlot(slot)
	if not slot or not slot.icon then
		return
	end

	if not slot.azsSquareStyle then
		-- Cards.lua creates 30 px slots on a 46 px horizontal pitch. Grow each
		-- frame to 42 px: still smaller than the 52 px Skip/Reroll buttons,
		-- with a small 4 px gap between adjacent slots.
		slot:SetWidth(42)
		slot:SetHeight(42)
		slot:SetBackdrop(SPELL_SLOT_BACKDROP)
		slot:SetBackdropColor(0.02, 0.02, 0.02, 1)
		slot:SetBackdropBorderColor(0.75, 0.75, 0.75, 1)
		slot.icon:ClearAllPoints()
		slot.icon:SetPoint("TOPLEFT", slot, "TOPLEFT", 4, -4)
		slot.icon:SetPoint("BOTTOMRIGHT", slot, "BOTTOMRIGHT", -4, 4)
		slot.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		CreateRoundedSelectionMark(slot)
		-- Hide only AzerothSurvivors' circular action-button art. Do not hide
		-- every texture region: SetBackdrop creates texture regions of its own,
		-- and doing so would hide the square tooltip border we just applied.
		local roundArt = {
			["Interface\\AddOns\\AzerothSurvivorsUI\\Assets\\actionbutton-backdrop"] = true,
			["Interface\\AddOns\\AzerothSurvivorsUI\\Assets\\actionbutton-border"] = true,
			["Interface\\AddOns\\AzerothSurvivors\\Media\\icon-rim"] = true,
		}
		local regions = { slot:GetRegions() }
		for _, region in ipairs(regions) do
			if region ~= slot.icon and region:GetObjectType() == "Texture" then
				local texture = region:GetTexture()
				if region == slot.ring or region == slot.mark or roundArt[texture] then
					region:Hide()
				end
			end
		end
		slot:EnableMouse(true)
		slot:SetScript("OnEnter", function(self) ShowSpellTooltip(self) end)
		slot:SetScript("OnLeave", function() GameTooltip:Hide() end)
		slot.azsSquareStyle = true
	end

	-- Cards.lua uses SetPortraitToTexture for its circular action-button art.
	-- SetTexture directly here so the selection tray uses an ordinary square icon.
	local spellID = tonumber(slot.spell) or 0
	if spellID > 0 and slot.azsSquareSpell ~= spellID then
		local _, _, icon = GetSpellInfo(spellID)
		slot.icon:SetTexture(icon or "Interface\\Icons\\INV_Misc_QuestionMark")
		slot.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		slot.azsSquareSpell = spellID
	elseif spellID == 0 and slot.azsSquareSpell ~= 0 then
		slot.icon:SetTexture("Interface\\Buttons\\WHITE8X8")
		slot.icon:SetTexCoord(0, 1, 0, 1)
		slot.azsSquareSpell = 0
	end
end

local function ApplySpellTray(tray)
	if not tray then
		return
	end
	local children = { tray:GetChildren() }
	for _, child in ipairs(children) do
		if child.icon then
			StyleSpellSlot(child)
		end
	end
end

-- The native tray was laid out for 30 px circular slots with a 16 px gap.
-- The square slots are 42 px, so use a 12 px clear gap (54 px pitch) to keep
-- rank labels visually distinct. Reflow the complete row around its midpoint,
-- including the Spells label and both action buttons.
local SPELL_SLOT_PITCH = 54

local function AnchorTrayChild(child, tray, x)
	if not child then
		return
	end
	local point, relative, relativePoint, oldX, oldY = child:GetPoint(1)
	if point ~= "LEFT" or relative ~= tray or relativePoint ~= "LEFT"
		or oldX ~= x or oldY ~= 0 then
		child:ClearAllPoints()
		child:SetPoint("LEFT", tray, "LEFT", x, 0)
	end
end

local function CenterTrayRow(tray)
	if not tray then
		return
	end

	local slots = {}
	local children = { tray:GetChildren() }
	for _, child in ipairs(children) do
		if child.icon and child:IsShown() then
			table.insert(slots, child)
		end
	end
	table.sort(slots, function(a, b)
		return (a.x or 0) < (b.x or 0)
	end)

	local label
	local regions = { tray:GetRegions() }
	for _, region in ipairs(regions) do
		if region:GetObjectType() == "FontString" then
			label = region
			break
		end
	end

	local x = 0
	if label and label:IsShown() then
		AnchorTrayChild(label, tray, 0)
		x = label:GetStringWidth() + 20
	end
	local firstSlotX = x
	local skip = getglobal("AZSCardsSkip")
	local reroll = getglobal("AZSCardsReroll")

	for index, slot in ipairs(slots) do
		AnchorTrayChild(slot, tray, firstSlotX + (index - 1) * SPELL_SLOT_PITCH)
	end
	if table.getn(slots) > 0 then
		x = firstSlotX + table.getn(slots) * SPELL_SLOT_PITCH + 14
	end

	if skip and skip:IsShown() then
		AnchorTrayChild(skip, tray, x)
		x = x + skip:GetWidth() + 8
	end
	if reroll and reroll:IsShown() then
		AnchorTrayChild(reroll, tray, x)
		x = x + reroll:GetWidth()
	end

	-- Cards.lua anchors the tray's TOP to the cards' center. Its frame width
	-- therefore centers this left-to-right content as one complete group.
	tray:SetWidth(x)
end

local function ApplyLayout()
	local cards = getglobal("AZSCardsFrame")
	if not cards or not cards:IsShown() then
		return
	end

	local data = AZS_CARDS
	local banishing = data
		and (data.kind == "spell" or data.kind == "jewel")
		and (tonumber(data.bn) or 0) > 0

	for index = 1, 4 do
		local card = getglobal("AZSCard" .. index)
		local banish = getglobal("AZSCard" .. index .. "Banish")
		if card and banish then
			AnchorBanish(banish, card)
		end
	end

	local skip = getglobal("AZSCardsSkip")
	local tray = skip and skip:GetParent()
	AnchorTray(cards, tray, banishing)
	ApplySpellTray(tray)
	CenterTrayRow(tray)
end

-- Cards.lua rebuilds spell-slot contents as the hand or spell data changes.
-- Reapply the square presentation after its layout pass while the frame is shown.
local watcher = CreateFrame("Frame")
local elapsed = 0
watcher:SetScript("OnUpdate", function()
	elapsed = elapsed + arg1
	if elapsed < 0.1 then
		return
	end
	elapsed = 0
	ApplyLayout()
end)
