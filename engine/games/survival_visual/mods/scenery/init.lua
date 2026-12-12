local M = minetest
local storage = assert(M.get_mod_storage(), "scenery storage unavailable during mod load")
local function node(name, color, extra)
 local def={description=name,tiles={"scenery_"..name..".png"},groups={cracky=1},paramtype="light"}
 for k,v in pairs(extra or {}) do def[k]=v end
 M.register_node("scenery:"..name,def)
end
node("grass","#78965b")
node("soil","#76654c")
node("road","#555d61")
node("roadline","#555d61")
node("walk","#b8afa0")
node("plaster","#e0cbb1")
node("brick","#a76450")
node("wood","#8b6746")
node("glass","#80b2bd",{drawtype="glasslike",sunlight_propagates=true})
local function model(name,color,box)
 node(name,color,{drawtype="mesh",mesh="scenery_"..name..".obj",collision_box={type="fixed",fixed=box},selection_box={type="fixed",fixed=box}})
end
node("tree","#527b43",{drawtype="mesh",mesh="scenery_tree.obj",walkable=false,selection_box={type="fixed",fixed={-0.66,-0.5,-0.66,0.66,1.17,0.66}}})
model("rock","#90928b",{-0.43,-0.5,-0.43,0.43,0.15,0.43})
model("roof","#934f43",{-0.5,-0.5,-0.5,0.5,0.1,0.5})
model("bush","#64854a",{-0.4,-0.5,-0.4,0.4,0.1,0.4})
local function detail(name, material, box, walkable)
 node(name,"",{tiles={"scenery_"..material..".png"},drawtype="mesh",mesh="scenery_"..name..".obj",walkable=walkable,collision_box={type="fixed",fixed=box},selection_box={type="fixed",fixed=box}})
end
detail("gable","roof",{-0.5,-0.5,-0.5,0.5,0.15,0.5},true)
detail("bench","wood",{-0.46,-0.5,-0.2,0.46,0.24,0.2},true)
detail("fence","wood",{-0.5,-0.5,-0.1,0.5,0.45,0.1},true)
detail("trunk","wood",{-0.13,-0.5,-0.13,0.13,0.5,0.13},true)
detail("tuft","grass",{-0.4,-0.5,-0.4,0.4,-0.1,0.4},false)
detail("house_roof","roof",{-4.7,-0.5,-3.7,4.7,1.65,3.7},false)
detail("door","wood",{-0.43,-0.5,-0.08,0.43,1.44,0.08},false)
detail("window_frame","wood",{-0.5,-0.5,-0.08,0.5,0.5,0.08},false)
detail("table","wood",{-0.47,-0.5,-0.35,0.47,0.32,0.35},true)
detail("lamp","road",{-0.11,-0.5,-0.11,0.11,2.8,0.11},true)
local function put(x,y,z,n) M.set_node({x=x,y=y,z=z},{name="scenery:"..n}) end
local function house(x,z)
 for a=0,8 do for b=0,6 do
 put(x+a,0,z+b,"wood")
 for y=1,3 do
 if a==0 or a==8 or b==0 or b==6 then
 if not (b==0 and a==4 and y<3) then
 put(x+a,y,z+b,(y==2 and (a==2 or a==6) and (b==0 or b==6)) and "glass" or "plaster")
 end end end
 end end
 put(x+4,4,z+3,"house_roof")
 put(x+4,1,z,"door")
 for _,a in ipairs({2,6}) do
  put(x+a,2,z-1,"window_frame")
 end
 put(x+2,1,z+3,"table")
end
local function build()
 for x=-22,22 do for z=-22,22 do
 put(x,-1,z,"soil")
 put(x,0,z,(x==0 and z%5<3) and "roadline" or math.abs(x)<=3 and "road" or math.abs(x)==4 and "walk" or "grass")
 end end
 house(7,-12); house(-15,5)
 for x=7,15 do if x~=11 then put(x,1,-14,"fence") end end
 for x=-15,-7 do if x~=-11 then put(x,1,3,"fence") end end
 put(6,1,-3,"bench"); put(-6,1,14,"bench")
 for z=-18,18,9 do put(5,1,z,"lamp") end
 local rng=PcgRandom(291)
 for i=1,165 do
 local x,z=rng:next(-21,21),rng:next(-21,21)
 if math.abs(x)>6 and not (x>=7 and x<=15 and z>=-12 and z<=-6) and not (x>=-15 and x<=-7 and z>=5 and z<=11) then
 if M.get_node({x=x,y=1,z=z}).name=="air" then
 if i%5==0 and M.get_node({x=x,y=2,z=z}).name=="air" then put(x,1,z,"trunk"); put(x,2,z,"tree")
 else put(x,1,z,i%4==0 and "rock" or i%3==0 and "bush" or "tuft") end
 end
 end end
 storage:set_string("built","yes")
 for _,p in ipairs(M.get_connected_players()) do p:set_pos({x=0,y=2,z=0}); p:set_physics_override({gravity=1}) end
end
M.register_on_joinplayer(function(p)
 p:set_properties({visual="mesh",mesh="scenery_survivor.obj",textures={"scenery_survivor.png"},visual_size={x=1,y=1,z=1}})
 p:set_camera({mode="third"})
 p:set_fov(48,false,0)
 p:hud_set_flags({hotbar=false,healthbar=false,crosshair=false,wielditem=false,breathbar=false})
 p:override_day_night_ratio(0.85)
 p:set_look_horizontal(math.rad(45))
 p:set_look_vertical(math.rad(45))
 if storage:get_string("built")~="yes" then
 p:set_physics_override({gravity=0})
 M.emerge_area({x=-24,y=-3,z=-24},{x=24,y=8,z=24},function(_,_,remaining) if remaining==0 and storage:get_string("built")~="yes" then build() end end)
 end
 p:set_pos({x=0,y=2,z=0})
end)
