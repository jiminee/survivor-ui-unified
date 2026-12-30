-- Survivor Plates - Copyright (C) 2026 morderous - GPL-3.0 - github.com/morderous/survivor-ui
-- odifications and Reborn development: jiminee.
-- Unified source: https://github.com/jiminee/survivor-ui-unified
-- Survivor Plates: nameplates for Azeroth Survivors, in the manner of the old
-- plates (SurvivorUI Classic's, brought here in v3.0.53 with its corners less
-- round, Lucas 2026-11-02): a thin black line round the bar, the name over it,
-- the health's share small inside. The rank and file in red; the elites, the
-- lair guardians, the bosses and the final boss in the item qualities' colors
-- (uncommon, rare, epic, legendary), each a little larger, with a skull over
-- the name, each meaner. The bosses' plates in front, then the guardians',
-- then the elites', the rank and file a little faded behind. Your target's
-- line is gold, its debuffs over it; the boss bar under the mouse (Survivor
-- UI's) lines its enemy's in white. The plate under the mouse glows, comes to
-- the front of the others and takes the click: with clicks going through the
-- plates it is the only one that does. A friend's plate is thinner, in a gold
-- rim: a member of a co-op run's party in the class's color, told by its name
-- among party1 to party4, every other friend (pets, summons, totems) in mint.
-- A friend down has no plate: the client gives a fallen hero none (seen
-- 2026-10-23), and Survivor UI's party frames say DOWN.
--
-- Each enemy's kind is the game's: the world anchors of the elites, lair
-- guardians and bosses alive (the game's 0.139.2), read four times a second
-- and put on the screen ten times, each claiming the nearest plate of its
-- name (the client seats a plate's middle on its unit's overhead spot, 4
-- points off at most, seen 2026-11-02); and the target's from AZS_UnitKind.
-- A lair guardian is named as its zone's elites, so name and health alone
-- cannot tell the two: the anchor's own kind and projected position do. A
-- plate no anchor claims (the layout Stacking moves plates apart) goes by its
-- name and target status.
--
-- The 1.12 client owns the nameplate frames: they are unnamed children of
-- WorldFrame, recognized by their border texture. Each one is skinned once,
-- its stock art blanked and our own drawn on it from the stock health bar's
-- values. The client keeps a pool of plates and hands them from unit to unit
-- as the enemies come within 20 yards, go and die: in a crowd, every moment.
-- So each plate is read again every frame (its name, its bar's color and
-- health), else one handed on shows its last unit's look for a moment.
--
-- The bars sit exactly where the client seats its plates: position and
-- stacking are the client's own, its Nameplate Layout (the game's 0.131,
-- Options, Nameplates) set to Overlapping once for everyone, and from then on
-- as chosen there or here.
--
-- A raid mark (the game's 0.115; Survivor UI's Raid marks put them on their
-- own) is the client's own icon, the plate's last region, left of the bar: the
-- client hangs it off its wider stock plate's edge, far from the bar. The
-- marks Survivor UI draws on the enemies (its Raid marks, "Draw the enemies'
-- marks") go there too, on a plate its anchor claimed; its World markers then
-- leave that enemy to the plate (SurvivorPlates_PlateShows).
--
-- Each kind is chosen on its own (/splates, or Survivor UI's options): the
-- enemies' four, normal, elites, guardians and bosses (all but the rank and
-- file by default, as SurvivorUI Classic's; a kind left out shows as your
-- target only with /splates target: the game moves the target on its own,
-- and with the rank and file left out its plate jumps from one to the next,
-- asked for by Klopp), and the friends' three, your pets and summons and your
-- totems (asked for on Discord by Sedz and Amarolk, with a warlock's many
-- demons about) and the members of a co-op run's party (the game's 0.113;
-- asked for by Klopp and ChaoticBon), all on by default. A plate left out has
-- its bar hidden, the plate itself untouched: the client keeps it, and its
-- target's light (the target's plate the one at full alpha).
--
-- Slash commands:
--   /splates none       no nameplates at all, or back (the default)
--   /splates normal | elites | guardians | bosses     each enemy kind, on or off
--   /splates pets | totems | party                    each friend's, on or off
--   /splates target     the target's plate though its kind is left out, or not (the default)
--   /splates names      names on every plate (the default), or only on elites, guardians, bosses and friends
--   /splates keys       V and Shift+V ignored (default), or let them work as the game has them
--   /splates click      clicks go through the plates but the one under the mouse (default), or every plate takes them
--   /splates overlap    plates stay right over their enemies (default), or move apart in a crowd
--   /splates count      the plates on screen now, by kind (a check)
--   /splates diagnose   Reborn lair, anchor and visible-plate snapshot
--   /splates scale N    plate size, 0.5 to 2 (default 1)
--
-- A key of one's own turns all the plates on and off as /splates none does
-- (Key Bindings, Survivor Plates; or Survivor UI's options, Nameplates).

-- With SurvivorUI Classic chosen (its choice panel), the plates stand aside
-- with Survivor UI: the file ends here. SurvivorUI Classic loads first (the
-- .toc's OptionalDeps), so its choice is known; without it nothing changes.
SurvivorPlates_Standby = SurvivorUIClassicDB and SurvivorUIClassicDB.use == "classic" or nil
if SurvivorPlates_Standby then return end

-- Identify Reborn consistently with SurvivorUI's Options.lua.
-- Keep Original on its existing nameplate discovery and classification paths.
-- SurvivorPlates has its own model, thus its own .toc file
-- keep this function local
local function IsReborn()
	return type(AZS) == "table" and type(AZS.On) == "function"
end

local FLAT = "Interface\\ChatFrame\\ChatFrameBackground"
local ART = "Interface\\AddOns\\SurvivorPlates\\Art\\"
-- Our rounded bar (bot\ferramentas\make_plate_round.py --plates), drawn in
-- three pieces: the left end, the middle, the right end.
local ROUND = ART.."PlateRound"
local END = 0.25                 -- each round end's share of the art across
-- Survivor UI's face when it is installed: a player's own Expressway, else its
-- Barlow Condensed, else Friz Quadrata. This addon loads first, so it tries
-- them itself, each on a probe, since a face that does not load leaves none.
-- Survivor UI's global font, once it is there, takes the place of all three.
local FONT = "Fonts\\FRIZQT__.TTF"
local FONT_BUMP = 0              -- Barlow Condensed reads small: one point up
local FACES = {
	{ path = "Interface\\AddOns\\SurvivorUI\\Fonts\\Expressway.ttf", mark = "expressway" },
	{ path = "Interface\\AddOns\\SurvivorUI\\Media\\BarlowCondensed-Medium.ttf", mark = "barlow", bump = 1 },
}
for index = 1, table.getn(FACES) do
	local face = FACES[index]
	local probe = UIParent:CreateFontString(nil, "OVERLAY")
	probe:SetFont(face.path, 12)
	local got = probe:GetFont()
	if got and string.find(string.lower(got), face.mark, 1, true) then
		FONT = face.path
		FONT_BUMP = face.bump or 0
		break
	end
end
local BORDER_TEXTURE = "Interface\\Tooltips\\Nameplate-Border"

-- Each kind's plate, SurvivorUI Classic's: the enemies' names a fifth smaller
-- and their bars a tenth than its first ones (Lucas, 2026-11-02). A skull over
-- the name, three of them, each meaner: our plain bone one over an elite's,
-- the horned one Survivor UI's minimap pins put on the lairs over a
-- guardian's (Art\MinimapSkull, a copy of its Art\PinLair: the plates run
-- without Survivor UI too; v3.0.56, Lucas), our infernal one over a boss's.
-- Each kind's plate raised over the rest by `rise` frame levels (Lucas: the
-- bosses in front, then the guardians, then the elites).
local KINDS = {
	normal   = { width = 81,  height = 8,  name = 8,  share = 7, color = { 0.77, 0.12, 0.12 } },
	elite    = { width = 95,  height = 9,  name = 9,  share = 7, color = { 0.35, 1.00, 0.20 },
		skull = "EliteSkull", skullSize = 14, rise = 10 },
	goblin   = { width = 95,  height = 9,  name = 9,  share = 7, color = { 0.38, 1.00, 0.58 } },
	guardian = { width = 106, height = 10, name = 9,  share = 8, color = { 0.00, 0.44, 0.87 },
		skull = "MinimapSkull", skullSize = 19, rise = 20 },
	rift     = { width = 119, height = 11, name = 10, share = 8, color = { 0.72, 0.32, 1.00 },
		skull = "BossSkull", skullSize = 22, rise = 30 },
	boss     = { width = 119, height = 11, name = 10, share = 8, color = { 1.00, 0.55, 0.15 },
		skull = "BossSkull", skullSize = 22, rise = 30 },
	final    = { width = 128, height = 11, name = 10, share = 8, color = { 0.95, 0.25, 0.55 },
		skull = "BossSkull", skullSize = 22, rise = 30 },
	-- The friends' bars 30% thinner and their names a fifth smaller, in a
	-- gold rim (Lucas, 2026-11-02): the party in the class's color (this one
	-- only with the class unknown), the pets, summons and totems in mint,
	-- apart from the elites' green.
	party    = { width = 81,  height = 5.5, name = 6.4, share = 5, rim = true, color = { 0.45, 0.78, 1.00 } },
	pet      = { width = 81,  height = 5.5, name = 6.4, share = 5, rim = true, color = { 0.30, 0.88, 0.62 } },
	totem    = { width = 81,  height = 5.5, name = 6.4, share = 5, rim = true, color = { 0.30, 0.88, 0.62 } },
}
-- SurvivorPlates uses the same enemy colors as SurvivorUI's Boss Bars in both editions.
if IsReborn() then
	KINDS.elite.color = { 0.35, 1.00, 0.20 }
	KINDS.guardian.color = { 0.00, 0.44, 0.87 }
	KINDS.rift.color = { 0.72, 0.32, 1.00 }
	KINDS.boss.color = { 1.00, 0.55, 0.15 }
	KINDS.final.color = { 0.95, 0.25, 0.55 }
end
local FRIEND_KINDS = { pet = true, totem = true, party = true }
local FADE = 0.75                -- the rank and file's colors, behind the rest
-- Each enemy kind's switch (the final boss's is the bosses'), and its mark's
-- in Survivor UI's Raid marks.
local SWITCH = { normal = "normal", elite = "elite", goblin = "goblin", guardian = "guardian", rift = "rift", boss = "boss", final = "boss" }
local MARKED = { elite = "elite", guardian = "guardian", rift = "rift", boss = "boss", final = "boss" }
-- World anchors and AZS_UnitKind supply exact Reborn kinds; live API data
-- supplies Original special-enemy kinds and Reborn boss/guardian fallbacks.
local KIND_OF = { elite = "elite", guardian = "guardian", rift = "rift", riftBoss = "rift",
	boss = "boss", finalBoss = "final", final = "final", normal = "normal" }
local QUERY = { kinds = { "elite", "guardian", "riftBoss", "boss", "finalBoss" }, states = { "alive" } }
local READ_EVERY = 0.25          -- the anchors' catalog
local CLAIM_EVERY = 0.1          -- their spots on the screen
local CLAIM_LASTS = 0.6          -- a plate's claim, unclaimed since
local NEAR = 24                  -- the farthest a plate sits from its unit's overhead spot
local HOVER_RISE = 40            -- the plate under the mouse, over the others
local TALL_MODEL_HEIGHT = 40      -- Reborn world units; only unusually tall bosses qualify
local TALL_MODEL_TOP_MARGIN = 8  -- keep the native plate's top inside the screen

-- Project a tall boss's actual top first. If it is behind the camera, step
-- down through safe heights until the highest projectable fallback is found.
-- AZS_ProjectWorldPoint returns no coordinates at all for behind-camera points;
-- the screen-edge clamp cannot recover those, so this fallback happens before it.
local TALL_MODEL_FALLBACK_HEIGHTS = { 40, 32, 24, 16, 8, 0 }

local function ProjectTallBossPosition(body, anchor)
	if not body or not body.worldX or not body.worldY or not body.worldZ
			or not anchor or not anchor.modelHeight
			or type(AZS_ProjectWorldPoint) ~= "function" then
		return nil
	end
	local height = tonumber(anchor.modelHeight)
	if not height then return nil end
	local ratio = UIParent:GetEffectiveScale() / WorldFrame:GetEffectiveScale()
	local function ProjectAt(offset)
		local ok, x, y = pcall(AZS_ProjectWorldPoint,
			body.worldX, body.worldY, body.worldZ + offset)
		if ok and x and y then
			return x * ratio, y * ratio, offset
		end
	end
	-- Keep the overlay horizontally attached to the unit's body anchor.
	-- Projecting a high point can shift X substantially under perspective;
	-- use the elevated point only for vertical placement.
	local bodyX = ProjectAt(0)
	local x, y, usedHeight = ProjectAt(height)
	if x then
		return bodyX or x, y, usedHeight, false
	end
	for index = 1, table.getn(TALL_MODEL_FALLBACK_HEIGHTS) do
		local fallback = math.min(height, TALL_MODEL_FALLBACK_HEIGHTS[index])
		if fallback < height then
			x, y, usedHeight = ProjectAt(fallback)
			if x then
				return bodyX or x, y, usedHeight, true
			end
		end
	end
	return nil
end

-- The line round the bar: black, your target's gold, the one the boss bar
-- lines white. A friend's a rim of gold in its place (PlateGold), to tell
-- them from the enemies: the rim RIM of its art's height on each side, the
-- bar in its hollow.
local EDGES = { none = { 0, 0, 0 }, target = { 1, 0.82, 0 }, lit = { 1, 1, 1 } }
local RIM = 5 / 32

local function ClassColor(class)
	if SurvivorUI_ClassColor then
		local r, g, b = SurvivorUI_ClassColor(class)
		return r and { r, g, b } or nil
	end
	if class == "SHAMAN" then
		return { 0.00, 0.44, 0.87 }
	end
	local color = class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
	return color and { color.r, color.g, color.b } or nil
end

-- A party member's class by its name. Original and ordinary parties use
-- party1 to party4; Reborn Warbands expose members through raid1 to raid10.
local function PartyClass(name)
	if not name then
		return nil
	end
	for index = 1, 4 do
		local unit = "party"..index
		if UnitExists(unit) and UnitName(unit) == name then
			local _, class = UnitClass(unit)
			return class or "?"
		end
	end
	if IsReborn() then
		for index = 1, 10 do
			local unit = "raid"..index
			if UnitExists(unit) and UnitName(unit) == name then
				local _, class = UnitClass(unit)
				return class or "?"
			end
		end
	end
end

-- Live enemy kinds, rebuilt from the game's current data instead of lists of
-- creature names. Original exposes every special enemy in AZS_UNITS; Reborn
-- supplies bosses and guardians through their dedicated getters, while its
-- world anchors identify visible elites, guardians and bosses exactly.
local liveKind = {}
local liveGuardiansById, liveGuardiansByName = {}, {}
local liveLairsById = {}
local liveBossesById, liveBossesByName = {}, {}
local liveRiftBossesById, liveRiftBossesByName = {}, {}
local liveRefreshAt = -1
local kindsVersion = 0

local function Field(entry, name, index)
	if entry[name] ~= nil then
		return entry[name]
	end
	return entry[index]
end

-- Add a name only when the live data agrees on its kind. A name shared by
-- different kinds stays ambiguous; never let insertion order choose its kind.
local function AddLiveKind(list, name, kind)
	if not name or not kind then
		return
	end
	if list[name] and list[name] ~= kind then
		list[name] = "mixed"
	else
		list[name] = kind
	end
end

local function SameKinds(left, right)
	for name, kind in pairs(left) do
		if right[name] ~= kind then
			return false
		end
	end
	for name, kind in pairs(right) do
		if left[name] ~= kind then
			return false
		end
	end
	return true
end

local function RefreshLiveKinds()
	-- Refresh four times a second, in step with the world-anchor catalog. This
	-- also avoids depending on a particular *_UPDATED global being present.
	local now = GetTime()
	if now - liveRefreshAt < READ_EVERY then
		return
	end
	liveRefreshAt = now
	local found = {}
	local guardiansById, guardiansByName = {}, {}
	local lairsById = {}
	local bossesById, bossesByName = {}, {}
	local riftBossesById, riftBossesByName = {}, {}
	local reborn = IsReborn()

	if reborn then
		-- Reborn's AZS_UNITS records expose Rift Bosses directly by kind.
		-- Keep this limited to rift: the dedicated getters remain the
		-- authoritative Elite, Guardian and Boss sources.
		if type(AZS_UNITS) == "table" then
			for index = 1, table.getn(AZS_UNITS) do
				local unit = AZS_UNITS[index]
				local name = Field(unit, "name", 3)
				local kind = Field(unit, "kind", 1)
				if kind == "rift" then
					AddLiveKind(found, name, "rift")
					local id = Field(unit, "id", 2)
					if id ~= nil then
						riftBossesById[tostring(id)] = unit
					end
					if name then
						local matches = riftBossesByName[name]
						if not matches then
							riftBossesByName[name] = { unit }
							else
							table.insert(matches, unit)
						end
					end
				end
			end
		end
		-- Follow the game's Goblins.lua: the open vault's entry identifies
		-- living units in AZS_WorldUnits(0). Their native nameplate names are
		-- classified directly; no extra anchor/GUID projection path is needed.
		if type(AZS_VAULT) == "table" and AZS_VAULT.st == "open"
				and type(AZS_WorldUnits) == "function" then
			local entry = tonumber(AZS_VAULT.e)
			if entry then
				local ok, units = pcall(AZS_WorldUnits, 0)
				if ok and type(units) == "table" then
					for index = 1, table.getn(units) do
						local unit = units[index]
						if type(unit) == "table" and tonumber(unit.entry) == entry and unit.alive then
							AddLiveKind(found, unit.name or "Treasure Goblin", "goblin")
						end
					end
				end
			end
		end
		if AZS_GetBosses then
			local ok, bosses = pcall(AZS_GetBosses)
			if ok and type(bosses) == "table" then
				for index = 1, table.getn(bosses) do
					local boss = bosses[index]
					if type(boss) == "table" then
						local kind = (boss.final == true or boss.final == 1) and "final" or "boss"
						AddLiveKind(found, boss.name, kind)
						if boss.id ~= nil then
							bossesById[tostring(boss.id)] = boss
						end
						if boss.name then
							local matches = bossesByName[boss.name]
							if not matches then
								bossesByName[boss.name] = { boss }
							else
								table.insert(matches, boss)
							end
						end
					end
				end
			end
		end
		-- A Guardian is authoritative only when its unit ID is present in
		-- the active lair catalog. Names and health never promote an unrelated
		-- Elite to Guardian status.
		local lairs
		if AZS_GetLairs then
			local ok, result = pcall(AZS_GetLairs)
			if ok and type(result) == "table" then lairs = result end
		end
		if not lairs and type(AZS_LAIRS) == "table" then lairs = AZS_LAIRS end
		if type(lairs) == "table" then
			for index = 1, table.getn(lairs) do
				local lair = lairs[index]
				local id = Field(lair, "id", 4)
				if id ~= nil then lairsById[tostring(id)] = lair end
			end
		end
		if AZS_GetGuardians then
			local ok, guardians = pcall(AZS_GetGuardians)
			if ok and type(guardians) == "table" then
				for index = 1, table.getn(guardians) do
					local guardian = guardians[index]
					if type(guardian) == "table" and guardian.id ~= nil
							and lairsById[tostring(guardian.id)] then
						-- Keep only lair-confirmed records in the Guardian lookup.
						guardiansById[tostring(guardian.id)] = guardian
						if guardian.name then
							local matches = guardiansByName[guardian.name]
							if not matches then
								guardiansByName[guardian.name] = { guardian }
							else
								table.insert(matches, guardian)
							end
						end
					end
				end
			end
		end
		liveGuardiansById, liveGuardiansByName = guardiansById, guardiansByName
		liveLairsById = lairsById
		liveBossesById, liveBossesByName = bossesById, bossesByName
		liveRiftBossesById, liveRiftBossesByName = riftBossesById, riftBossesByName
	else
		-- Original's AZS_UNITS is the complete live special-enemy list:
		-- { kind, id, name, hp, hpm, state }. No zone/name catalog is needed.
		if type(AZS_UNITS) == "table" then
			for index = 1, table.getn(AZS_UNITS) do
				local unit = AZS_UNITS[index]
				local name = Field(unit, "name", 3)
				local kind = KIND_OF[Field(unit, "kind", 1) or ""]
				if kind == "elite" or kind == "guardian" or kind == "boss" or kind == "final" then
					AddLiveKind(found, name, kind)
				end
			end
		end
	end

	if not SameKinds(liveKind, found) then
		liveKind = found
		kindsVersion = kindsVersion + 1
	end
end

-- An enemy's fallback kind by its name. Do not infer a guardian from health:
-- Reborn guardians are the same creature type as their ordinary elites, so
-- their maximum health can be identical. A world anchor supplies the exact
-- kind for every visible enemy; AZS_UnitKind supplies it for the target.
local function Classify(name)
	if not name then
		return "normal"
	end
	return (liveKind[name] ~= "mixed" and liveKind[name]) or "normal"
end

local function Settings()
	SurvivorPlatesDB = SurvivorPlatesDB or {}
	local db = SurvivorPlatesDB
	-- The defaults: a plate on every enemy, a name only on elites, guardians and
	-- bosses. Settings saved under the earlier defaults start over once.
	if (db.defaults or 0) < 2 then
		db.important = false
		db.names = false
	end
	-- From v2.8 no plates by default: Survivor UI's boss bars show the bosses,
	-- guardians and elites. Once for everyone; whoever wants plates turns them on.
	if (db.defaults or 0) < 3 then
		db.defaults = 3
		db.hidden = true
	end
	-- Each kind on its own (v3.0.18), from what was chosen before: "only the
	-- dangerous ones" leaves the rank and file out, and the pets' plates are
	-- as /splates friends had them.
	if not db.show then
		db.show = { normal = not db.important, elite = true, guardian = true, boss = true,
			pet = db.friends == true, totem = false }
		db.friendsChosen = db.friends ~= nil
	end
	-- The companions had plates of their own for a day: the game gives them none.
	db.show.companion = nil
	-- From v3.0.53 the new plates, on once for everyone with SurvivorUI
	-- Classic's defaults (Lucas, 2026-11-02): the rank and file off; elites,
	-- guardians, bosses and every friend on; a name on every plate; a target
	-- of a kind left out without one.
	if db.defaults < 4 then
		db.defaults = 4
		db.hidden = nil
		db.show.normal = false
		db.show.elite, db.show.guardian, db.show.boss = true, true, true
		db.show.pet, db.show.totem, db.show.party = true, true, true
		db.friendsChosen = true
		db.names = true
		db.targetPlate = false
	end
	-- Reborn Rift Bosses and Treasure Goblins: on by default, without
	-- overwriting the player's choice.
	if IsReborn() then
		if db.show.rift == nil then db.show.rift = true end
		if db.show.goblin == nil then db.show.goblin = true end
	end
	db.scale = db.scale or 1
	-- From v3.0.36 clicks go through the plates, as asked on Discord.
	if db.clickThrough == nil then
		db.clickThrough = true
	end
	return db
end

local overlays = {}
local visible, shownCount = {}, 0 -- the plates on the screen, this frame
local anchors, named = {}, {}    -- the anchors alive; their kinds by name
local lit, litId, litOverlay     -- the enemy to line: its name, its unit's id, its plate
local hovered                    -- the plate under the mouse
local targetName, targetKind

-- Other addons find the plates here: the art a plate is recognized by is
-- blanked once it is skinned. Each entry has .plate and .stock.name.
SurvivorPlatesRegistry = overlays

-- A name's kind in a list, "mixed" for a name two kinds share.
local function Mark(list, name, kind)
	if list[name] and list[name] ~= kind then
		list[name] = "mixed"
	else
		list[name] = kind
	end
end

local function ReadAnchors()
	local previous = {}
	for index = 1, table.getn(anchors) do
		previous[anchors[index].id] = anchors[index]
	end
	local found, kinds, cursor = {}, {}, nil
	for page = 1, 4 do
		local ok, result = pcall(AZS_GetWorldAnchors, QUERY, cursor, 256)
		if not ok or not result or not result.entries then
			return
		end
		for index = 1, table.getn(result.entries) do
			local entry = result.entries[index]
			local kind = KIND_OF[entry.kind or ""]
			local unit = entry.unitId and tostring(entry.unitId)
			-- AZS_GetGuardians uses the same AZS_LAIRS unit ID that the
			-- world-anchor API exposes as unitId (the GUID's low 24 bits).
			-- Let that independent live list confirm a guardian even when its
			-- displayed name is also used by an ordinary elite.
			local guardian = unit and liveGuardiansById[unit]
			if guardian and liveLairsById[unit] then
				kind = "guardian"
			elseif kind == "guardian" then
				-- A Guardian-looking anchor without a matching lair is not a
				-- Guardian. Treat it as an Elite until the lair relationship exists.
				kind = "elite"
			end
			if kind and entry.name and entry.anchorId then
				local anchor = { id = entry.anchorId, kind = kind, name = entry.name, unit = unit,
					guardianConfirmed = guardian ~= nil }
				local old = previous[entry.anchorId]
				if old then
					-- Keep the last valid boss projection while the next camera-frame
					-- projection is pending; otherwise the 4 Hz catalog refresh
					-- briefly blanks the direct overlay and makes it flicker.
					anchor.modelHeight, anchor.tallX, anchor.tallY =
						old.modelHeight, old.tallX, old.tallY
				end
				table.insert(found, anchor)
				Mark(kinds, entry.name, kind)
			end
		end
		if not result.hasMore or not result.nextCursor then
			break
		end
		cursor = result.nextCursor
	end
	anchors, named = found, kinds
end

-- Same-name guardians and elites cannot be separated by their health or
-- creature template. Match by name, then let the anchor's own kind label the
-- plate selected by its projected position. Elite unit IDs remain optional.
local function CanMatchAnchor(overlay, anchor)
	return overlay.lastName == anchor.name
end

-- Match each on-screen world anchor to one plate of its name and kind. Reuse a recent
-- anchor-ID match first, then a unit-ID match, before resolving the remaining
-- same-name plates by their globally nearest screen-position pairs.
local function Claim()
	local count = table.getn(anchors)
	if count == 0 or count > 256 then
		return
	end
	-- A Reborn Guardian's native plate height varies by creature model.
	-- Project a small range above its body, then let the nearest same-name
	-- native plate select the matching height. Other anchors keep their usual
	-- overhead projection; Original is unchanged.
	local requests, requestMap = {}, {}
	local guardianOffsets = { 10, 12, 14, 16, 18 }
	for index = 1, count do
		local anchor = anchors[index]
		if IsReborn() and anchor.guardianConfirmed then
			for offsetIndex = 1, table.getn(guardianOffsets) do
				table.insert(requests, { anchorId = anchor.id, attachment = "position",
					offset = { x = 0, y = 0, z = guardianOffsets[offsetIndex] } })
				table.insert(requestMap, { anchor = index, guardian = true })
			end
		elseif IsReborn() and (anchor.kind == "boss" or anchor.kind == "final") then
			-- Measure boss model height from its world-space overhead and body points.
			for _, attachment in ipairs({ "overhead", "position" }) do
				table.insert(requests, { anchorId = anchor.id, attachment = attachment,
					offset = { x = 0, y = 0, z = 0 } })
				table.insert(requestMap, { anchor = index, attachment = attachment })
			end
		else
			table.insert(requests, { anchorId = anchor.id, attachment = "overhead",
				offset = { x = 0, y = 0, z = 0 } })
			table.insert(requestMap, { anchor = index, attachment = "overhead" })
		end
	end
	local projected = {}
	for first = 1, table.getn(requests), 256 do
		local batch = {}
		local last = math.min(first + 255, table.getn(requests))
		for requestIndex = first, last do table.insert(batch, requests[requestIndex]) end
		local ok, result = pcall(AZS_ProjectWorldAnchors, batch)
		if ok and result and result.entries then
			for offset = 1, table.getn(result.entries) do
				local map = requestMap[first + offset - 1]
				local index, spot = map.anchor, result.entries[offset]
				projected[index] = projected[index] or {}
				if map.guardian then
					table.insert(projected[index], spot)
				else
					projected[index][map.attachment or "overhead"] = spot
				end
			end
		end
	end
	local world, now = WorldFrame:GetEffectiveScale(), GetTime()
	local reborn = IsReborn()
	local worldHeight = reborn and WorldFrame:GetHeight() or nil
	local spotOptions = {}
	for index = 1, count do
		local anchor = anchors[index]
		local samples = projected[index] or {}
		spotOptions[index] = {}
		if reborn and anchor.guardianConfirmed then
			for sampleIndex = 1, table.getn(samples) do
				local spot = samples[sampleIndex]
				if spot and spot.state == "onScreen" and spot.x and spot.y then
					table.insert(spotOptions[index], { x = spot.x, y = spot.y })
				end
			end
		else
			local spot = samples.overhead or samples[1]
			if anchor.kind == "boss" or anchor.kind == "final" then
				local body = samples.position
				local topZ = spot and tonumber(spot.worldZ)
				local bodyZ = body and tonumber(body.worldZ)
				anchor.modelHeight = topZ and bodyZ and math.abs(topZ - bodyZ) or nil
				anchor.tallX, anchor.tallY = nil, nil
				-- Prefer the actual model top; if it is behind the camera,
				-- use the highest lower height the projection API can resolve.
				if anchor.modelHeight and anchor.modelHeight >= TALL_MODEL_HEIGHT
						and body and body.worldX and body.worldY and bodyZ then
					local x, y, usedHeight, fallback = ProjectTallBossPosition(body, anchor)
					if x and y then
						anchor.tallX, anchor.tallY = x, y
						anchor.tallProjectionHeight, anchor.tallProjectionFallback = usedHeight, fallback
					end
				end
			end
			if spot and spot.state == "onScreen" and spot.x and spot.y then
				local y = worldHeight and (worldHeight - spot.y) or spot.y
				table.insert(spotOptions[index], { x = spot.x, y = y })
			end
		end
	end
	local taken, matched = {}, {}
	local anchorById = {}
	for index = 1, count do
		anchorById[anchors[index].id] = anchors[index]
	end
	local function NearestSpot(index, overlay)
		local x, y = overlay.plate:GetCenter()
		if not x or not y then return nil end
		local scale = overlay.plate:GetEffectiveScale() / world
		local bestSpot, bestDistance
		local options = spotOptions[index]
		for optionIndex = 1, table.getn(options) do
			local spot = options[optionIndex]
			local dx, dy = x * scale - spot.x, y * scale - spot.y
			local distance = dx * dx + dy * dy
			if not bestDistance or distance < bestDistance then
				bestSpot, bestDistance = spot, distance
			end
		end
		return bestSpot, bestDistance
	end

	-- Preserve recent assignments by stable anchor ID before considering proximity.
	-- The anchor's kind is kept with the assignment, even when names are shared.
	for index = 1, count do
		local anchor = anchors[index]
		if table.getn(spotOptions[index]) > 0 then
			for each = 1, shownCount do
				local overlay = visible[each]
				if not taken[overlay] and CanMatchAnchor(overlay, anchor)
						and overlay.lastAnchorId == anchor.id
						and (not anchor.unit or overlay.lastAnchorUnit == anchor.unit) then
					local spot, distance = NearestSpot(index, overlay)
					if spot and distance <= NEAR * NEAR then
							taken[overlay], matched[index] = true, true
							overlay.claim, overlay.claimName, overlay.claimAt, overlay.unit = anchor.kind, anchor.name, now, anchor.unit
							overlay.lastAnchorKind = anchor.kind
							overlay.lastAnchorId, overlay.lastAnchorUnit = anchor.id, anchor.unit
							overlay.anchorConfirmedThisVisit = true
							overlay.claimAnchorId = anchor.id
							overlay.tallModel = reborn and anchor.modelHeight and anchor.modelHeight >= TALL_MODEL_HEIGHT or nil
							break
						end
					end
				end
			end
		end

	-- If an anchor ID changes but its unit ID remains stable, retain that match.
	-- Elite unit IDs may be absent, so this is only an additional fallback.
	for index = 1, count do
		local anchor = anchors[index]
		if table.getn(spotOptions[index]) > 0 and not matched[index] and anchor.unit then
			for each = 1, shownCount do
				local overlay = visible[each]
				if not taken[overlay] and CanMatchAnchor(overlay, anchor)
						and overlay.lastAnchorUnit == anchor.unit then
					local spot, distance = NearestSpot(index, overlay)
					if spot and distance <= NEAR * NEAR then
							taken[overlay], matched[index] = true, true
							overlay.claim, overlay.claimName, overlay.claimAt, overlay.unit = anchor.kind, anchor.name, now, anchor.unit
							overlay.lastAnchorKind = anchor.kind
							overlay.lastAnchorId, overlay.lastAnchorUnit = anchor.id, anchor.unit
							overlay.anchorConfirmedThisVisit = true
							overlay.claimAnchorId = anchor.id
							overlay.tallModel = reborn and anchor.modelHeight and anchor.modelHeight >= TALL_MODEL_HEIGHT or nil
							break
						end
					end
				end
			end
		end

	-- Resolve new or unmatched anchors by taking the closest eligible pair
	-- globally, rather than letting anchor-list order decide who gets a plate.
	-- Same-name anchors share the available plates by their nearest projected positions.
	local candidates = {}
	for index = 1, count do
		local anchor, options = anchors[index], spotOptions[index]
		if table.getn(options) > 0 and not matched[index] then
			for optionIndex = 1, table.getn(options) do
				local spot = options[optionIndex]
				for each = 1, shownCount do
					local overlay = visible[each]
					-- Once a native plate has been tied to an anchor, do not let a
					-- nearby same-name anchor steal it while the original unit is
					-- still alive. Brief projection/stacking shifts can put the plate
					-- outside NEAR for a pass; that is not proof its occupant changed.
					local retained = overlay.lastAnchorId and overlay.lastName == anchor.name
						and anchorById[overlay.lastAnchorId]
					local sameUnit = anchor.unit and overlay.lastAnchorUnit == anchor.unit
					if not taken[overlay] and CanMatchAnchor(overlay, anchor)
							and (not retained or anchor.id == overlay.lastAnchorId or sameUnit) then
						local x, y = overlay.plate:GetCenter()
						if x and y then
							local scale = overlay.plate:GetEffectiveScale() / world
							local dx, dy = x * scale - spot.x, y * scale - spot.y
							local distance = dx * dx + dy * dy
							if distance <= NEAR * NEAR then
								table.insert(candidates, { distance = distance, anchor = index,
									plate = overlay, plateIndex = each })
							end
						end
					end
				end
			end
		end
	end
	table.sort(candidates, function(left, right)
		if left.distance == right.distance then
			if left.anchor == right.anchor then
				return left.plateIndex < right.plateIndex
			end
			return left.anchor < right.anchor
		end
		return left.distance < right.distance
	end)
	for index = 1, table.getn(candidates) do
		local candidate = candidates[index]
		local anchor, overlay = anchors[candidate.anchor], candidate.plate
		if not matched[candidate.anchor] and not taken[overlay] then
			local clearWinner = true
			-- When a Guardian and Elite share a name, only accept a new
			-- positional claim if it beats the competing anchor for this
			-- native plate by a meaningful distance margin. Otherwise wait
			-- for a later projection/update instead of guessing.
			if anchor.kind == "guardian" or anchor.kind == "elite" then
				for otherIndex = 1, table.getn(candidates) do
					local other = candidates[otherIndex]
					if other.anchor ~= candidate.anchor and other.plate == overlay
							and not matched[other.anchor] then
						local otherAnchor = anchors[other.anchor]
						if otherAnchor.name == anchor.name
								and ((anchor.kind == "guardian" and otherAnchor.kind == "elite")
								or (anchor.kind == "elite" and otherAnchor.kind == "guardian"))
							and math.sqrt(other.distance) - math.sqrt(candidate.distance) < 8 then
							clearWinner = false
							break
						end
					end
				end
			end
			if clearWinner then
				taken[overlay], matched[candidate.anchor] = true, true
				overlay.claim, overlay.claimName, overlay.claimAt, overlay.unit = anchor.kind, anchor.name, now, anchor.unit
				overlay.lastAnchorKind = anchor.kind
				overlay.lastAnchorId, overlay.lastAnchorUnit = anchor.id, anchor.unit
				overlay.anchorConfirmedThisVisit = true
				overlay.claimAnchorId = anchor.id
				overlay.tallModel = reborn and anchor.modelHeight and anchor.modelHeight >= TALL_MODEL_HEIGHT or nil
			end
		end
	end

	-- Secondary plate association: maximum health may associate a plate
	-- with an already lair-confirmed Guardian, but can never classify one.
	-- Native nameplate max health can differ from the API by a few points
	-- because the client stores large health values at limited precision.
	-- A same-name Elite is not itself a reason to reject this association:
	-- the health match must uniquely identify one visible plate. If two or
	-- more plates fit the tolerance, leave the Guardian unclaimed.
	if reborn then
		for index = 1, count do
			local anchor = anchors[index]
			if anchor.guardianConfirmed and not matched[index]
					and table.getn(spotOptions[index]) > 0 then
				local guardian = anchor.unit and liveGuardiansById[tostring(anchor.unit)]
				local hpm = guardian and tonumber(guardian.hpm)
				if hpm and hpm > 0 then
					-- Require a 99.99% max-health match when associating a visible plate.
					local tolerance = hpm * 0.0001
					local candidate, matches = nil, 0
					for each = 1, shownCount do
						local overlay = visible[each]
						if not taken[overlay] and overlay.lastName == anchor.name
								and not overlay.lastFriend then
							local _, high = overlay.stock.health:GetMinMaxValues()
							high = tonumber(high)
							if high and math.abs(high - hpm) <= tolerance then
								candidate, matches = overlay, matches + 1
							end
						end
					end
					if matches == 1 and candidate then
						taken[candidate], matched[index] = true, true
						candidate.claim, candidate.claimName, candidate.claimAt, candidate.unit =
							anchor.kind, anchor.name, now, anchor.unit
						candidate.lastAnchorKind = anchor.kind
						candidate.lastAnchorId, candidate.lastAnchorUnit = anchor.id, anchor.unit
						candidate.anchorConfirmedThisVisit = true
						candidate.claimAnchorId = anchor.id
					end
				end
			end
		end
	end

	-- Tall-boss detection must not depend on an on-screen projection match:
	-- the model's overhead point may be offscreen at the camera angle being fixed.
	-- Use the name only when exactly one live tall-boss anchor and one visible
	-- native plate share it, so a same-name enemy can never be guessed.
	if reborn then
		for index = 1, count do
			local anchor = anchors[index]
			if (anchor.kind == "boss" or anchor.kind == "final")
					and anchor.modelHeight and anchor.modelHeight >= TALL_MODEL_HEIGHT then
				local duplicateAnchor = false
				for other = 1, count do
					if other ~= index and anchors[other].name == anchor.name then
						duplicateAnchor = true
						break
					end
				end
				local candidate, plateMatches = nil, 0
				for each = 1, shownCount do
					local overlay = visible[each]
					if not overlay.lastFriend and overlay.lastName == anchor.name then
						candidate = overlay
						plateMatches = plateMatches + 1
					end
				end
				if not duplicateAnchor and plateMatches == 1 and candidate then
					local overlay = candidate
					taken[overlay], matched[index] = true, true
					overlay.claim, overlay.claimName, overlay.claimAt, overlay.unit = anchor.kind, anchor.name, now, anchor.unit
					overlay.lastAnchorKind = anchor.kind
					overlay.lastAnchorId, overlay.lastAnchorUnit = anchor.id, anchor.unit
					overlay.anchorConfirmedThisVisit = true
					overlay.claimAnchorId = anchor.id
					overlay.tallModel = true
				end
			end
		end
	end
end

-- Whether a unit's plate is on the screen with its bar drawn, by its unit's
-- id (an anchor's unitId, as a string): Survivor UI's World markers leave
-- that enemy to the plate.
function SurvivorPlates_PlateShows(unit)
	local now = GetTime()
	for index = 1, shownCount do
		local overlay = visible[index]
		if overlay.unit == unit and overlay.shown and overlay.claimName == overlay.lastName
				and now - overlay.claimAt < CLAIM_LASTS then
			return true
		end
	end
	return false
end

-- World markers leave the goblin name to Survivor Plates only while its
-- custom Reborn goblin plates are enabled. Other marker elements remain.
function SurvivorPlates_GoblinPlatesOn()
	local settings = Settings()
	return IsReborn() and not settings.hidden and settings.show and settings.show.goblin == true
end

-- The enemy Survivor UI's boss bar under the mouse is, by its name and its
-- unit's id; nil for none.
function SurvivorPlates_Light(name, id)
	lit = name
	litId = name and id and tostring(id) or nil
end

-- Three pieces of the rounded art: the left end, the middle, the right end.
local function Strip(parent, layer, art)
	local strip = {}
	for index = 1, 3 do
		strip[index] = parent:CreateTexture(nil, layer)
		strip[index]:SetTexture(art or ROUND)
	end
	strip[2]:SetTexCoord(END, 1 - END, 0, 1)
	return strip
end

local function Tint(strip, r, g, b, a)
	for index = 1, 3 do
		strip[index]:SetVertexColor(r, g, b, a)
	end
end

-- Every piece's color at the plate's own alpha: the rank and file a little
-- faded behind the rest, your target never. The client dims every plate but
-- the target's with the plate's alpha, and in this game a frame's alpha takes
-- the place of its children's, not multiplied: so the fading is in the colors.
local function Paint(overlay)
	local a, edge = overlay.fade, EDGES[overlay.edge]
	local color = overlay.color or overlay.style.color
	Tint(overlay.line, edge[1], edge[2], edge[3], a)
	-- The rim a little dull, bright on your target.
	local shine = overlay.edge == "target" and 1 or 0.85
	Tint(overlay.gold, shine, shine, shine, a)
	Tint(overlay.back, 0.06, 0.06, 0.06, a)
	Tint(overlay.fill, color[1], color[2], color[3], a)
	overlay.name:SetTextColor(1, 1, 1, a)
	overlay.share:SetTextColor(1, 1, 1, a)
	overlay.skull:SetVertexColor(1, 1, 1, a)
	overlay.painted = true
end

local function Piece(piece, holder, left, width, height, from, to)
	if width < 0.5 then
		piece:Hide()
		return
	end
	piece:ClearAllPoints()
	piece:SetPoint("LEFT", holder, "LEFT", left, 0)
	piece:SetWidth(width)
	piece:SetHeight(height)
	if from then
		piece:SetTexCoord(from, to, 0, 1)
	end
	piece:Show()
end

-- A strip `width` across and `height` tall, `left` from its holder's left
-- edge, drawn `filled` across from its left: the ends as the art has them, a
-- fill short of the right end cut square.
local function Lay(strip, holder, left, width, height, filled)
	local cap = math.min(height, width) / 2
	local first = math.min(filled, cap)
	local middle = math.min(math.max(filled - cap, 0), width - 2 * cap)
	local last = math.max(filled - (width - cap), 0)
	Piece(strip[1], holder, left, first, height, 0, END * first / cap)
	Piece(strip[2], holder, left + cap, middle, height)
	Piece(strip[3], holder, left + width - cap, last, height, 1 - END, 1 - END + END * last / cap)
end

-- Debuffs on the target's plate, with their stacks. The 1.12 client only tells
-- an addon about the debuffs of a unit it can name, and of all the plates on
-- screen only the target's can be told apart (it alone keeps full alpha).
-- On an elite, a guardian or a boss they sit inside its bar instead, small,
-- left to right, clear of the health's share (Lucas, 2026-11-03): a
-- guardian's and a boss's from the game by its unit's id (AZS_GetDebuffs, as
-- Survivor UI's boss bars read them), whether it is your target or not; an
-- elite's while it is your target or under the mouse.
local PLATE_DEBUFFS = 8
local DEBUFF_SIZE = 15
local INSIDE_KINDS = { elite = true, goblin = true, guardian = true, boss = true, final = true }
local INSIDE_EVERY = 0.2
local INSIDE_ROOM = 24          -- the health's share, at the bar's right end

-- The bosses' plates over the guardians', theirs over the elites', and those
-- over the rest: in a crowd the plate that matters is in front; the one under
-- the mouse over them all. The game draws every frame by its own strata and
-- level, and a frame's level does not carry down to its children, so each one
-- is raised.
local function Raise(overlay)
	local rise = overlay.level + (overlay.style.rise or 0) + (overlay == hovered and HOVER_RISE or 0)
	overlay.plate:SetFrameLevel(rise)
	overlay.lastPlateFrameLevel = rise
	overlay:SetFrameLevel(rise + 1)
	overlay.bar:SetFrameLevel(rise + 2)
	local icons = overlay.debuffs
	if icons then
		for index = 1, PLATE_DEBUFFS do
			if icons[index] then
				icons[index]:SetFrameLevel(rise + 3)
			end
		end
	end
end

-- The soft glow round the bar of the plate under the mouse, as far out as
-- the bar is tall (the art's hollow is half its height).
local function Glow(overlay, on)
	if on then
		local width, height = overlay.width, overlay.height
		Lay(overlay.glow, overlay.bar, -height / 2, width + height, height * 2, width + height)
	else
		for index = 1, 3 do
			overlay.glow[index]:Hide()
		end
	end
end

-- The client's raid icon and the mark Survivor UI draws, left of the bar, as
-- tall as the bar and a little more. The client sets its icon's anchor again
-- when the window changes size, so it is put back each time a mark shows.
local function PlaceMarks(overlay)
	local size = math.max(14, (overlay.style.height + 8) * Settings().scale)
	local raid = overlay.stock.raid
	if raid then
		raid:ClearAllPoints()
		raid:SetPoint("RIGHT", overlay.bar, "LEFT", -3, 0)
		raid:SetWidth(size)
		raid:SetHeight(size)
		overlay.lastRaidPoint = { "RIGHT", overlay.bar, "LEFT", -3, 0 }
		overlay.lastRaidWidth, overlay.lastRaidHeight = size, size
	end
	overlay.mark:SetWidth(size)
	overlay.mark:SetHeight(size)
end

local function Dress(overlay, kind)
	local style = KINDS[kind]
	local settings = Settings()
	local scale = settings.scale
	local width, height = style.width * scale, style.height * scale
	overlay.kind, overlay.style = kind, style
	overlay.width, overlay.height = width, height
	overlay.bar:SetWidth(width)
	overlay.bar:SetHeight(height)
	local face = SurvivorUI_FONT or FONT
	overlay.name:SetFont(face, style.name * scale + FONT_BUMP, "OUTLINE")
	if style.rim then
		local tall = height / (1 - 2 * RIM)
		local out = (tall - height) / 2
		Lay(overlay.gold, overlay.bar, -out, width + 2 * out, tall, width + 2 * out)
		Lay(overlay.line, overlay.bar, -1, width + 2, height + 2, 0)
	else
		Lay(overlay.gold, overlay.bar, 0, width, height, 0)
		Lay(overlay.line, overlay.bar, -1, width + 2, height + 2, width + 2)
	end
	Lay(overlay.back, overlay.bar, 0, width, height, width)
	-- In the bar's middle up and down: the digits sit low in their line, an
	-- eighth of the font's size (seen 2026-11-02, the friends' thin bars).
	local share = style.share * scale + FONT_BUMP
	overlay.share:SetFont(face, share, "OUTLINE")
	overlay.share:ClearAllPoints()
	overlay.share:SetPoint("RIGHT", overlay.bar, "RIGHT", -3 * scale, share * 0.12)
	overlay.named = settings.names or kind ~= "normal"
	if overlay.named then
		overlay.name:Show()
	else
		overlay.name:Hide()
	end
	if style.skull and overlay.named then
		local size = style.skullSize * scale
		local skullArt = ART..style.skull
		-- Reborn uses the new SurvivorUI pin artwork for Guardians and the
		-- Final Boss. Keep the existing Elite and Boss skulls, and leave
		-- Original's nameplate artwork unchanged.
		if IsReborn() then
			if kind == "guardian" then
				skullArt = "Interface\\AddOns\\SurvivorUI\\Art\\RebornPinLairAwake"
			elseif kind == "final" then
				skullArt = "Interface\\AddOns\\SurvivorUI\\Art\\RebornPinFinalBoss"
			end
		end
		overlay.skull:SetTexture(skullArt)
		overlay.skull:SetWidth(size)
		overlay.skull:SetHeight(size)
		overlay.skull:Show()
	else
		overlay.skull:Hide()
	end
	Raise(overlay)
	Glow(overlay, overlay == hovered)
	PlaceMarks(overlay)
	overlay.across, overlay.percent, overlay.painted = nil, nil, nil
end

local function DebuffIcon(overlay, index)
	local icons = overlay.debuffs
	local icon = icons[index]
	if icon then
		return icon
	end
	icon = CreateFrame("Frame", nil, overlay.bar)
	icon:SetFrameLevel(overlay.bar:GetFrameLevel() + 1)
	icon.edge = icon:CreateTexture(nil, "BACKGROUND")
	icon.edge:SetTexture(FLAT)
	icon.edge:SetVertexColor(0, 0, 0, 1)
	icon.texture = icon:CreateTexture(nil, "ARTWORK")
	icon.texture:SetAllPoints(icon)
	icon.texture:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	icon.count = icon:CreateFontString(nil, "OVERLAY")
	icons[index] = icon
	return icon
end

-- An icon's size, edge and stacks: over the plate (15, its stacks 9) or inside.
local function SizeIcon(icon, size, edge, font)
	if icon.size == size then
		return
	end
	icon.size = size
	icon:SetWidth(size)
	icon:SetHeight(size)
	icon.edge:ClearAllPoints()
	icon.edge:SetPoint("TOPLEFT", icon, "TOPLEFT", -edge, edge)
	icon.edge:SetPoint("BOTTOMRIGHT", icon, "BOTTOMRIGHT", edge, -edge)
	icon.count:SetFont(SurvivorUI_FONT or FONT, font, "OUTLINE")
	icon.count:ClearAllPoints()
	icon.count:SetPoint("BOTTOMRIGHT", icon, "BOTTOMRIGHT", edge == 1 and 1 or 2, -1)
end

local function DebuffArt(art)
	art = art or ""
	if art ~= "" and not string.find(art, "\\", 1, true) then
		art = "Interface\\Icons\\"..art
	end
	return art ~= "" and art or "Interface\\Icons\\INV_Misc_QuestionMark"
end

-- Resolve a Reborn enemy's ID even when its world anchor has no unitId.
-- Match both name and kind, and only accept a unique ID: same-name enemies
-- must never inherit one another's debuffs.
local function RebornUnitId(overlay)
	if not (IsReborn()) then
		return nil
	end

	local wantedName, wantedKind = overlay.lastName, overlay.kind
	if not wantedName or not INSIDE_KINDS[wantedKind] then
		return nil
	end

	local found = {}

	local function AddRecords(records, forcedKind)
		if type(records) ~= "table" then
			return
		end

		for _, record in pairs(records) do
			if type(record) == "table" then
				-- SurvivorUI_Units returns positional AZS_UNITS records;
				-- the dedicated Reborn getters return named objects.
				local name = forcedKind and record.name or Field(record, "name", 3)
				local kind = forcedKind or Field(record, "kind", 1)
				local id = forcedKind and record.id or Field(record, "id", 2)

				if forcedKind == "boss" and (record.final == true or record.final == 1) then
					kind = "final"
				else
					kind = KIND_OF[kind or ""] or kind
				end

				if name == wantedName and kind == wantedKind and id ~= nil then
					found[tostring(id)] = id
				end
			end
		end
	end

	-- The main live unit list supplies IDs for bosses and other tracked units.
	if SurvivorUI_Units then
		local ok, units = pcall(SurvivorUI_Units)
		if ok then
			AddRecords(units)
		end
	end

	-- Reborn keeps these records in dedicated lists as well.
	if AZS_GetGuardians then
		local ok, guardians = pcall(AZS_GetGuardians)
		if ok then
			AddRecords(guardians, "guardian")
		end
	end

	if AZS_GetBosses then
		local ok, bosses = pcall(AZS_GetBosses)
		if ok then
			AddRecords(bosses, "boss")
		end
	end

	local id, count
	count = 0
	for _, candidate in pairs(found) do
		id = candidate
		count = count + 1
	end

	if count == 1 then
		return id
	end
	return nil
end

local function InsideList(overlay, isTarget)
	-- Prefer a current world-anchor ID.
	local unit
	if overlay.unit and overlay.claimName == overlay.lastName then
		unit = overlay.unit
	end

	-- Preserve the existing Reborn target-ID fallback.
	if not unit and isTarget and AZS_TARGET then
		unit = AZS_TARGET.id
	end

	-- Resolve non-targeted Reborn enemies from the live unit, Guardian
	-- and Boss records when the anchor did not supply an ID.
	if not unit then
		unit = RebornUnitId(overlay)
	end

	if unit and AZS_GetDebuffs then
		local ok, list = pcall(AZS_GetDebuffs, tonumber(unit) or unit)
		if ok and type(list) == "table" then
			return list
		end
	end

	-- Preserve the Original client API fallback for the target and
	-- mouseover. This remains the Original path.
	local token
	if isTarget then
		token = "target"
	elseif UnitExists("mouseover") and UnitName("mouseover") == overlay.lastName then
		token = "mouseover"
	end
	local list = {}
	if token then
		for index = 1, PLATE_DEBUFFS do
			local texture, count = UnitDebuff(token, index)
			if not texture then
				break
			end
			list[index] = { icon = texture, stacks = count }
		end
	end
	return list
end

-- The inside-debuff row's shared geometry. Both the live plate and the
-- options preview use the same scaled icon size, step, count and health-share
-- reservation so their icons cannot drift apart as the plate size changes.
function SurvivorPlates_InsideDebuffLayout(width, height, scale)
	width, height, scale = tonumber(width) or 0, tonumber(height) or 0, tonumber(scale) or 1
	local size = math.max(1, height - 1)
	local step = size + 1
	local reserve = INSIDE_ROOM * scale
	local room = math.min(PLATE_DEBUFFS, math.floor((width - reserve - 2) / step))
	return size, step, room, reserve
end

local function UpdateInside(overlay, isTarget, settings)
	local now = GetTime()
	if overlay.insideAt and now - overlay.insideAt < INSIDE_EVERY then
		return
	end
	overlay.insideAt = now
	overlay.debuffs = overlay.debuffs or {}
	overlay.debuffsShown = true
	local size, step, room, reserve = SurvivorPlates_InsideDebuffLayout(
		overlay.width, overlay.height, settings.scale)
	local font = math.max(6, math.floor(7 * settings.scale + 0.5))
	local list = InsideList(overlay, isTarget)
	local count = math.max(0, math.min(room, table.getn(list)))
	for index = 1, count do
		local debuff = list[index]
		local icon = DebuffIcon(overlay, index)
		SizeIcon(icon, size, 0.5, font)
		icon:ClearAllPoints()
		-- Inside icons follow Boss Bars' Inside layout: right-aligned, growing
		-- leftward from the health percentage's reserved space. This code only
		-- runs while Nameplates' Debuffs inside option is enabled.
		icon:SetPoint("RIGHT", overlay.bar, "RIGHT", -(reserve + (index - 1) * step), 0)
		icon.texture:SetTexture(DebuffArt(debuff.icon))
		local stacks = tonumber(debuff.stacks) or 0
		icon.count:SetText(stacks > 1 and stacks or "")
		icon:Show()
	end
	for index = count + 1, PLATE_DEBUFFS do
		if overlay.debuffs[index] then
			overlay.debuffs[index]:Hide()
		end
	end
end

local function UpdatePlateDebuffs(overlay, isTarget, settings)
	local icons = overlay.debuffs
	local inside = settings.insideDebuffs ~= false and INSIDE_KINDS[overlay.kind]
	if inside ~= overlay.inside then
		overlay.inside, overlay.insideAt = inside, nil
	end
	if inside then
		UpdateInside(overlay, isTarget, settings)
		return
	end
	if not isTarget then
		if icons and overlay.debuffsShown then
			for index = 1, PLATE_DEBUFFS do
				if icons[index] then
					icons[index]:Hide()
				end
			end
			overlay.debuffsShown = nil
		end
		return
	end

	if not icons then
		icons = {}
		overlay.debuffs = icons
	end
	overlay.debuffsShown = true

	-- Over the name and its skull.
	local style, scale = overlay.style, settings.scale
	local size, step, lift = SurvivorPlates_OutsideDebuffLayout(
		overlay.named, style.name, style.skull and style.skullSize or 0, scale)
	for index = 1, PLATE_DEBUFFS do
		local texture, count = UnitDebuff("target", index)
		local icon = icons[index]
		if texture and index <= 6 then
			icon = DebuffIcon(overlay, index)
			SizeIcon(icon, size, 1, 9 + FONT_BUMP)
			icon:ClearAllPoints()
			icon:SetPoint("BOTTOMLEFT", overlay.bar, "TOPLEFT", (index - 1) * step, lift)
			icon.texture:SetTexture(texture)
			icon.count:SetText(count and count > 1 and count or "")
			icon:Show()
		elseif icon then
			icon:Hide()
		end
	end
end

-- Crowd control (Cheef, 2026-11-06): an enemy stunned, rooted, slowed or
-- feared, which the game's "Vs Controlled" damage and the PvP set's bonus
-- hit harder. The game puts each on the enemy as a debuff (read in its
-- 0.141): known by its icon, or on a guardian's and a boss's by the spell
-- the game names. Like the debuffs, only where the client tells them: your
-- target, the enemy under the mouse, every guardian and boss.
local CC_ICONS = {
	-- Stuns.
	spell_holy_sealofmight = true, ability_rogue_kidneyshot = true, ability_gouge = true, ability_warstomp = true,
	ability_thunderbolt = true, spell_frost_stun = true, ability_coldblood = true,
	-- Roots and freezes.
	spell_nature_stranglevines = true, spell_frost_frostnova = true, spell_frost_chainsofice = true,
	-- Slows.
	spell_frost_frostbolt02 = true, spell_frost_frostshock = true, spell_frost_glacier = true,
	spell_frost_freezingbreath = true, ability_rogue_trip = true,
	-- Fears.
	spell_shadow_psychicscream = true, spell_shadow_possession = true, spell_shadow_deathcoil = true,
}
-- AZS_GetDebuffs names a spell by its id (Frost Nova 122, seen 2026-11-08)
-- and its name.
local CC_SPELLS = {
	[853] = true, [408] = true, [1776] = true, [20549] = true, [339] = true, [122] = true, [5116] = true,
	[8056] = true, [116] = true, [120] = true, [13810] = true, [5782] = true, [8122] = true, [6789] = true,
	[1715] = true, ["hammer of justice"] = true, ["kidney shot"] = true, ["gouge"] = true, ["war stomp"] = true,
	["entangling roots"] = true, ["frost nova"] = true, ["concussive shot"] = true, ["frost shock"] = true,
	["frostbolt"] = true, ["cone of cold"] = true, ["frost trap aura"] = true, ["fear"] = true,
	["psychic scream"] = true, ["death coil"] = true,
}
local CC_COLOR = { 0.45, 0.82, 1 }
local CC_EVERY = 0.2

-- The icons the game gives those spells, as Survivor UI's meter has them
-- (SurvivorUI_MeterIcon, from the build's buttons once the spell is picked),
-- looked at every few seconds: a debuff wears its spell's icon.
local ccIconsAt = -10
local function LearnIcons()
	if not SurvivorUI_MeterIcon or GetTime() - ccIconsAt < 5 then
		return
	end
	ccIconsAt = GetTime()
	for name in pairs(CC_SPELLS) do
		if type(name) == "string" then
			local title = string.gsub(name, "(%a)(%a*)", function(a, b) return string.upper(a)..b end)
			local ok, icon = pcall(SurvivorUI_MeterIcon, title)
			if ok and icon then
				local _, _, file = string.find(string.lower(tostring(icon)), "([^\\]+)$")
				if file and file ~= "inv_misc_questionmark" then
					CC_ICONS[file] = true
				end
			end
		end
	end
end

local function IsCC(icon, spell, name)
	LearnIcons()
	if (spell and CC_SPELLS[tonumber(spell) or 0]) or (name and CC_SPELLS[string.lower(SurvivorUI_English and SurvivorUI_English(tostring(name)) or tostring(name))]) then
		return true
	end
	if not icon then
		return false
	end
	local _, _, file = string.find(string.lower(tostring(icon)), "([^\\]+)$")
	return file and CC_ICONS[file] or false
end

local function Controlled(overlay, isTarget)
	-- Reborn: use the anchor ID first, then the matching target record,
	-- then resolve the ID from the live unit/Guardian/Boss records.
	local unitId
	if overlay.kind ~= "elite" and INSIDE_KINDS[overlay.kind] then
		if overlay.unit and overlay.claimName == overlay.lastName then
			unitId = tonumber(overlay.unit) or overlay.unit
		elseif isTarget and AZS_TARGET and AZS_TARGET.name == overlay.lastName
			and AZS_TARGET.id then
			unitId = tonumber(AZS_TARGET.id) or AZS_TARGET.id
		else
			local resolved = RebornUnitId(overlay)
			if resolved then
				unitId = tonumber(resolved) or resolved
			end
		end
	end

	-- Read Reborn debuffs whenever we have a valid unit ID.
	if unitId and AZS_GetDebuffs then
		local ok, list = pcall(AZS_GetDebuffs, unitId)
		if ok and type(list) == "table" then
			for index = 1, table.getn(list) do
				if IsCC(list[index].icon, list[index].spell, list[index].name) then
					return true
				end
			end
			return false
		end
	end

	-- Preserve the original game's target and mouseover detection unchanged.
	local token
	if isTarget then
		token = "target"
	elseif UnitExists("mouseover") and UnitName("mouseover") == overlay.lastName then
		token = "mouseover"
	end
	if not token then
		return false
	end
	for index = 1, 16 do
		local texture = UnitDebuff(token, index)
		if not texture then
			return false
		end
		if IsCC(texture) then
			return true
		end
	end
	return false
end

-- The target's outside-debuff strip shares its icon size, horizontal step
-- and vertical lift with the options preview. The name and skull are the only
-- parts that raise the strip above the bar.
function SurvivorPlates_OutsideDebuffLayout(named, nameSize, skullSize, scale)
	scale = tonumber(scale) or 1
	local lift = 4
	if named then
		lift = lift + (tonumber(nameSize) or 0) * scale + 3 + (tonumber(skullSize) or 0) * scale
	end
	return DEBUFF_SIZE, DEBUFF_SIZE + 2, lift
end

local function UpdateCC(overlay, isTarget, settings)
	if settings.ccMark == false or FRIEND_KINDS[overlay.kind] then
		if overlay.ccShown then
			overlay.ccShown = nil
			overlay.cc:Hide()
		end
		return
	end
	local now = GetTime()
	if overlay.ccAt and now - overlay.ccAt < CC_EVERY then
		return
	end
	overlay.ccAt = now
	local on = Controlled(overlay, isTarget)
	if on then
		local size = math.max(7, math.floor(overlay.style.share * settings.scale + FONT_BUMP + 0.5))
		if overlay.ccSize ~= size then
			overlay.ccSize = size
			overlay.cc:SetFont(SurvivorUI_FONT or FONT, size, "OUTLINE")
			overlay.cc:SetText(SurvivorUI_T and SurvivorUI_T("CC") or "CC")
		end
		overlay.cc:Show()
	else
		overlay.cc:Hide()
	end
	overlay.ccShown = on or nil
end

-- A friend's plate, told by the color the client gives its stock bar: green
-- for a friendly creature (seen 2026-10-20: the warlock's demons, 0 1 0; the
-- enemies 1 0 0), blue for a friendly player.
local function IsFriend(stock)
	local r, g, b = stock.health:GetStatusBarColor()
	return r and g and b and r < 0.2 and (g > 0.8 or b > 0.8)
end

-- A name in English, the game in any language (Survivor UI's, when there).
local function English(name)
	return SurvivorUI_English and SurvivorUI_English(name) or name
end

-- A friend's kind: a member of the party (a co-op run's), a totem (the game
-- names every one plainly "Totem", seen 2026-10-20; "Searing Totem" too,
-- should it name them), or (all the rest) a pet or summon.
local function FriendKind(name)
	if PartyClass(name) then
		return "party"
	end
	local english = English(name or "")
	if english == "Totem" or string.find(english, " Totem$") then
		return "totem"
	end
	return "pet"
end

-- Reborn Guardian health comes from the dedicated live API, not the
-- native nameplate StatusBar (which can be reset when pooled plates return).
-- Prefer the anchor's unit ID; use a name only when it identifies one Guardian.
local function RebornGuardianHealth(overlay)
	if not IsReborn() or overlay.kind ~= "guardian" then
		return nil
	end

	local guardian
	if overlay.unit and overlay.claimName == overlay.lastName then
		guardian = liveGuardiansById[tostring(overlay.unit)]
		if guardian and guardian.name ~= overlay.lastName then
			guardian = nil
		end
	end

	if not guardian then
		local matches = liveGuardiansByName[overlay.lastName]
		if matches and table.getn(matches) == 1 then
			guardian = matches[1]
		end
	end

	if guardian then
		local hp, hpm = tonumber(guardian.hp), tonumber(guardian.hpm)
		if hp and hpm and hpm > 0 then
			return hp, hpm
		end
	end
	return nil
end

-- Reborn Rift Boss health comes directly from its live AZS_UNITS record.
-- Match the world anchor's unit ID first; use a name only when unique.
local function RebornRiftBossHealth(overlay)
	if not IsReborn() or overlay.kind ~= "rift" then
		return nil
	end

	local unit
	if overlay.unit and overlay.claimName == overlay.lastName then
		unit = liveRiftBossesById[tostring(overlay.unit)]
		if unit and Field(unit, "name", 3) ~= overlay.lastName then
			unit = nil
		end
	end

	if not unit then
		local matches = liveRiftBossesByName[overlay.lastName]
		if matches and table.getn(matches) == 1 then
			unit = matches[1]
		end
	end

	if unit then
		local hp, hpm = tonumber(Field(unit, "hp", 4)), tonumber(Field(unit, "hpm", 5))
		if hp and hpm and hpm > 0 then
			return hp, hpm
		end
	end
	return nil
end

local function RebornBossHealth(overlay)
	if not IsReborn() or (overlay.kind ~= "boss" and overlay.kind ~= "final") then
		return nil
	end

	local function MatchesKind(boss)
		local kind = (boss.final == true or boss.final == 1) and "final" or "boss"
		return kind == overlay.kind
	end

	local boss
	if overlay.unit and overlay.claimName == overlay.lastName then
		boss = liveBossesById[tostring(overlay.unit)]
		if boss and (boss.name ~= overlay.lastName or not MatchesKind(boss)) then
			boss = nil
		end
	end

	if not boss then
		local matches = liveBossesByName[overlay.lastName]
		local match
		if matches then
			for index = 1, table.getn(matches) do
				local candidate = matches[index]
				if MatchesKind(candidate) then
					if match then
						match = nil
						break
					end
					match = candidate
				end
			end
		end
		boss = match
	end

	if boss then
		local hp, hpm = tonumber(boss.hp), tonumber(boss.hpm)
		if hp and hpm and hpm > 0 then
			return hp, hpm
		end
	end
	return nil
end

local function Update(overlay, settings, hasTarget, now)
	local stock = overlay.stock

	-- The client fills a plate in over a frame or two as it hands it to
	-- another unit: its name, then its bar's color and health. A changed name,
	-- friendship color or maximum health marks a new occupant; discard all
	-- identity-bound state before classifying or matching its new anchor.
	local name = stock.name:GetText()
	local low, high = stock.health:GetMinMaxValues()
	local friend = IsFriend(stock) and true or false
	local reborn = IsReborn()
	if reborn then
		-- Anchor claims expire even when the frame keeps the same name. This
		-- also retires the unit ID used by debuff and crowd-control lookups.
		if overlay.claimAt and overlay.claimAt > 0 and now - overlay.claimAt >= CLAIM_LASTS then
			overlay.claim, overlay.claimName, overlay.unit, overlay.claimAt = nil, nil, nil, 0
			overlay.claimAnchorId = nil -- Retire anchor identity when its claim expires.
			overlay.anchorConfirmedThisVisit = false
			overlay.lastAnchorKind = nil
			overlay.tallModel = nil
		end
	end
	local occupantChanged = name ~= overlay.lastName or friend ~= overlay.lastFriend
		or high ~= overlay.lastHigh
	-- Reborn's pooled frames can change occupants without becoming hidden.
	-- Original keeps its established kind-refresh behavior untouched.
	if reborn and occupantChanged and overlay.lastName and overlay.resetOccupant then
		overlay.resetOccupant()
	end
	if occupantChanged or overlay.kindsVersion ~= kindsVersion then
		overlay.lastName, overlay.lastFriend, overlay.lastHigh = name, friend, high
		overlay.kindsVersion = kindsVersion
		overlay.name:SetText(name)
		overlay.baseKind = friend and FriendKind(name) or Classify(name)
		overlay.color = overlay.baseKind == "party" and ClassColor(PartyClass(name)) or nil
		overlay.painted = nil
	end

	-- The target's plate: the one at full alpha, the others dimmed. With the
	-- target out of the plates' reach the client leaves them all at full
	-- alpha (seen 2026-11-02), so it takes being the only one, and its name.
	local isTarget = hasTarget and overlay.plate:GetAlpha() == 1 and name == targetName
	-- An enemy's kind: its anchor's, else the target's as the game tells it,
	-- else its name's.
	local kind, sure = overlay.baseKind, false
	local ambiguousName = false
	if not FRIEND_KINDS[kind] then
		if overlay.claim and overlay.claimName == name and now - overlay.claimAt < CLAIM_LASTS then
			kind, sure = overlay.claim, true
		elseif named[name] == "mixed" then
			-- A shared name is not evidence that this plate is a normal enemy.
			-- Keep its last anchor-confirmed kind; a newly discovered plate uses
			-- elite only as a temporary visual kind until its own anchor is matched.
			kind = (overlay.anchorConfirmedThisVisit and overlay.lastAnchorKind) or "elite"
			ambiguousName = true
		elseif named[name] == "rift" then
			-- Keep a confirmed Rift Boss purple when it becomes the target.
			kind = "rift"
		elseif overlay.baseKind == "goblin" then
			-- The active vault entry classifies the live goblin plate by name,
			-- including when the goblin is the current target.
			kind = "goblin"
		elseif isTarget and targetKind and not (reborn and targetKind == "guardian") then
			-- Reborn target classification alone cannot bypass lair confirmation.
			kind = targetKind
		elseif named[name] then
			-- A shared name is never enough to identify a Guardian. Only
			-- this plate's own confirmed anchor claim may assign that kind.
			kind = (reborn and named[name] == "guardian") and "elite" or named[name]
		end
	end
	if kind ~= overlay.kind then
		Dress(overlay, kind)
	end

	-- A kind left out goes without its bar; an enemy's still shows as the
	-- target if asked, and always as the one the boss bar under the mouse lines.
	local switch = SWITCH[kind]
	local shown
	if ambiguousName then
		-- Until the anchor match is certain, never hide a same-name plate just
		-- because its Elite/Guardian identity is temporarily unresolved.
		shown = settings.show.elite or settings.show.guardian
			or overlay == litOverlay or (isTarget and settings.targetPlate ~= false)
	elseif switch then
		shown = settings.show[switch] or overlay == litOverlay or (isTarget and settings.targetPlate ~= false)
	else
		shown = settings.show[kind]
	end
	shown = shown and true or false
	if shown ~= overlay.shown then
		overlay.shown = shown
		if shown then
			overlay.bar:Show()
		else
			overlay.bar:Hide()
		end
		if stock.raid then
			stock.raid:SetAlpha(shown and 1 or 0)
			overlay.lastRaidAlpha = shown and 1 or 0
		end
	end
	-- Tall-model positioning is handled by the overlay child frame's OnUpdate,
	-- after the native plate has received its current world-space position.
	if not shown then
		return
	end

	local share = 0
	local health, maximum
	if reborn then
		if kind == "guardian" then
			health, maximum = RebornGuardianHealth(overlay)
		elseif kind == "rift" then
			health, maximum = RebornRiftBossHealth(overlay)
		elseif kind == "boss" or kind == "final" then
			health, maximum = RebornBossHealth(overlay)
		end
	end
	if health and maximum and maximum > 0 then
		share = math.max(0, math.min(1, health / maximum))
	elseif low and high and high > low then
		share = math.max(0, math.min(1, (stock.health:GetValue() - low) / (high - low)))
	end
	local across = math.floor(share * overlay.width * 2 + 0.5) / 2
	if across ~= overlay.across then
		overlay.across = across
		Lay(overlay.fill, overlay.bar, 0, overlay.width, overlay.height, across)
	end
	local percent = math.floor(share * 100 + 0.5)
	if percent == 0 and share > 0 then
		percent = 1
	end
	if percent ~= overlay.percent then
		overlay.percent = percent
		overlay.share:SetText(percent.."%")
	end

	local edge = (overlay == litOverlay and "lit") or (isTarget and "target") or "none"
	local fade = (kind == "normal" and not isTarget and overlay ~= litOverlay) and FADE or 1
	if edge ~= overlay.edge or fade ~= overlay.fade or not overlay.painted then
		overlay.edge, overlay.fade = edge, fade
		Paint(overlay)
	end

	local marked = stock.raid and stock.raid:IsShown() and true or false
	if marked and not overlay.marked then
		PlaceMarks(overlay)
	end
	overlay.marked = marked
	-- The mark Survivor UI draws on this kind, on a plate its anchor claimed
	-- (its World markers leave that enemy to the plate then), unless the
	-- client's own shows.
	local drawn = sure and not marked and MARKED[kind] and SurvivorUI_MarksDrawn and SurvivorUI_MarksDrawn()
		and SurvivorUI_AutoMarkOn(MARKED[kind]) and SurvivorUI_AutoMarkIcon(MARKED[kind]) or nil
	if drawn ~= overlay.drawn then
		overlay.drawn = drawn
		if drawn and SurvivorUI_SetRaidMarkTexture then
			SurvivorUI_SetRaidMarkTexture(overlay.mark, drawn)
			overlay.mark:Show()
		else
			overlay.mark:Hide()
		end
	end
	UpdatePlateDebuffs(overlay, isTarget, settings)
	UpdateCC(overlay, isTarget, settings)
end

local function IsNameplate(frame)
	-- The stock border identifies a native nameplate, but its region order is
	-- not a reliable discovery contract. Check every region so a valid plate
	-- is still found if the client adds or reorders another region first.
	local regions = { frame:GetRegions() }
	for index = 1, table.getn(regions) do
		local region = regions[index]
		if region and region.GetObjectType and region:GetObjectType() == "Texture"
				and region:GetTexture() == BORDER_TEXTURE then
			return true
		end
	end
	return false
end

local function Blank(object)
	local kind = object:GetObjectType()
	if kind == "Texture" then
		object:SetTexture("")
		object:SetTexCoord(0, 0, 0, 0)
	elseif kind == "FontString" then
		object:SetWidth(0.001)
	end
end

-- Keep the exact native regions before the first skin. When Survivor Plates
-- is switched off, put the game-owned plate back as it was before we touched it.
local function SaveNativeRegion(region)
	local saved = { object = region, kind = region:GetObjectType() }
	if saved.kind == "Texture" then
		saved.texture = region:GetTexture()
		saved.ulx, saved.uly, saved.llx, saved.lly,
			saved.urx, saved.ury, saved.lrx, saved.lry = region:GetTexCoord()
		saved.alpha = region:GetAlpha()
		saved.width, saved.height = region:GetWidth(), region:GetHeight()
		if region.GetVertexColor then
			saved.r, saved.g, saved.b, saved.a = region:GetVertexColor()
		end
		if region.GetNumPoints and region.GetPoint then
			saved.points = {}
			for index = 1, region:GetNumPoints() do
				local point, relative, relativePoint, x, y = region:GetPoint(index)
				table.insert(saved.points, { point, relative, relativePoint, x, y })
			end
		end
	elseif saved.kind == "FontString" then
		saved.width = region:GetWidth()
	end
	return saved
end

local function SamePoint(region, expected)
	if not expected or not region.GetNumPoints or not region.GetPoint or region:GetNumPoints() ~= 1 then
		return false
	end
	local point, relative, relativePoint, x, y = region:GetPoint(1)
	return point == expected[1] and relative == expected[2] and relativePoint == expected[3]
		and x == expected[4] and y == expected[5]
end

local function RestorePoints(region, points)
	if not points then
		return
	end
	region:ClearAllPoints()
	for index = 1, table.getn(points) do
		local point = points[index]
		region:SetPoint(point[1], point[2], point[3], point[4], point[5])
	end
end

local function SetPlateMouse(overlay, enabled)
	overlay.plate:EnableMouse(enabled)
	overlay.lastMouseEnabled = enabled
end

local function RestoreNativePlate(overlay)
	local stock = overlay.stock
	if not stock or not overlay.nativeSaved then
		return
	end
	for index = 1, table.getn(stock.regions) do
		local saved = stock.regions[index]
		local region = saved.object
		if saved.kind == "Texture" then
			-- Restore only regions that still have Survivor Plates' blank
			-- texture and UVs. Another addon may already have skinned this
			-- shared native frame; never overwrite that newer work.
			local texture = region:GetTexture()
			local ulx, uly, llx, lly, urx, ury, lrx, lry = region:GetTexCoord()
			local blankTexture = texture == nil or texture == ""
			local blankCoords = ulx == 0 and uly == 0 and llx == 0 and lly == 0
			if urx ~= nil then
				blankCoords = blankCoords and urx == 0 and ury == 0 and lrx == 0 and lry == 0
			end
			if blankTexture and blankCoords then
				region:SetTexture(saved.texture)
				if saved.urx ~= nil then
					region:SetTexCoord(saved.ulx, saved.uly, saved.llx, saved.lly,
						saved.urx, saved.ury, saved.lrx, saved.lry)
				else
					region:SetTexCoord(saved.ulx, saved.uly, saved.llx, saved.lly)
				end
			end
			-- Restore raid-mark properties independently, and only while they
			-- still match the last values Survivor Plates applied.
			if region == stock.raid then
				if overlay.lastRaidAlpha ~= nil and region:GetAlpha() == overlay.lastRaidAlpha then
					region:SetAlpha(saved.alpha)
				end
				if overlay.lastRaidPoint and SamePoint(region, overlay.lastRaidPoint) then
					RestorePoints(region, saved.points)
				end
				if overlay.lastRaidWidth ~= nil and region:GetWidth() == overlay.lastRaidWidth then
					region:SetWidth(saved.width)
				end
				if overlay.lastRaidHeight ~= nil and region:GetHeight() == overlay.lastRaidHeight then
					region:SetHeight(saved.height)
				end
			end
		elseif saved.kind == "FontString" then
			-- The client clamps sub-pixel widths to 1, so Blank()'s 0.001
			-- request is observed as 1. Restore that clamped value only when
			-- the original font string was wider; preserve other addon edits.
			if saved.width and saved.width > 1.0001 and region:GetWidth() <= 1.0001 then
				region:SetWidth(saved.width)
			end
		end
	end
	local healthTexture = stock.health:GetStatusBarTexture()
	local currentHealthTexture = healthTexture and healthTexture:GetTexture()
	if stock.healthTexture and (currentHealthTexture == nil or currentHealthTexture == "") then
		stock.health:SetStatusBarTexture(stock.healthTexture)
	end
	if overlay.lastPlateFrameLevel ~= nil
			and overlay.plate:GetFrameLevel() == overlay.lastPlateFrameLevel then
		overlay.plate:SetFrameLevel(stock.frameLevel)
	end
	if stock.mouseEnabled ~= nil and overlay.lastMouseEnabled ~= nil
			and overlay.plate:IsMouseEnabled() == overlay.lastMouseEnabled then
		overlay.plate:EnableMouse(stock.mouseEnabled)
	end
	overlay.lastMouseEnabled = nil
	overlay.lastPlateFrameLevel = nil
	overlay.lastRaidPoint, overlay.lastRaidWidth, overlay.lastRaidHeight = nil, nil, nil
	-- Tall-model overlays can be detached from their native plate. Reattach
	-- before hiding so the native plate is the only visible object again.
	if overlay.tallDetached then
		overlay:SetParent(overlay.plate)
		overlay:SetScale(1)
		overlay:ClearAllPoints()
		overlay:SetAllPoints(overlay.plate)
		overlay:SetFrameLevel(overlay.plate:GetFrameLevel() + 1)
		overlay.tallDetached = nil
	end
	overlay:Hide()
	overlay.lastRaidAlpha = nil
	overlay.nativeRestoreAttempted = true
end

local function ReskinNativePlate(overlay)
	local stock = overlay.stock
	if not stock or not overlay.nativeSaved then
		return
	end
	for index = 1, table.getn(stock.regions) do
		local saved = stock.regions[index]
		if saved.object ~= stock.raid and (saved.kind == "Texture" or saved.kind == "FontString") then
			Blank(saved.object)
		end
	end
	stock.health:SetStatusBarTexture("")
	overlay.nativeRestoreAttempted = nil
	overlay:Show()
end

local function SkinPlate(plate)
	-- A frame can be seen before the client has finished filling its native
	-- regions. Do not touch any stock art until the complete minimum structure
	-- is present, so a later scan can safely try the same frame again.
	if plate.survivorOverlay then
		return true
	end

	local stock = {}
	stock.health = plate:GetChildren()
	if not stock.health or not stock.health.GetMinMaxValues or not stock.health.GetValue
			or not stock.health.GetStatusBarColor or not stock.health.SetStatusBarTexture then
		return false
	end

	-- Read every region first. The name font string is required; the level and
	-- raid-mark regions are optional, but the raid mark remains the last texture.
	local regions = { plate:GetRegions() }
	local count = table.getn(regions)
	if count == 0 then
		return false
	end
	for index = 1, count do
		local region = regions[index]
		if region and region.GetObjectType then
			local kind = region:GetObjectType()
			if kind == "FontString" then
				if not stock.name then
					stock.name = region
				else
					stock.level = region
				end
			end
		end
	end
	if not stock.name or not stock.name.GetText or not stock.name.SetWidth then
		return false
	end
	if regions[count] and regions[count].GetObjectType
			and regions[count]:GetObjectType() == "Texture" then
		stock.raid = regions[count]
	end

	-- Save every native region before blanking any of them. RestoreNativePlate
	-- uses these snapshots when the master switch returns control to the game.
	stock.regions = {}
	for index = 1, count do
		local region = regions[index]
		if region and region.GetObjectType then
			local kind = region:GetObjectType()
			if kind == "FontString" or kind == "Texture" then
				table.insert(stock.regions, SaveNativeRegion(region))
			end
		end
	end
	stock.healthTexture = stock.health:GetStatusBarTexture():GetTexture()
	stock.mouseEnabled = plate:IsMouseEnabled()
	stock.frameLevel = plate:GetFrameLevel()
	stock.raidAlpha = stock.raid and stock.raid:GetAlpha() or nil
	for index = 1, table.getn(stock.regions) do
		Blank(stock.regions[index].object)
	end
	stock.health:SetStatusBarTexture("")

	local overlay = CreateFrame("Frame", nil, plate)
	overlay:SetAllPoints(plate)
	overlay.plate = plate
	overlay.updateTallModelClamp = function()
		local native = overlay.plate
		if not overlay.tallModel then
			if overlay.tallDetached then
				overlay:SetParent(native)
				overlay:SetScale(1)
				overlay:ClearAllPoints()
				overlay:SetAllPoints(native)
				overlay:SetFrameLevel(native:GetFrameLevel() + 1)
				overlay.tallDetached = nil
			end
			return
		end

		-- Do not move the engine-owned nameplate: it rewrites its position.
		-- Instead, detach our custom plate art as a WorldFrame sibling and
		-- follow the native plate's live center, clamping only its screen Y.
		local x, y = native:GetCenter()
		if not x or not y then
			return
		end
		local scale = native:GetEffectiveScale() / WorldFrame:GetEffectiveScale()
		local width, height = native:GetWidth(), native:GetHeight()
		local centerX, centerY = x * scale, y * scale
		local maxCenterY = WorldFrame:GetHeight() - TALL_MODEL_TOP_MARGIN - height * scale / 2
		if maxCenterY < 0 then
			maxCenterY = 0
		end
		if not overlay.tallDetached then
			overlay:SetParent(WorldFrame)
			overlay:SetScale(scale)
			overlay:SetSize(width, height)
			overlay:SetFrameLevel(native:GetFrameLevel() + 1)
			overlay.tallDetached = true
		end
		overlay:ClearAllPoints()
		overlay:SetPoint("CENTER", WorldFrame, "BOTTOMLEFT", centerX, math.min(centerY, maxCenterY))
		if not native:IsVisible() then
			overlay.bar:Hide()
		elseif overlay.shown then
			overlay.bar:Show()
		end
	end
	-- This frame is now independent of the engine-owned plate when clamped,
	-- so the client's later native positioning cannot overwrite our screen cap.
	if IsReborn() then
		overlay:SetScript("OnUpdate", function()
			overlay.updateTallModelClamp()
		end)
	end
	overlay.stock = stock
	overlay.nativeSaved = true
	overlay.level = plate:GetFrameLevel()
	-- Keep the reset routine on Reborn overlays only. Update() can call it
	-- without adding another captured local to its Lua 5.0 upvalue budget.
	if IsReborn() then
		overlay.resetOccupant = function()
			-- Clear identity-bound state but keep the native frame and custom art.
			overlay.claim, overlay.claimName, overlay.claimAt, overlay.unit = nil, nil, 0, nil
			overlay.claimAnchorId = nil
			overlay.tallModel = nil
			overlay.lastAnchorKind = nil
			overlay.lastAnchorId, overlay.lastAnchorUnit = nil, nil
			overlay.anchorConfirmedThisVisit = nil
			overlay.lastName, overlay.lastFriend, overlay.lastHigh = nil, nil, nil
			overlay.insideAt, overlay.inside = nil, nil
			overlay.ccAt, overlay.ccShown = nil, nil
			overlay.marked, overlay.drawn = nil, nil
			overlay.across, overlay.percent, overlay.painted = nil, nil, nil
			overlay.kind, overlay.baseKind, overlay.color = nil, nil, nil
			overlay.kindsVersion = nil -- Force classification after a visibility reset too.
			overlay.mark:Hide()
			overlay.cc:Hide()
			-- Hide both inside and outside debuff icons before the next occupant repaints them.
			if overlay.debuffs then
				for index = 1, PLATE_DEBUFFS do
					if overlay.debuffs[index] then
						overlay.debuffs[index]:Hide()
					end
				end
			end
			overlay.debuffsShown = nil
		end
	end
	plate.survivorOverlay = overlay
	-- Reborn reuses native WorldFrame nameplate frames for successive enemies.
	-- A reused frame does not increase WorldFrame:GetNumChildren(), so the
	-- discovery scan may not run before the game's native art is briefly shown.
	-- Re-suppress the saved native regions as soon as the pooled plate is shown.
	-- Keep the handoff path untouched while Survivor Plates is disabled.
	if IsReborn() then
		plate:HookScript("OnShow", function()
			if not Settings().hidden then
				ReskinNativePlate(overlay)
			end
		end)
	end

	overlay.bar = CreateFrame("Frame", nil, overlay)
	overlay.bar:SetPoint("CENTER", overlay, "CENTER", 0, -4)
	overlay.line = Strip(overlay.bar, "BACKGROUND")
	overlay.back = Strip(overlay.bar, "BORDER")
	overlay.fill = Strip(overlay.bar, "ARTWORK")
	-- Under the bar (on the frame below it), its light added
	-- (make_plate_glow.py --plates).
	overlay.glow = Strip(overlay, "BACKGROUND", ART.."PlateGlow")
	for index = 1, 3 do
		overlay.glow[index]:SetBlendMode("ADD")
		overlay.glow[index]:SetVertexColor(1, 0.92, 0.70, 0.9)
		overlay.glow[index]:Hide()
	end
	-- Over the bar's edge, the bar in its hollow (make_plate_gold.py --plates).
	overlay.gold = Strip(overlay.bar, "OVERLAY", ART.."PlateGold")

	overlay.name = overlay.bar:CreateFontString(nil, "OVERLAY")
	overlay.name:SetPoint("BOTTOM", overlay.bar, "TOP", 0, 2)
	overlay.share = overlay.bar:CreateFontString(nil, "OVERLAY")
	overlay.share:SetShadowOffset(0, 0)
	overlay.skull = overlay.bar:CreateTexture(nil, "OVERLAY")
	overlay.skull:SetPoint("BOTTOM", overlay.name, "TOP", 0, 0)
	overlay.skull:Hide()
	-- The mark Survivor UI draws, where the client's raid icon goes.
	overlay.mark = overlay.bar:CreateTexture(nil, "OVERLAY")
	overlay.mark:SetPoint("RIGHT", overlay.bar, "LEFT", -3, 0)
	overlay.mark:Hide()
	-- "CC" right of the bar while the enemy is stunned, rooted, slowed or feared.
	overlay.cc = overlay.bar:CreateFontString(nil, "OVERLAY")
	overlay.cc:SetPoint("LEFT", overlay.bar, "RIGHT", 3, 0)
	overlay.cc:SetTextColor(CC_COLOR[1], CC_COLOR[2], CC_COLOR[3])
	overlay.cc:Hide()

	overlay.shown, overlay.edge, overlay.fade, overlay.claimAt = true, "none", 1, 0
	Dress(overlay, "normal")
	table.insert(overlays, overlay)
end

-- A tall Reborn boss gets a native-independent overlay when the game culls
-- its native nameplate because the overhead attachment is beyond the screen.
-- The same visual treatment and health/debuff sources are reused; no synthetic
-- native health bar or guessed unit identity is involved.
local directBossOverlays = {}

local function PositionDirectBossOverlay(overlay, anchor)
	if not anchor or not anchor.tallX or not anchor.tallY or not overlay.style then
		return
	end
	local worldWidth, worldHeight = WorldFrame:GetWidth(), WorldFrame:GetHeight()
	local style = overlay.style
	local topExtent = (style.skull and style.skullSize or 0)
		+ (overlay.named and style.name + 3 or 0) + style.height / 2 + 8
	local maxCenterY = worldHeight - TALL_MODEL_TOP_MARGIN - topExtent
	local bottomExtent = style.height / 2 + 8
	local centerY = math.max(bottomExtent, math.min(anchor.tallY, maxCenterY))
	local centerX = math.max(overlay.width / 2,
		math.min(anchor.tallX, worldWidth - overlay.width / 2))
	overlay.plate:ClearAllPoints()
	overlay.plate:SetPoint("CENTER", WorldFrame, "BOTTOMLEFT", centerX, centerY)
end

local function CreateDirectBossOverlay(anchor)
	local plate = CreateFrame("Frame", nil, WorldFrame)
	plate:SetWidth(1)
	plate:SetHeight(1)
	local overlay = CreateFrame("Frame", nil, plate)
	overlay:SetSize(160, 64)
	overlay:SetPoint("CENTER", plate, "CENTER")
	overlay.plate = plate
	overlay.stock = { raid = nil }
	overlay.level = WorldFrame:GetFrameLevel() + 20
	overlay.kind, overlay.style = nil, nil
	overlay.lastName = anchor.name
	overlay.lastFriend = false
	overlay.claimName, overlay.unit = anchor.name, anchor.unit
	overlay.shown, overlay.edge, overlay.fade = true, "none", 1

	overlay.bar = CreateFrame("Frame", nil, overlay)
	overlay.bar:SetPoint("CENTER", overlay, "CENTER", 0, -4)
	overlay.line = Strip(overlay.bar, "BACKGROUND")
	overlay.back = Strip(overlay.bar, "BORDER")
	overlay.fill = Strip(overlay.bar, "ARTWORK")
	overlay.glow = Strip(overlay, "BACKGROUND", ART.."PlateGlow")
	for index = 1, 3 do
		overlay.glow[index]:SetBlendMode("ADD")
		overlay.glow[index]:SetVertexColor(1, 0.92, 0.70, 0.9)
		overlay.glow[index]:Hide()
	end
	overlay.gold = Strip(overlay.bar, "OVERLAY", ART.."PlateGold")
	overlay.name = overlay.bar:CreateFontString(nil, "OVERLAY")
	overlay.name:SetPoint("BOTTOM", overlay.bar, "TOP", 0, 2)
	overlay.share = overlay.bar:CreateFontString(nil, "OVERLAY")
	overlay.share:SetShadowOffset(0, 0)
	overlay.skull = overlay.bar:CreateTexture(nil, "OVERLAY")
	overlay.skull:SetPoint("BOTTOM", overlay.name, "TOP", 0, 0)
	overlay.skull:Hide()
	overlay.mark = overlay.bar:CreateTexture(nil, "OVERLAY")
	overlay.mark:SetPoint("RIGHT", overlay.bar, "LEFT", -3, 0)
	overlay.mark:Hide()
	overlay.cc = overlay.bar:CreateFontString(nil, "OVERLAY")
	overlay.cc:SetPoint("LEFT", overlay.bar, "RIGHT", 3, 0)
	overlay.cc:SetTextColor(CC_COLOR[1], CC_COLOR[2], CC_COLOR[3])
	overlay.cc:Hide()

	overlay.name:SetText(anchor.name)
	Dress(overlay, anchor.kind)
	-- Follow the latest post-camera projection every rendered frame rather
	-- than waiting for the scanner's slower UI refresh.
	overlay:SetScript("OnUpdate", function()
		local current
		for index = 1, table.getn(anchors) do
			if anchors[index].id == overlay.directAnchorId then
				current = anchors[index]
				break
			end
		end
		if current then
			PositionDirectBossOverlay(overlay, current)
		end
	end)
	overlay.bar:Show()
	plate:Show()
	overlay:Show()
	directBossOverlays[anchor.name] = overlay
	return overlay
end

local function UpdateDirectBossOverlays(settings, now)
	if not IsReborn() then
		return
	end
	local active = {}
	for index = 1, table.getn(anchors) do
		local anchor = anchors[index]
		if (anchor.kind == "boss" or anchor.kind == "final")
				and anchor.modelHeight and anchor.modelHeight >= TALL_MODEL_HEIGHT
				and anchor.tallX and anchor.tallY then
			local duplicate = false
			for other = 1, table.getn(anchors) do
				if other ~= index and anchors[other].name == anchor.name then
					duplicate = true
					break
				end
			end
			if not duplicate then
				local isTarget = UnitExists("target") and UnitName("target") == anchor.name
				local isLit = lit and lit == anchor.name
					and (not litId or not anchor.unit or tostring(anchor.unit) == litId)
				local wanted = not settings.hidden and (settings.show.boss
					or (isTarget and settings.targetPlate ~= false) or isLit)
				local hasNative = false
				for each = 1, shownCount do
					local native = visible[each]
					if not native.lastFriend and native.lastName == anchor.name then
						hasNative = true
						break
					end
				end
				if wanted and not hasNative then
					local overlay = directBossOverlays[anchor.name] or CreateDirectBossOverlay(anchor)
					active[anchor.name] = true
					overlay.lastSeenAt = now
					overlay.directAnchorId = anchor.id
					overlay.lastName, overlay.claimName, overlay.unit = anchor.name, anchor.name, anchor.unit
					if overlay.kind ~= anchor.kind then
						Dress(overlay, anchor.kind)
					end
					-- Keep the cached position immediately current; the overlay's
					-- own OnUpdate continues tracking the camera between scans.
					PositionDirectBossOverlay(overlay, anchor)
					overlay.plate:Show()
					overlay:Show()

					local health, maximum = RebornBossHealth(overlay)
					local share = health and maximum and maximum > 0
						and math.max(0, math.min(1, health / maximum)) or 0
					local across = math.floor(share * overlay.width * 2 + 0.5) / 2
					if across ~= overlay.across then
						overlay.across = across
						Lay(overlay.fill, overlay.bar, 0, overlay.width, overlay.height, across)
					end
					local percent = math.floor(share * 100 + 0.5)
					if percent == 0 and share > 0 then percent = 1 end
					if percent ~= overlay.percent then
						overlay.percent = percent
						overlay.share:SetText(percent.."%")
					end
					local isTarget = UnitExists("target") and UnitName("target") == anchor.name
					local edge = isTarget and "target" or "none"
					if edge ~= overlay.edge or not overlay.painted then
						overlay.edge, overlay.fade = edge, 1
						Paint(overlay)
					end
					UpdatePlateDebuffs(overlay, isTarget, settings)
					UpdateCC(overlay, isTarget, settings)
				end
			end
		end
	end
	for name, overlay in pairs(directBossOverlays) do
		if not active[name] and now - (overlay.lastSeenAt or 0) > 0.5 then
			overlay.plate:Hide()
		end
	end
end

-- Refresh only tall-boss positions after the camera projection. This avoids
-- waiting for the full native-plate claim/matching pass to move direct overlays.
local function RefreshDirectBossPositions()
	if not IsReborn() or type(AZS_ProjectWorldAnchors) ~= "function"
			or type(AZS_ProjectWorldPoint) ~= "function" then
		return
	end
	local requests, mapping = {}, {}
	for index = 1, table.getn(anchors) do
		local anchor = anchors[index]
		if (anchor.kind == "boss" or anchor.kind == "final")
				and anchor.modelHeight and anchor.modelHeight >= TALL_MODEL_HEIGHT then
			table.insert(requests, { anchorId = anchor.id, attachment = "position",
				offset = { x = 0, y = 0, z = 0 } })
			table.insert(mapping, index)
		end
	end
	if table.getn(requests) == 0 then
		return
	end
	local ok, result = pcall(AZS_ProjectWorldAnchors, requests)
	if not ok or not result or not result.entries then
		return
	end
	local world = WorldFrame:GetEffectiveScale()
	local ratio = UIParent:GetEffectiveScale() / world
	for index = 1, math.min(table.getn(result.entries), table.getn(mapping)) do
		local anchor = anchors[mapping[index]]
		local body = result.entries[index]
		if body and body.worldX and body.worldY and body.worldZ then
			local x, y, usedHeight, fallback = ProjectTallBossPosition(body, anchor)
			if x and y then
				anchor.tallX, anchor.tallY = x, y
				anchor.tallProjectionHeight, anchor.tallProjectionFallback = usedHeight, fallback
				local overlay = directBossOverlays[anchor.name]
				if overlay and overlay.directAnchorId == anchor.id and overlay.plate:IsShown() then
					PositionDirectBossOverlay(overlay, anchor)
				end
			end
		end
	end
end

-- The plate to line: the one its unit's anchor claimed, else the first of
-- its name.
local function Lit()
	if not lit then
		return nil
	end
	local first
	for index = 1, shownCount do
		local overlay = visible[index]
		if litId and overlay.unit == litId and overlay.claimName == overlay.lastName then
			return overlay
		end
		if not first and overlay.lastName == lit then
			first = overlay
		end
	end
	return first
end

-- The plate under the mouse, read by hand: with clicks going through the plates
-- none of them hears it. The nearest to the mouse, of those with their bar
-- drawn whose bar or name it is on; none with the mouse on a window. Asked 20
-- times a second.
local hoverWait = 0

local function PlateUnderMouse()
	local focus = GetMouseFocus and GetMouseFocus()
	if focus and focus ~= WorldFrame and not focus.survivorOverlay then
		return nil
	end
	local x, y = GetCursorPosition()
	local best, bestGap
	for index = 1, shownCount do
		local overlay = visible[index]
		if overlay.shown then
			local scale = overlay.bar:GetEffectiveScale()
			local atX, atY = x / scale, y / scale
			local left, right = overlay.bar:GetLeft(), overlay.bar:GetRight()
			local bottom, top = overlay.bar:GetBottom(), overlay.bar:GetTop()
			if left and bottom then
				if overlay.named then
					top = overlay.name:GetTop() or top
				end
				if atX >= left - 2 and atX <= right + 2 and atY >= bottom - 2 and atY <= top + 2 then
					local gap = math.abs(atX - (left + right) / 2) + math.abs(atY - (top + bottom) / 2)
					if not bestGap or gap < bestGap then
						best, bestGap = overlay, gap
					end
				end
			end
		end
	end
	return best
end

local function SetHovered(overlay)
	if overlay == hovered then
		return
	end
	local was = hovered
	hovered = overlay
	if was then
		Glow(was, false)
		Raise(was)
		if Settings().clickThrough then
			SetPlateMouse(was, false)
		end
	end
	if overlay then
		Glow(overlay, true)
		Raise(overlay)
		SetPlateMouse(overlay, true)
	end
end

-- The tests find the plate under the mouse here.
function SurvivorPlates_HoveredPlate()
	return hovered
end

-- The game's newer Nameplate Layout CVar (Original): nil on older clients.
local function Layout()
	local known, value = pcall(GetCVar, "nameplateLayout")
	return known and value or nil
end

-- Reborn exposes the same native choice through nameplateAllowOverlap.
-- Read it without changing the game's own nameplate behavior.
local function AllowOverlap()
	local known, value = pcall(GetCVar, "nameplateAllowOverlap")
	return known and value or nil
end

-- The checkbox exists when either game's native overlap setting is available.
function SurvivorPlates_OverlapSettingThere()
	return Layout() ~= nil or AllowOverlap() ~= nil
end

-- Report the active native setting, keeping Original's layout values intact.
function SurvivorPlates_Overlapping()
	local layout = Layout()
	if layout ~= nil then
		return layout == "overlap"
	end
	return AllowOverlap() == "1"
end

-- Retain the older helper name for compatibility with any existing callers.
function SurvivorPlates_LayoutThere()
	return SurvivorPlates_OverlapSettingThere()
end

-- Change only the native CVar; Reborn already applies it to its nameplates.
function SurvivorPlates_SetOverlapping(on)
	if Layout() ~= nil then
		SetCVar("nameplateLayout", on and "overlap" or "stack")
	elseif AllowOverlap() ~= nil then
		SetCVar("nameplateAllowOverlap", on and "1" or "0")
	end
end

-- Reborn's projection hook runs after the camera moves. Claim there so
-- projected anchors and native plate centers are compared in the same frame.
-- Older API builds retain the existing timer-based fallback.
local worldClaimRegistered = false
local lastWorldClaimAt = 0

if IsReborn() and type(AZS_RegisterWorldAnchorFrameHandler) == "function" then
	local function ClaimAfterWorldProjection()
		if shownCount > 0 then
			Claim()
			lastWorldClaimAt = GetTime()
		end
		-- Run after Claim so newly measured model heights are available, but
		-- keep direct-boss tracking independent of Claim's native-plate work.
		RefreshDirectBossPositions()
	end
	worldClaimRegistered = pcall(AZS_RegisterWorldAnchorFrameHandler, ClaimAfterWorldProjection)
end

-- The Original client discovers newly appended children; Reborn also
-- revisits existing children because their native plate regions may lag.
local scanned = 0
local partyCount = 0
local readWait, claimWait = READ_EVERY, CLAIM_EVERY
local discoveryWait = 0
local rebornChildCount = -1
local scanner = CreateFrame("Frame")
scanner:SetScript("OnUpdate", function()
	if Settings().hidden then return end
	RefreshLiveKinds()

	-- The party changed (a friend joined or left): every plate looks again, a
	-- friend's plate read before the party knew them was a pet's.
	local members = GetNumPartyMembers and GetNumPartyMembers() or 0
	if members ~= partyCount then
		partyCount = members
		kindsVersion = kindsVersion + 1
	end

	-- Reborn can expose a newly allocated native plate as soon as it is added
	-- to WorldFrame. Catch child-pool growth on this frame instead of waiting
	-- for the 10 Hz readiness retry, so its stock art is blanked before the
	-- next rendered frame whenever the plate's regions are already available.
	-- Existing pooled plates were skinned when first discovered; the timed
	-- full scan remains to catch regions which the client initializes later.
	if IsReborn() then
		local childCount = WorldFrame:GetNumChildren()
		local childCountChanged = childCount ~= rebornChildCount
		rebornChildCount = childCount
		discoveryWait = discoveryWait + arg1
		if childCountChanged or discoveryWait >= CLAIM_EVERY then
			discoveryWait = 0
			local children = { WorldFrame:GetChildren() }
			for index = 1, table.getn(children) do
				local child = children[index]
				if child and not child.survivorOverlay and IsNameplate(child) then
					SkinPlate(child)
				end
			end
		end
	else
		-- Keep the Original game's append-only discovery path unchanged.
		local count = WorldFrame:GetNumChildren()
		if count ~= scanned then
			local children = { WorldFrame:GetChildren() }
			for index = scanned + 1, count do
				local child = children[index]
				if child and IsNameplate(child) then
					SkinPlate(child)
				end
			end
			scanned = count
		end
	end

	shownCount = 0
	local bright = 0
	for index = 1, table.getn(overlays) do
		local overlay = overlays[index]
		local plate = overlay.plate
		if plate:IsVisible() then
			-- A hidden-to-visible transition may be the same unit returning to
			-- view. Keep its last confirmed anchor as a revalidation hint, but
			-- retire the time-limited claim until the current projection confirms it.
			-- Update() still clears everything if the native frame has a new occupant.
			if IsReborn() then
				if not overlay.wasVisible then
					overlay.claim, overlay.claimName, overlay.claimAt, overlay.unit = nil, nil, 0, nil
					overlay.claimAnchorId = nil
					overlay.anchorConfirmedThisVisit = false
					overlay.kind, overlay.painted = nil, nil
					overlay.wasVisible = true
				end
			end
			shownCount = shownCount + 1
			visible[shownCount] = overlay
			if plate:GetAlpha() == 1 then
				bright = bright + 1
			end
		elseif IsReborn() then
			-- Remember that the native frame left Reborn's visible pool so its
			-- next appearance starts with no stale occupant state.
			overlay.wasVisible = nil
		end
	end
	if IsReborn() then
		readWait = readWait + arg1
		if readWait >= READ_EVERY then
			readWait = 0
			ReadAnchors()
		end
		-- The frame handler claims immediately after camera projection. Keep
		-- a throttled timer fallback too: native plate names/layout can settle
		-- just after that callback, and some camera frames may not trigger it.
		claimWait = claimWait + arg1
		if claimWait >= CLAIM_EVERY then
			claimWait = 0
			if not worldClaimRegistered or GetTime() - lastWorldClaimAt >= CLAIM_EVERY then
				Claim()
				lastWorldClaimAt = GetTime()
			end
		end
	end
	local hasTarget = UnitExists("target") and bright == 1
	targetName = hasTarget and UnitName("target") or nil
	targetKind = hasTarget and AZS_UnitKind and KIND_OF[AZS_UnitKind("target") or ""] or nil
	litOverlay = Lit()
	local settings, now = Settings(), GetTime()
	UpdateDirectBossOverlays(settings, now)
	for index = 1, shownCount do
		Update(visible[index], settings, hasTarget, now)
	end

	hoverWait = hoverWait + arg1
	if hoverWait >= 0.05 then
		hoverWait = 0
		SetHovered(PlateUnderMouse())
	end
end)

-- Whether any kind of the enemies' (friends false) or the friends' is on.
local function AnyShown(friends)
	for kind, on in pairs(Settings().show) do
		if on and (FRIEND_KINDS[kind] == true) == friends then
			return true
		end
	end
	return false
end

-- The client's enemy plates wanted: while any enemy kind is on; with every
-- one off, while an enemy is your target and Your target always is on, so
-- its plate is there to show (the rest stay hidden, their kinds being off).
-- None for whoever chose no plates at all, /splates none. The master
-- disabled state is handled separately as a full native passthrough.
local function EnemiesWanted()
	local settings = Settings()
	if settings.hidden then
		return false
	end
	if AnyShown(false) then
		return true
	end
	return settings.targetPlate ~= false and UnitExists("target") and UnitCanAttack("player", "target") and true or false
end

-- Survivor Plates uses the game's native frames as its data and display
-- surfaces, so both native nameplate CVars must stay enabled in custom mode.
-- The separate "The game's" option controls whether they remain enabled when
-- Survivor Plates is off.
-- Forward-declare frames used by ApplyShown; their creation is below.
local guard, mouseWatch

local function ApplyShown()
	local settings = Settings()
	if settings.hidden then
		-- Relinquish the shared native plates. Restore only properties that
		-- still match our own modifications; leave newer addon styling intact.
		for index = 1, table.getn(overlays) do
			RestoreNativePlate(overlays[index])
		end
		for _, overlay in pairs(directBossOverlays) do
			overlay:Hide()
		end
		scanner:Hide()
		guard:Hide()
		mouseWatch:Hide()
		-- "The game's" OFF is the user's explicit neither state. When it is
		-- ON, explicitly restore native visibility after a previous neither
		-- state; merely leaving the Blizzard helpers untouched is not enough.
		if settings.nativeHidden then
			HideNameplates()
			if HideFriendNameplates then
				HideFriendNameplates()
			end
			NAMEPLATES_ON, FRIENDNAMEPLATES_ON = nil, nil
		else
			ShowNameplates()
			if ShowFriendNameplates then
				ShowFriendNameplates()
			end
			NAMEPLATES_ON, FRIENDNAMEPLATES_ON = 1, 1
		end
		return
	end

	-- Re-enable custom behavior on the already-discovered native plates.
	for index = 1, table.getn(overlays) do
		ReskinNativePlate(overlays[index])
	end
	for _, overlay in pairs(directBossOverlays) do
		overlay:Show()
	end
	scanner:Show()
	guard:Show()
	mouseWatch:Show()
	-- Keep both native pools available while custom plates are active.
	-- Survivor Plates filters individual kinds in its overlays; it must not
	-- use the game's global CVars for those per-kind choices.
	ShowNameplates()
	if ShowFriendNameplates then
		ShowFriendNameplates()
	end
	NAMEPLATES_ON, FRIENDNAMEPLATES_ON = 1, 1
end

-- SurvivorUI's "The game's" choice: restore native visibility or hide native
-- plates for the neither state. Custom mode is unaffected by this preference.
function SurvivorPlates_SetNativeShown(on)
	local settings = Settings()
	settings.nativeHidden = not on
	if settings.hidden then
		ApplyShown()
	end
end

-- Change the custom/native choices as one transition. The options panel uses
-- this when toggling SurvivorPlates so ApplyShown never sees an intermediate
-- state with both modes disabled.
function SurvivorPlates_SetModes(customOn, nativeOn)
	local settings = Settings()
	settings.hidden = not customOn
	settings.nativeHidden = not nativeOn
	ApplyShown()
end

scanner:RegisterEvent("PLAYER_ENTERING_WORLD")
scanner:RegisterEvent("PARTY_MEMBERS_CHANGED")
scanner:RegisterEvent("PLAYER_TARGET_CHANGED")
scanner:SetScript("OnEvent", function()
	if Settings().hidden then return end
	if event == "PARTY_MEMBERS_CHANGED" then
		kindsVersion = kindsVersion + 1
		return
	end
	-- A new target: the enemy plates on or off for it (EnemiesWanted), unless
	-- V and Shift+V are left to the player.
	if event == "PLAYER_TARGET_CHANGED" and Settings().keysAllowed then
		return
	end
	ApplyShown()
	-- Overlapping for everyone, once; after that it is whoever's choice.
	if not Settings().layoutSet and Layout() then
		Settings().layoutSet = true
		SurvivorPlates_SetOverlapping(true)
	end
end)

-- V and Shift+V are the client's own keys, out of any addon's reach. With
-- them ignored (the default; /splates keys, or Options, Nameplates), the
-- plates are put back as chosen here every half second; the friends' plates
-- only once a friend's kind was chosen.
local guardWait = 0
guard = CreateFrame("Frame")
guard:SetScript("OnUpdate", function()
	if Settings().hidden then return end
	guardWait = guardWait + arg1
	if guardWait < 0.5 then
		return
	end
	guardWait = 0
	if Settings().keysAllowed then
		return
	end
	-- Said again every time, not only when it seems to differ: this engine has
	-- no plate CVar and no way to ask whether its plates are on, and it clears
	-- them itself as the world is entered (a game opened with the plates
	-- chosen showed none until a setting was switched, 2026-10-26). The same
	-- word twice changes nothing on its side.
	ApplyShown()
end)

-- Clicks through the plates (the default from v3.0.36): the camera turns
-- from over a plate, and a click goes to the world, where it targets what
-- it lands on. The client lets no addon start the camera's turn
-- (TurnOrActionStart is its own) nor let one button through and not the
-- other, and it gives every plate its mouse back as a camera turn ends: taken
-- away again every frame, but from the plate the mouse is on, which targets.
mouseWatch = CreateFrame("Frame")
mouseWatch:SetScript("OnUpdate", function()
	if Settings().hidden or not Settings().clickThrough then
		return
	end
	for index = 1, table.getn(overlays) do
		local plate = overlays[index].plate
		if plate:IsMouseEnabled() and overlays[index] ~= hovered then
			SetPlateMouse(overlays[index], false)
		end
	end
end)

local function Restyle()
	if Settings().hidden then
		return
	end
	for index = 1, table.getn(overlays) do
		Dress(overlays[index], overlays[index].kind or "normal")
	end
end

local function Say(text)
	DEFAULT_CHAT_FRAME:AddMessage("Survivor Plates: "..text)
end

-- One-shot Reborn diagnostic retained during Guardian/Elite development.
local function DiagnoseReborn()
	if not IsReborn() then
		Say("diagnose is available only in Reborn.")
		return
	end
	RefreshLiveKinds()
	ReadAnchors()
	local lairSlots, activeLairs, guardianCount = 0, 0, 0
	for id in pairs(liveLairsById) do
		lairSlots = lairSlots + 1
		-- The API may retain empty lair slots as id 0; count only real IDs
		-- as active lairs while preserving the slot in the detailed listing.
		if (tonumber(id) or 0) > 0 then activeLairs = activeLairs + 1 end
	end
	for _ in pairs(liveGuardiansById) do guardianCount = guardianCount + 1 end
	Say("diagnose: lair slots "..lairSlots..", active lairs "..activeLairs
		..", Guardians "..guardianCount..", anchors "
		..table.getn(anchors)..", visible plates "..shownCount..".")
	for id, lair in pairs(liveLairsById) do
		local hp = tonumber(Field(lair, "hp", 12)) or 0
		local hpm = tonumber(Field(lair, "hpm", 13)) or 0
		local guardian = liveGuardiansById[id]
		Say("LAIR "..id.." "..tostring(Field(lair, "name", 3) or "")
			.." hp="..hp.."/"..hpm.." guardian="..(guardian and "yes" or "no"))
	end
	for index = 1, table.getn(anchors) do
		local anchor = anchors[index]
		Say("ANCHOR "..tostring(anchor.name).." kind="..tostring(anchor.kind)
			.." unit="..tostring(anchor.unit).." lair="..(anchor.unit and liveLairsById[anchor.unit] and "yes" or "no")
			.." confirmed="..tostring(anchor.guardianConfirmed))
	end
	for index = 1, table.getn(overlays) do
		local overlay = overlays[index]
		if overlay.plate:IsVisible() then
			local low, high = overlay.stock.health:GetMinMaxValues()
			Say("PLATE "..tostring(overlay.lastName).." kind="..tostring(overlay.kind)
				.." claim="..tostring(overlay.claim).." unit="..tostring(overlay.unit)
				.." anchor="..tostring(overlay.claimAnchorId).." nativeHP="
				..tostring(overlay.stock.health:GetValue()).."/"..tostring(high))
		end
	end
end

-- A one-shot Reborn snapshot of the live anchors and native plates. This is
-- deliberately on demand: it does not add work to the frame/update loop.
-- Each kind's command (all, friends: the earlier ones) and its name.
local COMMAND_KINDS = { normal = "normal", all = "normal", elites = "elite", guardians = "guardian", bosses = "boss",
	pets = "pet", friends = "pet", totems = "totem", party = "party", coop = "party" }
-- Rift Bosses and Treasure Goblins are separate toggles, available only in Reborn.
if IsReborn() then
	COMMAND_KINDS.rift = "rift"
	COMMAND_KINDS.goblins = "goblin"
end
local KIND_NAMES = { normal = "The rank and file", elite = "Elites", guardian = "Guardians", boss = "Bosses",
	pet = "Your pets and summons", totem = "Your totems", party = "Co-op members" }
-- Include Reborn-only enemy kinds in the command names.
if IsReborn() then
	KIND_NAMES.rift = "Rift Bosses"
	KIND_NAMES.goblin = "Treasure Goblins"
end

BINDING_HEADER_SURVIVORPLATES = "Survivor Plates"
BINDING_NAME_SURVIVORPLATES_TOGGLE = "Nameplates on or off"

SLASH_SURVIVORPLATES1 = "/splates"
SlashCmdList["SURVIVORPLATES"] = function(msg)
	local settings = Settings()
	local _, _, command, argument = string.find(msg or "", "^(%S*)%s*(.*)$")
	local number = tonumber(argument)

	local kind = COMMAND_KINDS[command]
	if command == "diagnose" then
		DiagnoseReborn()
		return
	elseif kind then
		settings.show[kind] = not settings.show[kind]
		if FRIEND_KINDS[kind] then
			settings.friendsChosen = true
		end
		ApplyShown()
		Say(KIND_NAMES[kind]..(settings.show[kind] and ": plates on." or ": plates off."))
	elseif command == "suggested" then
		-- The setup Survivor UI's options once suggested: the friends' plates
		-- only, the boss bars following the bosses, elites and guardians.
		for enemy in pairs(KIND_NAMES) do
			settings.show[enemy] = FRIEND_KINDS[enemy] == true
		end
		settings.friendsChosen = true
		settings.hidden = nil
		ApplyShown()
		Say("the suggested setup: your totems, pets and summons and co-op members' plates on, the enemies' off (the boss bars follow the bosses, elites and guardians).")
	elseif command == "keys" then
		settings.keysAllowed = not settings.keysAllowed
		Say(settings.keysAllowed and "V and Shift+V turn the plates on and off again, as the game has them."
			or "V and Shift+V ignored: the plates stay as chosen here.")
		ApplyShown()
		return
	elseif command == "click" then
		settings.clickThrough = not settings.clickThrough
		-- Off: each plate takes the mouse again at once.
		if not settings.clickThrough then
			for index = 1, table.getn(overlays) do
				SetPlateMouse(overlays[index], true)
			end
		end
		Say(settings.clickThrough and "clicks go through the plates: the camera turns from over one, and a click on one goes to the world."
			or "a click on a plate targets its enemy again; the camera does not turn from over one.")
		return
	elseif command == "overlap" then
		SurvivorPlates_SetOverlapping(not SurvivorPlates_Overlapping())
		Say(SurvivorPlates_Overlapping() and "plates stay right over their enemies, on top of each other in a crowd."
			or "plates move apart in a crowd.")
		return
	elseif command == "count" then
		-- The plates the client has on screen now, by kind, and how many of them
		-- are drawn: a check of whether it holds back plates past some number.
		local total, drawn, byKind = 0, 0, {}
		for index = 1, table.getn(overlays) do
			local overlay = overlays[index]
			if overlay.plate:IsVisible() then
				total = total + 1
				local kind = overlay.kind or "?"
				byKind[kind] = (byKind[kind] or 0) + 1
				if overlay.shown then
					drawn = drawn + 1
				end
			end
		end
		local parts = {}
		for kind, count in pairs(byKind) do
			table.insert(parts, kind.." "..count)
		end
		Say(total.." plates on screen, "..drawn.." drawn: "..(table.getn(parts) > 0 and table.concat(parts, ", ") or "none")..".")
		return
	elseif command == "target" then
		settings.targetPlate = settings.targetPlate == false
		ApplyShown()
		Say(settings.targetPlate and "your target's plate shows, whatever its kind."
			or "your target's plate only when its kind is on.")
	elseif command == "names" then
		settings.names = not settings.names
		Say("names on "..(settings.names and "every plate" or "elites, guardians, bosses and friends only")..".")
	elseif command == "none" then
		settings.hidden = not settings.hidden
		ApplyShown()
		Say(settings.hidden and "no nameplates." or "nameplates back.")
	elseif command == "scale" and number then
		settings.scale = math.max(0.5, math.min(2, number))
		Say("scale "..settings.scale..".")
	else
		local commands = "/splates none | normal | elites | guardians | bosses"
		if IsReborn() then commands = commands.." | rift | goblins" end
		Say(commands.." | pets | totems | party | suggested | target | names | keys | click | count | diagnose | scale 0.5-2")
		return
	end
	Restyle()
end

-- For Survivor UI's options: whether a kind's plates show (normal, elite,
-- guardian, boss, pet, totem, party), the plates' size, quietly.
function SurvivorPlates_Shown(kind)
	return Settings().show[kind] == true
end

-- The key (Bindings.xml): all the plates off, or back, as /splates none.
function SurvivorPlates_Toggle()
	SlashCmdList["SURVIVORPLATES"]("none")
end

function SurvivorPlates_TargetPlate()
	return Settings().targetPlate ~= false
end

function SurvivorPlates_KeysAllowed()
	return Settings().keysAllowed == true
end

function SurvivorPlates_ClickThrough()
	return Settings().clickThrough == true
end

function SurvivorPlates_GetScale()
	return Settings().scale or 1
end

function SurvivorPlates_SetScale(value)
	value = tonumber(value)
	if value then
		Settings().scale = math.max(0.5, math.min(2, math.floor(value * 100 + 0.5) / 100))
		Restyle()
	end
end

-- For Survivor UI's options, its preview: a kind's plate as drawn here, a
-- copy (its size, color, name and share sizes, skull, the rank and file's
-- fade, whether its debuffs go inside), with the art, the face, your
-- target's gold and the inside debuffs' room.
function SurvivorPlates_Look(kind)
	local style = KINDS[kind]
	if not style then
		return nil
	end
	local color, gold = style.color, EDGES.target
	return { width = style.width, height = style.height, name = style.name, share = style.share,
		color = { color[1], color[2], color[3] }, rim = style.rim, skull = style.skull and ART..style.skull,
		skullSize = style.skullSize, fade = kind == "normal" and FADE or 1, inside = INSIDE_KINDS[kind] == true,
		round = ROUND, gold = ART.."PlateGold", ends = END, rimShare = RIM, target = { gold[1], gold[2], gold[3] },
		font = SurvivorUI_FONT or FONT, bump = FONT_BUMP, room = INSIDE_ROOM, debuffSize = DEBUFF_SIZE }
end

-- Survivor UI's Reset this page: the plates as first installed, v3.0.53's
-- defaults, quietly: on; the rank and file off, the elites, guardians,
-- bosses and every friend on; a name on every plate; a target of a kind
-- left out without one; the debuffs inside; clicks through; V and Shift+V
-- ignored; overlapping; the first size. The key stays.
function SurvivorPlates_Defaults()
	local settings = Settings()
	settings.hidden = nil
	local show = settings.show
	show.normal = false
	show.elite, show.guardian, show.boss = true, true, true
	show.pet, show.totem, show.party = true, true, true
	if IsReborn() then
		show.rift = true
		show.goblin = true
	end
	settings.friendsChosen = true
	settings.names = true
	settings.targetPlate = false
	settings.insideDebuffs = nil
	settings.ccMark = nil
	settings.clickThrough = true
	settings.keysAllowed = nil
	settings.scale = 1
	if Layout() then
		settings.layoutSet = true
		SurvivorPlates_SetOverlapping(true)
	end
	ApplyShown()
	Restyle()
end
