-- sfinv/init.lua

dofile(minetest.get_modpath("sfinv") .. "/api.lua")

-- Load support for MT game translation.
local S = minetest.get_translator("sfinv")

sfinv.register_page("sfinv:crafting", {
	title = S("Inventory"),
	get = function(self, player, context)
		return sfinv.make_formspec(player, context, [[
				box[0,0.1;8,4.65;#202D3B]
				label[0.25,0.4;Crafting 3 x 3]
				list[current_player;craft;1.75,0.95;3,3;]
				list[current_player;craftpreview;5.75,1.95;1,1;]
				image[4.75,1.95;1,1;sfinv_crafting_arrow.png]
				label[0,4.9;Inventory / Hotbar]
				listring[current_player;main]
				listring[current_player;craft]
			]], true)
	end
})
