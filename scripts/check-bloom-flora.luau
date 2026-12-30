-- Build every botanical mesh twice without the Roblox GPU API.
local load = require("./test-runtime")
local flora=load("BloomFlora")
local V=require("@lune/roblox").Vector3.new
for _,key in {"Court","Leaning","Wide","Young","Maple","Horizon","Fern"} do
	local first={}
	for pass=1,2 do
		local seen={}
		local count,vertices=0,0
		local lo,hi=V(99,99,99),V(-99,-99,-99)
		flora.geometry(key,function(a,b,c,tint)
			assert(tint and (b-a):Cross(c-a).Magnitude>1e-8,key.." degenerate face")
			count+=1
			for i,p in {a,b,c} do
				local id=(count-1)*3+i
				if pass==1 then first[id]=p else assert(first[id]==p,key.." changed between builds") end
				if not seen[p] then vertices+=1 seen[p]=true end
				lo,hi=lo:Min(p),hi:Max(p)
			end
		end)
		assert(vertices<60000 and count<20000 and count>0)
		if key~="Fern" then assert(lo.Y<0 and hi.Y>4) end
		if pass==1 then
			print(key,vertices,count,lo,hi)
		else
			assert(#first==count*3)
		end
	end
end
