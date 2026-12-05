extends Node

const Catalog := preload("res://HouseCatalog.gd")

const LEGACY_REFUND_CENTS := [0,700,3100,10300]
const PATH_COST := 3.0
const LAMP_COST := 6.0
const PATH := 1
const LANTERN := 2

var world: Node3D
var fixtures := 0
var center: Vector3
var room_trim: Node3D
var extras: Node3D
var porch_light: OmniLight3D
func setup(game: Node3D):
	world = game
	var at: Vector2 = world.tent_footprint.get_center()
	center = Vector3(at.x,0,at.y)
	rebuild()

func spend(kind: int, amount: int, cash: float) -> bool:
	if world.cash_cents()<roundi(cash*100) or world.collected_litter[kind]<amount: return false
	world.collected_litter[kind] -= amount
	world.recycling_cash = (world.cash_cents()-roundi(cash*100))/100.0
	return true

func add_path():
	if not world.starter_home or fixtures&PATH: return
	var use_material: bool = world.collected_litter[2]>=3
	if not spend(2,3 if use_material else 0,0.0 if use_material else PATH_COST): return
	fixtures |= PATH
	rebuild()

func add_lamp():
	if not world.starter_home or fixtures&LANTERN: return
	var use_material: bool = world.collected_litter[3]>=2
	if not spend(3,2 if use_material else 0,0.0 if use_material else LAMP_COST): return
	fixtures |= LANTERN
	rebuild()

func footprint() -> Rect2:
	return world.tent_footprint

func home_name() -> String:
	return "Tent"

func rebuild():
	for piece in [extras,room_trim]:
		if is_instance_valid(piece):
			piece.hide()
			piece.queue_free()
	extras = Node3D.new()
	world.add_child(extras)
	extras.position = center
	porch_light = null
	room_trim = Node3D.new()
	world.interior_room.add_child(room_trim)
	world.tent.visible = world.starter_home
	if not world.starter_home: return
	var front := footprint().end.y-center.z
	build_front_walk(front)
	if fixtures&PATH and not world.house_installed.has(9):
		for i in range(7):
			var pos := Vector3(sin(i*.75)*.20,.105,front+1.3+float(i)*.65)
			world.room_piece(extras,pos,Vector3(1.46,.13,.48),Color("#a8977d").lightened(float(i%3)*.08))
	if fixtures&LANTERN:
		var pos := Vector3(-1.24,0,front+1.05)
		world.room_piece(extras,pos+Vector3(0,.76,0),Vector3(.13,1.52,.13),Color("#675346"))
		world.ball(pos+Vector3(0,1.54,0),Vector3(.35,.41,.35),Color("#ffdb78"),extras)
		var light := OmniLight3D.new()
		extras.add_child(light)
		light.position = pos+Vector3(0,1.63,0)
		light.light_color = Color("#ffbf6e")
		light.light_energy = .8
		light.omni_range = 4.8
		porch_light = light
		porch_light.visible = world.town_activities.state.lantern_on
	for slot in world.house_installed:
		var id: int = world.house_installed[slot]
		Catalog.make(world,room_trim if Catalog.is_indoor(id) else extras,id,front)
	world.town_activities.build_souvenir(room_trim)
	world.interior_bed.visible = not world.house_installed.has(0)
	if is_instance_valid(world.interior_pillow): world.interior_pillow.visible = world.interior_bed.visible
	world.interior_rug.visible = not world.house_installed.has(1)
	world.refresh_recycling_hud()

func show_bed_canopy(visible: bool):
	var canopy := room_trim.find_child("BedCanopy",true,false) as MeshInstance3D
	if canopy: canopy.visible = visible

func build_front_walk(front: float):
	# Match the entrance of every property tier to the existing sidewalk.
	var start := center+Vector3(0,0,front+.08)
	var steps := PackedVector3Array([start,Vector3(start.x,0,-5.2),Vector3(-1.0,0,-2.15),Vector3(0,0,.83)])
	if world.escape_pod.surface_offset!=Vector3.ZERO:
		var roadside := Vector3(signf(center.x)*111.6,0,start.z+4.8)
		steps = PackedVector3Array([start,start+Vector3(0,0,4.8),roadside])
	var stones: bool = world.house_installed.has(9) or bool(fixtures&PATH)
	var color := Color("#aa9d85") if stones else Color("#c4b498")
	world.town_strip(steps,.66,.062,color).reparent(extras,true)
	for i in range(1,steps.size()):
		var first := steps[i-1]
		var direction := steps[i]-first
		for j in range(1,int(direction.length()/.62)):
			var position := first+direction.normalized()*(j*.62)
			if stones and position.z<start.z+5.6: continue
			var seam: MeshInstance3D = world.room_piece(extras,position-center+Vector3(0,.063,0),Vector3(1.29,.01,.025),color.darkened(.17))
			seam.rotation.y = atan2(direction.x,direction.z)
			seam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func restore(saved_fixtures: int):
	fixtures = saved_fixtures
	rebuild()
