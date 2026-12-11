sfinv = {
	pages = {},
	pages_unordered = {},
	contexts = {},
	enabled = true
}

function sfinv.register_page(name, def)
	assert(name, "Invalid sfinv page. Requires a name")
	assert(def, "Invalid sfinv page. Requires a def[inition] table")
	assert(def.get, "Invalid sfinv page. Def requires a get function.")
	assert(not sfinv.pages[name], "Attempt to register already registered sfinv page " .. dump(name))

	sfinv.pages[name] = def
	def.name = name
	table.insert(sfinv.pages_unordered, def)
end

function sfinv.override_page(name, def)
	assert(name, "Invalid sfinv page override. Requires a name")
	assert(def, "Invalid sfinv page override. Requires a def[inition] table")
	local page = sfinv.pages[name]
	assert(page, "Attempt to override sfinv page " .. dump(name) .. " which does not exist.")
	for key, value in pairs(def) do
		page[key] = value
	end
end

function sfinv.get_nav_fs(player, context, nav, current_idx)
	-- Only show tabs if there is more than one page
	if #nav > 1 then
		return "tabheader[0,0;sfinv_nav_tabs;" .. table.concat(nav, ",") ..
				";" .. current_idx .. ";true;false]"
	else
		return ""
	end
end

local inventory_style = [[
		bgcolor[#222222DD;true]
		listcolors[#888888;#AAAAAA;#333333;#222222;#FFFFFF]
		style_type[button;border=true;bgcolor=#777777;textcolor=#FFFFFF]
	]]

local theme_inv = [[
		image[0,5.2;1,1;gui_hb_bg.png]
		image[1,5.2;1,1;gui_hb_bg.png]
		image[2,5.2;1,1;gui_hb_bg.png]
		image[3,5.2;1,1;gui_hb_bg.png]
		image[4,5.2;1,1;gui_hb_bg.png]
		image[5,5.2;1,1;gui_hb_bg.png]
		image[6,5.2;1,1;gui_hb_bg.png]
		image[7,5.2;1,1;gui_hb_bg.png]
		list[current_player;main;0,5.2;8,1;]
		list[current_player;main;0,6.35;8,3;8]
	]]

function sfinv.make_formspec(player, context, content, show_inv, size)
	local tmp = {
		size or "size[8,9.1]",
		inventory_style,
		sfinv.get_nav_fs(player, context, context.nav_titles, context.nav_idx),
		show_inv and theme_inv or "",
		content
	}
	return table.concat(tmp, "")
end


-- Shared native scrollable item grid. One scroll unit equals one row.
-- Classic catalog: 9 columns and 5 visible rows; independent of player inventory size.
sfinv.catalog_columns = 9
sfinv.catalog_rows = 5
sfinv.catalog_pitch = 0.9
function sfinv.catalog_scroll_max(count)
	return math.max(0, math.ceil(count / sfinv.catalog_columns) - sfinv.catalog_rows)
end

function sfinv.catalog_scroll_clamp(row, count)
	row = tonumber(row) or 0
	if row ~= row or row == math.huge or row == -math.huge then row = 0 end
	return math.max(0, math.min(math.floor(row), sfinv.catalog_scroll_max(count)))
end

function sfinv.catalog_scroll_read(field, previous, count)
	local row = previous
	if type(field) == "string" then
		local value = field:match("^CHG:(%d+)$") or field:match("^VAL:(%d+)$")
		if value then row = tonumber(value) end
	end
	return sfinv.catalog_scroll_clamp(row, count)
end

function sfinv.catalog_style()
	return "bgcolor[#C6C6C6;both;#00000080]" ..
		"style_type[label;textcolor=#333333]" ..
		"style_type[list;size=0.84,0.84;spacing=0.06,0.06]" ..
		"style_type[item_image_button;border=true;bgcolor=#8B8B8B;padding=1;textcolor=#FFFFFF]" ..
		"style_type[item_image_button:hovered;bgcolor=#BBBBBB]" ..
		"listcolors[#8B8B8B;#BBBBBB;#555555;#171717;#FFFFFF]"
end

function sfinv.catalog_scroll_begin(name)
	return "scroll_container[0.65,2.05;8.1,4.5;" .. name .. ";vertical;0.9]"
end

function sfinv.catalog_scroll_end(name, row, count)
	local max = sfinv.catalog_scroll_max(count)
	return "scroll_container_end[]" ..
		("scrollbaroptions[min=0;max=%d;smallstep=1;largestep=5;thumbsize=5;arrows=hide]"):format(max) ..
		("scrollbar[8.85,2.05;0.45,4.5;vertical;%s;%d]"):format(name,sfinv.catalog_scroll_clamp(row,count)) ..
		"scrollbaroptions[min=0;max=1000;smallstep=10;largestep=100;thumbsize=1;arrows=default]"
end


-- The core inventory screens use the same real-coordinate canvas and icon row.
-- Icons are registered game items, not external artwork.
local catalog_nav_order = {
	"creative:all", "creative:nodes", "creative:tools", "creative:craftitems",
	"mtg_craftguide:craftguide", "sfinv:crafting", "avatar:appearance", "avatar:equipment",
}
local catalog_icons = {
	["creative:all"] = "default:dirt_with_grass",
	["creative:nodes"] = "default:stone",
	["creative:tools"] = "default:pick_steel",
	["creative:craftitems"] = "default:steel_ingot",
	["mtg_craftguide:craftguide"] = "default:book",
	["sfinv:crafting"] = "default:chest",
	["avatar:equipment"] = "avatar:jacket",
}

function sfinv.catalog_nav(context)
	local visible, ordered, used = {}, {}, {}
	for i, id in ipairs(context.nav or {}) do visible[id] = i end
	for _, id in ipairs(catalog_nav_order) do
		if visible[id] then ordered[#ordered+1] = id; used[id] = true end
	end
	for _, id in ipairs(context.nav or {}) do
		if not used[id] then ordered[#ordered+1] = id end
	end
	local f = {"box[0.35,0.12;9.3,0.88;#A8A8A8]"}
	local pitch = math.min(1.12, 9.0 / math.max(1, #ordered))
	local width = math.min(0.88, pitch - 0.06)
	for i, id in ipairs(ordered) do
		local index = visible[id]
		local field = "sfinv_icon_" .. index
		local x = 0.5 + (i-1)*pitch
		local active = id == context.page
		local title = (context.nav_titles or {})[index] or id
		f[#f+1] = ("style[%s;bgcolor=%s;border=true;padding=2]"):format(field,active and "#E8E8E8" or "#929292")
		if active then
			f[#f+1] = ("box[%.3f,0.92;%.3f,0.06;#484848]"):format(x,width)
		end
		if id == "avatar:appearance" then
			f[#f+1] = ("image_button[%.3f,0.18;%.3f,0.72;player.png;%s;]"):format(x,width,field)
		elseif catalog_icons[id] then
			f[#f+1] = ("item_image_button[%.3f,0.18;%.3f,0.72;%s;%s;]"):format(x,width,catalog_icons[id],field)
		else
			f[#f+1] = ("button[%.3f,0.18;%.3f,0.72;%s;+]"):format(x,width,field)
		end
		f[#f+1] = "tooltip[" .. field .. ";" .. title .. "]"
	end
	return table.concat(f)
end

function sfinv.catalog_nav_target(context, fields)
	for i, id in ipairs(context.nav or {}) do
		if fields["sfinv_icon_" .. i] then return id end
	end
end

function sfinv.make_catalog_formspec(player, context, content)
	return "formspec_version[6]size[10,10.8]anchor[0.5,0.5]position[0.5,0.5]" ..
		sfinv.catalog_style() .. sfinv.catalog_nav(context) .. content
end

function sfinv.get_homepage_name(player)
	return "sfinv:crafting"
end

function sfinv.get_formspec(player, context)
	-- Generate navigation tabs
	local nav = {}
	local nav_ids = {}
	local current_idx = 1
	for i, pdef in ipairs(sfinv.pages_unordered) do
		if not pdef.is_in_nav or pdef:is_in_nav(player, context) then
			nav[#nav + 1] = pdef.title
			nav_ids[#nav_ids + 1] = pdef.name
			if pdef.name == context.page then
				current_idx = #nav_ids
			end
		end
	end
	context.nav = nav_ids
	context.nav_titles = nav
	context.nav_idx = current_idx

	-- Generate formspec
	local page = sfinv.pages[context.page] or sfinv.pages["404"]
	if page and (not page.is_in_nav or page:is_in_nav(player, context)) then
		return page:get(player, context)
	else
		local old_page = context.page
		local home_page = sfinv.get_homepage_name(player)

		if old_page == home_page then
			minetest.log("error", "[sfinv] Couldn't find " .. dump(old_page) ..
					", which is also the old page")

			return ""
		end

		context.page = home_page
		assert(sfinv.pages[context.page], "[sfinv] Invalid homepage")
		minetest.log("warning", "[sfinv] Couldn't find " .. dump(old_page) ..
				" so switching to homepage")

		return sfinv.get_formspec(player, context)
	end
end

function sfinv.get_or_create_context(player)
	local name = player:get_player_name()
	local context = sfinv.contexts[name]
	if not context then
		context = {
			page = sfinv.get_homepage_name(player)
		}
		sfinv.contexts[name] = context
	end
	return context
end

function sfinv.set_context(player, context)
	sfinv.contexts[player:get_player_name()] = context
end

function sfinv.set_player_inventory_formspec(player, context)
	local fs = sfinv.get_formspec(player,
			context or sfinv.get_or_create_context(player))
	player:set_inventory_formspec(fs)
end

function sfinv.set_page(player, pagename)
	local context = sfinv.get_or_create_context(player)
	local target = sfinv.pages[pagename]
	if not target or (target.is_in_nav and not target:is_in_nav(player, context)) then return end
	local oldpage = sfinv.pages[context.page]
	if oldpage and oldpage.on_leave then
		oldpage:on_leave(player, context)
	end
	context.page = pagename
	local page = sfinv.pages[pagename]
	if page.on_enter then
		page:on_enter(player, context)
	end
	sfinv.set_player_inventory_formspec(player, context)
end

function sfinv.get_page(player)
	local context = sfinv.contexts[player:get_player_name()]
	return context and context.page or sfinv.get_homepage_name(player)
end

minetest.register_on_joinplayer(function(player)
	if sfinv.enabled then
		sfinv.set_player_inventory_formspec(player)
	end
end)

minetest.register_on_leaveplayer(function(player)
	sfinv.contexts[player:get_player_name()] = nil
end)

minetest.register_on_player_receive_fields(function(player, formname, fields)
	if formname ~= "" or not sfinv.enabled then
		return false
	end

	-- Get Context
	local name = player:get_player_name()
	local context = sfinv.contexts[name]
	if not context then
		sfinv.set_player_inventory_formspec(player)
		return false
	end

	-- Icon navigation uses the same visibility-checked page selector.
	local icon_target = sfinv.catalog_nav_target(context, fields)
	if icon_target then
		sfinv.set_page(player, icon_target)
		return true
	end

	-- Was a legacy text tab selected?
	if fields.sfinv_nav_tabs and context.nav then
		local tid = tonumber(fields.sfinv_nav_tabs)
		if tid and tid > 0 then
			local id = context.nav[tid]
			local page = sfinv.pages[id]
			if id and page then
				sfinv.set_page(player, id)
			end
		end
	else
		-- Pass event to page
		local page = sfinv.pages[context.page]
		if page and page.on_player_receive_fields then
			return page:on_player_receive_fields(player, context, fields)
		end
	end
end)
