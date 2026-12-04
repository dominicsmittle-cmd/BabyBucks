extends Node

const Catalog := preload("res://HouseCatalog.gd")

const NAMES := ["Tent","Salvaged shed","Workshop house","Brick estate"]
const CASH := [15.0,38.0,100.0]
const SALVAGE_CASH := [7.0,24.0,72.0]
const MATERIAL := [3,6,10]
const WIDTHS := [0.0,4.0,5.3,7.0]
const DEPTHS := [0.0,3.4,4.2,5.0]
const HEIGHTS := [0.0,2.25,2.9,3.9]
const WALLS := [Color("#a8967b"),Color("#a98256"),Color("#6a9993"),Color("#d9c0a0")]
const ROOFS := [Color("#6e7367"),Color("#748088"),Color("#536977"),Color("#514f61")]
const PATH := 1
const LANTERN := 2

var world: Node3D
var level := 0
var fixtures := 0
var center: Vector3
var shell: Node3D
var room_trim: Node3D
var extras: Node3D
func setup(game: Node3D):
	world = game
	var at: Vector2 = world.tent_footprint.get_center()
	center = Vector3(at.x,0,at.y)
	rebuild()

func can_upgrade(salvage: bool) -> bool:
	if not world.starter_home or level>=3: return false
	var price: float = SALVAGE_CASH[level] if salvage else CASH[level]
	return world.cash_cents()>=roundi(price*100) and (not salvage or world.collected_litter[material_kind()]>=MATERIAL[level])

func material_kind() -> int:
	return 2 if level==0 else 3

func spend(kind: int, amount: int, cash: float) -> bool:
	if world.cash_cents()<roundi(cash*100) or world.collected_litter[kind]<amount: return false
	world.collected_litter[kind] -= amount
	world.recycling_cash = (world.cash_cents()-roundi(cash*100))/100.0
	return true

func upgrade(use_salvage: bool):
	if not can_upgrade(use_salvage): return
	if not spend(material_kind(),MATERIAL[level] if use_salvage else 0,SALVAGE_CASH[level] if use_salvage else CASH[level]): return
	level += 1
	rebuild()
	world.social.notice("Your %s is ready." % NAMES[level].to_lower())

func add_path():
	if not world.starter_home or fixtures&PATH: return
	var use_material: bool = world.collected_litter[2]>=3
	if not spend(2,3 if use_material else 0,0.0 if use_material else 2.0): return
	fixtures |= PATH
	rebuild()

func add_lamp():
	if not world.starter_home or fixtures&LANTERN: return
	var use_material: bool = world.collected_litter[3]>=2
	if not spend(3,2 if use_material else 0,0.0 if use_material else 4.0): return
	fixtures |= LANTERN
	rebuild()

func footprint() -> Rect2:
	if level==0: return world.tent_footprint
	var span := Vector2(WIDTHS[level],DEPTHS[level])
	return Rect2(Vector2(center.x,center.z)-span*.5,span)

func home_name() -> String:
	return NAMES[level]

func rebuild():
	for piece in [shell,extras,room_trim]:
		if is_instance_valid(piece):
			piece.hide()
			piece.queue_free()
	shell = Node3D.new()
	world.add_child(shell)
	shell.position = center
	extras = Node3D.new()
	world.add_child(extras)
	extras.position = center
	room_trim = Node3D.new()
	world.interior_room.add_child(room_trim)
	world.tent.visible = world.starter_home and level==0
	if not world.starter_home: return
	if level>0: build_home()
	var front := footprint().end.y-center.z
	build_front_walk(front)
	if fixtures&PATH and not world.house_installed.has(9):
		for i in range(7):
			var pos := Vector3(sin(i*.75)*.20,.105,front+1.3+float(i)*.65)
			world.room_piece(extras,pos,Vector3(1.46,.13,.48),Color("#a8977d").lightened(float(i%3)*.08))
	if fixtures&LANTERN and not world.house_installed.has(8):
		var pos := Vector3(-1.24,0,front+1.05)
		world.room_piece(extras,pos+Vector3(0,.76,0),Vector3(.13,1.52,.13),Color("#675346"))
		world.ball(pos+Vector3(0,1.54,0),Vector3(.35,.41,.35),Color("#ffdb78"),extras)
		var light := OmniLight3D.new()
		extras.add_child(light)
		light.position = pos+Vector3(0,1.63,0)
		light.light_color = Color("#ffbf6e")
		light.light_energy = .8
		light.omni_range = 4.8
	for slot in world.house_installed:
		var id: int = world.house_installed[slot]
		Catalog.make(world,room_trim if Catalog.group(id)<5 else extras,id,front)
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

func build_home():
	var w: float = WIDTHS[level]
	var d: float = DEPTHS[level]
	var h: float = HEIGHTS[level]
	var wall: Color = WALLS[level]
	var roof: Color = ROOFS[level]
	world.room_piece(shell,Vector3(0,.1,0),Vector3(w+.16,.20,d+.24),Color("#877c70"))
	world.room_piece(shell,Vector3(0,h*.5,0),Vector3(w,h,d),wall)
	var ridge: MeshInstance3D = world.mesh_at(PrismMesh.new(),Vector3(0,h+.32,0),roof,shell)
	ridge.scale = Vector3(w+.39,.84 if level<3 else 1.18,d+.43)
	var z := d*.5
	var trim := Color("#e3cda6")
	for side in [-1.0,1.0]:
		world.room_piece(shell,Vector3(side*(w*.5-.11),h*.52,z+.028),Vector3(.14,h*.99,.14),trim)
	for course in range(1,int(h/.27)):
		var y := course*.27
		world.room_piece(shell,Vector3(w*.25+.28,y,z+.014),Vector3(w*.50-.59,.035,.05),wall.darkened(.20))
		world.room_piece(shell,Vector3(-w*.25-.28,y,z+.014),Vector3(w*.50-.59,.035,.05),wall.darkened(.20))
	world.room_piece(shell,Vector3(0,h-.08,z+.09),Vector3(w+.16,.17,.20),trim)
	world.room_piece(shell,Vector3(0,.08,z+.48),Vector3(1.31,.16,.65),Color("#a4967e"))
	world.room_piece(shell,Vector3(0,.99,z+.02),Vector3(.88,1.79,.12),Color("#594e4a"))
	world.room_piece(shell,Vector3(.31,.84,z+.10),Vector3(.10,.07,.06),Color("#e1bd77"))
	for side in [-1.0,1.0]:
		var x: float = side*w*.29
		world.room_piece(shell,Vector3(x,1.40,z+.04),Vector3(.76,.64,.13),Color("#e4d6ae"))
		world.room_piece(shell,Vector3(x,1.40,z+.12),Vector3(.57,.46,.05),Color("#678996"))
		world.room_piece(shell,Vector3(x,1.40,z+.16),Vector3(.043,.46,.04),Color("#ded9bc"))
		world.room_piece(shell,Vector3(x,1.40,z+.16),Vector3(.57,.047,.04),trim)
		world.room_piece(shell,Vector3(x,1.05,z+.18),Vector3(.89,.11,.29),roof)
		if level>=2:
			world.room_piece(shell,Vector3(x,.98,z+.24),Vector3(.69,.20,.26),Color("#856650"))
			for offset in [-.21,0.0,.21]:
				world.ball(Vector3(x+offset,1.115,z+.28),Vector3(.19,.19,.19),Color("#719259"),shell)
		if level>=2:
			world.room_piece(shell,Vector3(side*.91,.77,z+.68),Vector3(.13,1.54,.13),Color("#dbcaac"))
	if level==1:
		for i in range(7):
			var height := .29+i*.26
			world.room_piece(shell,Vector3(-w*.5-.01,height,0),Vector3(.065,.09,d),wall.darkened(.18))
	else:
		world.room_piece(shell,Vector3(0,1.72,z+.43),Vector3(2.2,.13,1.07),roof)
	if level==3:
		world.room_piece(shell,Vector3(w*.25,h+.38,-d*.24),Vector3(.51,.91,.57),Color("#9f6653"))
		for side in [-1.0,1.0]:
			world.room_piece(shell,Vector3(side*w*.23,2.95,z+.03),Vector3(.91,.79,.075),Color("#e1d0aa"))
			world.room_piece(shell,Vector3(side*w*.23,2.95,z+.086),Vector3(.67,.58,.039),Color("#698996"))
	world.room_piece(room_trim,Vector3(0,.048,0),Vector3(5.8,.13,4.8),wall.darkened(.12))
	world.room_piece(room_trim,Vector3(1.38,.38,-2.20),Vector3(.98,.72,.42),wall)
	world.room_piece(room_trim,Vector3(1.38,.74,-2.20),Vector3(1.02,.10,.45),roof)
	for x in [1.13,1.63]:
		world.room_piece(room_trim,Vector3(x,.39,-1.972),Vector3(.42,.58,.050),wall.lightened(.16))
		world.room_piece(room_trim,Vector3(x+.11,.4,-1.934),Vector3(.05,.077,.035),Color("#b58c5d"))
	for y in [.20,.53]:
		world.room_piece(room_trim,Vector3(.11,y,-2.38),Vector3(5.65,.053,.036),wall.darkened(.16))
	if level>=2:
		world.room_piece(room_trim,Vector3(-2.65,.43,1.23),Vector3(.37,.87,1.13),wall)
		world.room_piece(room_trim,Vector3(-2.65,.87,1.23),Vector3(.40,.12,1.19),roof)

func restore(saved_level: int, saved_fixtures: int):
	level = saved_level
	fixtures = saved_fixtures
	rebuild()
