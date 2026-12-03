extends RefCounted

const AREA := Rect2(-151,-117,77,33)
const SHOE_DOOR := Vector3(-144,0,-105.42)
const OUTFITTER_DOOR := Vector3(-88,0,-105.42)
const BANK_DOOR := Vector3(-126,0,-105.42)
const HOUSE_CO_DOOR := Vector3(-107,0,-105.42)
const KIOSKS := [Vector3(-126,0,-104.4),Vector3(-107,0,-104.4)]
const STOPS := [
	["Pippin’s Shoes",Vector3(-144,0,-110),Color("#7da7a1"),Color("#4c6c6f")],
	["Bank",Vector3(-126,0,-110),Color("#bbc4a2"),Color("#587066")],
	["House Co",Vector3(-107,0,-110),Color("#e3c178"),Color("#aa7850")],
	["Trail Outfitters",Vector3(-88,0,-110),Color("#aec1ae"),Color("#667d86")],
]

static func build(world: Node3D, access: Curve3D) -> Curve3D:
	var plaza := world.box(Vector3(-115,.029,-101.2),Vector3(76,.13,12.8),Color("#b3ad91")) as MeshInstance3D
	plaza.material_override = world.district_art.surface("concrete",Color("#b8ac96"))
	plaza.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var road_entry := access.get_closest_point(Vector3(-149,0,-99))
	var driveway := Curve3D.new()
	driveway.bake_interval = .4
	driveway.add_point(road_entry,Vector3.ZERO,Vector3(2.8,0,-1.4))
	driveway.add_point(Vector3(-139,0,-99),Vector3(-3,0,0),Vector3(7,0,0))
	driveway.add_point(Vector3(-86.2,0,-99),Vector3(-5,0,0),Vector3.ZERO)
	world.town_strip(driveway.get_baked_points(),2.1,.176,Color("#515462"))
	for x in [-86.2,-139.0]:
		var cap := CylinderMesh.new()
		cap.height = .02
		cap.top_radius = 2.10
		cap.bottom_radius = 2.10
		cap.radial_segments = 24
		var surface: MeshInstance3D = world.mesh_at(cap,Vector3(x,.163,-99),Color("#515462"))
		surface.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.destination_sign("WESTWOOD MARKET",Vector3(-140,2.5,-94),47)
	var bays := PackedVector3Array()
	for i in range(20):
		var x := -139+i*2.65
		if absf(x+108.0)>6.5: bays.append(Vector3(x,.13,-94.4))
	world.repeated_road_boxes(bays,Vector3(.068,.023,2.62),Color("#f5e8cf"))
	for i in range(STOPS.size()): storefront(world,STOPS[i],i)
	world.landscape.walk(world,PackedVector3Array([Vector3(-150,0,-103.48),Vector3(-79,0,-103.48)]),1.36,.11)
	world.landscape.walk(world,PackedVector3Array([Vector3(-139,0,-92.96),Vector3(-89,0,-92.96),Vector3(-80,0,-91.58)]),1.03,.106)
	var tiles := PackedVector3Array()
	for x in range(-147,-80,3): tiles.append(Vector3(x,.119,-103.55))
	world.repeated_road_boxes(tiles,Vector3(.035,.016,2.72),Color("#9e907b"))
	for x in [-131.0,-118.0,-94.0]:
		world.box(Vector3(x,.097,-94.99),Vector3(2.38,.18,1.96),Color("#85876d"))
		world.imported_prop("tree-oak-dark",Vector3(x,0,-94.99),2.85,world)
	for x in [-134.3,-120.0,-97.4]:
		world.community_lamp(Vector3(x,0,-104.5))
		world.box(Vector3(x,.26,-102.3),Vector3(1.33,.52,1.24),Color("#a77f5e"))
		for u in [-.4,0.0,.4]:
			world.ball(Vector3(x+u,.65,-102.3),Vector3(.52,.40,.65),Color("#729368"))
		world.box(Vector3(x,.33,-96.7),Vector3(1.50,.11,.41),Color("#9c704c"))
		for u in [-.60,.60]: world.box(Vector3(x+u,.20,-96.7),Vector3(.086,.38,.39),Color("#667366"))
	return driveway

static func storefront(world: Node3D, shop: Array, index: int):
	var p: Vector3 = shop[1]
	var wall: Color = shop[2]
	var trim: Color = shop[3]
	var kind := "brick" if index in [1,2] else "siding"
	var finish: StandardMaterial3D = world.district_art.surface(kind,wall)
	world.box(p+Vector3(0,1.75,-.85),Vector3(12,3.5,5.80),wall).material_override = finish
	for side in [-1.0,1.0]:
		world.box(p+Vector3(side*3.48,1.75,2.90),Vector3(5.04,3.5,1.70),wall).material_override = finish
	world.box(p+Vector3(0,2.95,2.90),Vector3(1.94,1.10,1.70),wall)
	var art: RefCounted = world.district_art
	var roof_tint := trim.darkened(.13)
	match index:
		0:
			var cap: MeshInstance3D = world.box(p+Vector3(0,3.64,0),Vector3(12.64,.30,8.17),roof_tint)
			cap.material_override = art.surface("roof",roof_tint)
			world.box(p+Vector3(0,3.80,3.82),Vector3(12.55,.47,.23),trim)
		1:
			world.box(p+Vector3(0,3.73,0),Vector3(12.53,.41,8.22),trim)
			world.box(p+Vector3(0,4.03,1.21),Vector3(5.53,.39,5.10),wall)
			world.box(p+Vector3(0,4.20,1.21),Vector3(5.84,.16,5.43),trim)
			for x in [-4.9,4.9]:
				world.box(p+Vector3(x,1.69,3.78),Vector3(.27,3.38,.30),wall.lightened(.21))
		2:
			art.gable(world,world,p+Vector3(0,3.67,0),Vector3(12.65,1.38,8.17),roof_tint)
			art.gable(world,world,p+Vector3(0,3.94,2.27),Vector3(5.34,1.33,4.25),roof_tint.darkened(.08)).rotation.y = PI*.5
		3:
			art.gable(world,world,p+Vector3(0,3.68,0),Vector3(12.72,2.05,8.34),roof_tint)
			art.gable(world,world,p+Vector3(-2.95,3.77,2.08),Vector3(3.4,1.24,3.86),trim).rotation.y = PI*.5
			art.gable(world,world,p+Vector3(2.95,3.77,2.08),Vector3(3.4,1.24,3.86),trim).rotation.y = PI*.5
	world.box(p+Vector3(0,.12,4.22),Vector3(12,.23,.94),Color("#d9c8a5"))
	world.box(p+Vector3(0,1.16,3.65),Vector3(1.91,2.32,.13),trim.darkened(.47))
	world.box(p+Vector3(0,.135,3.84),Vector3(1.86,.24,.52),Color("#cab08c"))
	var door: MeshInstance3D = world.box(p+Vector3(-.71,1.17,4.06),Vector3(.61,2.19,.12),trim)
	door.rotation.y = -.96
	world.ball(p+Vector3(-.54,1.04,4.33),Vector3(.10,.10,.10),Color("#f1c070"))
	for side in [-1.0,1.0]:
		world.box(p+Vector3(side*3.55,1.56,3.80),Vector3(2.83,1.56,.12),trim)
		world.box(p+Vector3(side*3.55,1.56,3.88),Vector3(2.65,1.39,.06),Color("#7faaa3"))
		world.box(p+Vector3(side*3.55,1.56,3.92),Vector3(.092,1.39,.05),wall)
		for i in range(5):
			var strip: MeshInstance3D = world.box(p+Vector3(side*3.55+(i-2)*.55,2.52,4.16),Vector3(.53,.11,1.27),trim if i%2==0 else wall.lightened(.29))
			strip.rotation.x = .17
	world.box(p+Vector3(0,3.15,3.81),Vector3(4.5,.60,.16),trim)
	world.destination_sign(shop[0].to_upper(),p+Vector3(0,3.19,4.11),43)

static func decorate_room(world: Node3D, room: Node3D, shoe_shop: bool):
	var wood := Color("#8b6147")
	var accent := Color("#5b8b89") if shoe_shop else Color("#567c69")
	var counter := Vector3(0,0,-1.75)
	world.room_piece(room,counter+Vector3(0,.50,0),Vector3(4.7,1.0,.9),accent)
	world.room_piece(room,counter+Vector3(0,1.02,0),Vector3(4.85,.13,1.00),wood)
	for shelf_y in [.60,1.22]:
		world.room_piece(room,Vector3(-2.68,shelf_y,-3.65),Vector3(3.1,.10,.56),wood)
		world.room_piece(room,Vector3(2.68,shelf_y,-3.65),Vector3(3.1,.10,.56),wood)
		for x in [-3.7,-2.8,-1.9,1.9,2.8,3.7]:
			if shoe_shop:
				var colors := [Color("#c7855c"),Color("#487f84"),Color("#765d89"),Color("#b59b56")]
				display_shoe(world,room,Vector3(x,shelf_y+.055,-3.60),colors[posmod(roundi(x*2)+roundi(shelf_y),colors.size())])
			else:
				world.room_piece(room,Vector3(x,shelf_y+.15,-3.57),Vector3(.43,.23,.37),accent.lightened(.15+.10*sin(x)))
				world.room_piece(room,Vector3(x,shelf_y+.16,-3.36),Vector3(.11,.08,.035),Color("#e4c38d"))
	if shoe_shop:
		for x in [-1.77,-.87]:
			display_shoe(world,room,counter+Vector3(x,1.09,.08),Color("#cc815e"))
		world.room_piece(room,Vector3(2.72,1.2,-3.87),Vector3(1.13,.70,.052),Color("#d6dec7"))
		world.room_piece(room,Vector3(2.72,1.33,-3.837),Vector3(.75,.056,.024),accent)
		world.room_piece(room,Vector3(3.18,.58,1.27),Vector3(1.48,.12,.92),wood)
		for x in [2.65,3.7]:
			world.room_piece(room,Vector3(x,.29,1.27),Vector3(.12,.58,.68),wood)
	else:
		for x in [2.76,4.1]:
			world.room_piece(room,Vector3(x,.76,.6),Vector3(.08,1.51,.12),wood)
		world.room_piece(room,Vector3(3.43,1.48,.6),Vector3(1.4,.07,.10),wood)
		for i in range(3):
			world.room_piece(room,Vector3(2.99+i*.43,1.15,.6),Vector3(.32,.58,.18),[accent,Color("#977354"),Color("#527285")][i])
	var clerk := Node3D.new()
	room.add_child(clerk)
	clerk.position = Vector3(1.22,0,-2.56)
	var appearance_rng := RandomNumberGenerator.new()
	appearance_rng.seed = 38251 if shoe_shop else 4892
	world.build_cozy_person(clerk,accent,appearance_rng)
	world.indoor_contacts.append({"person":clerk,"title":"Pippin" if shoe_shop else "Outfitter"})
	world.fishing_shop_sign(room,"PIPPIN’S SHOES" if shoe_shop else "TRAIL OUTFITTERS",Vector3(0,2.20,-3.8))

static func display_shoe(world: Node3D, room: Node3D, pos: Vector3, color: Color):
	world.room_piece(room,pos+Vector3(0,.045,0),Vector3(.28,.09,.43),Color("#f5e8cc"))
	world.ball(pos+Vector3(0,.131,.041),Vector3(.264,.184,.35),color,room)
	world.room_piece(room,pos+Vector3(0,.18,-.097),Vector3(.238,.19,.175),color.darkened(.16))
	for z in [-.03,.035,.10]:
		world.room_piece(room,pos+Vector3(0,.224,z),Vector3(.13,.021,.019),Color("#e6ddc4"))
