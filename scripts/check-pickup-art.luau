local r=require("@lune/roblox")
local fs=require("@lune/fs")
local luau=require("@lune/luau")
local serde=require("@lune/serde")
local alphabet="ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local digits={}
for i=1,64 do digits[string.byte(alphabet,i)]=i-1 end
local function decode(_,src)
 local bytes=buffer.create(buffer.len(src))
 local acc,n,j=0,0,0
 for i=0,buffer.len(src)-1 do
  local a=digits[buffer.readu8(src,i)]
  if a then
   acc=acc*64+a n+=6
   if n>=8 then
    n-=8
    buffer.writeu8(bytes,j,bit32.rshift(acc,n))
    acc=acc%2^n
    j+=1
   end
  end
 end
 return buffer.readstring(bytes,0,j)
end
local load=require("./test-runtime")
local names="speed jump spring slide wall accuracy recoil firerate damage reload mag shield hp regen potion"
for _,noMemory in {true,false} do
 local calls=0
 local service={
  Base64Decode=decode,
  DecompressBuffer=function(_,src) return buffer.fromstring(serde.decompress("zstd",src)) end,
  CreateEditableImage=function()
   calls+=1
   if noMemory then return nil end
   return {WritePixelsBuffer=function(_,_,size,b) assert(buffer.len(b)==size.X*size.Y*4) end}
  end,
 }
 local env={Enum={CompressionAlgorithm={Zstd=true}},Vector2=r.Vector2,UDim2=r.UDim2,
  Color3=r.Color3,Instance=r.Instance,ColorSequence=r.ColorSequence,NumberSequence=r.NumberSequence,
  ColorSequenceKeypoint=r.ColorSequenceKeypoint,NumberSequenceKeypoint=r.NumberSequenceKeypoint,
  require=load,game={GetService=function() return service end},Content={fromObject=function(x) return x end},
  script={Parent={Theme="Theme",WaitForChild=function(_,name) return {Value=fs.readFile("src/client/"..name..".txt")} end}},
 }
 local art=luau.load(fs.readFile("src/client/PerkArt.luau"),{environment=env})()
 local canvas=luau.load(fs.readFile("src/client/Canvas.luau"),{environment=env})()
 local g=canvas.new(r.Instance.new("ScreenGui"))
 local count=0
 function g:sprite(_,_,_,_,_,size) assert(not noMemory and size>0) end
 art.preparePickups()
 for id in names:gmatch("%S+") do
  count+=1
  for _,size in {46,40,18} do
   g:begin(r.Vector2.new(1920,1080))
   assert(art.pickup(g,id,50,50,size,1))
   if noMemory then assert(#g.pools.pickup[1].strips>=12) end
   g:finish()
  end
 end
 assert(count==15 and calls==1)
 print("15 icons, 3 sizes, low memory:",noMemory)
end
