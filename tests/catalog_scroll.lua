-- Native catalog scrolling: row bounds, retained offsets and formspec structure.
minetest = {register_on_joinplayer=function() end, register_on_leaveplayer=function() end,
	register_on_player_receive_fields=function() end}
dofile(arg[1])
assert(sfinv.catalog_scroll_max(0)==0)
assert(sfinv.catalog_scroll_max(32)==0)
assert(sfinv.catalog_scroll_max(33)==1)
assert(sfinv.catalog_scroll_max(100)==9)
assert(sfinv.catalog_scroll_clamp(100,33)==1)
assert(sfinv.catalog_scroll_clamp(-2,100)==0)
assert(sfinv.catalog_scroll_read("CHG:5",0,100)==5)
assert(sfinv.catalog_scroll_read("VAL:7",0,100)==7)
assert(sfinv.catalog_scroll_read("CHG:99999",0,100)==9)
assert(sfinv.catalog_scroll_read("invalid",3,100)==3)
assert(sfinv.catalog_scroll_read(nil,3,100)==3)
assert(sfinv.catalog_scroll_end("test",2,100):find("max=9;smallstep=1",1,true))
assert(sfinv.catalog_scroll_begin("test"):find(";test;vertical;1.15]",1,true))
print("Catalog scroll tests passed")
