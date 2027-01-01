-- Modular receivers. Coordinates are local to the gun, muzzle along -Z.
local Node = require(script.Parent.Node)
local Mathx = require(script.Parent.Mathx)
local V, box, rotX, rotZ = Vector3.new, Node.box, Mathx.rotX, Mathx.rotZ
local zero = Vector3.zero
local green = Color3.fromRGB(102,120,67)
local tan = Color3.fromRGB(182,151,108)
local blue = Color3.fromRGB(66,78,90)

return function(Guns, kit, done, group, grip)
	local panel, pin, art = kit.panel, kit.pin, kit.finishArt
	local black, dark, steel = art.rubber, art.carbon, art.iron
	local function ring(node, at, radius, length, color)
		for j = 0, 11 do
			local p = box(node,V(radius*.59,radius*.19,length),at,color,"mod")
			p.cf *= rotZ(j*math.pi/6)*CFrame.new(0,radius,0)
		end
	end

	local function scope(node)
		local axis = V(0,.207,.075)
		for _, z in {-.082,.05} do
			panel(node,.057,.086,.036,.129,z,black)
			ring(node,V(0,axis.Y,z),.055,.035,steel)
		end
		ring(node,V(0,axis.Y,-.016),.046,.28,black)
		ring(node,V(0,axis.Y,-.194),.068,.119,black)
		ring(node,V(0,axis.Y,-.235),.072,.009,art.bronze)
		ring(node,V(0,axis.Y,.123),.061,.094,dark)
		ring(node,V(0,axis.Y,.164),.065,.024,black)
		panel(node,.044,.036,.043,.271,-.012,dark)
		panel(node,.048,.009,.045,.289,-.012,steel)
		box(node,V(.035,.035,.038),V(.059,.207,-.012),black)
		return axis
	end

	-- front of handguard, muzzle, stock length, receiver, magazine center and height
	local frames = {
		awp = {-.56,-1.06,.53,green,-.082,.16},
		fal = {-.53,-.89,.51,steel,-.091,.204},
		badger = {-.406,-.615,.41,tan,-.085,.163},
		val = {-.335,-.721,.46,dark,-.078,.207},
		mp7 = {-.235,-.307,.335,blue,.128,.213},
		mp5 = {-.363,-.459,.43,dark,-.064,.209},
	}
	for id, data in frames do
		local front, tip, rear, color, feed, height = table.unpack(data)
		local compact, bolt = id=="mp7", id=="awp"
		local center = (front-.15)/2
		local muzzle = V(0,.033,tip)
		kit.ANCHORS[id] = {
			top=V(0,.112,0), tip=muzzle, laser=V(if bolt then -.074 else -.069,.015,center),
			grip=V(0,-.055,center), stock={.184,rear+.0155,.018,-.072,.093,.162},
		}
		Guns.REST[id] = if compact then V(.216,.34,-.296) else Guns.REST.rifle
		Guns.AIMED[id] = if compact then Guns.AIMED.smg else Guns.AIMED.rifle
		Guns.SIGHTS[id] = {iron=V(0,.145,.12), optic=V(0,.169,0), near=.28, far=.32}
		Guns.BODY_KICK[id] = if bolt then 3 elseif compact then .56 elseif id=="badger" then 1.7 else 1
		local anim = if id=="mp5" or compact then "smg" else "rifle"
		kit.FLOURISH[id] = kit.FLOURISH[anim]
		Guns.TOSS[id], Guns.DROP_AT[id] = Guns.TOSS[anim], Guns.DROP_AT[anim]
		Guns[id] = function(parent, skin)
			local n = Node.new(parent)
			local stock = {}
			kit.receiver(n,.095,.134,.374,.013,.007,color)
			grip(n,V(0,-.103,.133),black,if compact then -.09 else -.28)
			panel(n,.085,.019,.31,.095,.008,black)
			pin(n,.102,-.017,.09)
			pin(n,.102,-.017,-.127)
			local rail = if compact then 7 else 10
			for i=1,rail do panel(n,.066,.01,.014,.107,.136-.026*i,steel) end
			local barrel = panel(n,.046,.046,front-tip,.033,(front+tip)/2,black)
			local nose = {panel(n,.059,.059,.034,.033,tip+.017,steel)}
			panel(n,.099,.108,-front-.15,.012,center,if bolt then green elseif id=="fal" then art.walnut else dark)
			panel(n,.073,.02,-front-.15,-.045,center,black)
			if not bolt then
				for _,side in {-1,1} do
					box(n,V(.012,.036,.024),V(.021*side,.122,.133),black)
				end
				panel(n,.014,.078,.017,.097,front+.029,black)
			end
			local fixed = id=="fal" or bolt or id=="mp5"
			local span = rear-.18
			if fixed then
				local butt = panel(n,.085,.125,span,-.017,.18+span/2,if id=="fal" then art.walnut else color,-.095,"wood")
				table.insert(stock,butt)
				panel(butt,.089,.036,span*.7,.053,.01,if bolt then black else dark)
				if bolt then
					panel(butt,.059,.027,span*.73,-.074,-.068,green,.14)
					panel(butt,.097,.012,.157,.073,.034,steel)
				end
			else
				for _,y in {.023,-.067} do
					local railPart = panel(n,.033,.019,span+.022,y,.17+span/2,steel)
					table.insert(stock,railPart)
				end
				if id=="val" then
					table.insert(stock,panel(n,.022,.021,span*.75,-.023,.32,dark,.415))
				elseif id=="badger" then
					table.insert(stock,panel(n,.079,.065,.117,.008,rear-.056,tan))
				end
			end
			table.insert(stock,panel(n,.093,.162,.031,-.027,rear,black))
			local axis, fore
			if bolt then
				axis = scope(n)
				panel(n,.113,.074,.418,-.018,-.217,green)
				panel(n,.106,.019,.331,.056,-.348,art.sage)
				for j=0,3 do pin(n,.118,-.016,-.43+j*.085,black) end
				-- скобы «дырки под палец» уходят вместе с прикладом
				table.insert(stock,panel(n,.062,.032,.136,-.126,.21,green,-.05))
				table.insert(stock,panel(n,.079,.114,.05,-.072,.272,green,.2))
				panel(n,.102,.016,.187,.043,.05,black)
				panel(n,.099,.027,.154,-.061,-.318,black)
				for _, side in {-1,1} do
					local leg = box(n,V(.018,.021,.235),V(.046*side,-.053,-.437),black)
					leg.cf *= rotX(.12)
					panel(leg,.028,.03,.044,0,.105,steel)
				end
				panel(n,.071,.071,.09,.033,tip+.045,black)
				kit.vents(n,.074,.033,tip+.022,.024,.038,3)
			elseif id=="val" or id=="badger" then
				local width = if id=="val" then .079 else .07
				panel(n,width,width,front-tip+.015,.033,(tip+front)/2,dark)
				for _, z in {front,tip+.03} do panel(n,width+.009,width+.009,.024,.033,z,black) end
				if id=="val" then
					panel(n,.058,.068,.046,.083,tip+.094,black)
					panel(n,.017,.028,.02,.128,tip+.094,steel)
					kit.vents(n,.102,.017,front+.037,.026,.057,5)
				else
					panel(n,.086,.035,.272,.076,-.266,tan)
					kit.vents(n,.104,.021,front+.025,.039,.037,6)
					panel(n,.102,.013,.194,-.022,center,tan)
				end
			elseif compact then
				fore = panel(n,.042,.127,.057,-.1,center,black)
				for i=0,3 do panel(fore,.046,.008,.06,.021-i*.021,0,steel) end
				kit.vents(n,.102,.035,-.201,.029,.041,4)
				panel(n,.102,.018,.193,-.014,-.102,steel)
			elseif id=="mp5" then
				panel(n,.034,.037,.265,.075,-.228,steel)
				ring(n,V(0,.118,front+.013),.027,.023,black)
				panel(n,.107,.055,.188,-.017,center,black,.13)
				for i=0,4 do panel(n,.11,.056,.008,-.012,front+.04+i*.028,dark,.13) end
			else
				panel(n,.028,.027,.26,.067,front-.073,steel)
				panel(n,.066,.109,.04,.05,front-.01,black)
				kit.vents(n,.104,.037,front+.053,.047,.024,5)
			end
			local size = V(.059,height,if compact or id=="mp5" then .062 else .099)
			local mag = group(n,V(0,-height/2-.039,feed))
			local curve = if id=="val" then .36 elseif id=="mp5" then .2 else 0
			panel(mag,size.X-.002,height*.57,size.Z-.002,height*.23,0,black)
			local lower = panel(mag,size.X,height*.54,size.Z,-height*.23,-curve*.046,dark,curve)
			panel(lower,size.X+.009,.019,size.Z+.01,-height*.265,0,black)
			for i=-1,1 do panel(lower,size.X+.003,height*.37,.007,0,i*size.Z*.24,steel) end
			local handle = group(n,V(if bolt then .073 else -.061,.049,if id=="mp5" then -.229 else .053))
			panel(handle,.061,.018,.021,0,0,steel)
			if bolt then box(handle,V(.038,.038,.038),V(.035,-.008,0),black) end
			return done({
				mag=mag, floorplate=lower.cf*CFrame.new(0,-height*.265,0), mag_size_block=size, handle=handle, fore=fore, barrel=barrel, nose=nose, stock=stock,
				ext={at=V(0,-height*.62,-curve*.073),size=V(size.X,.081,size.Z)},
				port=V(.055,.058,.037), muzzle=muzzle, scopeAxis=axis,
				left_rest=V(0,if compact then -.114 else -.096,center),
			},n,skin,{left=if compact then {"grip",.021,-.024} else {"under",.05,.045},right={"trigger",.025,-.048}})
		end
	end
end
