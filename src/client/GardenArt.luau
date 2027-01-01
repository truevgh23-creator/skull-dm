-- Art for the terraced sanctuary. All positions are in metres. The shapes
-- are available even if Studio has zero budget for runtime mesh editing.
local G={}
local V,C,A=Vector3.new,CFrame.new,CFrame.Angles
local rgb,mat=Color3.fromRGB,Enum.Material
local up=Vector3.yAxis
local pi=math.pi
local bark,wood,twig=rgb(68,39,49),rgb(96,56,55),rgb(110,65,56)
local cherry={rgb(153,54,93),rgb(208,79,123),rgb(242,125,158),rgb(255,172,192),rgb(255,213,216)}
local blush={rgb(159,72,109),rgb(219,120,150),rgb(250,163,180),rgb(255,200,208),rgb(255,228,217)}
local autumn={rgb(131,44,40),rgb(188,58,27),rgb(232,87,28),rgb(255,145,39),rgb(255,194,71)}
local moss={rgb(22,79,70),rgb(35,119,78),rgb(73,154,77),rgb(136,189,76),rgb(188,213,94)}
local iris={rgb(109,86,174),rgb(162,139,225),rgb(215,195,255)}
local poppy={rgb(203,48,76),rgb(255,100,103),rgb(255,175,145)}
local gold=rgb(255,192,50)
local function oval(part,cf,size,color,name,shadow)
	local p=part(cf,size,color,mat.SmoothPlastic,name,shadow)
	-- Sphere mesh follows each axis of its parent, unlike PartType.Ball.
	local mesh=Instance.new("SpecialMesh")
	mesh.MeshType=Enum.MeshType.Sphere
	mesh.Scale=V(1,1,1)
	mesh.Parent=p
	return p
end
local function limb(part,a,b,width,color,name)
	local x=(b-a).Unit
	local z=x:Cross(if math.abs(x.Y)>.95 then Vector3.zAxis else up).Unit
	local frame=CFrame.fromMatrix((a+b)*.5,x,z:Cross(x),z)
	local p=part(frame,V((b-a).Magnitude+width*.43,width,width),color,mat.Wood,name,width>.35)
	p.Shape=Enum.PartType.Cylinder
end

-- Off-centre shelves. Each node describes a branch junction, two bends,
-- a canopy centre and the spread of the crown at that point.
local nodes={
	{3,V(-1.25,2.38,.35),V(-2.28,2.54,.56),V(-2.79,3.15,.84),1.35},
	{4,V(.91,2.91,.54),V(1.95,3.09,.86),V(2.46,3.81,1.14),1.57},
	{3,V(-.16,2.68,-.68),V(-1.38,3.05,-1.23),V(-1.83,3.71,-1.69),1.65},
	{4,V(.33,3.12,-.66),V(1.59,3.76,-1.17),V(1.91,4.36,-1.43),1.46},
	{4,V(-.51,3.52,.83),V(-1.14,3.98,1.36),V(-1.27,4.54,1.69),1.64},
	{4,V(-.28,3.63,-.12),V(.23,4.17,.23),V(.52,5.09,.22),1.94},
	{3,V(.32,2.62,1.1),V(.48,2.88,2.13),V(.24,3.35,2.68),.85},
}
-- Crown width, crown height, drift, colours, number of primary boughs.
local profiles={
	Court={1,1,0,cherry,7}, Wide={1.13,.91,-.21,blush,6},
	Leaning={.91,1.04,-.55,cherry,6}, Young={.68,.98,.18,blush,5},
	Maple={.89,1.08,.24,autumn,6},
}
local function flowerHead(part,head,k,p,heart,name)
	for i=0,4 do
		local axis=head*A(0,i*2*pi/5,0)*A(0,0,.32)
		oval(part,axis*C(.092*k,0,0),V(.253,.088,.166)*k,p[if i<2 then 3 else 2],name)
	end
	oval(part,head*C(0,.051*k,0),V(.146,.137,.146)*k,heart,"Pollen")
end
local function fan(part,cf,r,p,detail)
	local function pad(x,y,z,w,h,d,tilt,tone,shadow)
		oval(part,cf*C(x*r,y*r,z*r)*A(.09,tilt*.61,tilt),V(w,h,d)*r,p[tone],"BlossomBank",shadow)
	end
	pad(0,.01,0,1.93,.67,1.51,-.06,2,true)
	pad(-.43,.21,-.12,1.54,.77,1.39,.14,3)
	pad(.49,.25,.13,1.42,.65,1.29,-.19,3)
	pad(-.04,.45,-.09,1.29,.61,1.16,.11,4)
	pad(-.17,.03,.62,1.02,.54,.73,.11,3)
	pad(.73,-.12,-.36,1.0,.48,.86,-.22,2)
	pad(-.88,-.08,.24,.89,.54,.88,.26,2)
	pad(.29,.12,-.7,.98,.56,.63,.1,3)
	if not detail then return end
	pad(-.93,.11,.4,.58,.34,.51,.28,4)
	pad(.86,.06,.36,.78,.39,.61,-.37,4)
	pad(-.46,.56,.08,.72,.36,.72,.23,5)
	pad(.61,.34,-.22,.75,.45,.82,-.08,4)
	pad(-.55,-.11,-.67,.75,.4,.65,-.27,2)
	pad(-1.13,-.23,.29,.49,.35,.47,.3,3)
	pad(.02,-.18,.79,.58,.28,.44,.4,3)
end

function G.tree(part,root,key,k)
	local pr=profiles[key]
	local hero=key=="Court"
	local function at(v)
		return root*(v*k)
	end
	local function bend(v)
		return at(V(v.X*pr[1]+(v.Y-2)*pr[3],2+(v.Y-2)*pr[2],v.Z*pr[1]))
	end
	local spine={at(V(0,-.07,0)),at(V(-.31,.78,.08)),at(V(-.46,1.4,.09)),at(V(.23,2.77,.16))}
	for i,r in {.77,.60,.46} do
		limb(part,spine[i],spine[i+1],r*k,if i==1 then bark else wood,"Trunk")
		oval(part,C(spine[i+1]),V(r,r,r)*k*1.08,if i==1 then bark else wood,"Knot")
	end
	for i=1,4 do
		local a=i*2.4
		local toe=at(V(math.cos(a)*.89,-.04,math.sin(a)*.89))
		limb(part,spine[1]:Lerp(spine[2],.54),toe,.29*k,bark,"Root")
	end
	for j=1,pr[5] do
		local n=nodes[j]
		local a,b,c,d=spine[n[1]],bend(n[2]),bend(n[3]),bend(n[4])
		limb(part,a,b,.275*k,wood,"Bough")
		limb(part,b,c,.196*k,wood,"Branch")
		limb(part,c,d,.115*k,twig,"Twig")
		local facing=math.atan2(d.X-root.X,d.Z-root.Z)
		local bank=C(d)*A(0,facing+j*.54,0)
		local r=n[5]*k*pr[1]
		local fork=bank*V(-.71*r,-.06*r,.14*r)
		limb(part,c,fork,.093*k,twig,"Fork")
		fan(part,bank,r,pr[4],hero or j%2==1)
		-- Small open flowers grow out from the underside seen by passing players.
		if key~="Maple" and (hero or j==1 or j==3) then
			local palette={pr[4][3],pr[4][4],pr[4][5]}
			flowerHead(part,bank*C(-.83*r,-.245*r,.562*r)*A(2.35,.04,.085),r*.52,palette,gold,"Sakura")
			if hero and j%2==1 then
				flowerHead(part,bank*C(-1.125*r,-.329*r,.47*r)*A(2.19,.25,.09),r*.37,palette,gold,"Sakura")
			end
		end
	end
end

-- Planting mixes use basal rosettes with broad arching blades.
local function rosette(part,cf,k)
	for j,s in {1,.86,.92,.79,.62,.58} do
		local tilt=({.37,.54,.42,.71,.88,1.12})[j]
		local angle=cf*A(0,2.4*j,0)*A(0,0,tilt)
		oval(part,angle*C(.37*s*k,0,0),V(1.09*s,.115,.39)*k,moss[math.ceil(j/2)+1],"Hosta")
	end
end
local function flower(part,cf,k,p)
	local center=cf*V(0,.39*k,0)
	limb(part,cf.Position,center,.034*k,moss[2],"Stem")
	local head=C(center)*cf.Rotation*A(.32,0,-.17)
	flowerHead(part,head,k,p,gold,"Petal")
end
function G.bed(part,cf,d,paving,h,key)
	local function disk(y,thickness,width,tone,material,name)
		local p=part(cf*C(0,y-thickness/2,0)*A(0,0,pi/2),V(thickness,width,width),tone,material,name)
		p.Shape=Enum.PartType.Cylinder
	end
	local slate=rgb(53,78,98)
	local inlay=rgb(231,161,57)
	local border=rgb(243,225,182)
	disk(.013,.05,paving,slate,mat.Slate,"Basin")
	disk(.024,.037,paving-.22,inlay,mat.Metal,"Inlay")
	if h==0 then
		disk(.036,.033,d,border,mat.Limestone,"Kerb")
	else
		disk(.038,.041,paving-.37,border,mat.Limestone,"Sand")
		disk(.054,.06,paving-.94,moss[3],mat.Grass,"TeaGarden")
		disk(.19,.178,d-.12,slate,mat.Slate,"Foot")
		disk(h-.155,h-.33,d-.2,rgb(185,163,137),mat.Limestone,"Planter")
		disk(h-.113,.064,d-.08,slate,mat.Slate,"Lip")
		disk(h-.096,.028,d-.056,inlay,mat.Metal,"Edge")
		disk(h,.11,d,border,mat.Limestone,"Kerb")
	end
	disk(h+.044,.071,d-.53,moss[1],mat.Grass,"Soil")
	-- Offset drifts follow the circumference, leaving the roots exposed.
	local flowers=if key=="Wide" or key=="Young" then iris else poppy
	local count=if d>7 then 6 elseif d>5 then 4 else 3
	local scale=math.min(1.34,d*.199)
	for j=1,count do
		local angle=j*2*pi/count+.33
		if key=="Court" and j==4 then continue end
		local at=cf*A(0,angle,0)*C(0,h+.045,d*.33)
		oval(part,at*C(0,.026,0),V(1.57,.225,1.04)*scale,moss[2],"Groundcover")
		rosette(part,at*C(0,.09,0)*A(0,j*1.73,0),scale)
		if j%2==1 then flower(part,at*C(.21,0,.03)*A(0,.4,-.17),scale*1.36,flowers) end
	end
end
-- Each distant silhouette reads as a group. Leave breaks in the skyline
-- and reserve bright pink for the inside of the garden.
local pine={rgb(28,78,87),rgb(39,102,97),rgb(64,134,103),rgb(99,160,103)}
local ochre={rgb(152,58,50),rgb(196,77,39),rgb(221,115,48),rgb(244,161,63)}
function G.shore(part,base,k,style)
	local function point(x,y,z) return base*V(x*k,y*k,z*k) end
	local function pad(x,y,z,w,h,d,r,p)
		oval(part,C(point(x,y,z))*base.Rotation*A(.04,.24,r),V(w,h,d)*k,p,"Canopy")
	end
	if style%3==0 then
		local joint=point(-.95,3.54,0)
		limb(part,point(0,-.17,0),joint,.72*k,bark,"Pine")
		limb(part,joint,point(.65,8.35,0),.48*k,wood,"Pine")
		limb(part,joint,point(-2.51,4.28,.6),.33*k,wood,"Pine")
		pad(-2.48,4.51,.61,6.45,1.65,4.96,-.08,pine[1])
		pad(-2.61,5.08,.67,4.51,1.21,4.13,-.11,pine[2])
		pad(1.42,6.12,0,6.86,1.96,5.58,.1,pine[2])
		pad(1.84,6.91,0,5.17,1.68,4.93,.11,pine[3])
		pad(.08,8.45,0,5.09,2.1,4.45,-.03,pine[3])
		pad(-.34,9.23,0,3.41,1.45,3.15,-.08,pine[4])
	else
		local p=if style%4==1 then ochre elseif style%2==0 then pine else moss
		local joint=point(-.48,2.4,0)
		limb(part,point(0,-.14,0),joint,.87*k,bark,"ShoreTrunk")
		limb(part,joint,point(.8,6.42,.51),.61*k,wood,"ShoreTrunk")
		limb(part,joint,point(-3.52,4.52,.62),.44*k,wood,"ShoreBough")
		limb(part,point(.06,3.98,.2),point(3.21,5.08,-1.45),.39*k,wood,"ShoreBough")
		pad(-3.45,4.65,.62,5.72,1.85,4.4,.11,p[2])
		pad(-3,5.38,.67,4.79,1.81,3.4,.19,p[3])
		pad(3.4,5.45,-1.33,6.5,2.27,5.5,-.13,p[2])
		pad(3.18,6.23,-1.01,5.54,2.17,4.35,-.18,p[3])
		pad(.19,6.88,.5,7.63,2.35,6.7,.1,p[3])
		pad(-.13,7.74,.51,5.62,1.93,4.93,.09,p[4])
	end
end
return G
