local V=Vector3.new
local R={}
local function players(m)
	local out={}
	for _,a in m.actors do
		if a.kind=="player" and a.deployed then table.insert(out,a) end
	end
	return out
end

function R.allies(a,b)
	return a and b and a~=b and a.team~=nil and a.team==b.team
end

-- Lobby players occupy a server slot too. Bots and training dummies do not.
local function duel(m)
	local count=0
	for _,a in m.actors do
		if a.kind=="player" then count+=1 end
	end
	return count==2
end

local function arena(m,index)
	m.arena=index
	m.spawns=if index==1 then m.citySpawns else m.world.rooms[index].spawns
end

local required={[2]=4}
function R.ballot(m)
	local f=m.finale
	if not f.votes then
		f.left,f.votes,f.modeVotes=12,{},{}
		f.count,f.modes=table.create(#m.maps,0),{0,0,0}
	end
	local playing=#players(m)
	local auto=duel(m)
	if auto then
		table.clear(f.modeVotes)
		for i=1,#f.modes do f.modes[i]=0 end
	end
	for mode,n in required do
		if playing~=n then
			for id,choice in f.modeVotes do
				if choice==mode then f.modeVotes[id]=nil end
			end
			f.modes[mode]=0
		end
	end
	m.send.all("ballot",f.count,math.max(f.left,0),f.modes,playing,auto)
end

function R.vote(m,a,key,index,userId)
	local f=m.finale
	if not (f and f.votes and a.deployed and type(index)=="number" and index%1==0) then return end
	local mode=key=="modeVote"
	if mode and (index==4 or duel(m)) then return end
	local votes=if mode then f.modeVotes else f.votes
	local count=if mode then f.modes else f.count
	if not count[index] or votes[userId] or (mode and required[index] and #players(m)~=required[index]) then return end
	votes[userId]=index
	count[index]+=1
	R.ballot(m)
end

local function winner(count,default)
	local best=math.max(table.unpack(count))
	if best==0 then return default end
	local ties={}
	for i,n in count do if n==best then table.insert(ties,i) end end
	return ties[math.random(#ties)]
end

function R.resolve(m)
	local f=m.finale
	local playing=#players(m)
	for mode,n in required do
		if playing~=n then f.modes[mode]=0 end
	end
	m.mode=if duel(m) then 4 else winner(f.modes,1)
	arena(m,winner(f.count,if m.mode==4 then m.duelArena or m.arena else m.arena))
end

function R.population(m)
	-- A finished match keeps its winner. Re-evaluate the ballot as people connect.
	if m.finale then
		if m.finale.votes then R.ballot(m) end
		return
	end
	if duel(m) then
		if m.mode==4 then return end
		m.mode=4
		arena(m,m.duelArena or m.arena)
		m:new_match()
	elseif m.mode==4 then
		m.mode=1
		R.reset(m)
		m.send.all("toast","Player count changed  /  Deathmatch","info")
	end
end

-- Crown rests above a walkable surface on this arena's layer.
local function ground(m,p,base)
	local hit=m.world:raycast(p,p-V(0,20,0))
	if hit and hit.normal.Y>.65 and math.abs(hit.position.Y-base)<10 then
		local at=hit.position+V(0,1.02,0)
		if m.world:fits(at,1.9,.45) then return at end
	end
end

local function home(m)
	local y=if m.arena==1 then 0 else m.world.rooms[m.arena].y
	for _,off in {V(0,5,0),V(4,5,0),V(-4,5,0),V(0,5,5),V(0,5,-5)} do
		local at=ground(m,V(0,y,0)+off,y)
		if at then return at end
	end
	return m.spawns[1]
end

function R.sync(m,player)
	local teams={}
	local active=players(m)
	for _,a in active do if a.team then table.insert(teams,{a.id,a.team}) end end
	local state={id=m.mode or 1,teams=teams,score=m.teamScore,holder=m.holder and m.holder.id,
		at=m.crown,waiting=m.mode==4 and #active<2,remaining=m.short and math.max(0,math.ceil(m.short-m.time))}
	if player then m.send.to(player,"mode",state) else m.send.all("mode",state) end
end

function R.reset(m)
	m.holder,m.crown,m.short,m.home,m.returnAt=nil,nil,nil,nil,nil
	m.teamScore={0,0}
	m.scores=""
	for _,a in m.actors do a.team,a.hold=nil,0 end
	if m.mode==2 then
		local list=players(m)
		table.sort(list,function(a,b)
			if a.kills==b.kills then return a.id<b.id end
			return a.kills>b.kills
		end)
		for i,a in list do a.team=if i==1 or i==4 then 1 else 2 end
	elseif m.mode==3 then
		m.home=home(m)
		m.crown=m.home
	end
	R.sync(m)
end

function R.reserve(m,a)
	if m.mode==4 then
		return duel(m) and #players(m)<2
	end
	if m.mode~=2 or a.team then return true end
	local count={0,0}
	for _,other in players(m) do if other.team then count[other.team]+=1 end end
	if count[1]>=2 and count[2]>=2 then return false end
	a.team=if count[1]<=count[2] then 1 else 2
	if count[1]+count[2]==3 then m.short=nil end
	return true
end

function R.drop(m,a)
	if m.mode~=3 or m.holder~=a then return end
	m.holder=nil
	m.crown=ground(m,a.pos,m.home.Y) or m.home
	m.returnAt=m.time+14
	m.lock=m.time+.4
	R.sync(m)
end

function R.leave(m,a)
	if not a.deployed then return end
	R.drop(m,a)
	a.deployed=false
	a.team=nil
	if m.finale and m.finale.votes then
		local f=m.finale
		for _,pair in {{f.votes,f.count},{f.modeVotes,f.modes}} do
			local i=pair[1][a.id]
			if i then pair[2][i]-=1 pair[1][a.id]=nil end
		end
		R.ballot(m)
	elseif m.mode==4 and not m.finale then
		R.sync(m)
	elseif required[m.mode] and not m.finale then
		m.short=m.short or m.time+25
		R.sync(m)
	end
end

function R.step(m,dt)
	if m.finale then return end
	if required[m.mode] and m.short then
		if m.time>=m.short then
			m.mode=1
			m:new_match()
			m.send.all("toast","2V2 short a player  /  Deathmatch started","info")
		elseif math.floor(m.time)~=math.floor(m.time-dt) then R.sync(m) end
	elseif m.mode==3 then
		local a=m.holder
		if a then
			if not a.alive or not a.deployed then R.drop(m,a) return end
			a.hold=math.min(60,a.hold+dt)
			if a.hold>=60 then m:start_finale(a) end
			return
		end
		if m.returnAt and m.time>=m.returnAt then
			m.crown,m.returnAt=m.home,nil
			R.sync(m)
		end
		if m.time<(m.lock or 0) then return end
		local best,d=nil,1.85
		for _,p in m.actors do
			if p.kind~="player" or not p.alive or not p.deployed then continue end
			local dist=(p.pos-m.crown).Magnitude
			if dist<d and not m.world:raycast(m.crown,p.pos) then best,d=p,dist end
		end
		if best then
			m.holder,m.crown,m.returnAt=best,nil,nil
			best.safe=0
			R.sync(m)
		end
	end
end
return R
