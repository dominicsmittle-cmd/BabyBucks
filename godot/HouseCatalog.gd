extends RefCounted

const GROUPS := ["Bedding","Floor","Furniture","Desk","Walls","Garden","Porch","Seating","Yard lights","Front path",
	"Camp gear","Keepsakes","Camp yard","More plants","Yard signs"]
const CHOICES_PER_GROUP := 5
const SLOT_COUNT := 16
const TACKLE_TIN := 51
# Prices are in cents. Keep product IDs and existing save slots stable.
const PRODUCTS := [
	["Patchwork Quilt",550,"#ba6858"],["Pine Camp Cot",1400,"#74958c"],["Striped Sleeping Roll",350,"#667eaf"],["Four-Poster Daybed",2700,"#b88470"],["Fern Platform Bed",2100,"#49775b"],
	["Braided Round Rug",550,"#d49a61"],["Blue Runner",350,"#628ab2"],["Chessboard Mat",450,"#d0bd90"],["Leaf Rug",700,"#71a25e"],["Starburst Carpet",950,"#a46f83"],
	["Orange Crate Shelf",450,"#c77d42"],["Reading Chair",950,"#bd6554"],["Woven Hamper",550,"#bc9365"],["Lockbox",850,"#646e8b"],["Mini Bookcase",1500,"#81614d"],
	["Mushroom Lamp",650,"#d98264"],["Tin Pencil Cup",200,"#7198a9"],["Desk Plant",400,"#6d9c62"],["Pocket Radio",1000,"#7ba1a7"],["Desktop Aquarium",1750,"#71bacc"],
	["Postcard String",250,"#c5906b"],["Wildflower Print",450,"#c27591"],["Moon Pennant",500,"#596485"],["Wooden Clock",800,"#ad7550"],["Stained Glass",1200,"#689c8f"],
	["Herb Pots",500,"#b87950"],["Raised Veggie Bed",1100,"#957f58"],["Sunflower Tub",750,"#e5ae4d"],["Berry Trellis",1300,"#8c597e"],["Little Apple Tree",2200,"#70a161"],
	["Striped Doormat",300,"#ba7659"],["Rain Barrel",800,"#5a869b"],["Boot Rack",650,"#967157"],["Welcome Sign",500,"#bd7c57"],["Birdhouse Pole",1050,"#a35751"],
	["Log Bench",650,"#aa7d57"],["Folding Camp Chair",750,"#569384"],["Picnic Table",1600,"#b47651"],["Two-Tone Hammock",1500,"#b5798c"],["Garden Swing",2400,"#648f78"],
	["Jar Candle",250,"#ffbf75"],["Copper Lantern",650,"#d8844c"],["Bunting Lights",800,"#ffd286"],["Firefly Posts",1050,"#9be0ac"],["Paper Globe Lights",1250,"#f8af99"],
	["River Pebbles",450,"#909c9d"],["Terracotta Tiles",650,"#bc7356"],["Wooden Boardwalk",1050,"#a48561"],["Mosaic Path",1400,"#6e9a98"],["Garden Arch",2000,"#d8c3a2"],
	["Clip Lantern",700,"#edb365"],["Tackle Tin",1200,"#519986"],["Tea Kettle",500,"#7393b0"],["Canvas Gear Bag",650,"#c57a56"],["Enamel Wash Basin",800,"#7fa5aa"],
	["Ferry Model",850,"#ba7658"],["Camp Photo",300,"#9c7459"],["River Stones",250,"#889b96"],["Cloud Mobile",550,"#7e9dc1"],["Patchwork Pouf",750,"#a7789e"],
	["Campfire Ring",850,"#c38c65"],["Trail Cooler",1000,"#77a8a4"],["Camp Prep Table",1250,"#9d7b5c"],["Water Jug",500,"#648ca8"],["Kindling Rack",700,"#916849"],
	["Daisy Trough",450,"#f0d895"],["Mint Bucket",400,"#75a573"],["Fern Basket",550,"#5b9667"],["Lavender Pots",650,"#a98ec8"],["Little Cactus",500,"#7aab76"],
	["Trail Marker",400,"#be8462"],["Ribbon Pole",500,"#cd7e77"],["Wind Spinner",750,"#5da99e"],["Tin Camp Flags",650,"#d9a962"],["Star Camp Sign",850,"#797da8"],
]

const DETAILS := [
	"Three-tone stitched blocks","Raised pine frame","Low roll with woven bands","Canopy and four posts","Low green platform",
	"Round braided weave","Narrow blue stripes","Cream checker pattern","Layered leaf motif","Ring of cream stars",
	"Two salvaged shelves","Padded seat and back","Woven basket with lid","Metal latches and straps","Four shelves with books",
	"Lamp with a spotted cap","Painted tin and pencils","Small potted leaves","Radio with aerial","Fish, sand, and bubbles",
	"Five cards on a line","Pressed flowers in a frame","Night-sky banner","Wood casing and hands","Colored glass panes",
	"Three terracotta pots","Raised wooden planter","Three sunflower blooms","Climbing berries","Miniature apple tree",
	"Woven porch stripes","Metal hoops and spigot","Rack for three boots","Painted welcome board","Wooden nesting box",
	"Slatted wooden back","Canvas camp seat","Table and two benches","Suspended cloth seat","Seat with hanging lines",
	"Two glass jar lights","Framed copper lamp","A short string of lights","Three glowing stakes","Round paper shades",
	"Paired smooth stones","Rows of clay tiles","Weathered timber slabs","Colored stone inlays","Leaf-covered entrance",
	"Lights the tent corner","+2 bait after sleeping here","Enamel camp kettle","Rolled canvas and straps","Blue-rim wash bowl",
	"Miniature Old Town ferry","Framed tent-lot photo","Three polished stones","Hanging felt clouds","Low stitched cushion",
	"Stone ring and embers","Two-tone cooler","Small slatted work table","Blue jug with a spout","Stacked firewood",
	"White flowers in a box","Mint in a tin bucket","Fern in woven wicker","Three flowering pots","Cactus in red clay",
	"Painted trail arrow","Three bright ribbons","Copper pinwheel blades","Little metal pennants","Hand-painted night sky",
]

const BED_ORIGIN := Vector3(-1.84,0,.28)
const BED_HEIGHTS := [.08,.29,.07,.35,.19]

static func bed_pillow(id: int) -> Vector3:
	return Vector3(0,BED_HEIGHTS[id]+.11,-.60)

static func group(id: int) -> int:
	return int(float(id)/CHOICES_PER_GROUP)

const CHAIR := 11
const CHAIR_SLOT := 10
const CHAIR_POSITION := Vector3(2.56,0,-.46)
const SHELF_POSITION := Vector3(2.64,0,1.90)

static func slot(id: int) -> int:
	var category := group(id)
	if id==CHAIR: return CHAIR_SLOT
	return category+1 if category>=10 else category

static func is_indoor(id: int) -> bool:
	var category := group(id)
	return category<5 or category in [10,11]

static func make(world: Node3D, root: Node3D, id: int, front: float):
	var tint := Color(PRODUCTS[id][2])
	var kind := group(id)
	var variant := id%CHOICES_PER_GROUP
	var wood := Color("#9d7355")
	var cream := Color("#f3ddaa")
	var leaf := Color("#5c935f")
	if kind>=10: return make_tent_extra(world,root,id,front,tint,wood,cream)
	var origin: Vector3 = [
		BED_ORIGIN,Vector3(.13,0,.69),Vector3(2.16,0,1.83),Vector3(-1.41,.61,-1.81),Vector3(1.37,1.40,-2.34),
		Vector3(3.84,0,1.0),Vector3(-2.04,0,front+.65),Vector3(3.73,0,front+3.38),Vector3(-3.1,0,front+3.10),Vector3(0,0,front+2.05)
	][kind]
	var node := Node3D.new()
	root.add_child(node)
	node.position = origin
	if kind==2:
		if id==CHAIR:
			node.position = CHAIR_POSITION
			node.rotation.y = -PI/2
		elif variant in [0,4]:
			node.position = SHELF_POSITION
			node.rotation.y = -PI/2
		else:
			node.position = Vector3(2.56,0,.54)
	match kind:
		0:
			var height: float = BED_HEIGHTS[variant]
			piece(world,node,Vector3(0,height*.45,0),Vector3(.96,height,2.03),wood if variant!=2 else tint.darkened(.25))
			piece(world,node,Vector3(0,height+.08,.22),Vector3(.91,.16,1.47),tint)
			piece(world,node,bed_pillow(variant),Vector3(.72,.15,.41),cream)
			for i in range(5):
				for j in range(3 if variant==0 else 1):
					var x := (j-1)*.25 if variant==0 else 0.0
					var color: Color = [tint.lightened(.32),tint.darkened(.18),cream.darkened(.15)][(i+j)%3]
					piece(world,node,Vector3(x,height+.167,-.32+i*.28),Vector3(.247 if variant==0 else .84,.014,.27 if variant==0 else .034),color)
			for x in [-.31,.31]:
				piece(world,node,Vector3(x,height+.186,-.60),Vector3(.019,.012,.37),cream.darkened(.21))
			if variant in [1,3,4]:
				for x in [-.45,.45]:
					for z in [-.91,.91]:
						piece(world,node,Vector3(x,height*.5,z),Vector3(.10,height*(3.2 if variant==3 else 1.55),.10),wood)
			if variant==3:
				var canopy: MeshInstance3D = world.room_piece(node,Vector3(0,1.02,0),Vector3(1.13,.05,2.15),tint.lightened(.15))
				canopy.name = "BedCanopy"
		1:
			if variant in [0,3,4]:
				disk(world,node,Vector3(0,.136,0),.89,.035,tint)
				disk(world,node,Vector3(0,.156,0),.68,.024,tint.lightened(.26))
				if variant==3:
					for i in range(5):
						world.ball(Vector3(sin(i*1.25)*.29,.172,cos(i*1.25)*.29),Vector3(.22,.015,.46),tint,node).rotation.y = i*1.25
				if variant==4:
					for i in range(8):
						world.ball(Vector3(sin(i*TAU/8)*.46,.173,cos(i*TAU/8)*.46),Vector3(.13,.015,.13),cream,node)
			else:
				var width := .82 if variant==1 else 1.4
				piece(world,node,Vector3(0,.14,0),Vector3(width,.045,1.55),tint)
				for row in range(5):
					for col in range(4 if variant==2 else 1):
						if variant==2 and (row+col)%2==1: continue
						piece(world,node,Vector3((col-1.5)*.32 if variant==2 else 0,.167,(row-2)*.28),Vector3(.30 if variant==2 else width*.85,.015,.24 if variant==2 else .072),cream)
		2:
			match variant:
				0,4:
					var floors := 4 if variant==4 else 2
					for i in range(floors):
						piece(world,node,Vector3(0,.16+i*.31,0),Vector3(.77,.09,.42),tint)
						for j in range(i+2):
							piece(world,node,Vector3((j-1)*.115,.27+i*.31,-.06),Vector3(.085,.18,.17),cream.darkened(j*.095))
					for side in [-.37,.37]:
						piece(world,node,Vector3(side,floors*.145,0),Vector3(.07,floors*.315,.42),wood)
				1:
					piece(world,node,Vector3(0,.36,0),Vector3(.65,.19,.64),tint)
					piece(world,node,Vector3(0,.63,-.29),Vector3(.65,.70,.14),tint)
					for x in [-.26,.26]:
						piece(world,node,Vector3(x,.19,0),Vector3(.09,.36,.49),wood)
				2:
					disk(world,node,Vector3(0,.29,0),.31,.56,tint)
					disk(world,node,Vector3(0,.58,0),.33,.05,wood)
					for i in range(4):
						disk(world,node,Vector3(0,.10+i*.12,0),.324,.03,cream.darkened(.2))
				3:
					piece(world,node,Vector3(0,.24,0),Vector3(.65,.45,.46),tint)
					piece(world,node,Vector3(0,.49,0),Vector3(.68,.07,.49),tint.lightened(.24))
					piece(world,node,Vector3(0,.43,.24),Vector3(.12,.14,.04),cream)
					for x in [-.235,.235]:
						piece(world,node,Vector3(x,.27,.237),Vector3(.052,.36,.025),tint.lightened(.18))
		3:
			match variant:
				0:
					disk(world,node,Vector3(0,.13,0),.047,.22,wood)
					world.ball(Vector3(0,.29,0),Vector3(.24,.16,.24),tint,node)
					for x in [-.058,.058]: world.ball(Vector3(x,.33,.02),Vector3(.039,.025,.039),cream,node)
				1:
					disk(world,node,Vector3(0,.104,0),.078,.19,tint)
					for x in [-.04,0.0,.04]:
						piece(world,node,Vector3(x,.20,0),Vector3(.016,.20+absf(x)*2,.018),cream)
				2:
					disk(world,node,Vector3(0,.09,0),.095,.17,wood)
					for i in range(5):
						var angle := i*TAU/5
						var foliage: MeshInstance3D = world.ball(Vector3(sin(angle)*.064,.20+i*.017,cos(angle)*.064),Vector3(.063,.088,.18),tint.lightened((i%3)*.18),node)
						foliage.rotation.y = angle
				3:
					piece(world,node,Vector3(0,.106,0),Vector3(.30,.18,.15),tint)
					piece(world,node,Vector3(.10,.24,-.04),Vector3(.017,.16,.019),cream)
					world.ball(Vector3(-.074,.112,.085),Vector3(.105,.105,.02),Color("#4f5048"),node)
				4:
					piece(world,node,Vector3(0,.105,0),Vector3(.32,.15,.22),tint.darkened(.13))
					for h in [.029,.209]:
						piece(world,node,Vector3(0,h,0),Vector3(.365,.034,.246),Color("#3e6262"))
					for x in [-.161,.161]:
						piece(world,node,Vector3(x,.117,.112),Vector3(.021,.17,.021),tint.lightened(.20))
					piece(world,node,Vector3(0,.066,.109),Vector3(.298,.045,.021),Color("#b4a179"))
					world.ball(Vector3(.026,.135,.12),Vector3(.121,.058,.018),Color("#efae65"),node)
					world.ball(Vector3(-.044,.135,.12),Vector3(.075,.049,.017),Color("#d58854"),node)
					for i in range(3):
						world.ball(Vector3(.10,.108+i*.028,.119),Vector3(.020,.020,.012),Color("#c4ebe3"),node)
		4:
			if variant==3:
				var face := CylinderMesh.new()
				face.top_radius = .31
				face.bottom_radius = .31
				face.height = .05
				var clock: MeshInstance3D = world.mesh_at(face,Vector3.ZERO,tint,node)
				clock.rotation.x = PI/2
				piece(world,node,Vector3(0,.07,.032),Vector3(.026,.18,.018),cream)
				piece(world,node,Vector3(-.06,0,.034),Vector3(.14,.025,.020),cream)
			else:
				for i in range(5 if variant==0 or variant==4 else 1):
					var x := (i-2)*.195 if variant in [0,4] else 0.0
					var w := .169 if variant in [0,4] else .55
					piece(world,node,Vector3(x,sin(i)*.055 if variant==0 else 0.0,.019),Vector3(w,.32 if variant==0 else .57,.057),tint.lightened((i%3)*.12))
					if variant==1:
						piece(world,node,Vector3(0,0,.057),Vector3(.44,.45,.023),cream)
						for petal in range(3):
							var px := (petal-1)*.108
							var py := .07+sin(petal*2.1)*.06
							piece(world,node,Vector3(px,py-.09,.075),Vector3(.011,.18,.017),leaf)
							world.ball(Vector3(px,py,.076),Vector3(.085,.088,.020),[tint,Color("#d9a24c"),Color("#857fa9")][petal],node)
					else:
						world.ball(Vector3(x,0,.056),Vector3(w*.50,.14,.02),cream,node)
				if variant==0:
					piece(world,node,Vector3(0,.152,.041),Vector3(1.04,.016,.015),wood)
		5:
			if variant==4:
				piece(world,node,Vector3(0,.56,0),Vector3(.20,1.12,.22),wood)
				world.ball(Vector3(0,1.37,0),Vector3(1.60,1.42,1.30),tint,node)
				for i in range(5):
					world.ball(Vector3(sin(i*1.3)*.63,1.39,cos(i*1.3)*.55),Vector3(.22,.23,.21),Color("#d56751"),node)
			else:
				if variant in [1,3]: piece(world,node,Vector3(0,.17,0),Vector3(1.21,.30,.82),wood)
				for i in range(3):
					var x := (i-1)*.38
					if variant in [0,2]: disk(world,node,Vector3(x,.18,0),.17,.34,tint.darkened(.20))
					var h := .38+i*.08 if variant!=2 else .64+i*.15
					piece(world,node,Vector3(x,.26+h*.47,0),Vector3(.04,h,.047),leaf)
					for side in [-1.0,1.0]:
						var foliage: MeshInstance3D = world.ball(Vector3(x+side*.08,.29+h*.55,0),Vector3(.21,.085,.16),leaf.lightened(i*.09),node)
						foliage.rotation.z = side*.31
					if variant==2:
						for petal in range(8):
							var angle := petal*TAU/8
							world.ball(Vector3(x+cos(angle)*.102,.28+h+sin(angle)*.102,.03),Vector3(.086,.086,.045),tint,node)
						world.ball(Vector3(x,.28+h,.052),Vector3(.135,.135,.040),Color("#704a38"),node)
					else:
						world.ball(Vector3(x,.28+h,0),Vector3(.25,.24,.22),tint if variant==3 else leaf.lightened(i*.12),node)
				if variant==3:
					for x in [-.61,.61]: piece(world,node,Vector3(x,.68,0),Vector3(.09,1.35,.10),wood)
					piece(world,node,Vector3(0,1.26,0),Vector3(1.23,.07,.09),wood)
		6:
			match variant:
				0:
					piece(world,node,Vector3(0,.08,0),Vector3(.90,.12,.65),tint)
					for i in range(4): piece(world,node,Vector3((i-1.5)*.19,.146,0),Vector3(.078,.013,.57),cream)
				1:
					disk(world,node,Vector3(0,.39,0),.28,.76,tint)
					disk(world,node,Vector3(0,.78,0),.30,.06,wood)
					for y in [.19,.63]: disk(world,node,Vector3(0,y,0),.292,.047,Color("#b3b0a1"))
					piece(world,node,Vector3(0,.24,.31),Vector3(.12,.11,.18),cream)
					piece(world,node,Vector3(0,.308,.335),Vector3(.205,.029,.056),Color("#a17d59"))
				2:
					piece(world,node,Vector3(0,.20,0),Vector3(.84,.17,.47),wood)
					for x in [-.26,0.0,.26]: world.ball(Vector3(x,.34,.04),Vector3(.15,.24,.25),tint,node)
				3,4:
					piece(world,node,Vector3(0,.71,0),Vector3(.13,1.43,.13),wood)
					piece(world,node,Vector3(0,1.41,0),Vector3(.57,.37,.24 if variant==4 else .085),tint)
					world.ball(Vector3(0,1.41,.15 if variant==4 else .052),Vector3(.13,.13,.024),cream,node)
		7:
			var width := [.95,.67,1.45,1.62,1.33][variant] as float
			if variant in [3,4]:
				for x in [-width*.57,width*.57]:
					piece(world,node,Vector3(x,.83,0),Vector3(.11,1.66,.20),wood)
				if variant==4: piece(world,node,Vector3(0,1.65,0),Vector3(width*1.23,.10,.13),wood)
			for i in range(3 if variant==2 else 1):
				var z := (i-1)*.47 if variant==2 else 0.0
				var h := .48 if variant!=2 or i!=1 else .82
				piece(world,node,Vector3(0,h,z),Vector3(width,.095,.40),tint)
				for x in [-width*.37,width*.37]: piece(world,node,Vector3(x,h*.48,z),Vector3(.11,h,.15),wood)
			if variant in [0,1,4]:
				for h in [.59,.78]: piece(world,node,Vector3(0,h,-.19),Vector3(width,.12,.075),tint.lightened(.19))
			if variant==4:
				for x in [-width*.38,width*.38]:
					piece(world,node,Vector3(x,1.09,.048),Vector3(.025,.97,.024),Color("#a89c87"))
		8:
			var count := [2,1,4,3,3][variant] as int
			for i in range(count):
				var x := (i-(count-1)*.5)*.51
				var height := [.25,1.33,1.25,.68,1.55][variant] as float
				piece(world,node,Vector3(x,height*.48,0),Vector3(.06,height,.06),wood)
				var lamp: MeshInstance3D = world.ball(Vector3(x,height,0),Vector3(.25,.28,.25) if variant in [1,4] else Vector3(.153,.20,.153),tint,node)
				var material := lamp.material_override as StandardMaterial3D
				material.emission_enabled = true
				material.emission = tint
				material.emission_energy_multiplier = .69
				if variant in [0,1]:
					for y in [height-.121,height+.125]:
						disk(world,node,Vector3(x,y,0),.139,.035,wood.darkened(.19))
					for side in [-1.0,1.0]:
						piece(world,node,Vector3(x+side*.095,height,.058),Vector3(.022,.21,.021),wood.darkened(.18))
			if variant in [2,4]:
				piece(world,node,Vector3(0,1.5 if variant==4 else 1.21,0),Vector3((count-1)*.51,.025,.032),wood)
		9:
			for i in range(6):
				var z := i*.51
				if variant==0:
					for side in [-.31,.31]:
						world.ball(Vector3(side,.094,z),Vector3(.47,.12,.39),tint.lightened(i%3*.09),node)
				else:
					piece(world,node,Vector3(0,.092,z),Vector3(1.13,.10,.42),tint.lightened(i%3*.09))
					if variant==3: piece(world,node,Vector3((i%2-.5)*.39,.149,z),Vector3(.31,.02,.26),cream)
			if variant==4:
				for x in [-.87,.87]: piece(world,node,Vector3(x,.91,.66),Vector3(.13,1.82,.13),wood)
				piece(world,node,Vector3(0,1.82,.66),Vector3(1.90,.16,.22),tint)
				world.ball(Vector3(0,1.90,.66),Vector3(1.25,.30,.31),leaf,node)
	return node

static func make_tent_extra(world: Node3D, root: Node3D, id: int, front: float, tint: Color, wood: Color, cream: Color) -> Node3D:
	var node := Node3D.new()
	root.add_child(node)
	var origins := [Vector3(-2.67,0,.06),Vector3(-1.13,0,1.81),Vector3(-3.5,0,front+1.30),
		Vector3(3.7,0,-1.60),Vector3(3.67,0,front+5.0)]
	node.position = origins[group(id)-10]
	match id:
		50:
			piece(world,node,Vector3(0,.58,0),Vector3(.28,1.13,.05),wood)
			var glass: MeshInstance3D = world.ball(Vector3(.12,.96,0),Vector3(.22,.32,.22),tint,node)
			glass.material_override.emission_enabled = true
			glass.material_override.emission = tint
			for y in [.80,1.12]: disk(world,node,Vector3(.12,y,0),.14,.06,wood.darkened(.25))
			var lamp := OmniLight3D.new()
			node.add_child(lamp)
			lamp.position = Vector3(.48,1.07,0)
			lamp.light_color = tint
			lamp.light_energy = .78
			lamp.omni_range = 3.8
		TACKLE_TIN,56,57:
			piece(world,node,Vector3(0,.19,0),Vector3(.44,.16,.62),wood)
			piece(world,node,Vector3(0,.31,0),Vector3(.46,.09,.65),wood.lightened(.13))
			if id==TACKLE_TIN:
				piece(world,node,Vector3(0,.46,.05),Vector3(.37,.23,.48),tint)
				piece(world,node,Vector3(0,.595,.05),Vector3(.39,.06,.51),cream)
				piece(world,node,Vector3(.04,.48,.293),Vector3(.13,.08,.025),cream)
			elif id==56:
				var frame: MeshInstance3D = world.room_piece(node,Vector3(0,.56,.02),Vector3(.49,.41,.06),tint)
				frame.rotation.x = -.14
				piece(world,node,Vector3(0,.57,.054),Vector3(.40,.31,.045),Color("#9bbaba"))
				piece(world,node,Vector3(0,.51,.080),Vector3(.31,.1,.017),Color("#ba805f"))
			else:
				for i in range(3):
					world.ball(Vector3(0,.39+i*.018,-.19+i*.17),Vector3(.19,.09+i*.025,.16),tint.lightened(i*.15),node)
		52,54:
			disk(world,node,Vector3(0,.18,0),.24,.13,wood)
			if id==52:
				world.ball(Vector3(0,.39,0),Vector3(.38,.32,.38),tint,node)
				disk(world,node,Vector3(0,.55,0),.115,.04,cream)
				var spout: MeshInstance3D = world.room_piece(node,Vector3(.19,.44,0),Vector3(.18,.08,.075),tint)
				spout.rotation.z = .53
			else:
				disk(world,node,Vector3(0,.32,0),.22,.18,tint)
				disk(world,node,Vector3(0,.42,0),.215,.045,cream)
				disk(world,node,Vector3(0,.449,0),.177,.024,Color("#88b4bd"))
		53,59:
			world.ball(Vector3(0,.30,0),Vector3(.44,.32,.58),tint,node)
			for z in [-.16,.16]:
				piece(world,node,Vector3(0,.433,z),Vector3(.31,.025,.049),cream)
		55:
			world.ball(Vector3(0,.25,0),Vector3(.77,.26,.35),tint,node)
			piece(world,node,Vector3(0,.405,0),Vector3(.57,.14,.28),cream)
			for x in [-.15,.15]:
				disk(world,node,Vector3(x,.54,-.045),.055,.17,wood.darkened(.24))
		58:
			piece(world,node,Vector3(0,1.63,0),Vector3(.72,.036,.036),wood)
			for i in range(3):
				var x := .28*(i-1)
				var y := 1.27+.13*(i%2)
				piece(world,node,Vector3(x,(y+1.63)*.5,0),Vector3(.018,1.63-y,.016),cream)
				for lobe in [-1.0,0.0,1.0]:
					world.ball(Vector3(x+lobe*.067,y-absf(lobe)*.033,0),Vector3(.13,.14,.095),tint.lightened(i*.14),node)
		60:
			disk(world,node,Vector3(0,.076,0),.43,.15,wood.darkened(.34))
			for i in range(9):
				var a := TAU*i/9.0
				world.ball(Vector3(.41*cos(a),.12,.41*sin(a)),Vector3(.26,.20,.24),Color("#878276").lightened(i%3*.09),node)
			for angle in [-.51,.72]:
				var ember: MeshInstance3D = world.room_piece(node,Vector3(0,.15,0),Vector3(.56,.10,.12),tint)
				ember.rotation.y = angle
				ember.material_override.emission_enabled = true
				ember.material_override.emission = Color("#c66840")
		61:
			piece(world,node,Vector3(0,.24,0),Vector3(.79,.48,.54),tint)
			piece(world,node,Vector3(0,.50,0),Vector3(.83,.09,.57),cream)
			piece(world,node,Vector3(0,.43,.28),Vector3(.20,.085,.028),wood)
		62,64:
			var y := .68 if id==62 else .24
			for x in [-.4,.4]:
				for z in [-.23,.23]: piece(world,node,Vector3(x,y*.5,z),Vector3(.09,y,.09),wood)
			for z in [-.19,0.0,.19]:
				piece(world,node,Vector3(0,y,z),Vector3(.96,.085,.16),tint.lightened(z*.25))
			if id==64:
				for j in range(4):
					world.ball(Vector3((j-1.5)*.19,.37,0),Vector3(.18,.23,.50),wood.lightened(.06*j),node)
		63:
			disk(world,node,Vector3(0,.33,0),.26,.64,tint)
			disk(world,node,Vector3(0,.68,0),.15,.11,cream)
			piece(world,node,Vector3(0,.15,.26),Vector3(.10,.10,.15),wood)
		65,66,67,68,69:
			build_small_planter(world,node,id,tint,wood,cream)
		70,71,72,73,74:
			build_yard_marker(world,node,id,tint,wood,cream)
	return node

static func build_small_planter(world: Node3D, node: Node3D, id: int, tint: Color, wood: Color, cream: Color):
	if id==65:
		piece(world,node,Vector3(0,.14,0),Vector3(.94,.28,.40),wood)
		piece(world,node,Vector3(0,.285,0),Vector3(.88,.026,.34),wood.darkened(.31))
	var count := 3 if id in [65,68] else 1
	for i in range(count):
		var x := (i-(count-1)*.5)*.30
		if id!=65:
			disk(world,node,Vector3(x,.13,0),.14 if count>1 else .211,.25,Color("#a56b52") if id==69 else wood.lightened(.19))
		if id==69:
			for arm in [-1,0,1]:
				world.ball(Vector3(arm*.096,.40-absf(arm)*.06,0),Vector3(.13,.37-absf(arm)*.13,.14),tint,node)
			continue
		for j in range(5):
			var angle := TAU*j/5.0
			var reach := .15 if count==1 else .08
			var tip := Vector3(x+sin(angle)*reach,.35+(j%3)*.085,cos(angle)*reach)
			var stem: MeshInstance3D = world.ball(tip,Vector3(.068,.28,.13),Color("#67965f"),node)
			stem.rotation = Vector3(.42*cos(angle),angle,-.42*sin(angle))
			if id in [65,68]:
				world.ball(tip+Vector3.UP*.13,Vector3(.09,.12,.083),tint,node)
				if id==65: world.ball(tip+Vector3(0,.153,.04),Vector3(.049,.046,.04),cream.darkened(.12),node)
			else:
				world.ball(tip+Vector3.UP*.04,Vector3(.12,.09,.14),tint.lightened(j*.036),node)

static func build_yard_marker(world: Node3D, node: Node3D, id: int, tint: Color, wood: Color, cream: Color):
	piece(world,node,Vector3(0,.66,0),Vector3(.095,1.32,.11),wood)
	match id:
		70,74:
			piece(world,node,Vector3(0,1.19,.034),Vector3(.66,.34,.105),tint)
			for n in range(3):
				var dot: MeshInstance3D = world.room_piece(node,Vector3(-.18+n*.18,1.20,.10),Vector3(.10,.073,.035),cream)
				dot.rotation.z = .35 if id==74 else 0.0
		71,73:
			piece(world,node,Vector3(0,1.28,0),Vector3(.92,.06,.065),wood)
			for n in range(3):
				var flag: MeshInstance3D = world.room_piece(node,Vector3((n-1)*.29,1.09-.055*(n%2),.04),Vector3(.16,.27,.031),tint.lerp(cream,n*.23))
				flag.rotation.z = (n-1)*.17
		72:
			for n in range(4):
				var a := n*PI*.5
				var vane: MeshInstance3D = world.room_piece(node,Vector3(cos(a)*.17,1.23+sin(a)*.17,.10),Vector3(.25,.116,.048),tint.lerp(cream,n*.19))
				vane.rotation.z = a+.36

static func piece(world: Node3D, parent: Node3D, pos: Vector3, size: Vector3, tint: Color):
	world.room_piece(parent,pos,size,tint)

static func disk(world: Node3D, parent: Node3D, pos: Vector3, radius: float, height: float, tint: Color):
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 16
	world.mesh_at(mesh,pos,tint,parent)
