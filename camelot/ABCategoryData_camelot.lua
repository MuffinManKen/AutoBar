local _, AB = ...

local types = AB.types	---@class ABTypes
local code = AB.code	---@class ABCode
local AutoBar = AutoBar
local ABGData = AutoBarGlobalDataObject
local spellIconList = ABGData.spell_icon_list
--local L = AutoBarGlobalDataObject.locale
local ItemsCategory = AB.ItemsCategory
--local MacroTextCategory = AB.MacroTextCategory
local SpellsCategory = AB.SpellsCategory
local PT = LibStub("LibPeriodicTable-3.1")



function AB.InitializeCategories()

	AutoBarCategoryList["Spell.Mount"] = SpellsCategory:new("Spell.Mount", "ability_druid_challangingroar", nil)

	AutoBarCategoryList["Muffin.Poison.Lethal"] = ItemsCategory:new("Muffin.Poison.Lethal", "INV_Misc_Food_95_Grainbread", "Muffin.Poison.Lethal")
	AutoBarCategoryList["Muffin.Poison.Lethal"]:SetTargeted("WEAPON")
	AutoBarCategoryList["Muffin.Poison.Nonlethal"] = ItemsCategory:new("Muffin.Poison.Nonlethal", "INV_Misc_Food_95_Grainbread", "Muffin.Poison.Nonlethal")
	AutoBarCategoryList["Muffin.Poison.Nonlethal"]:SetTargeted("WEAPON")

	-- Only Paladin/Warlock have a "Muffin.Mounts.<Class>" PT set defined right now, so check the
	-- library directly rather than passing a pt_set name with no backing data (AddPTSetToRawList
	-- prints a console warning for an unknown set). Every other class ends up with an empty,
	-- harmless category.
	local class_mount_set = "Muffin.Mounts." .. AutoBar.NiceClass
	AutoBarCategoryList["Muffin.Mounts"] = SpellsCategory:new(
		"Muffin.Mounts", "ability_mount_ridinghorse", nil, nil, PT:GetSetTable(class_mount_set) and class_mount_set)
	AutoBarCategoryList["Muffin.Mounts"]:SetNonCombat(true)

	AutoBarCategoryList["Muffin.Misc.Hearth"] = ItemsCategory:new("Muffin.Misc.Hearth", "INV_Misc_Rune_01", "Muffin.Misc.Hearth")

	-- Untranslated Mage scrolls. They have no use effect of their own: Comprehend Scroll is cast on them.
	AutoBarCategoryList["Muffin.Misc.Decipherable"] = ItemsCategory:new("Muffin.Misc.Decipherable", "INV_Scroll_03", "Muffin.Misc.Decipherable")
	AutoBarCategoryList["Muffin.Misc.Decipherable"]:SetTargeted("Decipher")

	AutoBarCategoryList["Muffin.Misc.MageScroll.General"] = ItemsCategory:new("Muffin.Misc.MageScroll.General", "INV_Scroll_03", "Muffin.Misc.MageScroll.General")
	AutoBarCategoryList["Muffin.Misc.MageScroll.Weapon"] = ItemsCategory:new("Muffin.Misc.MageScroll.Weapon", "INV_Scroll_03", "Muffin.Misc.MageScroll.Weapon")
	AutoBarCategoryList["Muffin.Misc.MageScroll.Weapon"]:SetTargeted("WEAPON")

	AutoBarCategoryList["Muffin.Stones.Soulstone"] = ItemsCategory:new("Muffin.Stones.Soulstone", "INV_Misc_Food_95_Grainbread", "Muffin.Stones.Soulstone")
	AutoBarCategoryList["Muffin.Stones.Soulstone"]:SetTargeted(true)
	AutoBarCategoryList["Muffin.Stones.Firestone"] = ItemsCategory:new("Muffin.Stones.Firestone", "INV_Misc_Food_95_Grainbread", "Muffin.Stones.Firestone")
	AutoBarCategoryList["Muffin.Stones.Firestone"]:SetTargeted("WEAPON")
	AutoBarCategoryList["Muffin.Stones.Spellstone"] = ItemsCategory:new("Muffin.Stones.Spellstone", "INV_Misc_Food_95_Grainbread", "Muffin.Stones.Spellstone")
	AutoBarCategoryList["Muffin.Stones.Spellstone"]:SetTargeted("WEAPON")

	AutoBarCategoryList["Spell.Warlock.Create Healthstone"] = SpellsCategory:new( "Spell.Warlock.Create Healthstone", spellIconList["Create Healthstone"],
	{
		"WARLOCK", code.get_spell_name_by_name("Create Healthstone (Minor)"),
		"WARLOCK", code.get_spell_name_by_name("Create Healthstone (Lesser)"),
		"WARLOCK", code.get_spell_name_by_name("Create Healthstone"),
		"WARLOCK", code.get_spell_name_by_name("Create Healthstone (Greater)"),
		"WARLOCK", code.get_spell_name_by_name("Create Healthstone (Major)"),
	})

	AutoBarCategoryList["Spell.Warlock.Create Firestone"] = SpellsCategory:new( "Spell.Warlock.Create Firestone", spellIconList["Create Healthstone"],
	{
		"WARLOCK", code.get_spell_name_by_name("Create Firestone"),
	})

	AutoBarCategoryList["Spell.Warlock.Create Spellstone"] = SpellsCategory:new( "Spell.Warlock.Create Spellstone", spellIconList["Create Spellstone"],
	{
		"WARLOCK", code.get_spell_name_by_name("Create Spellstone"),
	})

	AutoBarCategoryList["Spell.Warlock.Create Soulstone"] = SpellsCategory:new( "Spell.Warlock.Create Soulstone", spellIconList["Create Soulstone"],
	{
		"WARLOCK", code.get_spell_name_by_name("Create Soulstone (Minor)"),
		"WARLOCK", code.get_spell_name_by_name("Create Soulstone (Lesser)"),
		"WARLOCK", code.get_spell_name_by_name("Create Soulstone"),
		"WARLOCK", code.get_spell_name_by_name("Create Soulstone (Greater)"),
		"WARLOCK", code.get_spell_name_by_name("Create Soulstone (Major)"),
	})

	AutoBarCategoryList["Spell.Mage.Create Manastone"] = SpellsCategory:new( "Spell.Mage.Create Manastone", spellIconList["Conjure Mana Jade"],
	{
		"MAGE", code.get_spell_name_by_name("Conjure Mana Jade"),
		"MAGE", code.get_spell_name_by_name("Conjure Mana Ruby"),
		"MAGE", code.get_spell_name_by_name("Conjure Mana Agate"),
		"MAGE", code.get_spell_name_by_name("Conjure Mana Citrine"),
	})


	AutoBarCategoryList["Spell.Mage.Comprehend Scroll"] = SpellsCategory:new("Spell.Mage.Comprehend Scroll", spellIconList["Comprehend Scroll"], {
		"MAGE", code.get_spell_name_by_name("Comprehend Scroll"),
	})

	AutoBarCategoryList["Spell.Mage.Conjure Food"] = SpellsCategory:new( "Spell.Mage.Conjure Food", spellIconList["Conjure Refreshment"], {
		"MAGE", code.get_spell_name_by_name("Conjure Food"),
	})

	AutoBarCategoryList["Spell.Mage.Conjure Water"] = SpellsCategory:new("Spell.Mage.Conjure Water", spellIconList["Conjure Refreshment"], {
		"MAGE", code.get_spell_name_by_name("Conjure Water"),
	})

	AutoBarCategoryList["Consumable.Food.Conjure"] = SpellsCategory:new("Consumable.Food.Conjure", spellIconList["Conjure Refreshment"], {
--			"MAGE", code.get_spell_name_by_name("Conjure Refreshment"),
			})


	AutoBarCategoryList["Spell.Stealth"] = SpellsCategory:new("Spell.Stealth", spellIconList["Stealth"],
	{
		"DRUID", code.get_spell_name_by_name("Prowl"),
		"ROGUE", code.get_spell_name_by_name("Stealth"),	--y
		"*", code.get_spell_name_by_name("Shadowmeld"),	--y
	})

	AutoBarCategoryList["Spell.Aspect"] = SpellsCategory:new("Spell.Aspect", spellIconList["Aspect of the Cheetah"],
	{
		"HUNTER", code.get_spell_name_by_name("Aspect of the Cheetah"),
		"HUNTER", code.get_spell_name_by_name("Aspect of the Hawk"),
		"HUNTER", code.get_spell_name_by_name("Aspect of the Monkey"),
		"HUNTER", code.get_spell_name_by_name("Aspect of the Wild"),
		"HUNTER", code.get_spell_name_by_name("Aspect of the Pack"),
		"HUNTER", code.get_spell_name_by_name("Aspect of the Beast"),
		"HUNTER", code.get_spell_name_by_name("Aspect of the Viper"),
	})

	AutoBarCategoryList["Spell.Class.Buff"] = SpellsCategory:new( "Spell.Class.Buff", spellIconList["Barkskin"],
	{
		"MAGE", code.get_spell_name_by_name("Slow Fall"),
		"MAGE", code.get_spell_name_by_name("Arcane Intellect"),
		"MAGE", code.get_spell_name_by_name("Arcane Brilliance"),
		"MAGE", code.get_spell_name_by_name("Amplify Magic"),
		"MAGE", code.get_spell_name_by_name("Dampen Magic"),
		"DRUID", code.get_spell_name_by_name("Mark of the Wild"),
		"DRUID", code.get_spell_name_by_name("Gift of the Wild"),
		"DRUID", code.get_spell_name_by_name("Thorns"),
		"PALADIN", code.get_spell_name_by_name("Blessing of Might"),
		"PALADIN", code.get_spell_name_by_name("Blessing of Protection"),
		"PALADIN", code.get_spell_name_by_name("Blessing of Sacrifice"),
		"PALADIN", code.get_spell_name_by_name("Greater Blessing of Kings"),
		"PALADIN", code.get_spell_name_by_name("Greater Blessing of Wisdom"),
		"PRIEST", code.get_spell_name_by_name("Power Word: Fortitude");
		"PRIEST", code.get_spell_name_by_name("Inner Fire");
		"PRIEST", code.get_spell_name_by_name("Shadow Protection");
		"PRIEST", code.get_spell_name_by_name("Prayer of Fortitude");
		"PRIEST", code.get_spell_name_by_name("Prayer of Shadow Protection");
		"PRIEST", code.get_spell_name_by_name("Prayer of Spirit");
		"PRIEST", code.get_spell_name_by_name("Levitate");
		"PRIEST", code.get_spell_name_by_name("Divine Spirit");
		"SHAMAN", code.get_spell_name_by_name("Water Breathing"),
		"SHAMAN", code.get_spell_name_by_name("Water Walking"),
		"SHAMAN", code.get_spell_name_by_name("Spirit of the Alpha"),
		"WARLOCK", code.get_spell_name_by_name("Detect Invisibility"),
		"WARLOCK", code.get_spell_name_by_name("Detect Lesser Invisibility"),
		"WARLOCK", code.get_spell_name_by_name("Detect Greater Invisibility"),
		"WARLOCK", code.get_spell_name_by_name("Unending Breath"),
		"WARRIOR", code.get_spell_name_by_name("Battle Shout"),
		"WARRIOR", code.get_spell_name_by_name("Commanding Shout"),
		"WARRIOR", code.get_spell_name_by_name("Vigilance"),
	})

	AutoBarCategoryList["Spell.Class.Pet"] = SpellsCategory:new( "Spell.Class.Pet", spellIconList["Call Pet 1"],
	{
		"HUNTER", code.get_spell_name_by_name("Call Pet"),
		"WARLOCK", code.get_spell_name_by_name("Eye of Kilrogg"),
		"WARLOCK", code.get_spell_name_by_name("Summon Infernal"),
		"WARLOCK", code.get_spell_name_by_name("Summon Felguard"),
		"WARLOCK", code.get_spell_name_by_name("Summon Felhunter"),
		"WARLOCK", code.get_spell_name_by_name("Summon Imp"),
		"WARLOCK", code.get_spell_name_by_name("Summon Incubus"),
		"WARLOCK", code.get_spell_name_by_name("Summon Succubus"),
		"WARLOCK", code.get_spell_name_by_name("Summon Voidwalker"),
	})



	AutoBarCategoryList["Spell.Class.Pets2"] = SpellsCategory:new( "Spell.Class.Pets2", spellIconList["Call Pet 1"],
	{
		"HUNTER", code.get_spell_name_by_name("Bestial Wrath"),
		"HUNTER", code.get_spell_name_by_name("Mend Pet"),
		"HUNTER", code.get_spell_name_by_name("Intimidation"),
	})

	--Misc pet abilities
	AutoBarCategoryList["Spell.Class.Pets3"] = SpellsCategory:new(	"Spell.Class.Pets3", spellIconList["Feed Pet"],
	{
		"HUNTER", code.get_spell_name_by_name("Dismiss Pet"),
		"HUNTER", code.get_spell_name_by_name("Eagle Eye"),
		"HUNTER", code.get_spell_name_by_name("Feed Pet"),
		"HUNTER", code.get_spell_name_by_name("Revive Pet"),
		"HUNTER", code.get_spell_name_by_name("Tame Beast"),
		"HUNTER", code.get_spell_name_by_name("Beast Lore"),
	})

	AutoBarCategoryList["Spell.Rogue.Pick Lock"] = SpellsCategory:new("Spell.Rogue.Pick Lock", spellIconList["Feed Pet"],
	{
		"ROGUE", code.get_spell_name_by_name("Pick Lock"),
	})

	AutoBarCategoryList["Spell.Portals"] = SpellsCategory:new( "Spell.Portals", "spell_arcane_portalironforge", nil,
	{
		"DRUID", code.get_spell_name_by_name("Teleport: Moonglade"), code.get_spell_name_by_name("Teleport: Moonglade"),
		"MAGE", code.get_spell_name_by_name("Teleport: Undercity"), code.get_spell_name_by_name("Portal: Undercity"),
		"MAGE", code.get_spell_name_by_name("Teleport: Thunder Bluff"), code.get_spell_name_by_name("Portal: Thunder Bluff"),
		"MAGE", code.get_spell_name_by_name("Teleport: Stormwind"), code.get_spell_name_by_name("Portal: Stormwind"),
		"MAGE", code.get_spell_name_by_name("Teleport: Darnassus"), code.get_spell_name_by_name("Portal: Darnassus"),
		"MAGE", code.get_spell_name_by_name("Teleport: Ironforge"), code.get_spell_name_by_name("Portal: Ironforge"),
		"MAGE", code.get_spell_name_by_name("Teleport: Orgrimmar"), code.get_spell_name_by_name("Portal: Orgrimmar"),
		"SHAMAN", code.get_spell_name_by_name("Astral Recall"), code.get_spell_name_by_name("Astral Recall"),
		"WARLOCK", code.get_spell_name_by_name("Ritual of Summoning"), code.get_spell_name_by_name("Portal of Summoning"),
		"WARLOCK", code.get_spell_name_by_name("Portal of Summoning"), code.get_spell_name_by_name("Ritual of Summoning"),
	})


	AutoBarCategoryList["Spell.Shields"] = SpellsCategory:new( "Spell.Shields", spellIconList["Ice Barrier"], nil,
	{
		"DRUID", 		code.get_spell_name_by_name("Barkskin"), 	code.get_spell_name_by_name("Barkskin"),
		"MAGE", 		code.get_spell_name_by_name("Frost Armor"), code.get_spell_name_by_name("Ice Barrier"),
		"MAGE", 		code.get_spell_name_by_name("Ice Armor"), code.get_spell_name_by_name("Ice Barrier"),
		"MAGE", 		code.get_spell_name_by_name("Mage Armor"), code.get_spell_name_by_name("Ice Barrier"),
		"MAGE", 		code.get_spell_name_by_name("Molten Armor"), code.get_spell_name_by_name("Ice Barrier"),
		"MAGE",			code.get_spell_name_by_name("Frost Ward"), code.get_spell_name_by_name("Ice Barrier"),
		"MAGE", 		code.get_spell_name_by_name("Fire Ward"), code.get_spell_name_by_name("Ice Barrier"),
		"MAGE", 		code.get_spell_name_by_name("Ice Barrier"), code.get_spell_name_by_name("Ice Barrier"),
		"PALADIN", 		code.get_spell_name_by_name("Divine Protection"), code.get_spell_name_by_name("Divine Shield"),
		"PALADIN", 		code.get_spell_name_by_name("Divine Shield"), code.get_spell_name_by_name("Divine Protection"),
		"PRIEST", 		code.get_spell_name_by_name("Power Word: Shield"), code.get_spell_name_by_name("Power Word: Shield"),
		"ROGUE", 		code.get_spell_name_by_name("Evasion"), 		code.get_spell_name_by_name("Evasion"),
		"SHAMAN", 		code.get_spell_name_by_name("Lightning Shield"),		code.get_spell_name_by_name("Earth Shield"),
		"SHAMAN", 		code.get_spell_name_by_name("Earth Shield"),		code.get_spell_name_by_name("Lightning Shield"),
		"SHAMAN", 		code.get_spell_name_by_name("Water Shield"),		code.get_spell_name_by_name("Lightning Shield"),
		"WARRIOR", 		code.get_spell_name_by_name("Shield Block"), code.get_spell_name_by_name("Shield Wall"),
		"WARRIOR", 		code.get_spell_name_by_name("Shield Wall"), code.get_spell_name_by_name("Shield Block"),
		"WARLOCK", code.get_spell_name_by_name("Demon Skin"),  code.get_spell_name_by_name("Shadow Ward"),
		"WARLOCK", code.get_spell_name_by_name("Demon Armor"), code.get_spell_name_by_name("Shadow Ward"),
		"WARLOCK", code.get_spell_name_by_name("Shadow Ward"), code.get_spell_name_by_name("Shadow Ward"),
		"WARLOCK", code.get_spell_name_by_name("Fel Armor"), code.get_spell_name_by_name("Shadow Ward"),
	})

	AutoBarCategoryList["Spell.Stance"] = SpellsCategory:new( "Spell.Stance", spellIconList["Defensive Stance"], {
		"DRUID", code.get_spell_name_by_name("Bear Form"),
		"DRUID", code.get_spell_name_by_name("Dire Bear Form"),
		"DRUID", code.get_spell_name_by_name("Cat Form"),
		"DRUID", code.get_spell_name_by_name("Aquatic Form"),
		"DRUID", code.get_spell_name_by_name("Moonkin Form"),
		"DRUID", code.get_spell_name_by_name("Tree Form"),
		"DRUID", code.get_spell_name_by_name("Travel Form"),
		"PALADIN", code.get_spell_name_by_name("Devotion Aura"),
		"PALADIN", code.get_spell_name_by_name("Retribution Aura"),
		"PALADIN", code.get_spell_name_by_name("Concentration Aura"),
		"PALADIN", code.get_spell_name_by_name("Fire Resistance Aura"),
		"PALADIN", code.get_spell_name_by_name("Frost Resistance Aura"),
		"PALADIN", code.get_spell_name_by_name("Sanctity Aura"),
		"PALADIN", code.get_spell_name_by_name("Shadow Resistance Aura"),
		"WARRIOR", code.get_spell_name_by_name("Defensive Stance"),
		"WARRIOR", code.get_spell_name_by_name("Battle Stance"),
		"WARRIOR", code.get_spell_name_by_name("Berserker Stance"),
		"WARRIOR", code.get_spell_name_by_name("Gladiator Stance"),
	})

	AutoBarCategoryList["Spell.Seal"] = SpellsCategory:new( "Spell.Seal", spellIconList["Seal of the Crusader"], {
		"PALADIN", code.get_spell_name_by_name("Seal of Command"),
		"PALADIN", code.get_spell_name_by_name("Seal of Justice"),
		"PALADIN", code.get_spell_name_by_name("Seal of Light"),
		"PALADIN", code.get_spell_name_by_name("Seal of Righteousness"),
		"PALADIN", code.get_spell_name_by_name("Seal of the Crusader"),
		"PALADIN", code.get_spell_name_by_name("Seal of Wisdom"),
	})

	AutoBarCategoryList["Spell.Totem.Earth"] = SpellsCategory:new("Spell.Totem.Earth", spellIconList["Earthgrab Totem"],
	{
		"SHAMAN", code.get_spell_name_by_name("Earthbind Totem"),
		"SHAMAN", code.get_spell_name_by_name("Stoneclaw Totem"),
		"SHAMAN", code.get_spell_name_by_name("Stoneskin Totem"),
		"SHAMAN", code.get_spell_name_by_name("Strength of Earth Totem"),
		"SHAMAN", code.get_spell_name_by_name("Tremor Totem");
	})


	AutoBarCategoryList["Spell.Totem.Air"] = SpellsCategory:new("Spell.Totem.Air", spellIconList["Wind Rush Totem"],
	{
		"SHAMAN", code.get_spell_name_by_name("Grace of Air Totem");
		"SHAMAN", code.get_spell_name_by_name("Grounding Totem");
		"SHAMAN", code.get_spell_name_by_name("Nature Resistance Totem");
		"SHAMAN", code.get_spell_name_by_name("Sentry Totem");
		"SHAMAN", code.get_spell_name_by_name("Windfury Totem");
		"SHAMAN", code.get_spell_name_by_name("Windwall Totem");
	})

	AutoBarCategoryList["Spell.Totem.Fire"] = SpellsCategory:new("Spell.Totem.Fire", spellIconList["Liquid Magma Totem"],
	{
		"SHAMAN", code.get_spell_name_by_name("Flametongue Totem");
		"SHAMAN", code.get_spell_name_by_name("Frost Resistance Totem");
		"SHAMAN", code.get_spell_name_by_name("Magma Totem");
		"SHAMAN", code.get_spell_name_by_name("Searing Totem");
	})

	AutoBarCategoryList["Spell.Totem.Water"] = SpellsCategory:new("Spell.Totem.Water", spellIconList["Healing Stream Totem"],
	{
		"SHAMAN", code.get_spell_name_by_name("Disease Cleansing Totem");
		"SHAMAN", code.get_spell_name_by_name("Fire Resistance Totem");
		"SHAMAN", code.get_spell_name_by_name("Healing Stream Totem");
		"SHAMAN", code.get_spell_name_by_name("Mana Spring Totem");
		"SHAMAN", code.get_spell_name_by_name("Mana Tide Totem");
		"SHAMAN", code.get_spell_name_by_name("Poison Cleansing Totem");
	})


	AutoBarCategoryList["Spell.Buff.Weapon"] = SpellsCategory:new("Spell.Buff.Weapon", spellIconList["Deadly Poison"],
	{
		"SHAMAN", code.get_spell_name_by_name("Flametongue Weapon"),
		"SHAMAN", code.get_spell_name_by_name("Frostbrand Weapon"),
		"SHAMAN", code.get_spell_name_by_name("Rockbiter Weapon"),
		"SHAMAN", code.get_spell_name_by_name("Windfury Weapon"),
	})

	AutoBarCategoryList["Spell.Crafting"] = SpellsCategory:new( "Spell.Crafting", spellIconList["First Aid"],
	{
		"*", code.get_spell_name_by_name("Alchemy"),
		"*", code.get_spell_name_by_name("Basic Campfire"),
		"*", code.get_spell_name_by_name("Blacksmithing"),
		"*", code.get_spell_name_by_name("Cooking"),
		"*", code.get_spell_name_by_name("Disenchant"),
		"*", code.get_spell_name_by_name("Enchanting"),
		"*", code.get_spell_name_by_name("Engineering"),
		"*", code.get_spell_name_by_name("First Aid"),
		"*", code.get_spell_name_by_name("Leatherworking"),
		"*", code.get_spell_name_by_name("Tanning"),
		"*", code.get_spell_name_by_name("Smelting"),
		"*", code.get_spell_name_by_name("Tailoring"),
	})

	AutoBarCategoryList["Spell.Debuff.Multiple"] = SpellsCategory:new("Spell.Debuff.Multiple", spellIconList["Slow"],
	{
		"DRUID",		code.get_spell_name_by_name("Demoralizing Roar"),
		"WARRIOR",		code.get_spell_name_by_name("Demoralizing Shout"),
		"WARRIOR",		code.get_spell_name_by_name("Thunder Clap"),
	})

	AutoBarCategoryList["Spell.Debuff.Single"] = SpellsCategory:new("Spell.Debuff.Single", spellIconList["Slow"],
	{
		"HUNTER", code.get_spell_name_by_name("Concussive Shot"),
		"HUNTER", code.get_spell_name_by_name("Wing Clip"),
		"SHAMAN", code.get_spell_name_by_name("Frost Shock"),
		"WARLOCK", code.get_spell_name_by_name("Curse of Tongues"),
		"WARLOCK", code.get_spell_name_by_name("Curse of Recklessness"),
		"WARLOCK", code.get_spell_name_by_name("Curse of the Elements"),
		"WARLOCK", code.get_spell_name_by_name("Curse of Weakness"),
	})


	AutoBarCategoryList["Spell.Fishing"] = SpellsCategory:new("Spell.Fishing", spellIconList["Fishing"],
	{
		"*", code.get_spell_name_by_name("Fishing"),
	})


	AutoBarCategoryList["Spell.Track"] = SpellsCategory:new( "Spell.Track", spellIconList["Track Beasts"],
	{
		"HUNTER", code.get_spell_name_by_name("Track Humanoids"),
		"HUNTER", code.get_spell_name_by_name("Track Undead"),
		"HUNTER", code.get_spell_name_by_name("Track Beasts"),
		"HUNTER", code.get_spell_name_by_name("Track Hidden"),
		"HUNTER", code.get_spell_name_by_name("Track Elementals"),
		"HUNTER", code.get_spell_name_by_name("Track Demons"),
		"HUNTER", code.get_spell_name_by_name("Track Dragonkin"),
		"HUNTER", code.get_spell_name_by_name("Track Giants"),
		"PALADIN", code.get_spell_name_by_name("Sense Undead"),
		"WARLOCK", code.get_spell_name_by_name("Sense Demons"),

		"*", code.get_spell_name_by_name("Find Minerals"),
		"*", code.get_spell_name_by_name("Find Herbs"),
		"*", code.get_spell_name_by_name("Find Treasure"),
	})

	AutoBarCategoryList["Spell.Trap"] = SpellsCategory:new( "Spell.Trap", spellIconList["Explosive Trap"],
	{
		"HUNTER", code.get_spell_name_by_name("Explosive Trap"),
		"HUNTER", code.get_spell_name_by_name("Freezing Trap"),
		"HUNTER", code.get_spell_name_by_name("Frost Trap"),
		"HUNTER", code.get_spell_name_by_name("Immolation Trap"),
		"ROGUE",  code.get_spell_name_by_name("Disarm Trap"),
	})


	AutoBarCategoryList["Misc.Mount.Summoned"] = SpellsCategory:new( "Misc.Mount.Summoned", spellIconList["Summon Dreadsteed"],
	{
		"SHAMAN", code.get_spell_name_by_name("Ghost Wolf"),
	})
	AutoBarCategoryList["Misc.Mount.Summoned"]:SetNonCombat(true)


	AutoBarCategoryList["Spell.Charge"] = SpellsCategory:new( "Spell.Charge", spellIconList["Charge"],
	{
		"DRUID", code.get_spell_name_by_name("Feral Charge"),
		"DRUID", code.get_spell_name_by_name("Skull Bash"),
		"ROGUE", code.get_spell_name_by_name("Sprint"),
		"WARRIOR", code.get_spell_name_by_name("Charge"),
		"WARRIOR", code.get_spell_name_by_name("Intercept"),
	})

	AutoBarCategoryList["Spell.ER"] = SpellsCategory:new( "Spell.ER", spellIconList["Charge"],
	{
		"DRUID", code.get_spell_name_by_name("Berserk"),
		"DRUID", code.get_spell_name_by_name("Frenzied Regeneration"),
		"DRUID", code.get_spell_name_by_name("Survival Instincts"),
		"HUNTER", code.get_spell_name_by_name("Feign Death"),
		"HUNTER", code.get_spell_name_by_name("Disengage"),
		"MAGE", code.get_spell_name_by_name("Ice Block"),
		"PALADIN", code.get_spell_name_by_name("Lay on Hands"),
		"ROGUE", code.get_spell_name_by_name("Vanish"),
		"WARRIOR", code.get_spell_name_by_name("Berserker Rage"),
		"WARRIOR", code.get_spell_name_by_name("Last Stand"),
	})

	AutoBarCategoryList["Spell.Interrupt"] = SpellsCategory:new( "Spell.Interrupt", spellIconList["Charge"],
	{
		"MAGE", code.get_spell_name_by_name("Counterspell"),
		"ROGUE", code.get_spell_name_by_name("Kick"),
		"SHAMAN", code.get_spell_name_by_name("Earth Shock"),
	})

	AutoBarCategoryList["Spell.CatForm"] = SpellsCategory:new( "Spell.CatForm", spellIconList["Charge"],
	{
		"DRUID", code.get_spell_name_by_name("Cat Form"),
	})

	AutoBarCategoryList["Spell.BearForm"] = SpellsCategory:new( "Spell.BearForm", spellIconList["Charge"],
	{
		"DRUID", code.get_spell_name_by_name("Bear Form"),
		"DRUID", code.get_spell_name_by_name("Dire Bear Form"),
	})

	AutoBarCategoryList["Spell.MoonkinForm"] = SpellsCategory:new( "Spell.MoonkinForm", spellIconList["Charge"],
	{
		"DRUID", code.get_spell_name_by_name("Moonkin Form"),
	})

	AutoBarCategoryList["Spell.AquaticForm"] = SpellsCategory:new( "Spell.MoonkinForm", spellIconList["Charge"],
	{
		"DRUID", code.get_spell_name_by_name("Aquatic Form"),
	})

	AutoBarCategoryList["Spell.TreeForm"] = SpellsCategory:new( "Spell.TreeForm", spellIconList["Charge"],
	{
		"DRUID", code.get_spell_name_by_name("Tree Form"),
	})

	AutoBarCategoryList["Spell.Travel"] = SpellsCategory:new( "Spell.Travel", spellIconList["Charge"],
	{
		"DRUID", code.get_spell_name_by_name("Travel Form"),
		"SHAMAN", code.get_spell_name_by_name("Ghost Wolf"),
	})

end

