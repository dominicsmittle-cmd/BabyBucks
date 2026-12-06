extends RefCounted

const Motion := preload("res://ResidentMotion.gd")

enum Role { INVESTIGATOR, FIELD_AGENT, SPECIALIST }

class Unit:
	var actor: Node3D
	var marker: Label3D
	var transmitter: MeshInstance3D
	var role: Role
	var slot: int
	var verified := false
	var origin: Vector3
	var waypoint := Vector3.ZERO
	var sweep := 0
	var wait := 0.0
	var lost_path := 0.0
	var contact := 0.0
	var scan := 0.0
	var hold := 0.0

const ROSTER := [Role.INVESTIGATOR,Role.FIELD_AGENT,Role.SPECIALIST,Role.FIELD_AGENT,Role.FIELD_AGENT]
const MAX_HEAT := 12
const ROLES := ["Investigator","Field agent","Containment specialist"]
const JAM_RANGE := 8.0
const SEARCH_SECONDS := 29.0
const TRACK_SECONDS := 5.5
const REST_SECONDS := 10.0

var world: Node3D
var station: Vector3
var units: Array[Unit] = []
var radio_target := Vector3.INF
var direction := Vector3.FORWARD
var direction_sample := Vector3.INF
var search_left := 0.0
var track_left := 0.0
var dispatch_delay := 0.0
var grace := 0.0
var status := ""
var heat := 0
var last_incident_day := 0

func setup(game: Node3D, base: Vector3):
	world = game
	station = base

func reset():
	clear_units()
	radio_target = Vector3.INF
	direction = Vector3.FORWARD
	direction_sample = Vector3.INF
	search_left = 0.0
	track_left = 0.0
	dispatch_delay = 0.0
	grace = 0.0
	status = ""

func record_incident(weight: int):
	heat = mini(MAX_HEAT,heat+weight)
	last_incident_day = world.day

func next_day():
	if last_incident_day<world.day-1: heat = maxi(0,heat-1)
	if heat==0: last_incident_day = 0

func deployment() -> int:
	var visible_attention: int = world.adventure.attention
	var case_level := mini(ROSTER.size(),floori((heat+1)/2.0))
	return maxi(visible_attention,case_level)

func snapshot_case() -> Dictionary:
	return {"heat":heat,"last_incident_day":last_incident_day}

func valid_case(data: Variant, day: int) -> bool:
	if not data is Dictionary: return false
	var saved_heat: Variant = data.get("heat",0)
	var last_day: Variant = data.get("last_incident_day",0)
	return saved_heat is int and saved_heat in range(MAX_HEAT+1) and last_day is int and last_day>=0 and last_day<=day and (saved_heat>0)==(last_day>0)

func restore_case(data: Dictionary):
	heat = data.get("heat",0)
	last_incident_day = data.get("last_incident_day",0)

func search_seconds() -> float:
	return SEARCH_SECONDS+float(heat)*1.45

func clear_units():
	for unit in units: unit.actor.queue_free()
	units.clear()

func back_off(seconds: float):
	reset()
	grace = seconds

func report(at: Vector3):
	radio_target = at
	search_left = search_seconds()
	dispatch_delay = minf(dispatch_delay,1.8) if dispatch_delay>0.0 else 1.8
	for unit in units:
		unit.waypoint = at
		unit.wait = 0.0

func pursuing() -> bool:
	return track_left>0.0

func report_visual(at: Vector3):
	if not direction_sample.is_finite() or track_left<=0.0:
		direction_sample = at
	else:
		var travel := at-direction_sample
		travel.y = 0.0
		if travel.length_squared()>.30:
			direction = travel.normalized()
			direction_sample = at
	if track_left<=0.0: world.disguise.note("Task force has eyes on you • Get behind cover")
	track_left = TRACK_SECONDS+float(heat)*.19
	search_left = search_seconds()
	radio_target = at
	for unit in units: unit.waypoint = at

func unit_at(slot: int) -> Unit:
	for unit in units:
		if unit.slot==slot: return unit
	return null

func make_actor(parent: Node3D, at: Vector3, tint: Color, skin: int, hair: int, style: String) -> Node3D:
	var actor := Node3D.new()
	parent.add_child(actor)
	actor.position = at
	world.character_art.build(actor,tint,skin,hair,style)
	return actor

func make_marker(actor: Node3D, caption: String, tint: Color) -> Label3D:
	var label := Label3D.new()
	actor.add_child(label)
	label.position.y = 1.98
	label.text = caption
	label.font_size = 36
	label.pixel_size = .008
	label.outline_size = 10
	label.modulate = tint
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.hide()
	return label

func spawn_unit(slot: int, target: Vector3, here: Vector3) -> bool:
	var role: Role = ROSTER[slot]
	var at := Vector3.INF
	for i in range(18):
		var angle := float(i)*TAU/18.0+float(slot)*TAU/float(ROSTER.size())
		var offset := Vector3(cos(angle),0,sin(angle))*(16.0+float(i%3)*2.6)
		var candidate := target+offset
		candidate.y = world.ground_height(candidate)
		if candidate.distance_to(here)<14.0 or absf(candidate.y-here.y)>4.0: continue
		if world.area51.Compound.GROUNDS.has_point(Vector2(candidate.x,candidate.z)): continue
		if not world.item_ground_is_clear(candidate): continue
		if not world.can_step_on_land(candidate,candidate-offset.normalized()*.6): continue
		if units.any(func(unit: Unit): return unit.origin.distance_to(candidate)<6.0): continue
		at = candidate
		break
	if not at.is_finite(): return false
	var unit := Unit.new()
	unit.role = role
	unit.slot = slot
	unit.origin = at
	unit.waypoint = target
	var tint: Color = [Color("#667868"),Color("#20242b"),Color("#353c50")][role]
	unit.actor = make_actor(world,at,tint,2+slot*4,12+slot*4,"investigator" if role==Role.INVESTIGATOR else "agent")
	unit.marker = make_marker(unit.actor,ROLES[role],Color("#ffe5b9"))
	if role==Role.SPECIALIST:
		world.room_piece(unit.actor,Vector3(0,.81,-.19),Vector3(.34,.56,.18),Color("#232936"))
		world.room_piece(unit.actor,Vector3(-.11,1.23,-.24),Vector3(.038,.54,.047),Color("#242936"))
		var coil := TorusMesh.new()
		coil.inner_radius = .28
		coil.outer_radius = .33
		coil.rings = 18
		coil.ring_segments = 6
		unit.transmitter = world.mesh_at(coil,Vector3(0,1.55,-.22),Color("#ffbd66"),unit.actor)
		var material := unit.transmitter.material_override as StandardMaterial3D
		material.emission_enabled = true
		material.emission = Color("#efab56")
		unit.transmitter.hide()
	units.append(unit)
	return true

func update(delta: float) -> Node3D:
	status = ""
	var outdoors: bool = world.disguise.outdoors() and world.can_control_after_recall()
	if not outdoors:
		for unit in units:
			if not unit.actor.visible: continue
			unit.actor.hide()
			unit.contact = 0.0
			unit.scan = 0.0
			unit.hold = 0.0
			if unit.transmitter: unit.transmitter.hide()
		track_left = 0.0
		return null
	for unit in units: unit.actor.show()
	if not world.disguise.playable(): return null
	grace = maxf(0.0,grace-delta)
	if grace>0.0: return null
	track_left = maxf(0.0,track_left-delta)
	dispatch_delay = maxf(0.0,dispatch_delay-delta)
	var count := deployment()
	var here: Vector3 = world.alien.position
	for i in range(units.size()-1,-1,-1):
		if units[i].slot>=count or units[i].actor.position.distance_to(here)>64.0:
			units[i].actor.queue_free()
			units.remove_at(i)
	if count==0:
		reset()
		return null
	if radio_target==Vector3.INF and dispatch_delay<=0.0 and here.distance_to(station)<34.0:
		report(station)
	if radio_target==Vector3.INF: return null
	search_left = maxf(0.0,search_left-delta)
	if search_left<=0.0 or (units.is_empty() and here.distance_to(radio_target)>53.0):
		back_off(REST_SECONDS)
		world.disguise.note("The task force stood down",4.0)
		return null
	if dispatch_delay<=0.0 and here.distance_to(radio_target)<42.0:
		for slot in range(count):
			if unit_at(slot): continue
			dispatch_delay = maxf(1.1,2.4-float(heat)*.10) if spawn_unit(slot,radio_target,here) else .9
			break
	status = "Task force searching last sighting"
	var night: bool = world.disguise.at_night()
	var charged: bool = world.disguise.charging()
	for unit in units:
		var p := unit.actor.position
		var distance := p.distance_to(here)
		var range_now := (11.5 if night else 9.5) if unit.role==Role.INVESTIGATOR else (17.5 if night else 15.0)
		range_now += float(heat)*.17
		if world.westwood.is_sneaking(): range_now *= .75
		var sees: bool = distance<range_now and absf(p.y-here.y)<2.1 and world.police_has_sight(p,here)
		unit.contact = minf(3.0,unit.contact+delta) if sees else 0.0
		var capture_ready := false
		match unit.role:
			Role.INVESTIGATOR:
				investigate(unit,here,distance,sees,charged,delta)
			Role.FIELD_AGENT:
				capture_ready = pursue(unit,here,distance,sees,charged,delta)
			Role.SPECIALIST:
				support(unit,sees and distance<JAM_RANGE,charged,delta)
		charged = world.disguise.charging()
		if capture_ready: return unit.actor
		unit.marker.visible = sees and (unit.role!=Role.INVESTIGATOR or unit.contact>.55)
		move_unit(unit,here,delta)
	if pursuing() and status=="Task force searching last sighting":
		status = "Task force pursuit • Break line of sight"
	return null

func investigate(unit: Unit, here: Vector3, distance: float, sees: bool, charged: bool, delta: float):
	var scan_range := 3.1 if world.disguise.calibration>0.0 else 4.25
	unit.scan = minf(1.65,unit.scan+delta) if sees and (distance<scan_range or (charged and distance<7.0)) else maxf(0.0,unit.scan-delta*2.5)
	unit.marker.text = "Checking disguise" if unit.scan>0.0 else ROLES[unit.role]
	if unit.scan>0.0 and not pursuing(): status = "Investigator checking disguise • Move away"
	if unit.scan>=1.65:
		if not unit.verified:
			unit.verified = true
			world.disguise.report(here,"Investigator confirmed your disguise • Field team alerted")
		report_visual(here)
		unit.scan = .8
	elif world.adventure.attention>=2 and unit.contact>=.85:
		report_visual(here)
	if charged and unit.scan>=.58:
		world.disguise.report(here,"Investigator reported your recall • Field team alerted",2)
		world.disguise.interrupt("Investigator interrupted your recall")

func pursue(unit: Unit, here: Vector3, distance: float, sees: bool, charged: bool, delta: float) -> bool:
	if unit.contact>=maxf(.20,.38-float(heat)*.017) or (sees and pursuing()):
		report_visual(here)
		if charged and distance<6.0:
			world.area51.record_sighting(here,2)
			world.disguise.interrupt("Field agent interrupted your recall")
	unit.hold = unit.hold+delta if sees and pursuing() and distance<1.28 else maxf(0.0,unit.hold-delta*3.0)
	unit.marker.text = "Field agent • Restraining" if unit.hold>0.0 else ROLES[unit.role]
	if unit.hold>0.0: status = "Agent closing in • Keep moving"
	return unit.hold>=maxf(.43,.60-float(heat)*.014)

func support(unit: Unit, in_range: bool, charged: bool, delta: float):
	unit.transmitter.visible = in_range
	unit.transmitter.scale = Vector3.ONE*(1.2+.28*sin(world.clock*6.0))
	unit.marker.text = "Recall jammer" if in_range else ROLES[unit.role]
	if in_range: status = "Recall interference • Get behind cover"
	unit.scan = unit.scan+delta if in_range and charged else 0.0
	if unit.scan>=.55:
		world.area51.record_sighting(world.alien.position,2)
		world.disguise.interrupt("Containment specialist jammed the recall signal")
		unit.scan = 0.0

func move_unit(unit: Unit, here: Vector3, delta: float):
	var destination := unit.waypoint
	if unit.role==Role.INVESTIGATOR and unit.contact>.55: destination = here
	if pursuing():
		destination = radio_target
		if unit.role==Role.SPECIALIST: destination += direction*5.0+direction.cross(Vector3.UP)*4.0
		elif unit.role==Role.INVESTIGATOR: destination -= direction*2.0
		elif unit.slot>2 and unit.contact<.25:
			destination += direction*2.4+direction.cross(Vector3.UP)*(3.7 if unit.slot==3 else -3.7)
	var previous := unit.actor.position
	var heading := destination-previous
	heading.y = 0.0
	var tracking := pursuing() and unit.role!=Role.INVESTIGATOR
	var speed: float = 2.0
	if tracking: speed = (4.45 if unit.role==Role.FIELD_AGENT else 3.6)+float(heat)*.038
	var stop_range := 2.5 if unit.role==Role.INVESTIGATOR and unit.contact>0.0 else .17
	var step := heading.limit_length(speed*delta) if heading.length()>stop_range else Vector3.ZERO
	var next: Vector3 = world.solid_walk(previous,step)
	if step.length_squared()>.00001 and next.distance_to(previous)<step.length()*.30:
		var side := step.rotated(Vector3.UP,PI*.46 if unit.sweep%2==0 else -PI*.46)
		next = world.solid_walk(previous,side)
		if next.distance_to(previous)<step.length()*.30: next = world.solid_walk(previous,-side)
	next.y = world.ground_height(next)
	unit.actor.position = next
	var moved := next.distance_to(previous)>.001
	var facing := here-previous if unit.contact>0.0 else (next-previous if moved else heading)
	if facing.length_squared()>.01:
		unit.actor.rotation.y = lerp_angle(unit.actor.rotation.y,atan2(facing.x,facing.z),minf(delta*12.0,1.0))
	world.animate_walking_pose(unit.actor,sin(world.clock*(12.0 if tracking else 7.0))*.62 if moved else 0.0)
	var pose := Motion.Pose.IDLE
	if not moved and unit.contact>.3: pose = Motion.Pose.RADIO if unit.role!=Role.FIELD_AGENT else Motion.Pose.LISTEN
	Motion.set_pose(unit.actor,pose)
	Motion.animate_mesh(unit.actor,world.clock,0.0 if moved else 1.0)
	unit.lost_path = 0.0 if moved else unit.lost_path+delta
	if not pursuing() and (heading.length()<.65 or unit.lost_path>1.5):
		unit.wait += delta
		if unit.wait>=.8:
			unit.sweep += 1
			var angle := float(unit.sweep)*1.72+float(unit.slot)*TAU/float(ROSTER.size())
			unit.waypoint = radio_target+Vector3(cos(angle),0,sin(angle))*(3.5+float(unit.role)*2.4)
			unit.wait = 0.0
