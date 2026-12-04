extends RefCounted

const District := preload("res://WestDistricts.gd")
const Mine := preload("res://QuarryMine.gd")
const Pod := preload("res://EscapePod.gd")
const CLOSING := 93.75
const SEARCH_SECONDS := 50.0
const SHIFT := [Vector3(-3.8,0,-6.8),Vector3(-4.4,0,-10.8),Vector3(-2.5,0,-14.7),
	Vector3(2.6,0,-14.5),Vector3(3.8,0,-10.35),Vector3(2.8,0,-5.9),Vector3(0,0,-3.45)]
const FRONT_POST := District.MINE_EXIT+Vector3(1.9,0,2.4)
const GATE_FOOTPRINT := Rect2(District.MINE_DOOR.x-1.18,District.MINE_DOOR.z-.66,2.36,.42)
const COVER_CORNERS := [Vector3(-2.15,0,-12.2),Vector3(-2.15,0,-9.48),Vector3(-.08,0,-12.2),
	Vector3(-.08,0,-9.48),Vector3(-.08,0,-8.82),Vector3(1.81,0,-8.82),Vector3(-.08,0,-6.94),Vector3(1.81,0,-6.94)]

enum Report { CLEAR, SEARCHING, FILED, DIVERTED, STOWED }

var world: Node3D
var mara: Node3D
var outside_mara: Node3D
var badge: Label3D
var outside_badge: Label3D
var mine_gate: Node3D
var hatch_lamp: StandardMaterial3D
var bypass_lamp: StandardMaterial3D
var hatch: Node3D
var patrol_step := 0
var patrol_pause := 0.0
var bypass := 0
var report := Report.CLEAR
var search_left := 0.0
var last_station := 0
var added_attention := 0
var regulator_stowed := false
var service_arrival := false

func setup(game: Node3D):
	world = game
	var mine: Node3D = world.quarry_mine.room
	mara = build_worker(mine)
	mara.position = SHIFT[0]
	outside_mara = build_worker(world)
	outside_mara.position = FRONT_POST+Vector3(1.8,0,0)
	badge = build_badge(mara)
	outside_badge = build_badge(outside_mara)
	mine_gate = Node3D.new()
	world.add_child(mine_gate)
	mine_gate.position = District.MINE_DOOR+Vector3(0,0,-.47)
	for i in range(9):
		world.room_piece(mine_gate,Vector3((i-4)*.239,1.02,0),Vector3(.083,2.03,.11),Mine.STEEL)
	for y in [.37,1.69]:
		world.room_piece(mine_gate,Vector3(0,y,0),Vector3(2.2,.086,.13),Mine.STEEL)
	var sign := Label3D.new()
	mine_gate.add_child(sign)
	sign.position = Vector3(0,1.32,.13)
	sign.text = "CLOSED"
	sign.font_size = 25
	sign.pixel_size = .012
	update_shift()

func build_worker(parent: Node3D) -> Node3D:
	var worker := Node3D.new()
	parent.add_child(worker)
	var appearance := RandomNumberGenerator.new()
	appearance.seed = 48231
	world.build_cozy_person(worker,Color("#a67742"),appearance,"worker")
	worker.hide()
	return worker

func build_badge(worker: Node3D) -> Label3D:
	var label := Label3D.new()
	worker.add_child(label)
	label.position.y = 2.05
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 37
	label.pixel_size = .0068
	label.modulate = Color("#fff1cc")
	return label

func build_hatch(game: Node3D, marker: Node3D):
	hatch = marker
	game.room_piece(marker,Vector3(0,.115,0),Vector3(1.68,.23,1.51),Mine.ROCK)
	game.room_piece(marker,Vector3(0,.27,0),Vector3(1.46,.14,1.23),Mine.STEEL)
	for i in range(5):
		game.room_piece(marker,Vector3(0,.35,(i-2)*.19),Vector3(1.24,.035,.044),Color("#b99861"))
	for side in [-1.0,1.0]:
		for z in [-.48,.48]:
			game.room_piece(marker,Vector3(side*.80,.39,z),Vector3(.08,.78,.08),Mine.STEEL)
		game.room_piece(marker,Vector3(side*.80,.78,0),Vector3(.095,.085,1.15),Mine.STEEL)
	var lamp: MeshInstance3D = game.room_piece(marker,Vector3(0,.51,-.58),Vector3(.24,.18,.125),Color.WHITE)
	hatch_lamp = lamp.material_override
	hatch_lamp.emission_enabled = true
	hatch_lamp.emission_energy_multiplier = .76

func after_hours() -> bool:
	return world.day_time>=CLOSING

func gate_blocks(from: Vector3, to: Vector3) -> bool:
	return GATE_FOOTPRINT.has_point(Vector2(to.x,to.z)) and not GATE_FOOTPRINT.has_point(Vector2(from.x,from.z)) and after_hours()

func update_shift():
	var open := after_hours()
	mine_gate.visible = open
	mara.visible = world.active_business==world.QUARRY_MINE and not open
	outside_mara.visible = world.active_business<0 and report in [Report.SEARCHING,Report.FILED]
	var lamp_color := Color("#70cb99") if open else Color("#d68b68")
	hatch_lamp.albedo_color = lamp_color
	hatch_lamp.emission = lamp_color
	var bypass_color := Color("#70cb99") if bypass==2 else (Color("#e6bb6f") if open else Color("#d68b68"))
	bypass_lamp.albedo_color = bypass_color
	bypass_lamp.emission = bypass_color

func tick(delta: float):
	update_shift()
	if world.technology.panel.visible or world.escape_pod.storage.visible or world.load_menu.visible \
		or world.options_menu.visible or world.settings_panel.visible or world.wall_map_open or world.sleeping_transition \
		or world.bus_picker.visible or world.appearance_menu.visible or world.home_computer_open or world.shop_life.panel.visible:
		return
	if report==Report.SEARCHING:
		search_left = maxf(0.0,search_left-delta)
		if search_left==0.0:
			report = Report.FILED
			raise_attention()
			notice("Mara reported the unusual equipment. Check the PDA.")
	if mara.visible: patrol(delta)
	if outside_mara.visible and outside_mara.position.distance_squared_to(world.alien.position)<24.0*24.0:
		world.walk_npc(outside_mara,FRONT_POST,delta,2.0)
		outside_badge.text = "Mara Vale • Watching the entrance"

func patrol(delta: float):
	if report==Report.SEARCHING:
		badge.text = "Mara Vale • Searching"
		var station: Node3D = world.adventure.sites[last_station]
		walk_mara(station.position+Vector3(0,0,1.25),delta)
		return
	if report==Report.DIVERTED:
		badge.text = "Mara Vale • Checking the east shaft"
		walk_mara(Mine.SERVICE_SPAWN+Vector3(0,0,-1.1),delta)
		return
	if report==Report.FILED:
		badge.text = "Mara Vale • Watching the entrance"
		walk_mara(Vector3(0,0,3.4),delta)
		return
	badge.text = "Mara Vale • Quarry foreperson"
	if patrol_pause>0.0:
		patrol_pause -= delta
		return
	if world.walk_npc(mara,SHIFT[patrol_step],delta,1.8):
		patrol_pause = 1.65
		patrol_step = (patrol_step+1)%SHIFT.size()
		mara.rotation.y = atan2(-mara.position.x,-12.0-mara.position.z)

func walk_mara(target: Vector3, delta: float):
	var mine = world.quarry_mine
	if mine.has_sight(mara.position,target):
		world.walk_npc(mara,target,delta,2.1)
		return
	var closest := INF
	var next := mara.position
	for corner: Vector3 in COVER_CORNERS:
		if corner.distance_squared_to(mara.position)<.08 or not mine.has_sight(mara.position,corner): continue
		var distance := mara.position.distance_to(corner)+corner.distance_to(target)
		if not mine.has_sight(corner,target): distance += 12.0
		if distance>=closest: continue
		closest = distance
		next = corner
	world.walk_npc(mara,next,delta,2.1)

func can_see_tools() -> bool:
	if world.active_business!=world.QUARRY_MINE or after_hours() or report!=Report.CLEAR: return false
	var player: Vector3 = world.alien.position-world.quarry_mine.room.position
	var offset := player-mara.position
	var reach := 3.1 if world.adventure.shroud else 7.2
	if offset.length_squared()>reach*reach: return false
	var facing := Vector3(sin(mara.rotation.y),0,cos(mara.rotation.y))
	if offset.length_squared()>1.5*1.5 and facing.dot(offset.normalized())<.15: return false
	return world.quarry_mine.has_sight(mara.position,player)

func use_tools(station: int) -> bool:
	if not can_see_tools(): return false
	last_station = station
	search_left = SEARCH_SECONDS
	report = Report.SEARCHING
	raise_attention()
	notice("Mara Vale saw your tools. She’s checking the mine.")
	return true

func raise_attention():
	var story = world.adventure
	if story.attention<story.MAX_ATTENTION:
		story.attention += 1
		added_attention += 1

func resolve_report(outcome: Report):
	report = outcome
	search_left = 0.0
	world.adventure.attention -= added_attention
	added_attention = 0

func notice(message: String):
	world.recycle_notice = message
	world.recycle_notice_time = 7.0
	world.refresh_recycling_hud()

func status() -> String:
	match report:
		Report.SEARCHING: return "Mara Vale is checking the %s. About %ds until she reports it. Send a decoy from the service controls, or hide the recovered regulator in the pod lockbox." % [
			world.adventure.SITE_LABELS[last_station].to_lower(),ceili(search_left)]
		Report.FILED: return "Mara Vale reported the equipment and is watching the main entrance. Hiding the regulator in the pod lockbox gives her less to go on."
		Report.DIVERTED: return "Mara followed the decoy signal to the east ventilation shaft. She dropped the search."
		Report.STOWED: return "The regulator was hidden in the pod lockbox. Mara’s search has cooled."
		_: return "Mara Vale patrols the mine on the day shift. Keep her turned away or use the ore cart and crate for cover."

func enter_service():
	if not after_hours(): return
	world.technology.close_panel()
	world.enter_business_room(world.QUARRY_MINE)
	service_arrival = true
	world.teleport_player(world.quarry_mine.room.position+Mine.SERVICE_SPAWN)

func hatch_exit() -> Vector3:
	var at := hatch.global_position+Vector3(0,0,-1.25)
	at.y = world.ground_height(at)
	return at

func leave():
	service_arrival = false

func wait_for_closing():
	world.day_time = CLOSING
	world.refresh_day_hud()
	world.update_daylight()
	update_shift()

func advance_bypass(vent: bool) -> String:
	if not after_hours() or bypass==2: return ""
	if vent:
		bypass = 1
		return "Pressure bled. The feed circuit is ready to bypass."
	if bypass==1:
		bypass = 2
		return "The bypass lamp turned green. The sealed regulator is ready to remove."
	return "The feed breaker tripped. Bleed pressure through the vent first."

func decoy():
	if report!=Report.SEARCHING: return
	resolve_report(Report.DIVERTED)
	notice("Decoy sent to the east shaft. Mara dropped the search.")

func stash(deposit: bool):
	regulator_stowed = deposit
	if deposit and report in [Report.SEARCHING,Report.FILED]:
		resolve_report(Report.STOWED)
		notice("Regulator hidden. Mara’s report lost its lead.")

func next_day():
	report = Report.CLEAR
	search_left = 0.0
	last_station = 0
	added_attention = 0
	patrol_step = 0
	patrol_pause = 0.0
	mara.position = SHIFT[0]
	outside_mara.position = FRONT_POST+Vector3(1.8,0,0)
	update_shift()

func snapshot() -> Dictionary:
	return {"bypass":bypass,"report":report,"search_left":search_left,"station":last_station,
		"attention":added_attention,"stowed":regulator_stowed}

func valid_snapshot(data: Variant, has_regulator: bool, attention: int) -> bool:
	if not data is Dictionary: return false
	for key in ["bypass","report","station","attention"]:
		if not data.get(key,0) is int: return false
	var time: Variant = data.get("search_left",0.0)
	var stage: int = data.get("report",0)
	var heat: int = data.get("attention",0)
	var stowed: Variant = data.get("stowed",false)
	return data.get("bypass",0) in range(3) and stage in range(5) and data.get("station",0) in range(3) \
		and (time is float or time is int) and is_finite(time) and time>=0.0 and time<=SEARCH_SECONDS \
		and (time>0.0)==(stage==Report.SEARCHING) and heat in range(mini(attention,2)+1) \
		and (heat==0 or stage in [Report.SEARCHING,Report.FILED]) and stowed is bool and (not stowed or has_regulator)

func restore(data: Dictionary):
	next_day()
	bypass = data.get("bypass",0)
	report = data.get("report",Report.CLEAR)
	search_left = data.get("search_left",0.0)
	last_station = data.get("station",0)
	added_attention = data.get("attention",0)
	regulator_stowed = data.get("stowed",false)
	service_arrival = false
	update_shift()
