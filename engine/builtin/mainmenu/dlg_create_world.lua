-- Luanti
-- Copyright (C) 2014 sapier
-- SPDX-License-Identifier: LGPL-2.1-or-later
-- Standalone game world creation UI.
local function tr(s) return fgettext(s) end
local function esc(s) return core.formspec_escape(s or "") end
local function available_terrains()
	local installed = core.get_mapgen_names()
	local result = {}
	for _, entry in ipairs({
		{"v7","Natural landscape","Mountains, rivers and varied terrain."},
		{"flat","Flat world","A level canvas for building."},
		{"valleys","River valleys","River systems and valleys."},
		{"carpathian","Mountainous","Large mountain ranges and valleys."},
		{"v5","Classic landscape","Rolling terrain and varied shapes."},
		{"v6","Classic biomes","Traditional terrain and biomes."},
		{"fractal","Fractal landscape","Unusual mathematical landforms."},
		{"singlenode","Empty world","An empty map for custom generation."},
	}) do
		if table.indexof(installed,entry[1]) ~= -1 then result[#result+1] = entry end
	end
	return result
end

local function flags_string(flags)
	local entries = {}
	for k,v in pairs(flags) do entries[#entries+1] = v and k or ("no" .. k) end
	table.sort(entries)
	return table.concat(entries,",")
end

local function formspec(d)
	local f = {
		"formspec_version[6]size[13,8,false]bgcolor[#222222DD;true]",
		"style_type[button;border=true;bgcolor=#777777;textcolor=#FFFFFF]",
		"style_type[button:hovered;bgcolor=#969696]",
		"label[5.0,0.42;" .. tr("Create new world") .. "]",
		"box[0.4,1.5;12.2,5.2;#191919E8]",
		"button[0.4,0.85;4,0.6;world_page_game;" .. tr("Game") .. "]",
		"button[4.5,0.85;4,0.6;world_page_world;" .. tr("World") .. "]",
		"button[8.6,0.85;4,0.6;world_page_more;" .. tr("More") .. "]",
	}
	local terrain = d.terrains[d.terrain]
	if d.page == "game" then
		f[#f+1] = "field[3.2,2.35;6.6,0.8;world_name;" .. tr("World name") .. ";" .. esc(d.name) .. "]"
		f[#f+1] = "field_close_on_enter[world_name;false]"
		f[#f+1] = "label[3.2,3.55;" .. tr("Game mode") .. "]"
		f[#f+1] = "dropdown[3.2,3.85;6.6,0.8;world_mode;" .. tr("Survival") .. "," .. tr("Creative") .. ";" .. d.mode .. ";true]"
		f[#f+1] = "textarea[3.2,4.95;6.6,1.25;;;" .. (d.mode == 1 and tr("Gather resources and build with damage enabled.") or tr("Build freely without damage.")) .. "]"
	elseif d.page == "world" then
		f[#f+1] = "field[3.2,2.35;6.6,0.8;world_seed;" .. tr("Seed (optional)") .. ";" .. esc(d.seed) .. "]"
		f[#f+1] = "field_close_on_enter[world_seed;false]"
		local labels = {}
		for _, t in ipairs(d.terrains) do labels[#labels+1] = tr(t[2]) end
		if terrain then
			f[#f+1] = "label[3.2,3.55;" .. tr("Terrain") .. "]"
			f[#f+1] = "dropdown[3.2,3.85;6.6,0.8;world_terrain;" .. table.concat(labels,",") .. ";" .. d.terrain .. ";true]"
			f[#f+1] = "textarea[3.2,4.95;6.6,1.25;;;" .. tr(terrain[3]) .. "]"
		end
	elseif terrain and terrain[1] ~= "singlenode" then
		for i,opt in ipairs({{"caves","Caves"},{"dungeons","Underground structures"},{"decorations","Trees and plants"}}) do
			f[#f+1] = ("checkbox[3.2,%.2f;world_flag_%s;%s;%s]"):format(2.25+(i-1)*0.85,opt[1],tr(opt[2]),tostring(d.flags[opt[1]] == true))
		end
		if terrain[1] == "flat" then
			f[#f+1] = "checkbox[3.2,4.8;world_lakes;" .. tr("Lakes") .. ";" .. tostring(d.flat.lakes == true) .. "]"
		end
	else
		f[#f+1] = "label[3.2,2.7;" .. tr("No additional options for this terrain.") .. "]"
	end
	if d.error then f[#f+1] = "label[0.5,6.95;" .. esc(d.error) .. "]" end
	f[#f+1] = "button[0.5,7.3;3.9,0.6;world_create_cancel;" .. tr("Back") .. "]"
	f[#f+1] = "button[4.55,7.3;3.9,0.6;world_create_save;" .. tr("Create only") .. "]"
	f[#f+1] = "button[8.6,7.3;3.9,0.6;world_create_confirm;" .. tr("Create and play") .. "]"
	return table.concat(f)
end

local function handle(self, fields)
	local d = self.data
	if fields.world_create_cancel then self:delete(); return true end
	if fields.world_name ~= nil then d.name = fields.world_name end
	if fields.world_seed ~= nil then d.seed = fields.world_seed end
	if fields.world_mode then
		local n = tonumber(fields.world_mode)
		if n == 1 or n == 2 then d.mode = n end
	end
	if fields.world_terrain then
		local n = tonumber(fields.world_terrain)
		if n and d.terrains[n] then d.terrain = n end
	end
	for _,k in ipairs({"caves","dungeons","decorations"}) do
		local v = fields["world_flag_" .. k]
		if v ~= nil then d.flags[k] = v == "true" end
	end
	if fields.world_lakes ~= nil then d.flat.lakes = fields.world_lakes == "true" end
	for _, page in ipairs({"game","world","more"}) do
		if fields["world_page_"..page] then d.page = page; return true end
	end
	if not fields.world_create_confirm and not fields.world_create_save then
		return fields.world_mode ~= nil or fields.world_terrain ~= nil or fields.world_lakes ~= nil or
			fields.world_flag_caves ~= nil or fields.world_flag_dungeons ~= nil or fields.world_flag_decorations ~= nil
	end
	local name = d.name:trim()
	local game = pkgmgr.find_by_gameid("minetest") or pkgmgr.find_by_gameid("minetest_game")
	local terrain = d.terrains[d.terrain]
	d.error = nil
	if not game or not terrain then d.error = fgettext_ne("Game files or terrain generator missing."); return true end
	if name == "" then d.error = fgettext_ne("Enter a world name."); return true end
	if #name > 64 or name:find("[%c/\\:*?\"<>|]") or name == "." or name == ".." or name:sub(-1) == "." then
		d.error = fgettext_ne("Use a valid name up to 64 bytes."); return true
	end
	if menudata.worldlist:uid_exists_raw(name) then d.error = fgettext_ne("A world with that name already exists."); return true end
	local settings = {
		fixed_map_seed = d.seed,
		mg_name = terrain[1],
		mg_flags = flags_string(d.flags),
		mgflat_spflags = flags_string(d.flat),
	}
	local msg = core.create_world(name,game.id,settings)
	if msg then d.error = msg; return true end
	core.settings:set("menu_last_game",game.id)
	menudata.worldlist:set_filtercriteria(game.id)
	menudata.worldlist:refresh()
	local raw = menudata.worldlist:raw_index_by_uid(name)
	if raw and raw > 0 then
		core.settings:set("mainmenu_last_selected_world",raw)
		local index = filterlist.get_current_index(menudata.worldlist,raw)
		if index and index > 0 then
			local world = menudata.worldlist:get_list()[index]
			if world then core.settings:set("standalone_last_world_path",world.path) end
			local creative = tostring(d.mode == 2)
			local damage = tostring(d.mode == 1)
			menu_worldmt(index,"creative_mode",creative)
			menu_worldmt(index,"enable_damage",damage)
			core.settings:set("creative_mode",creative)
			core.settings:set("enable_damage",damage)
		end
	end
	core.settings:set_bool("enable_server",false)
	self.parent.dlg_create_world_closed_at = core.get_us_time()
	self:delete()
	if fields.world_create_confirm and raw and raw > 0 then
		gamedata.mode = "singleplayer"
		gamedata.selected_world = raw
		core.start()
	end
	return true
end

function create_create_world_dlg()
	local d = dialog_create("sp_create_world",formspec,handle,nil)
	d.data = {
		name = "", seed = "", mode = 1, terrain = 1, page = "game",
		terrains = available_terrains(),
		flags = core.settings:get_flags("mg_flags") or {},
		flat = core.settings:get_flags("mgflat_spflags") or {},
	}
	return d
end
