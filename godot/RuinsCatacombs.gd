extends RefCounted

const WorldExpansion := preload("res://WorldExpansion.gd")

const Surface := preload("res://RuinsSurface.gd")
const Chapters := preload("res://StoryChapters.gd")
const Wildlife := preload("res://RuinsWildlife.gd")
const CELL := 11.0
const REACH := 2.25
const MAP := [
	"   vvvv",
	"  vvvvvv",
	"  vv  vvv",
	"  vvv  vv",
	"     lll",
	"  cccggg  eee",
	" cccc ggg eeee",
	" c cc   ggee",
	" ccc ccc   ee",
	"  cccccc",
	"    c ccttt",
	"  ccc   tttt",
	"  cccc  tt t",
	"   ctttttttt",
	"      tttt",
]
const PORTALS := [Surface.ENTRANCE,Surface.DRAIN,Surface.EXCAVATION]
const ARRIVALS := [Vector2i(2,5),Vector2i(9,14),Vector2i(12,5)]
const PORTAL_NAMES := ["Descend into the catacombs","Enter the flood tunnels","Enter the survey excavation"]
const FLOOR_COLORS := {
	"c":Color("#555851"),"t":Color("#435d58"),"g":Color("#656254"),
	"l":Color("#574f49"),"v":Color("#6e6251"),"e":Color("#5c5853"),
}
const WALL_COLORS := {
	"c":Color("#757367"),"t":Color("#536f66"),"g":Color("#73715e"),
	"l":Color("#706352"),"v":Color("#a18963"),"e":Color("#6f6457"),
}
const MARKERS := [
	[Vector2i(1,7),Vector3(0,0,.5),"Read the burial lintel","The carved reed drinks first. The moon rises. The spring returns."],
	[Vector2i(9,12),Vector3(0,0,.8),"Read the pump register","The flood tunnel drained into Eastbank. Someone wired an alien regulator into the pumps. At night or in wet weather, the overflow grate on the east wall glows."],
	[Vector2i(7,5),Vector3(0,0,-1.3),"Inspect the sealed chamber","A reed, moon and spring are etched into the seal. The burial lintel records their order."],
	[Vector2i(12,8),Vector3(0,0,.5),"Read the field recorder","Graywater Survey, last shift. We followed the pulses here from Eastbank. The thing in the passage waited until we split up."],
	[Vector2i(3,12),Vector3(0,0,-1.5),"Search the burial niche","Old survey silver is wrapped in a strip of faded cloth."],
	[Vector2i(6,14),Vector3(0,0,.6),"Search the tunnel locker","The sealed compartment held an original pump fitting."],
	[Vector2i(3,0),Vector3(0,0,.6),"Open the ancient vault cache","The blue lattice in the chest pulses in time with your pod."],
	[Vector2i(13,6),Vector3(0,0,.5),"Search the abandoned supply case","A survey medallion was left inside the equipment case."],
	[Vector2i(8,3),Vector3(0,0,1.0),"Read the resonance plate","The lattice recognized your ship’s signal. The Graywater pumps served as a transmitter as well as a waterworks."],
]
const CACHE_VALUES := [85.0,140.0,650.0,220.0]
const CACHE_PARTS := [1,2,4,2]
const LINTEL := 1
const SEAL := 2
const REGISTER := 4
const RECORDER := 8
const RESONANCE := 16
const FLAG_MASK := 31
const TOWER_CACHE := 16
const COURT_CACHE := 32
const PERSONAL_CACHE_MASK := 63
const VAULT_SHARDS := 30
const SCOUT_PATH := [
	(Vector3(-150,0,-172)+WorldExpansion.RUINS_SHIFT),(Vector3(-142,0,-171)+WorldExpansion.RUINS_SHIFT),(Vector3(-138,0,-169)+WorldExpansion.RUINS_SHIFT),
	(Vector3(-132,0,-172)+WorldExpansion.RUINS_SHIFT),(Vector3(-129,0,-165)+WorldExpansion.RUINS_SHIFT),(Vector3(-135,0,-165)+WorldExpansion.RUINS_SHIFT),
	(Vector3(-141,0,-163)+WorldExpansion.RUINS_SHIFT),(Vector3(-150,0,-163)+WorldExpansion.RUINS_SHIFT),
]

var world: Node3D
var room: Node3D
var darkness: Environment
var previous_environment: Environment
var previous_sun := true
var seal: Node3D
var survey_door: Node3D
var underground_audio: AudioStreamPlayer3D
var rumble_left := 2.4
var flags := 0
var entry := 0
var built := false
var wildlife := Wildlife.new()
var scout: Node3D
var scout_phase := 0.0
var drain_light: MeshInstance3D
var glow_material := StandardMaterial3D.new()
var blank_mesh := BoxMesh.new()
var batches := {}
var marker := -1
var surface_action := -1
var tick_time := 0.0

func setup(game: Node3D):
	world = game
	wildlife.setup(world)
	darkness = Environment.new()
	darkness.background_mode = Environment.BG_COLOR
	darkness.background_color = Color("#111d21")
	darkness.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	darkness.ambient_light_color = Color("#d0ddda")
	darkness.ambient_light_energy = .64
	glow_material.albedo_color = Color("#afe8c8")
	glow_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	drain_light = world.ball(Surface.DRAIN+Vector3.UP*.38,Vector3(.62,.14,.58),Color.WHITE)
	drain_light.material_override = glow_material
	drain_light.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	drain_light.hide()

func inside() -> bool:
	return world.active_business==world.RUINS_CATACOMBS

static func center(tile: Vector2i) -> Vector3:
	return Vector3((tile.x-7)*CELL,0,(tile.y-7)*CELL)

static func tile_at(at: Vector3) -> Vector2i:
	return Vector2i(floori(at.x/CELL+7.5),floori(at.z/CELL+7.5))

static func zone(tile: Vector2i) -> String:
	if tile.y<0 or tile.y>=MAP.size() or tile.x<0 or tile.x>=MAP[tile.y].length():
		return " "
	return MAP[tile.y][tile.x]

static func edge_open(a: Vector2i, b: Vector2i) -> bool:
	var first := zone(a)
	var second := zone(b)
	if first==" " or second==" ": return false
	if first==second: return true
	var pair := first+second
	if pair in ["gl","lg"]: return a.x==7 and b.x==7
	if pair in ["vl","lv"]: return a.x==7 and b.x==7
	if pair in ["eg","ge"]: return a.y==7 and b.y==7
	return pair in ["cg","gc","ct","tc"]

func chapter() -> int:
	return world.adventure.chapters.current()

func permitted(kind: String) -> bool:
	if kind in ["l","v"]:
		return bool(flags&SEAL) and chapter()>=Chapters.Chapter.MYSTERY
	if kind=="e":
		return chapter()>=Chapters.Chapter.CONSPIRACY
	return kind!=" "

func portal_ready(index: int) -> bool:
	match index:
		1: return world.rain_today or world.adventure.chapters.fog_active() or world.adventure.ruins.after_dark()
		2: return permitted("e")
		_: return true

func surface_exit(index: int = -1) -> Vector3:
	return PORTALS[entry if index<0 else index]+Vector3(0,0,1.34)

func enter(index: int):
	entry = index
	if not built: build_room()
	rumble_left = 2.4
	previous_environment = world.view_camera.environment
	previous_sun = world.sunlight.visible
	world.view_camera.environment = darkness
	world.sunlight.hide()
	world.view_camera.size = 14.7
	world.teleport_player(room.position+center(ARRIVALS[index])+Vector3(0,0,1.7))
	world.update_business_room(0.0)

func leave():
	room.hide()
	underground_audio.stop()
	world.view_camera.environment = previous_environment
	world.sunlight.visible = previous_sun

func valid_remote(at: Vector3) -> bool:
	var local := at-room.position
	return absf(local.y)<2.0 and zone(tile_at(local))!=" "

func walk(from: Vector3, step: Vector3) -> Vector3:
	var count := maxi(1,ceili(step.length()/.32))
	var stride := step/count
	for i in range(count):
		from = walk_axis(from,Vector3(stride.x,0,0))
		from = walk_axis(from,Vector3(0,0,stride.z))
	return from

func walk_axis(from: Vector3, step: Vector3) -> Vector3:
	var next := from+step
	var before := tile_at(from)
	var after := tile_at(next)
	# A small buffer keeps the player's shoulders out of the masonry.
	var probe := tile_at(next+step.normalized()*.32)
	if before!=probe and (not edge_open(before,probe) or not permitted(zone(probe))):
		return from
	if before!=after and (not edge_open(before,after) or not permitted(zone(after))):
		return from
	return next

func build_room():
	built = true
	room.name = "RuinsCatacombs"
	for y in range(MAP.size()):
		for x in range(MAP[y].length()):
			var tile := Vector2i(x,y)
			var kind := zone(tile)
			if kind==" ": continue
			var at := center(tile)
			var ground: Color = FLOOR_COLORS[kind]
			var wall: Color = WALL_COLORS[kind]
			piece(at+Vector3.DOWN*.15,Vector3(CELL+.03,.30,CELL+.03),ground)
			for offset in [-3.4,0.0,3.4]:
				piece(at+Vector3(offset,.016,0),Vector3(3.26,.037,1.15),wall.darkened(.17))
			for direction in [Vector2i.UP,Vector2i.LEFT,Vector2i.DOWN,Vector2i.RIGHT]:
				if edge_open(tile,tile+direction): continue
				var edge := at+Vector3(direction.x,0,direction.y)*CELL*.5
				# Low cutaway walls on the camera-facing edges preserve visibility.
				var high: float = 2.65 if direction in [Vector2i.UP,Vector2i.LEFT] else .72
				var size := Vector3(CELL,.66,.32) if direction.x==0 else Vector3(.32,.66,CELL)
				for row in range(ceili(high/.66)):
					var tint := wall if row%2==0 else wall.darkened(.08)
					piece(edge+Vector3.UP*(.32+row*.65),size,tint)
			for offset in [-4.3,4.3]:
				piece(at+Vector3(offset,.36,-3.9),Vector3(.64,.72,.72),wall.lightened(.11))
			if posmod(x+2*y,5)==0: lamp(at+Vector3(4.3,.86,-3.9),wall.lightened(.40))
			if kind=="t":
				piece(at+Vector3(2.7,.035,.15),Vector3(1.4,.04,8.8),Color("#4c7d73"))
	for i in range(ARRIVALS.size()):
		var at := center(ARRIVALS[i])
		piece(at+Vector3.UP*.13,Vector3(2.1,.25,1.55),WALL_COLORS[zone(ARRIVALS[i])])
		world.fishing_shop_sign(room,["SANCTUARY LADDER","OVERFLOW GRATE","SURVEY SHAFT"][i],at+Vector3.UP*.75)
		lamp(at+Vector3(1.35,.68,0),Color("#a6ceaa"))
	for i in range(MARKERS.size()):
		var at := marker_at(i)
		var tint: Color = Color("#9c8161") if i in range(4,8) else Color("#658b7a")
		piece(at+Vector3.UP*.22,Vector3(.99,.44,.68),tint)
		lamp(at+Vector3.UP*.49,tint.lightened(.5))
	seal = barrier(center(Vector2i(7,5))+Vector3(0,0,-CELL*.5),0.0,Color("#776b59"))
	survey_door = barrier(center(Vector2i(9,7))+Vector3(CELL*.5,0,0),PI*.5,Color("#6d5549"))
	decorate_wings()
	underground_audio = AudioStreamPlayer3D.new()
	underground_audio.bus = &"Sound Effects"
	underground_audio.stream = wildlife.make_cue()
	underground_audio.volume_db = -20.0
	underground_audio.pitch_scale = .48
	underground_audio.unit_size = 14.0
	underground_audio.max_distance = 27.0
	room.add_child(underground_audio)
	for x in [5,6]:
		piece(center(Vector2i(x,5))+Vector3(0,1.1,-CELL*.5),Vector3(CELL,2.2,.36),Color("#776b59"))
	for tile in [Vector2i(5,1),Vector2i(4,11),Vector2i(11,7),Vector2i(6,6)]:
		lamp(center(tile)+Vector3(2.8,.70,-1.9),Color("#b7a47c"))
	flush_batches()

func barrier(at: Vector3, yaw: float, tint: Color) -> Node3D:
	var door := Node3D.new()
	room.add_child(door)
	door.position = at
	door.rotation.y = yaw
	for i in range(7):
		var stone: MeshInstance3D = world.room_piece(door,Vector3((i-3)*CELL/7.0,1.1,0),
			Vector3(CELL/7.0-.03,2.2,.36),tint)
		stone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return door

func decorate_wings():
	for tile in [Vector2i(1,6),Vector2i(2,8),Vector2i(4,12),Vector2i(6,10)]:
		var at := center(tile)
		for x in [-3.6,-1.2,1.2,3.6]:
			piece(at+Vector3(x,.21,-3.2),Vector3(1.4,.44,1.8),Color("#64665a"))
			piece(at+Vector3(x,.47,-3.2),Vector3(1.2,.09,1.63),Color("#858177"))
	for tile in [Vector2i(8,11),Vector2i(7,13),Vector2i(10,13)]:
		var at := center(tile)
		for x in [-3.3,3.3]:
			piece(at+Vector3(x,.55,-1.7),Vector3(1.34,1.12,3.15),Color("#415751"))
			piece(at+Vector3(x,1.16,-1.7),Vector3(1.47,.18,3.31),Color("#60726a"))
			piece(at+Vector3(x,.33,2.3),Vector3(.31,.34,4.65),Color("#8d7251"))
	for tile in [Vector2i(11,6),Vector2i(12,6),Vector2i(12,8)]:
		var at := center(tile)
		for x in [-3.1,-1.55,1.55]:
			piece(at+Vector3(x,.31,-3.7),Vector3(1.1,.64,.88),Color("#7d6852"))
			piece(at+Vector3(x,.67,-3.7),Vector3(1.14,.08,.92),Color("#998164"))
	for tile in [Vector2i(3,0),Vector2i(4,1),Vector2i(6,2),Vector2i(8,3)]:
		var at := center(tile)
		for x in [-3.9,3.9]:
			piece(at+Vector3(x,.78,-1.9),Vector3(.74,1.58,.74),Color("#85765c"))
			lamp(at+Vector3(x,1.71,-1.9),Color("#beac75"))

func piece(at: Vector3, size: Vector3, tint: Color):
	var key := [Vector2i(floori(at.x/25.0),floori(at.z/25.0)),tint]
	if not batches.has(key): batches[key] = []
	batches[key].append(Transform3D(Basis.from_scale(size),at))

func flush_batches():
	for key in batches:
		var transforms: Array = batches[key]
		var multi := MultiMesh.new()
		multi.mesh = blank_mesh
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.instance_count = transforms.size()
		for i in range(transforms.size()):
			multi.set_instance_transform(i,transforms[i])
		var node := MultiMeshInstance3D.new()
		node.multimesh = multi
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.material_override = world.district_art.surface("stone",key[1])
		room.add_child(node)
	batches.clear()

func lamp(at: Vector3, tint: Color):
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var core: MeshInstance3D = world.room_piece(room,at,Vector3(.24,.41,.24),tint)
	core.material_override = material
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func marker_at(index: int) -> Vector3:
	return center(MARKERS[index][0])+MARKERS[index][1]

func marker_near(local: Vector3) -> int:
	for i in range(MARKERS.size()):
		if local.distance_squared_to(marker_at(i))<REACH*REACH:
			return i
	return -1

func exit_near(local: Vector3) -> int:
	for i in range(ARRIVALS.size()):
		if local.distance_squared_to(center(ARRIVALS[i]))<REACH*REACH: return i
	return -1

func update_room(delta: float, step: Vector3, direction: Vector3):
	var local := walk(world.alien.position-room.position,step)
	world.alien.position = room.position+local
	if step.length_squared()>.00001: world.alien.rotation.y = atan2(direction.x,direction.z)
	world.alien_stride += delta*9.0*minf(1.0,step.length()/maxf(delta*2.8,.001))
	world.animate_walking_pose(world.alien,sin(world.alien_stride)*.62 if step.length_squared()>.00001 else 0.0)
	var focus: Vector3 = world.alien.position+Vector3.UP*.7
	var camera: Camera3D = world.view_camera
	camera.position = focus+Vector3(6,15,22)
	camera.look_at(focus)
	var names := {"c":"Burial Catacombs","t":"Overflow Tunnels","g":"Chamber of the Seal","l":"Resonance Passage","v":"Ancient Vault","e":"Graywater Excavation"}
	world.alien_status.text = names.get(zone(tile_at(local)),"Catacombs")
	seal.visible = not permitted("l")
	survey_door.visible = not permitted("e")
	rumble_left -= delta
	if rumble_left<=0.0:
		rumble_left = 15.0
		underground_audio.position = local+Vector3(-5,1,-6)
		underground_audio.play()
	marker = marker_near(local)
	world.apply_home_actions([MARKERS[marker][2] if marker>=0 else "","","Climb to the surface" if exit_near(local)>=0 else ""])
	world.update_main_building_controls(room,delta)

func room_action(index: int):
	if not world.technology.field_safe(): return
	var local: Vector3 = world.alien.position-room.position
	if index==2:
		var exit := exit_near(local)
		if exit<0: return
		entry = exit
		world.leave_business_room()
	elif index==0:
		var found := marker_near(local)
		if found>=0: inspect(found)

func inspect(index: int):
	var notes = world.technology
	var words: String = MARKERS[index][3]
	if index in range(4,8):
		var cache := index-4
		if claim_cache(1<<cache,CACHE_VALUES[cache],CACHE_PARTS[cache]):
			words += " Recovered $%d and %d scrap metal." % [CACHE_VALUES[cache],CACHE_PARTS[cache]]
			if cache==2:
				var bonus := mini(VAULT_SHARDS,world.neith.SHARD_LIMIT-world.neith.shards)
				world.neith.shards += bonus
				if bonus>0: words += " The lattice held %d Pyrite Shards." % bonus
		else:
			words = "You already emptied this cache."
		notes.open_panel(MARKERS[index][2],"Catacomb salvage",words)
	else:
		match index:
			0: flags |= LINTEL
			1: flags |= REGISTER
			3: flags |= RECORDER
			8: flags |= RESONANCE
		if index==2 and chapter()<Chapters.Chapter.MYSTERY:
			words = "The seal is dead. The signal has to return to the old waterworks before the dials will turn."
		if index==2 and flags&SEAL: words = "The seal is open. The stone passage leads to the vault."
		notes.open_panel(MARKERS[index][2],"Under the Overgrown Ruins",words)
		if index==2 and not flags&SEAL and chapter()>=Chapters.Chapter.MYSTERY:
			for answer in ["Moon, spring, reed","Reed, moon, spring","Spring, reed, moon"]:
				notes.add_choice(answer,solve.bind(answer))
	notes.add_choice("Close",notes.close_panel)

func solve(answer: String):
	if not inside() or marker_near(world.alien.position-room.position)!=2 or chapter()<Chapters.Chapter.MYSTERY: return
	var notes = world.technology
	if answer=="Reed, moon, spring" and flags&LINTEL:
		flags |= SEAL
		seal.hide()
		notes.open_panel("Seal released","Chamber of the Seal","You hear counterweights drop. The passage is open.")
	else:
		notes.open_panel("The dials reset","Chamber of the Seal","Check the burial lintel in the west catacombs for the order.")
	notes.add_choice("Close",notes.close_panel)

func claim_cache(bit: int, cash: float, scrap: int) -> bool:
	if world.ruins_caches&bit: return false
	world.ruins_caches |= bit
	world.recycling_cash += cash
	world.collected_litter[3] += scrap
	world.refresh_recycling_hud()
	return true

func update_surface(delta: float, ready: bool):
	surface_action = -1
	var at: Vector3 = world.alien.position
	var outdoors: bool = world.active_business<0 and not world.inside_mode and not world.escape_pod.inside
	var nearby := outdoors and Surface.AREA.grow(5.0).has_point(Vector2(at.x,at.z))
	drain_light.visible = nearby and portal_ready(1)
	if drain_light.visible: drain_light.scale.y = .8+.25*sin(tick_time*4.0)
	wildlife.tick(delta,nearby,ready and not world.shop_life.panel.visible)
	if not nearby:
		if is_instance_valid(scout): scout.hide()
		return
	tick_time += delta
	update_scout(delta)
	if not ready: return
	for i in range(PORTALS.size()):
		if at.distance_squared_to(PORTALS[i])<REACH*REACH and (i!=1 or portal_ready(1)):
			surface_action = i
			return
	if at.distance_squared_to(((Vector3(-111,Surface.TERRACE_HEIGHT,-189)+WorldExpansion.RUINS_SHIFT)+WorldExpansion.RUINS_SHIFT))<REACH*REACH:
		surface_action = 3
	elif at.distance_squared_to((Vector3(-151,0,-148)+WorldExpansion.RUINS_SHIFT))<REACH*REACH:
		surface_action = 4

func surface_label() -> String:
	if surface_action<0: return ""
	if surface_action==3: return "Search the lookout parapet"
	if surface_action==4: return "Search under the broken wall"
	return PORTAL_NAMES[surface_action] if portal_ready(surface_action) else "Inspect the survey gate"

func use_surface():
	if surface_action<0 or not world.technology.outdoor_safe(): return
	var notes = world.technology
	if surface_action==3 or surface_action==4:
		var lookout := surface_action==3
		var bit := TOWER_CACHE if lookout else COURT_CACHE
		var cash := 72.0 if lookout else 45.0
		var claimed := claim_cache(bit,cash,1)
		notes.open_panel(surface_label(),"Overgrown Ruins","Recovered $%d and a piece of scrap." % cash if claimed else "The cache is empty.")
		notes.add_choice("Close",notes.close_panel)
		return
	if not portal_ready(surface_action):
		notes.open_panel("Survey gate","Graywater Excavation","Fresh boot prints lead into the shaft. The emergency lock responds to the Graywater investigation.")
		notes.add_choice("Close",notes.close_panel)
		return
	world.enter_business_room(world.RUINS_CATACOMBS)
	enter(surface_action)

func update_scout(delta: float):
	var at: Vector3 = world.alien.position
	if at.distance_squared_to(SCOUT_PATH[2])>32.0*32.0:
		if is_instance_valid(scout): scout.hide()
		return
	if not is_instance_valid(scout):
		scout = Node3D.new()
		world.add_child(scout)
		scout.set_meta("no_character_shadow",true)
		world.ball(Vector3(0,.89,0),Vector3(.63,.78,.39),Color("#655445"),scout)
		world.ball(Vector3(0,1.59,0),Vector3(.28,.34,.27),Color("#bf9b78"),scout)
		world.room_piece(scout,Vector3(0,1.79,0),Vector3(.43,.15,.42),Color("#6c7758"))
		for x in [-.16,.16]:
			world.room_piece(scout,Vector3(x,.30,0),Vector3(.16,.53,.21),Color("#504b46"))
		world.room_piece(scout,Vector3(0,1.02,-.23),Vector3(.39,.53,.26),Color("#957c41"))
	var present: bool = world.day%3==0 and not world.adventure.ruins.after_dark()
	scout.visible = present
	if not present: return
	scout_phase = fposmod(scout_phase+delta*.36,SCOUT_PATH.size())
	var index := floori(scout_phase)
	var next: Vector3 = SCOUT_PATH[(index+1)%SCOUT_PATH.size()]
	var origin: Vector3 = SCOUT_PATH[index]
	scout.position = origin.lerp(next,fmod(scout_phase,1.0))+Vector3.UP*absf(sin(scout_phase*24.0))*.07
	scout.rotation.y = atan2(next.x-origin.x,next.z-origin.z)
