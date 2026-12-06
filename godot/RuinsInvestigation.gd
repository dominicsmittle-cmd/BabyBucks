extends RefCounted

const WorldExpansion := preload("res://WorldExpansion.gd")

const FRONT := (Vector3(-81.8,0,-157.9)+WorldExpansion.RUINS_SHIFT)
const CISTERN := (Vector3(-103.0,0,-157.0)+WorldExpansion.RUINS_SHIFT)
const HATCH := (Vector3(-79.5,0,-150.7)+WorldExpansion.RUINS_SHIFT)
const COMPUTER := Vector3(0,0,-2.45)
const EXIT_LINE := 3.45
const LADDER_EXIT := Vector3(3.38,0,-2.30)
const DUSK := 93.75
const DAY_PATH := 1
const NIGHT_PATH := 2
const TRACK := [(Vector3(-99.5,0,-154.8)+WorldExpansion.RUINS_SHIFT),(Vector3(-94.5,0,-152.5)+WorldExpansion.RUINS_SHIFT),(Vector3(-89.1,0,-149.8)+WorldExpansion.RUINS_SHIFT),
	(Vector3(-84.3,0,-149.0)+WorldExpansion.RUINS_SHIFT),(Vector3(-81.2,0,-150.3)+WorldExpansion.RUINS_SHIFT)]
const RECORDING := "Pilot Seven. I left your flight computer where the water used to run. When you clear the clouds, follow my signal. I knew you would come."
const STONE := Color("#6d736e")
const BRASS := Color("#b58c56")

const Catacombs := preload("res://RuinsCatacombs.gd")
var catacombs := Catacombs.new()

var world: Node3D
var room: Node3D
var environment: Environment
var previous_environment: Environment
var previous_sun := true
var tracks: Array[Node3D] = []
var playback: AudioStreamPlayer
var scan_step := -1
var routes := 0
var via_hatch := false

func build_vault(game: Node3D, interior: Node3D):
	world = game
	room = interior
	environment = Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("#172524")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#bbe0cc")
	environment.ambient_light_energy = .64
	var floor := piece(Vector3(0,-.085,0),Vector3(10,.17,8.5),STONE)
	floor.material_override = world.district_art.surface("stone",STONE)
	piece(Vector3(0,1.16,-4.16),Vector3(10,2.32,.36),STONE.darkened(.17))
	for row in range(4):
		for column in range(8):
			var x := -4.4+float(column)*1.25+float(row%2)*.17
			var tint := STONE.lightened(.025*float(posmod(column*3+row,5)))
			piece(Vector3(x,.3+float(row)*.55,-3.966),Vector3(1.18,.49,.12),tint)
	for side in [-1.0,1.0]:
		piece(Vector3(side*4.83,.54,0),Vector3(.34,1.08,8.5),STONE.darkened(.12))
		piece(Vector3(side*1.28,1.01,-3.45),Vector3(.42,2.02,.52),STONE.lightened(.14))
		piece(Vector3(side*2.6,.055,0),Vector3(.23,.11,7.7),BRASS.darkened(.27))
		for i in range(5):
			piece(Vector3(side*3.65,.035,i*1.42-2.45),Vector3(1.48,.072,1.34),STONE.lightened(.09))
	piece(Vector3(0,.18,-3.15),Vector3(2.25,.36,1.45),STONE.lightened(.11))
	piece(Vector3(0,2.03,-3.45),Vector3(3.03,.28,.57),STONE.lightened(.12))
	var seal := TorusMesh.new()
	seal.inner_radius = .33
	seal.outer_radius = .45
	var seal_mesh: MeshInstance3D = world.mesh_at(seal,Vector3(0,1.44,-3.82),BRASS,room)
	seal_mesh.rotation.x = PI/2
	for i in range(8):
		var theta := float(i)*TAU/8.0
		var ray := piece(Vector3(cos(theta)*.61,1.44+sin(theta)*.61,-3.81),Vector3(.19,.055,.038),BRASS)
		ray.rotation.z = theta
	for side in [-1.0,1.0]:
		piece(Vector3(3.38+side*.34,1.04,-3.94),Vector3(.072,2.08,.07),BRASS)
	for i in range(6):
		piece(Vector3(3.38,.2+i*.32,-3.94),Vector3(.73,.06,.075),BRASS)
	for x in [-3.81,3.81]:
		var lamp := OmniLight3D.new()
		room.add_child(lamp)
		lamp.position = Vector3(x,1.87,-1.8)
		lamp.light_color = Color("#86e0c0")
		lamp.light_energy = .95
		lamp.omni_range = 6.5
		var core := piece(lamp.position,Vector3(.19,.48,.18),Color("#81d6b5"))
		core.material_override.emission_enabled = true
		core.material_override.emission = Color("#81d6b5")
	world.fishing_shop_sign(room,"LADDER",Vector3(3.43,.73,-3.58))
	world.fishing_shop_sign(room,"SURFACE EXIT",Vector3(0,.25,4.08))

func piece(at: Vector3, dimensions: Vector3, tint: Color) -> MeshInstance3D:
	return world.room_piece(room,at,dimensions,tint)

func setup():
	catacombs.setup(world)
	playback = AudioStreamPlayer.new()
	playback.bus = &"Sound Effects"
	world.add_child(playback)
	playback.stream = preload("res://RuinsTransmission.ogg")
	playback.volume_db = -4.0
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color("#8cecd5")
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var path := CISTERN
	for step in TRACK:
		var target: Vector3 = world.clear_item_position(step)
		if not target.is_finite(): target = step
		target.y = world.ground_height(target)+.105
		var print_group := Node3D.new()
		world.add_child(print_group)
		print_group.position = target
		var heading: Vector3 = target-path
		print_group.rotation.y = atan2(heading.x,heading.z)
		path = target
		for j in range(4):
			var foot: MeshInstance3D = world.room_piece(print_group,Vector3((j%2-.5)*.22,0,(j-1.5)*.29),Vector3(.13,.018,.21),Color.WHITE)
			foot.material_override = glow
			foot.rotation.y = .11 if j%2==0 else -.11
		print_group.hide()
		tracks.append(print_group)

func decorate_hatch(marker: Node3D):
	world.room_piece(marker,Vector3(0,.14,0),Vector3(1.64,.28,1.47),STONE)
	world.room_piece(marker,Vector3(0,.29,0),Vector3(1.27,.11,1.10),STONE.darkened(.37))
	for z in [-.31,0,.31]:
		world.room_piece(marker,Vector3(0,.354,z),Vector3(1.12,.04,.071),BRASS.darkened(.22))
	world.room_piece(marker,Vector3(.21,.44,.17),Vector3(.29,.10,.077),BRASS)

func after_dark() -> bool:
	return world.day_time>=DUSK

func hatch_available() -> bool:
	return after_dark() and scan_step>=tracks.size()

func tick(can_walk: bool):
	var in_field: bool = world.active_business<0 and not world.escape_pod.inside and not world.inside_mode and not world.wall_map_open
	var tracing: bool = in_field and after_dark() and scan_step>=0
	if tracing and can_walk and scan_step<tracks.size() and world.alien.position.distance_squared_to(tracks[scan_step].position)<2.4*2.4:
		scan_step += 1
	for i in range(tracks.size()):
		tracks[i].visible = tracing and i<=scan_step+1
	if playback.playing and (not world.technology.panel.visible or world.technology.panel.heading.text!="Flight computer recording"):
		playback.stop()

func start_scan():
	if scan_step<0: scan_step = 0

func enter(from_hatch: bool):
	via_hatch = from_hatch
	routes |= NIGHT_PATH if from_hatch else DAY_PATH
	if from_hatch: world.teleport_player(room.position+LADDER_EXIT)
	previous_environment = world.view_camera.environment
	previous_sun = world.sunlight.visible
	world.view_camera.environment = environment
	world.sunlight.hide()

func leave():
	world.view_camera.environment = previous_environment
	world.sunlight.visible = previous_sun
	playback.stop()

func play_recording():
	playback.play()

func snapshot() -> Dictionary:
	return {"trail":scan_step,"routes":routes,"catacombs":catacombs.flags}

func valid_snapshot(value: Variant) -> bool:
	if not value is Dictionary: return false
	var step: Variant = value.get("trail",-1)
	var found: Variant = value.get("routes",0)
	var finds: Variant = value.get("catacombs",0)
	return finds is int and finds in range(Catacombs.FLAG_MASK+1) \
		and (not (finds&Catacombs.SEAL) or finds&Catacombs.LINTEL) \
		and step is int and step in range(-1,TRACK.size()+1) and found is int and found in range(4) \
		and (not (found&NIGHT_PATH) or step==TRACK.size())

func restore(data: Dictionary):
	catacombs.flags = data.get("catacombs",0)
	scan_step = data.get("trail",-1)
	routes = data.get("routes",0)
	via_hatch = false
	playback.stop()
	for track in tracks: track.hide()
