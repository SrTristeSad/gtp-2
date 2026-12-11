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
		"formspec_version[6]size[14,8,false]bgcolor[#111923EE;true]",
		"style_type[button;border=false;bgcolor=#344558;textcolor=#FFFFFF]",
		"style_type[button:hovered;bgcolor=#465D72]",
		"style[world_create_confirm;bgcolor=#39765B]",
		"label[0.5,0.42;" .. tr("Create a new world") .. "]",
		"box[0.35,0.95;6.45,5.75;#202D3B]",
		"box[7,0.95;6.65,5.75;#202D3B]",
		"label[0.7,1.28;" .. tr("World identity") .. "]",
		"field[0.7,1.95;5.75,0.75;world_name;" .. tr("World name") .. ";" .. esc(d.name) .. "]",
		"field_close_on_enter[world_name;false]",
		"field[0.7,3.05;5.75,0.75;world_seed;" .. tr("Seed (optional)") .. ";" .. esc(d.seed) .. "]",
		"field_close_on_enter[world_seed;false]",
		"label[0.7,4.18;" .. tr("Game mode") .. "]",
		"dropdown[0.7,4.48;5.75,0.75;world_mode;" .. tr("Survival") .. "," .. tr("Creative") .. ";" .. d.mode .. ";true]",
		"textarea[0.7,5.47;5.75,0.9;;;" .. (d.mode == 1 and tr("Gather resources and build with damage enabled.") or tr("Build freely without damage.")) .. "]",
		"label[7.35,1.28;" .. tr("Terrain") .. "]",
	}
	local labels = {}
	for _, t in ipairs(d.terrains) do labels[#labels+1] = tr(t[2]) end
	local terrain = d.terrains[d.terrain]
	if terrain then
		f[#f+1] = "dropdown[7.35,1.7;5.95,0.75;world_terrain;" .. table.concat(labels,",") .. ";" .. d.terrain .. ";true]"
		f[#f+1] = "textarea[7.35,2.65;5.95,1.05;;;" .. tr(terrain[3]) .. "]"
		if terrain[1] ~= "singlenode" then
			for i,opt in ipairs({{"caves","Caves"},{"dungeons","Underground structures"},{"decorations","Trees and plants"}}) do
				f[#f+1] = ("checkbox[7.35,%.2f;world_flag_%s;%s;%s]"):format(3.85+(i-1)*0.53,opt[1],tr(opt[2]),tostring(d.flags[opt[1]] == true))
			end
			if terrain[1] == "flat" then
				f[#f+1] = "checkbox[7.35,5.55;world_lakes;" .. tr("Lakes") .. ";" .. tostring(d.flat.lakes == true) .. "]"
			end
		end
	end
	if d.error then f[#f+1] = "label[0.5,7.0;" .. esc(d.error) .. "]" end
	f[#f+1] = "button[0.5,7.35;3.1,0.5;world_create_cancel;" .. tr("Back") .. "]"
	f[#f+1] = "button[5.25,7.18;3.6,0.65;world_create_save;" .. tr("Create only") .. "]" ..
		"button[9.1,7.18;4.4,0.65;world_create_confirm;" .. tr("Create and play") .. "]"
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
		name = "", seed = "", mode = 1, terrain = 1,
		terrains = available_terrains(),
		flags = core.settings:get_flags("mg_flags") or {},
		flat = core.settings:get_flags("mgflat_spflags") or {},
	}
	return d
end
