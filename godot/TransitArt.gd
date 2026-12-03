extends RefCounted

# The whole body and bumpers count, plus the space occupied by the player at contact.
const BUS_HITBOX := AABB(Vector3(-1.18,.015,-2.56),Vector3(2.29,2.02,5.13))
const BOARDING_FOOTPRINT := Rect2(-1.42,-2.80,2.77,5.63)
const FRAME := Color("#274c53")
const TEAL := Color("#3d7e82")
const CREAM := Color("#f1dfb8")
const AMBER := Color("#e6af66")
const GLASS := Color("#83b9c1")
const PLATFORM := Color("#c8bea4")

static func shelter(world: Node3D, stop: Dictionary) -> Label3D:
	var p: Vector3 = stop.shelter
	var side := signf(p.z-float(stop.road_z))
	var tint: Color = stop.get("color",TEAL)
	var origin := Node3D.new()
	world.add_child(origin)
	origin.position = p
	origin.rotation.y = PI if side>0 else 0.0
	world.room_piece(origin,Vector3(0,.102,-.22),Vector3(6.66,.19,2.48),PLATFORM)
	world.room_piece(origin,Vector3(0,.199,.47),Vector3(5.88,.015,.22),AMBER)
	for x in [-1.99,1.99]:
		for z in [-1.08,-.08]:
			world.room_piece(origin,Vector3(x,1.29,z),Vector3(.10,2.19,.10),FRAME)
		world.room_piece(origin,Vector3(x,.36,-.77),Vector3(.14,.34,.41),FRAME)
	world.room_piece(origin,Vector3(0,.56,-.77),Vector3(3.66,.12,.44),CREAM.darkened(.18))
	world.room_piece(origin,Vector3(0,1.32,-1.12),Vector3(3.86,1.32,.055),GLASS.darkened(.34))
	for x in [-1.05,0.0,1.05]:
		world.room_piece(origin,Vector3(x,1.32,-1.085),Vector3(.025,1.32,.015),GLASS)
	var roof: MeshInstance3D = world.room_piece(origin,Vector3(0,2.43,-.51),Vector3(4.53,.14,1.83),tint)
	roof.rotation.x = .12
	world.room_piece(origin,Vector3(0,2.39,.41),Vector3(4.60,.16,.12),tint)
	world.room_piece(origin,Vector3(0,2.33,.476),Vector3(4.43,.062,.025),CREAM)
	world.room_piece(origin,Vector3(2.82,1.14,-.32),Vector3(.085,1.97,.085),FRAME)
	world.room_piece(origin,Vector3(2.82,2.04,-.32),Vector3(.65,.57,.14),tint)
	for x in [-.12,.12]:
		world.room_piece(origin,Vector3(2.82+x,1.928,-.23),Vector3(.067,.079,.03),FRAME)
	world.room_piece(origin,Vector3(2.82,2.06,-.23),Vector3(.346,.195,.037),CREAM)
	world.room_piece(origin,Vector3(2.82,2.09,-.204),Vector3(.259,.073,.021),FRAME)
	world.room_piece(origin,Vector3(-1.43,.209,.82),Vector3(1.47,.026,.33),AMBER)

	var nameplate := Label3D.new()
	nameplate.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	nameplate.position = p+Vector3(0,2.62,0)
	nameplate.pixel_size = .012
	nameplate.font_size = 36
	nameplate.outline_size = 5
	nameplate.modulate = CREAM
	nameplate.text = stop.name
	world.add_child(nameplate)
	return nameplate

static func bus(world: Node3D, vehicle: Node3D) -> Node3D:
	world.room_piece(vehicle,Vector3(0,.45,0),Vector3(1.94,.41,4.89),FRAME)
	for x in [-.91,.91]:
		for z in [-1.48,1.51]:
			world.ball(Vector3(x,.26,z),Vector3(.26,.55,.55),Color("#262b31"),vehicle)
			world.ball(Vector3(x+signf(x)*.134,.26,z),Vector3(.022,.26,.26),Color("#b9b1a0"),vehicle)
	world.room_piece(vehicle,Vector3(0,.72,0),Vector3(1.98,.43,5.0),TEAL)
	world.room_piece(vehicle,Vector3(0,1.82,0),Vector3(1.99,.23,4.85),CREAM)
	world.room_piece(vehicle,Vector3(0,1.965,-.04),Vector3(1.83,.12,4.54),CREAM)
	world.room_piece(vehicle,Vector3(0,1.41,2.39),Vector3(1.91,.68,.14),CREAM)
	world.room_piece(vehicle,Vector3(0,1.43,2.472),Vector3(1.68,.47,.037),GLASS)
	world.room_piece(vehicle,Vector3(0,1.39,-2.4),Vector3(1.91,.72,.18),TEAL)
	world.room_piece(vehicle,Vector3(0,1.48,-2.50),Vector3(1.57,.40,.038),GLASS.darkened(.28))
	for x in [-.70,.70]:
		world.room_piece(vehicle,Vector3(x,.741,2.514),Vector3(.34,.153,.062),CREAM.lightened(.31))
		world.room_piece(vehicle,Vector3(x,.729,-2.516),Vector3(.26,.15,.06),Color("#aa584b"))
	world.room_piece(vehicle,Vector3(1.0,1.31,0),Vector3(.048,.79,4.74),TEAL)
	world.room_piece(vehicle,Vector3(-1.0,1.31,-.63),Vector3(.048,.79,3.43),TEAL)
	for x in [-1.03,1.03]:
		for z in [-1.65,-.72,.22]:
			world.room_piece(vehicle,Vector3(x,1.45,z),Vector3(.028,.43,.79),GLASS)
		world.room_piece(vehicle,Vector3(x,1.0,-.64),Vector3(.044,.075,3.46),AMBER)
	world.room_piece(vehicle,Vector3(1.03,1.45,1.45),Vector3(.026,.45,1.25),GLASS)
	world.room_piece(vehicle,Vector3(-1.03,1.47,2.113),Vector3(.036,.50,.29),GLASS)
	world.room_piece(vehicle,Vector3(-1.05,.84,1.43),Vector3(.36,.15,1.13),AMBER)
	world.room_piece(vehicle,Vector3(-1.052,1.74,1.43),Vector3(.09,.082,1.10),AMBER)
	# Surface colors line the open doorway and the step stays visible at the curb.
	world.room_piece(vehicle,Vector3(-.59,.918,1.43),Vector3(.73,.06,1.06),CREAM)
	world.room_piece(vehicle,Vector3(-.38,1.30,1.43),Vector3(.055,.74,1.04),TEAL.darkened(.19))
	var slider := Node3D.new()
	vehicle.add_child(slider)
	world.room_piece(slider,Vector3(-1.018,1.315,1.43),Vector3(.060,.76,1.08),FRAME)
	for z in [1.175,1.685]:
		world.room_piece(slider,Vector3(-1.058,1.438,z),Vector3(.028,.46,.459),GLASS)
	return slider
