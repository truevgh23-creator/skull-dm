-- Local-space choreography. Each cue runs once even if a frame skips across it.
local M=require(script.Parent.Mathx)
local V,CF,A,rgb=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB
local sin,cos,pi,ease=math.sin,math.cos,math.pi,M.smoothstep
local gold,red,ice,white=rgb(255,179,50),rgb(255,38,53),rgb(70,206,255),rgb(255,240,217)
local violet=rgb(182,89,255)
local Finish={}

local function line(fx,a,b,w,c,life)
	fx:beam(a,a,b,b,w,c,white,life,.94)
end

local function flare(scene,at,c)
	local fx=scene.vfx
	fx:light(at,c,5,3,.78)
	fx:burst("halo",at,1,4.2,.72,0,white,c)
	fx:burst("star",at,29,.125,1.38,3.8,white,c,Vector3.yAxis,130,V(0,-3,0))
	scene.white=.155
	scene.sounds.boom:play()
end

local function throne(scene,t,cue)
	local fx=scene.vfx
	if cue(5.65) then
		for i,entry in scene.shot.court do
			local side=math.sign(entry.at.X)
			local dest=V(side*(.89+.31*((i-1)%3)),1.85-.24*((i-1)%3),-.47)
			local function path(q)
				local f=ease(0,1,q)
				return entry.at:Lerp(dest,f)+V(side*.48,.18,.23)*sin(f*pi)
			end
			fx:trail(path,.085,red,gold,1.83,.38)
			fx:animate(4.3,function(q)
				local age=q*4.3
				local u=math.min(1,age/1.83)
				local pos=path(u)+V(0,.068*sin(4*age+i)*u,0)
				entry.node:render(CF(scene.stage+pos)*A(.14,pi+2*pi*side*ease(0,1,u)+side*.36,.16*side),scene.folder)
			end)
		end
	end
	if cue(7.48) then
		local at=V(0,1.97,-.50)
		flare(scene,at,gold)
		local pts={V(-.52,0,0),V(-.72,.5,0),V(-.31,.27,0),V(0,.76,0),V(.31,.27,0),V(.72,.5,0),V(.52,0,0),V(-.52,0,0)}
		for j=2,#pts do
			local a,b=at+pts[j-1],at+pts[j]
			line(fx,a,b,.044,gold,2.68)
			fx:burst("glint",a,1,.25,1.94,0,gold,red)
		end
		line(fx,at+V(-.49,-.095,0),at+V(.49,-.095,0),.028,red,2.45)
	end
end

local function deadeye(scene,t,cue)
	local fx=scene.vfx
	if cue(5.05) then
		for i=1,8 do
			local a=i*pi/4
			fx:trail(function(q)
				local angle=a+q*pi
				return V(0,1.31,-.64)+V(cos(angle),sin(angle),0)*(1.96-.82*q)
			end,.052,gold,red,2.27,.33)
		end
	end
	if cue(6.76) then
		local at=V(0,1.31,-.64)
		for j=1,4 do
			local a=j*pi*.5
			local n,r=V(cos(a),sin(a),0),V(-sin(a),cos(a),0)
			local x,y=at+n*1.14,at+r*1.14
			fx:beam(x,x+r*.63,y+n*.63,y,.039,red,gold,2.84,.93)
			line(fx,at+n*.79,at+n*1.47,.05,gold,2.61)
		end
	end
	if cue(7.55) then
		local gun=scene.shot.gun
		local at=gun.node:world(scene.root_cf)*gun.muzzle-scene.stage
		flare(scene,at,gold)
		for i=1,12 do
			local a=i*pi/6
			local dir=V(cos(a),sin(a),1.1)
			fx:trail(function(q) return at+dir*(q*2.35) end,.032,gold,red,.56,.27)
		end
	end
end

local function fault(scene,t,cue)
	local fx=scene.vfx
	if cue(4.48) then
		for i=1,14 do
			local a=i*pi/7
			local side=if i%2==0 then -1 else 1
			local start=V(side*(.85+.9*math.abs(sin(a))),-.3,cos(a)*.94)
			local size=.14+.032*(i%5)
			local rock=Instance.new("Part")
			rock.Anchored,rock.CanTouch,rock.CanCollide,rock.CanQuery=true,false,false,false
			rock.Material=Enum.Material.Slate
			rock.Color=rgb(55,69,87)
			rock.Size=V(size,.82*size,1.25*size)*M.S
			rock.Parent=scene.folder
			local edge=rock:Clone()
			edge.Material,edge.Color=Enum.Material.Neon,ice
			edge.Size=V(1.02*size,.064*size,1.27*size)*M.S
			edge.Parent=scene.folder
			fx:animate(4.87,function(q)
				local u=ease(.024*(i%5),.61,q)
				local kick=ease(.624,.83,q)
				local pos=start+V(.26*side*sin(6*q+a),u*(1.64+.96*sin(a*3)),0)+V(1.73*side,1.5,-1)*kick
				local cf=CF((scene.stage+pos)*M.S)*A(a+q*4,q*side*5,a+kick*4)
				rock.CFrame,edge.CFrame=cf,cf
				rock.Transparency=ease(.78,1,q)
				edge.Transparency=rock.Transparency
			end)
		end
	end
	if cue(7.52) then
		flare(scene,V(0,.24,.21),ice)
		for _,s in {-1,1} do
			for i=1,3 do
				local b=V(s*(.55+i*.66),2.96-.31*i,-.69)
				fx:bolt(V(0,.13,-.37),b,.053,ice,s*i,1.56)
				fx:burst("mist",V(s*i*.57,.08,0),4,1.25,1.67,1.3,ice,white)
			end
		end
	end
end

local function orbit(scene,t,cue)
	local fx=scene.vfx
	if cue(5.9) then
		for j=1,6 do
			local a=j*pi/3
			fx:trail(function(q)
				local angle=a+q*2.6*pi
				local r=sin(pi*q)*1.48
				return V(-.37,1.59,.36):Lerp(V(0,2.79,-.22),q)+V(cos(angle)*r,.47*sin(angle)*r,sin(angle)*r*.58)
			end,.067,violet,ice,1.84,.35)
		end
	end
	if cue(7.74) then
		local at=V(0,2.79,-.22)
		flare(scene,at,violet)
		for j=1,8 do
			local a=j*pi/4
			local n,r=V(cos(a),sin(a),0),V(-sin(a),cos(a),0)
			local tip=at+n*(if j%2==0 then .87 else .72)
			for _,s in {-1,1} do line(fx,at+n*.39+r*(s*.105),tip,.03,ice,1.53) end
		end
	end
end

local function wings(scene,t,cue)
	local fx=scene.vfx
	for j=1,6 do
		if cue(5.63+.26*j) then
			for _,s in {-1,1} do
				local base=V(s*.19,1.1,-.38)
				local tip=V(s*(2.63-.15*j),3.02-.405*j,-.67)
				local a,b=base+V(.86*s,1.3-.17*j,0),tip+V(-s*.88,-.45,0)
				fx:beam(base,a,b,tip,.136,ice,gold,3.94-.24*j,.035)
				fx:beam(base,a,b,tip,.44,ice,white,3.65-.22*j,.08,true)
				fx:burst("star",tip,4,.114,1.4,1,white,ice)
			end
		end
	end
	if cue(7.62) then
		flare(scene,V(0,1.18,-.38),ice)
		for _,s in {-1,1} do
			fx:burst("petal",V(s*1.25,1.68,-.68),32,.23,2.32,2.65,ice,white,V(s,.32,0),49,V(0,-2.36,0))
		end
	end
end

local tracks={[3]=throne,[4]=deadeye,[5]=fault,[6]=orbit,[7]=wings}
function Finish.step(scene,cue)
	if cue(5.4) then scene.sounds.riser:play() end
	tracks[scene.shot.id](scene,scene.t,cue)
end
return Finish
