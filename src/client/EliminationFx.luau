local Finishers=require(script.Parent.Finishers)
local Audio=require(script.Parent.Audio)
local Sounds=require(script.Parent.Sounds)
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
	Finishers.world(pos,kind)
	if localKill then for _,sound in layers[kind] do sound:play() end end
end
