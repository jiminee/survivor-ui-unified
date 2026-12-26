-- Survivor UI - Copyright (C) 2026 morderous - GPL-3.0 - github.com/morderous/survivor-ui
-- Modifications and Reborn development: jiminee.
-- Unified source: https://github.com/jiminee/survivor-ui-unified
-- Survivor UI: boss bars.
--
-- A column of flat bars at the top of the screen, one for every boss alive,
-- the final boss on top, then every lair guardian that is awake (and, on
-- request, every elite). Each shows the whole name on the left and the health
-- left on the right, in the color of its kind; an enraged boss's name turns red;
-- its debuffs as small icons, draining as they run out, under it (or over it,
-- left or right of it, or inside it before the health); its raid mark before
-- its name. The game sends these to addons for the whole map, so a bar stays
-- live at any distance, unlike a nameplate.
--
-- Each kind on its own (the options' Boss bars tab): bosses (the final boss
-- with them), guardians and elites, each on or off, at its own size, its
-- health in its own look. In a group, your friends' debuffs can be left out,
-- or put after yours when a bar has more than it shows; the game does not say
-- whose a debuff is, so one of your own spells counts as yours.
--
-- Click a bar to target that enemy. Hold Alt and drag a bar to move the column.
-- The game's own boss bars are put away while these are on, and come back with
-- /sui bosses. Needs the game's addon API (AZS_UNITS); without it nothing shows.

if SurvivorUI_Standby then return end

local FLAT = "Interface\\ChatFrame\\ChatFrameBackground"
local FONT_BUMP = SurvivorUI_FONT_BUMP or 0

local BAR_WIDTH = 220
local BAR_HEIGHT = 18
local BAR_GAP = 4
local MAX_BARS = 8              -- the most bars at once, unless chosen (bossBarsMost)

-- Each kind's color and the settings it goes by (group): the final boss's are
-- the bosses'.
local KINDS = {
	final    = { order = 1, color = { 0.95, 0.25, 0.55 }, tag = "Final", group = "Boss" },
	boss     = { order = 2, color = { 1.00, 0.55, 0.15 }, group = "Boss" },
	rift     = { order = 3, color = { 0.72, 0.32, 1.00 }, tag = "Rift", group = "RiftBoss" },
	guardian = { order = 4, color = { 0.00, 0.44, 0.87 }, tag = "Guardian", group = "Guardian" },
	elite    = { order = 5, color = { 0.35, 1.00, 0.20 }, group = "Elite" },
}

local function Settings()
	SurvivorUIDB = SurvivorUIDB or {}
	-- On on a new install from v3.0.12 (off before, the run tracker showing
	-- the bosses' health); off again from v3.0.53, the new plates showing the
	-- bosses (Lucas, 2026-11-02). Whoever had them keeps them.
	if SurvivorUIDB.bossBars == nil then
		SurvivorUIDB.bossBars = false
	end
	return SurvivorUIDB
end

local function Field(entry, name, index)
	if entry[name] ~= nil then
		return entry[name]
	end
	return entry[index]
end

local function Playing()
	if not (AZS_GetPhase and SurvivorUI_Units) then
		return false
	end
	local phase = AZS_GetPhase()
	return phase == "playing" or phase == "choosing" or phase == "paused"
end

------------------------------------------------------------------------------
-- The bars' shape, as the settings say (the options' preview draws it the
-- same way, through SurvivorUI_BossBarsLook below).

local DEBUFF_SIZE = BAR_HEIGHT - 4   -- inside the bar
local DEBUFF_GAP = 2
local OUT_GAP = 3                    -- outside: the bar's edge to its icons' (edges 1 each)
local OUT_SIZE = 16                  -- outside icons, unless chosen (bossBarsDebuffSize)
local MAX_DEBUFFS = 6                -- a bar's, unless chosen (bossBarsDebuffMost)
local MOST_DEBUFFS = 16              -- the game sends 16 an enemy at most
local VALUE_ROOM = 38                -- the health's share at the bar's right end
local PLACES = { under = true, over = true, left = true, right = true, inside = true }
local LOOKS = { percent = true, absolute = true, both = true, absolutePercent = true, off = true }

local function Clamp(value, low, high, default)
	value = tonumber(value)
	if not value then
		return default
	end
	return math.max(low, math.min(high, value))
end

-- Into shape: place (of the debuffs), size (outside), align (under and over:
-- from the bar's left, middle or right), order (under and over: "right", the
-- first at the line's right end), most (a bar's debuffs), friends, mineFirst,
-- bars (at once), and kinds.Boss / .Guardian / .Elite, each on, size, health.
local function Shape(shape)
	local db = Settings()
	local place = db.bossBarsDebuffs
	shape.place = PLACES[place or ""] and place or "under"
	shape.size = math.floor(Clamp(db.bossBarsDebuffSize, 12, 28, OUT_SIZE) + 0.5)
	local align = db.bossBarsDebuffAlign
	shape.align = (align == "right" or align == "center") and align or "left"
	shape.order = db.bossBarsDebuffOrder == "right" and "right" or "left"
	shape.most = math.floor(Clamp(db.bossBarsDebuffMost, 1, MOST_DEBUFFS, MAX_DEBUFFS) + 0.5)
	shape.friends = db.bossBarsFriends ~= false
	shape.mineFirst = db.bossBarsMineFirst ~= false
	shape.bars = math.floor(Clamp(db.bossBarsMost, 1, 12, MAX_BARS) + 0.5)
	local health = db.bossHealth
	health = LOOKS[health or ""] and health or "absolutePercent"
	for group, kind in pairs(shape.kinds) do
		local look = db["bossBars"..group.."Health"]
		kind.health = LOOKS[look or ""] and look or health
		kind.size = Clamp(db["bossBars"..group.."Size"], 0.5, 2, 1)
	end
	shape.kinds.Boss.on = db.bossBarsBosses ~= false
	shape.kinds.RiftBoss.on = SurvivorUI_IsReborn() and db.bossBarsRiftBosses ~= false
	shape.kinds.Guardian.on = db.bossBarsGuardians ~= false
	shape.kinds.Elite.on = db.bossBarsElites ~= false
	return shape
end

-- A bar's row in the column, in the bar's own measures (its kind's size
-- times them on screen): how tall, where the bar's top stands in it, and how
-- many icons a line under or over it. A bar that can have the game's debuffs
-- (reserve) keeps a line for them under or over it even with none, so the
-- column does not jump as they come and go.
local function Row(shape, count, reserve)
	local place = shape.place
	if place == "inside" then
		return BAR_HEIGHT, 0, 1
	elseif place == "left" or place == "right" then
		local tall = math.max(BAR_HEIGHT, shape.size)
		return tall, (tall - BAR_HEIGHT) / 2, 1
	end
	local each = math.max(1, math.floor((BAR_WIDTH + DEBUFF_GAP) / (shape.size + DEBUFF_GAP)))
	local lines = math.ceil(count / each)
	if reserve and lines < 1 then
		lines = 1
	end
	if lines < 1 then
		return BAR_HEIGHT, 0, each
	end
	local band = OUT_GAP + lines * shape.size + (lines - 1) * DEBUFF_GAP
	return BAR_HEIGHT + band, place == "over" and band or 0, each
end

-- Where a bar's icon goes (its top left from the bar's top left, down
-- counted positive) and how large: inside, right to left from the health;
-- under and over, lined up from the bar's left, middle or right, a line more
-- past each (each), the count shown (count) to center and turn them; left
-- and right of it, outward from it.
local function IconAt(shape, index, each, valueRoom, count)
	local place = shape.place
	if place == "inside" then
		return BAR_WIDTH - (valueRoom or VALUE_ROOM) - index * DEBUFF_SIZE - (index - 1) * DEBUFF_GAP,
			(BAR_HEIGHT - DEBUFF_SIZE) / 2, DEBUFF_SIZE
	end
	local size = shape.size
	local step = size + DEBUFF_GAP
	if place == "left" then
		return -(OUT_GAP + index * size + (index - 1) * DEBUFF_GAP), (BAR_HEIGHT - size) / 2, size
	elseif place == "right" then
		return BAR_WIDTH + OUT_GAP + (index - 1) * step, (BAR_HEIGHT - size) / 2, size
	end
	-- The line's icons sit from the bar's left, its middle or its right
	-- (align), and run from its left end or its right (order: "right", the
	-- first at the right end; Lucas, 2026-11-05).
	local column, line = math.mod(index - 1, each), math.floor((index - 1) / each)
	local inLine = math.max(1, math.min(each, (count or index) - line * each))
	if shape.order == "right" then
		column = inLine - 1 - column
	end
	local x = column * step
	local wide = inLine * step - DEBUFF_GAP
	if shape.align == "right" then
		x = x + BAR_WIDTH - wide
	elseif shape.align == "center" then
		x = x + math.floor((BAR_WIDTH - wide) / 2 + 0.5)
	end
	if place == "over" then
		return x, -(OUT_GAP + size + line * step), size
	end
	return x, BAR_HEIGHT + OUT_GAP + line * step, size
end

-- The column's room across, in the column's measures: what the icons need
-- left of the bars, the widest bar of the kinds on, and what the icons need
-- right of them (the most a bar shows, at the largest kind's size).
local function Column(shape)
	local widest, largest = 0, 0
	for _, kind in pairs(shape.kinds) do
		if kind.on then
			widest = math.max(widest, BAR_WIDTH * kind.size)
			largest = math.max(largest, kind.size)
		end
	end
	if widest == 0 then
		widest, largest = BAR_WIDTH, 1
	end
	local room = 0
	if shape.place == "left" or shape.place == "right" then
		room = largest * (OUT_GAP + shape.most * (shape.size + DEBUFF_GAP) - DEBUFF_GAP)
	end
	return shape.place == "left" and room or 0, widest, shape.place == "right" and room or 0
end

-- The debuffs a bar shows, of the game's (each .mine set when together):
-- out of a group all are yours; in one, your friends' too or not, and yours
-- first when the most cuts.
local function Pick(list, shape, together)
	local out = {}
	local most = shape.most
	local friends = shape.friends or not together
	if together and friends and shape.mineFirst then
		for pass = 1, 2 do
			for index = 1, table.getn(list) do
				local debuff = list[index]
				if table.getn(out) >= most then
					return out
				end
				if (pass == 1) == (debuff.mine and true or false) then
					table.insert(out, debuff)
				end
			end
		end
		return out
	end
	for index = 1, table.getn(list) do
		local debuff = list[index]
		if table.getn(out) >= most then
			break
		end
		if friends or debuff.mine then
			table.insert(out, debuff)
		end
	end
	return out
end

------------------------------------------------------------------------------
-- Yours or a friend's. The game's debuffs say nothing of who laid them
-- (AZS_GetDebuffs, the game's 0.141.0): one whose spell is one of your build's
-- (AZS_SPELLS, by its key or name) counts as yours, any other as a friend's.

local SPELL_NAMES = {
	sw_pain = "Shadow Word: Pain", pw_shield = "Power Word: Shield",
	demo_shout = "Demoralizing Shout", rockbiter = "Rockbiter Weapon",
}
local mineKeys, mineFrom, mineAt, mineOf = {}, nil, 0, {}
-- Reborn's spell-ID lookup is separate so Original's matching cache
-- and behavior remain unchanged.
local rebornMineKeys, rebornMineIds = {}, {}
local rebornMineFrom, rebornMineAt, rebornMineOf = nil, 0, {}

local function Letters(text)
	return (string.gsub(string.lower(tostring(text or "")), "[^%a]", ""))
end

local function Keep(keys, text)
	local letters = Letters(text)
	if letters ~= "" then
		keys[letters] = true
	end
end

-- Your spells' keys and names in letters alone, read again as the list
-- changes (and every 2 seconds, should it change in place).
local function MineKeys()
	local now = GetTime()
	if AZS_SPELLS == mineFrom and now - mineAt < 2 then
		return mineKeys
	end
	mineFrom, mineAt, mineKeys, mineOf = AZS_SPELLS, now, {}, {}
	for index = 1, table.getn(AZS_SPELLS or {}) do
		local entry = AZS_SPELLS[index]
		local key = type(entry) == "table" and (entry.key or entry[1])
		if key then
			Keep(mineKeys, key)
			Keep(mineKeys, SPELL_NAMES[key])
			if entry.name then
				Keep(mineKeys, SurvivorUI_English and SurvivorUI_English(entry.name) or entry.name)
			end
		end
	end
	return mineKeys
end

-- Reborn: collect the current build's spell IDs as well as its names.
-- Rebuild when the spell list changes, or every two seconds.
local function RebornMineKeys()
	local now = GetTime()
	if AZS_SPELLS == rebornMineFrom and now - rebornMineAt < 2 then
		return rebornMineKeys, rebornMineIds
	end

	rebornMineFrom, rebornMineAt = AZS_SPELLS, now
	rebornMineKeys, rebornMineIds, rebornMineOf = {}, {}, {}

	for index = 1, table.getn(AZS_SPELLS or {}) do
		local entry = AZS_SPELLS[index]
		if type(entry) == "table" then
			local key = entry.key or entry[1]
			local spellId = tonumber(entry.spell or entry[2])

			if key then
				if spellId and spellId > 0 then
					rebornMineIds[spellId] = true
				end

				Keep(rebornMineKeys, key)
				Keep(rebornMineKeys, SPELL_NAMES[key])

				if entry.name then
					Keep(rebornMineKeys,
						SurvivorUI_English and SurvivorUI_English(entry.name) or entry.name)
				end
			end
		end
	end

	return rebornMineKeys, rebornMineIds
end

local function Mine(debuff)
	-- Reborn: prefer exact spell-ID matching. Use names only when the
	-- debuff does not provide a usable numeric spell ID.
	if SurvivorUI_IsReborn() then
		local keys, ids = RebornMineKeys()
		local spell, name = debuff.spell, debuff.name
		local id = tostring(spell or "").."|"..tostring(name or "")
		local known = rebornMineOf[id]

		if known == nil then
			local spellId = tonumber(spell)

			if spellId and spellId > 0 then
				known = ids[spellId] or false
			else
				known = (spell and keys[Letters(spell)]) or (name and (
					keys[Letters(name)]
					or (SurvivorUI_English and keys[Letters(SurvivorUI_English(name))]
				))) or false
			end

			rebornMineOf[id] = known and true or false
		end

		return known
	end

	-- Original: retain the existing name-matching behavior.
	local keys = MineKeys()
	local spell, name = debuff.spell, debuff.name
	local id = tostring(spell or "").."|"..tostring(name or "")
	local known = mineOf[id]
	if known == nil then
		known = (spell and keys[Letters(spell)]) or (name and (keys[Letters(name)]
			or (SurvivorUI_English and keys[Letters(SurvivorUI_English(name))]))) or false
		mineOf[id] = known and true or false
	end
	return known
end

local function InGroup()
	if SurvivorUI_InParty then
		return SurvivorUI_InParty() and true or false
	end
	return GetNumPartyMembers and GetNumPartyMembers() > 0
end

------------------------------------------------------------------------------
-- The column.

local holder = CreateFrame("Frame", "SurvivorUIBosses", UIParent)
holder:SetWidth(BAR_WIDTH)
-- Room for four bars at least: the area Alt outlines, though only the bars show.
local LEAST_ROOM = 4 * (BAR_HEIGHT + BAR_GAP)
holder:SetHeight(LEAST_ROOM)
holder:SetMovable(true)

-- Its first place: against the run tracker's left side, tops level (the top
-- of the screen's middle, with no tracker).
local function DefaultPlace()
	holder:ClearAllPoints()
	local tracker = getglobal("SurvivorUITracker")
	if tracker then
		-- Left of the run tracker, a little under its top (its first place
		-- since v3.0.6).
		holder:SetPoint("TOPRIGHT", tracker, "TOPLEFT", -8, -55)
	else
		holder:SetPoint("TOP", UIParent, "TOP", 0, -90)
	end
end
DefaultPlace()

local function SavePlace()
	local settings = Settings()
	settings.bossLeft = math.floor(holder:GetLeft() + 0.5)
	settings.bossTop = math.floor(holder:GetTop() + 0.5)
end

local function RestorePlace()
	local settings = Settings()
	if settings.bossLeft then
		holder:ClearAllPoints()
		holder:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", settings.bossLeft, settings.bossTop)
	else
		DefaultPlace()
	end
end

-- The column as wide as its bars and their icons, as tall as its bars.
local function Room(width, height)
	height = math.max(LEAST_ROOM, height)
	if holder.roomWidth ~= width then
		holder.roomWidth = width
		holder:SetWidth(width)
	end
	if holder.roomHeight ~= height then
		holder.roomHeight = height
		holder:SetHeight(height)
	end
end

local bars = {}
local hovered                    -- the bar under the mouse: Survivor Plates lines its enemy's plate in white

-- The enemy of the bar under the mouse, for Survivor Plates; nil for none.
local function Light(bar)
	hovered = bar
	if SurvivorPlates_Light then
		SurvivorPlates_Light(bar and bar.unitName, bar and bar.unitId)
	end
end

local function Bar(index)
	local bar = bars[index]
	if bar then
		return bar
	end

	-- Put in its place as it is filled (Place): its kind's size is its scale.
	bar = CreateFrame("Button", nil, holder)
	bar:SetWidth(BAR_WIDTH)
	bar:SetHeight(BAR_HEIGHT)

	bar.border = bar:CreateTexture(nil, "BACKGROUND")
	bar.border:SetTexture(FLAT)
	bar.border:SetPoint("TOPLEFT", bar, "TOPLEFT", -1, 1)
	bar.border:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", 1, -1)

	bar.backing = bar:CreateTexture(nil, "BORDER")
	bar.backing:SetTexture(FLAT)
	bar.backing:SetVertexColor(0.08, 0.08, 0.10, 0.92)
	bar.backing:SetAllPoints(bar)

	bar.health = CreateFrame("StatusBar", nil, bar)
	bar.health:SetAllPoints(bar)
	bar.health:SetStatusBarTexture(FLAT)
	bar.health:SetMinMaxValues(0, 1)

	bar.name = bar.health:CreateFontString(nil, "OVERLAY")
	bar.name:SetFont(SurvivorUI_FONT, 10 + FONT_BUMP, "OUTLINE")
	bar.name:SetPoint("LEFT", bar, "LEFT", 5, 0)
	bar.name:SetWidth(BAR_WIDTH - 50)
	bar.name:SetHeight(12)
	bar.name:SetJustifyH("LEFT")
	bar.name:SetTextColor(1, 1, 1)

	-- Its raid mark (Marks.lua), before its name.
	bar.markRoom = 0
	bar.raid = bar.health:CreateTexture(nil, "OVERLAY")
	bar.raid:SetWidth(BAR_HEIGHT - 2)
	bar.raid:SetHeight(BAR_HEIGHT - 2)
	bar.raid:Hide()

	bar.value = bar.health:CreateFontString(nil, "OVERLAY")
	bar.value:SetFont(SurvivorUI_FONT, 10 + FONT_BUMP, "OUTLINE")
	bar.value:SetPoint("RIGHT", bar, "RIGHT", -5, 0)
	bar.value:SetTextColor(1, 1, 1)

	bar:RegisterForClicks("LeftButtonUp")
	bar:SetScript("OnClick", function()
		if this.unitName and TargetByName then
			TargetByName(this.unitName, true)
		end
	end)
	bar:RegisterForDrag("LeftButton")
	bar:SetScript("OnDragStart", function()
		if SurvivorUI_MoveKeyDown() then
			holder:StartMoving()
		end
	end)
	bar:SetScript("OnDragStop", function()
		holder:StopMovingOrSizing()
		SavePlace()
	end)
	bar:SetScript("OnEnter", function()
		Light(this)
		GameTooltip:SetOwner(this, "ANCHOR_LEFT")
		GameTooltip:SetText(this.unitName or "", 1, 1, 1)
		if this.kindLabel then
			GameTooltip:AddLine(SurvivorUI_T(this.kindLabel), this.color[1], this.color[2], this.color[3])
		end
		GameTooltip:AddDoubleLine(SurvivorUI_T("Health"), (this.hp or 0).." / "..(this.hpm or 0), 0.7, 0.7, 0.7, 1, 1, 1)
		GameTooltip:AddLine(SurvivorUI_T("Click to target.").." "..SurvivorUI_MoveHint(), 0.7, 0.7, 0.7, 1)
		GameTooltip:Show()
	end)
	bar:SetScript("OnLeave", function()
		Light(nil)
		GameTooltip:Hide()
	end)

	bar.debuffs = {}
	bars[index] = bar
	return bar
end

-- A bar in the column at x, y (the column's measures), at its kind's size.
local function Place(bar, x, y, size)
	if bar.atSize ~= size then
		bar.atSize, bar.atX = size, nil
		bar:SetScale(size)
	end
	if bar.atX ~= x or bar.atY ~= y then
		bar.atX, bar.atY = x, y
		bar:ClearAllPoints()
		bar:SetPoint("TOPLEFT", holder, "TOPLEFT", x / size, -y / size)
	end
end

------------------------------------------------------------------------------
-- The debuffs on each enemy (AZS_GetDebuffs): small icons under its bar (or
-- where chosen). Each drains as it runs out: the time gone turns grey from
-- the top, a thin light line where it stands, the time left in the middle and
-- the stacks in the corner; edged in its dispel type's color. Hover one for
-- its name. An elite's, which the game does not send, come from your target
-- or the enemy under the mouse when it is that elite (by name, as a click on
-- the bar targets it).

local function TimeLeft(seconds)
	if seconds >= 60 then
		return math.floor(seconds / 60 + 0.5).."m"
	end
	return math.floor(seconds + 0.5)
end

-- A font string at a size of its own (with the piece's text size step on
-- it), told to EditCard.lua's walk as its own so the step is not put twice.
local function Sized(text, size)
	if text.bbSize == size then
		return
	end
	text.bbSize = size
	local path, _, flags = text:GetFont()
	local want = math.max(6, size + (SurvivorUI_PieceTextStep and SurvivorUI_PieceTextStep("Boss bars") or 0))
	text:SetFont(path or SurvivorUI_FONT, want, flags or "OUTLINE")
	text.suiBase, text.suiSize = size, want
	text.suiPath = text:GetFont()
end

local function DebuffIcon(bar, index)
	local icon = bar.debuffs[index]
	if icon then
		return icon
	end
	icon = CreateFrame("Frame", nil, bar.health)
	icon:SetFrameLevel(bar.health:GetFrameLevel() + 2)
	icon:SetWidth(DEBUFF_SIZE)
	icon:SetHeight(DEBUFF_SIZE)
	icon.size = DEBUFF_SIZE

	icon.edge = icon:CreateTexture(nil, "BACKGROUND")
	icon.edge:SetTexture(FLAT)
	icon.edge:SetPoint("TOPLEFT", icon, "TOPLEFT", -1, 1)
	icon.edge:SetPoint("BOTTOMRIGHT", icon, "BOTTOMRIGHT", 1, -1)

	-- The whole icon in grey, and over it the part still to run in color.
	icon.grey = icon:CreateTexture(nil, "BORDER")
	icon.grey:SetAllPoints(icon)
	icon.grey:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	icon.art = icon:CreateTexture(nil, "ARTWORK")
	icon.art:SetPoint("BOTTOMLEFT", icon, "BOTTOMLEFT", 0, 0)
	icon.art:SetPoint("BOTTOMRIGHT", icon, "BOTTOMRIGHT", 0, 0)
	icon.line = icon:CreateTexture(nil, "OVERLAY")
	icon.line:SetTexture(FLAT)
	icon.line:SetVertexColor(1, 1, 1, 0.75)
	icon.line:SetHeight(1)
	icon.line:SetPoint("BOTTOMLEFT", icon.art, "TOPLEFT", 0, 0)
	icon.line:SetPoint("BOTTOMRIGHT", icon.art, "TOPRIGHT", 0, 0)

	icon.time = icon:CreateFontString(nil, "OVERLAY")
	icon.time:SetFont(SurvivorUI_FONT, 8 + FONT_BUMP, "OUTLINE")
	icon.time.bbSize = 8 + FONT_BUMP
	icon.time:SetPoint("CENTER", icon, "CENTER", 0, 0)
	icon.time:SetTextColor(1, 1, 1)
	icon.stacks = icon:CreateFontString(nil, "OVERLAY")
	icon.stacks:SetFont(SurvivorUI_FONT, 7 + FONT_BUMP, "OUTLINE")
	icon.stacks.bbSize = 7 + FONT_BUMP
	icon.stacks:SetPoint("BOTTOMRIGHT", icon, "BOTTOMRIGHT", 2, -1)
	icon.stacks:SetTextColor(1, 0.85, 0.3)

	icon:EnableMouse(true)
	icon:SetScript("OnEnter", function()
		GameTooltip:SetOwner(this, "ANCHOR_BOTTOMRIGHT")
		GameTooltip:SetText(this.name or "", 1, 0.3, 0.3)
		if this.dispel then
			GameTooltip:AddLine(this.dispel, 0.7, 0.7, 0.7)
		end
		if this.left then
			GameTooltip:AddLine(SurvivorUI_TF("{1} sec left", math.floor(this.left + 0.5)), 0.8, 0.8, 0.8)
		end
		GameTooltip:Show()
	end)
	icon:SetScript("OnLeave", function() GameTooltip:Hide() end)

	bar.debuffs[index] = icon
	return icon
end

-- An icon at its size, its words a little larger on a larger icon.
local function Fit(icon, size)
	if icon.size == size then
		return
	end
	icon.size = size
	icon:SetWidth(size)
	icon:SetHeight(size)
	local words = 8 + FONT_BUMP + math.floor((size - DEBUFF_SIZE) / 4)
	Sized(icon.time, words)
	Sized(icon.stacks, words - 1)
end

-- The part of the icon still to run, from the bottom: 1 is all of it.
local function Drain(icon, share)
	local size = icon.size or DEBUFF_SIZE
	if share >= 1 then
		icon.art:SetHeight(size)
		icon.art:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		icon.art:Show()
		icon.line:Hide()
	elseif share <= 0 then
		icon.art:Hide()
		icon.line:Hide()
	else
		icon.art:SetHeight(size * share)
		icon.art:SetTexCoord(0.08, 0.92, 0.92 - 0.84 * share, 0.92)
		icon.art:Show()
		icon.line:Show()
	end
end

-- An enemy's debuffs, and whether they come with their names (the game's,
-- for a boss or a guardian; an elite's from the target or the mouseover).
local function DebuffList(bar, group, id)
	if group ~= "Elite" then
		if AZS_GetDebuffs and id then
			local ok, list = pcall(AZS_GetDebuffs, id)
			if ok and type(list) == "table" then
				return list, true
			end
		end
		return {}, true
	end
	local token
	if UnitExists("target") and UnitName("target") == bar.unitName then
		token = "target"
	elseif UnitExists("mouseover") and UnitName("mouseover") == bar.unitName then
		token = "mouseover"
	end
	local list = {}
	if token and UnitDebuff then
		for index = 1, MOST_DEBUFFS do
			local texture, count, dispel = UnitDebuff(token, index)
			if not texture then
				break
			end
			list[index] = { icon = texture, stacks = count, dispelType = dispel }
		end
	end
	return list, false
end

local function FillDebuffs(bar, shape, group, id)
	local list, named = DebuffList(bar, group, id)
	local together = named and InGroup()
	if together then
		for index = 1, table.getn(list) do
			list[index].mine = Mine(list[index])
		end
	end
	local shown = Pick(list, shape, together)
	local count = table.getn(shown)
	local tall, top, each = Row(shape, count, group ~= "Elite")
	bar.tall, bar.top = tall, top
	for index = 1, count do
		local debuff = shown[index]
		local icon = DebuffIcon(bar, index)
		local x, y, size = IconAt(shape, index, each, bar.valueRoom, count)
		Fit(icon, size)
		icon:ClearAllPoints()
		icon:SetPoint("TOPLEFT", bar, "TOPLEFT", x, -y)
		local art = debuff.icon or ""
		if art ~= "" and not string.find(art, "\\", 1, true) then
			art = "Interface\\Icons\\"..art
		end
		if art == "" then
			art = "Interface\\Icons\\INV_Misc_QuestionMark"
		end
		icon.art:SetTexture(art)
		icon.grey:SetTexture(art)
		-- Grey where the client can; else only darker.
		if icon.grey.SetDesaturated then
			icon.grey:SetDesaturated(1)
		end
		icon.grey:SetVertexColor(0.45, 0.45, 0.45)
		icon.name, icon.dispel = debuff.name, debuff.dispelType
		local tint = debuff.dispelType and DebuffTypeColor and DebuffTypeColor[debuff.dispelType]
		if tint then
			icon.edge:SetVertexColor(tint.r, tint.g, tint.b, 1)
		else
			icon.edge:SetVertexColor(0, 0, 0, 1)
		end
		local stacks = tonumber(debuff.stacks) or 0
		icon.stacks:SetText(stacks > 1 and stacks or "")
		local left, duration = tonumber(debuff.remaining), tonumber(debuff.duration)
		if left and duration and duration > 0 and not debuff.permanent then
			icon.left = left
			Drain(icon, left / duration)
			icon.time:SetText(TimeLeft(left))
		else
			icon.left = nil
			Drain(icon, 1)
			icon.time:SetText("")
		end
		icon:Show()
	end
	for index = count + 1, table.getn(bar.debuffs) do
		bar.debuffs[index]:Hide()
	end
	-- The name gives way to the health, and to the icons inside the bar.
	local inside = shape.place == "inside" and count * (DEBUFF_SIZE + DEBUFF_GAP) or 0
	bar.name:SetWidth(BAR_WIDTH - (bar.valueRoom or VALUE_ROOM) - 8 - (bar.markRoom or 0) - inside)
end

local KIND_LABELS = {
	final = "Final boss",
	boss = "Boss",
	rift = "Rift boss",
	guardian = "Lair guardian",
	elite = "Elite",
}

local function Fill(bar, unit, shape)
	local kind = Field(unit, "kind", 1) or "elite"

    local style = KINDS[kind] or KINDS.elite
	local own = shape.kinds[style.group]
	local name = Field(unit, "name", 3) or "?"
	local hp = tonumber(Field(unit, "hp", 4)) or 0
	local hpm = tonumber(Field(unit, "hpm", 5)) or 0
	local state = tonumber(Field(unit, "state", 6)) or 0
	local share = hpm > 0 and hp / hpm or 0
	local outOfRange = SurvivorUI_IsReborn() and Field(unit, "outOfRange") == true

	bar.unitName, bar.hp, bar.hpm = name, hp, hpm
	bar.unitId = Field(unit, "id", 2)
	-- The bars move up and down as the enemies come and go: the light follows.
	if bar == hovered then
		Light(bar)
	end
	bar.color = style.color
	bar.kindLabel = KIND_LABELS[kind]
	bar.kindSize = own.size
	bar.health:SetStatusBarColor(style.color[1], style.color[2], style.color[3], 0.9)
	bar.health:SetValue(share)

	-- Its raid mark before its name, when it wears one.
	local markRoom = 0
	local raid = SurvivorUI_RaidMarkOf and SurvivorUI_RaidMarkOf(Field(unit, "id", 2))
	if SurvivorUI_SetRaidMarkTexture then
		SurvivorUI_SetRaidMarkTexture(bar.raid, raid)
	end
	if raid then
		bar.raid:SetPoint("LEFT", bar, "LEFT", 2, 0)
		markRoom = BAR_HEIGHT - 1
	end
	if bar.markRoom ~= markRoom then
		bar.markRoom = markRoom
		bar.name:SetPoint("LEFT", bar, "LEFT", 5 + markRoom, 0)
	end

	-- An out-of-range Reborn Elite keeps its green health fill, but its
	-- name is subdued. Enraged bosses retain their existing red name.
	bar.name:SetText(name)
	if outOfRange then
		bar.name:SetTextColor(0.65, 0.65, 0.65)
	elseif state == 1 and (kind == "boss" or kind == "final") then
		bar.name:SetTextColor(1, 0.35, 0.35)
	else
		bar.name:SetTextColor(1, 1, 1)
	end

	-- In its kind's look (the options' Boss bars tab, else /sui opt's Frames
	-- & bar): 73%, 1.2M, 1.2M / 3.4M or 1.2M | 73%; Off, the name alone.
	if own.health == "off" then
		bar.value:SetText("")
		bar.valueRoom = 4
	else
		if SurvivorUI_HealthText then
			bar.value:SetText(SurvivorUI_HealthText(hp, hpm, own.health))
		else
			bar.value:SetText(math.floor(share * 100 + 0.5).."%")
		end
		bar.valueRoom = math.max(VALUE_ROOM, math.ceil(bar.value:GetStringWidth()) + 12)
	end

	-- The last known health remains in the bar; only its value text changes.
	if outOfRange then
		bar.value:SetText(SurvivorUI_T("Out of Range"))
		bar.valueRoom = math.max(VALUE_ROOM, math.ceil(bar.value:GetStringWidth()) + 12)
		bar.value:SetTextColor(0.65, 0.65, 0.65)
	else
		bar.value:SetTextColor(1, 1, 1)
	end

	-- Subdue the background and border, not the Elite's green health fill.
	bar.backing:SetVertexColor(0.08, 0.08, 0.10, outOfRange and 0.55 or 0.92)

	-- The target wears a white border; an out-of-range Elite's border
	-- is subdued without changing its health-bar color.
	local borderAlpha = outOfRange and 0.55 or 1
	if UnitExists("target") and UnitName("target") == name then
		bar.border:SetVertexColor(1, 1, 1, borderAlpha)
	else
		bar.border:SetVertexColor(0, 0, 0, borderAlpha)
	end
	FillDebuffs(bar, shape, style.group, tonumber(Field(unit, "id", 2)))
	bar:Show()
end

local function Wanted(unit, shape)
	local kind = Field(unit, "kind", 1)
	-- Rift Bosses are a Reborn-only unit kind.
	if kind == "rift" and not SurvivorUI_IsReborn() then return false end
	local style = KINDS[kind or ""]
	if not (style and shape.kinds[style.group].on) then
		return false
	end
	if kind == "guardian" then
		-- A guardian asleep in its lair is not a fight yet; one already hurt
		-- is, though the game still calls it asleep (feared from the first hit).
		local hp, hpm = tonumber(Field(unit, "hp", 4)) or 0, tonumber(Field(unit, "hpm", 5)) or 0
		return (tonumber(Field(unit, "state", 6)) or 0) == 1 or (hpm > 0 and hp > 0 and hp < hpm)
	end
	return true
end

-- The kinds in their order; two of a kind by their ids, then GUIDs.
-- GUIDs distinguish Reborn Elites that share the same creature ID.
local function Before(a, b)
	local ka = KINDS[Field(a, "kind", 1) or ""] or KINDS.elite
	local kb = KINDS[Field(b, "kind", 1) or ""] or KINDS.elite
	if ka.order ~= kb.order then
		return ka.order < kb.order
	end

	local ida = tonumber(Field(a, "id", 2)) or 0
	local idb = tonumber(Field(b, "id", 2)) or 0
	if ida ~= idb then
		return ida < idb
	end

	local guida = type(a) == "table" and a.guid
	local guidb = type(b) == "table" and b.guid
	if guida and guidb then
		return tostring(guida) < tostring(guidb)
	end
	return false
end

-- Reborn Guardian IDs are authoritative only when the current lair list
-- contains the same unit ID. A same-name or unassociated unit is not a Guardian.
local function RebornLairIds()
	if not AZS_GetLairs then
		return nil
	end

	local ok, lairs = pcall(AZS_GetLairs)
	if not ok or type(lairs) ~= "table" then
		return nil
	end

	local ids = {}
	for _, lair in pairs(lairs) do
		if type(lair) == "table" then
			local id = tonumber(Field(lair, "id", 4)) or 0
			if id > 0 then
				ids[tostring(id)] = true
			end
		end
	end
	return ids
end

-- Reborn keeps individual Guardians outside AZS_UNITS, in AZS_GetGuardians.
-- Add only lair-confirmed records; the Original unit list stays untouched.
local function UnitsWithRebornGuardians(units)
	-- GetPlayerBuff is part of the Original client API and is absent on Reborn.
	-- Returning the original list here preserves the Original path exactly.
	if not SurvivorUI_IsReborn() then
		return units
	end

	-- If the lair read fails, keep ordinary units but reject every Guardian.
	local lairIds = RebornLairIds()

	-- Read the live Guardian list only when it can be checked against lairs.
	local guardians
	if lairIds and AZS_GetGuardians then
		local ok, result = pcall(AZS_GetGuardians)
		if ok and type(result) == "table" then
			guardians = result
		end
	end

	-- Copy the unit array before merging so the API-owned list is never changed.
	-- Also reject any Guardian unit lacking a matching current lair ID.
	local merged, seen = {}, {}
	for index = 1, table.getn(units or {}) do
		local unit = units[index]
		local kind = Field(unit, "kind", 1)
		local id = Field(unit, "id", 2)
		if kind ~= "guardian" or (lairIds and id ~= nil and lairIds[tostring(id)]) then
			table.insert(merged, unit)
			if id ~= nil then
				seen[tostring(id)] = true
			end
		end
	end

	-- Convert only lair-confirmed Guardians to the named fields consumed by Fill and Wanted.
	for _, guardian in pairs(guardians or {}) do
		if type(guardian) == "table" and guardian.id ~= nil
			and lairIds and lairIds[tostring(guardian.id)]
			and not seen[tostring(guardian.id)] then
			table.insert(merged, {
				kind = "guardian",
				id = guardian.id,
				name = guardian.name,
				hp = guardian.hp,
				hpm = guardian.hpm,
				-- A sleeping Guardian is still shown after taking damage.
				state = guardian.awake and 1 or 0,
			})
			seen[tostring(guardian.id)] = true
		end
	end

	return merged
end

------------------------------------------------------------------------------
-- Reborn Elites: follow SurvivorPlates' complete world-anchor acquisition and
-- matching sequence. GUIDs keep same-named Elites as separate Boss Bar records.
-- Native nameplate health is read without changing the nameplates themselves.

local REBORN_ANCHOR_QUERY = {
	kinds = { "elite", "guardian", "boss", "finalBoss" },
	states = { "alive" },
}

local rebornAnchors = {}
local rebornAnchorReadAt = 0
local rebornEliteMemory = {}
local rebornPlateClaims = {}

local REBORN_CLAIM_LASTS = 0.6
local REBORN_NEAR = 24

-- A new run can reuse creature GUIDs. Never carry Elite health or
-- nameplate-range history from the previous run into the next one.
local rebornRunId

local function ResetRebornRunIfChanged()
	local runId

	if AZS_API_RunId then
		local ok, value = pcall(AZS_API_RunId)
		if ok then
			runId = value
		end
	end

	-- The run table is a fallback if the helper is not available yet.
	if runId == nil and type(AZS_ZONE) == "table" then
		runId = AZS_ZONE.run
	end

	if runId ~= nil and runId ~= rebornRunId then
		rebornRunId = runId
		rebornAnchors = {}
		rebornAnchorReadAt = 0
		rebornEliteMemory = {}
		rebornPlateClaims = {}
	end
end

-- Read the complete living-anchor list, just as SurvivorPlates does.
-- Never replace a good list with a partial or failed read.
local function ReadRebornAnchors()
	rebornAnchorReadAt = GetTime()

	if not AZS_GetWorldAnchors then
		return false
	end

	local found, cursor = {}, nil
	local liveGuardians = {}
	-- Confirm a Guardian only when its unit ID is present in both live APIs.
	-- If the lair read fails, no world anchor is promoted to Guardian.
	local lairIds = RebornLairIds()
	if lairIds and AZS_GetGuardians then
		local ok, guardians = pcall(AZS_GetGuardians)
		if ok and type(guardians) == "table" then
			for _, guardian in pairs(guardians) do
				if type(guardian) == "table" and guardian.id ~= nil
					and lairIds[tostring(guardian.id)] then
					liveGuardians[tostring(guardian.id)] = true
				end
			end
		end
	end

	for page = 1, 4 do
		local ok, result = pcall(AZS_GetWorldAnchors, REBORN_ANCHOR_QUERY, cursor, 256)
		if not ok or type(result) ~= "table" or type(result.entries) ~= "table" then
			return false
		end

		for index = 1, table.getn(result.entries) do
			local entry = result.entries[index]
			if type(entry) == "table" and entry.kind and entry.name and entry.anchorId then
				local unit = entry.unitId and tostring(entry.unitId)
				table.insert(found, {
					anchorId = entry.anchorId,
					kind = entry.kind,
					name = entry.name,
					unit = unit,
					guid = entry.guid and tostring(entry.guid),
					guardianConfirmed = entry.kind == "guardian" and unit ~= nil
						and liveGuardians[unit] == true,
				})
			end
		end

		if not result.hasMore or not result.nextCursor then
			rebornAnchors = found

			local aliveGuids, aliveAnchors = {}, {}
			for index = 1, table.getn(found) do
				local anchor = found[index]
				aliveAnchors[tostring(anchor.anchorId)] = true
				if anchor.kind == "elite" and anchor.guid then
					aliveGuids[anchor.guid] = true
				end
			end

			for guid in pairs(rebornEliteMemory) do
				if not aliveGuids[guid] then
					rebornEliteMemory[guid] = nil
				end
			end

			for frame, claim in pairs(rebornPlateClaims) do
				if not aliveAnchors[tostring(claim.anchorId)] then
					rebornPlateClaims[frame] = nil
				end
			end

			return true
		end

		cursor = result.nextCursor
	end

	return false
end

-- Read live native nameplate health. Prefer SurvivorPlates' registry when
-- available; otherwise discover unskinned native plates independently.
local function ReadRebornElitePlates()
	local found, seen = {}, {}

	if not WorldFrame or not WorldFrame.GetEffectiveScale then
		return found
	end

	local worldScale = WorldFrame:GetEffectiveScale()
	if not worldScale or worldScale == 0 then
		return found
	end

	local function AddPlate(plate, overlay, health, nameRegion)
		if not plate or seen[plate] or not plate.IsVisible
				or not plate:IsVisible() or not plate.GetCenter
				or not plate.GetEffectiveScale then
			return
		end

		-- SurvivorPlates retains the original native health and name objects.
		if overlay and overlay.stock then
			health = overlay.stock.health
			nameRegion = overlay.stock.name
		end

		if not health or not health.GetMinMaxValues or not health.GetValue
				or not nameRegion or not nameRegion.GetText then
			return
		end

		-- The native name is the current occupant. The overlay's lastName is
		-- cached state and can be stale when Reborn recycles a nameplate.
		local name = nameRegion:GetText()
		if (not name or name == "") and overlay then
			name = overlay.lastName
		end

		local low, high = health:GetMinMaxValues()
		local value = health:GetValue()
		local x, y = plate:GetCenter()
		local scale = plate:GetEffectiveScale() / worldScale

		if name and name ~= "" and low and high and high > low
				and value and x and y and scale then
			seen[plate] = true

			table.insert(found, {
				frame = plate,
				name = name,
				hp = math.max(0, math.min(high - low, value - low)),
				hpm = high - low,
				x = x * scale,
				y = y * scale,

				-- SurvivorPlates has already verified these assignments
				-- against the projected anchor and the plate's position.
				claimAnchorId = overlay and overlay.claimAnchorId,
				claimName = overlay and overlay.claimName,
				claimKind = overlay and overlay.claim,
				claimUnit = overlay and overlay.unit,
				claimAt = overlay and overlay.claimAt,
			})
		end
	end

	-- Read SurvivorPlates' actual registry rather than relying on a second
	-- WorldFrame scan to rediscover frames it has already skinned.
	if type(SurvivorPlatesRegistry) == "table" then
		for index = 1, table.getn(SurvivorPlatesRegistry) do
			local overlay = SurvivorPlatesRegistry[index]
			if overlay then
				AddPlate(overlay.plate, overlay)
			end
		end
	end

	-- Independent fallback: discover native plates, including when
	-- SurvivorPlates is disabled.
	local children = { WorldFrame:GetChildren() }

	for index = 1, table.getn(children) do
		local plate = children[index]

		if plate and not seen[plate] then
			local overlay = plate.survivorOverlay
			local health, nameRegion
			local native = false

			if overlay and overlay.stock then
				health = overlay.stock.health
				nameRegion = overlay.stock.name
				native = health ~= nil and nameRegion ~= nil
			else
				local regions = { plate:GetRegions() }

				for regionIndex = 1, table.getn(regions) do
					local region = regions[regionIndex]

					if region and region.GetObjectType
							and region:GetObjectType() == "Texture"
							and region:GetTexture()
								== "Interface\\Tooltips\\Nameplate-Border" then
						native = true
						break
					end
				end

				if native then
					health = plate:GetChildren()

					local regions = { plate:GetRegions() }
					for regionIndex = 1, table.getn(regions) do
						local region = regions[regionIndex]

						if region and region.GetObjectType
								and region:GetObjectType() == "FontString" then
							nameRegion = region
							break
						end
					end
				end
			end

			if native then
				AddPlate(plate, overlay, health, nameRegion)
			end
		end
	end

	return found
end

-- Project every living anchor in one batch, preserving the request indexes.
-- This is the same projection call and attachment used by SurvivorPlates.
local function ProjectRebornAnchors()
	if not AZS_ProjectWorldAnchors then
		return nil
	end

	local count = table.getn(rebornAnchors)
	if count == 0 or count > 256 then
		return nil
	end

	-- Confirmed Reborn Guardians use adaptive body-height samples, as in
	-- SurvivorPlates. The native nameplate height varies by creature.
	local guardianOffsets = { 10, 12, 14, 16, 18 }
	local requests, requestMap = {}, {}
	for index = 1, count do
		local anchor = rebornAnchors[index]
		if anchor.guardianConfirmed then
			for offsetIndex = 1, table.getn(guardianOffsets) do
				table.insert(requests, {
					anchorId = anchor.anchorId,
					attachment = "position",
					offset = { x = 0, y = 0, z = guardianOffsets[offsetIndex] },
				})
				table.insert(requestMap, index)
			end
		else
			table.insert(requests, {
				anchorId = anchor.anchorId,
				-- Elite nameplates are vertically offset from the creature base.
				-- Project their base position so the horizontal coordinate can be matched.
				-- Other anchors retain their existing overhead projection.
				attachment = anchor.kind == "elite" and "position" or "overhead",
				offset = { x = 0, y = 0, z = 0 },
			})
			table.insert(requestMap, index)
		end
	end

	local spots = {}
	for first = 1, table.getn(requests), 256 do
		local batch = {}
		local last = math.min(first + 255, table.getn(requests))
		for requestIndex = first, last do
			table.insert(batch, requests[requestIndex])
		end
		local ok, result = pcall(AZS_ProjectWorldAnchors, batch)
		if ok and type(result) == "table" and type(result.entries) == "table" then
			for offset = 1, table.getn(result.entries) do
				local spot = result.entries[offset]
				local anchorIndex = requestMap[first + offset - 1]
				if anchorIndex and spot and spot.state == "onScreen" and spot.x and spot.y then
					spots[anchorIndex] = spots[anchorIndex] or {}
					table.insert(spots[anchorIndex], { x = spot.x, y = spot.y })
				end
			end
		end
	end

	return spots
end
-- Record the plate assignment for every anchor. Only an Elite assignment
-- updates the GUID-keyed health cache used by Boss Bars.
local function RememberRebornAnchor(anchor, plate, now)
	rebornPlateClaims[plate.frame] = {
		anchorId = anchor.anchorId,
		unit = anchor.unit,
		name = anchor.name,
		kind = anchor.kind,
		guid = anchor.guid,
		at = now,
	}

	if anchor.kind == "elite" and anchor.guid then
		local memory = rebornEliteMemory[anchor.guid] or {}
		memory.guid = anchor.guid
		memory.name = anchor.name
		memory.id = anchor.unit
		memory.hp = plate.hp
		memory.hpm = plate.hpm
		memory.lastPlateAt = now
		rebornEliteMemory[anchor.guid] = memory
	end
end

-- Native Elite nameplates sit above the creature base. Their horizontal
-- screen coordinate matches the base projection, but their vertical
-- coordinate does not. Match Elites horizontally; retain the original
-- two-dimensional distance check for every other anchor kind.
local function RebornPlateDistance(anchor, plate, spots)
	if type(spots) ~= "table" then
		return nil
	end

	local best
	for index = 1, table.getn(spots) do
		local spot = spots[index]
		local dx = plate.x - spot.x
		local distance
		if anchor.kind == "elite" then
			if math.abs(dx) <= REBORN_NEAR then
				distance = dx * dx
			end
		else
			local dy = plate.y - spot.y
			local candidate = dx * dx + dy * dy
			if candidate <= REBORN_NEAR * REBORN_NEAR then
				distance = candidate
			end
		end
		if distance and (not best or distance < best) then
			best = distance
		end
	end

	return best
end
-- Match world anchors to native plates. A fresh SurvivorPlates claim is
-- already position-verified, so trust its stable anchor ID directly.
-- Otherwise use Boss Bars' independent matching passes.
local function MatchRebornAnchors(plates, spots, now)
	local matched, taken = {}, {}

	-- First use SurvivorPlates' confirmed assignment. Do not repeat its
	-- positional check: Claim() has already verified that association.
	for anchorIndex = 1, table.getn(rebornAnchors) do
		local anchor = rebornAnchors[anchorIndex]

		for plateIndex = 1, table.getn(plates) do
			local plate = plates[plateIndex]
			local claimIsFresh = plate.claimAt
				and now - plate.claimAt < REBORN_CLAIM_LASTS

			if not taken[plateIndex] and claimIsFresh
					and plate.claimAnchorId == anchor.anchorId
					and plate.claimName == anchor.name
					and plate.claimKind == anchor.kind
					and plate.name == anchor.name
					and (not anchor.unit or plate.claimUnit == anchor.unit) then
				taken[plateIndex] = true
				matched[anchorIndex] = true
				RememberRebornAnchor(anchor, plate, now)
				break
			end
		end
	end

	-- The remaining passes are Boss Bars' independent fallback. They need
	-- projected positions, but confirmed SurvivorPlates claims do not.
	for anchorIndex = 1, table.getn(rebornAnchors) do
		local anchor = rebornAnchors[anchorIndex]
		local spot = spots and spots[anchorIndex]

		if spot and not matched[anchorIndex] then
			for plateIndex = 1, table.getn(plates) do
				local plate = plates[plateIndex]
				local claim = rebornPlateClaims[plate.frame]

				if not taken[plateIndex] and claim
						and claim.anchorId == anchor.anchorId
						and (not anchor.unit or claim.unit == anchor.unit)
						and claim.name == anchor.name
						and now - claim.at < REBORN_CLAIM_LASTS
						and plate.name == anchor.name then
					if RebornPlateDistance(anchor, plate, spot) then
						taken[plateIndex] = true
						matched[anchorIndex] = true
						RememberRebornAnchor(anchor, plate, now)
						break
					end
				end
			end
		end
	end

	-- If an anchor ID changes but its unit ID remains stable, retain the
	-- recent assignment by unit ID.
	for anchorIndex = 1, table.getn(rebornAnchors) do
		local anchor = rebornAnchors[anchorIndex]
		local spot = spots and spots[anchorIndex]

		if spot and not matched[anchorIndex] and anchor.unit then
			for plateIndex = 1, table.getn(plates) do
				local plate = plates[plateIndex]
				local claim = rebornPlateClaims[plate.frame]

				if not taken[plateIndex] and claim
						and claim.unit == anchor.unit
						and claim.name == anchor.name
						and now - claim.at < REBORN_CLAIM_LASTS
						and plate.name == anchor.name then
					if RebornPlateDistance(anchor, plate, spot) then
						taken[plateIndex] = true
						matched[anchorIndex] = true
						RememberRebornAnchor(anchor, plate, now)
						break
					end
				end
			end
		end
	end

	-- Finally resolve unmatched anchors globally by nearest same-name plate.
	-- Distinct same-named Elites remain assigned to distinct GUIDs.
	local candidates = {}

	for anchorIndex = 1, table.getn(rebornAnchors) do
		local anchor = rebornAnchors[anchorIndex]
		local spot = spots and spots[anchorIndex]

		if spot and not matched[anchorIndex] then
			for plateIndex = 1, table.getn(plates) do
				local plate = plates[plateIndex]

				if not taken[plateIndex] and plate.name == anchor.name then
					local distance = RebornPlateDistance(anchor, plate, spot)

					if distance then
						table.insert(candidates, {
							distance = distance,
							anchor = anchorIndex,
							plate = plateIndex,
						})
					end
				end
			end
		end
	end

	table.sort(candidates, function(left, right)
		if left.distance == right.distance then
			if left.anchor == right.anchor then
				return left.plate < right.plate
			end
			return left.anchor < right.anchor
		end
		return left.distance < right.distance
	end)

	for index = 1, table.getn(candidates) do
		local candidate = candidates[index]
		local anchor = rebornAnchors[candidate.anchor]
		local plate = plates[candidate.plate]

		if not matched[candidate.anchor] and not taken[candidate.plate] then
			matched[candidate.anchor] = true
			taken[candidate.plate] = true
			RememberRebornAnchor(anchor, plate, now)
		end
	end

	return matched
end

-- Add GUID-keyed Elite records to the existing Boss Bars list.
-- Every living Elite anchor gets a record, even before a native nameplate
-- has been matched. Native nameplate health is cached by GUID when found.
local function UnitsWithRebornElites(units)
	if not SurvivorUI_IsReborn() or not AZS_GetWorldAnchors or not AZS_ProjectWorldAnchors then
		return units
	end

	ResetRebornRunIfChanged()

	local now = GetTime()
	if now - rebornAnchorReadAt >= 0.25 then
		ReadRebornAnchors()
	end

	if table.getn(rebornAnchors) == 0 then
		return units
	end

	local plates = ReadRebornElitePlates()
	local spots = ProjectRebornAnchors()
	local matched = MatchRebornAnchors(plates, spots, now)

	-- Copy the incoming list; never modify API-owned records.
	local merged, seenGuids = {}, {}

	for index = 1, table.getn(units or {}) do
		local unit = units[index]
		table.insert(merged, unit)

		if type(unit) == "table" and unit.guid then
			seenGuids[tostring(unit.guid)] = true
		end
	end

	-- GUID is the identity. Do not collapse same-named Elites or Elites
	-- that share a creature/unit ID.
	for index = 1, table.getn(rebornAnchors) do
		local anchor = rebornAnchors[index]

		if anchor.kind == "elite" and anchor.guid
				and not seenGuids[anchor.guid] then
			local memory = rebornEliteMemory[anchor.guid]
			local hp, hpm

			-- A successful plate match has just refreshed this GUID's
			-- health from the native health bar.
			if memory and memory.hpm and memory.hpm > 0 then
				hp = tonumber(memory.hp) or 0
				hpm = tonumber(memory.hpm)
			end

			-- If no current plate match exists, refresh from target or
			-- mouseover when that token belongs to this exact GUID.
			if not matched[index] then
				local tokens = { "target", "mouseover" }

				for tokenIndex = 1, table.getn(tokens) do
					local token = tokens[tokenIndex]

					if UnitExists and UnitExists(token)
							and UnitGUID and UnitGUID(token) == anchor.guid
							and UnitHealth and UnitHealthMax then
						local tokenHP = tonumber(UnitHealth(token)) or 0
						local tokenHPM = tonumber(UnitHealthMax(token)) or 0

						if tokenHPM > 0 then
							hp, hpm = tokenHP, tokenHPM

							memory = memory or {}
							memory.guid = anchor.guid
							memory.name = anchor.name
							memory.id = anchor.unit
							memory.hp = hp
							memory.hpm = hpm
							rebornEliteMemory[anchor.guid] = memory
							break
						end
					end
				end
			end

			-- An Elite can be discovered before its health is observable.
			-- Never borrow health from another Elite with the same name.
			if not hpm or hpm <= 0 then
				hp, hpm = 0, 1
			end

			table.insert(merged, {
				kind = "elite",
				id = tonumber(anchor.unit) or anchor.unit or anchor.guid,
				guid = anchor.guid,
				name = anchor.name,
				hp = hp,
				hpm = hpm,
				-- An Elite whose world anchor is still on-screen is not out of range,
				-- even if its native nameplate briefly fails to match.
				outOfRange = memory ~= nil and memory.lastPlateAt ~= nil
					and not matched[index]
					and not (spots and spots[index])
					and now - memory.lastPlateAt >= REBORN_CLAIM_LASTS,
			})

			seenGuids[anchor.guid] = true
		end
	end

	return merged
end

local SHAPE = { kinds = { Boss = {}, RiftBoss = {}, Guardian = {}, Elite = {} } }

local function Update()
	local settings = Settings()
	local shown = 0
	-- Apart from the run tracker: shown whether it shows the bosses' health or
	-- not.
	if settings.bossBars and Playing() then
		local shape = Shape(SHAPE)
		local picked = {}
		-- Original gets its exact existing list; Reborn also gets its separate
		-- Guardian records and the GUID-keyed Elite records.
		local units = UnitsWithRebornGuardians(SurvivorUI_Units())
		units = UnitsWithRebornElites(units)
		for index = 1, table.getn(units) do
			local unit = units[index]
			if Wanted(unit, shape) then
				table.insert(picked, unit)
			end
		end
		table.sort(picked, Before)
		-- One under the other, each in its row (its icons' room with it).
		local left, widest, right = Column(shape)
		local y = 0
		for index = 1, math.min(shape.bars, table.getn(picked)) do
			local bar = Bar(index)
			Fill(bar, picked[index], shape)
			local size = bar.kindSize or 1
			Place(bar, left, y + bar.top * size, size)
			y = y + bar.tall * size + BAR_GAP
			shown = index
		end
		Room(left + widest + right, y - BAR_GAP)
	end
	for index = shown + 1, table.getn(bars) do
		bars[index]:Hide()
		bars[index].unitName = nil
		if bars[index] == hovered then
			Light(nil)
		end
	end
end

local elapsed = 0
holder:SetScript("OnUpdate", function()
	elapsed = elapsed + arg1
	if elapsed >= 0.1 then
		elapsed = 0
		Update()
	end
end)

-- For the options' preview: the bars' measures and shape, as drawn here.
SurvivorUI_BossBarsLook = {
	WIDTH = BAR_WIDTH, HEIGHT = BAR_HEIGHT, GAP = BAR_GAP, VALUE_ROOM = VALUE_ROOM,
	DEBUFF_SIZE = DEBUFF_SIZE, DEBUFF_GAP = DEBUFF_GAP, KINDS = KINDS,
	Shape = function() return Shape({ kinds = { Boss = {}, RiftBoss = {}, Guardian = {}, Elite = {} } }) end,
	Row = Row, IconAt = IconAt, Column = Column, Pick = Pick, TimeLeft = TimeLeft,
}

------------------------------------------------------------------------------
-- The game's own boss bars: away while these are on. The setting is the game's
-- and is saved, so the addon remembers that it was the one to turn it off.

local function ApplyGameHud()
	if not (AZS_SetHudShown and AZS_IsHudShown) then
		return
	end
	local settings = Settings()
	-- Away while these bars or the run tracker show the bosses' health.
	if settings.bossBars or settings.trackerHealth or settings.noGameBosses then
		if AZS_IsHudShown("bosses") then
			AZS_SetHudShown("bosses", false)
			settings.hidGameBosses = true
		end
	elseif settings.hidGameBosses then
		AZS_SetHudShown("bosses", true)
		settings.hidGameBosses = nil
	end
end

-- For the options: off, the Default one, or nothing ("When off").
SurvivorUI_GameHud = SurvivorUI_GameHud or {}
SurvivorUI_GameHud.bosses = ApplyGameHud

-- For the options' Run tracker tab, as its boss health is switched.
SurvivorUI_ApplyBossHud = ApplyGameHud

function SurvivorUI_BossBars(argument)
	local settings = Settings()
	if argument == "elites" then
		settings.bossBarsElites = not settings.bossBarsElites
		DEFAULT_CHAT_FRAME:AddMessage("Survivor UI: boss bars "..(settings.bossBarsElites and "list elites too." or "leave elites out."))
	else
		settings.bossBars = not settings.bossBars
		ApplyGameHud()
		DEFAULT_CHAT_FRAME:AddMessage("Survivor UI: "..(settings.bossBars and "boss bars on; the Default ones are put away." or (settings.noGameBosses and "boss bars off, and the Default ones stay away." or "boss bars off; the Default ones are back.")))
	end
	Update()
end

local loader = CreateFrame("Frame")
loader:RegisterEvent("PLAYER_ENTERING_WORLD")
loader:SetScript("OnEvent", function()
	RestorePlace()
	ApplyGameHud()
end)

if SurvivorUI_RegisterMover then
	SurvivorUI_RegisterMover(holder, "Boss bars", SavePlace, nil, function()
		DefaultPlace()
	end)
end
