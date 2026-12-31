--[[
Name: AutoBar
Author: Toadkiller of Proudmoore
Credits: Saien the original author.  Sayclub (Korean), PDI175 (Chinese traditional and simplified), Teodred (German), Cinedelle (French), shiftos (Spanish)
Website: http://www.wowace.com/
Description: Dynamic 24 button bar automatically adds potions, water, food and other items you specify into a button for use. Does not use action slots so you can save those for spells and abilities.
--]]
--
-- Copyright 2004 - 2006 original author.
-- New Stuff Copyright 2006-2009 Toadkiller of Proudmoore.
-- New Stuff Copyright 2009- MuffinManKen

-- Maintained by MuffinManKen.  Original author Saien of Hyjal


local ADDON_NAME = select(1, ...)	---@type string
local AB = select(2, ...)

local types = AB.types	---@class ABTypes
local code = AB.code	---@class ABCode

local _G = _G
local Masque = LibStub("Masque", true)
local AceCfgDlg = LibStub("AceConfigDialog-3.0")
local _
local L = AutoBarGlobalDataObject.locale

local AutoBar = AutoBar	---@type AutoBar
local ABGData = AutoBarGlobalDataObject
local tick = ABGData.TickScheduler

local ABSchedulerTickLength = 0.04
local ABSchedulerTickLengthCombat = 0.12
local ABSchedulerActive = false


AB.events = {}





-- Single parent for key binding overides, and event handling
AutoBar.frame = CreateFrame("Frame", "AutoBarEventFrame", UIParent)

AutoBar.frame:SetScript("OnEvent",
	function(_self, event, ...)

		-- The BAG_UPDATE event is now trivial in its execution; it just sets a boolean so don't throttle it
		-- PLAYER_ENTERING_WORLD runs before the throttling stuff is set up and doesn't need it anyway
		if(event == "BAG_UPDATE" or event == "PLAYER_ENTERING_WORLD") then
			AB.events[event]( ...)
			return
		end

		if(AutoBarDB2.settings.throttle_event_limit > 0) then
			local timer_name = event .. "_last_tick"
			local now = GetTime()
			AutoBar[timer_name] = AutoBar[timer_name] or 0

			if ((now - AutoBar[timer_name]) < AutoBarDB2.settings.throttle_event_limit) then
				if (AutoBarDB2.settings.log_throttled_events) then print (" AutoBar Skipping " .. event .. "(" .. AutoBar[timer_name] .. ", " .. now .. ")", ...) end
				return
			end
			AutoBar[timer_name] = now
		end

		AB.events[event]( ...)
	end)

AutoBar.frame:RegisterEvent("PLAYER_ENTERING_WORLD")
AutoBar.frame:RegisterEvent("ZONE_CHANGED_NEW_AREA")


-- Process a macro to determine what its "action" is:
--		a spell
--		an item
function AB.GetActionForMacroBody(p_macro_body)
	--local debug = false
	local action
	local tooltip
	local icon

	--if debug then print("Finding icon for", p_macro_body); end;
	--print(debugstack())
	local show_action = string.match(p_macro_body, "#show%s+([^\n]+)")
	if(show_action) then
		action = show_action
		--if debug then print("show_action:", show_action); end;
	else
		local show_tt_action = string.match(p_macro_body, "#showtooltip%s+([^\n]+)")
		if(show_tt_action) then
			--if debug then print("show_tt_action:", show_tt_action); end;
			action = show_tt_action
			tooltip = select(2, code.GetItemInfo(action)) or code.GetSpellLink(action)
			--if debug then print("   ", show_tt_action,tooltip); end;
		end
	end

	if(not action) then
		local cast_action = string.match(p_macro_body, "/cast%s+([^\n]+)")

		local use_action = string.match(p_macro_body, "/use%s+([^\n]+)")

		if(cast_action or use_action) then
			action = SecureCmdOptionParse(cast_action or use_action)

			--if there are qualifiers on the action (like [mounted]) and they all parse away, it returns null
			if(action) then
				tooltip = select(2, code.GetItemInfo(action)) or code.GetSpellLink(action)
			end
		end

	end

	if(action) then
		icon = C_Spell.GetSpellTexture(action) or code.GetIconForItemID(action)
	end

	return action, icon, tooltip
end


function AutoBar:IsInLockDown()

	return self.inCombat or InCombatLockdown() or (C_PetBattles and C_PetBattles.IsInBattle()) or (UnitInVehicle and UnitInVehicle("player"))

end

-- This function needs to be globally accessible for Bindings.xml
function AutoBar.ConfigToggle()
	if (not InCombatLockdown()) then
		AutoBar:OpenOptions()
	end
end


---@param p_event_name string
local function register_event_safe(p_event_name)

	local ok = pcall(AutoBar.frame.RegisterEvent, AutoBar.frame, p_event_name)
    if not ok then code.log_warning("Event does not exist:", p_event_name) end

end

function AutoBar:InitializeZero()

	AutoBar.player_faction_name = UnitFactionGroup("player")
	if AutoBar.player_faction_name == "Alliance" then
		AutoBar.player_faction_id = 1
	elseif AutoBar.player_faction_name == "Horde" then
		AutoBar.player_faction_id = 0
	end
	AutoBar.current_player = UnitName("player") .. " - " .. GetRealmName();
	AutoBar.CLASS = UnitClassBase("player")
	AutoBar.NiceClass = string.sub(AutoBar.CLASS, 1, 1) .. string.lower(string.sub(AutoBar.CLASS, 2))

	AutoBar.version = AB.GetAddOnMetadata(ADDON_NAME, "Version")

	AutoBar.InitializeDB()
	AutoBar:InitializeOptions()
	code.resolve_spell_cache()
	AB.ResolveButtonSpellNames()
	AutoBar.Initialize()

	AB.UpdateAllLinear()
	AB.RegisterOverrideBindings()

	AutoBar.frame:RegisterEvent("UPDATE_BINDINGS")
	AutoBar.frame:RegisterEvent("BAG_UPDATE")
	AutoBar.frame:RegisterEvent("BAG_UPDATE_DELAYED")
	AutoBar.frame:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
	AutoBar.frame:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
	AutoBar.frame:RegisterEvent("PLAYER_LEVEL_UP")
	AutoBar.frame:RegisterEvent("UPDATE_MACROS")

	register_event_safe("LEARNED_SPELL_IN_TAB")
    register_event_safe("LEARNED_SPELL_IN_SKILL_LINE")
    register_event_safe("COMPANION_LEARNED")
    register_event_safe("NEW_MOUNT_ADDED")
	if (ABGData.are_mounts_spells) then
		register_event_safe("MOUNT_JOURNAL_SEARCH_UPDATED")
		register_event_safe("MOUNT_JOURNAL_USABILITY_CHANGED")
		hooksecurefunc(C_MountJournal, "SetIsFavorite", AB.events.MOUNT_JOURNAL_SEARCH_UPDATED)
	end
    register_event_safe("QUEST_LOG_UPDATE")
    register_event_safe("TOYS_UPDATED")

	if(AutoBarDB2.settings.handle_spell_changed) then
		AutoBar.frame:RegisterEvent("SPELLS_CHANGED")
	end
	AutoBar.frame:RegisterEvent("ACTIONBAR_UPDATE_USABLE")
	AutoBar.frame:RegisterEvent("QUEST_ACCEPTED")


	-- For item use restrictions
	AutoBar.frame:RegisterEvent("UPDATE_SHAPESHIFT_FORMS")
	AutoBar.frame:RegisterEvent("PLAYER_ALIVE")
	AutoBar.frame:RegisterUnitEvent("UNIT_AURA", "player")
	AutoBar.frame:RegisterEvent("PLAYER_CONTROL_GAINED")
	AutoBar.frame:RegisterEvent("PLAYER_REGEN_ENABLED")
	AutoBar.frame:RegisterEvent("PLAYER_REGEN_DISABLED")
	AutoBar.frame:RegisterEvent("PLAYER_UNGHOST")
	AutoBar.frame:RegisterEvent("BAG_UPDATE_COOLDOWN")
	AutoBar.frame:RegisterEvent("SPELL_UPDATE_COOLDOWN")
	AutoBar.frame:RegisterEvent("UPDATE_BATTLEFIELD_STATUS")
	AutoBar.frame:RegisterEvent("GET_ITEM_INFO_RECEIVED")

	AB.LibKeyBound.RegisterCallback(self, "LIBKEYBOUND_ENABLED")
	AB.LibKeyBound.RegisterCallback(self, "LIBKEYBOUND_DISABLED")
	AB.LibKeyBound.RegisterCallback(self, "LIBKEYBOUND_MODE_COLOR_CHANGED")

	AB.LibMMStickyFrames.RegisterCallback(self, "OnSetGroup")
	AB.LibMMStickyFrames.RegisterCallback(self, "OnClick")
	--	AB.LibMMStickyFrames.RegisterCallback(self, "OnStartFrameMoving")
	AB.LibMMStickyFrames.RegisterCallback(self, "OnStopFrameMoving")
	AB.LibMMStickyFrames.RegisterCallback(self, "OnStickToFrame")
end




-- Will not update if set during combat
function AB.RegisterOverrideBindings()
	AB.LogEventStart("RegisterOverrideBindings")

	ClearOverrideBindings(AutoBar.frame)
	for buttonKey, _buttonDB in pairs(AutoBar.buttonDBList) do
		AutoBar.Class.Button:UpdateBindings(buttonKey, buttonKey .. "Frame")
	end

	AB.LogEventEnd("RegisterOverrideBindings")
end


do
	local GetTime = GetTime
	local RECHECK_MIN = 0.1  -- smaller step to reduce overshoot
	--local QUIET = AutoBarDB2 and AutoBarDB2.settings and AutoBarDB2.settings.get_item_info_quiet or 0.5
	local QUIET = 0.6
	local get_item_ticker_active = false
	local last_t = GetTime()

	local function get_item_info_tick()
		local elapsed = GetTime() - last_t
		if elapsed >= QUIET then
			AB.ABScheduleUpdate(tick.UpdateItemsID)
			get_item_ticker_active = false
		else
			-- sleep just the remaining time, but not less than RECHECK_MIN
    		local remain = QUIET - elapsed
			C_Timer.After(remain > RECHECK_MIN and remain or RECHECK_MIN, get_item_info_tick)
		end
	end

	local function ticker_delay()
		last_t = GetTime()
		if (not get_item_ticker_active) then
			get_item_ticker_active = true
			C_Timer.After(RECHECK_MIN, get_item_info_tick)
			AB.ABScheduleUpdate(tick.UpdateButtonsID)
		end
	end

	function AB.events.GET_ITEM_INFO_RECEIVED(p_item_id, p_success)
		AB.LogEventStart("GET_ITEM_INFO_RECEIVED")

		if (p_success) then
			AutoBarSearch:MarkItemDirty(p_item_id)
		end

		-- This fires for every item any addon or window asks about, so skip the ones no button is searching for
		local searched_items = AutoBarSearch.space:GetList()
		if (p_success and (searched_items[p_item_id] or searched_items[code.ToyGUID(p_item_id)])) then
			--print("GET_ITEM_INFO_RECEIVED", p_item_id, get_item_ticker_active)
			ticker_delay()
		end

		AB.LogEventEnd("GET_ITEM_INFO_RECEIVED", p_item_id, p_success)
	end



end

function AB.events.TOYS_UPDATED(p_item_id, p_new)
	AB.LogEventStart("TOYS_UPDATED")

	AutoBarSearch:MarkToyBoxDirty()

	if AutoBarSearch:RebuildToyFavorites() then
		AB.ABScheduleUpdate(tick.UpdateCategoriesID)
	elseif AutoBarSearch:HaveToysChanged() then
		AB.ABScheduleUpdate(tick.UpdateSpellsID)	-- Refreshes the toy categories
	else
		AB.ABScheduleUpdate(tick.UpdateButtonsID)	-- Fires many times at login, mostly without a new toy
	end

	AB.LogEventEnd("TOYS_UPDATED", p_item_id, p_new)

end


-- Given an item link, this adds the item to the given category. Returns true if it wasn't already there.
local function add_item_to_dynamic_category(p_item_link, p_category_name)
	local _, item_id = AB.ItemLinkDecode(p_item_link)
	return AutoBarSearch:AddItemToDynamicCategory(item_id, p_category_name)
end


function AB.events.QUEST_ACCEPTED(p_arg1, p_arg2)
	-- At some point, the event payload was changed from (Index, ID) to (ID, null)
	AB.LogEventStart("QUEST_ACCEPTED", p_arg1, p_arg2)

	local quest_idx
	if (p_arg2) then
		quest_idx = p_arg1
	else
		quest_idx = code.GetLogIndexForQuestID(p_arg1)
	end

	--code.log_warning("QUEST_ACCEPTED","   Idx:", quest_idx, " ID: ", p_arg1)

	if(quest_idx) then
		local link = GetQuestLogSpecialItemInfo(quest_idx)
		--code.log_warning("   ", link)
		if(link and add_item_to_dynamic_category(link, "Dynamic.Quest")) then
			tick.FullScanItemsFlag = true
			AB.ABScheduleUpdate(tick.UpdateItemsID)
		end
	end

	AB.LogEventEnd("QUEST_ACCEPTED", p_arg1, p_arg2)
end


function AB.events.QUEST_LOG_UPDATE()
	AB.LogEventStart("QUEST_LOG_UPDATE")
	--code.log_warning("QUEST_LOG_UPDATE")
	local needs_item_update = false

	--Make sure we're in the world. Should always be the case, but stuff loads in odd orders
	if(AutoBar.inWorld and AutoBarCategoryList["Dynamic.Quest"]) then
		local num_entries, _num_quests = AB.GetNumQuestLogEntries()
		--code.log_warning(num_entries, " ",  _num_quests)
		for i = 1, num_entries do
			local link = GetQuestLogSpecialItemInfo(i)
			if(link and add_item_to_dynamic_category(link, "Dynamic.Quest")) then
				--code.log_warning("   ", link)
				needs_item_update = true
			end
		end

		if needs_item_update then
			ABGData.TickScheduler.FullScanItemsFlag = true
			AB.ABScheduleUpdate(tick.UpdateItemsID)
		end
	end

	AB.LogEventEnd("QUEST_LOG_UPDATE")

end


function AB.events.COMPANION_LEARNED()

	AB.LogEventStart("COMPANION_LEARNED")

	local button = AutoBar.buttonList["AutoBarButtonMount"]
	if button then
		button.buttonDB.is_dirty = true
		AB.ABScheduleUpdate(tick.UpdateCategoriesID);
	end


	AB.LogEventEnd("COMPANION_LEARNED")
end

AB.events.NEW_MOUNT_ADDED = AB.events.COMPANION_LEARNED


-- There is no event for setting a favourite, and the ones that might mean it also fire for other reasons.
-- So wait for them to settle, then look for a difference.
local mount_check_pending = false

local function check_mounts()
	mount_check_pending = false
	if (AutoBar.buttonList["AutoBarButtonMount"] and AB.HaveMountsChanged()) then
		AB.events.COMPANION_LEARNED()
	end
end

local function schedule_mount_check()
	if not mount_check_pending then
		mount_check_pending = true
		C_Timer.After(0.5, check_mounts)
	end
end

AB.events.MOUNT_JOURNAL_SEARCH_UPDATED = schedule_mount_check
AB.events.MOUNT_JOURNAL_USABILITY_CHANGED = schedule_mount_check


local function register_sticky_frames()
	--TODO: Review sticky frame handling. This code could be cleaned up
	--TODO: Split this out to its own function
	if (tick.OtherStickyFrames) then
		for _index, stickyFrame in pairs(tick.OtherStickyFrames) do
			if (_G[stickyFrame]) then
				--print("     AB.UpdateCategories " .. tostring(_index) .. "  " .. tostring(stickyFrame))
				AB.LibMMStickyFrames:RegisterFrame(_G[stickyFrame])
			end
		end
	end

end

function AB.events.ZONE_CHANGED_NEW_AREA()
	AB.LogEventStart("ZONE_CHANGED_NEW_AREA")
	-- What's usable can change between zones (e.g. Flight Master's Whistle).
	-- Only the toys need it, but this doesn't happen often, so it's a good time to scan everything in case an event was missed.
	AB.ResetToyUsableCache()
	AutoBarSearch:MarkAllDirty()
	AB.ABScheduleUpdate(tick.UpdateItemsID)
	AB.LogEventEnd("ZONE_CHANGED_NEW_AREA")
end

function AB.events.PLAYER_ENTERING_WORLD()
	code.log_warning("* PLAYER_ENTERING_WORLD")

--UIParentLoadAddOn("Blizzard_DebugTools")
--UIParentLoadAddOn("Blizzard_EventTrace")


	if (not AutoBar.initialized) then
		AutoBar:InitializeZero();
		AutoBar.initialized = true;
	end

	if (not AutoBar.inWorld) then
		AutoBar.inWorld = true;

		AutoBarDB2.whatsnew_version = MUFFIN_WHATS_NEW_QUEUE.AddConditionalEntry({
			addon_name = ADDON_NAME,
			text = AB.WHATSNEW_TEXT,
			version = AutoBarDB2.whatsnew_version,
			force_show = false,
		})

		MUFFIN_WHATS_NEW_QUEUE.Show()
	end


	if(AutoBarDB2.settings.hack_PetActionBarFrame and PetActionBarFrame) then
		PetActionBarFrame:EnableMouse(false);
	end

	AutoBar.frame:UnregisterEvent("PLAYER_ENTERING_WORLD")

	AutoBarSearch:RebuildToyFavorites()
	AutoBarSearch:HaveToysChanged()		-- Records the starting state

	register_sticky_frames()

	AB.UpdateAllLinear()

end


function AB.events.PLAYER_LEAVING_WORLD()
	AutoBar.inWorld = false;
end


function AB.events.BAG_UPDATE(p_bag_idx)
	AB.LogEventStart("BAG_UPDATE")

	if (AutoBar.inWorld and p_bag_idx <= ABGData.MAX_BAG_SLOTS) then
		AutoBarSearch:MarkBagDirty(p_bag_idx)
	end

	AB.LogEventEnd("BAG_UPDATE", p_bag_idx)

end

function AB.events.BAG_UPDATE_DELAYED()
	AB.LogEventStart("BAG_UPDATE_DELAYED")

	if (InCombatLockdown()) then
		for _button_name, button in pairs(AutoBar.buttonList) do
			button:UpdateCount()
		end
	end
	AB.ABScheduleUpdate(tick.UpdateItemsID)	-- In combat, the scheduler holds this until combat ends

	AB.LogEventEnd("BAG_UPDATE_DELAYED")

end


function AB.events.PLAYER_EQUIPMENT_CHANGED()
	AB.LogEventStart("PLAYER_EQUIPMENT_CHANGED")

	AutoBarSearch:MarkInventoryDirty()

	AB.ABScheduleUpdate(tick.UpdateItemsID)

	AB.LogEventEnd("PLAYER_EQUIPMENT_CHANGED")

end



do
	local cooldown_update_pending = false
	local function flush_cooldown_update()
		AB.LogEventStart("flush_cooldown_update")
		cooldown_update_pending = false
		for _button_name, button in pairs(AutoBar.buttonList) do
			button:UpdateCooldown()
		end
		AB.LogEventEnd("flush_cooldown_update")
	end

	function AB.events.BAG_UPDATE_COOLDOWN(p_arg1)
		AB.LogEventStart("BAG_UPDATE_COOLDOWN")
		if not cooldown_update_pending then
			cooldown_update_pending = true
			C_Timer.After(0.05, flush_cooldown_update)
		end
		AB.LogEventEnd("BAG_UPDATE_COOLDOWN", p_arg1)
	end

	function AB.events.SPELL_UPDATE_COOLDOWN(arg1)
		AB.LogEventStart("SPELL_UPDATE_COOLDOWN")
		if not cooldown_update_pending then
			cooldown_update_pending = true
			C_Timer.After(0.05, flush_cooldown_update)
		end
		AB.LogEventEnd("SPELL_UPDATE_COOLDOWN", arg1)
	end
end



local usable_update_pending = false
local function flush_usable_update()
	AB.LogEventStart("flush_usable_update")
	usable_update_pending = false
	for _button_name, button in pairs(AutoBar.buttonList) do
		button:UpdateUsable()
		if (not AutoBar.inCombat) then
			button:UpdateCount()	-- Auras can change the number of times a spell can be cast
		end
	end

	-- The client can be slow to load mount data after login, and has no event for it. Keep trying until it's all there.
	local mount_button = AutoBar.buttonList["AutoBarButtonMount"]
	if (mount_button and mount_button.is_mount_data_missing) then
		AB.ABScheduleUpdate(tick.UpdateObjectsID)
	end

	AB.LogEventEnd("flush_usable_update")
end

-- These events come in bursts, so do one update per burst
local function schedule_usable_update()
	if not usable_update_pending then
		usable_update_pending = true
		C_Timer.After(0.05, flush_usable_update)
	end
end

function AB.events.ACTIONBAR_UPDATE_USABLE(p_arg1)
	AB.LogEventStart("ACTIONBAR_UPDATE_USABLE")
	schedule_usable_update()
	AB.LogEventEnd("ACTIONBAR_UPDATE_USABLE", p_arg1)
end


function AB.events.UPDATE_SHAPESHIFT_FORMS(p_arg1)
	AB.LogEventStart("UPDATE_SHAPESHIFT_FORMS")
	if (InCombatLockdown()) then
		schedule_usable_update()
	end
	AB.ABScheduleUpdate(tick.UpdateSpellsID)
	AB.LogEventEnd("UPDATE_SHAPESHIFT_FORMS", p_arg1)
end


function AB.events.UPDATE_BINDINGS()
	AB.LogEventStart("UPDATE_BINDINGS")
	AB.RegisterOverrideBindings()
	AB.ABScheduleUpdate(tick.UpdateButtonsID)
	AB.LogEventEnd("UPDATE_BINDINGS")
end


function AB.events.LEARNED_SPELL_IN_SKILL_LINE(p_arg1)
	AB.LogEventStart("LEARNED_SPELL_IN_SKILL_LINE")
	ABGData.TickScheduler.FullScanItemsFlag = true
	AB.ABScheduleUpdate(tick.UpdateSpellsID)
	AB.LogEventEnd("LEARNED_SPELL_IN_SKILL_LINE", p_arg1)
end
function AB.events.LEARNED_SPELL_IN_TAB(p_arg1)
	AB.LogEventStart("LEARNED_SPELL_IN_TAB")
	ABGData.TickScheduler.FullScanItemsFlag = true
	AB.ABScheduleUpdate(tick.UpdateSpellsID)
	AB.LogEventEnd("LEARNED_SPELL_IN_TAB", p_arg1)
end

-- Casting uses power, which can change what else is usable. Don't count on ACTIONBAR_UPDATE_USABLE for that,
-- since some clients rarely send it.
function AB.events.UNIT_SPELLCAST_SUCCEEDED(p_unit, p_guid, p_spell_id)
	AB.LogEventStart("UNIT_SPELLCAST_SUCCEEDED")
	schedule_usable_update()
	AB.LogEventEnd("UNIT_SPELLCAST_SUCCEEDED", p_unit, p_guid, p_spell_id)
end


-- Items are filtered by required level
function AB.events.PLAYER_LEVEL_UP(p_level)
	AB.LogEventStart("PLAYER_LEVEL_UP")
	AB.ABScheduleUpdate(tick.UpdateItemsID)
	AB.LogEventEnd("PLAYER_LEVEL_UP", p_level)
end


function AB.events.UPDATE_MACROS()
	AB.LogEventStart("UPDATE_MACROS")
	AB.ABScheduleUpdate(tick.UpdateSpellsID)
	AB.LogEventEnd("UPDATE_MACROS")
end


function AB.events.SPELLS_CHANGED(p_arg1)
	AB.LogEventStart("SPELLS_CHANGED")

	if(AutoBarDB2.settings.handle_spell_changed) then
		AB.ABScheduleUpdate(tick.UpdateSpellsID)
	end

	AB.LogEventEnd("SPELLS_CHANGED", p_arg1)
end



function AB.events.PLAYER_CONTROL_GAINED(p_arg1)
	AB.LogEventStart("PLAYER_CONTROL_GAINED")
	AB.ABScheduleUpdate(tick.UpdateButtonsID)
	AB.LogEventEnd("PLAYER_CONTROL_GAINED", p_arg1)
end



function AB.events.PLAYER_REGEN_ENABLED(p_arg1)
	AB.LogEventStart("PLAYER_REGEN_ENABLED")

	AutoBar.inCombat = nil
	flush_usable_update()

	AB.LogEventEnd("PLAYER_REGEN_ENABLED", p_arg1)
end


function AB.events.PLAYER_REGEN_DISABLED(p_arg1)
	AB.LogEventStart("PLAYER_REGEN_DISABLED")

	AutoBar.inCombat = true
	flush_usable_update()

	if (AutoBar.moveButtonsMode) then
		AutoBar:MoveButtonsModeOff()
		AB.LibKeyBound:Deactivate()
	end

	if (AutoBar.keyBoundMode) then
		AB.LibKeyBound:Deactivate()
	end

	AceCfgDlg:Close("AutoBar")

	AB.LogEventEnd("PLAYER_REGEN_DISABLED", p_arg1)
end


function AB.events.PLAYER_ALIVE(p_arg1)
	AB.LogEventStart("PLAYER_ALIVE")
	AB.ABScheduleUpdate(tick.UpdateButtonsID)
	AB.LogEventEnd("PLAYER_ALIVE", p_arg1)
end


function AB.events.UNIT_AURA(p_arg1)
	AB.LogEventStart("UNIT_AURA")
	schedule_usable_update()
	AB.LogEventEnd("UNIT_AURA", p_arg1)
end


function AB.events.PLAYER_UNGHOST(p_arg1)
	AB.LogEventStart("PLAYER_UNGHOST")
	AB.ABScheduleUpdate(tick.UpdateButtonsID)
	AB.LogEventEnd("PLAYER_UNGHOST", p_arg1)
end


function AB.events.UPDATE_BATTLEFIELD_STATUS()
	AB.LogEventStart("UPDATE_BATTLEFIELD_STATUS")

	if (AutoBar.inWorld) then
		local bgStatus = false
		local max_battlefield_id = GetMaxBattlefieldID()
		for i = 1, max_battlefield_id do
			local _status, _map_name, instance_id = GetBattlefieldStatus(i);
			if (instance_id ~= 0) then
				bgStatus = true
				break
			end
		end
		if (AutoBar.inBG ~= bgStatus) then
			AutoBar.inBG = bgStatus
			AB.ABScheduleUpdate(tick.UpdateItemsID)		-- Affects sorting too
		end
	end

	AB.LogEventEnd("UPDATE_BATTLEFIELD_STATUS")
end


-- -- When dragging, contains { frameName, index }, otherwise nil
-- AutoBar.dragging = nil;
-- local draggingData = {};

-- function AutoBar.GetDraggingIndex(frameName)
-- 	if (AutoBar.dragging and AutoBar.dragging.frameName == frameName) then
-- 		return AutoBar.dragging.index;
-- 	end
-- 	return nil;
-- end


-- function AutoBar.SetDraggingIndex(frameName, index)
-- 	draggingData.frameName = frameName;
-- 	draggingData.index = index;
-- 	AutoBar.dragging = draggingData;
-- end


function AB.ItemLinkDecode(link)
	if (link) then
		local id, name = string.match(link,"item:(%d+):.+%[(.*)%]")
		if (id and name) then
			return name, tonumber(id)
		end
	end
end



-- Initialize
--		All Initialization
-- UpdateCategories
--		Based on the current db, add or remove Custom Categories
-- UpdateCustomBars
--		Based on the current db, add or remove Custom Bars
-- UpdateCustomButtons
--		Based on the current db, add or remove Custom Buttons
-- UpdateSpells
--		Rescan all registered spells
--		This is on a less frequent cycle than UpdateScan.  Called on leveling or spellbook changes.
--		ToDo: Also trigger on spec changes
-- UpdateObjects
--		Based on the current db, instantiate or refresh Bars, Buttons
--		Move disabled Bars, Buttons to cold storage, & thaw out re-enabled ones
--		This is done on Initialize and on Configuration changes
--		Could be triggered by events (Boss specific categories for instance)
-- UpdateRescan
--		Rescan all bags and inventory from scratch based on current Buttons and their Categories
-- UpdateScan
--		Scan all bags and inventory based on current Buttons and their Categories
--		Triggered by bag & inventory changes, combat end
-- UpdateAttributes
--		Based on the current Scan results, update the Button and Popup Attributes
--		Create Popup Buttons as needed
-- UpdateActive
--		Based on the current Scan results, Bars and their Buttons, determine the active Buttons
-- UpdateButtons
--		Based on the active Bars and their Buttons display them
--		Triggered by events

-- ToDo: Mmm Styles callback should be pulled out of the hierarchy



function AutoBar.Initialize()
	AB.LogEventStart("AutoBar:Initialize")

	-- Set AutoBar Skin
	if (Masque and not AutoBar.MasqueGroup) then
		local group = Masque:Group("AutoBar")
		AutoBar.MasqueGroup = group
		group.SkinID = AutoBarDB2.skin.SkinID or "Blizzard"
		group.Gloss = AutoBarDB2.skin.Gloss
		group.Backdrop = AutoBarDB2.skin.Backdrop
		group.Colors = AutoBarDB2.skin.Colors or {}
	end

	AB.InitializeAllCategories()
	AB.UpdateCustomCategories()
	AutoBarSearch:Initialize()

	AB.LogEventEnd("AutoBar:Initialize")
end




--
-- Bar & Button drag locking / unlocking and key binding modes
--

function AutoBar:ColorAutoBar()
	for _i, bar in pairs(self.barList) do
		if (bar.sharedLayoutDB.enabled) then
			bar:ColorBars()
		end
	end
end

function AutoBar:LIBKEYBOUND_ENABLED()
	self:MoveBarModeOff()
	self:MoveButtonsModeOff()
	self.keyBoundMode = true
	self:ColorAutoBar()
end

function AutoBar:LIBKEYBOUND_DISABLED()
	self.keyBoundMode = nil
	self:ColorAutoBar()
	AB.ABScheduleUpdate(tick.UpdateActiveID)	-- Hide the empty buttons again
end

function AutoBar:LIBKEYBOUND_MODE_COLOR_CHANGED()
	self:ColorAutoBar()
end

function AutoBar:MoveBarModeToggle()
--print("AutoBar:MoveBarModeToggle")
	if (AB.LibMMStickyFrames:GetGroup()) then
		AutoBar:MoveBarModeOff()
	else
		AutoBar:MoveBarModeOn()
	end
end

function AutoBar:MoveBarModeOff()
	AB.LibMMStickyFrames:SetGroup(nil)
	AutoBar.stickyMode = false
end

function AutoBar:MoveBarModeOn()
	AB.LibKeyBound:Deactivate()
	AutoBar:MoveButtonsModeOff()
	AB.LibMMStickyFrames:SetGroup(true)
	AutoBar.stickyMode = true
end

function AutoBar.OnSetGroup(group)
--print("AutoBar.SetStickyMode stickyMode " .. tostring(stickyMode))
	AutoBar.stickyMode = false
	if (group == true) then
		AutoBar.stickyMode = true
	elseif (type(group) == "table") then
		for _, bar in pairs(AutoBar.barList) do
			if (bar.sharedLayoutDB.enabled and AB.LibMMStickyFrames:InFrameGroup(bar.frame, group)) then
				AutoBar.stickyMode = true
				break
			end
		end
	end
end


function AutoBar.OnClick(_self, _event, frame, button)
--print("AutoBar.Class.Bar.OnClick frame " .. tostring(frame) .. " button " .. tostring(button) .. " lolwut " .. tostring(lolwut))
	local bar = frame.class
	if (bar and bar.sharedLayoutDB) then
		if (button == "LeftButton") then
			--print("AutoBar.Class.Bar.OnClick ToggleVisibilty frame " .. tostring(frame) .. " button " .. tostring(button))
					bar:ToggleVisibilty()
		--elseif (button == "RightButton") then
			--print("AutoBar.Class.Bar.OnClick ShowBarOptions frame " .. tostring(frame) .. " button " .. tostring(button))
			--bar:ShowBarOptions()
		end
	end
end


--[[
function AutoBar:OnStartFrameMoving()
--print("AutoBar.OnStartFrameMoving")
end

--]]
function AutoBar.OnStopFrameMoving(_self, _event, frame, point, stickToFrame, stickToPoint, stickToX, stickToY)
	local bar = frame.class
	if (bar and bar.sharedPositionDB) then
--print("AutoBar:OnStopFrameMoving " .. tostring(bar.barName) .. " frame " .. tostring(frame) .. " point " .. tostring(point) .. " stickToFrame " .. tostring(stickToFrame) .. " stickToPoint " .. tostring(stickToPoint))
		bar:StickTo(frame, point, stickToFrame, stickToPoint, stickToX, stickToY)
		bar:PositionSave()
	end
end

function AutoBar.OnStickToFrame(_self, _event, frame, point, stickToFrame, stickToPoint, stickToX, stickToY)
	local bar = frame.class
--print("AutoBar:OnStickToFrame " .. tostring(bar.barName) .. " frame " .. tostring(frame) .. " point " .. tostring(point) .. " stickToFrame " .. tostring(stickToFrame) .. " stickToPoint " .. tostring(stickToPoint))
	if (bar and bar.sharedPositionDB) then
		bar:StickTo(frame, point, stickToFrame, stickToPoint, stickToX, stickToY)
		bar:PositionSave()
	end
end


function AutoBar:MoveButtonsModeToggle()
	if AutoBar.moveButtonsMode then
		AutoBar:MoveButtonsModeOff()
	else
		AutoBar:MoveButtonsModeOn()
	end
end

function AutoBar:MoveButtonsModeOn()
	AutoBar:MoveBarModeOff()
	AB.LibKeyBound:Deactivate()
	AutoBar.moveButtonsMode = true
	for _, bar in pairs(self.barList) do
		if (bar.sharedLayoutDB.enabled) then
			bar:MoveButtonsModeOn()
		end
	end
	AB.ABScheduleUpdate(tick.UpdateAttributesID)
end

function AutoBar:MoveButtonsModeOff()
	AutoBar.moveButtonsMode = nil
	for _, bar in pairs(self.barList) do
		if bar.sharedLayoutDB.enabled then
			bar:MoveButtonsModeOff()
		end
	end
	AB.ABScheduleUpdate(tick.UpdateAttributesID)
end


--
-- ConfigMode support
--

-- Create the global table if it does not exist yet
CONFIGMODE_CALLBACKS = CONFIGMODE_CALLBACKS or {}

-- Declare our handler
CONFIGMODE_CALLBACKS["AutoBar"] = function(action)
	if (action == "ON") then
		AutoBar:MoveBarModeOn()
	elseif (action == "OFF") then
		AutoBar:MoveBarModeOff()
	end
end


--
-- Drag and Drop support
--

-- Retrieve last object dragged from
function AutoBar:GetDraggingObject()
	return self.fromObject
end

-- Record last object dragged from
function AutoBar:SetDraggingObject(fromObject)
	self.fromObject = fromObject
end


--/dump AutoBarDB2.account.barList["AutoBarClassBarBasic"].buttonKeys[16]
--/dump AutoBar.moveButtonsMode
--/script AutoBarDB2.settings.log_events = true
--/script AutoBarDB2.settings.log_events = false
--/script LibStub("LibKeyBound-1.0"):SetColorKeyBoundMode(0.75, 1, 0, 0.5)
--/script DEFAULT_CHAT_FRAME:AddMessage("" .. tostring())
--/print GetMouseFocus():GetName()


local StupidLogEnabled = false

function AutoBar:StupidLogEnable(p_toggle)
	StupidLogEnabled = p_toggle
end

function AutoBar:StupidLog(p_text)

	if (StupidLogEnabled) then
		AutoBarDB2.stupidlog = AutoBarDB2.stupidlog .. p_text
	end

end


function AutoBar:DumpWarningLog()

	if next(AutoBar.warning_log) == nil then --Empty log
		return
	end

	print("Warnings/Errors occured in AutoBar:")

	for _i, v in ipairs(AutoBar.warning_log) do
		print(v)
	end

end


function AutoBar:DebugItemCategory(p_category_name)

	print("Category name:", p_category_name)
	local pt_set = LibStub("LibPeriodicTable-3.1"):GetSetTable(p_category_name)
	local set_size = code.tcount(pt_set) - 1 --PTSets have a "set" member which is the set name
	print("Size of PT Set:", set_size)

	local items = AutoBarCategoryList[p_category_name].items
	local item_size = code.tcount(items)

	print("# Category Items:", item_size)

	if(item_size) then
		local diff_set = code.SetDifference(pt_set, items)
		print("In PT, but not in items:", table.concat(diff_set, ","))
		diff_set = code.SetDifference(items, pt_set)
		print("In items, but not in PT:", table.concat(diff_set, ","))
	end

end

--/dump LibStub("LibPeriodicTable-3.1"):GetSetTable("Muffin.Flask")
--/dump AutoBarCategoryList["Muffin.Flask"].castList
--/dump AutoBarCategoryList["Muffin.Flask"].items
--/dump /run AutoBar:DebugItemCategory("Muffin.Flask")












-------------------------------------------------------------------------
--
-- AutoBar Scheduler
--
-------------------------------------------------------------------------

function AutoBar:PrintSchedulerStatus()
	print("ABSchedulerActive:", ABSchedulerActive, "ScheduledUpdate:", tick.ScheduledUpdate)
end


function AB.ABScheduleUpdate(p_update_id)

	if ((tick.ScheduledUpdate == nil) or (p_update_id < tick.ScheduledUpdate)) then
		tick.ScheduledUpdate = p_update_id;
	end

	if not ABSchedulerActive then
		C_Timer.After(ABSchedulerTickLength, AutoBar.ABSchedulerTick)
		ABSchedulerActive = true
	end

end


-- Each stage returns the next one to run
local STAGES = {
	[tick.ResetSearch] = function() return AB.ResetSearch() end,
	[tick.UpdateCategoriesID] = function() return AB.UpdateCategories() end,
	[tick.UpdateSpellsID] = function() return AB.UpdateSpells() end,
	[tick.UpdateObjectsID] = function() return AB.UpdateObjects() end,
	[tick.UpdateItemsID] = function() return AB.UpdateItems() end,
	[tick.UpdateAttributesID] = function() return AB.UpdateAttributes() end,
	[tick.UpdateActiveID] = function() return AB.UpdateActive() end,
	[tick.UpdateButtonsID] = function() return AB.UpdateButtons() end,
}

function AutoBar:ABSchedulerTick()
 	--if (tick.ScheduledUpdate ~= tick.UpdateCompleteID) then print("AutoBar:ABSchedulerTick", "ScheduledUpdate:", ABGData.TickScheduler.ScheduledUpdate); end;


	if(tick.ScheduledUpdate == nil or tick.ScheduledUpdate == tick.UpdateCompleteID) then	--Nothing scheduled to do, so return
		ABSchedulerActive = false
		return;
	end

	--If we're in combat, catch it on the next tick so we don't cause a hitch in gameplay
	if (AutoBar:IsInLockDown()) then
		C_Timer.After(ABSchedulerTickLengthCombat, AutoBar.ABSchedulerTick)
		return;
	end

	AB.LogEventStart("ABSchedulerTick")

	-- Clear the request before running the stage. If the stage asks for an earlier one, that request has to win.
	local run_stage = STAGES[tick.ScheduledUpdate]
	tick.ScheduledUpdate = nil
	local next_stage = run_stage()
	if (tick.ScheduledUpdate == nil or next_stage < tick.ScheduledUpdate) then
		tick.ScheduledUpdate = next_stage
	end

	if tick.ScheduledUpdate == tick.UpdateCompleteID then
		ABSchedulerActive = false
	else
		C_Timer.After(ABSchedulerTickLength, AutoBar.ABSchedulerTick)
	end

	AB.LogEventEnd("ABSchedulerTick")

end

function AB.ResetSearch()
	AB.LogEventStart("ResetSearch")

	local ret = tick.ResetSearch
	if (not InCombatLockdown()) then
		AutoBarSearch:Reset()

		AutoBar:BarButtonChanged()

		AB.UpdateAllLinear();

		ret = tick.UpdateCompleteID
	end

	AB.LogEventEnd("ResetSearch")

	return ret;
end

function AB.UpdateAllLinear()

	-- Used at login and when options change, so set up every button again
	AutoBarButton.setup_generation = AutoBarButton.setup_generation + 1

	AB.UpdateCategories()
	AB.UpdateSpells()
	AB.UpdateObjects()
	AB.UpdateItems()
	AB.UpdateAttributes()
	AB.UpdateActive()
	AB.UpdateButtons()

end



function AB.UpdateCategories()
	AB.LogEventStart("UpdateCategories")

	local ret = tick.UpdateSpellsID
	if (not InCombatLockdown()) then
		AB.UpdateCustomCategories()
	else
		ret = tick.UpdateCategoriesID
	end

	AB.LogEventEnd("UpdateCategories")

	return ret

end

function AB.UpdateSpells()
	AB.LogEventStart("AB.UpdateSpells")

	AutoBarSearch:ScanRegisteredSpells()
	AutoBarSearch:ScanRegisteredMacros()
	code.RefreshCategories()

	AB.LogEventEnd("AB.UpdateSpells")

	return tick.UpdateObjectsID;
end

function AB.UpdateObjects()

	AB.LogEventStart("AB.UpdateObjects")
	local barLayoutDBList = AutoBar.barLayoutDBList
	local bar
	for barKey, barDB in pairs(barLayoutDBList) do
		local matches_class = (barDB["allowed_class"] == "*") or (barDB["allowed_class"] == AutoBar.CLASS)
		--print("UpdateObjects", barKey, barDB["allowed_class"] .. " == " .. AutoBar.CLASS, matches_class)
		if (barDB.enabled and matches_class) then
			--print("UpdateObjects barKey " .. tostring(barKey) .. " AutoBar.CLASS " .. tostring(AutoBar.CLASS) .. " barDB[AutoBar.CLASS] " .. tostring(barDB[AutoBar.CLASS]))
			if (not AutoBar.barList[barKey]) then
				AutoBar.barList[barKey] = AB.bar:new(barKey)
			end
			bar = AutoBar.barList[barKey] ---@class Bar
			bar:UpdateObjects()
			AB.LibMMStickyFrames:SetFrameEnabled(bar.frame, true)
			AB.LibMMStickyFrames:SetFrameHidden(bar.frame, bar.sharedLayoutDB.hide)
			AB.LibMMStickyFrames:SetFrameText(bar.frame, bar.barName)
		elseif (AutoBar.barList[barKey]) then
			--print("UpdateObjects barKey " .. tostring(barKey) .. " Hide " .. tostring(AutoBar.barList[barKey].barName))
			bar = AutoBar.barList[barKey]
			bar.frame:Hide()
			AB.LibMMStickyFrames:SetFrameEnabled(bar.frame)
			AB.LibMMStickyFrames:SetFrameText(bar.frame, bar.barName)
		end
	end

	AB.LogEventEnd("AB.UpdateObjects")

	return tick.UpdateItemsID;

end


function AB.UpdateItems()

	AB.LogEventStart("AB.UpdateItems")

	if(tick.FullScanItemsFlag) then
		tick.FullScanItemsFlag = false;		-- Cleared first, since the scan can ask for another one
		AutoBarSearch:Reset();
	else
		AutoBarSearch:UpdateScan()
	end

	AB.LogEventEnd("AB.UpdateItems")

	return tick.UpdateAttributesID;

end

-- Based on the current Scan results, update the Button and Popup Attributes
-- Create Popup Buttons as needed
function AB.UpdateAttributes()
	AB.LogEventStart("AB.UpdateAttributes")
	for _bar_key, bar in pairs(AutoBar.barList) do
		bar:UpdateAttributes()
	end

	AB.LogEventEnd("AB.UpdateAttributes")

	return tick.UpdateActiveID;

end

-- Based on the current Scan results, Bars and their Buttons, determine the active Buttons
function AB.UpdateActive()
	AB.LogEventStart("AB.UpdateActive")
	for _bar_key, bar in pairs(AutoBar.barList) do
		bar:UpdateActive()
		bar:RefreshLayout()
	end

	AB.LogEventEnd("AB.UpdateActive")

	return tick.UpdateButtonsID;

end

local REFRESH_METHODS = { "UpdateCooldown", "UpdateCount", "UpdateHotkeys", "UpdateIcon", "UpdateUsable" }

-- Refresh what can change without the button's contents changing. UpdateAttributes takes care of the contents.
function AB.UpdateButtons()
	AB.LogEventStart("AB.UpdateButtons")
	local disabled_count, enabled_count = 0, 0

	for _button_name, button in pairs(AutoBar.buttonListDisabled) do
		--if (buttonKey == "AutoBarButtonCharge") then print("   AB.UpdateButtons Disabled " .. _button_name); end;
		button:Disable()
		--I don't see why we should update all of these if they're disabled.
		--button:UpdateCooldown()
		--button:UpdateCount()
		--button:UpdateHotkeys()
		--button:UpdateIcon()
		--button:UpdateUsable()
		disabled_count = disabled_count + 1
	end
	for button_key, button in pairs(AutoBar.buttonList) do
		assert(button.buttonDB.enabled, "In list but disabled " .. button_key)
		enabled_count = enabled_count + 1
	end
	for _, method in ipairs(REFRESH_METHODS) do
		local start = AB.ProfileStart()
		for _button_key, button in pairs(AutoBar.buttonList) do
			button[method](button)
		end
		AB.ProfileEnd(method, start)
	end
	AB.LogEventEnd("AB.UpdateButtons", " #buttons " .. tostring(enabled_count) .. "  " .. disabled_count)

	return tick.UpdateCompleteID;

end

