local r=require("@lune/roblox")
local load=require("./test-runtime")
local V=r.Vector3.new
local R,M=load("Rounds"),load("Match")
local catalog=load("VictoryCatalog")
assert(#catalog.order==2 and catalog.order[1]==2 and catalog.order[2]==3)
for _,id in {0,1,4,5,6,7,8,"3"} do assert(catalog.valid(id)==2) end
for id in catalog.list do assert(catalog.valid(id)==id) end
local function noop() end
local world=load("World").new()
world:add(r.CFrame.new(0,-1,0),V(100,2,100))
local m=setmetatable({world=world,actors={},darts={},arena=1,citySpawns={V(18,1,0)},maps={"CITY"},time=0,
	send={all=noop,to=noop,others=noop},progress={on_kill=noop},drop_skull=noop,send_profile=noop},M)
for id=1,4 do
	m.actors[id]={id=id,kind="player",player={UserId=id},name="Test"..id,pos=V(id*3,1,0),deployed=true,
		alive=true,hp=100,shield=100,max_hp=100,max_shield=100,kills=0,deaths=0,safe=0,
		profile={loaded=true,skulls=0},perks={pending=0},skin=1,wear={}}
end
local a,b,c,d=table.unpack(m.actors)
local function start(mode)
	m.finale={}
	R.ballot(m)
	m:message(a.player,"vote",1)
	m:message(a.player,"modeVote",mode)
	m:message(a.player,"modeVote",1)
	m:message(b.player,"modeVote",0/0)
	assert(m.finale.count[1]==1 and m.finale.modes[mode]==1)
	R.resolve(m)
	assert(m.mode==mode)
	m.finale=nil
	R.reset(m)
end
m.finale={}
R.ballot(m)
m:message(a.player,"modeVote",2)
m:message(c.player,"modeVote",3)
m:message(d.player,"vote",1)
R.leave(m,d)
assert(m.finale.modes[2]==0 and m.finale.modes[3]==1 and m.finale.count[1]==0)
m:message(a.player,"modeVote",1)
assert(m.finale.modes[1]==1)
d.deployed=true
start(2)
assert(a.team==d.team and b.team==c.team and a.team~=b.team)
assert(not R.reserve(m,{}))
m:damage(a,70,d)
assert(a.hp+a.shield==200)
R.leave(m,d)
assert(m.short and R.reserve(m,d) and d.team==a.team and not m.short)
d.deployed=true
m.teamScore[a.team]=19
m:kill(b,a)
assert(m.finale and m.teamScore[a.team]==20 and m:score_list()[1][5]==a.team)
b.alive=true
start(3)
a.pos=m.crown
R.step(m,.05)
assert(m.holder==a)
R.step(m,.2)
a.pos=V(12,1,5)
m:kill(a,b)
assert(not m.holder and m.crown.X==12 and a.hold==.2)
m.time+=15
R.step(m,.01)
assert(m.crown==m.home)
b.pos=m.crown
R.step(m,.01)
assert(m.holder==b)
b.hold=59.94
R.step(m,.1)
assert(m.finale and b.hold==60 and m:score_list()[1][1]==b.id)
start(1)
b.kills=29
m:kill(c,b)
assert(m.finale and not b.team and not m.holder)
local Arena=load("Arena")
local yard={y=550,spawns={}}
world.rooms={[Arena.YARD]=yard}
load("Yard")(world,yard)
assert(#yard.spawns==10 and world:raycast(yard.opening[1],yard.opening[-1]))
for _,spot in yard.spawns do
	assert(world:fits(spot,1.96,.6) and world:raycast(spot,spot-V(0,2,0)))
end
m.maps=Arena.names
m.finale={}
R.ballot(m)
-- 1V1 не голосуют: он включается сам, когда на сервере ровно двое
m:message(a.player,"modeVote",4)
assert(m.finale.modes[4]==nil)
R.leave(m,c) m.actors[c.id]=nil
R.leave(m,d) m.actors[d.id]=nil
m:message(a.player,"modeVote",1)
assert(m.finale.modes[1]==0)
R.resolve(m)
assert(m.mode==4 and m.arena==Arena.YARD and m.spawns==yard.spawns)
m.finale=nil
R.reset(m)
m.openingSide=1
a.pos=m:pick_spawn(a)
b.pos=m:pick_spawn(b)
m.openingSide=nil
assert(a.pos.Z==-b.pos.Z and not R.reserve(m,c))
R.leave(m,b)
assert(not m.short and R.reserve(m,b))
b.deployed,b.alive,a.alive=true,true,true
local finaleArena,finaleScene
m.send.all=function(event,...)
	if event=="finale" then finaleArena,finaleScene=select(7,...) end
end
a.victoryScene=3
a.kills,b.kills=8,0
m:kill(b,a)
assert(not m.finale)
b.alive=true
m:kill(b,a)
assert(m.finale and a.kills==10 and finaleArena==Arena.YARD and finaleScene==3)
-- зашёл третий: обычный матч, снова остались двое: 1V1
m.finale=nil
R.reset(m)
local reset=0
m.new_match=function() reset+=1 end
m.send.all=noop
m.actors[c.id]=c
R.population(m)
assert(m.mode==1 and reset==0)
m.actors[c.id]=nil
R.population(m)
assert(m.mode==4 and reset==1 and m.arena==Arena.YARD)
print("Yard spawns, duel voting, capacity, win and fallback passed")
print("DM, teams, friendly fire, replacement, Crown, voting and wins passed")
local Cases,Skins=load("Cases"),load("Skins")
local rig=load("Stickman").new()
local total=0
local reference
rig:animate(1/60,V(0,0,-9),0)
rig:hands_on_hips()
for _,tier in Cases.ODDS do
	local pool=Cases.pool(tier.id,"arcade")
	assert(#pool>0)
	for _,i in pool do
		local item=Skins.CHARACTERS[i]
		rig:wear(Skins.look(i))
		rig:animate_fx(.1)
		assert(rig.pack and #rig.pack.children>0)
		-- Dressing a posed rig must not alter any damage volumes.
		local hits=rig:hit_parts(r.CFrame.identity)
		reference=reference or hits
		assert(#hits==#reference,item.name)
		for j,part in hits do
			local old=reference[j]
			assert(part.size==old.size and part.cf==old.cf and part.zone==old.zone,item.name)
		end
		for slot,id in item.items do
			if slot=="effect" then continue end
			local wear=Skins.valid_wear({[Skins.key("character",i)]=true},1,{[slot]=id})
			assert(wear[slot]==id)
			rig:wear(Skins.look(1,wear))
			total+=1
		end
	end
end
assert(total==63)
-- IDs are save positions. New Arcade sets must come after the original eight.
local arcade={}
for _,item in Skins.CHARACTERS do
	if item.collection=="arcade" then table.insert(arcade,item.items.head) end
end
assert(table.concat(arcade,",")=="kickflip,lofi,sundae,catbyte,cardsharp,solstice,backlot,slipstream,polo")
local wardrobe=load("Wardrobe")
rig:wear(wardrobe.compose({legs="kickflip",shoes="sundae",top="slipstream",head="backlot",back="catbyte"}))
for frame=1,60 do
	local crouch=math.sin(frame*math.pi/60)
	rig:animate(1/60,V(0,0,-9),0,crouch)
	rig:hands_on_hips()
	for _,piece in rig.extras do
		if piece.panelSpan then
			assert(math.abs(piece.size.Z-piece.parent.size.Z*piece.panelSpan)<.00051)
			assert(math.abs(piece.cf.Z-piece.parent.size.Z*piece.panelCenter)<.00025)
		end
	end
end
local tailored=table.clone(rig.tailored)
assert(#tailored>0)
rig:wear(Skins.look(1))
for _,node in tailored do assert(not node.visualGrow and not node.visualShift) end
print("Arcade standalone slots",total)
