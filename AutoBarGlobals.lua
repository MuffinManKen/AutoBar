
-- Separate tables for code and data. Splitting the code off from the data makes it easier to inspect data objects.
-- The names are verbose to reduce likelihood of conflict with another addon


local _
local ADDON_NAME = select(1, ...)	---@type string
local AB = select(2, ...)

local code = {}	---@class ABCode
AB.code = code

local types = {}	---@class ABTypes
AB.types = types


local print, select, ipairs, tostring, pairs, tonumber, string, next = print, select, ipairs, tostring, pairs, tonumber, string, next

---@diagnostic disable-next-line: assign-type-mismatch
AB.LibKeyBound = LibStub("LibKeyBound-1.0")	---@type LibKeyBound

---@diagnostic disable-next-line: assign-type-mismatch
AB.LibMMStickyFrames = LibStub("LibMMStickyFrames-2.0") ---@type LibMMStickyFrames



AutoBar = {	---@class AutoBar
	warning_log = {},
	inWorld = false,
	inCombat = nil,		-- For item use restrictions
	inBG = false,		-- For battleground only items
	initialized = false,

-- List of Bars for the current user
	barList = {}, ---@type table<string, Bar>

-- List of barKey = barDB (the correct DB to use between char, class or account)
	barButtonsDBList = {},
	barLayoutDBList = {},
	barPositionDBList = {},

	-- List of Bar Names
	barValidateList = {},

-- List of buttonKey = buttonDB (the correct DB to use between char, class or account)
	buttonDBList = {},

-- List of buttonKey for Buttons not currently placed on a Bar
	unplacedButtonList = {},

-- List of buttonName = AutoBarButton
	buttonList = {},

-- List of buttonName = AutoBarButton for disabled buttons
	buttonListDisabled = {},

	visibility_driver_string = "[vehicleui] hide; [petbattle] hide; [possessbar] hide; show",
}

---@param p_table table
---@return boolean
function code.is_table_empty(p_table)
	return next(p_table) == nil
end

---@param p_list table
---@return table
function code.make_set(p_list)
   local set = {}
   for _, l in ipairs(p_list) do set[l] = true end
   return set
end


---@param p_class_name string
---@return boolean
function code.class_uses_mana(p_class_name)

	return AutoBarGlobalDataObject.set_mana_users[p_class_name]

end

--[[ function code.class_in_list(p_class_name, ...)
	local list = {...}

	for _i, v in ipairs(list) do
		if (p_class_name == v) then
			return true;
		end
	end

	return false;

end ]]


-- All global data will be a child of this table
AutoBarGlobalDataObject = {
	TYPE_MACRO_TEXT = 1,
	TYPE_TOY = 2,
	TYPE_BATTLE_PET = 3,

	locale = {},

	timing = {},

	profile = {},

	game_name = C_AddOns.GetAddOnMetadata(ADDON_NAME, "X-Game"),

	is_mainline_wow = (WOW_PROJECT_ID == WOW_PROJECT_MAINLINE) and (LE_EXPANSION_LEVEL_CURRENT ~= LE_EXPANSION_CLASSIC),
	is_vanilla_wow = (WOW_PROJECT_ID == WOW_PROJECT_CLASSIC),
	is_bcc_wow = (WOW_PROJECT_ID == WOW_PROJECT_BURNING_CRUSADE_CLASSIC),
	is_wrath_wow = (WOW_PROJECT_ID == WOW_PROJECT_WRATH_CLASSIC),
	is_mop_wow = (WOW_PROJECT_ID == WOW_PROJECT_MISTS_CLASSIC),


	default_button_width = 36,
	default_button_height = 36,

	MAX_BAG_SLOTS = Constants.InventoryConstants.NumBagSlots + (Constants.InventoryConstants.NumReagentBagSlots or 0)
}
AutoBarGlobalDataObject.is_forever_wow = (AutoBarGlobalDataObject.game_name == "Camelot")
AutoBarGlobalDataObject.are_mounts_spells = (AutoBarGlobalDataObject.is_forever_wow or AutoBarGlobalDataObject.is_mainline_wow)

-- AutoBar's own project identifiers, resolved from the client-native "X-Game" TOC template
-- variable ([Game], substituted by the client itself -- see the TOC files' "## X-Game: [Game]"
-- line). Used by CLASS_BUTTON_MAP (AutoBarDB.lua) instead of comparing against WOW_PROJECT_ID
-- directly, so a ruleset like Forever (which shares WOW_PROJECT_MAINLINE with true retail but
-- doesn't necessarily have the same abilities) gets its own distinct identity rather than being
-- silently bucketed with mainline.
AutoBarGlobalDataObject.PROJECT = {
	MAINLINE = "mainline",
	VANILLA = "vanilla",
	FOREVER = "forever",
	BCC = "bcc",
	WRATH = "wrath",
	CATA = "cata",
	MOP = "mop",
}

do
	local PROJECT = AutoBarGlobalDataObject.PROJECT
	-- [Game] expands to one of: Standard, Vanilla, Camelot, TBC, Wrath, Cata, Mists,
	-- Plunderstorm, WoWLabs, WoWHack (added in client patch 11.1.5).
	local GAME_NAME_TO_PROJECT = {
		Standard = PROJECT.MAINLINE,
		Vanilla = PROJECT.VANILLA,
		Camelot = PROJECT.FOREVER,
		TBC = PROJECT.BCC,
		Wrath = PROJECT.WRATH,
		Cata = PROJECT.CATA,
		Mists = PROJECT.MOP,
	}
	AutoBarGlobalDataObject.project_id = GAME_NAME_TO_PROJECT[AutoBarGlobalDataObject.game_name]
end

-- A built-in button (buttonDB.custom ~= true) whose AutoBar.Class[buttonDB.buttonClass] isn't
-- registered on this client is considered deprecated for this client (whether because the
-- feature doesn't apply here, or because of a bug). It's removed automatically once its class
-- has been missing for this many consecutive logins -- see AutoBar:InitializeDefaults in
-- AutoBarDB.lua. Kept here so the threshold is easy to find and tweak.
AutoBarGlobalDataObject.DEPRECATED_BUTTON_LOGIN_THRESHOLD = 3

local ver_string = GetBuildInfo()
local api_version_temp = strsplittable(".", ver_string)
AutoBarGlobalDataObject.API_VERSION = tonumber(api_version_temp[1])
AutoBarGlobalDataObject.API_SUBVERSION = tonumber(api_version_temp[2])

if(AutoBarGlobalDataObject.is_mainline_wow or AutoBarGlobalDataObject.is_forever_wow) then	-- Dragonflight+
	AutoBarGlobalDataObject.default_button_width = 45
	AutoBarGlobalDataObject.default_button_height = 45
end


-- List of [spellName] = <GetSpellInfo Name>
AutoBarGlobalDataObject.spell_name_list = {}
-- List of [spellName] = <GetSpellInfo Icon>
AutoBarGlobalDataObject.spell_icon_list = {}

AutoBarGlobalDataObject.set_mana_users = code.make_set{"DRUID", "EVOKER", "HUNTER", "MAGE", "MONK", "PRIEST", "PALADIN", "SHAMAN", "WARLOCK"}

AutoBarGlobalDataObject.TickScheduler =
{
	ResetSearch = 1,
	UpdateCategoriesID = 2,
	UpdateSpellsID = 3,
	UpdateObjectsID = 4,
	UpdateItemsID = 5,
	UpdateAttributesID = 6,
	UpdateActiveID = 7,
	UpdateButtonsID = 8,
	UpdateCompleteID = 9,

	BehaveTicker = 1,	-- Called by the ticker, so you may return the next step to be run rather than doing it immediately

	FullScanItemsFlag = true,

	ScheduledUpdate = nil,

	OtherStickyFrames = {
		"GridLayoutFrame",
		"Grid2LayoutFrame",
		"MicroMenu",
		"MainActionBar",
		"MultiBarBottomLeft",
		"StanceBar",
		"MultiBarBottomRight",
		"MultiBar5",
		"MultiBar6",
		"MultiBar7",
		"MultiBarLeft",
		"MultiBarRight",
	}
}




---@param o any
---@param p_max_depth number|nil
---@return string
function code.Dump(o, p_max_depth)
	local depth = p_max_depth or 5
	if type(o) == 'table' and (depth >= 1)  then
		depth = depth - 1
		local s = '{ '
		for k,v in pairs(o) do
			if type(k) ~= 'number' then
				k = '"'..k..'"'
			end
			s = s .. '['..k..'] = ' .. code.Dump(v, depth) .. ','
		end
		return s .. '} '
	else
		return tostring(o)
	end
end


---@param p_1 any
---@param p_2 any
---@return any
function code.NVL(p_1, p_2)
	if(p_1 ~= nil) then
		return p_1
	end

	return p_2
end

local function table_pack(...)
  return { n = select("#", ...), ... }
end

function code.log_warning(...)

	local message = "";
	local args = table_pack(...)
	for i=1,args.n do
		message = message .. tostring(args[i]) .. " "
	end
	table.insert(AutoBar.warning_log, message)

end

function code.get_warning_log_string()

	return table.concat(AutoBar.warning_log, "\n")

end


---@param p_toy_id number
---@return string
function code.ToyGUID(p_toy_id)

	local l = 7 - string.len(p_toy_id);
	local guid = "toy:" .. string.rep("0", l) .. p_toy_id;

	return guid;
end

--[[ function AB.BPetGUID(p_bpet_id)

	local guid = "bpet:" .. p_bpet_id;

	return guid;
end ]]

local macro_text_guid_index = 0;
function code.MacroTextGUID(_p_macro_text)	--TODO: We're not using the text?

	macro_text_guid_index = macro_text_guid_index + 1
	local guid = "macrotext:" .. macro_text_guid_index;

	return guid;
end



--TODO: Memoize? How often is this called?
function code.GetIconForToyID(p_toy_id)
	local item_id = tonumber(p_toy_id)	--TODO: Is this needed?

	if(not item_id) then
		return nil
	end

	local _, _, texture =  C_ToyBox.GetToyInfo(item_id)

	if(texture == nil) then
		texture = code.GetIconForItemID(item_id);
	end

	return texture;
end

--TODO: Memoize? How often is this called?
function code.GetIconForItemID(p_item_id)	--TODO: Calls into this seem to always tonumber, is that necessary?

	local i_texture = select(10, code.GetItemInfo(p_item_id))

---@diagnostic disable-next-line: deprecated
	local ii_texture = GetItemInfoInstant and select(5, GetItemInfoInstant(p_item_id))

	return ii_texture or i_texture;
end

--TODO: Document what this is for
function code.GetValidatedName(p_name)
	local name = p_name:gsub("%.", "")
	name = name:gsub("\"", "")
	name = name:gsub(" ", "")
	return name
end


-- local usable_items_override_set = code.make_set{
-- 122484,	--Blackrock foundry spoils
-- 71715,	--A Treatise on Strategy
-- 113258,  --Blingtron 5000 Gift package
-- 132892,  --Blingtron 6000 Gift package

-- 150924, -- Greater Tribute of the Broken Isles

-- 118529, -- Cache of Highmaul Treasures
-- }

--local is_usable_item_cache = {}

--TODO: It would be nice to get this working, but IsUsableItem seems useless
function code.IsUsableItem(p_item_id)

	if(p_item_id == nil) then
		return nil;
	end

	return true;

--	local is_usable, not_enough_mana = IsUsableItem(p_item_id);

--	is_usable_item_cache[p_item_id] = is_usable or is_usable_item_cache[p_item_id] or usable_items_override_set[p_item_id];

--	return is_usable_item_cache[p_item_id], not_enough_mana;
end

function code.ClearNormalTexture(p_frame)
	if (p_frame.ClearNormalTexture) then
		p_frame:ClearNormalTexture()
	else
		p_frame:SetNormalTexture(nil)
	end
end


local pending_spell_cache = {}

-- Queues a spell for resolution by code.resolve_spell_cache(). Deferred rather than resolved
-- immediately because this is called from hundreds of bare top-level statements across every
-- CachedSpellData_*.lua file at file-load time -- well before the world/character state (and
-- especially newly-added spells) has necessarily settled.
---@param p_spell_id number
---@param p_spell_name string
function code.cache_spell_data(p_spell_id, p_spell_name)
	pending_spell_cache[#pending_spell_cache + 1] = {p_spell_id, p_spell_name}
end

-- Resolves every spell queued by code.cache_spell_data(). Called once from
-- AutoBar:InitializeZero(), after PLAYER_ENTERING_WORLD, so spell/skill data has had a chance
-- to fully sync from the server first.
function code.resolve_spell_cache()
	for _, entry in ipairs(pending_spell_cache) do
		local p_spell_id, p_spell_name = entry[1], entry[2]

		local name, _rank, icon = AB.GetSpellInfo(p_spell_id);

		if (p_spell_id == 120145) then	-- Ancient Dalaran Port TODO: Generalize this
			icon = 628678;
		end

		if(name == nil) then
			code.log_warning("Invalid Spell ID:" .. p_spell_id .. " : " .. (p_spell_name or "Unknown"));
		else
			local is_passive = C_Spell.IsSpellPassive(p_spell_id)
			if (is_passive) then
				code.log_warning("Passive Spell:", p_spell_id, " ", (p_spell_name or "Unknown"))
			elseif (is_passive == nil) then
				code.log_warning("Passive Spell is null:", p_spell_id, " ", (p_spell_name or "Unknown"))
			end

			AutoBarGlobalDataObject.spell_name_list[p_spell_name] = name;
			AutoBarGlobalDataObject.spell_icon_list[p_spell_name] = icon;
			if (name ~= p_spell_name) then
				-- Also key the icon by the localized name, since spell attributes
				-- hold localized names (fast icon lookup by name otherwise only
				-- ever hits on enUS clients).
				AutoBarGlobalDataObject.spell_icon_list[name] = icon;
			end
		end
	end

	wipe(pending_spell_cache)
end

function code.get_spell_name_by_name(p_spell_name)

	if (AutoBarGlobalDataObject.spell_name_list[p_spell_name]) then
		return AutoBarGlobalDataObject.spell_name_list[p_spell_name]
	end

	code.log_warning("Unknown Spell Name:" .. (p_spell_name or "nil"))

	return nil
end

function code.get_spell_icon_by_name(p_spell_name)

	if (AutoBarGlobalDataObject.spell_icon_list[p_spell_name]) then
		return AutoBarGlobalDataObject.spell_icon_list[p_spell_name]
	end

	code.log_warning("Unknown Spell Name:" .. (p_spell_name or "nil"))

	return nil
end

function code.get_spell_icon_by_name_fast(p_spell_name)

	return AutoBarGlobalDataObject.spell_icon_list[p_spell_name]

end

function code.add_profile_data(p_name, p_time)
	local prof = AutoBarGlobalDataObject.profile

	if(prof[p_name] == nil) then
		prof[p_name] = {}
		prof[p_name].calls = 0;
		prof[p_name].total_time = 0;
		prof[p_name].avg_time = 0;
		prof[p_name].min_time = 99999;
		prof[p_name].max_time = 0;
	end

	prof[p_name].calls = prof[p_name].calls + 1;
	prof[p_name].total_time = prof[p_name].total_time + p_time;
	if(prof[p_name].min_time > p_time) then
		prof[p_name].min_time = p_time;
	end;
	if(prof[p_name].max_time < p_time) then
		prof[p_name].max_time = p_time;
	end;
	prof[p_name].avg_time = prof[p_name].total_time / prof[p_name].calls

end

AutoBar.performance_report_time = GetTime()

-- Write what has been collected since the last report to the warning log, where it can be copied, then start over.
-- Collection only happens while the "Log Performance" setting is on.
-- Note that ABSchedulerTick includes the time of the AB.Update* stage it ran.
--/run AutoBar:PrintPerformanceReport()
function AutoBar:PrintPerformanceReport()
	local now = GetTime()
	local names = {}
	for name in pairs(AutoBarGlobalDataObject.profile) do
		names[#names + 1] = name
	end
	table.sort(names, function(a, b)
		return AutoBarGlobalDataObject.profile[a].total_time > AutoBarGlobalDataObject.profile[b].total_time
	end)

	code.log_warning(string.format("AutoBar performance, last %.0f seconds:", now - self.performance_report_time))
	if (#names == 0) then
		code.log_warning("   Nothing collected. Is \"Log Performance\" turned on?")
	end
	for _, name in ipairs(names) do
		local data = AutoBarGlobalDataObject.profile[name]
		code.log_warning(string.format("   %s: %d calls, total %.1f ms, avg %.2f, max %.2f", name, data.calls, data.total_time, data.avg_time, data.max_time))
	end

	wipe(AutoBarGlobalDataObject.profile)
	self.performance_report_time = now
end

function code.RegisterForClicks(p_frame)
	p_frame:RegisterForClicks("AnyUp", "AnyDown")
end


function code.GetItemCount(p_item_info, p_include_bank, p_include_uses, p_include_reagent_bank)

	local item_id = tonumber(p_item_info)
	if (not item_id) then
		return 0
	elseif (C_Item and C_Item.GetItemCount) then
		return C_Item.GetItemCount(item_id, p_include_bank, p_include_uses, p_include_reagent_bank) or 0
	else
		return GetItemCount(item_id, p_include_bank, p_include_uses, p_include_reagent_bank) or 0
	end

end


function code.GetLogIndexForQuestID(p_quest_id)

	if (C_QuestLog and C_QuestLog.GetLogIndexForQuestID) then
		return C_QuestLog.GetLogIndexForQuestID(p_quest_id)
	else
		return GetQuestLogIndexByID(p_quest_id)
	end
end

--C_QuestLog.GetLogIndexForQuestID
function AB.GetNumQuestLogEntries()

	if (C_QuestLog and C_QuestLog.GetNumQuestLogEntries) then
		return C_QuestLog.GetNumQuestLogEntries()
	else
		return GetNumQuestLogEntries()
	end
end

-- Return the interface display name
function AB.GetButtonDisplayName(p_button_db)
	local name

	if (p_button_db.name) then
		name = tostring(p_button_db.name)
	else
		local L = AutoBarGlobalDataObject.locale
		name = L[p_button_db.buttonKey] or L["Custom"]
	end
	return name
end


local logItems = {}	-- n = startTime
local logMemory = {}	-- n = startMemory
local event_name_colour = "|cFFFFFF7F"

function AB.LogEvent(p_event_name, p_arg1)
	local memory
	if (AutoBarDB2.settings.log_memory) then
		UpdateAddOnMemoryUsage()
		memory = GetAddOnMemoryUsage("AutoBar")
		print(p_event_name, "memory" , memory)
	end
	if (AutoBarDB2.settings.log_events) then
		if (p_arg1) then
			memory = memory or ""
			print(event_name_colour .. p_event_name .. "|r", "arg1" , p_arg1, "time:", GetTime(), memory)
		else
			print(event_name_colour .. p_event_name .. "|r", "time:", GetTime())
		end
	end
end


---@param p_event_name string
-- Times one part of a larger operation for the performance report, without the event logging.
-- Pass what ProfileStart returns to ProfileEnd.
function AB.ProfileStart()
	return AutoBarDB2.settings.performance and debugprofilestop() or nil
end

function AB.ProfileEnd(p_name, p_start)
	if (p_start) then
		code.add_profile_data(p_name, debugprofilestop() - p_start)
	end
end

function AB.LogEventStart(p_event_name)
	local memory

	if (AutoBarDB2.settings.log_memory) then
		UpdateAddOnMemoryUsage()
		memory = GetAddOnMemoryUsage("AutoBar")
		logMemory[p_event_name] = memory
	end

	if (AutoBarDB2.settings.performance) then
		if (logItems[p_event_name]) then
			--print(p_event_name, "restarted before previous completion")
		else
			logItems[p_event_name] = debugprofilestop()
			--print(p_event_name, "started time:", logItems[p_event_name])
		end
	end

	if (AutoBarDB2.settings.log_events) then
			memory = memory or ""
			print(event_name_colour .. p_event_name .. "|r", "time:", debugprofilestop(), memory)
	end
end

function AB.LogEventEnd(p_event_name, ...)
	if (AutoBarDB2.settings.performance) then
		if (logItems[p_event_name]) then
			local elapsed = debugprofilestop() - logItems[p_event_name]
			code.add_profile_data(p_event_name, elapsed)
			-- if (p_event_name == "SPELLS_CHANGED") then
			-- 	print(p_event_name, p_arg1, elapsed, "=", debugprofilestop(), " - ", logItems[p_event_name])
			-- end
			if (elapsed > AutoBarDB2.settings.performance_threshold) then
				local args = {...}
				print(event_name_colour .. p_event_name .. "|r", (args or ""), "time:", elapsed)
			end
		--else
			--print(p_event_name, "restarted before previous completion")
			logItems[p_event_name] = nil
		end
	end
	if (AutoBarDB2.settings.log_memory) then
		UpdateAddOnMemoryUsage()
		local memory = GetAddOnMemoryUsage("AutoBar")
		local deltaMemory = memory - (logMemory[p_event_name] or 0)
		print(p_event_name, "memory" , deltaMemory)
		logMemory[p_event_name] = nil
	end
end

function AB.GetCategoryDB(p_category_key)
	return AutoBarDB2.custom_categories[p_category_key]
end

function AB.GetCategoryItemDB(p_category_key, p_item_index)
	return AutoBarDB2.custom_categories[p_category_key].items[p_item_index]
end

function code.SetDifference(p_set1, p_set2)
	if(p_set1 == nil) then return {} end;
	if(p_set2 == nil) then return p_set1 end;

	local s = {}
	for e in pairs(p_set1) do
		if not p_set2[e] then s[tostring(e)] = true end
	end
	return s
end


-- tcount: count table members even if they're not indexed by numbers
function code.tcount(p_table)

	if(p_table == nil) then return nil; end

	local n = #p_table
	if (n == 0) then
		for _k in pairs(p_table) do
			n = n + 1;
		end
	end
	return n
end




-- Support multiple API versions

AB.GetSpellInfo = function (p_identifier)
	local si = C_Spell.GetSpellInfo(p_identifier)
	if(not si) then
		return nil
	end

	return si.name, nil, si.iconID, si.castTime, si.minRange, si.maxRange, si.spellID
end

local function GetSpellCooldown_hack(p_identifier)
	local sc = C_Spell.GetSpellCooldown(p_identifier)
	if(not sc) then
		return nil
	end

	return sc.startTime, sc.duration, sc.isEnabled, sc.modRate
end
AB.GetSpellCooldown = GetSpellCooldown or GetSpellCooldown_hack	---@diagnostic disable-line: deprecated


AB.GetContainerNumSlots = GetContainerNumSlots or C_Container.GetContainerNumSlots
AB.GetContainerItemID = GetContainerItemID or C_Container.GetContainerItemID
AB.GetContainerItemLink = GetContainerItemLink or C_Container.GetContainerItemLink

AB.GetAddOnMetadata = C_AddOns.GetAddOnMetadata

AB.GetItemSpell = GetItemSpell or C_Item.GetItemSpell	---@diagnostic disable-line: deprecated

if (AutoBarGlobalDataObject.are_mounts_spells) then
	AutoBarGlobalDataObject.mount_data_cache_by_id = {}

	function AB.EraseMountInfoCache()
		wipe(AutoBarGlobalDataObject.mount_data_cache_by_id)
	end

	-- Mounts that have been usable at some point since login. Where the player is standing can make a mount unusable for a
	-- while, and it shouldn't come and go from the button because of that.
	local usable_mounts = {}

	local function read_mount_info(p_id, p_data)
		local name, spell_id, icon, _active, is_usable, _src, is_favourite, _faction_specific, faction_id, is_hidden, is_collected, _mount_id =
					 C_MountJournal.GetMountInfoByID(p_id)

		if (is_usable ~= nil and is_collected and not is_hidden) then
			-- The second check ignores being indoors
			if (is_usable or usable_mounts[p_id] or C_MountJournal.GetMountUsabilityByID(p_id, false)) then
				is_usable = true
				usable_mounts[p_id] = true
			end
		end

		p_data.name = name
		p_data.spell_id = spell_id
		p_data.icon = icon
		p_data.is_favourite = is_favourite
		p_data.is_collected = is_collected
		p_data.faction_id = faction_id
		p_data.is_usable = is_usable

		return p_data
	end

	function AB.GetMountInfoByID(p_id)
		local mdc = AutoBarGlobalDataObject.mount_data_cache_by_id
		if (mdc[p_id] == nil or mdc[p_id].is_usable == nil) then
			mdc[p_id] = read_mount_info(p_id, {})
		end
		return mdc[p_id]
	end

	-- True if a mount was learned, became usable, or was added to or removed from the favourites since the cache was filled
	local current = {}
	function AB.HaveMountsChanged()
		for id, cached in pairs(AutoBarGlobalDataObject.mount_data_cache_by_id) do
			read_mount_info(id, current)
			if (current.is_collected ~= cached.is_collected) then
				return true
			end
			if (current.is_collected and (current.is_favourite ~= cached.is_favourite or current.is_usable ~= cached.is_usable)) then
				return true
			end
		end
		return false
	end

end

if (AutoBarGlobalDataObject.is_mainline_wow) then
-------------------------------------------------------------------
--
-- WoW Retail
--
-------------------------------------------------------------------

	AutoBarGlobalDataObject.is_toy_usable_cache = {}


	--This should query a global guid registry and then the specific ones if not found.
	function AB.InfoFromGUID(p_guid)	---@diagnostic disable-line: duplicate-set-field
		return AutoBarSearch.registered_macro_text[p_guid] or AutoBarSearch.registered_toys[p_guid];
	end

	do
		local cache   = AutoBarGlobalDataObject.is_toy_usable_cache
		local IsUsable = C_ToyBox and C_ToyBox.IsToyUsable

		--Once we get a non-nil result, that's what we'll use for the rest of the session
		function AB.IsToyUsable(p_item_id)

			local cached = cache[p_item_id]
			if(cached ~= nil) then
				return cached
			end

			local usable = IsUsable(p_item_id)
			if usable == nil then
				return nil
			end

			cache[p_item_id] = usable

			return usable
		end

		function AB.ResetToyUsableCache()
			wipe(cache)
		end

	end --do


-------------------------------------------------------------------
--
-- WoW Classic
--
-------------------------------------------------------------------

else

	function AB.InfoFromGUID(p_guid)	---@diagnostic disable-line: duplicate-set-field
		return AutoBarSearch.registered_macro_text[p_guid];
	end

	function AB.ResetToyUsableCache()
		-- Nothing to do
	end
end

--#region PlayerHasToy deprecation/wrapper

local function PlayerHasToy_wrapper(p_item_id)
	local phtc = AutoBarDB2.player_has_toy_cache
	if(phtc[p_item_id] == true) then
		return true
	end
	phtc[p_item_id] = PlayerHasToy(p_item_id) or nil;	--Don't store a bunch of falses
	return phtc[p_item_id]
end

if PlayerHasToy then
	AB.PlayerHasToy = PlayerHasToy_wrapper
else
	AB.PlayerHasToy = function (_p_item) return false; end
end
--#endregion PlayerHasToy deprecation/wrapper


--TODO: Remove this
code.GetSpellLink = C_Spell.GetSpellLink



--#region GetItemInfo deprecation
if GetItemInfo then 		---@diagnostic disable-line: deprecated
	code.GetItemInfo = GetItemInfo		---@diagnostic disable-line: deprecated
else
	code.GetItemInfo = C_Item.GetItemInfo
end
--#endregion GetItemInfo deprecation