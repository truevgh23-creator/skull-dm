local Fx=require(script.Parent.Fx)
local Audio=require(script.Parent.Audio)
local Sounds=require(script.Parent.Sounds)
local C,V=Color3.fromRGB,Vector3.new
local function voice(stream,db,pitch)
	local channel=Audio.player(stream,db,"Hits",3)
	channel.pitch_scale=pitch
	return channel
end
local layers={
	sunfall={voice(Sounds.kickoff(),-7,.68),voice(Sounds.skull_take(),-10,1.42)},
	glacier={voice(Sounds.shield_break(),-9,1.52),voice(Sounds.shield_hit(),-8,.78)},
}
return function(kind,pos,localKill)
	if not layers[kind] then return end
	local ice=kind=="glacier"
	local tint=if ice then C(83,208,255) else C(255,131,38)
	Fx.flash(pos,1.3,tint,.14)
	for i=1,16 do
		local a=i*math.pi/8
		local d=V(math.cos(a),0,math.sin(a))
		local height=if ice then .38+(i%3)*.25 else .15+math.abs(d.X)
		local tip=pos+d*(if ice then .68 else 1.14)+V(0,height,0)
		Fx.streak(if ice then tip-V(0,.63,0) else pos,tip,tint,.026,.18)
		Fx.bit({pos=tip,vel=d*.61+V(0,if ice then 1.4 else 2.4,0),gravity=V(0,if ice then -10 else -2,0),
			size=V(.054,.11,if ice then .18 else .06),life=.42+.025*(i%6),shrink=true,fade=true,
			colors={C(255,249,230),tint,if ice then C(47,93,207) else C(202,48,32)}})
	end
	if localKill then for _,sound in layers[kind] do sound:play() end end
end
