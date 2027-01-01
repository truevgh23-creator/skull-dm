local lib=require("./lib")
local fs=require("@lune/fs")
local r=require("@lune/roblox")
local source=lib.file_scripts()
local bytes=fs.readFile(require("@lune/process").args[1] or "build/check.rbxl")
local place=r.deserializePlace(bytes)
local modules=lib.place_scripts(place)
local sheets=0
for _,o in place:GetDescendants() do
 if o.Name=="PickupPixels" or o.Name=="PerkPixels" or o.Name=="PoloPixels" then
  assert(o:IsA("StringValue") and o.Value==fs.readFile("src/client/"..o.Name..".txt"),o.Name)
  sheets+=1
 end
end
assert(sheets==3,"Missing perk sheets or Polo print")
local n=0
for k,txt in source do
 assert(modules[k]==txt,k)
 n+=1
end
for _,k in {"client/StageFX","client/Casings","client/Finishers","client/Signature","client/Arena","server/Match","client/Finale"} do assert(modules[k],k) end
print("Place matches source modules",n)
