extends RefCounted

const WorldExpansion := preload("res://WorldExpansion.gd")

const DOOR := (Vector3(-227,0,-58.35)+WorldExpansion.OLD_TOWN_SHIFT)
const ROOM := Vector3(-62,0,345)
const HATCH := Vector3(0,0,-3.62)
const DONATION_DESK := Vector3(3.38,0,4.06)
const DONATION_CASES := [Vector3(4.38,0,-3.66),Vector3(4.38,0,-2.35),Vector3(4.38,0,-1.04)]
const DISPLAYS := [Vector3(-2.73,0,-1.36),Vector3(2.73,0,-1.36),Vector3(-2.73,0,1.26),Vector3(2.73,0,1.26)]
const NAMES := ["Ferry keeper","Town surveyor","Original ferry bell","Old Town time capsule"]
const STORIES := [
	"The ferry keeper rang the bell when the river rose. Before the bridges, that was how the people on both banks knew to head home.",
	"The first town surveyor used the History Hall clock as a landmark. The old route stones still turn up along the heritage trail.",
	"This bell rode the first ferry to the east bank. A second bell waited on shore so the crew could find the landing in thick fog.",
	"The town sealed this tin under the square. It held bus tokens, a map of the first footbridge, and letters from schoolchildren.",
]
const STONE := Color("#b8a389")
const COPPER := Color("#a68a59")
const WOOD := Color("#745645")
const GREEN := Color("#496c61")

static func build(world: Node3D, room: Node3D):
	room.position = ROOM
	world.room_piece(room,Vector3(0,-.12,0),Vector3(10.2,.24,9.5),STONE)
	world.room_piece(room,Vector3(0,1.36,-4.68),Vector3(10.2,2.72,.19),Color("#c7aa8b"))
	world.room_piece(room,Vector3(-5.04,1.1,0),Vector3(.19,2.2,9.4),Color("#b59a82"))
	for x in [-4.6,-3.3,3.3,4.6]:
		world.room_piece(room,Vector3(x,1.21,-4.52),Vector3(.12,2.42,.20),WOOD)
	for x in range(-4,5):
		world.room_piece(room,Vector3(x,.008,0),Vector3(.025,.018,9.22),STONE.darkened(.17))
	for z in range(-4,5):
		world.room_piece(room,Vector3(0,.009,z),Vector3(10,.018,.025),STONE.darkened(.17))
	world.room_piece(room,Vector3(0,.025,.84),Vector3(1.73,.038,6.61),Color("#854e46"))
	for x in [-.77,.77]:
		world.room_piece(room,Vector3(x,.051,.84),Vector3(.045,.015,6.54),Color("#d9ae78"))
	add_sign(room,Vector3(0,2.24,-4.52),"HISTORY HALL",35)
	add_sign(room,Vector3(0,.44,4.43),"EXIT",27)
	for exhibit in range(DISPLAYS.size()):
		build_display(world,room,exhibit)

	world.room_piece(room,HATCH+Vector3(0,.025,0),Vector3(1.47,.10,1.05),WOOD)
	world.room_piece(room,HATCH+Vector3(0,.090,0),Vector3(1.28,.041,.88),GREEN)
	for x in [-.48,-.24,0.0,.24,.48]:
		world.room_piece(room,HATCH+Vector3(x,.119,0),Vector3(.028,.022,.68),Color("#7d9584"))
	world.room_piece(room,HATCH+Vector3(0,.16,.34),Vector3(.33,.077,.065),COPPER)
	for x in [-2.6,2.6]:
		var light := OmniLight3D.new()
		room.add_child(light)
		light.position = Vector3(x,3.1,-.25)
		light.light_energy = .83
		light.light_color = Color("#ffddaa")
		light.omni_range = 7.2

static func build_display(world: Node3D, room: Node3D, index: int):
	var at: Vector3 = DISPLAYS[index]
	world.room_piece(room,at+Vector3(0,.31,0),Vector3(1.37,.62,1.07),WOOD)
	world.room_piece(room,at+Vector3(0,.65,0),Vector3(1.49,.13,1.16),STONE.lightened(.26))
	world.room_piece(room,at+Vector3(0,.52,.55),Vector3(.66,.16,.054),COPPER)
	add_sign(room,at+Vector3(0,1.05,.64),NAMES[index],25)
	var bronze := Color("#809484") if index==0 else Color("#a28661")
	match index:
		0,1:
			world.ball(at+Vector3(0,1.49,0),Vector3(.40,.42,.34),bronze,room)
			world.ball(at+Vector3(0,1.03,0),Vector3(.63,.57,.38),bronze,room)
			world.room_piece(room,at+Vector3(0,1.64,0),Vector3(.53,.092,.49),bronze.darkened(.22))
			if index==0:
				world.room_piece(room,at+Vector3(.27,1.34,.08),Vector3(.055,.83,.057),bronze.darkened(.12))
				world.ball(at+Vector3(.27,1.79,.08),Vector3(.20,.20,.085),COPPER,room)
			else:
				var map: MeshInstance3D = world.room_piece(room,at+Vector3(0,1.04,.26),Vector3(.46,.33,.075),Color("#d9c4a0"))
				map.rotation.z = -.21
		2:
			var bell := CylinderMesh.new()
			bell.top_radius = .17
			bell.bottom_radius = .39
			bell.height = .47
			bell.radial_segments = 20
			world.mesh_at(bell,at+Vector3(0,.98,0),COPPER,room)
			world.ball(at+Vector3(0,1.22,0),Vector3(.32,.21,.32),COPPER,room)
			world.room_piece(room,at+Vector3(0,.76,0),Vector3(.15,.10,.15),COPPER.darkened(.27))
		3:
			world.room_piece(room,at+Vector3(0,.85,-.09),Vector3(.76,.28,.45),GREEN)
			var lid: MeshInstance3D = world.room_piece(room,at+Vector3(0,1.13,-.29),Vector3(.79,.41,.064),GREEN.lightened(.22))
			lid.rotation.x = .27
			for i in range(3):
				world.room_piece(room,at+Vector3((i-1)*.15,.90,.28),Vector3(.13,.021,.19),COPPER.lightened(i*.15))

static func add_sign(room: Node3D, position: Vector3, words: String, size: int):
	var label := Label3D.new()
	room.add_child(label)
	label.position = position
	label.text = words
	label.font_size = size
	label.pixel_size = .011
	label.modulate = Color("#fff1cc")
	label.outline_size = 7
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED

static func walk(local: Vector3, step: Vector3) -> Vector3:
	var next := Vector3(clampf(local.x+step.x,-4.65,4.65),0,local.z)
	if floor_clear(next): local = next
	next = Vector3(local.x,0,clampf(local.z+step.z,-4.24,4.50))
	return next if floor_clear(next) else local

static func floor_clear(local: Vector3) -> bool:
	var point := Vector2(local.x,local.z)
	if Rect2(2.05,-4.26,1.46,.78).has_point(point): return false
	var desk := Vector2(DONATION_DESK.x,DONATION_DESK.z)
	if Rect2(desk-Vector2(.96,.39),Vector2(1.92,.78)).has_point(point): return false
	for display: Vector3 in DONATION_CASES:
		var center := Vector2(display.x,display.z)
		if Rect2(center-Vector2(.52,.45),Vector2(1.04,.9)).has_point(point): return false
	for stand: Vector3 in DISPLAYS:
		var footprint := Rect2(stand.x-.97,stand.z-.84,1.94,1.68)
		if footprint.has_point(point): return false
	return true

static func nearby_display(local: Vector3) -> int:
	for i in range(DISPLAYS.size()):
		if local.distance_to(DISPLAYS[i])<1.56: return i
	return -1

static func actions(local: Vector3) -> Array:
	if local.distance_to(HATCH)<1.20: return ["Open rear hatch","",""]
	var exhibit := nearby_display(local)
	return ["Read exhibit" if exhibit>=0 else "","",""]

static func interact(world: Node3D, action: int, local: Vector3):
	if action!=0 or not world.technology.field_safe() or world.technology.panel.visible: return
	if local.distance_to(HATCH)<1.20:
		world.adventure.casebook.clear_location(DOOR)
		world.enter_business_room(world.NEITH_MARKET)
		return
	var exhibit := nearby_display(local)
	if exhibit<0: return
	var ui = world.technology
	ui.open_panel(NAMES[exhibit],"",STORIES[exhibit])
	ui.add_choice("Close",ui.close_panel)
