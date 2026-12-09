-- Survivor UI - Copyright (C) 2026 jiminee - GPL-3.0
-- Reborn development: jiminee.
-- Unified source: https://github.com/jiminee/survivor-ui-unified
-- Survivor UI - Original spell ranges for the per-class range indicator.
-- Catalog curation by jiminee; underlying spell data remains game data.
-- Source: data/original/spells.json.
-- Spell order and reach values are preserved from Options.lua (2026-11-04).
-- Each spell uses: key, English name, yards, and optional "radius" or "cone".

if SurvivorUI_Standby then return end

SURVIVORUI_ORIGINAL_SPELLS = {
	-- Warrior spells.
	WARRIOR = {
		{ "cleave", "Cleave", 7 },
		{ "whirlwind", "Whirlwind", 8, "radius" },
		{ "thunder_clap", "Thunder Clap", 10, "radius" },
		{ "mortal_strike", "Mortal Strike", 7 },
		{ "execute", "Execute", 10 },
		{ "demo_shout", "Demoralizing Shout", 14, "radius" },
		{ "bloodthirst", "Bloodthirst", 7 },
		{ "rend", "Rend", 8 },
		{ "shield_slam", "Shield Slam", 7 },
		{ "bloodrage", "Bloodrage", 9, "radius" },
	},

	-- Paladin spells.
	PALADIN = {
		{ "consecration", "Consecration", 8, "radius" },
		{ "exorcism", "Exorcism", 25 },
		{ "hammer_of_wrath", "Hammer of Wrath", 28 },
		{ "holy_shock", "Holy Shock", 22 },
		{ "holy_wrath", "Holy Wrath", 12, "radius" },
		{ "judgement", "Judgement", 12 },
		{ "hammer_of_justice", "Hammer of Justice", 12 },
		{ "redemption", "Redemption", 8, "radius" },
	},

	-- Hunter spells.
	HUNTER = {
		{ "auto_shot", "Auto Shot", 32 },
		{ "arcane_shot", "Arcane Shot", 32 },
		{ "multi_shot", "Multi-Shot", 30 },
		{ "serpent_sting", "Serpent Sting", 30 },
		{ "volley", "Volley", 28 },
		{ "kill_command", "Kill Command", 35 },
		{ "concussive_shot", "Concussive Shot", 30 },
		{ "aimed_shot", "Aimed Shot", 35 },
		{ "immolation_trap", "Immolation Trap", 7, "radius" },
		{ "frost_trap", "Frost Trap", 10, "radius" },
		{ "hunters_mark", "Hunter's Mark", 35, "radius" },
	},

	-- Rogue spells.
	ROGUE = {
		{ "sinister_strike", "Sinister Strike", 8 },
		{ "eviscerate", "Eviscerate", 8 },
		{ "blade_flurry", "Blade Flurry", 7, "radius" },
		{ "rupture", "Rupture", 8 },
		{ "kidney_shot", "Kidney Shot", 8 },
		{ "gouge", "Gouge", 8 },
		{ "ghostly_strike", "Ghostly Strike", 8 },
		{ "backstab", "Backstab", 8 },
		{ "seal_fate", "Seal Fate", 8 },
	},

	-- Priest spells.
	PRIEST = {
		{ "smite", "Smite", 28 },
		{ "sw_pain", "Shadow Word: Pain", 28 },
		{ "mind_blast", "Mind Blast", 28 },
		{ "holy_nova", "Holy Nova", 10, "radius" },
		{ "holy_fire", "Holy Fire", 28 },
		{ "mind_flay", "Mind Flay", 16, "cone" },
		{ "psychic_scream", "Psychic Scream", 10, "radius" },
		{ "devouring_plague", "Devouring Plague", 28 },
		{ "lightwell", "Lightwell", 25 },
	},

	-- Shaman spells.
	SHAMAN = {
		{ "lightning_bolt", "Lightning Bolt", 30 },
		{ "chain_lightning", "Chain Lightning", 28 },
		{ "earth_shock", "Earth Shock", 20 },
		{ "flame_shock", "Flame Shock", 20 },
		{ "frost_shock", "Frost Shock", 20 },
		{ "magma_totem", "Magma Totem", 10, "radius" },
		{ "searing_totem", "Searing Totem", 22 },
		{ "fire_nova", "Fire Nova", 12, "radius" },
		{ "stormstrike", "Stormstrike", 10 },
		{ "rockbiter", "Rockbiter Weapon", 10 },
	},

	-- Mage spells.
	MAGE = {
		{ "fireball", "Fireball", 30 },
		{ "frostbolt", "Frostbolt", 30 },
		{ "arcane_missiles", "Arcane Missiles", 28 },
		{ "frost_nova", "Frost Nova", 10, "radius" },
		{ "arcane_explosion", "Arcane Explosion", 9, "radius" },
		{ "blizzard", "Blizzard", 30 },
		{ "flamestrike", "Flamestrike", 30 },
		{ "fire_blast", "Fire Blast", 22 },
		{ "cone_of_cold", "Cone of Cold", 12, "cone" },
		{ "blast_wave", "Blast Wave", 10, "radius" },
		{ "pyroblast", "Pyroblast", 35 },
		{ "polymorph", "Polymorph", 7, "radius" },
	},

	-- Warlock spells.
	WARLOCK = {
		{ "shadow_bolt", "Shadow Bolt", 30 },
		{ "corruption", "Corruption", 30 },
		{ "immolate", "Immolate", 30 },
		{ "curse_of_agony", "Curse of Agony", 30 },
		{ "rain_of_fire", "Rain of Fire", 30 },
		{ "hellfire", "Hellfire", 7, "radius" },
		{ "death_coil", "Death Coil", 25 },
		{ "searing_pain", "Searing Pain", 26 },
		{ "drain_life", "Drain Life", 22 },
		{ "fear", "Fear", 20 },
		{ "soul_fire", "Soulfire", 35 },
	},

	-- Druid spells.
	DRUID = {
		{ "wrath", "Wrath", 30 },
		{ "moonfire", "Moonfire", 30 },
		{ "starfire", "Starfire", 32 },
		{ "hurricane", "Hurricane", 28 },
		{ "insect_swarm", "Insect Swarm", 28 },
		{ "entangling_roots", "Entangling Roots", 25 },
		{ "swipe", "Swipe", 7, "radius" },
		{ "faerie_fire", "Faerie Fire", 8, "radius" },
		{ "shred", "Shred", 7 },
	},
}
