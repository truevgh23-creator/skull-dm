-- Stable ids are saved with the player's wardrobe options.
local scenes={
	{"BLOOM RUPTURE","Crush a skull and split the ground."},
	{"PETAL ASCENSION","Rise through a spiral of petals."},
	{"AURA FARM","Take the throne. Let the skulls do the talking."},
	{"DEAD CENTER","Turn on the lens and take the shot."},
	{"FAULT LINE","Drop from above and crack the ground."},
	{"ORBIT","Send a skull spinning and catch it in one hand."},
	{"LAST TRAIN","Slide under fire and return a final burst."},
}
local function valid(id)
	return if type(id)=="number" and scenes[id] then id else 1
end
return {list=scenes,valid=valid}
