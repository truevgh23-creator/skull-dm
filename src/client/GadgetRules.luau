local G={}
G.extra={
 chain={title="Kill Chain",tag="LINK",passive=true,cooldown=0,color=Color3.fromRGB(255,185,76),about="Kills refill your active magazine and grant 12% movement speed for 3s.",how="Passive  /  Limited heavy ammunition stays limited."},
 adrenaline={title="Adrenaline",tag="RUSH",cooldown=65,color=Color3.fromRGB(255,108,105),about="Delay 60% of non-lethal damage for 3s. A kill clears the debt and ends the effect.",how="Activate before a push. Cooldown persists through death."},
 vamp={title="Vampiric Mag",tag="DRAIN",passive=true,cooldown=0,color=Color3.fromRGB(241,86,147),about="The last quarter of each magazine heals you for 20% of bullet damage dealt.",how="Passive  /  Bullets and pellets only."},
 perfect={title="Perfect Reload",tag="SYNC",cooldown=25,color=Color3.fromRGB(101,221,167),about="Finish a reload early to gain 20% lifesteal and 15% fire rate for 5s.",how="Press reload again in the marked window. Larger magazines have tighter timing."},
 glitch={title="Glitch",tag="SHIFT",cooldown=40,color=Color3.fromRGB(113,200,255),about="Dash 1.5 m forward and dodge 40% of incoming bullet hits for 2s.",how="Activate to dash along your view direction."},
}
function G.window(cap)
 return math.clamp(.145-cap*.002,.045,.135)
end
return G
