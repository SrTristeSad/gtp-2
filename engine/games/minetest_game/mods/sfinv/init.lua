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
			model = "model[0.15,0.85;2.45,3.4;player_preview;" ..
				esc(props.mesh) .. ";" .. table.concat(textures, ",") ..
				";0,160;false;true;0,0;0]"
		end
		return sfinv.make_formspec(player, context,
			"box[0,0.1;8,4.65;#333333]" ..
			"label[0.2,0.42;" .. esc(S("Character")) .. "]" ..
			model ..
			"label[2.85,0.42;" .. esc(S("Crafting")) .. "]" ..
			"list[current_player;craft;2.85,1.0;3,3;]" ..
			"list[current_player;craftpreview;6.85,2.0;1,1;]" ..
			"image[5.85,2.0;1,1;sfinv_crafting_arrow.png]" ..
			"label[0,4.9;" .. esc(S("Inventory / Hotbar")) .. "]" ..
			"listring[current_player;main]listring[current_player;craft]", true)
	end,
})
