-- Stable ids are saved with the player's wardrobe options.
local scenes={
	[2]={"PETAL ASCENSION","Rise through a spiral of petals."},
	[3]={"AURA FARM","Take the throne. Let the skulls do the talking."},
}
local function valid(id)
	return if type(id)=="number" and scenes[id] then id else 2
end
return {list=scenes,order={2,3},valid=valid}
