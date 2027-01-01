-- A second BLOOM finale. All geometry belongs to the local cinematic folder.
local M=require(script.Parent.Mathx)
local Skulls=require(script.Parent.Skulls)
local V,CF,rgb=Vector3.new,CFrame.new,Color3.fromRGB
local sin,cos,pi=math.sin,math.cos,math.pi
local ease=M.smoothstep
local ivory,pink,rose,gold=rgb(255,232,218),rgb(255,145,176),rgb(217,51,106),rgb(255,198,103)
local Ascension={}
function Ascension.new()
	return {windAt=.68,wave=0}
end

local function crown(fx,center)
	fx:burst("glint",center,1,2.4,.74,0,ivory,gold)
	fx:burst("halo",center,3,7,.94,0,ivory,pink)
	fx:light(center,pink,5.5,2.3,.83)
	-- Paired cubic curves outline the notched petals of a cherry blossom.
	for i=0,4 do
		local a=i*pi*.4
		local radial=V(sin(a),cos(a),0)
		local cross=V(cos(a),-sin(a),0)
		local tip=center+radial*2.08
		for side=-1,1,2 do
			local b=center+radial*.77+cross*(side*.69)
			local c=tip+radial*.65+cross*(side*.94)
			fx:beam(center,b,c,tip,.05,ivory,pink,1.81,.44)
			fx:beam(center,b,c,tip,.77,gold,pink,1.55,.61,true)
			fx:trail(function(k)
				local u=1-k
				return center*(u^3)+b*(3*u*u*k)+c*(3*u*k*k)+tip*(k^3)
			end,.063,ivory,gold,.46,.24)
		end
		fx:burst("petal",tip,8,.35,1.84,2.44,ivory,rose,radial,45,V(.3,-2.14,.46))
		fx:burst("star",tip,4,.26,1.38,1.5,gold,pink)
	end
end

function Ascension.frame(scene,dt)
 local state,t=scene.garden,scene.t
 local offer=ease(.4,2.1,t)
 local release=ease(2.15,3.8,t)
 local rise=ease(2.55,5.75,t)
 local burst=ease(5.55,6.32,t)
 local descent=ease(6.75,8.52,t)
 local settle=ease(8.42,9.37,t)
 local float=rise*(1-descent)
 local spread=release*(1-settle)
 local bow=math.sin(math.pi*ease(8.28,9.1,t))
 local height=float*(4.25+.13*sin(t*3))
 local hands=V(.37,.08,-.28):Lerp(V(.27,.58,-.38),offer)
 hands=hands:Lerp(V(.79,.42,-.07),spread):Lerp(V(.25,.16,-.18),settle)
 local pose={
  lift=height,hip=.035-.21*bow,shift=0,twist=.26*(1-release)-.18*settle,
  look=-.26*offer*(1-release),head=.35*release*(1-burst)-.33*bow,lean=-.11*float+.34*bow,
  rh=hands,lh=V(-.32,.04,-.11):Lerp(V(-.79,.42,-.07),spread),
  lp=V(-.6,-.65,.17),rp=V(.6,-.6,.15),
  lf=V(-.2,-.95+.19*float,-.13),rf=V(.2,-.95+.03*float,.12),pump=1,
 }
 scene:pose(dt,pose)
 local P=scene.stage
 local center=P+V(0,height+1.15,0)
 local skullAt=(scene.hand_at+V(0,.17,0)):Lerp(center+V(0,1.05+.13*sin(3*t),0),release)
 local power=ease(.35,1.1,t)*(1-ease(5.45,5.92,t))
 scene.skull.visible=power>.005
 scene.skull.scale=Vector3.one*math.max(.001,power*(.54+.35*release))
 scene.held.line.Enabled=scene.skull.visible
 Skulls.pulse(scene.held,skullAt,t,power)
 scene.skull:render(CF(skullAt)*CFrame.Angles(0,pi+2*pi*release,0),scene.held.holder)
 if not state.rise and t>=2.2 then state.rise=true scene.sounds.riser:play() end
 if not state.open and t>=5.62 then
  state.open=true scene.white=.19 scene.sounds.boom:play()
 end
	local fx=scene.vfx
	local focusAt=center-P
	if t>=state.windAt and t<8.95 then
		state.wave+=1
		state.windAt=t+(if t>5.6 then .29 else .21)
		local a=state.wave*2.39996
		local r=if t<5.6 then 1.28+rise*.55 else 2.45
		local source=V(r*cos(a),.13,r*sin(a))
		local wind=V(-sin(a),1.24,cos(a))
		if t<5.6 then
			fx:burst("petal",source,6,.22,1.46,3.8,ivory,pink,wind,26,V(.18,-.34,.1))
			fx:burst("spark",skullAt-P,3,.093,.48,.66,gold,rose)
			if state.wave%3==0 then
				local high=2.28+height
				fx:trail(function(k)
					local angle=a+4.23*k
					local radius=r*(1-.59*k)
					return V(cos(angle)*radius,high*k+.11,sin(angle)*radius)
				end,.077,ivory,pink,1.11,.26)
			end
		else
			local top=source+V(0,5.9,0)
			fx:burst("petal",top,9,.27,1.86,2.61,pink,rose,wind-V(0,1.8,0),55,V(.32,-2.47,0))
			fx:burst("star",top,3,.14,1.23,1.9,ivory,gold,-Vector3.yAxis,36)
		end
	end
	if not state.flowered and t>=5.62 then
		state.flowered=true
		crown(fx,focusAt+V(0,.27,-1.47))
		fx:burst("whorl",skullAt-P,2,1.57,.79,0,ivory,gold)
		fx:burst("petal",skullAt-P,26,.305,1.83,4.62,ivory,pink,nil,nil,V(0,-2.46,0))
	end
	if not state.landed and t>=8.47 then
		state.landed=true
		fx:burst("mist",V(0,.07,0),6,1.1,.97,.72,pink,rose,Vector3.yAxis,88)
		for i=1,5 do
			local a=i*2*pi/5
			local dir=V(cos(a),.25,sin(a))
			fx:burst("petal",dir*.39,6,.19,1.31,1.73,ivory,pink,dir,25,V(0,-1.55,0))
		end
	end
 local approach=ease(0,2.4,t)
 local orbit=ease(2,5.65,t)
 local wide=ease(5.48,6.84,t)
 local close=ease(6.85,9.7,t)
 local angle=-.68+.54*approach+orbit*(pi*2+.14)+.32*close
 local radius=4.5-2.37*approach+2.84*orbit+4.4*wide-6.3*close
 if not scene.bloom then
  -- Keep the camera inside the clear space in front of the stage.
  angle=-.49+.44*approach+.43*sin(orbit*pi)-.19*close
  radius=3.8-1.6*approach+1.2*orbit+1.1*wide-1.6*close
 end
 local eye=center+V(sin(angle)*radius,.62-.55*approach+.72*orbit+2.8*wide-3.98*close,cos(angle)*radius)
 if not scene.bloom then eye=V(eye.X,center.Y+.45+.92*wide-1.23*close,eye.Z) end
 local focus=center+V(-.14*approach*(1-orbit),.36*approach-.21*wide,0)
 return CFrame.lookAt(eye,focus),48-6*approach+13*orbit+6*wide-16*close
end
return Ascension
