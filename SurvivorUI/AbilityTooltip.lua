-- Survivor UI - Copyright (C) 2026 morderous - GPL-3.0 - github.com/morderous/survivor-ui
-- Modifications and Reborn development: jiminee.
-- Unified source: https://github.com/jiminee/survivor-ui-unified
-- Survivor UI: the ability tooltip, laid out again.
--
-- The game writes an ability's tooltip itself: the name and rank, how it is
-- cast and its cooldown, a description, then its upgrade, bonus and talent
-- lists. This file reads those lines and lays them out again. On Reborn, where
-- the native per-ability bonus list is absent, it builds an unconditional
-- "Your bonuses" section from the live AZS_STATS character-pane values.
-- The tooltip stays where the game placed it.
--
-- The game rewrites the tooltip a few times a second while the mouse stays,
-- so the layout is redone whenever its text changes. A tooltip it cannot read
-- is left as the game wrote it.

if SurvivorUI_Standby then return end

local FLAT = "Interface\\ChatFrame\\ChatFrameBackground"
local DOT = " \194\183 "

-- Upgrades come from the level-up cards (gold, as theirs), bonuses from what
-- is worn (green), talents from the talent tree (blue).
local SECTIONS = {
	{ prefix = "Upgrades: ",     title = "Upgrades",     color = { 1.00, 0.82, 0.30 } },
	{ prefix = "Your bonuses: ", title = "Your bonuses", color = { 0.12, 1.00, 0.00 } },
	{ prefix = "Talents: ",      title = "Talents",      color = { 0.44, 0.84, 1.00 } },
}

local DESCRIPTION_COLOR = { 0.72, 0.72, 0.72 }   -- neutral, so the school's color stands out
local HEAL_HEX = "|cff4dff70"                     -- a heal's amount, green
local RACE_COLOR = { 1.00, 0.82, 0.00 }

-- An ability wears the color of its school: the one its description names
-- ("29 Holy damage"), else its own (a heal or a buff names none), else
-- physical, red.
local SCHOOL_COLORS = {
	Holy     = { 1.00, 0.78, 0.15 },
	Fire     = { 1.00, 0.50, 0.10 },
	Frost    = { 0.30, 0.72, 1.00 },
	Nature   = { 0.30, 0.88, 0.25 },
	Shadow   = { 0.66, 0.38, 1.00 },
	Arcane   = { 1.00, 0.40, 0.85 },
	Physical = { 0.95, 0.27, 0.24 },
}
local SCHOOL_OF = {}
for school, names in pairs({
	Holy = { "Consecration", "Exorcism", "Hammer of Wrath", "Holy Shock", "Holy Wrath", "Judgement",
		"Hammer of Justice", "Holy Light", "Divine Shield", "Holy Shield", "Redemption", "Smite", "Holy Nova",
		"Power Word: Shield", "Renew", "Holy Fire", "Lightwell" },
	Shadow = { "Shadow Word: Pain", "Mind Blast", "Mind Flay", "Psychic Scream", "Devouring Plague", "Shadow Bolt",
		"Corruption", "Curse of Agony", "Death Coil", "Drain Life", "Fear", "Shadowmeld" },
	Fire = { "Flame Shock", "Magma Totem", "Searing Totem", "Fire Nova", "Fireball", "Flamestrike",
		"Fire Blast", "Blast Wave", "Pyroblast", "Immolate", "Rain of Fire", "Hellfire", "Searing Pain", "Soul Fire",
		"Explosive Trap", "Immolation Trap" },
	Frost = { "Frost Shock", "Frostbolt", "Frost Nova", "Blizzard", "Cone of Cold", "Ice Barrier", "Frost Trap" },
	Arcane = { "Arcane Missiles", "Arcane Explosion", "Polymorph", "Arcane Shot", "Moonfire", "Starfire",
		"Hunter's Mark", "Volley" },
	Nature = { "Lightning Bolt", "Chain Lightning", "Earth Shock", "Lightning Shield", "Healing Wave", "Stormstrike", "Rockbiter Weapon", "Wrath",
		"Hurricane", "Insect Swarm", "Entangling Roots", "Rejuvenation", "Regrowth", "Thorns", "Faerie Fire",
		"Serpent Sting" },
}) do
	for index = 1, table.getn(names) do
		SCHOOL_OF[names[index]] = school
	end
end

-- Each kind of number in a color of its own, the same in the summary and in
-- the description, so it reads at a glance: time blue, distance mint, a share
-- gold, damage its school's, a heal or a shield green, a count white. The
-- game's own rules (the same for everyone) take a dim shade of their kind's
-- color, so the eye goes to what the build changes. The words stay muted.
local COOLDOWN_HEX = "|cff8cccff"   -- light blue: seconds
local REACH_HEX = "|cff99f2bf"      -- mint: yards
local CRIT_HEX = "|cffffc214"       -- gold: a share, a critical strike's
local MUTED = { 0.62, 0.62, 0.62 }
local CODE = "|c%x%x%x%x%x%x%x%x"
local FIXED = {
	{ "(enemies are within )"..CODE.."([%d%.]+ yd)|r", "%1|cff5f9a80%2|r" },
	{ "(below )"..CODE.."([%d%.]+%%)|r( health)", "%1|cffa3842e%2|r%3" },
	{ CODE.."([%d%.]+%%)|r( weaker with each jump)", "|cffa3842e%1|r%2" },
}
-- What an ability does, by how its description begins: the second line says
-- it ("Nature heal", "Buff"), a buff's name in amber.
local KINDS = {
	{ "^Heals you", "heal" }, { "^Absorbs", "shield" }, { "^Shields you", "shield" },
	{ "^Makes you immune", "immunity" }, { "^Increases all your damage", "buff" },
	{ "^Your cooldowns recover", "buff" }, { "^For [%d%.]+ sec, enemies that hit you", "thorns" },
	{ "flee for", "control" }, { "^Roots", "control" }, { "^Stuns", "control" },
}
local BUFF_COLOR = { 1.00, 0.76, 0.30 }
local HEAL_COLOR = { 0.30, 1.00, 0.44 }

------------------------------------------------------------------------------
-- Rules: thin lines drawn across the tooltip, each over a blank line.

local rules = {}
local rulesUsed = 0

local function HideRules()
	for index = 1, table.getn(rules) do
		rules[index]:Hide()
	end
	rulesUsed = 0
end

local function Rule(line, color)
	rulesUsed = rulesUsed + 1
	local rule = rules[rulesUsed]
	if not rule then
		rule = GameTooltip:CreateTexture(nil, "ARTWORK")
		rule:SetTexture(FLAT)
		rule:SetHeight(1)
		rules[rulesUsed] = rule
	end
	local text = getglobal("GameTooltipTextLeft"..line)
	rule:ClearAllPoints()
	rule:SetPoint("LEFT", text, "LEFT", 0, 0)
	rule:SetPoint("RIGHT", GameTooltip, "RIGHT", -10, 0)
	rule:SetVertexColor(color[1], color[2], color[3], 0.6)
	rule:Show()
end

------------------------------------------------------------------------------
-- Reading what the game wrote.

local function Plain(text)
	text = string.gsub(text or "", "|c%x%x%x%x%x%x%x%x", "")
	text = string.gsub(text, "|r", "")
	return text
end

local function Signature()
	local parts = {}
	for line = 1, GameTooltip:NumLines() do
		local left = getglobal("GameTooltipTextLeft"..line)
		local right = getglobal("GameTooltipTextRight"..line)
		table.insert(parts, (left and left:GetText() or "").."~"..(right and right:IsShown() and right:GetText() or ""))
	end
	-- Reborn sends AZS_STATS independently of the native tooltip text.
	-- Include its update stamp so an open tooltip is redrawn when stats change.
	if AZS_STATS_UPDATED then
		table.insert(parts, "AZS_STATS_UPDATED="..tostring(AZS_STATS_UPDATED))
	end
	return table.concat(parts, "^")
end

-- "a, b, c" into { "a", "b", "c" }
local function List(text)
	local items = {}
	for item in string.gfind(text, "[^,]+") do
		item = string.gsub(item, "^%s+", "")
		item = string.gsub(item, "%s+$", "")
		if item ~= "" then
			table.insert(items, item)
		end
	end
	return items
end

-- Returns the tooltip's pieces, or nil when it is not an ability's.
local function Read()
	local count = GameTooltip:NumLines()
	if count < 2 then
		return nil
	end

	local ability = { stats = {}, description = {}, sections = {}, other = {} }
	local title = getglobal("GameTooltipTextLeft1")
	local rank = getglobal("GameTooltipTextRight1")
	ability.title = Plain(title:GetText())
	ability.rank = rank:IsShown() and Plain(rank:GetText()) or nil

	-- The line saying how it is cast: "Automatic" or "Passive", with the
	-- cooldown on its right. Lines above it are short stats ("11 yd radius").
	local castLine
	for line = 2, count do
		local left = Plain(getglobal("GameTooltipTextLeft"..line):GetText())
		local right = getglobal("GameTooltipTextRight"..line)
		local rightText = right:IsShown() and Plain(right:GetText()) or ""
		if string.find(rightText, "cooldown", 1, true) or left == "Automatic" or left == "Passive" then
			castLine = line
			ability.cast = left
			ability.cooldown = rightText ~= "" and rightText or nil
			break
		end
	end
	if not castLine then
		-- Reborn can use a compact layout: ability name, Rank N, description.
		-- In this layout, the rank is on the left side of line 2.
		local compactRankLine = getglobal("GameTooltipTextLeft2")
		local compactRank = compactRankLine and Plain(compactRankLine:GetText()) or ""

		if string.find(compactRank, "^Rank %d+$") then
			ability.rank = compactRank
			ability.compact = true

			-- Treat the rank line as the boundary before the description.
			-- The normal description-reading loop below starts at line 3.
			castLine = 2
		else
			return nil
		end
	end
	for line = 2, castLine - 1 do
		local text = Plain(getglobal("GameTooltipTextLeft"..line):GetText())
		if text ~= "" then
			table.insert(ability.stats, text)
		end
	end

	-- Everything below, one piece per line of text.
	for line = castLine + 1, count do
		local left = getglobal("GameTooltipTextLeft"..line)
		local r, g, b = left:GetTextColor()
		for piece in string.gfind((left:GetText() or "").."\n", "([^\n]*)\n") do
			local text = Plain(piece)
			local section
			for index = 1, table.getn(SECTIONS) do
				if string.sub(text, 1, string.len(SECTIONS[index].prefix)) == SECTIONS[index].prefix then
					section = SECTIONS[index]
					break
				end
			end
			local _, _, critChance, critDamage = string.find(text, "^(%d+%%) chance to crit for (%d+%%) damage")
			if section then
				table.insert(ability.sections, { info = section, items = List(string.sub(text, string.len(section.prefix) + 1)) })
			elseif critChance then
				ability.crit = critChance.." crit"..DOT..critDamage.." dmg"
			elseif text ~= "" then
				-- The description is the first text below the cast line; the
				-- rest ("Not learned yet", a racial's note) keep their color.
				if table.getn(ability.sections) == 0 and not ability.crit and table.getn(ability.other) == 0
					and (table.getn(ability.description) == 0 or ability.descriptionColor == r..g..b) then
					table.insert(ability.description, text)
					ability.descriptionColor = r..g..b
				else
					table.insert(ability.other, { text = text, color = { r, g, b } })
				end
			end
		end
	end

	-- Only an ability's tooltip has a rank, its upgrade lists or a crit line.
	if not (ability.rank and string.find(ability.rank, "^Rank")) and table.getn(ability.sections) == 0 and not ability.crit then
		return nil
	end
	return ability
end

------------------------------------------------------------------------------
-- Writing it again.

local function Capital(text)
	return string.upper(string.sub(text, 1, 1))..string.sub(text, 2)
end

-- What it does, in a few words, its color, and the school its damage names
-- ("193 Arcane damage", "294 Physical damage"), whose numbers take the color:
-- "Arcane damage"; else a heal or a shield of its spell's school ("Nature
-- heal", "Nature thorns"), a buff, an immunity or control; else (a description in another
-- language) its spell's school.
local function What(ability)
	for index = 1, table.getn(ability.description) do
		for word in string.gfind(ability.description[index], "(%a+) damage") do
			if SCHOOL_COLORS[word] then
				return word.." damage", SCHOOL_COLORS[word], word
			end
		end
	end
	local name = SurvivorUI_English and SurvivorUI_English(ability.title) or ability.title
	local own = SCHOOL_OF[name]
	local first = ability.description[1] or ""
	for index = 1, table.getn(KINDS) do
		if string.find(first, KINDS[index][1]) then
			local kind = KINDS[index][2]
			if kind == "heal" or kind == "shield" or kind == "thorns" then
				return own and own.." "..kind or Capital(kind), own and SCHOOL_COLORS[own] or HEAL_COLOR, nil
			end
			return Capital(kind), own and SCHOOL_COLORS[own] or BUFF_COLOR, nil
		end
	end
	return own or "Physical", SCHOOL_COLORS[own or "Physical"], nil
end

local function Hex(color)
	return string.format("|cff%02x%02x%02x", math.floor(color[1] * 255), math.floor(color[2] * 255), math.floor(color[3] * 255))
end

-- The description's numbers in their kind's color (seconds, yards, a share,
-- the damage of the ability's school, "29 Holy" with its unit), a heal or a
-- shield's amount green, the game's fixed rules back in the text's grey.
local function Highlight(text, school, schoolColor)
	text = string.gsub(text, "(%d[%d%.]*)(%%?)( ?)(%a*)", function(number, percent, space, word)
		if percent ~= "" then
			return CRIT_HEX..number.."%|r"..space..word
		elseif school and word == school then
			return Hex(schoolColor)..number..space..word.."|r"
		elseif word == "sec" then
			return COOLDOWN_HEX..number..space..word.."|r"
		elseif word == "yd" then
			return REACH_HEX..number..space..word.."|r"
		end
		return "|cffffffff"..number.."|r"..space..word
	end)
	if school then
		-- "29 Holy" took the color; "damage" after it joins in.
		text = string.gsub(text, school.."|r damage", school.." damage|r")
	end
	-- What it heals or shields, in green: "Heals you for 136", "for 50%".
	for _, lead in pairs({ "[Hh]eals you for ", "Absorbs the next ", "Absorbs up to ", "Shields you against ", "Restores " }) do
		text = string.gsub(text, "("..lead..")"..CODE, "%1"..HEAL_HEX)
	end
	-- Damage that names no school (thorns: "take 75 damage"), and the damage
	-- of a whole cast ("181 in all"): the ability's color.
	text = string.gsub(text, "|cffffffff([%d%.]+)|r damage", Hex(schoolColor).."%1 damage|r")
	text = string.gsub(text, "|cffffffff([%d%.]+)|r in all", Hex(schoolColor).."%1|r in all")
	for index = 1, table.getn(FIXED) do
		text = string.gsub(text, FIXED[index][1], FIXED[index][2])
	end
	return text
end

local function Spacer(color)
	GameTooltip:AddLine(" ")
	Rule(GameTooltip:NumLines(), color)
end

-- Read Reborn's selected talent ranks for the current run. The original game
-- has no meter API, so this helper safely returns nil there and leaves its
-- existing tooltip output untouched. Reborn's loadout request also requires
-- the local ownerId; without it, selected talents may not be returned.
local talentRankCacheRunId
local talentRankCache

-- Normalize names so capitalization and surrounding whitespace do not stop
-- a selected talent from matching the native tooltip's talent name.
local function TalentNameKey(name)
	name = Plain(name or "")
	name = string.gsub(name, "^%s+", "")
	name = string.gsub(name, "%s+$", "")
	return string.lower(name)
end

-- Read native talent definitions from Reborn's game data.
-- Each definition supplies its stable key, display name, maximum rank,
-- and description. This avoids maintaining our own talent-to-ability list.
local nativeTalentDefinitions

local function NativeTalentDefinitions()
	-- Reuse the lookup after it has been built.
	if nativeTalentDefinitions then
		return nativeTalentDefinitions
	end

	local definitions = {}

	-- Original Azeroth Survivors does not provide this Reborn global.
	if type(AZS_TALENT_TREES) ~= "table" then
		return definitions
	end

	-- Walk every class and every talent tree without assuming a fixed order.
	for _, classTrees in pairs(AZS_TALENT_TREES) do
		if type(classTrees) == "table" then
			for _, tree in pairs(classTrees) do
				if type(tree) == "table" then
					for _, entry in pairs(tree) do
						if type(entry) == "table" and entry.key then
							definitions[entry.key] = entry
						end
					end
				end
			end
		end
	end

	-- Cache only a populated lookup, in case the game data loads later.
	if next(definitions) then
		nativeTalentDefinitions = definitions
	end

	return definitions
end

local function SelectedTalentRanks()
	-- Only Reborn provides both of these run-scoped meter functions.
	if not (type(AZS_GetMeterContext) == "function" and type(AZS_GetMeterLoadout) == "function") then return nil end

	-- Protect the context request so an API error cannot interrupt a tooltip.
	local contextOK, context = pcall(AZS_GetMeterContext)
	if not contextOK or type(context) ~= "table" then return nil end

	local runId = context.runId
	local ownerId = context.localOwnerId
	if not runId or runId == "" then return nil end
	if not ownerId or ownerId == "" then return nil	end

	-- The selected talent tree is stable during a run; refresh on a new run.
	if talentRankCacheRunId == runId and talentRankCache then return talentRankCache end

	-- Both runId and localOwnerId identify the player's current run loadout.
	local loadoutOK, loadout = pcall(AZS_GetMeterLoadout, {
		apiVersion = 1, runId = runId, ownerId = ownerId,
	})
	if not loadoutOK then return nil end
	if type(loadout) ~= "table" then return nil	end
	if type(loadout.talents) ~= "table" then return nil	end

	-- Use Reborn's native definitions for names, descriptions, and maximum ranks.
	local nativeDefinitions = NativeTalentDefinitions()

	-- Index the selected talents by their display names and stable source keys.
	local selected = {}
	for _, talent in pairs(loadout.talents) do
		if type(talent) == "table" and talent.rank then
			-- Match the selected talent's stable key to its native game definition.
			local source = talent.sourceKey and loadout.sources and loadout.sources[talent.sourceKey]
			local shortKey = talent.sourceKey and string.gsub(talent.sourceKey, "^talent:", "")
			local definition = shortKey and nativeDefinitions[shortKey]

			-- Prefer the native name; use the loadout name if no definition exists.
			local name = (definition and definition.name) or (source and source.name) or talent.name

			-- Fall back to a readable name derived from the stable source key.
			if (not name or name == "") and talent.sourceKey then
				local shortName = string.gsub(talent.sourceKey, "^talent:", "")
				shortName = string.gsub(shortName, "_", " ")
				name = string.gsub(shortName, "(%a)([%w']*)", function(first, rest)
					return string.upper(first)..rest
				end)
			end

			if name and name ~= "" then
				-- Native definitions provide the actual maximum rank and description.
				local maximum = (definition and definition.ranks) or talent.rank
				-- Keep the native description so Write() can identify relevant abilities.
				local selectedEntry = {
					name = name,
					rank = talent.rank,
					maximum = maximum,
					sourceKey = talent.sourceKey,
					description = definition and definition.text,
				}

				selected[TalentNameKey(name)] = selectedEntry

				if talent.sourceKey then
					selected["@"..talent.sourceKey] = selectedEntry
				end
			end
		end
	end

	-- Cache even an empty successful result; a new run causes a fresh request.
	talentRankCacheRunId = runId
	talentRankCache = selected
	return selected
end

-- Build the unconditional character bonuses that can affect this ability.
-- Reborn's AZS_STATS is the same live stat table used by the character pane.
-- Conditional talent bonuses are deliberately excluded from this section.
local function AbilityBonusItems(ability)
	if type(AZS_STATS) ~= "table" then
		return nil
	end

	local stats = AZS_STATS
	local text = table.concat(ability.description or {}, " ").." "..table.concat(ability.stats or {}, " ")
	text = string.lower(text)
	local items = {}

	-- Damage bonuses apply only when the ability actually deals damage.
	-- Do not mistake a defensive "damage reduction" description for damage.
	local hasDamageWord = string.find(text, "damage", 1, true) ~= nil
	local hasDamageReduction = string.find(text, "damage reduction", 1, true) ~= nil
	local describesDamageDealt = string.find(text, "deal", 1, true) ~= nil
		or string.find(text, "damage to", 1, true) ~= nil
		or string.find(text, "damage every", 1, true) ~= nil
		or string.find(text, "damage each", 1, true) ~= nil
		or string.find(text, "damage per", 1, true) ~= nil
	local dealsDamage = hasDamageWord and (not hasDamageReduction or describesDamageDealt)

	-- Area bonuses are limited to abilities whose descriptions identify an
	-- area, radius, nearby enemies, or an explicit distance around a point.
	local hasArea = string.find(text, "radius", 1, true) ~= nil
		or string.find(text, "area", 1, true) ~= nil
		or string.find(text, "nearby enemies", 1, true) ~= nil
		or string.find(text, "all enemies", 1, true) ~= nil
		or string.find(text, "enemies around", 1, true) ~= nil
		or string.find(text, "within %d+%.?%d* yd", 1) ~= nil

	-- Extra targets matter only when the spell has a finite target limit.
	local hasTargetLimit = string.find(text, "up to %d+ targets") ~= nil
		or string.find(text, "up to %d+ enemies") ~= nil
		or string.find(text, "hits %d+ targets") ~= nil
		or string.find(text, "hits %d+ enemies") ~= nil
		or string.find(text, "jumps to %d+ targets") ~= nil
		or string.find(text, "jumps to %d+ enemies") ~= nil

	-- A cooldown can be read directly from the tooltip. Compact Reborn
	-- tooltips omit it, so also match the native AZS_SPELLS key when possible.
	local hasCooldown = ability.cooldown and ability.cooldown ~= ""
	if not hasCooldown and type(AZS_SPELLS) == "table" then
		local englishName = SurvivorUI_English and SurvivorUI_English(ability.title) or ability.title
		local wanted = TalentNameKey(englishName)
		for _, spell in pairs(AZS_SPELLS) do
			if type(spell) == "table" and spell.key then
				local spellName = string.gsub(spell.key, "_", " ")
				if TalentNameKey(spellName) == wanted and tonumber(spell.cdmax or spell.cd or 0) > 0 then
					hasCooldown = true
					break
				end
			end
		end
	end

	-- Character-pane factors are stored from 1.0 (no bonus): 1.21 is +21%.
	-- Chance fields are stored from 0: 0.15 is 15%. Cooldown stores the share
	-- of the base cooldown remaining: 0.85 means 15% cooldown reduction.
	local function AddFactor(field, label)
		local value = tonumber(stats[field])
		if value and value > 1.0001 then
			local percent = math.floor((value - 1) * 100 + 0.5)
			if percent > 0 then table.insert(items, "+"..percent.."% "..label) end
		end
	end
	local function AddChance(field, label)
		local value = tonumber(stats[field])
		if value and value > 0.0001 then
			local percent = math.floor(value * 100 + 0.5)
			if percent > 0 then table.insert(items, percent.."% "..label) end
		end
	end

	if dealsDamage then
		AddFactor("dmg", "Damage")
		AddChance("crit", "Critical strike")
		AddFactor("cm", "Critical damage")
	end

	if hasCooldown then
		local remaining = tonumber(stats.cd)
		if remaining and remaining < 0.9999 then
			local percent = math.floor((1 - remaining) * 100 + 0.5)
			if percent > 0 then table.insert(items, percent.."% Cooldown reduction") end
		end
	end

	if hasArea then
		AddFactor("area", "Area of effect")
	end

	if hasTargetLimit then
		local extra = tonumber(stats.cnt)
		if extra and extra > 0 then
			table.insert(items, "+"..math.floor(extra + 0.5).." Extra targets")
		end
	end

	if table.getn(items) == 0 then
		return nil
	end
	return items
end

local function Write(ability)
	-- Reborn needs an explicit cursor anchor; the original game already
	-- positions ability tooltips correctly, so preserve its native behavior.
	if type(AZS_GetMeterContext) == "function" then
		GameTooltip:SetOwner(UIParent, "ANCHOR_CURSOR")
	end
	HideRules()
	GameTooltip:ClearLines()
	local what, tint, school = What(ability)

	if ability.rank then
		-- "Rank 2", or a Roman numeral, II, as set (the options, Tooltips).
		local _, _, number = string.find(ability.rank, "^Rank (%d+)$")
		local rank = number and SurvivorUI_RankText and SurvivorUI_RankText(number) or ability.rank
		GameTooltip:AddDoubleLine(ability.title, rank, tint[1], tint[2], tint[3], MUTED[1], MUTED[2], MUTED[3])
	else
		GameTooltip:AddLine(ability.title, tint[1], tint[2], tint[3])
	end
	-- "Physical damage · Automatic", what it does in its color; "3.4 sec"
	-- cooldown, "28 yd" range, "7%" crit "204%" damage.
	-- Compact Reborn ability tooltips do not provide a cast type.
	-- Only append the cast type when the original tooltip supplied one.
	local cooldown = string.gsub(ability.cooldown or " ", "^([%d%.]+ sec)", COOLDOWN_HEX.."%1|r")
	local summary = Hex(tint)..what.."|r"
	if ability.cast and ability.cast ~= "" then
		summary = summary..DOT..ability.cast
	end
	GameTooltip:AddDoubleLine(summary, cooldown,
		MUTED[1], MUTED[2], MUTED[3], MUTED[1], MUTED[2], MUTED[3])
	if table.getn(ability.stats) > 0 or ability.crit then
		local reach = string.gsub(table.concat(ability.stats, DOT), "([%d%.]+ yd)", REACH_HEX.."%1|r")
		local crit = string.gsub(ability.crit or " ", "(%d+%%)", CRIT_HEX.."%1|r")
		GameTooltip:AddDoubleLine(reach, crit, MUTED[1], MUTED[2], MUTED[3], MUTED[1], MUTED[2], MUTED[3])
	end

	if table.getn(ability.description) > 0 then
		Spacer(tint)
		for index = 1, table.getn(ability.description) do
			GameTooltip:AddLine(Highlight(ability.description[index], school, tint),
				DESCRIPTION_COLOR[1], DESCRIPTION_COLOR[2], DESCRIPTION_COLOR[3], 1)
		end
	end

	-- Fetch the Reborn ranks once, then annotate only names already listed in
	-- this ability's native Talents section. Other sections are not changed.
	-- Fetch the selected Reborn talents for this run.
	local talentRanks = SelectedTalentRanks()

	-- Check whether the game already supplied a native Talents section.
	-- If it did, keep using that section instead of creating a duplicate.
	local hasNativeTalentSection = false
	local hasNativeBonusSection = false

	for index = 1, table.getn(ability.sections) do
		local title = ability.sections[index].info.title
		if title == "Talents" then
			hasNativeTalentSection = true
		elseif title == "Your bonuses" then
			hasNativeBonusSection = true
		end
	end

	-- Reborn does not provide the original per-ability bonus list. Build it
	-- from the same unconditional AZS_STATS values shown in the character pane.
	-- Insert it between Upgrades and Talents, matching the original section order.
	if not hasNativeBonusSection then
		local bonusItems = AbilityBonusItems(ability)
		if bonusItems then
			local bonusSection = { info = SECTIONS[2], items = bonusItems }
			local insertAt = table.getn(ability.sections) + 1
			for index = 1, table.getn(ability.sections) do
				if ability.sections[index].info.title == "Talents" then
					insertAt = index
					break
				end
			end
			table.insert(ability.sections, insertAt, bonusSection)
		end
	end

	-- Find selected talents whose native descriptions name this ability.
	-- General-stat talents are excluded because they do not name an ability.
	local relevantTalentEntries = {}

	if talentRanks and not hasNativeTalentSection then
		-- Normalize the hovered ability name for a case-insensitive comparison.
		local abilityName = SurvivorUI_English and SurvivorUI_English(ability.title) or ability.title
		local abilityKey = TalentNameKey(abilityName)

		-- Only inspect the source-key entries; the name index contains duplicates.
		for key, talent in pairs(talentRanks) do
			if string.sub(key, 1, 1) == "@" and talent.description then
				local descriptionKey = TalentNameKey(talent.description)

				-- A talent is relevant only when its description names this ability.
				if abilityKey ~= "" and string.find(descriptionKey, abilityKey, 1, true) then
					table.insert(relevantTalentEntries, talent)
				end
			end
		end

	end

	for index = 1, table.getn(ability.sections) do
		local section = ability.sections[index]
		local color = section.info.color
		Spacer(color)
		GameTooltip:AddLine(section.info.title, color[1], color[2], color[3])
		for item = 1, table.getn(section.items) do
			local text = section.items[item]

			-- Show the selected rank only for relevant talents, e.g. "Lethal Shots (5/5)".
			if section.info.title == "Talents" then
				local talent = talentRanks and talentRanks[TalentNameKey(text)]
				if talent then
					text = text.." ("..tostring(talent.rank).."/"..tostring(talent.maximum)..")"
				end
			end

			-- "+35% damage" as "Damage ... +35%"; a talent is a name alone.
			local _, _, value, label = string.find(text, "^([%+%-]?[%d%.]+%%?) (.+)$")
			if value then
				GameTooltip:AddDoubleLine("  "..Capital(label), value, MUTED[1], MUTED[2], MUTED[3], color[1], color[2], color[3])
			else
				GameTooltip:AddLine("  "..text, color[1], color[2], color[3])
			end
		end
	end

	local racial
	-- Add a Talents section only when matching selected talents were found.
	-- If the game already supplied a native Talents section, its existing
	-- rendering above remains in control and no duplicate section is created.
	if table.getn(relevantTalentEntries) > 0 then
		local color = SECTIONS[3].color

		Spacer(color)
		GameTooltip:AddLine(SECTIONS[3].title, color[1], color[2], color[3])

		for index = 1, table.getn(relevantTalentEntries) do
			local talent = relevantTalentEntries[index]
			local text = talent.name.." ("..tostring(talent.rank).."/"..tostring(talent.maximum)..")"

			GameTooltip:AddLine("  "..text, color[1], color[2], color[3])
		end
	end
	if table.getn(ability.other) > 0 then
		Spacer(MUTED)
		for index = 1, table.getn(ability.other) do
			local other = ability.other[index]
			GameTooltip:AddLine(other.text, other.color[1], other.color[2], other.color[3], 1)
			racial = racial or string.find(other.text, "^Racial")
		end
	end

	-- The racial: the race's traits too, as the game told them in the chat at
	-- a run's start (BuildList.lua).
	local race, traits
	if racial and SurvivorUI_Racials then
		race, traits = SurvivorUI_Racials()
	end
	if traits and table.getn(traits) > 0 then
		Spacer(RACE_COLOR)
		GameTooltip:AddLine((race or "Race").."'s traits", RACE_COLOR[1], RACE_COLOR[2], RACE_COLOR[3])
		for index = 1, table.getn(traits) do
			GameTooltip:AddLine("|cffffd100"..traits[index].name.."|r  "..traits[index].text,
				DESCRIPTION_COLOR[1], DESCRIPTION_COLOR[2], DESCRIPTION_COLOR[3], 1)
		end
	end

	-- Shown again to fit the new lines, where the game placed it.
	GameTooltip:Show()
end

------------------------------------------------------------------------------
-- An item's tooltip, laid out again (the character pane, the jewelry, the
-- loot): the bind line goes, as nothing is traded in a run; the health a
-- piece gives in green; each "Equip:" effect a line of its own under a green
-- rule, without the word, its numbers in their colors as an ability's. It is
-- told by what it says, a bind line or an effect, as the game fills some of
-- these tooltips itself (the character pane's slots); the words are the
-- game's global strings (ITEM_BIND_ON_PICKUP...), in any language, else
-- English's.

local WHITE = { 1, 1, 1 }
local EFFECT_COLOR = { 0.12, 1.00, 0.00 }
local BIND_WORDS = {
	ITEM_BIND_ON_PICKUP = "Binds when picked up", ITEM_BIND_ON_EQUIP = "Binds when equipped",
	ITEM_BIND_ON_USE = "Binds when used", ITEM_SOULBOUND = "Soulbound",
}

-- Its lines: those before its first effect, its effects, those after; nil
-- when it is not an item's (no bind line, no effect) or carries a price.
local function ReadItem()
	local count = GameTooltip:NumLines()
	if count < 2 or (GameTooltipMoneyFrame and GameTooltipMoneyFrame:IsShown()) then
		return nil
	end
	local binds = {}
	for key, english in pairs(BIND_WORDS) do
		binds[getglobal(key) or english] = true
		binds[english] = true
	end
	local equip = (ITEM_SPELL_TRIGGER_ONEQUIP or "Equip:").." "
	local item = { before = {}, effects = {}, after = {} }
	for line = 1, count do
		local left = getglobal("GameTooltipTextLeft"..line)
		local right = getglobal("GameTooltipTextRight"..line)
		local text = left:GetText() or ""
		local plain = Plain(text)
		if binds[plain] then
			item.bound = true
		elseif string.sub(plain, 1, string.len(equip)) == equip then
			table.insert(item.effects, string.sub(plain, string.len(equip) + 1))
		else
			local r, g, b = left:GetTextColor()
			local entry = { text = text, color = { r, g, b } }
			if right:IsShown() and (right:GetText() or "") ~= "" then
				local rr, rg, rb = right:GetTextColor()
				entry.right, entry.rightColor = right:GetText(), { rr, rg, rb }
			end
			table.insert(table.getn(item.effects) > 0 and item.after or item.before, entry)
		end
	end
	if not (item.bound or table.getn(item.effects) > 0) then
		return nil
	end
	return item
end

local function ItemLine(entry, first)
	local text = entry.text
	-- "+64 Health": the health in green, the other numbers white.
	if not first then
		text = string.gsub(text, "^(%+?[%d%.]+)( [Hh]ealth)$", HEAL_HEX.."%1|r%2")
	end
	local color = entry.color
	if entry.right then
		local right = entry.rightColor
		GameTooltip:AddDoubleLine(text, entry.right, color[1], color[2], color[3], right[1], right[2], right[3])
	else
		GameTooltip:AddLine(text, color[1], color[2], color[3], not first and 1 or nil)
	end
end

local function WriteItem(item)
	HideRules()
	GameTooltip:ClearLines()
	for index = 1, table.getn(item.before) do
		ItemLine(item.before[index], index == 1)
	end
	if table.getn(item.effects) > 0 then
		Spacer(EFFECT_COLOR)
		for index = 1, table.getn(item.effects) do
			GameTooltip:AddLine(Highlight(item.effects[index], nil, WHITE),
				DESCRIPTION_COLOR[1], DESCRIPTION_COLOR[2], DESCRIPTION_COLOR[3], 1)
		end
	end
	if table.getn(item.after) > 0 then
		Spacer(MUTED)
		for index = 1, table.getn(item.after) do
			ItemLine(item.after[index])
		end
	end
	GameTooltip:Show()
end

------------------------------------------------------------------------------
-- Watching for the game's text.

local written                   -- the signature of the last layout written

-- An item's tooltip is the game's own, in the flat look, for everyone from
-- v3.0.37 (the default from v3.0.30; the choice is gone, the layout below to
-- be retired). The spells' are still laid out again.
function SurvivorUI_ItemTooltipOn() return false end

local watcher = CreateFrame("Frame")
watcher:SetScript("OnUpdate", function()
	if not GameTooltip:IsVisible() then
		return
	end
	-- Each switched off as a module: the game's own layout stays.
	local featureValue
	local featureCallOK = true
	if type(SurvivorUI_Feature) == "function" then
		local value
		featureCallOK, value = pcall(SurvivorUI_Feature, "abilityTooltip")
		featureValue = featureCallOK and value or ("ERROR: "..tostring(value))
	else
		featureValue = "feature function missing"
	end
	-- Preserve the module's original truthy-setting behavior (not just true).
	local abilities = not SurvivorUI_Feature or (featureCallOK and featureValue)
	local items = SurvivorUI_ItemTooltipOn()
	local signature = Signature()
	if not (abilities or items) then return end
	if signature == written then
		return
	end
	HideRules()
	written = nil
	local ok, ability = false, nil
	if abilities then
		ok, ability = pcall(Read)
	end
	if ok and ability then
		local wrote, problem = pcall(Write, ability)
		if wrote then written = Signature() end
	elseif items then
		local fine, item = pcall(ReadItem)
		if fine and item and pcall(WriteItem, item) then
			written = Signature()
		end
	end
end)

-- An item's tooltip laid out at once, as the game fills it: the character
-- pane fills its slot's again every frame, so a layout a frame later would
-- never show. The game's answers (hasItem, hasCooldown...) are passed on.
local function ItemNow()
	if not SurvivorUI_ItemTooltipOn() then
		return
	end
	local fine, item = pcall(ReadItem)
	if fine and item and pcall(WriteItem, item) then
		written = Signature()
	end
end
for _, method in pairs({ "SetInventoryItem", "SetHyperlink", "SetBagItem", "SetLootItem", "SetLootRollItem",
		"SetMerchantItem", "SetQuestItem", "SetQuestLogItem", "SetTradePlayerItem", "SetInboxItem" }) do
	local stock = GameTooltip[method]
	if stock then
		GameTooltip[method] = function(self, a, b, c, d)
			local x, y, z = stock(self, a, b, c, d)
			ItemNow()
			return x, y, z
		end
	end
end

-- Rules belong to this layout only: they go when the tooltip closes.
local stockHide = GameTooltip:GetScript("OnHide")
GameTooltip:SetScript("OnHide", function()
	HideRules()
	written = nil
	if stockHide then
		stockHide()
	end
end)
