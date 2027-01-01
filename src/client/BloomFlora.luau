-- Local-space botanical meshes. No asset uploads or gameplay collision.
local F={}
local V,C,A=Vector3.new,CFrame.new,CFrame.Angles
local sin,cos,pi=math.sin,math.cos,math.pi
local up=V(0,1,0)
local rgb=Color3.fromRGB
local pink={rgb(188,108,140),rgb(220,137,166),rgb(235,163,182),rgb(245,183,199),rgb(251,208,216),rgb(253,227,229)}
local maple={rgb(161,82,57),rgb(193,93,61),rgb(215,113,61),rgb(228,142,78),rgb(239,170,102),rgb(248,201,136)}
local green={rgb(33,108,91),rgb(45,133,94),rgb(71,158,96),rgb(115,182,89),rgb(152,204,107),rgb(193,223,118)}
local wood={rgb(97,66,72),rgb(124,82,76),rgb(141,95,83),rgb(158,111,91)}
-- Junction indices run along the spine. Each entry describes an individual scaffold limb.
local designs={
	Court={{3,-3.4,3.54,.65},{4,2.4,3.8,-2.36},{5,-1.3,4.14,-2.83},{4,.81,4,3.12},{6,3.54,4.5,.9},{7,-2.45,5.04,1.9},{8,1.54,5.73,-.84},{8,-1.23,6,-.6},{7,.24,5.54,1.68}},
	Wide={{3,-3.5,3.45,-1},{4,2.95,3.66,1.7},{5,-1.5,4,2.25},{6,1.56,4.46,-2.4},{7,-.56,5.07,-.77}},
	Young={{4,1.73,3.4,-1.1},{5,-1.67,3.65,1.25},{6,.63,4.44,1.7},{8,-.81,5.74,-.56}},
	Leaning={{3,-3.58,3.3,.73},{4,-2.48,3.8,-2.19},{5,1.38,3.75,1.6},{7,-2,4.78,1.93},{8,-1.62,5.6,-.45}},
	Maple={{3,-2.63,3.06,1.41},{4,2.68,3.43,-1},{5,.47,3.67,2.59},{6,-1.2,4.15,-2.4},{7,1.73,4.86,.53},{8,-.65,5.31,.11}},
	Horizon={{3,-2.9,3.86,.91},{4,2.74,4.4,1.25},{6,.76,4.7,-2.07},{8,-.79,5.95,-.22}},
}
function F.geometry(key,triangle,stick,cluster)
	local hero,far,autumn=key=="Court",key=="Horizon",key=="Maple"
	local palette=if autumn then maple elseif key=="Fern" then green else pink
	local seed=431+#key*217
	local function rnd()
		seed=seed*16807%2147483647
		return seed/2147483647
	end
	local function radial(a)return V(cos(a),0,sin(a)) end
	local function sweep(points,radii,n)
		if stick then
			for i=2,#points do stick(points[i-1],points[i],radii[i-1]+radii[i]) end
			return
		end
		local prev,side
		for i,p in points do
			local axis=(points[math.min(#points,i+1)]-points[math.max(1,i-1)]).Unit
			if not side then side=if math.abs(axis.Z)<.85 then V(0,0,1) else up end
			local cross=axis:Cross(side).Unit
			side=cross:Cross(axis).Unit
			local ring={}
			for j=1,n do
				local a=j*2*pi/n+.09*sin(i+j)
				ring[j]=p+(side*cos(a)+cross*sin(a))*(radii[i]*(1+.085*sin(j*11+i)))
			end
			if prev then
				for j=1,n do
					local k=j%n+1
					local tone=wood[1+math.floor((1+sin(j*3.1+.5))*1.65)]
					triangle(prev[j],prev[k],ring[j],tone)
					triangle(ring[j],prev[k],ring[k],tone)
					if i==#points then triangle(p,ring[j],ring[k],tone) end
				end
			end
			prev=ring
		end
	end
	-- Folded sprays with split tips and a raised midrib, interleaved at different inclinations.
	local function spray(p,a,len,width,rise,tone,lobes)
		local d=radial(a)
		local side=d:Cross(up)
		local mid=p+d*(len*.52)+up*(rise*.58+width*.39)
		local prev=p
		local flowerBase
		for i=1,lobes do
			local t=i/(lobes+1)
			local f=sin(t*pi)^(if autumn then 1.16 else .65)
			local notch=if i%2==0 then (if autumn then .58 else .86) else 1
			local tip=p+d*(len*f*notch)+side*(width*cos(t*pi)*(1+.17*rnd()))+up*(rise*f+width*(rnd()-.63)*.48)
			triangle(prev,mid,tip,palette[tone],palette[math.min(6,tone+1)],palette[math.min(6,tone+i%2)])
			if i==(lobes+1)/2 then flowerBase=tip end
			prev=tip
		end
		triangle(prev,mid,p,palette[tone])
		return flowerBase
	end
	if key=="Fern" then
		for i=1,28 do
			local h=i/28
			spray(V(0,-.08,0),2.4*i,.52-.38*h,.11,.13+.48*h,2+i%4,5)
		end
		return
	end
	-- Keep the trunk rooted on the existing collider. Apply the same warp to
	-- branches and foliage so shared junctions stay closed on each cultivar.
	if not far and not stick then
		local data=require(script.Parent.BloomBotany)
		local shape=({
			Court={1.84,1.56,1.8,.04},
			Wide={1.98,1.38,1.66,.08},
			Young={1.24,1.46,1.22,.13},
			Leaning={1.59,1.46,1.58,-.38},
			Maple={1.67,1.42,1.74,.19},
		})[key]
		local points,tones={},{}
		local raw=data.points
		for i=1,#raw,5 do
			local x,y,z=raw[i]/10000,raw[i+1]/10000,raw[i+2]/10000
			local group,t=raw[i+3],raw[i+4]/100
			local h=y*shape[2]-.06
			local blend=math.clamp((h-.7)/2.45,0,1)
			local width=if key=="Young" then .74 else 1
			local bend=math.max(0,1-math.abs(h-1.42)/1.42)
			local offset=-.81*bend+.19*blend+math.max(0,h-2.6)*shape[4]
			local p=V(x*(width+(shape[1]-width)*blend)+offset,h,z*(width+(shape[3]-width)*blend)+.24*bend)
			table.insert(points,p)
			if group==0 then
				table.insert(tones,wood[math.clamp(math.floor(2.4+x*.4+z*.55+t),1,4)])
			else
				local shade=1.84+2.7*t+.56*sin(group*5.2)+.32*(h-4)
				table.insert(tones,palette[math.clamp(math.floor(shade+.5),1,6)])
			end
		end
		local idx=data.indices
		for i=1,#idx,3 do
			local a,b,c=idx[i],idx[i+1],idx[i+2]
			local u,v,w=points[a],points[b],points[c]
			if (v-u):Cross(w-u).Magnitude>1e-8 then
				triangle(u,v,w,tones[a],tones[b],tones[c])
			end
		end
		for i,j in data.sprays do
			if not hero and i%3~=0 then continue end
			local p=points[j]
			local a=math.atan2(p.Z,p.X)+rnd()-.5
			local r=.1+.095*rnd()
			spray(p,a,r*1.6,r,r*(rnd()-.65),if p.Y>4.8 then 4 else 2,if autumn then 7 else 5)
			if hero and i%3==0 then
				for m=1,5 do
					local dir=radial(a+m*1.256637)
					local edge=dir:Cross(up)*.056
					local tip=p+dir*.134+up*.067
					triangle(p,tip+edge,tip-edge,pink[2],pink[6],pink[5])
				end
			end
		end
		for j=1,if hero then 7 else 4 do
			local dir=radial(j*2.4)
			sweep({V(-.14,.32,0),dir*.39+up*.12,dir*(.82+.31*rnd())-up*.045},{.16,.135,.021},5)
		end
		return
	end
	local function bloom(p,r,phase)
		if cluster then cluster(p,r,phase,palette) return end
		local count=if hero then 21 elseif far then 10 else 16
		for j=1,count do
			local t=(j-1)/count
			local a=phase+j*2.39996
			local lean=t*1.31-.49
			local l=(1.03-.37*t*t)*r*(.72+.38*rnd())
			local tone=math.clamp(2+math.floor(t*3.55+rnd()*.81),2,6)
			local center=spray(p,a,l,r*(.34+.23*rnd()),r*lean,tone,if far then 5 else 9)
			if hero and j%2==1 then
				-- Five individually folded petals at the end of a spray.
				for m=1,5 do
					local dir=radial(a+m*1.256637)
					local edge=dir:Cross(up)*.072*r
					local tip=center+dir*.156*r+up*(.045*r)
					triangle(center,tip+edge,tip-edge,pink[3],pink[6],pink[5])
				end
			end
		end
	end
	local spine={V(0,-.1,0),V(-.17,.48,.04),V(-.38,.99,.14),V(-.46,1.4,.09),V(-.27,1.94,.04),V(.04,2.39,.17),V(.23,2.77,.16),V(if key=="Leaning" then -.28 else .11,3.25,.04)}
	sweep(spine,{.55,.37,.295,.26,.23,.195,.16,.105},if hero then 10 else 7)
	for j=1,if far then 0 elseif hero then 7 else 4 do
		local dir=radial(j*2.4)
		sweep({spine[2],dir*.38+up*.16,dir*(.6+rnd()*.27)+up*.056,dir*(.91+.26*rnd())-up*.04},{.19,.15,.082,.022},5)
	end
	for j,v in designs[key] do
		local base=spine[v[1]]
		local endPos=V(v[2],v[3],v[4])
		local side=(endPos-base):Cross(up).Unit*(if j%2==0 then 1 else -1)
		local elbow=base:Lerp(endPos,.44)+side*.32-up*.28
		local wrist=elbow:Lerp(endPos,.62)-side*.16-up*.23
		sweep({base,base:Lerp(elbow,.48)-up*.1,elbow,wrist,endPos},{.145,.122,.098,.062,.015},if hero then 6 else 4)
		bloom(endPos,if far then 2.25 else 1.21,j)
		for m=1,if hero then 4 elseif far then 1 else 2 do
			local start=if m<=2 then elbow else wrist
			local alt=if m%2==0 then -1 else 1
			local tip=start:Lerp(endPos,.56)+side*(alt*(.74+rnd()*.61))+up*(rnd()*.85-.07)
			local mid=start:Lerp(tip,.57)-up*.19
			sweep({start,mid,tip},{.067,.041,.009},4)
			bloom(tip,if far then 1.79 else .79+rnd()*.32,j+m*.37)
		end
	end
end
local function build(key)
	local asset=game:GetService("AssetService")
	local mesh=assert(asset:CreateEditableMesh(),"mesh budget exhausted")
	local ids,colors={},{}
	local lo,hi=V(99,99,99),V(-99,-99,-99)
	local function vertex(p)
		if not ids[p] then
			lo,hi=lo:Min(p),hi:Max(p)
			ids[p]=mesh:AddVertex(p)
		end
		return ids[p]
	end
	local function tint(c)
		if not colors[c] then colors[c]=mesh:AddColor(c,1) end
		return colors[c]
	end
	local faces=0
	F.geometry(key,function(a,b,c,one,two,three)
		local id=mesh:AddTriangle(vertex(a),vertex(b),vertex(c))
		mesh:SetFaceColors(id,{tint(one),tint(two or one),tint(three or one)})
		faces+=1
	end)
	-- EditableMesh positions use the author's origin. Recenter before scaling.
	local center=(lo+hi)*.5
	for point,id in ids do mesh:SetPosition(id,point-center) end
	local part=asset:CreateMeshPartAsync(Content.fromObject(mesh),{CollisionFidelity=Enum.CollisionFidelity.Box})
	part.Anchored=true
	part.CanCollide=false
	part.CanQuery=false
	part.CanTouch=false
	part.DoubleSided=true
	part.Color=rgb(255,255,255)
	part.Material=Enum.Material.Plastic
	part.CastShadow=key~="Fern" and key~="Horizon"
	part.Name=key.."Flora"
	part:SetAttribute("Faces",faces)
	return {part=part,mesh=mesh,center=center,size=hi-lo}
end

-- An independent folded-leaf silhouette for clients without mesh creation access.
local function reduced(key,root,size,place)
	if key=="Fern" then
		for j=1,2 do
			place(root*A(0,2.4*j,0)*C(0,.15*size.Y,.16*size.Z)*A(-.28,0,0),size*V(.39,.5,.72),green[j+1],false,Enum.Material.SmoothPlastic,"Leaf","WedgePart")
		end
		return
	end
	local k=size.X
	local function branch(a,b,w)
		local dir=(b-a).Unit
		local at=CFrame.lookAt((a+b)*(.5*k),(b+dir*.01)*k)
		place(root*at,V(w,w,(b-a).Magnitude+.05)*k,wood[2],false,Enum.Material.Wood,"Bough")
	end

	F.geometry(key,function()end,branch,function(p,r,a,palette)
		local n=if key=="Court" then 4 else 2
		for j=1,n do
			local angle=a+j*2.4
			local cf=root*C(p*k)*A(0,angle,0)*C(0,(j/n-.31)*r*k*.54,r*k*.31)*A(.16-j*.095,0,sin(angle)*.31)
			place(cf,V(.91,.42,1.34)*r*k,palette[2+math.floor(j/n*3)],false,Enum.Material.SmoothPlastic,"Sprig","WedgePart")
		end
	end)
end
function F.batch(place,origin,scale,folder)
	local queue={}
	local function add(key,root,size)
		table.insert(queue,{key,root,size})
	end
	local function flush()
		local function populate()
			for _,key in {"Court","Maple","Wide","Leaning","Young","Horizon","Fern"} do
				local data
				if Content and task then
					local ok,res=pcall(build,key)
					if ok then data=res else warn("BLOOM foliage "..key.." reduced: "..tostring(res)) end
				end
				for _,item in queue do
					if item[1]~=key then continue end
					local root,size=item[2],item[3]
					if data then
						local m=data.part:Clone()
						m.Size=data.size*size*scale
						local cf=origin*root*C(data.center*size)
						m.CFrame=cf.Rotation+cf.Position*scale
						m.Parent=folder
					else
						reduced(key,root,size,place)
					end
				end
				if data then data.part:Destroy() end
			end
		end
		if task and task.defer then task.defer(populate) else populate() end
	end
	return add,flush
end
return F
