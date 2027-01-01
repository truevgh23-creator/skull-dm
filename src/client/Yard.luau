-- Yard 02. Opposite halves share a 180-degree rotation, including the jump routes.
local S=require(script.Parent.Mathx).S
local V,CF,rgb=Vector3.new,CFrame.new,Color3.fromRGB
local server=game:GetService("RunService"):IsServer()
local sand,stone,trim=rgb(222,191,145),rgb(199,151,108),rgb(245,214,164)
local shadow,steel,iron=rgb(92,72,61),rgb(65,83,87),rgb(43,54,59)
local oak,edge,tag=rgb(166,109,66),rgb(213,157,94),rgb(255,217,131)
local west,east=rgb(35,137,148),rgb(211,80,40)

return function(world,room)
	local function box(x,y,z,w,h,d,color,detail,angle)
		local at=V(x,room.y+y,z)
		local size=V(w,h,d)
		if not detail then world:add(CF(at),size) end
		if server or not color then return end
		local p=Instance.new("Part")
		p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery=true,false,false,false
		p.CastShadow=not detail
		p.Material=Enum.Material.SmoothPlastic
		p.Size,p.CFrame,p.Color=size*S,CF(at*S)*CFrame.Angles(0,0,angle or 0),color
		p.Parent=room.model
	end
	local function crate(x,z,h,w,color)
		box(x,h/2,z,w,h,w,color)
		if server then return end
		local rim=if color==oak then edge else iron
		for _,s in {-1,1} do
			box(x+s*(w/2-.13),h/2,z,.24,h+.025,w+.06,rim,true)
			for _,y in {.14,h-.14} do
				box(x,y,z,w+.07,.23,w+.035,rim,true)
			end
			local face=z+s*(w/2+.033)
			local a,b=w-.52,h-.52
			box(x,h/2,face,math.sqrt(a*a+b*b),.18,.042,rim,true,s*math.atan2(b,a))
			box(x+s*(w/2+.012),h*.68,z-w*.23,.04,.32,.6,tag,true)
		end
	end
	box(0,-.5,0,46,1,54,sand)
	box(0,15,0,46,1,54,nil) -- movement ceiling, open sky
	room.opening={}
	for _,s in {-1,1} do
		room.opening[s]=V(0,room.y+1.05,22*s)
		local paint=if s==1 then west else east
		-- Continuous walls for slides. The gate and skyline are outside the playable volume.
		box(22.5*s,4,0,1,8,52,stone)
		box(22.5*s,11.5,0,1,7,52,nil)
		box(0,4,26.5*s,46,8,1,stone)
		box(0,11.5,26.5*s,46,7,1,nil)
		box(22.5*s,8.12,0,1.3,.24,52,trim,true)
		box(0,8.12,26.5*s,46,.24,1.25,trim,true)
		box(0,3.8,25.93*s,11,7.6,.16,shadow,true)
		box(0,3.2,25.82*s,9.8,6.4,.09,steel,true)
		box(0,7,25.79*s,11.4,.74,.38,paint,true)
		for j=1,7 do box(0,j*.8,25.75*s,9.8,.07,.07,iron,true) end
		for j=-2,2 do
			local x=(j*9+1)*s
			local h=10+((j+2)*7)%5
			box(x,h/2,31*s,8.7,h,7,if j%2==0 then stone else sand,true)
			box(x,h,31*s,9,.36,7.35,trim,true)
			for k=-1,1 do box(x+k*2,h-1.6,27.46*s,1.12,1.67,.1,shadow,true) end
			box(21.94*s,4,j*10,.15,8,1.1,trim,true)
		end
		for _,side in {-1,1} do
			box(21.96*s,1,side*13,.1,2,25.96,shadow,true)
			box(21.93*s,2.18,side*13,.16,.28,25.96,if side==1 then west else east,true)
			box(side*13.9,1,25.95*s,16,2,.12,shadow,true)
			box(side*13.9,2.18,25.92*s,16,.28,.19,paint,true)
			box(side*15,.014,21*s,10,.025,.15,trim,true)
		end
		-- Spawn screens, offset stacks and low steps into each long lane.
		box(0,1.65,17*s,9,3.3,2.4,steel)
		box(0,3.22,17*s,9.05,.23,2.45,paint,true)
		for j=-4,4 do box(j,1.54,17*s,.12,3.08,2.47,iron,true) end
		crate(-13*s,16*s,3.5,4,oak)
		crate(-16.4*s,16*s,1.35,2.6,oak)
		crate(12*s,15*s,2.85,4,steel)
		crate(15.65*s,9*s,1.45,3,oak)
		crate(-6*s,9*s,2.7,3.6,oak)
		crate(6*s,6*s,1.32,3.2,oak)
		crate(11*s,0,4.2,4.6,oak)
		crate(17*s,-1.7*s,2.55,3.4,steel)
		crate(2.15*s,0,1.18,2.5,steel)
		for _,x in {0,-10,10,-18,18} do
			table.insert(room.spawns,V(x*s,room.y+1.05,22*s))
		end
	end
end
