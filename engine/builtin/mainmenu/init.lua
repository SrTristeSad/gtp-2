-- Luanti
-- Copyright (C) 2014 sapier
-- SPDX-License-Identifier: LGPL-2.1-or-later

MAIN_TAB_W = 15.5
MAIN_TAB_H = 7.1
TABHEADER_H = 0.85
GAMEBAR_H = 0
GAMEBAR_OFFSET_DESKTOP = 0
GAMEBAR_OFFSET_TOUCH = 0

local menupath = core.get_mainmenu_path()
local basepath = core.get_builtin_path()
defaulttexturedir = core.get_texturepath_share() .. DIR_DELIM .. "base" ..
					DIR_DELIM .. "pack" .. DIR_DELIM

dofile(basepath .. "common" .. DIR_DELIM .. "menu.lua")
dofile(basepath .. "common" .. DIR_DELIM .. "filterlist.lua")
dofile(basepath .. "fstk" .. DIR_DELIM .. "buttonbar.lua")
dofile(basepath .. "fstk" .. DIR_DELIM .. "dialog.lua")
dofile(basepath .. "fstk" .. DIR_DELIM .. "tabview.lua")
dofile(basepath .. "fstk" .. DIR_DELIM .. "ui.lua")
dofile(menupath .. DIR_DELIM .. "async_event.lua")
dofile(menupath .. DIR_DELIM .. "common.lua")
dofile(menupath .. DIR_DELIM .. "serverlistmgr.lua")
dofile(menupath .. DIR_DELIM .. "game_theme.lua")
dofile(menupath .. DIR_DELIM .. "content" .. DIR_DELIM .. "init.lua")

dofile(menupath .. DIR_DELIM .. "dlg_config_world.lua")
dofile(basepath .. "common" .. DIR_DELIM .. "settings" .. DIR_DELIM .. "init.lua")
dofile(menupath .. DIR_DELIM .. "dlg_confirm_exit.lua")
dofile(menupath .. DIR_DELIM .. "dlg_create_world.lua")
dofile(menupath .. DIR_DELIM .. "dlg_delete_content.lua")
dofile(menupath .. DIR_DELIM .. "dlg_delete_world.lua")
dofile(menupath .. DIR_DELIM .. "dlg_register.lua")
dofile(menupath .. DIR_DELIM .. "dlg_rename_modpack.lua")
dofile(menupath .. DIR_DELIM .. "dlg_version_info.lua")
dofile(menupath .. DIR_DELIM .. "dlg_reinstall_mtg.lua")
dofile(menupath .. DIR_DELIM .. "dlg_rebind_keys.lua")
dofile(menupath .. DIR_DELIM .. "dlg_clients_list.lua")
dofile(menupath .. DIR_DELIM .. "dlg_server_list_mods.lua")

local tabs = {
	content  = dofile(menupath .. DIR_DELIM .. "tab_content.lua"),
	about = dofile(menupath .. DIR_DELIM .. "tab_about.lua"),
	local_game = dofile(menupath .. DIR_DELIM .. "tab_local.lua"),
	play_online = dofile(menupath .. DIR_DELIM .. "tab_online.lua")
}


-- Standalone landing page. Keep the bundled game's id stable for old saves.
local function bundled_game()
	return pkgmgr.find_by_gameid("minetest") or pkgmgr.find_by_gameid("minetest_game")
end

local function resume_world()
	local game = bundled_game()
	if not game then return false end
	menudata.worldlist:refresh()
	menudata.worldlist:set_filtercriteria(game.id)
	local raw = tonumber(core.settings:get("mainmenu_last_selected_world"))
	local index = raw and filterlist.get_current_index(menudata.worldlist, raw)
	local saved_path = core.settings:get("standalone_last_world_path")
	if saved_path and saved_path ~= "" then
		index = nil
		for i, world in ipairs(menudata.worldlist:get_list()) do
			if world.path == saved_path then
				index = i
				raw = menudata.worldlist:get_raw_index(i)
				break
			end
		end
	end
	if not index or index < 1 or index > menudata.worldlist:size() then return false end
	menu_worldmt_legacy(index)
	core.settings:set("menu_last_game", game.id)
	core.settings:set_bool("enable_server", false)
	gamedata.mode = "singleplayer"
	gamedata.selected_world = raw
	core.start()
	return true
end

local home_tab = {
	name = "home",
	caption = fgettext("Home"),
	cbf_formspec = function()
		return "style_type[button;border=true;bgcolor=#777777;textcolor=#FFFFFF]" ..
			"style_type[button:hovered;bgcolor=#969696]" ..
			"style_type[label;font=bold;font_size=+8]" ..
			"label[5.0,0.65;" .. fgettext("GTP-2") .. "]" ..
			"style_type[label;font=normal;font_size=+0]" ..
			"button[4.25,1.65;7,0.8;home_worlds;" .. fgettext("Singleplayer") .. "]" ..
			"button[4.25,2.65;7,0.8;home_online;" .. fgettext("Multiplayer") .. "]" ..
			"button[4.25,3.65;7,0.8;home_play;" .. fgettext("Continue playing") .. "]" ..
			"button[4.25,5.1;3.4,0.8;home_settings;" .. fgettext("Settings") .. "]" ..
			"button[7.85,5.1;3.4,0.8;home_exit;" .. fgettext("Quit game") .. "]"
	end,
	cbf_button_handler = function(self, fields)
		if fields.home_play then
			if not resume_world() then self:set_tab("local") end
			return true
		elseif fields.home_worlds then self:set_tab("local"); return true
		elseif fields.home_online then self:set_tab("online"); return true
		elseif fields.home_new then
			self:set_tab("local")
			local dlg = create_create_world_dlg()
			dlg:set_parent(self); self:hide(); dlg:show(); return true
		elseif fields.home_settings then
			local dlg = create_settings_dlg()
			dlg:set_parent(self); self:hide(); dlg:show(); return true
		elseif fields.home_exit then
			local dlg = create_exit_dialog()
			dlg:set_parent(self); self:hide(); dlg:show(); return true
		end
		return false
	end,
	on_change = function(event)
		if event == "ENTER" then
			local game = bundled_game()
			if game then mm_game_theme.set_game(game) else mm_game_theme.set_engine(true) end
			core.set_topleft_text("")
			mm_game_theme.clear_single("header")
			mm_game_theme.clear_single("footer")
		end
	end,
}

local function main_event_handler(tabview, event)
	if event == "MenuQuit" then
		if tabview.current_tab ~= "home" then tabview:set_tab("home"); return true end
		local show_dialog = core.settings:get_bool("enable_esc_dialog")
		if not ui.childlist["mainmenu_quit_confirm"] and show_dialog then
			tabview:hide()
			local dlg = create_exit_dialog()
			dlg:set_parent(tabview)
			dlg:show()
		else
			core.close()
		end
		return true
	end
	return true
end

local function init_globals()
	-- Permanent warning if on an unoptimized debug build
	if core.is_debug_build() then
		local set_topleft_text = core.set_topleft_text
		core.set_topleft_text = function(s)
			s = (s or "") .. "\n"
			s = s .. core.colorize("#f22", core.gettext("Debug build, expect worse performance"))
			set_topleft_text(s)
		end
	end

	-- Init gamedata
	gamedata.worldindex = 0

	menudata.worldlist = filterlist.create(
		core.get_worlds,
		compare_worlds,
		-- Unique id comparison function
		function(element, uid)
			return element.name == uid
		end,
		-- Filter function
		function(element, gameid)
			-- Keep in sync with the logic in pkgmgr.find_by_gameid
			local el_gameid = pkgmgr.normalize_game_id(element.gameid)
			if el_gameid == gameid then
				return true
			end
			local game = pkgmgr.find_by_gameid(el_gameid)
			if (not game or game.id ~= el_gameid)
					and pkgmgr.find_by_gameid(gameid)
				and (pkgmgr.find_by_gameid(gameid).aliases or {})[el_gameid] then
				return true
			end
			return false
		end
	)

	menudata.worldlist:add_sort_mechanism("alphabetic", sort_worlds_alphabetic)
	menudata.worldlist:set_sortmode("alphabetic")

	mm_game_theme.init()
	mm_game_theme.set_engine() -- This is just a fallback.

	-- Create main tabview
	local tv_main = tabview_create("maintab", {x = MAIN_TAB_W, y = MAIN_TAB_H}, {x = 0, y = 0})

	tv_main:set_autosave_tab(false)
	tv_main.standalone_navigation = true
	tv_main:add(home_tab)
	tv_main:add(tabs.local_game)
	tv_main:add(tabs.play_online)

	tv_main:set_global_event_handler(main_event_handler)
	tv_main:set_fixed_size(false)



	ui.set_default("maintab")
	tv_main:show()
	ui.update()

	-- synchronous, chain parents to only show one at a time
	local parent = tv_main
	parent = migrate_keybindings(parent)

	-- Migrate the old I/E bindings once, including portable builds that
	-- temporarily use the upstream executable. Preserve custom mappings.
	if not core.settings:get_bool("standalone_controls_v1", false) then
		local inv = core.settings:get("keymap_inventory")
		local aux = core.settings:get("keymap_aux1")
		if inv == "SYSTEM_SCANCODE_12|GAMEPAD_BUTTON_3" or inv == "SYSTEM_SCANCODE_12" then
			if aux == "SYSTEM_SCANCODE_8|GAMEPAD_BUTTON_2" or aux == "SYSTEM_SCANCODE_8" then
				core.settings:set("keymap_aux1", aux:gsub("SYSTEM_SCANCODE_8", "SYSTEM_SCANCODE_224"))
			end
			core.settings:set("keymap_inventory", inv:gsub("SYSTEM_SCANCODE_12", "SYSTEM_SCANCODE_8"))
		end
		core.settings:set_bool("standalone_controls_v1", true)
	end


	-- asynchronous, will only be shown if we're still on "maintab"

end

assert(os.execute == nil)
init_globals()
