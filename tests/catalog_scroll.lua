-- Native catalog scrolling: row bounds, retained offsets and formspec structure.
minetest = {register_on_joinplayer=function() end, register_on_leaveplayer=function() end,
	register_on_player_receive_fields=function() end}
dofile(arg[1])
assert(sfinv.catalog_columns==9 and sfinv.catalog_rows==5)
assert(sfinv.catalog_scroll_max(0)==0)
assert(sfinv.catalog_scroll_max(45)==0)
assert(sfinv.catalog_scroll_max(46)==1)
assert(sfinv.catalog_scroll_max(100)==7)
assert(sfinv.catalog_scroll_clamp(100,46)==1)
assert(sfinv.catalog_scroll_clamp(-2,100)==0)
assert(sfinv.catalog_scroll_read("CHG:5",0,100)==5)
assert(sfinv.catalog_scroll_read("VAL:7",0,100)==7)
assert(sfinv.catalog_scroll_read("CHG:99999",0,100)==7)
assert(sfinv.catalog_scroll_read("invalid",3,100)==3)
assert(sfinv.catalog_scroll_read(nil,3,100)==3)
local bar=sfinv.catalog_scroll_end("test",2,100)
assert(bar:find("max=7;smallstep=1",1,true))
assert(bar:find("arrows=hide",1,true))
assert(sfinv.catalog_scroll_begin("test"):find(";test;vertical;0.9]",1,true))
print("Classic catalog scroll tests passed")

local ctx={page="creative:all",nav={"sfinv:crafting","creative:all","creative:tools"},
	nav_titles={"Inventory","Catalog","Tools"}}
local nav=sfinv.catalog_nav(ctx)
assert(nav:find("default:dirt_with_grass;sfinv_icon_2;",1,true))
assert(nav:find("default:pick_steel;sfinv_icon_3;",1,true))
assert(sfinv.catalog_nav_target(ctx,{sfinv_icon_3="true"})=="creative:tools")
assert(not sfinv.catalog_nav_target(ctx,{sfinv_icon_99="true"}))
assert(sfinv.make_catalog_formspec(nil,ctx,""):find("size[10,10.8]",1,true))
print("Catalog navigation tests passed")
