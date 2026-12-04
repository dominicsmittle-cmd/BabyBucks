extends RefCounted

const AREA := Rect2(-151,-117,77,33)
const DOOR := Vector3(-115,0,-105.42)
const EXIT_AT := DOOR+Vector3(0,0,2.0)
const DEPARTMENTS := [10,12,13,11]
const WIDTH := 41.0
const DEPTH := 11.0
const DEPARTMENT_NAMES := ["Pippin’s Shoes","Westwood Bank","House Co","Trail Outfitters"]
const ACCENTS := [Color("#59978e"),Color("#929f74"),Color("#c88c5b"),Color("#647999")]

static func department_offset(venue: int) -> Vector3:
	return Vector3((DEPARTMENTS.find(venue)-1.5)*9.8,0,-.75)

static func nearest_department(local: Vector3) -> int:
	return DEPARTMENTS[clampi(roundi(local.x/9.8+1.5),0,DEPARTMENTS.size()-1)]

static func build(world: Node3D, access: Curve3D) -> Curve3D:
	var plaza := world.box(Vector3(-115,.007,-101.2),Vector3(76,.13,12.8),Color("#b3ad91")) as MeshInstance3D
	plaza.material_override = world.district_art.surface("concrete",Color("#b8ac96"))
	plaza.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var road_entry := access.get_closest_point(Vector3(-149,0,-99))
	var driveway := Curve3D.new()
	driveway.bake_interval = .4
	driveway.add_point(road_entry,Vector3.ZERO,Vector3(2.8,0,-1.4))
	driveway.add_point(Vector3(-139,0,-99),Vector3(-3,0,0),Vector3(7,0,0))
	driveway.add_point(Vector3(-86.2,0,-99),Vector3(-5,0,0),Vector3.ZERO)
	world.town_strip(driveway.get_baked_points(),2.1,.176,Color("#515462"))
	world.destination_sign("WESTWOOD MALL",Vector3(-140,2.5,-94),47)
	var bays := PackedVector3Array()
	for i in range(20):
		var x := -139+i*2.65
		if absf(x+108.0)>6.5: bays.append(Vector3(x,.13,-94.4))
	world.repeated_road_boxes(bays,Vector3(.068,.023,2.62),Color("#f5e8cf"))
	build_front(world)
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

static func build_front(world: Node3D):
	var center := Vector3(DOOR.x,0,-111.40)
	var brick := Color("#a97961")
	var trim := Color("#5c7f78")
	var glass := Color("#5b8586")
	var roof := Color("#4c5d62")
	world.box(center+Vector3(0,2.0,-1.32),Vector3(66,4,7.65),brick).material_override = world.district_art.surface("brick",brick)
	world.box(center+Vector3(0,4.05,.28),Vector3(67.0,.37,11.1),roof).material_override = world.district_art.surface("roof",roof)
	for side in [-1.0,1.0]:
		var front := Vector3(DOOR.x+side*17.3,0,DOOR.z-.65)
		world.box(front+Vector3(0,1.83,0),Vector3(31.4,3.66,2.1),brick)
		for i in range(8):
			var x := front.x-13.2+float(i)*3.76
			world.box(Vector3(x,1.74,DOOR.z+.44),Vector3(3.14,2.24,.11),trim)
			world.box(Vector3(x,1.76,DOOR.z+.514),Vector3(2.91,2.04,.08),glass.lightened(.035*float(i%3)))
			world.box(Vector3(x,1.74,DOOR.z+.572),Vector3(.108,2.03,.045),trim.darkened(.2))
			world.box(Vector3(x,.66,DOOR.z+.65),Vector3(3.12,.14,.25),Color("#d9b98c"))
		var pillar := DOOR+Vector3(side*1.60,1.94,1.15)
		world.box(pillar,Vector3(.33,3.88,.35),trim.darkened(.12))
		world.register_world_solid(Rect2(pillar.x-.17,pillar.z-.18,.34,.36),false)
	world.box(DOOR+Vector3(0,.107,.83),Vector3(5.4,.18,3.05),Color("#c6b59b"))
	world.box(DOOR+Vector3(0,3.58,.57),Vector3(11.7,.37,2.45),trim)
	world.box(DOOR+Vector3(0,4.13,-.53),Vector3(11.9,1.27,.27),trim.darkened(.19))
	world.district_art.paint_sign(world,"WESTWOOD MALL",DOOR+Vector3(0,4.14,-.365),62,Color("#fff2c3"))
	world.destination_sign("SHOES   •   BANK   •   HOUSE CO   •   OUTFITTERS",DOOR+Vector3(0,2.99,1.74),31)

static func decorate_hall(world: Node3D, room: Node3D):
	var stone := Color("#b9b2a2")
	var teal := Color("#567e77")
	world.room_piece(room,Vector3(0,-.075,0),Vector3(WIDTH,.15,DEPTH),stone).material_override = world.district_art.surface("concrete",stone)
	world.room_piece(room,Vector3(0,1.5,-DEPTH*.5),Vector3(WIDTH,3,.19),teal.darkened(.21))
	for side in [-1.0,1.0]:
		world.room_piece(room,Vector3(side*WIDTH*.5,1.45,0),Vector3(.19,2.9,DEPTH),teal)
	for x in range(-19,21,2):
		world.room_piece(room,Vector3(x,.010,2.1),Vector3(1.96,.024,2.15),teal.lightened(.30) if x%4==1 else Color("#d0c5ad"))
	for i in range(DEPARTMENTS.size()):
		var offset := department_offset(DEPARTMENTS[i])
		world.room_piece(room,offset+Vector3(0,.018,-.12),Vector3(8.85,.029,7.2),ACCENTS[i].lerp(stone,.68))
		var trim: Color = ACCENTS[i]
		for side in [-1.0,1.0]:
			world.room_piece(room,offset+Vector3(side*4.45,1.18,-.08),Vector3(.25,2.36,.27),trim)
	for x in [-16.0,-8.0,8.0,16.0]:
		world.room_piece(room,Vector3(x,.30,4.24),Vector3(2.7,.36,.68),teal)
		world.room_piece(room,Vector3(x,.49,4.24),Vector3(2.66,.12,.67),Color("#bd8964"))
	world.fishing_shop_sign(room,"EXIT",Vector3(0,.75,4.85))

static func clear_hall_step(from: Vector3, to: Vector3) -> Vector3:
	for venue in DEPARTMENTS:
		var center := department_offset(venue)+Vector3(0,0,-1.94)
		var counter := Rect2(center.x-2.43,center.z-.61,4.86,1.22)
		if counter.has_point(Vector2(to.x,to.z)) and not counter.has_point(Vector2(from.x,from.z)): return from
	return to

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
