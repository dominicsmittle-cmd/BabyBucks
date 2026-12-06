extends RefCounted
## Ambient scenes run off the town clock, even when nobody is watching.

const Motion := preload("res://ResidentMotion.gd")
const Trips := preload("res://ResidentTrips.gd")
const FLIGHT := [Vector3(-8,0,22.7),Vector3(-15.6,0,22.7),Vector3(-18.8,0,22.7),
	Vector3(-21.3,0,22.7),Vector3(-21.3,0,19.6),Vector3(-21.3,0,13.0)]
const DROP_POINT := 2
const TOM_RECOVERS := 1.5

var world: Node3D
var runner: Node3D
var carton: Node3D
var van: Node3D
var tom_line: Label3D
var van_line: Label3D
var last_chase_day := 0
var last_van_day := 0
var chase_started := 0.0
var runner_step := -1
var tom_step := -1
var recovery_ends := 0.0
var returning := false

func setup(game: Node3D):
	world = game
	runner = Node3D.new()
	runner.name = "Shoplifter"
	world.add_child(runner)
	world.build_cozy_person(runner,Color("#98794b"),null,"resident",3)
	runner.hide()
	carton = Node3D.new()
	world.add_child(carton)
	world.room_piece(carton,Vector3(0,.17,0),Vector3(.48,.34,.34),Color("#d7a95e"))
	world.room_piece(carton,Vector3(0,.347,0),Vector3(.14,.016,.35),Color("#eaddae"))
	carton.position = FLIGHT[DROP_POINT]+Vector3(0,0,.34)
	carton.hide()
	tom_line = world.town_activities.label_at(world,Vector3.ZERO,"",31)
	van_line = world.town_activities.label_at(world,Vector3.ZERO,"Dark windows. No plates.",31)
	hide_cues()

func tick(delta: float):
	if world.lan_coop.playing():
		if tom_step>=0: reset_chase()
		return
	var day: int = world.day
	var time: float = world.day_time
	var chase_time := 27.0+float(day%3)*8.0
	if day>=2 and day%2==0 and last_chase_day<day and time>=chase_time and time<chase_time+6.0:
		begin_chase()
	advance_runner(delta)
	var watched: bool = world.area51.task_force.deployment()>0
	var van_time := 36.0+float(day%3)*8.0
	if day>=3 and (watched or day%3==0) and last_van_day<day and time>=van_time and time<van_time+8.0:
		send_van(1.0 if day%2==0 else -1.0)

func begin_chase() -> bool:
	var tom: Node3D = world.shop_owners[0]
	if last_chase_day==world.day or not tom.visible or world.shop_owned[0] or is_instance_valid(world.fuel_active): return false
	var route := Trips.Outing.new()
	route.route = PackedVector3Array([tom.position])
	route.route.append_array(PackedVector3Array(FLIGHT))
	if not Trips.first_leg_clear(world,route): return false
	last_chase_day = world.day
	chase_started = world.clock
	runner_step = 1
	tom_step = 0
	recovery_ends = 0.0
	returning = false
	runner.position = FLIGHT[0]
	runner.rotation.y = -PI/2.0
	runner.show()
	world.resident_life.react_to_chase(runner)
	return true

func advance_runner(delta: float):
	if runner_step<0: return
	if world.clock-chase_started<.6:
		pose(runner,Motion.Pose.STARTLED)
		return
	pose(runner,Motion.Pose.IDLE)
	if not world.walk_npc(runner,FLIGHT[runner_step],delta,5.3): return
	if runner_step==DROP_POINT: carton.show()
	runner_step += 1
	if runner_step==FLIGHT.size():
		runner_step = -1
		runner.hide()

func move_tom(tom: Node3D, delta: float) -> bool:
	if tom_step<0: return false
	if world.clock<recovery_ends:
		pose(tom,Motion.Pose.REPAIR)
		return true
	if returning: carton.hide()
	pose(tom,Motion.Pose.IDLE)
	if not world.walk_npc(tom,FLIGHT[tom_step],delta,2.35 if returning else 4.6): return true
	if returning:
		tom_step -= 1
		if tom_step<0:
			world.tom_waypoint = 1
			world.tom_pause = .65
	elif tom_step==DROP_POINT:
		if not carton.visible: return true
		returning = true
		recovery_ends = world.clock+TOM_RECOVERS
	else:
		tom_step += 1
	return true

func pose(actor: Node3D, gesture: int):
	Motion.set_pose(actor,gesture)
	world.sync_cozy_arms(actor)
	Motion.animate_mesh(actor,world.clock,0.0 if gesture==Motion.Pose.IDLE else 1.0)

func send_van(direction: float) -> bool:
	if last_van_day==world.day or is_instance_valid(van) or world.traffic.size()>=9: return false
	var entry: float = -direction*world.TRAFFIC_PORTAL
	if not world.traffic_entry_clear(direction,entry): return false
	van = world.spawn_civilian_car(direction,entry,1,0,true)
	last_van_day = world.day
	return true

func update_cues():
	hide_cues()
	if not world.town_activities.town_ready() or not world.technology.outdoor_safe() or world.lan_coop.playing(): return
	if tom_step>=0:
		var tom: Node3D = world.shop_owners[0]
		if near(tom,8.0):
			tom_line.position = tom.position+Vector3(0,2.48,0)
			tom_line.text = "At least I got it back." if returning else "Hey! That’s mine!"
			tom_line.show()
	if is_instance_valid(van) and near(van,8.0):
		van_line.position = van.position+Vector3(0,2.0,0)
		van_line.show()

func near(actor: Node3D, reach: float) -> bool:
	var here: Vector3 = world.alien.position
	return actor.position.distance_squared_to(here)<reach*reach and world.police_has_sight(actor.position,here)

func hide_cues():
	tom_line.hide()
	van_line.hide()

func reset_chase():
	if tom_step>=0:
		var tom: Node3D = world.shop_owners[0]
		tom.position = FLIGHT[0]
		pose(tom,Motion.Pose.IDLE)
		world.tom_waypoint = 1
		world.tom_pause = .65
	runner_step = -1
	tom_step = -1
	runner.hide()
	carton.hide()
	tom_line.hide()

func snapshot() -> Dictionary:
	return {"shoplift":last_chase_day,"van":last_van_day}

func valid_snapshot(saved: Variant, day: int) -> bool:
	if not saved is Dictionary: return false
	for key in ["shoplift","van"]:
		var value: Variant = saved.get(key,0)
		if not value is int or value<0 or value>day: return false
	return true

func restore(saved: Dictionary):
	reset_chase()
	if is_instance_valid(van):
		world.traffic.erase(van)
		van.queue_free()
	van = null
	last_chase_day = saved.get("shoplift",0)
	last_van_day = saved.get("van",0)
	hide_cues()
