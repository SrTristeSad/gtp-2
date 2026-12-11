-- SPDX-License-Identifier: MIT
-- Cosmetic equipment, independent of combat statistics.
local S = minetest.get_translator("avatar")
local esc = minetest.formspec_escape
local slots = {
	{ id = "head", title = S("Head"), x = 5.0 },
	{ id = "shirt", title = S("Torso"), x = 6.9 },
	{ id = "pants", title = S("Legs"), x = 8.8 },
	{ id = "feet", title = S("Feet"), x = 10.7 },
}
local items = {}
local lists = {}
for _, slot in ipairs(slots) do
	slot.list = "avatar_" .. slot.id
	lists[slot.list] = slot.id
end

local function register(id, slot, title, layer, icon, recipe)
	local name = "avatar:" .. id
	items[name] = { slot = slot, layer = layer }
	minetest.register_craftitem(name, {
		description = title,
		inventory_image = icon,
		stack_max = 1,
	})
	minetest.register_craft({output = name, recipe = recipe})
end

local function tint(layer, color)
	return "(" .. layer .. "^[multiply:" .. color .. ")"
end

register("cap", "head", S("Cloth cap"), tint("avatar_cap.png", "#4F6683"),
	"avatar_icon_cap.png", {{"group:wool","group:wool","group:wool"},
	{"group:wool","","group:wool"}})
register("jacket", "shirt", S("Travel jacket"), tint("avatar_shirt.png", "#73594B"),
	"avatar_icon_jacket.png", {{"group:wool","","group:wool"},
	{"group:wool","group:wool","group:wool"},{"group:wool","group:wool","group:wool"}})
register("work_trousers", "pants", S("Work trousers"), tint("avatar_pants.png", "#344A64"),
	"avatar_icon_pants.png", {{"group:wool","group:wool","group:wool"},
	{"group:wool","","group:wool"},{"group:wool","","group:wool"}})
register("boots", "feet", S("Travel boots"), tint("avatar_boots.png", "#76533A"),
	"avatar_icon_boots.png", {{"group:wool","","group:wool"},
	{"group:wool","","group:wool"}})

local M = {}

function M.prepare(player)
	local inv = player:get_inventory()
	for _, slot in ipairs(slots) do
		if inv:get_size(slot.list) == 0 then inv:set_size(slot.list, 1) end
	end
end

function M.compose(player, base)
	local inv = player:get_inventory()
	local layers = {base}
	for _, slot in ipairs(slots) do
		local stack = inv:get_stack(slot.list, 1)
		local item = items[stack:get_name()]
		if item and item.slot == slot.id then
			layers[#layers+1] = item.layer
		end
	end
	return table.concat(layers, "^")
end

local function accepts(list, stack)
	return lists[list] and items[stack:get_name()] and items[stack:get_name()].slot == lists[list]
end

-- Authoritative equipment validation. Block swaps into occupied slots:
-- players must remove the current item before adding its replacement.
function M.allow(player, action, inv, info)
	if action == "move" and lists[info.to_list] then
		if info.to_index ~= 1 or not inv:get_stack(info.to_list, 1):is_empty() then return 0 end
		return accepts(info.to_list, inv:get_stack(info.from_list, info.from_index)) and math.min(info.count, 1) or 0
	elseif action == "put" and lists[info.listname] then
		if info.index ~= 1 or not inv:get_stack(info.listname, 1):is_empty() then return 0 end
		return accepts(info.listname, info.stack) and 1 or 0
	end
	-- Prevent implicit swaps of an invalid backpack item into equipment.
	if action == "move" and lists[info.from_list] and
			not inv:get_stack(info.to_list, info.to_index):is_empty() then return 0 end
end

local function affects_equipment(action, info)
	if action == "move" then return lists[info.from_list] or lists[info.to_list] end
	return lists[info.listname]
end

function M.register(refresh, supported)
	minetest.register_allow_player_inventory_action(M.allow)
	minetest.register_on_player_inventory_action(function(player, action, inv, info)
		if affects_equipment(action, info) then
			refresh(player)
			if sfinv.enabled then sfinv.set_player_inventory_formspec(player) end
		end
	end)
	sfinv.register_page("avatar:equipment", {
		title = S("Equipment"),
		is_in_nav = function(self, player) return supported(player) end,
		get = function(self, player, context)
			local p = player:get_properties()
			local f = {
				"box[0.25,0.6;4.25,4.15;#202D3B]",
				"box[4.7,0.6;7.95,4.15;#202D3B]",
				"model[0.55,0.95;3.65,3.55;equipment_preview;" .. esc(p.mesh) ..
					";" .. esc((p.textures or {})[1] or "character.png") .. ";0,160;false;true;0,0;0]",
				"label[5.0,0.95;" .. esc(S("Cosmetic equipment")) .. "]",
				"textarea[5.0,3.05;7.3,1.3;;;" .. esc(S("Drag a crafted garment into its matching slot. Remove it before replacing it. Clothing has no armor bonus.")) .. "]",
				"label[0.65,5.0;" .. esc(S("Hotbar")) .. "]",
				"list[current_player;main;0.65,5.25;8,1;0]",
				"label[0.65,6.55;" .. esc(S("Backpack")) .. "]",
				"list[current_player;main;0.65,6.8;8,3;8]",
			}
			for _, slot in ipairs(slots) do
				f[#f+1] = ("label[%.2f,1.55;%s]"):format(slot.x,esc(slot.title))
				f[#f+1] = ("list[current_player;%s;%.2f,1.9;1,1;]"):format(slot.list,slot.x)
			end
			return sfinv.make_formspec(player, context, table.concat(f), false, "formspec_version[6]size[13,10.4]")
		end,
	})
end

return M
