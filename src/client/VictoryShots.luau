local M=require(script.Parent.Mathx)
local Guns=require(script.Parent.Guns)
local Skulls=require(script.Parent.Skulls)
local V,CF,A,rgb=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB
local sin,cos,pi,ease=math.sin,math.cos,math.pi,M.smoothstep
local gold,red,ice=rgb(255,195,82),rgb(250,44,55),rgb(88,209,255)
local Shots={}
local Finish=require(script.Parent.VictoryFinish)

-- Build static props once. Positions are relative to the winner's feet in metres.
local function throne(scene,state)
	state.court={}
	local rig=scene.model
	state.padding=0
	for _,part in rig.hips[1].children do
		if part.size and part.size.X>.41 then state.padding=.035 end
	end
	-- Lay dangling belt straps along the raised leg for this seated rig only.
	for _,belt in {rig.hips[1],rig.hips[2]} do
		for _,part in belt.children do
			if part.size and part.size.Y>.27 and part.size.Z<.04 then
				table.insert(rig.anims,function()
					local anchor=part.cf*V(0,part.size.Y*.5,0)
					part.cf=CF(anchor)*A(.96,0,-.52)*CF(0,-part.size.Y*.5,0)
				end)
			end
		end
	end
	-- Recess the padded back when the outfit carries a deck or a backpack.
	local recess=if scene.model.pack then .31 else 0
	local leather,pipe,brass=rgb(99,18,31),rgb(44,17,28),rgb(222,158,73)
	local function block(x,y,z,w,h,d,c,tilt)
		local part=Instance.new("Part")
		part.Anchored,part.CanCollide,part.CanQuery,part.CanTouch=true,false,false,false
		part.Material=if c==brass then Enum.Material.Metal else Enum.Material.SmoothPlastic
		part.Size=V(w,h,d)*M.S
		part.CFrame=CF((scene.stage+V(x,y,z))*M.S)*A(tilt or 0,0,0)
		part.Color=c
		part.Parent=scene.folder
	end
	block(0,.29,-recess*.5,1.30,.22,.79+recess,pipe)
	block(0,.45,-recess*.5,1.13,.10,.79+recess,leather)
	block(0,1.01,-.44-recess,1.12,1.49,.18,pipe,-.13)
	for j=-2,2 do
		block(j*.211,1.08,-.35-recess,.202,1.23,.14,leather,-.13)
		for k=0,2 do block(j*.211,.96+.25*k,-.252-.033*k-recess,.029,.029,.034,brass) end
	end
	for _,s in {-1,1} do
		block(s*.64,.566,-recess*.5,.15,.396,.78+recess,pipe)
		block(s*.64,.788,-recess*.5,.17,.052,.79+recess,leather)
		block(s*.64,.723,.402,.15,.022,.024,brass)
		for _,z in {-.29,.29} do block(s*.51,.091,z,.085,.182,.085,brass) end
	end
	local rng=Random.new(393)
	local function bone(x,y,z,size,rise)
		local skull=Skulls.build()
		skull.scale=Vector3.one*size
		local at=V(x,y+.25*size,z)
		if rise then table.insert(state.court,{node=skull,at=at}) end
		skull:render(CF(scene.stage+at)*A(rng:NextNumber(-.24,.24),pi+rng:NextNumber(-1,1),rng:NextNumber(-.45,.45)),scene.folder)
	end
	for _,s in {-1,1} do
		for layer=0,2 do
			for i=0,3-layer do
				for j=0,2-layer do
					bone(s*(.91+.28*i+.14*layer),layer*.255,-.27+j*.29+layer*.15,.66,layer==2 or (layer==1 and i==2 and j==1))
				end
			end
		end
		for i=1,6 do bone(s*(.32+.25*i),0,.72+rng:NextNumber(0,.57),rng:NextNumber(.44,.67)) end
	end
end

function Shots.new(scene,id)
	local state={id=id,events={}}
	if id==3 then throne(scene,state) end
	if id==3 or id==4 or id==7 then
		local gun=Guns.rifle(scene.model.upper,scene.hands[2].color or scene.model.handColor or rgb(48,48,53))
		Guns.attach(gun,"rifle",{})
		gun.left_hand.visible=id~=3
		scene.hands[1].visible=id==3
		scene.hands[2].visible=false
		state.gun=gun
	end
	return state
end

local function grip(state,p,at,pitch,yaw,roll)
	local gun=state.gun
	local cf=CF(at)*A(pitch,yaw,roll)*CF(-gun.right_rest)
	gun.node.cf=cf
	p.rh=at
	if state.id~=3 then p.lh=cf*gun.left_rest end
end

function Shots.frame(scene,dt,p)
	local state,t=scene.shot,scene.t
	local id,fx=state.id,scene.vfx
	local function cue(at)
		if t<at or state.events[at] then return false end
		state.events[at]=true
		return true
	end
	local k=ease(0,9.8,t)
	local eye,focus,fov=V(0,1,3.2),V(0,1,0),45
	local breath=.012*sin(2.4*t)
	p.head=breath
	local shoot=false
	local build=ease(5.3,7.44,t)
	local hit=ease(7.43,7.69,t)
	local settle=ease(7.78,9.82,t)
	local peak=hit-ease(7.79,8.52,t)
	local finish=build-settle
	if id==3 then
		local lift=ease(1.4,3.6,t)
		local nod=ease(5,5.47,t)-ease(5.47,6.4,t)
		p.hip,p.shift,p.lean=-.303+state.padding+breath*.22,-.052,-.17+.19*build-.193*hit
		p.head,p.look=-.47+.31*lift-.15*nod,.52*(1-lift)-.18*sin(t*.71)
		p.lf,p.lk=V(-.26,-.438,-.215),V(-.32,.014,-.343)
		p.rf,p.rk=V(.32,-.95,-.781),V(.23,-.294+state.padding,-.541)
		p.head+=.23*hit-.14*settle
		p.look*=1-build
		p.lh=V(-.31,.356+breath,-.42):Lerp(V(-.43,.58,-.35),build-hit*.83)
		p.lp=V(-.72,.1,-.28)
		grip(state,p,V(.39,.29+breath+.053*peak,-.355),.58+.4*lift+.23*peak,-.4,.15)
		local wide=ease(.1,4.35,t)
		eye=V(-1.32,.36,2.02):Lerp(V(.82,.93,3.23),wide)+V(-.94,0,-.52)*ease(4.35,9.8,t)
		focus=V(-.52,.46,.24):Lerp(V(0,.87,0),ease(0,2.4,t))
		eye=eye:Lerp(V(-.59,1.02,3.98),build):Lerp(V(.27,.79,3.19),settle)
		focus+=V(0,.40*build-.13*settle,0)
		fov=49-5*k+4*build+3*peak
		if cue(2.6) then fx:light(V(0,.72,-.3),red,3,2,3) end
		if cue(5.5) then fx:burst("cinder",V(0,.1,.4),42,.07,3,1.6,red,gold,Vector3.yAxis,63) end
	elseif id==4 then
		local turn=ease(.95,2.28,t)
		local aim=ease(2,3.14,t)-ease(4.53,5.63,t)+ease(6.23,7.35,t)-settle
		local recoil=ease(4.12,4.21,t)-ease(4.21,4.71,t)+ease(7.55,7.66,t)-ease(7.66,8.33,t)
		p.yaw=-2.63*(1-turn)+.89*(ease(4.58,5.9,t)-ease(6.15,7.28,t))-.40*settle
		p.look=.73*(ease(.3,1.2,t)-turn)-.74*(ease(4.74,5.84,t)-ease(6.1,7.1,t))+.38*settle
		p.lean=.12*aim-.1*recoil
		p.lf=V(-.25,-.95,-.21)
		grip(state,p,V(.22,.12,-.19):Lerp(V(.125,.409,-.23),aim),-.49+.62*aim+.23*recoil,1.04*(1-aim)+.06,-.2*(1-aim))
		shoot=cue(4.12) or cue(7.55)
		eye=V(-1.6,1.36,2.68):Lerp(V(-.23,1.48,1.65),ease(0,4,t)):Lerp(V(1,.8,2.94),ease(4.12,6,t))
		focus=V(0,1.27+.22*aim,0)
		local snap=ease(6.78,7.53,t)
		eye=eye:Lerp(V(-.23,1.48,1.92),snap):Lerp(V(.06,1.08,3.58),ease(7.55,8.38,t)):Lerp(V(-.67,1.15,2.52),settle)
		focus=focus:Lerp(V(0,1.18,0),hit)
		fov=48-16*aim+8*recoil+11*hit-15*settle
	elseif id==5 then
		local impact=ease(1.22,1.81,t)
		local land=impact-ease(3.2,5.97,t)
		local up=1-ease(.25,1.81,t)
		p.lift=3.1*up
		p.hip=.04-.53*land
		p.lean=.47*up+.75*land
		p.lf,p.rf=V(-.26,-.95,-.27),V(.3,-.95,.11+.55*land)
		p.rk=V(.23,-.36-.47*land,-.13)
		p.rh=V(.37,.79,-.08):Lerp(V(.225,-.12,-.435),impact):Lerp(V(.31,.1,-.17),ease(3.4,6,t))
		p.lh=V(-.51,.19,.28):Lerp(V(-.34,.04,-.15),ease(3.12,5.1,t))
		p.head=.45*land-.23*up
		if cue(1.81) then
			scene.sounds.boom:play()
			local at=V(-.23,.07,.49)
			fx:burst("halo",at,2,6,.74,0,ice,gold)
			fx:burst("spark",at,58,.12,1.37,5,ice,gold,Vector3.yAxis,68,V(0,-6,0))
			for j=1,10 do
				local a=j*pi*.2
				fx:bolt(at,at+V(cos(a)*2.6,0,sin(a)*2.6),.036,ice,j,.85)
			end
		end
		eye=V(1.32-2.27*k,.42+up*2,3.43+land)
		focus=V(0,1.05+up*3-.49*land,0)
		local charge=ease(4.73,6.89,t)
		local strike=ease(7.12,7.54,t)
		p.hip+=.72*(charge-strike)-.35*(strike-settle)
		p.rf+=V(0,.68*(charge-strike),0)
		p.lf+=V(0,.66*(charge-strike),0)
		p.rk+=V(0,.67*(charge-strike)-.28*(strike-settle),0)
		p.lean+=.53*(strike-settle)
		p.rh=p.rh:Lerp(V(.46,.87,-.13),charge):Lerp(V(.22,-.25,-.36),strike):Lerp(V(.36,.09,-.22),settle)
		p.lh=p.lh:Lerp(V(-.79,.32,.1),charge):Lerp(V(-.4,.27,.25),strike)
		p.head+=.28*(charge-strike)+.24*(strike-settle)
		eye=eye:Lerp(V(1.63,1.15,4.04),charge):Lerp(V(.34,.32,4.26),strike):Lerp(V(-.62,.83,2.67),settle)
		focus+=V(0,.52*(charge-strike)-.33*(strike-settle),0)
		fov=45+11*land+14*peak
	elseif id==6 then
		local toss=ease(1.05,1.66,t)
		local arc=ease(1.56,5.37,t)
		local catch=ease(5.36,5.64,t)-ease(5.64,6.53,t)
		local pulse=sin(pi*arc)
		p.rh=V(.37,.08+.35*toss-.2*catch,-.36)
		p.lh=V(-.34,.04+.32*pulse,-.14)
		p.head=.55*pulse-.2*(1-toss)
		p.look=-.47-.43*sin(arc*pi*4)
		eye=V(-1.37+2.55*k,1.65-.85*pulse,2.38+2.1*pulse)
		focus=V(-.17,1.39+.32*pulse,0)
		local palm=V(-p.rh.X,1+p.rh.Y+.16,-p.rh.Z)
		local angle=4*pi*arc
		local pos=palm+V(sin(angle)*1.24,1.18,cos(angle)*1.04)*pulse
		local release=ease(5.9,7.74,t)
		local collect=ease(8.09,9.51,t)
		local float=release-collect
		p.lift=.48*float
		p.rh=p.rh:Lerp(V(.68,.53,-.17),release):Lerp(V(.13,.25,-.34),collect)
		p.lh=p.lh:Lerp(V(-.68,.53,-.17),release):Lerp(V(-.13,.25,-.34),collect)
		p.look*=1-release
		p.head+=.53*float-.27*collect
		pos=pos:Lerp(V(0,2.79,-.22),release):Lerp(V(0,1.31,.34),collect)
		eye=eye:Lerp(V(-.45,1.22,4.26),release):Lerp(V(.09,1.47,1.98),collect)
		focus+=V(.17*release,.27*float,0)
		fov+=7*float-6*collect
		Skulls.pulse(scene.held,scene.stage+pos,t,release)
		scene.skull.scale=Vector3.one*(.58+.39*pulse+.73*float)
		angle+=pi*2*(release+collect)
		scene.skull:render(CF(scene.stage+pos)*A(0,pi+2*angle,0),scene.held.holder)
		if cue(1.56) then
			fx:trail(function(u)
				local a=4*pi*u
				return V(-.37,1.59,.36)+V(sin(a)*1.24,1.18,cos(a)*1.04)*sin(u*pi)
			end,.052,red,gold,3.81,.32)
		end
		if cue(5.37) then fx:burst("star",pos,22,.135,.68,2,gold,red) end
	else
		local slide=ease(.18,2.86,t)
		local low=1-ease(4.7,6.57,t)
		local track=ease(1,4.2,t)
		p.offset=V(2.15*(1-slide),0,-1.2*(1-slide))
		p.hip=.03-.55*low
		p.lean=-.24*low
		p.twist=.55-.94*track
		p.lf=V(-.25,-.95,-.12-.72*low)
		p.rf=V(.23,-.95,.06+.31*low)
		p.rk=V(.39,-.44-.42*low,-.1)
		local kick=0
		for _,at in {2.56,2.94,3.32} do
			kick+=ease(at,at+.076,t)-ease(at+.076,at+.31,t)
			if cue(at) then shoot=true end
		end
		p.twist+=.39*build-.25*settle
		p.head+=.18*build-.22*settle
		p.lean-=.14*finish
		grip(state,p,V(.18,.19+.12*low+.16*finish,-.25),-.47+.37*low+.14*kick+1.12*build-.65*settle,.91*(1-low),-.12)
		if cue(.22) then fx:burst("mist",V(2,.12,-1),17,1.16,2.25,1.2,gold,ice) end
		eye=V(-1.55+2.63*k,.32+.97*(1-low),3.22)
		focus=p.offset+V(0,1.18-.42*low+.15*finish,0)
		eye=eye:Lerp(V(0,.65,4.17),build):Lerp(V(-.53,1.13,2.56),settle)
		fov+=7*finish+4*peak
	end
	scene:pose(dt,p)
	Finish.step(scene,cue)
	if shoot then
		local gun=state.gun
		local muzzle=gun.node:world(scene.root_cf)*gun.muzzle-scene.stage
		fx:burst("fire",muzzle,3,.34,.15,.25,gold,red)
		fx:burst("spark",muzzle,12,.06,.33,1.8,gold,red)
		fx:light(muzzle,gold,3,2,.19)
		scene.white=.095
	end
	return CFrame.lookAt(scene.stage+eye,scene.stage+focus),fov
end
return Shots
