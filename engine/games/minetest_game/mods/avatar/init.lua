-- SPDX-License-Identifier: MIT
local S = minetest.get_translator("avatar")
local esc = minetest.formspec_escape
local metadata_key = "avatar:appearance_v1"
local wardrobe = dofile(minetest.get_modpath("avatar") .. "/wardrobe.lua")
local palettes = {
	skin = { "#F4CFAD", "#DCA47C", "#AD704E", "#75472F", "#4B3027" },
	hair = { "#392B27", "#80532C", "#C7A05B", "#9E4A31", "#D5D4D1", "#252B37" },
	shirt = { "#4F8FAD", "#548D64", "#B35B58", "#E2C37C", "#A287C3", "#343E50", "#D3D5D6" },
	pants = { "#405675", "#5B493C", "#555D51", "#242B36", "#A9ADB5" },
}
local choices = {
	{key="skin", label="Skin tone", colors=palettes.skin},
	{key="style", label="Hair style", count=3},
	{key="hair", label="Hair color", colors=palettes.hair},
	{key="shirt", label="Shirt", colors=palettes.shirt},
	{key="pants", label="Trousers", colors=palettes.pants},
}

local function normalize(value)
	value = type(value) == "table" and value or {}
	local result = { original = value.original ~= false }
	for _, choice in ipairs(choices) do
		local n = tonumber(value[choice.key])
		local count = choice.count or #choice.colors
		if not n or n ~= math.floor(n) or n < 1 or n > count then n = 1 end
		result[choice.key] = n
	end
	return result
end

local function load_appearance(player)
	local raw = player:get_meta():get_string(metadata_key)
	return normalize(raw ~= "" and minetest.parse_json(raw) or nil)
end

local function tinted(name, color)
	return "(" .. name .. "^[multiply:" .. color .. ")"
end

local function texture(value)
	local d = normalize(value)
	if d.original then return "character.png" end
	local parts = {
		"avatar_skin.png^[multiply:" .. palettes.skin[d.skin],
		tinted("avatar_shirt.png", palettes.shirt[d.shirt]),
		tinted("avatar_pants.png", palettes.pants[d.pants]),
		"avatar_details.png",
	}
	if d.style ~= 3 then
		parts[#parts+1] = tinted(d.style == 1 and "avatar_hair_short.png" or "avatar_hair_long.png", palettes.hair[d.hair])
	end
	-- Group the first tint so it cannot affect later layers.
	parts[1] = "(" .. parts[1] .. ")"
	return table.concat(parts, "^")
end

local function supported(player)
	local props = player:get_properties()
	return props.visual == "mesh" and props.mesh == "character.b3d"
end

local function apply(player, d)
	if not supported(player) then return false end
	player_api.set_textures(player, {wardrobe.compose(player, texture(d))})
	return true
end

minetest.register_on_joinplayer(function(player)
	-- player_api has already registered the default model.
	wardrobe.prepare(player)
	local d = load_appearance(player)
	apply(player, d)
	-- Refresh the inventory preview after appearance initialization.
	local name = player:get_player_name()
	minetest.after(0, function()
		local p = minetest.get_player_by_name(name)
		if p and sfinv.enabled then sfinv.set_player_inventory_formspec(p) end
	end)
end)

local function draft(player, context)
	if not context.avatar_draft then context.avatar_draft = load_appearance(player) end
	return context.avatar_draft
end

local function render(self, player, context)
	local d = draft(player, context)
	local f = {
		"box[0.25,0.65;4.6,6.75;#202D3B]",
		"box[5.1,0.65;6.65,6.75;#202D3B]",
		"label[0.55,0.95;" .. esc(S("Character preview")) .. "]",
		"model[0.6,1.25;3.9,5.5;avatar_model;character.b3d;" ..
			esc(wardrobe.compose(player, texture(d))) .. ";0,160;false;true;0,0;0]",
		"label[0.55,7.05;" .. esc(S("Drag to rotate")) .. "]",
		"style[avatar_save;bgcolor=#39765B]",
		"label[5.45,0.95;" .. esc(S("Appearance")) .. "]",
		"button[5.45,1.25;2.95,0.65;avatar_original;" .. esc(S("Original")) .. "]",
		"button[8.55,1.25;2.85,0.65;avatar_custom;" .. esc(S("Custom")) .. "]",
	}
	local names = {S("Short"), S("Long"), S("No hair")}
	for i, choice in ipairs(choices) do
		local y = 2.12 + (i-1)*0.76
		f[#f+1] = ("label[5.45,%.2f;%s]"):format(y+0.28,esc(S(choice.label)))
		local index = d[choice.key]
		f[#f+1] = ("button[8.1,%.2f;0.55,0.55;avatar_prev_%s;<]"):format(y,choice.key)
		f[#f+1] = ("button[10.85,%.2f;0.55,0.55;avatar_next_%s;>]"):format(y,choice.key)
		if choice.colors then
			f[#f+1] = ("box[8.85,%.2f;0.7,0.5;%s]"):format(y,choice.colors[index])
			f[#f+1] = ("label[9.75,%.2f;%d / %d]"):format(y+0.25,index,#choice.colors)
		else
			f[#f+1] = ("label[8.85,%.2f;%s]"):format(y+0.25,esc(names[index]))
		end
	end
	f[#f+1] = "button[5.45,6.15;2.85,0.65;avatar_reset;" .. esc(S("Reset")) .. "]"
	f[#f+1] = "button[8.55,6.15;2.85,0.65;avatar_save;" .. esc(S("Apply")) .. "]"
	local msg = context.avatar_notice or (d.original and S("Original appearance") or S("Custom appearance"))
	f[#f+1] = "label[5.45,7.1;" .. esc(msg) .. "]"
	return sfinv.make_formspec(player, context, table.concat(f), false, "formspec_version[6]size[12,8]")
end

sfinv.register_page("avatar:appearance", {
	title = S("Character"),
	is_in_nav = function(self, player) return supported(player) end,
	get = render,
	on_enter = function(self, player, context)
		context.avatar_draft = load_appearance(player)
		context.avatar_notice = nil
	end,
	on_leave = function(self, player, context)
		context.avatar_draft = nil
		context.avatar_notice = nil
	end,
	on_player_receive_fields = function(self, player, context, fields)
		if not supported(player) then return false end
		if fields.quit then context.avatar_draft = nil; context.avatar_notice = nil; return false end
		local d = draft(player, context)
		local changed = false
		if fields.avatar_original then d.original = true; changed = true
		elseif fields.avatar_custom then d.original = false; changed = true
		elseif fields.avatar_reset then context.avatar_draft = load_appearance(player); changed = true
		elseif fields.avatar_save then
			if apply(player, d) then
				player:get_meta():set_string(metadata_key, minetest.write_json(normalize(d)))
				context.avatar_notice = S("Appearance saved")
				sfinv.set_player_inventory_formspec(player, context)
			end
			return true
		else
			for _, choice in ipairs(choices) do
				local key = choice.key
				local step = fields["avatar_prev_"..key] and -1 or (fields["avatar_next_"..key] and 1 or 0)
				if step ~= 0 then
					d[key] = (d[key]-1+step) % (choice.count or #choice.colors)+1
					d.original = false
					changed = true
					break
				end
			end
		end
		if changed then
			context.avatar_notice = nil
			sfinv.set_player_inventory_formspec(player, context)
			return true
		end
		return false
	end,
})

wardrobe.register(function(player) apply(player, load_appearance(player)) end, supported)
