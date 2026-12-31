-- Shared by Armory, the range, profile migration and authoritative match rules.
local G = {}
G.kick={contact=.24,cooldown=.65,reach=2.7,enemyDot=.57,crateDot=.40,damage=25}
G.grapple = {cooldown=30, speed=74, range=25, pullSpeed=25, carrySpeed=19}
G.order = {"grapple","flash","stim","blink","dart","adrenaline","impulse"}
G.extra = {
	adrenaline={title="Adrenaline",tag="RUSH",cooldown=65,color=Color3.fromRGB(255,108,105),
		about="Delay 60% of non-lethal damage for 3s. A kill clears the debt and ends the effect.",
		how="Activate before a push. Cooldown persists through death."},
}

local mobility, protection, weapons, streak = Color3.fromRGB(104,205,255), Color3.fromRGB(96,225,182), Color3.fromRGB(255,186,93), Color3.fromRGB(255,121,112)
G.perkOrder = {"ninja","runner","steady","handling","quickdraw","lining","visor","commando","perfect","danger","chain","stopping"}
G.perks = {
	steady={unlockLevel=4,title="Steady Aim",tag="ACCURACY",color=weapons,stat="−25%",detail="Hip spread",
		about="Tighten your hip-fire spread, including shotgun pellets.",
		how="Works while moving. Aiming down sights keeps its normal accuracy."},
	commando={unlockLevel=12,title="Commando",tag="MELEE",color=mobility,stat="+30%",detail="Melee reach",
		about="Connect kicks and katana strikes from farther away.",
		how="Also extends your reach against crates. Walls still block hits."},
	danger={unlockLevel=17,title="Danger Close",tag="EXPLOSIVES",color=streak,stat="+15%",detail="Explosive damage",
		about="Boost damage from rockets and launcher grenades.",
		how="Your own splash damage stays the same. Impulse grenades remain nonlethal."},
	stopping={unlockLevel=25,title="Stopping Power",tag="FIREPOWER",color=streak,stat="+8%",detail="Bullet damage",
		about="Deal more damage with bullets and shotgun pellets.",
		how="Does not affect beams, fire, melee or projectile weapons."},
	ninja={unlockLevel=1,title="Ninja Steps",tag="STEALTH",color=mobility,stat="−12 dB",detail="Footsteps",
		about="Move quietly at any pace. Other players hear your footsteps at reduced volume.",
		how="Gunshots and gadget sounds stay at full volume."},
	runner={unlockLevel=3,title="Breakaway",tag="MOBILITY",color=mobility,stat="+6%",detail="Sprint speed",
		about="Sprint faster from the first step. Reach a flank before the fight moves on.",
		how="Walking and crouching stay at normal speed."},
	quickdraw={unlockLevel=7,title="Snap Sight",tag="HANDLING",color=weapons,stat="−20%",detail="Time to aim",
		about="Raise your sights faster with every weapon, even during a slide.",
		how="Keeps your sensitivity and aim release unchanged."},
	handling={unlockLevel=5,title="Fast Hands",tag="HANDLING",color=weapons,stat="+6%",detail="Reload speed",
		about="Reload every weapon faster, including shotguns loaded one shell at a time.",
		how="Stacks with reload upgrades earned in a match."},
	lining={unlockLevel=9,title="Blast Liner",tag="DEFENSE",color=protection,stat="−25%",detail="Blast damage",
		about="Take less damage from rockets and grenades, including your own.",
		how="Protection applies before shields absorb damage."},
	visor={unlockLevel=11,title="Polar Shield",tag="DEFENSE",color=protection,stat="−50%",detail="Flash duration",
		about="Recover twice as fast after a flashbang, even if you threw it yourself.",
		how="Turn away from the blast to reduce exposure further."},
	chain={unlockLevel=20,title="Kill Chain",tag="STREAK",color=streak,stat="+12%",detail="Move speed for 3s",
		about="Kills refill your current magazine and briefly boost movement speed.",
		how="Heavy weapons draw rounds from their limited reserve."},
	perfect={unlockLevel=15,title="Perfect Reload",tag="TIMING",color=streak,stat="+15%",detail="Fire rate for 5s",cooldown=25,
		about="Press reload again in the marked window to finish early and boost fire rate.",
		how="25s cooldown. Larger magazines have tighter timing. Limited ammo weapons excluded."},
}

-- Client hit feedback and server damage use the same modifiers.
function G.damage(id,gun)
	if id=="danger" and gun.radius then return 1.15 end
	if id=="stopping" and (not gun.fire or gun.fire=="bullet" or gun.fire=="pellets") then return 1.08 end
	return 1
end

function G.meleeReach(id,base)
	return if id=="commando" then base*1.3 else base
end

function G.hipSpread(id)
	return if id=="steady" then .75 else 1
end

-- Keep the existing talent field on disk and on the wire. An explicit perk wins
-- if a legacy loadout contained both a passive gadget and a talent.
function G.required(id)
	return if G.perks[id] then G.perks[id].unlockLevel else 0
end

function G.normalize(gadget, talent, level)
	local perk = if type(talent)=="string" and G.perks[talent] then talent else "none"
	if perk=="none" and (gadget=="chain" or gadget=="perfect") then perk=gadget end
	if level and level<G.required(perk) then perk="none" end
	return if table.find(G.order,gadget) then gadget else "grapple", perk
end

function G.perk(config)
	return config.rangeTalent or config.values.talent or "none"
end

function G.window(cap)
	return math.clamp(.145-cap*.002,.045,.135)
end
return G
