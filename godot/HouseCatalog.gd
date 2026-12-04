extends RefCounted

const GROUPS := ["Bedding","Floor","Furniture","Desk","Walls","Garden","Porch","Seating","Yard lights","Front path"]
# Five choices per display slot. Prices are in cents and IDs are permanent save keys.
const PRODUCTS := [
	["Patchwork Quilt",200,"#ba6858"],["Pine Camp Cot",425,"#74958c"],["Striped Sleeping Roll",125,"#667eaf"],["Four-Poster Daybed",950,"#b88470"],["Fern Platform Bed",675,"#49775b"],
	["Braided Round Rug",225,"#d49a61"],["Blue Runner",175,"#628ab2"],["Chessboard Mat",275,"#d0bd90"],["Leaf Rug",350,"#71a25e"],["Starburst Carpet",475,"#a46f83"],
	["Orange Crate Shelf",150,"#c77d42"],["Reading Chair",350,"#bd6554"],["Woven Hamper",225,"#bc9365"],["Lockbox",425,"#646e8b"],["Mini Bookcase",750,"#81614d"],
	["Mushroom Lamp",275,"#d98264"],["Tin Pencil Cup",75,"#7198a9"],["Desk Plant",175,"#6d9c62"],["Pocket Radio",525,"#7ba1a7"],["Desktop Aquarium",725,"#71bacc"],
	["Postcard String",125,"#c5906b"],["Wildflower Print",225,"#c27591"],["Moon Pennant",250,"#596485"],["Wooden Clock",400,"#ad7550"],["Stained Glass",625,"#689c8f"],
	["Herb Pots",175,"#b87950"],["Raised Veggie Bed",375,"#957f58"],["Sunflower Tub",400,"#e5ae4d"],["Berry Trellis",500,"#8c597e"],["Little Apple Tree",825,"#70a161"],
	["Striped Doormat",125,"#ba7659"],["Rain Barrel",325,"#5a869b"],["Boot Rack",225,"#967157"],["Welcome Sign",275,"#bd7c57"],["Birdhouse Pole",475,"#a35751"],
	["Log Bench",225,"#aa7d57"],["Folding Camp Chair",300,"#569384"],["Picnic Table",675,"#b47651"],["Two-Tone Hammock",575,"#b5798c"],["Garden Swing",925,"#648f78"],
	["Jar Candle",100,"#ffbf75"],["Copper Lantern",300,"#d8844c"],["Bunting Lights",425,"#ffd286"],["Firefly Posts",550,"#9be0ac"],["Paper Globe Lights",700,"#f8af99"],
	["River Pebbles",175,"#909c9d"],["Terracotta Tiles",250,"#bc7356"],["Wooden Boardwalk",375,"#a48561"],["Mosaic Path",525,"#6e9a98"],["Garden Arch",800,"#d8c3a2"],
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
]

const BED_ORIGIN := Vector3(-1.84,0,.28)
const BED_HEIGHTS := [.08,.29,.07,.35,.19]

static func bed_pillow(id: int) -> Vector3:
	return Vector3(0,BED_HEIGHTS[id]+.11,-.60)

static func group(id: int) -> int:
	return int(id/5.0)

const CHAIR := 11
const CHAIR_SLOT := 10
const CHAIR_POSITION := Vector3(2.56,0,-.46)
const SHELF_POSITION := Vector3(2.64,0,1.90)

static func slot(id: int) -> int:
	return CHAIR_SLOT if id==CHAIR else group(id)

static func make(world: Node3D, root: Node3D, id: int, front: float):
	var tint := Color(PRODUCTS[id][2])
	var kind := group(id)
	var variant := id%5
	var wood := Color("#9d7355")
	var cream := Color("#f3ddaa")
	var leaf := Color("#5c935f")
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

static func piece(world: Node3D, parent: Node3D, pos: Vector3, size: Vector3, tint: Color):
	world.room_piece(parent,pos,size,tint)

static func disk(world: Node3D, parent: Node3D, pos: Vector3, radius: float, height: float, tint: Color):
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 16
	world.mesh_at(mesh,pos,tint,parent)
