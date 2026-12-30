-- Новый арсенал из блоков: модели, где их держат, обвесные крепления и прицельные точки.
-- Подключается из Guns и дописывает в него свои стволы
local Node = require(script.Parent.Node)
local Mathx = require(script.Parent.Mathx)

local V = Vector3.new
local C = Color3.new
local box = Node.box
local rotX, rotY, rotZ = Mathx.rotX, Mathx.rotY, Mathx.rotZ

local DARK = C(0.12, 0.12, 0.14)
local BLACK = C(0.07, 0.07, 0.08)
local STEEL = C(0.24, 0.25, 0.28)
local SILVER = C(0.66, 0.68, 0.73)
local WOOD = C(.44,.275,.16)
local OLIVE = C(0.31, 0.36, 0.2)
local BRASS = C(.63,.46,.24)
local GOLD = C(.72,.54,.265)
local RED = C(0.85, 0.12, 0.1)
local CYAN = C(0.3, 0.95, 1.0)
local GREEN = C(0.3, 0.85, 0.4)
local PINK = C(1.0, 0.35, 0.6)
local PURPLE = C(0.7, 0.3, 1.0)
local ORANGE = C(1.0, 0.5, 0.08)
local WHITE = C(0.88, 0.9, 0.94)

return function(Guns, kit)
	local ANCHORS, FLOURISH = kit.ANCHORS, kit.FLOURISH
	local receiver, vents = kit.receiver, kit.vents

	local art, panel, pin = kit.finishArt, kit.panel, kit.pin
	local function group(parent, at: Vector3)
		local node = Node.new(parent)
		node.cf = CFrame.new(at)
		return node
	end

	local function turn(node, cf: CFrame)
		node.cf = node.cf * cf
		return node
	end

	-- светящийся блок: роль glass, чтобы раскраска оружия его не трогала
	local function neon(parent, size: Vector3, at: Vector3, color: Color3)
		local block = box(parent, size, at, color, "glass")
		block.material = Enum.Material.Neon
		return block
	end

	-- Общая сборка: руки на местах, магазин и рукоятка затвора (пустышки, если своих нет)
	local function done(parts, node, skin: Color3, hands)
		parts.node = node
		parts.mag_pos = parts.mag_pos or (if parts.mag then parts.mag.cf.Position else Vector3.zero)
		parts.mag = parts.mag or group(node, parts.mag_pos)
		parts.mag_size_block = parts.mag_size_block or V(0.06, 0.16, 0.09)
		parts.handle_pos = parts.handle_pos or V(-0.06, 0.03, 0.06)
		parts.handle = parts.handle or group(node, parts.handle_pos)
		parts.right_rest = parts.right_rest or Guns.RIGHT_HAND
		parts.left_rest = parts.left_rest or Guns.LEFT_HAND
		if hands.left then
			parts.left_style = hands.left
			parts.left_hand = Guns.hand(node, parts.left_rest, skin, table.unpack(hands.left))
		end
		if hands.right then
			parts.right_hand = Guns.hand(node, parts.right_rest, skin, table.unpack(hands.right))
		end
		parts.stock = parts.stock or {}
		parts.nose = parts.nose or {}
		return parts
	end

	local function pistol_grip(node, at: Vector3, color: Color3, lean: number?)
		turn(box(node, V(0.048, 0.118, 0.06), at, color, "wood"), rotX(lean or -0.3))
		box(node, V(0.018, 0.012, 0.085), at + V(0, 0.022, -0.075), color)
		box(node, V(0.018, 0.038, 0.012), at + V(0, 0.038, -0.115), color)
		box(node, V(0.012, 0.03, 0.012), at + V(0, 0.042, -0.065), color, "accent")
	end

	-- Штурмовые -------------------------------------------------------------

	function Guns.ak(parent, skin: Color3)
		local node = Node.new(parent)
		receiver(node, 0.09, 0.11, 0.42, 0, 0.02, DARK)
		panel(node,.087,.015,.154,.009,-.304,art.bronze)
		box(node, V(0.078, 0.03, 0.3), V(0, 0.068, 0.07), STEEL)
		local barrel = box(node, V(0.034, 0.034, 0.4), V(0, 0.02, -0.52), DARK)
		box(node, V(0.03, 0.03, 0.24), V(0, 0.062, -0.32), STEEL)
		box(node, V(0.084, 0.072, 0.2), V(0, -0.004, -0.3), WOOD, "wood")
		box(node, V(0.062, 0.036, 0.17), V(0, 0.06, -0.3), WOOD, "wood")
		box(node, V(0.068, 0.018, 0.18), V(0, 0.036, -0.29), DARK, "trim")
		box(node, V(0.052, 0.034, 0.076), V(0, 0.067, -0.14), STEEL)
		local nose = {
			box(node, V(0.012, 0.072, 0.016), V(0, 0.072, -0.7), DARK),
			box(node, V(0.046, 0.046, 0.04), V(0, 0.022, -0.7), DARK, "accent"),
			turn(box(node, V(0.05, 0.05, 0.055), V(0, 0.022, -0.755), STEEL, "accent"), rotZ(0.78)),
		}
		box(node, V(0.04, 0.032, 0.03), V(0, 0.096, -0.14), DARK, "accent")
		local stock = turn(box(node, V(0.07, 0.1, 0.25), V(0, -.021, .354), WOOD, "wood"), rotX(.12))
		local plate = box(node, V(0.076, 0.135, 0.025), V(0, -0.052, 0.49), BLACK)
		pistol_grip(node, V(0, -0.115, 0.155), art.carbon, -0.36)
		panel(node,.053,.08,.046,-.12,.157,art.walnut,-.36)
		panel(node,.055,.017,.065,-.17,.176,BLACK,-.36)
		-- изогнутый рожок
		local mag = group(node, V(0, -0.075, -0.07))
		box(mag, V(0.058, 0.125, 0.1), V(0, -0.03, 0), art.carbon, "mod")
		turn(box(mag, V(0.058, 0.125, 0.1), V(0, -0.105, -0.022), art.carbon, "mod"), rotX(0.32))
		turn(box(mag, V(0.062, 0.105, 0.1), V(0, -0.172, -0.066), art.carbon, "mod"), rotX(0.66))
		panel(node,.072,.062,.086,-.013,.231,BLACK)
		panel(stock,.074,.058,.176,.004,.014,art.walnut)
		panel(stock,.052,.022,.142,.054,.018,art.carbon)
		panel(node,.092,.009,.237,.046,.006,art.iron)
		panel(node,.084,.026,.123,-.071,-.069,BLACK)
		panel(node,.049,.045,.099,.056,-.46,art.carbon)
		panel(node,.04,.028,.134,.05,-.56,art.iron)
		panel(node,.054,.065,.028,.026,-.49,DARK)
		for _,z in {-.023,.019} do
			panel(mag,.062,.105,.009,-.044,z,art.iron)
			panel(mag,.064,.083,.009,-.129,z-.032,art.iron,.46)
		end
		panel(mag,.067,.017,.106,-.214,-.099,BLACK,.66)
		pin(node,.096,-.026,.144)
		pin(node,.096,-.026,-.143)
		pin(stock,.078,.007,.06)
		return done({ mag = mag, floorplate = CFrame.new(0,-.214,-.099)*rotX(.66), mag_size_block = V(0.058, 0.24, 0.1), barrel = barrel, nose = nose, stock = { stock, plate },
			port = V(0.055, 0.035, 0.0), muzzle = V(0, 0.022, -0.8), handle_pos = V(0.055, 0.02, 0.02),
			left_rest = V(0, -0.07, -0.3), ext = { at = V(0, -0.23, -0.12), size = V(0.06, 0.09, 0.1) } },
			node, skin, { left = { "under", 0.042, 0.03 }, right = { "trigger", 0.025, -0.038 } })
	end

	function Guns.burst(parent, skin: Color3)
		local node = Node.new(parent)
		local body = art.sage
		box(node,V(.096,.048,.185),V(0,.01,.062),DARK)
		box(node,V(.061,.053,.18),V(0,.042,.314),BLACK,"mod")
		for _,side in {-1,1} do
			box(node,V(.012,.019,.119),V(side*.044,.044,.058),BLACK)
			turn(box(node,V(.011,.016,.016),V(side*.046,-.016,.113),STEEL),rotX(.785))
		end
		receiver(node, 0.085, 0.11, 0.36, 0, 0.03, body)
		-- ручка для переноски с целиком
		box(node, V(.046,.023,.23), V(0,.128,.02), BLACK)
		for _, z in { -0.075, 0.115 } do
			box(node, V(0.028, 0.065, 0.03), V(0, 0.09, z), body)
		end
		box(node, V(0.04, 0.024, 0.022), V(0, 0.148, 0.11), BLACK, "accent")
		box(node,V(.084,.08,.252),V(0,.009,-.269),body,"mod")
		box(node,V(.074,.022,.23),V(0,-.035,-.265),DARK,"mod")
		box(node,V(.087,.012,.174),V(0,.019,-.27),STEEL,"mod")
		box(node,V(.086,.082,.016),V(0,.009,-.39),DARK,"mod")
		local barrel = box(node, V(0.03, 0.03, 0.3), V(0, 0.02, -0.53), DARK)
		local nose = {
			box(node, V(0.014, 0.09, 0.028), V(0, 0.075, -0.55), DARK),
			turn(box(node, V(.012,.089,.017), V(0,.062,-.525), DARK), rotX(-.68)),
			box(node, V(0.046, 0.046, 0.055), V(0, 0.02, -0.7), DARK, "accent"),
		}
		local stock = box(node, V(0.07, 0.11, 0.25), V(0, -0.018, 0.33), body, "mod")
		local plate = box(node, V(0.075, 0.145, 0.025), V(0, -0.036, 0.465), BLACK)
		box(node, V(.101,.008,.093), V(0,.023,.053), BRASS, "accent")
		pistol_grip(node, V(0, -0.11, 0.15), BLACK)
		local mag = group(node, V(0, -0.155, -0.065))
		turn(box(mag, V(0.056, 0.213, 0.088), Vector3.zero, STEEL), rotX(0.12))
		panel(node,.073,.078,.068,.001,.192,DARK)
		panel(node,.094,.048,.12,-.043,-.067,art.carbon)
		panel(stock,.075,.051,.172,-.008,.012,art.carbon)
		panel(stock,.078,.011,.106,.003,.024,art.iron)
		panel(node,.053,.025,.089,.02,-.441,STEEL)
		panel(node,.04,.009,.16,.118,.016,art.iron)
		for j=0,4 do panel(node,.088,.009,.023,-.01,-.342+j*.039,BLACK) end
		for j=-1,1 do panel(mag,.061,.123,.009,-.013,.021*j-.002,art.carbon,.12) end
		panel(mag,.065,.016,.094,-.1,-.012,BLACK,.12)
		pin(node,.092,-.008,-.116)
		pin(stock,.082,-.008,-.047)
		return done({ mag = mag, floorplate = rotX(.12)*CFrame.new(0,-.106,0), mag_size_block = V(0.056, 0.2, 0.088), barrel = barrel, nose = nose, stock = { stock, plate },
			port = V(0.055, 0.03, 0.0), muzzle = V(0, 0.02, -0.73), handle_pos = V(0, 0.072, 0.17),
			left_rest = V(0, -0.068, -0.27), ext = { at = V(0, -0.14, -0.018), size = V(0.058, 0.08, 0.09) } },
			node, skin, { left = { "under", 0.045, 0.026 }, right = { "trigger", 0.025, -0.038 } })
	end

	function Guns.vector(parent, skin: Color3)
		local node = Node.new(parent)
		local sand, edge = C(.68,.57,.405), C(.47,.385,.27)
		local graphite, iron = C(.145,.16,.18), C(.255,.275,.29)
		local rake = -.39
		local function panel(w,h,d,y,z,color,angle,role)
			return turn(box(node,V(w,h,d),V(0,y,z),color,role),rotX(angle or 0))
		end

		-- Continuous dark upper, recessed charging track and low rail.
		panel(.092,.066,.462,.045,-.07,graphite)
		panel(.095,.018,.158,.044,-.145,BLACK)
		panel(.098,.007,.084,.043,-.119,iron)
		panel(.061,.012,.444,.083,-.07,BLACK)
		for j=0,12 do
			panel(.062,.008,.019,.092,.127-j*.032,graphite)
		end
		panel(.014,.028,.016,.105,-.267,BLACK)
		panel(.048,.028,.019,.105,.119,BLACK)
		local barrel=panel(.043,.043,.115,.042,-.35,BLACK)
		local nose={
			panel(.057,.057,.032,.042,-.315,iron),
			panel(.052,.052,.074,.042,-.378,graphite),
			panel(.038,.038,.006,.042,-.418,BLACK),
		}

		-- The lower housing and magazine share the same rake.
		panel(.091,.058,.29,-.017,-.155,sand,0,"wood")
		panel(.084,.079,.055,-.0275,-.011,sand,0,"wood")
		panel(.084,.059,.049,-.102,-.135,sand,rake,"wood")
		panel(.089,.122,.119,-.094,-.067,sand,0,"wood")
		panel(.088,.112,.054,-.083,-.137,sand,rake,"wood")
		panel(.088,.155,.045,-.069,.006,sand,rake,"wood")
		panel(.09,.016,.164,-.15,-.047,edge,0,"wood")
		panel(.092,.079,.014,-.086,-.121,edge,rake)
		panel(.092,.049,.012,-.11,.002,graphite,rake)
		panel(.094,.021,.044,-.012,-.163,edge)
		for _,pos in {V(0,-.015,-.276),V(0,-.02,-.067),V(0,-.136,-.078),V(0,-.136,-.043)} do
			turn(box(node,V(.094,.009,.009),pos,STEEL),rotX(.785))
		end
		local mag = group(node,V(0,-.212,-.065))
		local insert = group(mag,Vector3.zero)
		insert.cf=rotX(rake)
		box(insert,V(.046,.203,.062),Vector3.zero,graphite)
		box(insert,V(.049,.116,.012),V(0,.01,-.013),DARK)
		box(insert,V(.053,.016,.069),V(0,-.102,0),BLACK)

		-- Front grip, open trigger guard and swept rear grip.
		panel(.071,.021,.091,-.057,-.252,DARK)
		local fore=group(node,V(0,-.067,-.252))
		box(fore,V(.043,.139,.046),V(0,-.066,0),graphite)
		box(fore,V(.051,.018,.052),V(0,-.132,0),DARK)
		panel(.057,.154,.055,-.059,.121,graphite,rake,"mod")
		panel(.061,.107,.035,-.065,.124,DARK,rake)
		panel(.059,.017,.058,-.133,.15,BLACK,rake)
		panel(.024,.012,.129,-.14,.093,DARK,-.15)
		panel(.038,.013,.112,.008,.038,DARK)
		panel(.014,.046,.011,-.01,.044,BLACK,.28)

		local stock={
			panel(.073,.064,.036,.044,.17,DARK),
			panel(.061,.049,.17,.047,.263,graphite,0,"mod"),
			panel(.055,.122,.036,-.02,.332,DARK,rake),
			panel(.047,.021,.094,-.073,.371,graphite),
			panel(.049,.021,.081,.013,.37,graphite),
			panel(.07,.158,.036,-.029,.412,BLACK),
			panel(.073,.014,.014,.011,.399,iron),
			panel(.064,.037,.009,.049,.248,DARK,rake),
			panel(.064,.037,.009,.049,.28,DARK,rake),
		}
		return done({
			mag=mag, mag_size_block=V(.046,.21,.062), magInsert=insert, fore=fore,
			ext={at=V(0,-.148,0),size=V(.046,.083,.062)},
			barrel=barrel,nose=nose,stock=stock,
			port=V(.05,.045,.02),muzzle=V(0,.042,-.421),handle_pos=V(-.059,.045,-.176),
			left_rest=V(0,-.133,-.252),right_rest=V(0,-.083,.132),
		},node,skin,{left={"grip",.022,-.024},right={"trigger",.028,-.028}})
	end

	-- Два ствола сразу -------------------------------------------------------

	local HALF = 0.27 -- от середины до каждого пистолета

	local function uziModel(node, x: number, skin: Color3)
		local gun = group(node, V(x, 0, 0))
		local slide, mag
		do
			-- Chunkier receiver, extended barrel shroud and reinforced magazine.
			-- Keep the grip anchored so both hands follow the existing animations.
			local bronze, shell = art.bronze, C(.205,.244,.268)
			box(gun,V(.094,.109,.254),V(0,.034,-.025),shell)
			turn(box(gun,V(.089,.052,.082),V(0,.041,.092),shell),rotX(.55))
			panel(gun,.098,.035,.194,-.014,-.028,art.carbon)
			panel(gun,.103,.112,.021,.034,-.153,bronze,0,"accent")
			panel(gun,.071,.016,.224,.094,-.028,DARK)
			for j=0,3 do panel(gun,.068,.009,.014,.106,-.112+j*.023,art.iron) end
			slide = group(gun,V(0,.101,-.008))
			panel(slide,.047,.034,.052,0,0,STEEL)
			panel(slide,.055,.009,.055,.018,0,bronze)
			panel(gun,.098,.037,.164,.037,-.046,BLACK)
			panel(gun,.101,.022,.149,.037,-.046,STEEL)
			panel(gun,.099,.009,.172,.074,-.04,BLACK)
			for j=0,2 do panel(gun,.098,.054,.009,.036,.047+j*.018,art.carbon,.15) end
			pin(gun,.102,-.012,-.103,bronze)
			pin(gun,.102,-.012,.041,bronze)
			for _,side in {-1,1} do
				box(gun,V(.011,.033,.024),V(.026*side,.112,.061),DARK)
			end
			panel(gun,.065,.065,.051,.035,-.186,STEEL)
			panel(gun,.07,.07,.014,.035,-.209,BLACK)
			panel(gun,.044,.044,.026,.035,-.225,bronze)
			panel(gun,.03,.03,.005,.035,-.238,BLACK)
			panel(gun,.014,.028,.018,.115,-.135,BLACK)
			panel(gun,.059,.114,.069,-.051,.032,BLACK,-.1,"wood")
			panel(gun,.065,.067,.042,-.065,.033,art.carbon,-.1)
			panel(gun,.066,.015,.072,-.106,.037,art.rubber,-.1)
			mag = group(gun,V(0,-.14,.04))
			panel(mag,.043,.19,.053,0,0,STEEL)
			panel(mag,.046,.115,.011,-.029,0,DARK)
			panel(mag,.055,.021,.064,-.096,0,bronze)
		end
		box(gun,V(.019,.011,.072),V(0,-.047,-.034),BLACK)
		turn(box(gun,V(.019,.04,.01),V(0,-.03,-.069),BLACK),rotX(.18))
		turn(box(gun,V(.012,.024,.009),V(0,-.026,-.022),STEEL),rotX(.32))
		local hand = Guns.hand(gun, V(0, -0.062, 0.042), skin, "trigger", 0.023, -0.042)
		return gun, slide, mag, hand
	end

	function Guns.uzis(parent, skin: Color3)
		local node = Node.new(parent)
		local right, right_slide, right_mag, right_hand = uziModel(node, HALF, skin)
		local left, left_slide, left_mag, left_hand = uziModel(node, -HALF, skin)
		local reach = -.241
		local height = .035
		return {
			node = node, guns = { right, left }, gun_x = { HALF, -HALF }, slides = { right_slide, left_slide },
			slide_pos = right_slide.cf.Position, mags = { right_mag, left_mag }, mag = right_mag, mag_pos = right_mag.cf.Position,
			mag_size_block = V(.043,.19,.053),
			left_hand = left_hand, right_hand = right_hand, grip = V(0, -0.062, 0.042),
			left_rest = V(-HALF, -0.062, 0.042), right_rest = V(HALF, -0.062, 0.042),
			handle = Node.new(node), handle_pos = Vector3.zero, port = V(HALF + 0.04, height, 0),
			muzzle = V(HALF, height, reach), muzzles = { V(HALF, height, reach), V(-HALF, height, reach) },
			stock = {}, nose = {}, ext = { at = V(0, -.141, 0), size = V(.043,.08,.053) },
		}
	end

	function Guns.duals(parent, skin: Color3)
		local node = Node.new(parent)
		local grip = V(0,-.071,.074)
		local parts = {node=node, guns={}, barrels={}, gun_x={HALF,-HALF}, grip=grip, muzzles={}}
		for i,x in parts.gun_x do
			local gun = group(node,V(x,0,0))
			local body = Node.new(gun)
			parts.guns[i],parts.barrels[i] = gun,body
			receiver(body,.124,.091,.143,.013,0,STEEL)
			panel(body,.069,.154,.078,-.069,.082,WOOD,-.46,"wood")
			panel(body,.076,.031,.083,-.129,.111,DARK,-.46)
			panel(body,.061,.055,.166,-.016,-.146,WOOD,0,"wood")
			panel(body,.023,.014,.101,-.071,-.001,BLACK)
			panel(body,.02,.044,.014,-.049,-.045,BLACK)
			pin(body,.129,.013,.024,GOLD)
			for _,side in {-1,1} do
				for j=0,3 do
					local tube = box(body,V(.056,.023,.267),V(side*.03,.042,-.203),DARK)
					tube.cf *= rotZ(j*math.pi/4)
				end
				box(body,V(.041,.041,.005),V(side*.03,.042,-.338),BLACK)
			end
			panel(body,.127,.013,.034,.071,-.29,BRASS,0,"accent")
			panel(body,.012,.014,.219,.069,-.182,STEEL)
			local hand = Guns.hand(gun,grip,skin,"trigger",.032,-.049)
			if i==1 then parts.right_hand=hand else parts.left_hand=hand end
			parts.muzzles[i]=V(x,.042,-.342)
		end
		parts.left_rest,parts.right_rest = grip-V(HALF,0,0),grip+V(HALF,0,0)
		parts.muzzle = parts.muzzles[1]
		return parts
	end

	function Guns.doublebarrel(parent, skin: Color3)
		local node = Node.new(parent)
		box(node, V(0.1, 0.1, 0.15), V(0, 0.006, 0.035), SILVER)
		box(node, V(0.104, 0.056, 0.105), V(0, 0.0, 0.035), DARK, "trim")
		for _, z in { 0.012, 0.058 } do
			turn(box(node, V(0.109, 0.016, 0.016), V(0, 0, z), BRASS, "accent"), rotX(0.785))
		end
		-- стволы с цевьём переламываются вокруг оси под коробкой
		local barrels = group(node, V(0, -0.035, -0.035))
		for _, x in { -0.025, 0.025 } do
			for _,z in {-.485,-.455,-.321} do box(barrels,V(.049,.049,.015),V(x,.058,z),DARK,"trim") end
 box(barrels, V(0.044, 0.044, 0.54), V(x, 0.058, -0.27), STEEL)
			box(barrels, V(0.052, 0.052, 0.022), V(x, 0.058, -0.53), GOLD, "accent")
			box(barrels, V(0.028, 0.028, 0.004), V(x, 0.058, -0.543), BLACK)
			box(barrels, V(0.03, 0.03, 0.008), V(x, 0.058, 0.002), BRASS, "shell")
		end
		box(barrels, V(0.018, 0.012, 0.52), V(0, 0.087, -0.27), DARK)
		box(barrels, V(0.012, 0.016, 0.012), V(0, 0.099, -0.52), GOLD, "accent")
		box(barrels, V(0.098, 0.06, 0.22), V(0, 0.012, -0.15), WOOD, "wood")
		for _, x in { -0.022, 0.022 } do
			turn(box(node, V(0.01, 0.026, 0.014), V(x, 0.056, 0.095), DARK), rotX(0.4))
		end
		local neck = turn(box(node, V(0.066, 0.085, 0.14), V(0, -0.038, 0.16), WOOD, "wood"), rotX(-0.28))
		local butt = turn(box(node, V(0.074, 0.14, 0.2), V(0, -0.088, 0.31), WOOD, "wood"), rotX(-0.1))
		box(node, V(0.018, 0.012, 0.09), V(0, -0.07, 0.07), DARK)
		box(node, V(0.012, 0.034, 0.012), V(0, -0.05, 0.075), GOLD, "accent")
		panel(butt,.08,.146,.019,0,.096,DARK)
		panel(butt,.077,.081,.138,.005,.006,art.walnut)
		panel(butt,.06,.016,.132,.068,.003,art.bronze)
		pin(butt,.081,.01,.056,BRASS)
		panel(node,.017,.031,.013,-.056,.032,STEEL,.34)
		panel(node,.017,.031,.013,-.056,.057,STEEL,.34)
		panel(node,.02,.035,.013,-.058,-.009,DARK)
		panel(node,.02,.013,.046,-.07,.008,DARK)
		for i=0,4 do panel(barrels,.101,.031,.009,.01,-.222+i*.033,art.walnut,.32) end
		panel(barrels,.101,.012,.179,-.014,-.151,DARK)
		panel(barrels,.105,.054,.022,.057,-.484,BLACK)
		local shells = group(node, Vector3.zero)
		for _, x in { -0.025, 0.025 } do
			box(shells, V(0.038, 0.038, 0.085), V(x, 0, 0), RED, "shell")
			box(shells, V(0.042, 0.042, 0.022), V(x, 0, 0.05), BRASS, "shell")
		end
		shells.visible = false
		return done({ barrels = barrels, barrels_pos = barrels.cf.Position, shells = shells, stock = { neck, butt },
			muzzle = V(0, 0.022, -0.6), port = V(0, 0.05, 0.05), left_rest = V(0, -0.066, -0.19),
			barrel = barrels.children[1] },
			node, skin, { left = { "under", 0.052, 0.043 }, right = { "trigger", 0.033, -0.066 } })
	end

	function Guns.autoshotgun(parent, skin: Color3)
		local node = Node.new(parent)
		-- AA-12: continuous polymer shell, raised sight towers and drum feed.
		local body = C(.19,.21,.205)
		receiver(node,.114,.15,.46,.012,.002,body)
		panel(node,.112,.129,.245,.01,-.317,body)
		panel(node,.102,.018,.624,.086,-.111,DARK)
		panel(node,.118,.016,.363,-.032,-.24,BLACK)
		panel(node,.117,.037,.113,.029,.036,art.iron)
		for _,z in {-.4,.165} do
			panel(node,.039,.061,.043,.115,z,BLACK)
			for _,side in {-1,1} do box(node,V(.01,.026,.026),V(.018*side,.151,z),STEEL) end
		end
		panel(node,.065,.049,.097,.119,-.02,DARK)
		local barrel = panel(node,.067,.067,.108,.028,-.483,STEEL)
		local nose = {panel(node,.078,.078,.028,.028,-.524,BLACK)}
		for j=0,6 do panel(node,.117,.033,.011,.033,-.409+.027*j,DARK,.24) end
		local stock = panel(node,.109,.147,.207,.01,.329,body)
		local plate = panel(node,.115,.161,.026,.008,.439,BLACK)
		pistol_grip(node,V(0,-.118,.155),BLACK)
		-- The reload drives mag.cf. Keep the drum axis along the bore even during reloads.
		local mag = group(node, V(0, -0.164, -0.055))
		local drum = turn(group(mag, Vector3.zero), rotY(math.pi/2))
		for i=0,3 do
			turn(box(drum,V(.109,.181,.076),Vector3.zero,BLACK),rotX(i*math.pi/4))
			turn(box(drum,V(.118,.142,.06),Vector3.zero,STEEL),rotX(i*math.pi/4))
		end
		turn(box(drum,V(.129,.058,.058),Vector3.zero,DARK),rotX(.785))
		box(drum,V(.132,.031,.031),Vector3.zero,art.copper,"accent")
		box(node,V(.079,.04,.18),V(0,-.031,-.289),BLACK,"mod")
		box(node,V(.046,.046,.15),V(0,-.033,-.44),STEEL)
		box(stock,V(.111,.029,.153),V(0,.054,.002),DARK,"mod")
		box(mag, V(.075,.056,.084), V(0,.093,0), body)
		panel(node,.09,.06,.048,.028,-.405,DARK)
		panel(node,.112,.053,.095,-.032,.137,art.carbon)
		panel(stock,.112,.046,.149,-.009,0,art.iron)
		panel(stock,.114,.012,.096,-.01,.018,BLACK)
		panel(node,.113,.009,.227,-.035,-.044,BLACK)
		for j=0,5 do
			local a=j*math.pi/3
			pin(drum,.123,.051*math.sin(a),.051*math.cos(a),BLACK)
		end
		pin(node,.114,.014,.161)
		pin(node,.114,.014,-.151)
		return done({ mag = mag, drum = drum, mag_size_block = V(.181,.181,.132), barrel = barrel, nose = nose, stock = { stock, plate },
			port = V(0.065, 0.04, 0.0), muzzle = V(0, 0.028, -0.55), handle_pos = V(-0.066, 0.05, 0.0),
			left_rest = V(0, -0.106, -0.28) },
			node, skin, { left = { "under", 0.042, 0.047 }, right = { "trigger", 0.026, -0.04 } })
	end

	-- Тяжёлое -----------------------------------------------------------------

	function Guns.minigun(parent, skin: Color3)
		local node = Node.new(parent)
		box(node, V(0.15, 0.15, 0.24), V(0, 0, 0.04), STEEL)
		box(node, V(0.162, 0.091, 0.2), V(0, 0, 0.04), art.bronze, "accent")
		vents(node, 0.166, 0, -0.025, 0.035, 0.039, 5)
		box(node, V(0.12, 0.12, 0.06), V(0, 0, 0.19), DARK)
		box(node, V(0.11, 0.11, 0.05), V(0, 0, -0.1), DARK, "mod")
		-- блок стволов крутится целиком
		local spin = group(node, V(0, 0, -0.12))
		box(spin, V(0.036, 0.036, 0.52), V(0, 0, -0.26), DARK)
		for i = 0, 5 do
			local a = math.pi * 2 * i / 6
			local at = V(math.cos(a) * 0.056, math.sin(a) * 0.056, -0.3)
			turn(box(spin, V(0.03, 0.03, 0.6), at, art.iron), rotZ(a))
			turn(box(spin, V(0.02, 0.02, 0.004), at + V(0, 0, -0.302), BLACK), rotZ(a))
		end
		for _, z in { -0.2, -0.54 } do
			box(spin, V(0.15, 0.15, 0.024), V(0, 0, z), DARK, "accent")
			turn(box(spin, V(0.15, 0.15, 0.022), V(0, 0, z), DARK, "accent"), rotZ(0.785))
		end
		box(node, V(0.03, 0.03, 0.19), V(0, 0.14, -0.01), BLACK, "wood")
		for _, z in { -0.09, 0.075 } do
			box(node, V(0.026, 0.068, 0.026), V(0, 0.105, z), DARK)
		end
		turn(box(node, V(0.05, 0.11, 0.055), V(0, -0.115, 0.14), BLACK, "wood"), rotX(-0.2))
		box(node, V(0.018, 0.012, 0.08), V(0, -0.098, 0.07), DARK)
		box(node, V(0.012, 0.16, 0.012), V(0, 0.15, 0.11), DARK)
		for _, x in { -0.028, 0.028 } do
			box(node, V(0.007, 0.052, 0.01), V(x, 0.262, 0.11), DARK)
		end
		for _, y in { 0.234, 0.29 } do
			box(node, V(0.063, 0.007, 0.01), V(0, y, 0.11), DARK)
		end
		neon(node, V(0.004, 0.004, 0.004), V(0, 0.262, 0.11), RED)
		box(node,V(.093,.055,.14),V(-.084,-.057,.024),art.carbon)
		local mag = group(node, V(-0.135, -0.11, 0.02))
		box(mag, V(0.11, 0.16, 0.18), Vector3.zero, art.sage, "mod")
		box(mag, V(0.118, 0.028, 0.188), V(0, 0.03, 0), art.bronze, "accent")
		box(mag, V(0.09, 0.02, 0.15), V(0, 0.09, 0), DARK)
		panel(node,.17,.016,.219,.054,.041,art.carbon)
		panel(node,.17,.016,.219,-.054,.041,art.carbon)
		panel(node,.172,.12,.026,0,-.067,BLACK)
		panel(node,.172,.12,.026,0,.148,BLACK)
		panel(node,.108,.023,.193,-.082,.031,art.carbon)
		panel(node,.064,.092,.032,.09,.11,art.carbon)
		panel(mag,.118,.023,.187,-.075,0,BLACK)
		for _,z in {-.065,.065} do panel(mag,.12,.131,.013,0,z,art.carbon) end
		for _,z in {-.49,-.19} do
			panel(spin,.135,.135,.02,0,z,art.iron)
			turn(box(spin,V(.135,.135,.019),V(0,0,z),art.iron),rotZ(.785))
		end
		local belt = group(node, V(-0.11, -0.02, 0.02))
		for i = 0, 3 do
			box(belt, V(0.028, 0.02, 0.09), V(0.008 * i, -0.012 + 0.019 * i, 0), BRASS, "shell")
		end
		-- выдвижной щит: прозрачная пластина перед стрелком, ниже линии прицела, чтобы не закрывать обзор
		local guard = group(node, V(-0.1, -0.1, -0.56))
		local GLOW, EDGE = C(0.3, 0.85, 1.0), C(0.09, 0.1, 0.13)
		local pane = box(guard, V(0.66, 0.5, 0.008), Vector3.zero, GLOW, "guard")
		pane.material, pane.alpha = Enum.Material.Neon, 0.8
		for _, side in { -1, 1 } do
			box(guard, V(0.7, 0.024, 0.024), V(0, 0.25 * side, 0), EDGE, "guard")
			box(guard, V(0.024, 0.5, 0.024), V(0.34 * side, 0, 0), EDGE, "guard")
			local bar = box(guard, V(0.66, 0.008, 0.01), V(0, 0.084 * side, 0), GLOW, "guard")
			bar.material, bar.alpha = Enum.Material.Neon, 0.5
		end
		guard.visible = false
		return done({ guard = guard, spin = spin, spin_pos = spin.cf.Position, belt = belt, mag = mag, mag_size_block = V(0.11, 0.16, 0.18), port = V(0.085, 0.01, 0.02),
			muzzle = V(0, 0, -0.73), handle_pos = V(0.085, 0.03, 0.08), left_rest = V(0, 0.14, -0.01),
			ext = { at = V(0, -0.105, 0), size = V(0.1, 0.06, 0.17) } },
			node, skin, { left = { "grip", 0.018, -0.02 }, right = { "trigger", 0.028, -0.045 } })
	end

	function Guns.rpg(parent, skin: Color3)
		local node = Node.new(parent)
		box(node, V(0.085, 0.085, 0.7), V(0, 0, 0.0), art.sage)
		box(node, V(0.102, 0.102, 0.22), V(0, 0, 0.02), WOOD, "wood")
		turn(box(node, V(0.087, 0.087, 0.18), V(0, 0, 0.02), WOOD, "wood"), rotZ(0.785))
		turn(box(node, V(0.074, 0.074, 0.24), V(0, 0, -0.216), art.sage), rotZ(0.785))
		for _, z in { -0.075, 0.115 } do
			box(node, V(0.108, 0.108, 0.02), V(0, 0, z), DARK, "accent")
		end
		box(node, V(0.112, 0.112, 0.1), V(0, 0, 0.38), art.sage)
		box(node, V(0.145, 0.145, 0.06), V(0, 0, 0.455), DARK)
		box(node, V(0.1, 0.1, 0.004), V(0, 0, 0.488), BLACK)
		box(node, V(0.096, 0.096, 0.03), V(0, 0, -0.35), DARK, "accent")
		turn(box(node, V(0.045, 0.1, 0.05), V(0, -0.09, 0.05), BLACK, "wood"), rotX(-0.2))
		box(node, V(0.042, 0.1, 0.045), V(0, -0.09, -0.17), BLACK, "wood")
		box(node, V(0.018, 0.012, 0.09), V(0, -0.07, -0.0), DARK)
		box(node, V(0.012, 0.07, 0.012), V(0, 0.075, -0.22), DARK)
		box(node, V(0.04, 0.02, 0.06), V(-0.064, 0.045, -0.06), DARK, "mod")
		for _, x in { -0.022, 0.022 } do
			box(node, V(0.006, 0.058, 0.01), V(-0.064 + x, 0.084, -0.06), DARK, "mod")
		end
		box(node, V(0.05, 0.006, 0.01), V(-0.064, 0.116, -0.06), DARK, "mod")
		neon(node, V(0.004, 0.004, 0.004), V(-0.064, 0.085, -0.056), RED)
		-- граната в стволе: после выстрела пропадает, на перезарядке вставляют новую
		local mag = group(node, V(0, 0, -0.36))
		box(mag, V(0.052, 0.052, 0.12), V(0, 0, -0.05), DARK)
		box(mag, V(0.11, 0.11, 0.14), V(0, 0, -0.17), art.sage, "mod")
		turn(box(mag, V(0.1, 0.1, 0.13), V(0, 0, -0.17), art.sage, "mod"), rotZ(0.785))
		box(mag, V(0.122, 0.122, 0.022), V(0, 0, -0.205), art.copper, "accent")
		box(mag, V(0.075, 0.075, 0.07), V(0, 0, -0.27), art.sage, "mod")
		box(mag, V(0.04, 0.04, 0.05), V(0, 0, -0.325), SILVER)
		panel(node,.098,.098,.071,0,.307,art.carbon)
		panel(node,.113,.113,.018,0,.375,art.iron)
		panel(node,.118,.118,.016,0,.428,BLACK)
		panel(node,.091,.022,.149,.007,.205,art.iron)
		panel(node,.105,.01,.159,.024,.021,art.bronze)
		for j=0,3 do panel(node,.106,.017,.007,-.009,-.038+j*.038,art.walnut,.18) end
		panel(node,.062,.025,.132,-.047,-.173,art.carbon)
		panel(node,.051,.016,.055,-.138,-.17,DARK)
		panel(mag,.074,.074,.019,0,-.089,art.iron)
		panel(mag,.085,.085,.023,0,-.246,art.carbon)
		panel(mag,.048,.048,.012,0,-.319,BLACK)
		return done({ mag = mag, mag_size_block = V(0.1, 0.1, 0.32), muzzle = V(0, 0, -0.72), back = V(0, 0, 0.52),
			ext = { at = V(0, 0, -0.03), size = V(0.058, 0.058, 0.03) },
			left_rest = V(0, -0.1, -0.17), right_rest = V(0, -0.1, 0.055) },
			node, skin, { left = { "grip", 0.023, -0.025 }, right = { "trigger", 0.025, -0.038 } })
	end

	function Guns.launcher(parent, skin: Color3)
		local node = Node.new(parent)
		local body = art.sage
		box(node, V(0.092, 0.092, 0.24), V(0, 0.02, -0.33), body)
		turn(box(node, V(.074,.074,.22), V(0, 0.02, -0.33), STEEL), rotZ(0.785))
		for j=0,3 do panel(node,.114,.012,.018,.036,-.398+j*.045,BLACK) end
		box(node, V(0.11, 0.11, 0.032), V(0, 0.02, -0.46), art.carbon, "accent")
		box(node, V(0.066, 0.066, 0.004), V(0, 0.02, -0.478), BLACK)
		box(node, V(0.09, 0.105, 0.17), V(0, 0.005, 0.085), body)
		box(node, V(0.032, 0.022, 0.4), V(0, 0.118, -0.06), DARK)
		box(node, V(0.012, 0.038, 0.012), V(0, 0.145, -0.24), DARK)
		for _, z in { -0.19, 0.02 } do
			box(node, V(0.026, 0.04, 0.03), V(0, 0.094, z), DARK)
		end
		turn(box(node, V(0.044, 0.1, 0.048), V(0, -0.075, -0.3), BLACK, "wood"), rotX(0.1))
		pistol_grip(node, V(0, -0.11, 0.14), BLACK)
		local rods = {
			box(node, V(0.022, 0.022, 0.2), V(0, 0.03, 0.26), STEEL),
			box(node, V(0.066, 0.14, 0.03), V(0, -0.012, 0.37), BLACK),
		}
		-- барабан на шесть гранат
		local drum = group(node, V(0, -0.005, -0.11))
		box(drum, V(0.17, 0.11, 0.17), Vector3.zero, STEEL)
		box(drum, V(0.11, 0.17, 0.17), Vector3.zero, STEEL)
		turn(box(drum, V(0.128, 0.128, 0.168), Vector3.zero, STEEL), rotZ(0.785))
		for i = 0, 5 do
			local a = math.pi * 2 * i / 6
			local at = V(math.cos(a) * 0.056, math.sin(a) * 0.056, -0.088)
			box(drum, V(0.038, 0.038, 0.012), at, GREEN, "shell")
			box(drum, V(0.014, 0.014, 0.01), at + V(0, 0, -0.009), GOLD, "shell")
		end
		panel(node,.103,.119,.036,.006,-.012,art.carbon)
		panel(node,.112,.122,.023,.005,-.21,art.carbon)
		panel(node,.089,.061,.086,.067,.067,art.carbon)
		panel(node,.095,.025,.101,.016,.078,BLACK)
		panel(node,.098,.009,.061,.016,.071,art.nickel)
		panel(node,.061,.086,.037,.006,.173,BLACK)
		panel(rods[1],.054,.037,.117,.009,-.03,art.carbon)
		panel(rods[2],.03,.019,.204,-.016,-.095,DARK,.28)
		for _,z in {-.064,.064} do
			panel(drum,.177,.118,.016,0,z,BLACK)
			panel(drum,.117,.177,.016,0,z,BLACK)
		end
		pin(node,.099,-.023,.135,art.bronze)
		pin(node,.099,-.023,.023,art.bronze)
		return done({ drum = drum, drum_pos = drum.cf.Position, mag = drum, mag_size_block = V(0.17, 0.17, 0.17), stock = rods, muzzle = V(0, 0.02, -0.52),
			left_rest = V(0, -0.085, -0.3), handle_pos = V(-0.06, 0.02, 0.08),
			ext = { at = V(0, 0, 0.1), size = V(0.15, 0.15, 0.05) } },
			node, skin, { left = { "grip", 0.024, -0.025 }, right = { "trigger", 0.025, -0.038 } })
	end

	function Guns.flamethrower(parent, skin: Color3)
		local node = Node.new(parent)
		receiver(node, 0.092, 0.1, 0.32, 0, 0.04, STEEL)
		box(node, V(0.052, 0.052, 0.34), V(0, 0.022, -0.29), STEEL)
		for i = 0, 3 do
			box(node, V(0.07, 0.07, 0.014), V(0, 0.022, -0.2 - i * 0.05), DARK, "accent")
		end
		box(node, V(0.084, 0.084, 0.06), V(0, 0.022, -0.47), art.carbon, "accent")
		box(node, V(0.05, 0.05, 0.004), V(0, 0.022, -0.502), BLACK)
		box(node, V(0.012, 0.012, 0.09), V(0, -0.04, -0.47), BRASS)
		panel(node,.066,.049,.015,-.023,-.445,art.iron)
		panel(node,.087,.087,.015,.022,-.487,art.copper)
		panel(node,.081,.081,.028,.022,-.402,art.carbon)
		panel(node,.077,.019,.174,-.014,-.267,BLACK)
		panel(node,.051,.018,.052,-.096,-.27,art.iron)
		panel(node,.076,.124,.026,-.036,.304,BLACK)
		panel(node,.069,.018,.116,-.071,.254,art.carbon,.43)
		local pilot = neon(node, V(0.02, 0.026, 0.02), V(0, -0.03, -0.518), C(1.0, 0.55, 0.1))
		box(node, V(0.04, 0.09, 0.044), V(0, -0.055, -0.27), BLACK, "wood")
		pistol_grip(node, V(0, -0.11, 0.15), BLACK)
		box(node, V(0.07, 0.08, 0.12), V(0, -0.012, 0.25), DARK, "mod")
		-- баллон сверху и сменный бак снизу
		box(node, V(0.066, 0.066, 0.22), V(0, 0.096, 0.08), art.copper, "accent")
		for _, z in { -0.045, 0.205 } do
			box(node, V(0.046, 0.046, 0.03), V(0, 0.096, z), SILVER)
		end
		local mag = group(node, V(0, -0.105, -0.04))
		box(mag, V(0.092, 0.092, 0.24), Vector3.zero, art.copper, "mod")
		turn(box(mag, V(0.09, 0.09, 0.238), Vector3.zero, art.copper, "mod"), rotZ(0.785))
		box(mag, V(0.104, 0.104, 0.03), V(0, 0, 0.06), GOLD, "accent")
		box(mag, V(0.06, 0.06, 0.03), V(0, 0, -0.13), SILVER)
		box(node, V(0.018, 0.018, 0.14), V(0.052, -0.04, -0.2), BLACK, "mod")
		turn(box(node, V(0.018, 0.09, 0.018), V(0.052, -0.066, -0.12), BLACK, "mod"), rotX(-0.5))
		panel(node,.072,.036,.201,.107,.081,art.carbon)
		for _,z in {.01,.15} do panel(node,.075,.081,.016,.092,z,BLACK) end
		for _,z in {-.096,.095} do panel(mag,.104,.104,.019,0,z,art.carbon) end
		panel(mag,.098,.016,.097,-.008,-.028,art.walnut)
		pin(node,.102,-.028,.116,art.bronze)
		return done({ pilot = pilot, mag = mag, mag_size_block = V(0.092, 0.092, 0.26), muzzle = V(0, 0.022, -0.52),
			left_rest = V(0, -0.062, -0.27), ext = { at = V(0, 0, -0.17), size = V(0.08, 0.08, 0.07) } },
			node, skin, { left = { "grip", 0.022, -0.022 }, right = { "trigger", 0.025, -0.038 } })
	end

	function Guns.railgun(parent, skin: Color3)
		local node = Node.new(parent)
		box(node, V(0.1, 0.12, 0.34), V(0, 0, 0.04), art.nickel, "mod")
		box(node, V(0.106, 0.03, 0.3), V(0, 0.02, 0.04), DARK, "accent")
		for i = 0, 2 do
			turn(box(node, V(0.111, 0.055, 0.021), V(0, 0.009, 0.035 + i * 0.052), STEEL, "mod"), rotX(-0.5))
		end
		local coils = {}
		for _,side in {-1,1} do
			local y = .017 + side*.047
			box(node,V(.043,.027,.644),V(0,y,-.452),art.carbon,"mod")
			box(node,V(.029,.008,.648),V(0,y+side*.017,-.454),art.nickel,"trim")
			neon(node,V(.021,.004,.604),V(0,y-side*.015,-.432),CYAN)
			box(node,V(.069,.048,.077),V(0,y,-.749),art.iron,"mod")
			box(node,V(.072,.009,.05),V(0,y,-.752),art.copper,"accent")
		end
		for i = 0,4 do
			local z = -.209 - i*.109
			for _, side in {-1,1} do
				local shell = box(node,V(.021,.129,.054),V(side*.032,.017,z),art.iron,"mod")
				shell.cf *= rotX(-.15)
				box(shell,V(.006,.111,.032),V(.013*side,0,0),art.copper,"accent")
				table.insert(coils,neon(shell,V(.005,.084,.014),V(.018*side,0,0),C(.1,.3,.36)))
			end
		end
		local core = neon(node,V(.016,.016,.646),V(0,.017,-.456),C(.1,.3,.36))
		box(node, V(0.04, 0.016, 0.09), V(0, 0.083, 0.02), DARK)
		for _, x in { -0.019, 0.019 } do
			box(node, V(0.007, 0.046, 0.012), V(x, 0.112, 0.06), DARK)
		end
		neon(node, V(0.026, 0.004, 0.004), V(0, 0.094, 0.067), CYAN)
		local stock = box(node, V(0.078, 0.11, 0.2), V(0, -0.02, 0.31), art.nickel, "mod")
		local plate = box(node, V(0.084, 0.15, 0.028), V(0, -0.03, 0.42), DARK)
		pistol_grip(node, V(0, -0.11, 0.155), DARK)
		local mag = group(node, V(0, -0.105, -0.05))
		box(mag, V(0.084, 0.09, 0.13), Vector3.zero, DARK)
		neon(mag, V(0.088, 0.016, 0.09), V(0, -0.01, 0), CYAN)
		panel(node,.102,.018,.32,-.051,.042,art.carbon)
		panel(node,.095,.017,.28,.059,.044,art.iron)
		panel(node,.109,.047,.069,-.006,-.09,art.carbon)
		panel(node,.112,.009,.04,-.005,-.09,CYAN,0,"glass")
		panel(stock,.083,.061,.163,0,0,art.carbon)
		panel(stock,.087,.011,.115,.008,-.01,art.iron)
		panel(stock,.057,.032,.128,.055,.015,art.carbon)
		panel(node,.075,.132,.029,.017,-.157,art.carbon)
		panel(node,.059,.064,.04,.019,-.12,BLACK)
		panel(mag,.09,.018,.135,-.042,0,art.iron)
		pin(node,.107,-.027,.149)
		return done({ coils = coils, core = core, mag = mag, mag_size_block = V(0.084, 0.09, 0.13), stock = { stock, plate },
			muzzle = V(0, 0.017, -0.79), handle_pos = V(-0.06, 0.02, 0.06), left_rest = V(0, -0.072, -0.26),
			ext = { at = V(0, -0.06, 0), size = V(0.08, 0.04, 0.12) } },
			node, skin, { left = { "under", 0.018, 0.028 }, right = { "trigger", 0.025, -0.038 } })
	end

	-- Лук, арбалет и катана -----------------------------------------------------

	local BOW_TIP = V(0, 0.39, 0.1)

	function Guns.bow(parent, skin: Color3)
		local node = Node.new(parent)
		box(node, V(0.046, 0.13, 0.052), Vector3.zero, DARK, "wood")
		for _, s in { -1, 1 } do
			panel(node,.045,.112,.014,.235*s,.044,art.bronze,.38*s)
			panel(node,.054,.047,.051,.178*s,.028,art.carbon,.29*s)
			panel(node,.058,.018,.036,.178*s,.029,art.sand,.29*s)
			pin(node,.06,.178*s,.029,BLACK)
			panel(node,.037,.021,.036,.31*s,.077,art.iron,.28*s)
			panel(node,.036,.032,.031,.389*s,.101,art.carbon,.28*s)
			pin(node,.04,.39*s,.101,BRASS)
			turn(box(node, V(0.042, 0.146, 0.044), V(0, 0.122 * s, 0.012), WOOD, "wood"), rotX(0.18 * s))
			turn(box(node, V(0.042, 0.116, 0.024), V(0, 0.105 * s, -0.009), STEEL), rotX(0.36 * s))
			turn(box(node, V(0.052, 0.024, 0.024), V(0, 0.124 * s, 0.004), BRASS, "accent"), rotX(0.785))
			turn(box(node, V(0.036, 0.144, 0.035), V(0, 0.243 * s, 0.05), art.carbon, "wood"), rotX(0.38 * s))
			turn(box(node, V(0.028, 0.12, 0.028), V(0, 0.34 * s, 0.089), art.carbon, "wood"), rotX(0.28 * s))
			turn(box(node, V(0.022, 0.06, 0.02), V(0, 0.405 * s, 0.092), GOLD, "accent"), rotX(-0.38 * s))
			box(node, V(0.048, 0.02, 0.054), V(0, 0.07 * s, 0.002), GOLD, "accent")
		end
		local strings = { neon(node, V(0.006, 0.006, 0.4), Vector3.zero, C(0.85, 0.85, 0.8)), neon(node, V(0.006, 0.006, 0.4), Vector3.zero, C(0.85, 0.85, 0.8)) }
		for _, string_part in strings do
			string_part.material = Enum.Material.SmoothPlastic
		end
		for i=-2,2 do panel(node,.049,.008,.054,.021*i,0,art.iron,.1) end
		local arrow = group(node, V(0.026, 0, 0.1))
 neon(arrow,V(.034,.034,.032),V(0,0,-.012),ORANGE)
 neon(arrow,V(.031,.031,.023),V(0,0,-.468),ORANGE)
		box(arrow, V(.023,.023,.52), V(0, 0, -0.25), C(0.72, 0.55, 0.32), "shell")
		local head = turn(box(arrow, V(.033,.033,.052), V(0, 0, -0.525), SILVER, "shell"), rotZ(0.785))
		box(arrow, V(0.004, 0.05, 0.085), V(0, 0, -0.04), RED, "shell")
		box(arrow, V(0.05, 0.004, 0.085), V(0, 0, -0.04), RED, "shell")
		panel(arrow,.026,.026,.029,0,-.559,STEEL)
		panel(arrow,.012,.012,.021,0,-.581,SILVER)
		panel(arrow,.027,.027,.016,0,-.494,DARK)
		local glow = neon(arrow, V(0.034, 0.034, 0.06), V(0, 0, -0.525), ORANGE)
		glow.alpha = 1
		local parts = done({ strings = strings, string_tip = BOW_TIP, arrow = arrow, head = head, glow = glow,
			muzzle = V(0.026, 0, -0.45), left_rest = Vector3.zero, right_rest = V(0.026, 0, 0.1) },
			node, skin, { left = { "grip", 0.024, -0.026 }, right = { "fist" } })
		Guns.string(parts, 0)
		return parts
	end

	-- тетива идёт от концов плеч к хвосту стрелы
	local function segment(node, from: Vector3, to: Vector3)
		local length = (to - from).Magnitude
		node.size = V(node.size.X, node.size.Y, length)
		local back = (from - to).Unit
		local right = (if math.abs(back.Y) > 0.99 then Vector3.xAxis else Vector3.yAxis):Cross(back).Unit
		node.cf = CFrame.fromMatrix((from + to) / 2, right, back:Cross(right), back)
	end

	-- pull 0..1: насколько натянута тетива (лук) или взведена (арбалет)
	function Guns.string(parts, pull: number)
		if parts.strings == nil then
			return
		end
		if parts.cocked then
			local nock = V(0, 0.048, parts.loose + (parts.cocked - parts.loose) * pull)
			segment(parts.strings[1], parts.string_tip, nock)
			segment(parts.strings[2], V(-parts.string_tip.X, parts.string_tip.Y, parts.string_tip.Z), nock)
			return
		end
		local z = 0.1 + 0.34 * pull
		local nock = V(0, 0, z)
		segment(parts.strings[1], parts.string_tip, nock)
		segment(parts.strings[2], V(0, -parts.string_tip.Y, parts.string_tip.Z), nock)
		parts.arrow.cf = CFrame.new(0.026, 0, z)
		parts.right_rest = V(0.026, 0, z + 0.012)
	end

	function Guns.crossbow(parent, skin: Color3)
		local node = Node.new(parent)
		box(node, V(0.062, 0.08, 0.5), V(0, -0.012, -0.02), WOOD, "wood")
		box(node, V(0.068, 0.03, 0.37), V(0, -0.026, -0.045), STEEL)
		for i=0,4 do panel(node,.072,.009,.029,-.026,-.175+i*.046,art.rubber) end
		local butt = turn(box(node, V(0.066, 0.13, 0.15), V(0, -0.046, 0.3), WOOD, "wood"), rotX(-0.08))
		box(node, V(0.032, 0.02, 0.44), V(0, 0.036, -0.08), DARK)
		for _, s in { -1, 1 } do
			turn(box(node, V(0.153, 0.034, 0.038), V(0.074 * s, 0.022, -0.305), STEEL), rotY(-0.16 * s))
			turn(box(node, V(0.132, 0.028, 0.03), V(0.19 * s, 0.022, -0.27), STEEL), rotY(-0.46 * s))
			box(node, V(0.028, 0.036, 0.036), V(0.246 * s, 0.022, -0.24), art.bronze, "accent")
		end
		box(node, V(.032,.024,.066), V(0,.01,-.347), DARK)
		box(node, V(0.068, 0.05, 0.035), V(0, 0.01, -0.315), DARK, "accent")
		panel(butt,.073,.139,.021,-.001,.076,BLACK)
		panel(butt,.07,.07,.111,-.002,0,art.walnut)
		panel(butt,.06,.027,.113,.063,-.018,art.carbon)
		panel(node,.071,.061,.092,-.019,.2,art.carbon,.19)
		panel(node,.076,.019,.168,.006,.064,art.bronze)
		panel(node,.079,.011,.078,.006,.078,DARK)
		panel(node,.075,.027,.16,.012,-.154,art.carbon)
		panel(node,.077,.008,.112,.012,-.153,art.iron)
		panel(node,.081,.077,.037,-.004,-.234,art.carbon)
		panel(node,.08,.063,.029,.008,-.29,DARK)
		pin(butt,.075,.009,.024,BRASS)
		pin(node,.076,-.023,.14,BLACK)
		for _,side in {-1,1} do
			local joint=V(.142*side,.022,-.293)
			box(node,V(.035,.044,.039),joint,DARK)
			box(node,V(.014,.048,.014),joint,BRASS)
		end
		local strings = { box(node, V(0.006, 0.006, 0.26), Vector3.zero, WHITE, "glass"), box(node, V(0.006, 0.006, 0.26), Vector3.zero, WHITE, "glass") }
		for _, z in { 0.045, 0.14 } do
			box(node, V(0.03, 0.045, 0.02), V(0, 0.064, z), DARK)
		end
		for _, x in { -0.017, 0.017 } do
			box(node, V(0.008, 0.028, 0.012), V(x, 0.098, 0.13), DARK, "mod")
		end
		box(node, V(0.005, 0.04, 0.005), V(0, 0.076, -0.19), DARK)
		neon(node, V(0.006, 0.006, 0.006), V(0, 0.096, -0.19), GREEN)
		pistol_grip(node, V(0, -0.11, 0.15), BLACK)
		local mag = group(node, V(0, 0.056, -0.17))
 neon(mag,V(.029,.029,.026),V(0,0,.14),C(.34,.7,.76))
 neon(mag,V(.028,.028,.021),V(0,0,-.126),C(.34,.7,.76))
		box(mag, V(.021,.021,.3), Vector3.zero, C(0.72, 0.55, 0.32), "shell")
		turn(box(mag, V(.042,.042,.058), V(0, 0, -0.165), SILVER, "shell"), rotZ(0.785))
		box(mag, V(0.004, 0.036, 0.06), V(0, 0, 0.12), C(.34,.7,.76), "shell")
		box(mag, V(0.036, 0.004, 0.06), V(0, 0, 0.12), C(.34,.7,.76), "shell")
		local parts = done({ strings = strings, string_tip = V(0.246, 0.034, -0.238), cocked = -0.01, loose = -0.245,
			mag = mag, mag_size_block = V(0.02, 0.02, 0.3), stock = { butt }, muzzle = V(0, 0.056, -0.37),
			ext = { at = V(0, 0, 0.08), size = V(0.02, 0.02, 0.04) },
			left_rest = V(0, -0.078, -0.15) },
			node, skin, { left = { "under", 0.031, 0.026 }, right = { "trigger", 0.025, -0.038 } })
		Guns.string(parts, 1)
		return parts
	end

	function Guns.katana(parent, skin: Color3)
		local node = Node.new(parent)
		-- Black lacquer, woven grip and a continuous crimson cutting edge.
		box(node,V(.033,.039,.249),V(0,0,.055),BLACK,"wood")
		for i = 0,7 do
			local z = -.047 + i*.029
			turn(box(node,V(.035,.015,.015),V(0,0,z),art.copper,"accent"),rotX(.785))
			for _, side in {-1,1} do
				turn(box(node,V(.005,.046,.008),V(.019*side,0,z+.009),art.carbon,"mod"),rotX(side*.5))
			end
		end
		panel(node,.045,.049,.021,0,.19,art.iron)
		panel(node,.046,.05,.006,0,.179,RED)
		panel(node,.046,.054,.014,0,-.066,art.bronze)
		for i = 0,7 do
			local theta = i*math.pi/4
			local guard = box(node,V(.051,.012,.017),V(0,0,-.082),BLACK,"mod")
			guard.cf *= rotZ(theta) * CFrame.new(0,.056,0)
			if i%2 == 0 then
				local spoke = box(node,V(.012,.05,.014),V(0,0,-.082),art.iron,"mod")
				spoke.cf *= rotZ(theta) * CFrame.new(0,.026,0)
			end
		end
		panel(node,.026,.046,.039,0,-.11,art.bronze)
		local function curve(t)
			return V(0,.072*t*t,-.129-.727*t)
		end
		for i = 1,12 do
			local a,b = curve((i-1)/12),curve(i/12)
			local width = if i == 12 then .013 elseif i == 11 then .026 else .041-.0009*i
			local length = (b-a).Magnitude
			local pose = CFrame.lookAt((a+b)*.5,b)
			local steel = box(node,V(.012,width,length),Vector3.zero,C(.08,.035,.055),"mod")
			steel.cf = pose
			local fuller = box(node,V(.014,width*.25,length),Vector3.zero,C(.48,.012,.037),"accent")
			fuller.cf = pose*CFrame.new(0,-width*.12,0)
			local edge = neon(node,V(.01,.004,length+.0002),Vector3.zero,C(1,.018,.036))
			edge.cf = pose*CFrame.new(0,-width*.5,0)
		end
		return done({ muzzle = V(0, 0.05, -0.84), tip = V(0, 0.06, -0.85), hilt = V(0, 0, -0.2), left_rest = V(0, 0, 0.13),
			right_rest = V(0, 0, -0.02) },
			node, skin, { left = { "grip", 0.018, -0.02 }, right = { "grip", 0.018, -0.02 } })
	end

	-- Где держат, куда целятся и как отдают -----------------------------------------

	local function places(table_of, list)
		for id, value in list do
			table_of[id] = value
		end
	end

	Guns.AKIMBO = { duals = true, uzis = true }
	places(Guns.REST, {
		ak = V(0.26, 0.31, -0.24), burst = V(0.26, 0.31, -0.25), vector = V(0.24, 0.34, -0.26), duals = V(0.0, 0.46, -0.55),
		uzis = V(0.0, 0.43, -0.53), doublebarrel = V(0.24, 0.31, -0.2), autoshotgun = V(0.25, 0.3, -0.22),
		minigun = V(0.27, 0.16, -0.3), rpg = V(0.315, 0.535, -0.09), launcher = V(0.26, 0.29, -0.23),
		flamethrower = V(0.26, 0.24, -0.24), railgun = V(0.26, 0.3, -0.25), bow = V(0.2, 0.5, -0.56),
		crossbow = V(0.25, 0.32, -0.25), katana = V(0.2, 0.2, -0.3),
	})
	places(Guns.AIMED, {
		ak = V(0.2, 0.46, -0.3), burst = V(0.2, 0.44, -0.3), vector = V(0.19, 0.47, -0.32), duals = V(0.0, 0.57, -0.55),
		uzis = V(0.0, 0.54, -0.53), doublebarrel = V(0.19, 0.46, -0.26), autoshotgun = V(0.2, 0.44, -0.27),
		minigun = V(0.24, 0.27, -0.33), rpg = V(0.29, 0.57, -0.11), launcher = V(0.2, 0.44, -0.28),
		flamethrower = V(0.22, 0.34, -0.28), railgun = V(0.2, 0.45, -0.3), bow = V(0.2, 0.55, -0.56),
		crossbow = V(0.19, 0.47, -0.3), katana = V(0.2, 0.3, -0.3),
	})
	places(Guns.SIGHTS, {
		ak = { iron = V(0, 0.112, -0.14), optic = V(0, 0.125, 0.01), near = 0.36, far = 0.3 },
		burst = { iron = V(0, 0.155, 0.11), optic = V(0, 0.18, 0.0), near = 0.26, far = 0.3 },
		vector = { iron = V(0, 0.122, 0.1), optic = V(0, 0.132, -0.04), near = 0.26, far = 0.3 },
		duals = { iron = V(0, 0.13, 0), optic = V(0, 0.13, 0), near = 0.56, far = 0.56 },
		uzis = { iron = V(0, 0.14, 0), optic = V(0, 0.14, 0), near = 0.56, far = 0.56 },
		doublebarrel = { iron = V(0, 0.092, -0.3), optic = V(0, 0.092, -0.3), near = 0.72, far = 0.72 },
		autoshotgun = { iron = V(0, 0.158, 0.1), optic = V(0, 0.182, -0.04), near = 0.28, far = 0.32 },
		minigun = { iron = V(0, 0.262, 0.11), optic = V(0, 0.262, 0.11), near = 0.42, far = 0.42 },
		rpg = { iron = V(-0.064, 0.085, -0.06), optic = V(-0.064, 0.085, -0.06), near = 0.2, far = 0.2 },
		launcher = { iron = V(0, 0.16, 0.02), optic = V(0, 0.162, -0.02), near = 0.3, far = 0.32 },
		flamethrower = { iron = V(0, 0.16, 0), optic = V(0, 0.16, 0), near = 0.45, far = 0.45 },
		railgun = { iron = V(0, 0.115, 0.02), optic = V(0, 0.148, -0.02), near = 0.28, far = 0.3 },
		bow = { iron = V(0.1, 0.13, 0), optic = V(0.1, 0.13, 0), near = 0.62, far = 0.62 },
		crossbow = { iron = V(0, 0.098, 0.1), optic = V(0, 0.1265, 0.05), near = 0.3, far = 0.3 },
		katana = { iron = V(0, 0.05, 0), optic = V(0, 0.05, 0), near = 0.4, far = 0.4 },
	})
	places(Guns.BODY_KICK, {
		ak = 1.5, burst = 0.9, vector = 0.45, duals = 0.9, uzis = 0.5, doublebarrel = 3.4, autoshotgun = 1.9, minigun = 0.55,
		rpg = 3.6, launcher = 2.4, flamethrower = 0.15, railgun = 3.2, bow = 0.6, crossbow = 1.2, katana = 0.0,
	})
	places(ANCHORS, {
		ak = { top = V(0, 0.083, 0.03), tip = V(0, 0.022, -0.782), grip = V(0, -.040, -.3),
			stock = {.26,.5025,-.010,-.094,.076,.135} },
		burst = { top = V(0, 0.14, 0.02), tip = V(0, 0.02, -0.727), grip = V(0, -.046, -.27),
			stock = {.22,.4775,.014,-.086,.075,.145} },
		vector = { top = V(0, 0.089, -0.02), tip = V(0,.042,-.421), grip = V(0,-.0675,-.252), stock = {.16,.43,.026,-.084,.07,.158} },
		autoshotgun = { top = V(0, 0.1435, -0.02), tip = V(0, 0.028, -0.538), laser = V(-.075,.017,-.25),
			stock = {.23,.452,.053,-.037,.115,.161} },
		doublebarrel = { tip = V(0, 0.023, -0.580) },
		minigun = { top = V(0, 0.222, 0.13) },
		railgun = { top = V(0, 0.092, 0.02) },
		launcher = { top = V(0, 0.129, -0.02) },
		crossbow = { top = V(0, 0.0865, 0.09) },
		rpg = { laser = V(-0.07, -0.02, -0.26) },
	})
	-- перезарядка у новых стволов крутится теми же приёмами, что у старых
	FLOURISH.ak, FLOURISH.burst, FLOURISH.autoshotgun = FLOURISH.rifle, FLOURISH.rifle, FLOURISH.rifle
	FLOURISH.railgun, FLOURISH.flamethrower, FLOURISH.launcher = FLOURISH.rifle, FLOURISH.rifle, FLOURISH.rifle
	FLOURISH.vector = FLOURISH.smg
	FLOURISH.minigun = FLOURISH.lmg
	local rifle_toss, rifle_at = Guns.TOSS.rifle, Guns.DROP_AT.rifle
	for _, id in { "ak", "burst", "autoshotgun", "railgun", "flamethrower", "launcher", "minigun" } do
		Guns.TOSS[id], Guns.DROP_AT[id] = rifle_toss, rifle_at
	end
	Guns.TOSS.vector, Guns.DROP_AT.vector = Guns.TOSS.smg, Guns.DROP_AT.smg
	require(script.Parent.Firearms)(Guns, kit, done, group, pistol_grip)
end
