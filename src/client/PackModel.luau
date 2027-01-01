-- Shared silhouette for the carried and airborne C4.
local Node = require(script.Parent.Node)
local V, rgb = Vector3.new, Color3.fromRGB
local box = Node.box

return function(node)
	local graphite, shell, strap = rgb(39,46,51), rgb(117,123,82), rgb(73,80,62)
	box(node,V(.317,.071,.201),V(0,-.015,0),graphite)
	for _, side in {-1,1} do
		box(node,V(.31,.062,.098),V(0,.01,side*.052),shell,"wood")
		box(node,V(.034,.098,.212),V(side*.106,-.003,0),strap,"mod")
		box(node,V(.039,.015,.055),V(side*.106,.049,.021),graphite,"metal")
		box(node,V(.026,.005,.033),V(side*.106,.058,.021),rgb(222,144,54),"accent")
		box(node,V(.025,.016,.047),V(side*.159,-.008,0),graphite,"mod")
	end
	box(node,V(.144,.035,.092),V(0,.057,.023),graphite,"mod")
	box(node,V(.114,.007,.058),V(0,.077,.023),rgb(19,28,30),"glass")
	for i=-2,2 do
		box(node,V(.012,.006,.026),V(i*.019,.082,.023),rgb(243,173,63),"accent")
	end
	local lamp = box(node,V(.069,.024,.016),V(0,.054,.072),rgb(255,73,28),"glass")
	lamp.material = Enum.Material.Neon
	return lamp
end
