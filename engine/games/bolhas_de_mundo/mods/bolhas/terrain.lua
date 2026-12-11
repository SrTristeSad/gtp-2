-- SPDX-License-Identifier: LGPL-2.1-or-later
local M={bottom=-9,top=9,spawn={x=3,y=1,z=0}}
function M.seed(s)
 local n=0
 s=tostring(s)
 for i=1,#s do n=(n*131+s:byte(i))%2147483647 end
 return n
end
local function hash(seed,x,z)
 return ((seed+x*73856093+z*19349663)%2147483647*16807)%2147483647
end
function M.inside(x,z) return x>=-32 and x<32 and z>=-32 and z<32 end
function M.lake(x,z) return (x+15)^2+(z-10)^2<=25 end
function M.height(seed,x,z)
 if M.lake(x,z) then return -2 end
 if math.abs(x)<=5 and math.abs(z)<=5 then return 0 end
 return math.floor((math.sin((x+seed%19)*0.14)+math.cos((z+seed%23)*0.15)+2)*0.75)
end
function M.column(seed,x,z)
 if not M.inside(x,z) then return nil end
 local tx=math.floor((x+4)/8)*8
 local tz=math.floor((z+4)/8)*8
 local th,trunk,leaves
 if math.abs(tx)<28 and math.abs(tz)<28 and
   not (math.abs(tx)<8 and math.abs(tz)<8) and
   (tx+15)^2+(tz-10)^2>64 and hash(seed,tx,tz)%5~=0 then
  th=M.height(seed,tx,tz)
  trunk=x==tx and z==tz
  leaves=math.abs(x-tx)<=1 and math.abs(z-tz)<=1
 end
 local resource
 if not M.lake(x,z) and not (math.abs(x)<=5 and math.abs(z)<=5) and not trunk and not leaves then
  local r=hash(seed,x,z)%113
  if r<4 then resource="bolhas:twigs"
  elseif r<8 then resource="bolhas:stones"
  elseif r<12 then resource="bolhas:leaf_pile"
  elseif r<14 then resource="bolhas:fallen_wood" end
 end
 if z==3 and x==-4 then resource="bolhas:twigs"
 elseif z==3 and x==-2 then resource="bolhas:stones"
 elseif z==3 and x==0 then resource="bolhas:leaf_pile"
 elseif z==3 and x==2 then resource="bolhas:fallen_wood" end
 return {x=x,z=z,h=M.height(seed,x,z),th=th,trunk=trunk,leaves=leaves,resource=resource,lake=M.lake(x,z)}
end
function M.node(c,y)
 if not c or y<M.bottom then return "air" end
 if y==M.bottom then return "bolhas:island_bedrock" end
 if y<c.h-2 then return "default:stone" end
 if y<c.h then return "default:dirt" end
 if y==c.h then return c.lake and "default:sand" or "default:dirt_with_grass" end
 if c.lake and y<=-1 then return "default:water_source" end
 if c.x==0 and c.z==0 and y==1 then return "bolhas:soul_crystal" end
 if c.trunk and y>c.th and y<=c.th+4 then return "default:tree" end
 if c.leaves and y>=c.th+3 and y<=c.th+5 then return "default:leaves" end
 if c.resource and y==c.h+1 then return c.resource end
 return "air"
end
return M
