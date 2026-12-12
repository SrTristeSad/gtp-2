local M = minetest
local function node(name, color, extra)
 local def={description=name,tiles={"scenery_"..name..".tga"},groups={cracky=1},paramtype="light"}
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
model("tree","#527b43",{-0.22,-0.5,-0.22,0.22,1.8,0.22})
model("rock","#90928b",{-0.43,-0.5,-0.43,0.43,0.15,0.43})
model("roof","#934f43",{-0.5,-0.5,-0.5,0.5,0.1,0.5})
model("bush","#64854a",{-0.4,-0.5,-0.4,0.4,0.1,0.4})
local function put(x,y,z,n) M.set_node({x=x,y=y,z=z},{name="scenery:"..n}) end
local function house(x,z)
 for a=0,8 do for b=0,6 do
 put(x+a,0,z+b,"wood")
 for y=1,3 do
 if a==0 or a==8 or b==0 or b==6 then
 if not (b==0 and a==4 and y<3) then
 put(x+a,y,z+b,(y==2 and (a==2 or a==6) and (b==0 or b==6)) and "glass" or "plaster")
 end end end
 put(x+a,4,z+b,"roof")
 end end
end
local function build()
 for x=-22,22 do for z=-22,22 do
 put(x,-1,z,"soil")
 put(x,0,z,(x==0 and z%5<3) and "roadline" or math.abs(x)<=3 and "road" or math.abs(x)==4 and "walk" or "grass")
 end end
 house(7,-12); house(-15,5)
 local rng=PcgRandom(291)
 for i=1,65 do
 local x,z=rng:next(-21,21),rng:next(-21,21)
 if math.abs(x)>6 and not (x>=7 and x<=15 and z>=-12 and z<=-6) and not (x>=-15 and x<=-7 and z>=5 and z<=11) then
 if M.get_node({x=x,y=1,z=z}).name=="air" then put(x,1,z,i%4==0 and "rock" or i%3==0 and "tree" or "bush") end
 end end
 M.get_mod_storage():set_string("built","yes")
 for _,p in ipairs(M.get_connected_players()) do p:set_pos({x=0,y=2,z=0}); p:set_physics_override({gravity=1}) end
end
M.register_on_joinplayer(function(p)
 if M.get_mod_storage():get_string("built")~="yes" then
 p:set_physics_override({gravity=0})
 M.emerge_area({x=-24,y=-3,z=-24},{x=24,y=8,z=24},function(_,_,remaining) if remaining==0 and M.get_mod_storage():get_string("built")~="yes" then build() end end)
 end
 p:set_pos({x=0,y=2,z=0})
end)
