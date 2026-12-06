extends Node

const Catalog := preload("res://HouseCatalog.gd")

const LEGACY_REFUND_CENTS := [0,700,3100,10300]
const PATH_COST := 3.0
const LAMP_COST := 6.0
const PATH := 1
const LANTERN := 2
const YARD := Rect2(-5.5,-3.7,11.0,9.1)
const GATE_HALF_WIDTH := 1.35
const FENCE_WIDTH := .16

var world: Node3D
var fixtures := 0
var center: Vector3
var room_trim: Node3D
var extras: Node3D
var porch_light: OmniLight3D
var fences: Array[Rect2] = []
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
	fences.clear()
	world.set_yard_cleared(world.escape_pod.hole(),world.starter_home)
	if not world.starter_home: return
	var front := footprint().end.y-center.z
	porch_light = build_exterior(world,extras,world.escape_pod.hole(),front,fixtures,
		world.house_installed,world.town_activities.state.lantern_on,fences)
	for id in world.house_installed.values():
		if Catalog.is_indoor(id): Catalog.make(world,room_trim,id,front)
	world.town_activities.build_souvenir(room_trim)
	world.interior_bed.visible = not world.house_installed.has(0)
	if is_instance_valid(world.interior_pillow): world.interior_pillow.visible = world.interior_bed.visible
	world.interior_rug.visible = not world.house_installed.has(1)
	world.refresh_recycling_hud()

func show_bed_canopy(visible: bool):
	var canopy := room_trim.find_child("BedCanopy",true,false) as MeshInstance3D
	if canopy: canopy.visible = visible

static func yard_bounds(site: Vector3) -> Rect2:
	return Rect2(Vector2(site.x,site.z)+YARD.position,YARD.size)

static func crosses_fence(fences: Array[Rect2], point: Vector2, previous: Vector2) -> bool:
	for fence in fences:
		if fence.has_point(point) and not fence.has_point(previous): return true
	return false

static func build_exterior(game: Node3D, yard: Node3D, site: Vector3, front: float, flags: int,
		installed: Dictionary, lantern_on: bool, fences_out: Array[Rect2]) -> OmniLight3D:
	var bounds := yard_bounds(site)
	var center := yard.global_position
	var gate: float = center.x
	var back_left := bounds.position
	var front_right := bounds.end
	var back_right := Vector2(front_right.x,back_left.y)
	var front_left := Vector2(back_left.x,front_right.y)
	for edge in [[back_left,back_right],[back_left,front_left],[back_right,front_right],
			[front_left,Vector2(gate-GATE_HALF_WIDTH,front_right.y)],
			[Vector2(gate+GATE_HALF_WIDTH,front_right.y),front_right]]:
		build_fence(game,yard,edge[0],edge[1],fences_out)
	build_front_walk(game,yard,site,front,installed.has(9) or bool(flags&PATH))
	if flags&PATH and not installed.has(9):
		for i in range(7):
			var pos := Vector3(sin(i*.75)*.20,.105,front+1.3+float(i)*.65)
			game.room_piece(yard,pos,Vector3(1.46,.13,.48),Color("#a8977d").lightened(float(i%3)*.08))
	for id in installed.values():
		if not Catalog.is_indoor(id): Catalog.make(game,yard,id,front)
	if not flags&LANTERN: return null
	var pos := Vector3(-1.24,0,front+1.05)
	game.room_piece(yard,pos+Vector3(0,.76,0),Vector3(.13,1.52,.13),Color("#675346"))
	game.ball(pos+Vector3(0,1.54,0),Vector3(.35,.41,.35),Color("#ffdb78"),yard)
	var light := OmniLight3D.new()
	yard.add_child(light)
	light.position = pos+Vector3(0,1.63,0)
	light.light_color = Color("#ffbf6e")
	light.light_energy = .8
	light.omni_range = 4.8
	light.visible = lantern_on
	return light

static func build_fence(game: Node3D, yard: Node3D, first: Vector2, last: Vector2, fences: Array[Rect2]):
	var center := (first+last)*.5
	var origin := yard.global_position
	var rail := last-first
	var fence := Rect2(first,rail).grow(FENCE_WIDTH*.5)
	fences.append(fence.grow(.23))
	for height in [.32,.66]:
		game.room_piece(yard,Vector3(center.x,height,center.y)-origin,
			Vector3(absf(rail.x)+FENCE_WIDTH,.13,absf(rail.y)+FENCE_WIDTH),Color("#c7ad8b"))
	var count := ceili(rail.length()/1.32)
	# The horizontal rails already add the corner posts.
	var along_side := rail.y!=0.0
	for i in range(1 if along_side else 0,count if along_side else count+1):
		var post := first.lerp(last,float(i)/count)
		game.room_piece(yard,Vector3(post.x,.47,post.y)-origin,Vector3(.20,.94,.20),Color("#9b795b"))

static func build_front_walk(game: Node3D, yard: Node3D, site: Vector3, front: float, stones: bool):
	var center := yard.global_position
	var start := center+Vector3(0,0,front+.08)
	var steps := PackedVector3Array([start,Vector3(start.x,0,-5.2),Vector3(-1.0,0,-2.15),Vector3(0,0,.83)])
	if site != game.EscapePod.HOLE:
		var bend := Vector3(start.x,0,maxf(start.z+4.8,yard_bounds(site).end.y+1.0))
		steps = PackedVector3Array([start,bend,Vector3(signf(center.x)*111.6,0,bend.z)])
	var color := Color("#aa9d85") if stones else Color("#c4b498")
	game.town_strip(steps,.66,.062,color).reparent(yard,true)
	for i in range(1,steps.size()):
		var first := steps[i-1]
		var direction := steps[i]-first
		for j in range(1,int(direction.length()/.62)):
			var position := first+direction.normalized()*(j*.62)
			if stones and position.z<start.z+5.6: continue
			var seam: MeshInstance3D = game.room_piece(yard,position-center+Vector3(0,.063,0),Vector3(1.29,.01,.025),color.darkened(.17))
			seam.rotation.y = atan2(direction.x,direction.z)
			seam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func restore(saved_fixtures: int):
	fixtures = saved_fixtures
	rebuild()
