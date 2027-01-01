local load = require("./test-runtime")
local r = require("@lune/roblox")
local V, CF = r.Vector3.new, r.CFrame.new
local world = load("World").new()
world:add(CF(0,-1,0),V(80,2,80))
local Match = load("Match")
local gun = load("Arsenal").GUNS.rpg
local a = {id=1,kind="player",alive=true,deployed=true,pos=V(0,1,0),tokens={rpg=4},
	shells={},specs={},loadout={"rifle","shotgun","rpg"},perks={more=function() return 1 end},talent=""}
local target = {id=2,kind="bot",alive=true,safe=0,history={},pos=V(0,1,0)}
local hits,booms=0,0
local match=setmetatable({world=world,actors={a,target},packs={},crates={},time=0,
	send={all=function(event) if event=="boom" then booms+=1 end end},
	damage=function(_,other,amount) assert(other==target and amount>0) hits+=1 end},Match)
local origin,velocity=V(0,1.4,0),V(0,.245,-1).Unit*gun.speed
match:launch(a,"rpg",0,origin,velocity*2)
assert(#match.packs==0 and a.tokens.rpg==4)
for id=1,3 do
	match:launch(a,"rpg",id,origin,velocity)
	local p=assert(match.packs[1])
	assert(p.due-match.time>1.25 and math.abs(p.point.Y-.059)<.01)
	target.pos=p.point+V(0,.94,0)
	target.history={{pos=target.pos}}
	match:impact(a,id,p.point,2)
	match.time=p.due-.01
	match:stepPacks()
	assert(booms==id-1 and #match.packs==1)
	if id==2 then target.pos+=V(7,0,0) end
	if id==3 then
		target.pos+=V(2,0,0)
		world:add(CF(p.point+V(1,1,0)),V(.2,3,3))
	end
	match.time=p.due
	match:stepPacks()
	assert(booms==id and #match.packs==0 and hits==1)
end
match:launch(a,"rpg",4,origin,velocity)
assert(#match.packs==0)
print("C4 timing, hit, dodge, cover, limits passed")
