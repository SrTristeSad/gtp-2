-- SPDX-License-Identifier: MIT
-- Isolated rules test, no Luanti executable needed.
local registered = {}
minetest = {
	get_translator = function() return function(s) return s end end,
	formspec_escape = function(s) return s end,
	register_craftitem = function(n,d) registered[n]=d end,
	register_craft = function() end,
}
local M = dofile(arg[1])
local function stack(name)
	return {get_name=function() return name end,is_empty=function() return name=="" end}
end
local data = { main = {stack("avatar:cap"), stack("default:stone"), stack("")}, avatar_head = {stack("")} }
local inv = {
	get_stack=function(self,list,i) return (data[list] or {})[i] or stack("") end,
	get_size=function(self,list) return data[list] and #data[list] or 0 end,
	set_size=function(self,list,n) data[list]={stack("")} end,
}
local player={get_inventory=function() return inv end}
M.prepare(player)
assert(inv:get_size("avatar_feet")==1)
assert(registered["avatar:boots"].stack_max==1)
local move={from_list="main",from_index=1,to_list="avatar_head",to_index=1,count=1}
assert(M.allow(player,"move",inv,move)==1)
move.from_index=2
assert(M.allow(player,"move",inv,move)==0)
assert(M.allow(player,"put",inv,{listname="avatar_feet",index=1,stack=stack("avatar:boots")})==1)
assert(M.allow(player,"put",inv,{listname="avatar_feet",index=1,stack=stack("avatar:cap")})==0)
data.avatar_head[1]=stack("avatar:cap")
move.from_index=1
assert(M.allow(player,"move",inv,move)==0)
assert(M.compose(player,"character.png"):find("avatar_cap.png",1,true))
assert(M.allow(player,"move",inv,{from_list="avatar_head",from_index=1,to_list="main",to_index=2,count=1})==0)
assert(M.allow(player,"move",inv,{from_list="avatar_head",from_index=1,to_list="main",to_index=3,count=1})==nil)
print("Equipment rules passed")
