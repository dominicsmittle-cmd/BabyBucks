extends RefCounted
## Player 2's presence in the host's town when their live avatar is away.

const Lots := preload("res://LanCoopLots.gd")
const HomeLot := preload("res://HomeLot.gd")
const Motion := preload("res://ResidentMotion.gd")
const PlayerArt := preload("res://PlayerCharacter.gd")
const Trips := preload("res://ResidentTrips.gd")
const CHAT_RANGE := 3.0
const WALK_RANGE := 16.0
const WALK_SECONDS := 55.0

var world: Node3D
var dress: Callable
var actor: Node3D
var fallback: PlayerArt
var porch: Vector3
var gate: Vector3
var stroll: Vector3
var has_tent := false
var walk_until := 0.0
var blocked_seconds := 0.0
var gesture_until := 0.0
var greet_again := 0.0

func setup(game: Node3D, dress_avatar: Callable):
	world = game
	dress = dress_avatar

func move_in(look: PackedByteArray, bounds: Rect2, lot: int, tent: bool):
	clear()
	has_tent = tent
	var site: Vector3 = Lots.SITES[lot]
	gate = Vector3(bounds.get_center().x,0,HomeLot.yard_bounds(site).end.y)
	porch = world.clear_item_position(Vector3(bounds.get_center().x,0,bounds.end.y+1.0))
	if not porch.is_finite(): return
	stroll = porch
	var path := Trips.Outing.new()
	var side := 1.0 if site.x>0.0 else -1.0
	for offset in [Vector3(side*4.2,0,4.3),Vector3(-side*4.2,0,4.3),Vector3(0,0,4.8)]:
		var at: Vector3 = porch+offset
		path.route = PackedVector3Array([porch,at])
		if world.item_ground_is_clear(at) and Trips.first_leg_clear(world,path):
			stroll = at
			break
	actor = Node3D.new()
	actor.name = "OfflineCoopResident"
	world.add_child(actor)
	actor.position = porch
	actor.scale = world.alien.scale
	var model: Dictionary = dress.call(actor,look,"Player 2\nOffline")
	if model.is_empty():
		clear()
		return
	fallback = model.art
	actor.visible = world.day_time<world.CIVILIAN_EVENING

func clear():
	if is_instance_valid(actor):
		actor.hide()
		actor.queue_free()
	actor = null
	fallback = null
	walk_until = 0.0
	blocked_seconds = 0.0
	gesture_until = 0.0
	greet_again = 0.0

func advance(delta: float):
	if not is_instance_valid(actor): return
	var now: float = world.day_time
	var night: bool = now>=world.CIVILIAN_EVENING
	var player: Vector3 = world.alien.position
	if night or not walk_area_contains(player) or not world.technology.outdoor_safe(): walk_until = 0.0
	if night and not actor.visible: return
	actor.show()
	if not night and world.clock<gesture_until:
		face_player(delta)
		return
	var walking_together: bool = world.clock<walk_until
	var out_for_a_stroll: bool = now>=32.0 and now<66.0 and not world.rain_today
	var target := stroll if out_for_a_stroll else porch
	if walking_together: target = player
	var stop_at := 1.65 if walking_together else .14
	if has_tent and (actor.position.z<gate.z)!=(target.z<gate.z):
		var side := signf(target.z-gate.z)
		var waypoint := gate-Vector3(0,0,side*.75)
		if absf(actor.position.x-gate.x)<.25: waypoint = gate+Vector3(0,0,side*.75)
		target = waypoint
		stop_at = .04
	var gap := target-actor.position
	gap.y = 0.0
	var pace := 3.5 if walking_together else 1.9
	var before := actor.position
	var step := maxf(0.0,gap.length()-stop_at)
	if step>.01:
		actor.position = world.solid_walk(before,gap.normalized()*minf(step,pace*delta))
	var motion := actor.position-before
	var moved := motion.length()
	if moved>.001:
		actor.rotation.y = lerp_angle(actor.rotation.y,atan2(motion.x,motion.z),minf(1.0,delta*9.0))
	elif walking_together:
		face_player(delta)
	blocked_seconds = blocked_seconds+delta if walking_together and step>.1 and moved<.001 else 0.0
	if blocked_seconds>2.0: walk_until = 0.0
	world.animate_npc_stride(actor,moved,delta)
	var pose := Motion.Pose.REST if moved<.001 and not walking_together else Motion.Pose.IDLE
	Motion.set_pose(actor,pose)
	Motion.animate_mesh(actor,world.clock,1.0)
	if fallback: fallback.animate(delta,actor.get_meta("foot_phase",0.0),moved>.001)
	if night and actor.position.distance_to(porch)<.25: actor.hide()

func walk_area_contains(at: Vector3) -> bool:
	return at.distance_squared_to(porch)<=WALK_RANGE*WALK_RANGE and at.z>=porch.z-.7

func can_visit() -> bool:
	return is_instance_valid(actor) and actor.visible and actor.position.distance_squared_to(world.alien.position)<=CHAT_RANGE*CHAT_RANGE \
		and world.town_activities.town_ready() and world.technology.outdoor_safe() \
		and world.police_has_sight(actor.position,world.alien.position)

func offer_visit():
	var activities = world.town_activities
	if activities.prompt_offered or world.adventure.action.visible or not can_visit(): return
	if world.clock>=greet_again and world.clock>=walk_until:
		greet_again = world.clock+16.0
		gesture(Motion.Pose.WAVE,1.2)
	activities.offer("Hang out with Player 2",show_visit,"offline_player_two")

func show_visit():
	if not can_visit(): return
	world.town_activities.hide_prompt()
	gesture(Motion.Pose.TALK,1.2)
	var together: bool = world.clock<walk_until
	var text := "I’m taking it easy by the tent. Want to stretch our legs?" if has_tent \
		else "I’m still settling in after the landing. Want to stretch our legs?"
	if together: text = "It’s nice having company. I can stay out a little longer."
	var ui = world.technology
	ui.open_panel("Player 2","Offline friend",text)
	if together: ui.add_choice("Head back",end_walk)
	else: ui.add_choice("Take a walk",start_walk,not walk_area_contains(world.alien.position))
	ui.add_choice("Keep walking" if together else "See you later",ui.close_panel)

func start_walk():
	if not is_instance_valid(actor) or not walk_area_contains(world.alien.position): return
	walk_until = world.clock+WALK_SECONDS
	gesture(Motion.Pose.AGREE,.4)
	world.technology.close_panel()

func end_walk():
	walk_until = 0.0
	gesture(Motion.Pose.WAVE,1.0)
	world.technology.close_panel()

func gesture(pose: int, seconds: float):
	gesture_until = world.clock+seconds
	face_player(1.0)
	world.animate_walking_pose(actor,0.0)
	Motion.set_pose(actor,pose)
	Motion.animate_mesh(actor,world.clock,1.0)

func face_player(delta: float):
	var direction: Vector3 = world.alien.position-actor.position
	if direction.length_squared()>.05:
		actor.rotation.y = lerp_angle(actor.rotation.y,atan2(direction.x,direction.z),minf(1.0,delta*9.0))
