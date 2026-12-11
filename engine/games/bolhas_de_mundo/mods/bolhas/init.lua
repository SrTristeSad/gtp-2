-- SPDX-License-Identifier: LGPL-2.1-or-later
local terrain=dofile(minetest.get_modpath("bolhas").."/terrain.lua")
local S=minetest.get_translator("bolhas")
minetest.set_mapgen_setting("mg_name","singlenode",true)
minetest.register_alias_force("mapgen_singlenode","air")
minetest.register_node("bolhas:island_bedrock",{
 description=S("Base da ilha"),tiles={"default_stone.png^[multiply:#343943"},
 groups={unbreakable=1,not_in_creative_inventory=1},diggable=false,drop="",
})
minetest.register_node("bolhas:soul_crystal",{
 description=S("Cristal da Alma - Nivel 1"),drawtype="nodebox",
 tiles={"default_mese_block.png^[colorize:#44C9EB:175"},paramtype="light",light_source=12,
 node_box={type="fixed",fixed={{-0.22,-0.5,-0.22,0.22,-0.25,0.22},
 {-0.32,-0.25,-0.32,0.32,0.25,0.32},{-0.18,0.25,-0.18,0.18,0.5,0.18}}},
 groups={unbreakable=1,not_in_creative_inventory=1},diggable=false,drop="",
 on_rightclick=function(pos,node,player)
  if player and player:is_player() then minetest.chat_send_player(player:get_player_name(),S("Cristal da Alma: nivel 1.")) end
 end,
})
minetest.register_craftitem("bolhas:fiber",{description=S("Fibra de folha"),inventory_image="default_leaves.png"})
local function resource(name,title,texture,item)
 local function gather(pos,node,player)
  if not player or not player:is_player() or minetest.is_protected(pos,player:get_player_name()) then return end
  if minetest.get_node(pos).name~="bolhas:"..name then return end
  local inv=player:get_inventory()
  local stack=ItemStack(item.." 3")
  if not inv:room_for_item("main",stack) then
   minetest.chat_send_player(player:get_player_name(),S("Inventario cheio.")); return
  end
  minetest.remove_node(pos)
  inv:add_item("main",stack)
 end
 minetest.register_node("bolhas:"..name,{
  description=S(title),drawtype="plantlike",tiles={texture},inventory_image=texture,
  paramtype="light",sunlight_propagates=true,walkable=false,buildable_to=false,
  diggable=false,groups={not_in_creative_inventory=1},drop="",
  selection_box={type="fixed",fixed={-0.35,-0.5,-0.35,0.35,0.15,0.35}},
  on_rightclick=gather,on_punch=gather,
 })
end
resource("twigs","Gravetos caidos","default_stick.png","default:stick")
resource("stones","Pedras soltas","default_cobble.png","default:cobble")
resource("leaf_pile","Folhas caidas","default_leaves.png","bolhas:fiber")
resource("fallen_wood","Madeira caida","default_wood.png","default:wood")
minetest.register_tool("bolhas:primitive_axe",{
 description=S("Machado primitivo"),inventory_image="default_tool_stoneaxe.png",
 tool_capabilities={full_punch_interval=1.3,max_drop_level=0,
 groupcaps={choppy={times={[2]=2.8,[3]=1.5},uses=15,maxlevel=1}},damage_groups={fleshy=2}},
 groups={axe=1},sound={breaks="default_tool_breaks"},
})
minetest.register_craft({type="shapeless",output="bolhas:primitive_axe",
 recipe={"default:stick","default:stick","default:cobble","default:cobble","bolhas:fiber","bolhas:fiber","bolhas:fiber"}})
local groups=table.copy(minetest.registered_nodes["default:tree"].groups)
groups.oddly_breakable_by_hand=nil
minetest.override_item("default:tree",{groups=groups})
minetest.clear_craft({output="default:axe_wood"})
local seed=terrain.seed(minetest.get_mapgen_setting("seed") or "0")
minetest.register_on_generated(function(minp,maxp)
 if maxp.x < -32 or minp.x>31 or maxp.z < -32 or minp.z>31 or maxp.y<terrain.bottom or minp.y>terrain.top then return end
 local vm,emin,emax=minetest.get_mapgen_object("voxelmanip")
 local area=VoxelArea:new({MinEdge=emin,MaxEdge=emax})
 local data=vm:get_data()
 local ids={}
 for z=math.max(-32,minp.z),math.min(31,maxp.z) do
  for x=math.max(-32,minp.x),math.min(31,maxp.x) do
   local c=terrain.column(seed,x,z)
   for y=math.max(terrain.bottom,minp.y),math.min(terrain.top,maxp.y) do
    local name=terrain.node(c,y)
    if not ids[name] then ids[name]=minetest.get_content_id(name) end
    data[area:index(x,y,z)]=ids[name]
   end
  end
 end
 vm:set_data(data);vm:calc_lighting(minp,maxp);vm:write_to_map();vm:update_liquids()
end)
minetest.register_on_newplayer(function(player)
 player:set_pos(terrain.spawn)
 minetest.chat_send_player(player:get_player_name(),S("Colete gravetos, pedras e fibras perto do cristal. Fabrique um machado no inventario."))
end)
minetest.register_on_respawnplayer(function(player) player:set_pos(terrain.spawn);return true end)
local elapsed=0
minetest.register_globalstep(function(dt)
 elapsed=elapsed+dt
 if elapsed<0.5 then return end
 elapsed=0
 for _,p in ipairs(minetest.get_connected_players()) do
  if p:get_pos().y<terrain.bottom-8 and p:get_hp()>0 then p:set_hp(0) end
 end
end)
if minetest.settings:get_bool("bolhas_smoke_test",false) then
 minetest.after(0,function()
  minetest.emerge_area({x=-32,y=-9,z=-32},{x=32,y=9,z=31},function(_,_,remaining)
   if remaining~=0 then return end
   minetest.after(0,function()
    assert(minetest.get_node({x=0,y=1,z=0}).name=="bolhas:soul_crystal")
    assert(minetest.get_node({x=-4,y=1,z=3}).name=="bolhas:twigs")
    assert(minetest.get_node({x=32,y=0,z=0}).name=="air")
    local result=minetest.get_craft_result({method="normal",width=3,items={
     "default:stick","default:stick","default:cobble","default:cobble","bolhas:fiber","bolhas:fiber","bolhas:fiber","",""}})
    assert(result.item:get_name()=="bolhas:primitive_axe")
    minetest.log("action","BOLHAS_SMOKE_TEST_PASSED")
    minetest.request_shutdown("Smoke test complete",false,0)
   end)
  end)
 end)
end
