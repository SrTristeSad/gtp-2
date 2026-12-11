-- Luanti
-- Copyright (C) 2014 sapier
-- SPDX-License-Identifier: LGPL-2.1-or-later


local current_game
local valid_disabled_settings = {
	["enable_damage"]=true,
	["creative_mode"]=true,
	["enable_server"]=true,
}

-- Name and port stored to persist when updating the formspec
local current_name = core.settings:get("name")
local current_port = core.settings:get("port")

-- Currently chosen game in gamebar for theming and filtering
function current_game()
	return pkgmgr.find_by_gameid("minetest") or pkgmgr.find_by_gameid("minetest_game")
end

-- Apply menu changes from given game
function apply_game(game)
	core.settings:set("menu_last_game", game.id)
	menudata.worldlist:set_filtercriteria(game.id)

	mm_game_theme.set_game(game)

	local index = filterlist.get_current_index(menudata.worldlist,
		tonumber(core.settings:get("mainmenu_last_selected_world")))
	local last_path = core.settings:get("standalone_last_world_path")
	if last_path and last_path ~= "" then
		for i, world in ipairs(menudata.worldlist:get_list()) do
			if world.path == last_path then index = i; break end
		end
	end
	if not index or index < 1 then
		index = menudata.worldlist:size() > 0 and 1 or 0
		if index > 0 then
			core.settings:set("mainmenu_last_selected_world", menudata.worldlist:get_raw_index(index))
		end
	end
	menu_worldmt_legacy(index)
end


local function get_disabled_settings(game)
	if not game then
		return {}
	end

	local gameconfig = Settings(game.path .. "/game.conf")
	local disabled_settings = {}
	if gameconfig then
		local disabled_settings_str = (gameconfig:get("disabled_settings") or ""):split()
		for _, value in pairs(disabled_settings_str) do
			local state = false
			value = value:trim()
			if string.sub(value, 1, 1) == "!" then
				state = true
				value = string.sub(value, 2)
			end
			if valid_disabled_settings[value] then
				disabled_settings[value] = state
			else
				core.log("error", "Invalid disabled setting in game.conf: "..tostring(value))
			end
		end
	end
	return disabled_settings
end

local function get_formspec(tabview, name, tabdata)
	local game = current_game()
	local W, H = tabview.width, tabview.height
	local function tr(s) return fgettext(s) end
	local f = {
		"style_type[button;border=false;bgcolor=#344558;textcolor=#FFFFFF]",
		"style_type[button:hovered;bgcolor=#465D72]",
		"style[play,world_create;bgcolor=#39765B]",
		"style[world_delete;bgcolor=#713B43]",
		"box[0.25,0.25;9.1,6.55;#18232FEF]",
		"box[9.55,0.25;5.7,6.55;#18232FEF]",
		"label[0.65,0.65;" .. tr("Your worlds") .. "]",
		"label[9.95,0.65;" .. tr("World details") .. "]",
	}
	if not game then
		f[#f+1] = "textarea[0.65,1.25;8.2,2;;;" .. tr("The bundled game is missing. Reinstall the game files.") .. "]"
		return table.concat(f)
	end
	local list = menudata.worldlist:get_list()
	local index = filterlist.get_current_index(menudata.worldlist,
		tonumber(core.settings:get("mainmenu_last_selected_world"))) or 0
	if index < 1 or index > #list then index = #list > 0 and 1 or 0 end
	local world = list[index]
	f[#f+1] = "button[5.95,0.43;3,0.65;world_create;" .. tr("+ New world") .. "]"
	if #list == 0 then
		f[#f+1] = "textarea[0.65,2;8.2,2.2;;;" .. tr("No saved worlds yet. Create a world to start your adventure.") .. "]"
	else
		f[#f+1] = "textlist[0.65,1.2;8.3,5.15;sp_worlds;" .. menu_render_worldlist() .. ";" .. index .. ";false]"
	end
	if not world then
		f[#f+1] = "textarea[9.95,1.35;4.9,2;;;" .. tr("Choose a saved world to play or create a new one.") .. "]"
		return table.concat(f)
	end
	local disabled = get_disabled_settings(game)
	f[#f+1] = "textarea[9.95,1.08;4.9,0.95;;;" .. core.formspec_escape(world.name) .. "]"
	local y = 2.05
	for _, opt in ipairs({
		{"creative_mode","cb_creative_mode","Creative mode"},
		{"enable_damage","cb_enable_damage","Enable damage"},
		{"enable_server","cb_server","Host for friends"},
	}) do
		if disabled[opt[1]] == nil then
			f[#f+1] = ("checkbox[9.95,%.2f;%s;%s;%s]"):format(y,opt[2],tr(opt[3]),tostring(core.settings:get_bool(opt[1],false)))
			y = y + 0.48
		end
	end
	if core.settings:get_bool("enable_server") and disabled.enable_server == nil then
		f[#f+1] = "checkbox[9.95,3.52;cb_server_announce;" .. tr("Public listing") .. ";" .. tostring(core.settings:get_bool("server_announce",false)) .. "]"
		f[#f+1] = "field[9.95,4.05;3.35,0.65;te_playername;" .. tr("Name") .. ";" .. core.formspec_escape(current_name or "") .. "]"
		f[#f+1] = "field[13.4,4.05;1.45,0.65;te_serverport;" .. tr("Port") .. ";" .. core.formspec_escape(current_port or "30000") .. "]"
		f[#f+1] = "pwdfield[9.95,5.05;4.9,0.65;te_passwd;" .. tr("Password") .. "]"
		f[#f+1] = "button[9.95,5.98;4.9,0.65;play;" .. tr("Host world") .. "]"
	else
		f[#f+1] = "button[9.95,4.55;4.9,0.85;play;" .. tr("Play world") .. "]"
		f[#f+1] = "button[9.95,5.75;2.4,0.65;world_configure;" .. tr("World options") .. "]"
		f[#f+1] = "button[12.45,5.75;2.4,0.65;world_delete;" .. tr("Delete") .. "]"
	end
	return table.concat(f)
end

local function main_button_handler(this, fields, name, tabdata)

	assert(name == "local")

	if fields.game_open_cdb then
		local maintab = ui.find_by_name("maintab")
		local dlg = create_contentdb_dlg("game")
		dlg:set_parent(maintab)
		maintab:hide()
		dlg:show()
		return true
	end

	if this.dlg_create_world_closed_at == nil then
		this.dlg_create_world_closed_at = 0
	end

	local world_doubleclick = false

	if fields["te_playername"] then
		current_name = fields["te_playername"]
	end

	if fields["te_serverport"] then
		current_port = fields["te_serverport"]
	end

	if fields["sp_worlds"] ~= nil then
		local event = core.explode_textlist_event(fields["sp_worlds"])
		local selected = core.get_textlist_index("sp_worlds")

		menu_worldmt_legacy(selected)

		if event.type == "DCL" then
			world_doubleclick = true
		end

		if event.type == "CHG" and selected ~= nil then
			core.settings:set("mainmenu_last_selected_world",
				menudata.worldlist:get_raw_index(selected))
			local world = menudata.worldlist:get_list()[selected]
			if world then core.settings:set("standalone_last_world_path", world.path) end
			return true
		end
	end

	if menu_handle_key_up_down(fields,"sp_worlds","mainmenu_last_selected_world") then
		local raw = tonumber(core.settings:get("mainmenu_last_selected_world"))
		local world = raw and menudata.worldlist:get_raw_element(raw)
		if world then
			core.settings:set("standalone_last_world_path",world.path)
			menu_worldmt_legacy(filterlist.get_current_index(menudata.worldlist,raw))
		end
		return true
	end

	if fields["cb_creative_mode"] then
		core.settings:set("creative_mode", fields["cb_creative_mode"])
		local selected = core.get_textlist_index("sp_worlds")
		menu_worldmt(selected, "creative_mode", fields["cb_creative_mode"])

		return true
	end

	if fields["cb_enable_damage"] then
		core.settings:set("enable_damage", fields["cb_enable_damage"])
		local selected = core.get_textlist_index("sp_worlds")
		menu_worldmt(selected, "enable_damage", fields["cb_enable_damage"])

		return true
	end

	if fields["cb_server"] then
		core.settings:set("enable_server", fields["cb_server"])

		return true
	end

	if fields["cb_server_announce"] then
		core.settings:set("server_announce", fields["cb_server_announce"])
		local selected = core.get_textlist_index("sp_worlds")
		menu_worldmt(selected, "server_announce", fields["cb_server_announce"])

		return true
	end

	if fields["play"] ~= nil or world_doubleclick or fields["key_enter"] then
		local enter_key_duration = core.get_us_time() - this.dlg_create_world_closed_at
		if world_doubleclick and enter_key_duration <= 200000 then -- 200 ms
			this.dlg_create_world_closed_at = 0
			return true
		end

		local selected = core.get_textlist_index("sp_worlds")
		if not selected or selected < 1 or selected > menudata.worldlist:size() then return true end
		gamedata.selected_world = menudata.worldlist:get_raw_index(selected)

		if gamedata.selected_world == 0 then
			return true
		end

		-- Update last game
		local world = menudata.worldlist:get_raw_element(gamedata.selected_world)
		local game_obj
		if world then
			core.settings:set("standalone_last_world_path", world.path)
			game_obj = pkgmgr.find_by_gameid(world.gameid)
			core.settings:set("menu_last_game", game_obj.id)
		end

		local disabled_settings = get_disabled_settings(game_obj)
		for k, _ in pairs(valid_disabled_settings) do
			local v = disabled_settings[k]
			if v ~= nil then
				if k == "enable_server" and v == true then
					error("Setting 'enable_server' cannot be force-enabled! The game.conf needs to be fixed.")
				end
				core.settings:set_bool(k, disabled_settings[k])
			end
		end

		if core.settings:get_bool("enable_server") then
			gamedata.mode       = "host"
			gamedata.playername = fields["te_playername"]
			gamedata.password   = fields["te_passwd"]
			gamedata.port       = tonumber(fields["te_serverport"] or current_port or "30000")
			if not gamedata.port or gamedata.port < 1 or gamedata.port > 65535 or gamedata.port % 1 ~= 0 then
				gamedata.errormessage = fgettext_ne("Enter a valid port (1-65535)")
				return true
			end
			gamedata.address    = ""

			core.settings:set("port",gamedata.port)
			if fields["te_serveraddr"] ~= nil then
				core.settings:set("bind_address",fields["te_serveraddr"])
			end
		else
			gamedata.mode = "singleplayer"
		end

		core.start()
		return true
	end

	if fields["world_create"] ~= nil then
		this.dlg_create_world_closed_at = 0
		local create_world_dlg = create_create_world_dlg()
		create_world_dlg:set_parent(this)
		this:hide()
		create_world_dlg:show()
		return true
	end

	if fields["world_delete"] ~= nil then
		local selected = core.get_textlist_index("sp_worlds")
		if selected ~= nil and
			selected <= menudata.worldlist:size() then
			local world = menudata.worldlist:get_list()[selected]
			if world ~= nil and
				world.name ~= nil and
				world.name ~= "" then
				local index = menudata.worldlist:get_raw_index(selected)
				local delete_world_dlg = create_delete_world_dlg(world.name,index)
				delete_world_dlg:set_parent(this)
				this:hide()
				delete_world_dlg:show()
			end
		end

		return true
	end

	if fields["world_configure"] ~= nil then
		local selected = core.get_textlist_index("sp_worlds")
		if selected ~= nil then
			local configdialog =
				create_configure_world_dlg(
						menudata.worldlist:get_raw_index(selected))

			if (configdialog ~= nil) then
				configdialog:set_parent(this)
				this:hide()
				configdialog:show()
			end
		end

		return true
	end
end

local function on_change(type)
	if type == "ENTER" then
		local game = current_game()
		if game then
			apply_game(game)
		else
			mm_game_theme.set_engine()
		end

	elseif type == "LEAVE" then
		menudata.worldlist:set_filtercriteria(nil)
		local gamebar = ui.find_by_name("game_button_bar")
		if gamebar then
			gamebar:hide()
		end
	end
end

--------------------------------------------------------------------------------
return {
	name = "local",
	caption = fgettext("Play"),
	cbf_formspec = get_formspec,
	cbf_button_handler = main_button_handler,
	on_change = on_change
}
