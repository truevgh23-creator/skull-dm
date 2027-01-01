local S=require(script.Parent.Mathx).S
local Theme=require(script.Parent.Theme)
local V,C=Vector3.new,Color3.fromRGB
local gold,blue,red=C(255,199,57),C(91,211,255),C(255,98,98)
local M={}
local Rules=require(script.Parent.Rules)

local function makeCrown()
	local model=Instance.new("Model")
	model.Name="MatchCrown"
	local function piece(cf,size,color,glow)
		local p=Instance.new("Part")
		p.Anchored,p.CanCollide,p.CanQuery,p.CanTouch,p.CastShadow=true,false,false,false,false
		p.Material=if glow then Enum.Material.Neon else Enum.Material.Metal
		p.Color,p.Size,p.CFrame=color,size*S,cf
		p.Parent=model
	end
	for i=0,9 do
		local cf=CFrame.Angles(0,i*math.pi/5,0)*CFrame.new(0,0,.29*S)
		piece(cf,V(.19,.13,.048),gold)
		piece(cf*CFrame.new(0,-.055*S,.014*S),V(.19,.028,.052),C(220,115,23))
		if i%2==0 then
			piece(cf*CFrame.new(0,.115*S,0)*CFrame.Angles(0,0,math.pi/4),V(.174,.174,.052),gold)
			piece(cf*CFrame.new(0,.11*S,.034*S)*CFrame.Angles(0,0,math.pi/4),V(.068,.068,.025),red,true)
			piece(cf*CFrame.new(0,.244*S,0),V(.057,.057,.057),gold,true)
		end
	end
	return model
end

function M.update(net)
	local data=net.round
	local ctx=net.ctx
	local point=nil
	if data and data.id==3 and net.deployed and not net.waiting and not ctx.finale.active and not (net.menu and net.menu.vote) then
		point=data.at
		if data.holder and data.holder~=net.me then
			local p=ctx.others:position(data.holder)
			if p then point=p+V(0,1.64,0) end
		end
	end
	net.objectiveAt=point
	if not point then
		if net.crown then net.crown:Destroy() net.crown=nil end
		return
	end
	if not net.crown then net.crown=makeCrown() net.crown.Parent=workspace end
	local t=os.clock()
	net.crown:PivotTo(CFrame.new((point+V(0,.08*math.sin(3*t),0))*S)*CFrame.Angles(0,t*1.6,0))
end

function M.marker(net,g,cam)
	local point,color,label=net.objectiveAt,gold,"CROWN"
	if net.mode==2 then
		for id,team in net.teams do
			if id~=net.me and team==net.teams[net.me] then
				local a=net.ctx.others.actors[id]
				if a and a.present and not a.dead then point=a.pos+V(0,1.24,0) end
			end
		end
		color,label=blue,"ALLY"
	end
	if not point then return end
	local screen=cam:WorldToViewportPoint(point*S)
	local x,y=screen.X/g.k,screen.Y/g.k-35
	if screen.Z<0 or x<56 or x>g.w-56 or y<80 or y>g.h-110 then
		local dir=cam.CFrame:PointToObjectSpace(point*S)
		local theta=math.atan2(dir.X,-dir.Z)-math.pi/2
		local dx,dy=math.cos(theta),math.sin(theta)
		x,y=g.w*(.5+.37*dx),g.h*(.5+.31*dy)
		for _,s in {-1,1} do
			g:line(x+dx*54,y+dy*28,x+dx*45+s*dy*6,y+dy*19-s*dx*6,color,1,3)
		end
	else
		y=math.min(y,if math.abs(x-g.w*.5)<61 and y<g.h*.5+30 then g.h*.5-44 else y)
	end
	local d=math.round((net.ctx.player.body.pos-point).Magnitude)
	g:rect(x-47,y-13,94,24,Theme.Navy,.87,"round")
	g:text(x-47,y+5,`{label}  {d}m`,13,color,1,"center",94,0,Theme.Bold)
end

function M.score(hud,net,g,top)
	local data=net.round
	local cx,y=g.w/2,top+9
	hud:zone("board",cx-173,y,346,48)
	g:rect(cx-173,y,346,48,Theme.Navy,.92,"tile")
	if data.id==4 then
		local mine,rival=0,0
		for _,row in net.scores do
			if row[1]==net.me then mine=row[2] else rival=row[2] end
		end
		g:text(cx-160,y+21,"YOU   "..mine,18,blue,1,"left",104,0,Theme.Heavy)
		g:text(cx-50,y+21,"1V1",17,Theme.Text,1,"center",100,0,Theme.Heavy)
		g:text(cx+160,y+21,rival.."   RIVAL",18,red,1,"right",104,0,Theme.Heavy)
		local line=if data.remaining then "WAITING FOR RIVAL   /   DM IN "..data.remaining.."s" else "FIRST TO "..Rules.DUEL_KILLS.." KILLS"
		g:text(cx-163,y+40,line,12,Theme.Text,1,"center",326)
	elseif data.id==2 then
		local team=net.teams[net.me]
		g:text(cx-165,y+22,"BLUE   "..data.score[1],18,blue,1,"left",114,0,Theme.Heavy)
		g:text(cx-52,y+22,"2V2    /    20",14,Theme.Text,1,"center",104)
		g:text(cx+165,y+22,data.score[2].."   RED",18,red,1,"right",114,0,Theme.Heavy)
		local line=if data.remaining then "WAITING FOR 4    /    DM IN "..data.remaining.."s" elseif team==1 then "BLUE TEAM" else "RED TEAM"
		g:text(cx-163,y+40,line,12,if team==1 then blue else red,1,"center",326)
	else
		local mine,lead=0,0
		for _,row in net.scores do
			if row[1]==net.me then mine=row[4] or 0 end
			lead=math.max(lead,row[4] or 0)
		end
		local status=if not data.holder then "CLAIM THE CROWN" elseif data.holder==net.me then "YOU HOLD THE CROWN" else "HUNT   /   "..(net.names[data.holder] or "CARRIER")
		g:text(cx-160,y+20,status,16,gold,1,"center",320,0,Theme.Heavy,true)
		g:text(cx-160,y+38,"YOU   "..mine.." / 60s         LEAD   "..lead.."s",13,Theme.Text,1,"center",320)
		if mine>0 then g:rect(cx-169,y+45,338*mine/60,3,gold) end
	end
	return y+50
end
return M
