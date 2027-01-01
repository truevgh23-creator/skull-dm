local load=require("./test-runtime")
local r=require("@lune/roblox")
local V,CF=r.Vector3,r.CFrame
local fx=load("Fx")
local function noop() end
local function one() return 1 end
fx.flash,fx.tracer,fx.smoke=noop,noop,noop
math.randomseed(91)
local target={id=2,hp=200}
local ranges={4,8,12}
local shots=0
local rules=load("Rules")
assert(rules.hitWeight({fire="pellets"},0,0,1)==.9)
assert(rules.hitWeight({fire="bullet"},0,0,1)==rules.ZONE.limb)
-- Repeat against a stationary torso with a fixed view and no recoil.
local function check(id,muzzle)
	local spec=load("Mods").spec(id,{muzzle=muzzle})
	local w=setmetatable({
		player={body={real=V.zero,pos=V.zero},world=load("World").new(),perks={more=one,less=one},shotgun_recoil=noop},
		boom_audio={play=noop},boom_sounds={1},item={kind=id,parts={muzzle=V.zero}},
		specs={[id]=spec},ads_k=0,recoil=noop,camera_cframe=function() return CF.identity end,
		muzzle=function()return V.zero end,plated=noop,hit=function(self,_,damage)self.damage=damage end,
		shot_origin=function()return V.zero end,bots={}
	},load("Weapon"))
	for _,d in ranges do
		function w.bots:ray(from,to)
			local p=from+(to-from)*((-d-from.Z)/(to.Z-from.Z))
			if math.abs(p.X)<.28 and math.abs(p.Y)<.8 then
				return {bot=target,position=p,distance=p.Magnitude,zone="body"}
			end
		end
		for _,ads in {0,1} do
			w.ads_k=ads
			local lo,hi=999,0
			local prior
			w.on_shot=function(_,points)
				assert(#points==spec.pellets)
				for i,p in points do
					if prior then assert((p-prior[i]).Magnitude<.0001,id) end
				end
				prior=points
			end
			for i=1,80 do
				w.damage=0
				w:shoot_pellets()
				lo,hi=math.min(lo,w.damage),math.max(hi,w.damage)
				shots+=1
			end
			assert(prior and lo==hi and lo>0 and lo<=spec.damage*spec.pellets,id)
			if d==4 and ads==1 and muzzle=="" then assert(lo==spec.damage*spec.pellets,id) end
		end
	end
end
for _,id in {"shotgun","duals","doublebarrel","autoshotgun"} do
	for _,muzzle in {"","choke","ported"} do check(id,muzzle) end
end

for _,mode in {"roll","flip","land"} do
	local rig=load("Stickman").new()
	local v=V.new(0,0,-9)
	for i=1,60 do rig:animate(1/60,v,0) end
	rig:acrobat(if mode=="roll" then mode else "flip")
	local last,vel=rig.root.cf*rig.upper.cf,V.zero
	local peak,jerk,spin,angular=0,0,0,0
	for i=1,60 do
		if mode=="land" and i==20 then rig:acrobat("roll") end
		local before=rig.root.cf
		rig:animate(1/60,v,0,0,if mode=="flip" or rig.trick=="flip" then 1 else 0)
		local _,a=before:ToObjectSpace(rig.root.cf):ToAxisAngle()
		local now=rig.root.cf*rig.upper.cf
		local dv=(now.Position-last.Position)*60
		if i>=20 then
			jerk=math.max(jerk,(dv-vel).Magnitude)
			peak=math.max(peak,dv.Magnitude)
			angular=math.max(angular,math.abs(a*60-spin))
		end
		spin=a*60
		last,vel=now,dv
	end
	print(mode,peak,jerk,angular)
	assert(not rig.trick and not rig.riseTime and rig.root.cf==CF.identity,mode)
	assert(angular<4,mode)
	if mode=="roll" then assert(peak<6 and jerk<3.5)
	elseif mode=="land" then assert(peak<8 and jerk<4.2) end
end
print(shots,"shots and recovery checks passed")
