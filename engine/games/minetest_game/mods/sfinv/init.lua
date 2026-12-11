-- sfinv/init.lua

dofile(minetest.get_modpath("sfinv") .. "/api.lua")
local S = minetest.get_translator("sfinv")
local esc = minetest.formspec_escape

sfinv.register_page("sfinv:crafting", {
	title = S("Inventory"),
	get = function(self, player, context)
		local props = player:get_properties()
		local model = ""
		if props.visual == "mesh" and props.mesh and props.mesh ~= "" then
			local textures = {}
			for _, texture in ipairs(props.textures or {}) do
				textures[#textures + 1] = esc(texture)
			end
			model = "model[0.95,1.85;3.0,4.5;player_preview;" ..
				esc(props.mesh) .. ";" .. table.concat(textures, ",") ..
				";0,160;false;true;0,0;0]"
		end
		return sfinv.make_catalog_formspec(player, context,
			"box[0.65,1.2;8.65,5.35;#B1B1B1]" ..
			"label[0.95,1.55;" .. esc(S("Character")) .. "]" ..
			model ..
			"label[4.2,1.55;" .. esc(S("Crafting")) .. "]" ..
			"list[current_player;craft;4.2,2.0;3,3;]" ..
			"list[current_player;craftpreview;8.0,2.9;1,1;]" ..
			"image[7.0,2.9;0.84,0.84;sfinv_crafting_arrow.png]" ..
			"label[0.65,6.8;" .. esc(S("Inventory / Hotbar")) .. "]" ..
			"list[current_player;main;0.65,7.0;8,3;8]" ..
			"list[current_player;main;0.65,9.85;8,1;0]" ..
			"listring[current_player;main]listring[current_player;craft]")
	end,
})
