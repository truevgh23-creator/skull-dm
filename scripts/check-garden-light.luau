local r=require("@lune/roblox")
local fs=require("@lune/fs")
local load=require("./test-runtime")
local light=r.Instance.new("Lighting")
local root=r.Instance.new("Folder")
light.Parent=root
light.ClockTime=12
local terrain=r.Instance.new("Folder")
for _,kind in {"ColorCorrectionEffect","Atmosphere","BloomEffect","SunRaysEffect"} do
 r.Instance.new(kind).Parent=light
end
local world={rooms={}}
local arena=require("@lune/luau").load(fs.readFile("src/client/Arena.luau"),{environment={
 game={GetService=function(_,key) if key=="Lighting" then return light end return {IsServer=function() return false end} end},
 workspace={Terrain=terrain}, Instance=r.Instance,Vector3=r.Vector3,Color3=r.Color3,CFrame=r.CFrame,
 require=load,script={Parent=setmetatable({},{__index=function(_,k) return k end})}
}})()
local function check(id,v2)
 arena.show(world,id)
 assert(#light:GetChildren()==(if v2 then 5 else 4))
 local cc=light:FindFirstChildOfClass("ColorCorrectionEffect")
 assert(math.abs(cc.Contrast-(if v2 then .049 else -.026))<.001)
 assert(#terrain:GetChildren()==1)
end
for i=1,3 do
 check(4,false)
 check(6,true)
 check(6,true)
 check(4,false)
 check(6,true)
 arena.show(world,1)
 assert(#light:GetChildren()==4 and #terrain:GetChildren()==0)
end
print("BLOOM V1 / V2 lighting switches and cleanup OK")
