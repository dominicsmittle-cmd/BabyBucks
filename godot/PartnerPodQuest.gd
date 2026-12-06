extends RefCounted

const Lots := preload("res://LanCoopLots.gd")
const Trips := preload("res://ResidentTrips.gd")
const Motion := preload("res://ResidentMotion.gd")
const Pod := preload("res://EscapePod.gd")
const TITLE := "Wrong Number from Space"
const KEY_NAME := "Pod Link Key"
const HAT := 6
const SHELTER_AT := Vector3(-42.2,0,59.8)
const PIER_AT := Vector3(24,0,83.6)
const CALL_TIME := 13.0
const LAST_CALL := 74.0
const TONES := [false,false,true]
enum Step { WAITING, INVITATION, SHELTER, PIER, PARCEL, WORKBENCH, LINKED }

var world: Node3D
var step := Step.WAITING
var visit: Trips.Outing
var visitor: Node3D
var visit_day := 0
var invitation: Label3D
var prop: Node3D
var access_hatch: Node3D
var tones_played := 0

func setup(game: Node3D):
	world = game
	invitation = world.town_activities.label_at(world,Vector3.ZERO,"Hey! Come here!",34)
	prop = Node3D.new()
	world.add_child(prop)
	world.room_piece(prop,Vector3(0,.20,0),Vector3(.54,.40,.42),Color("#808a9b"))
	world.room_piece(prop,Vector3(0,.408,0),Vector3(.14,.02,.43),Color("#ffc56b"))
	access_hatch = Node3D.new()
	world.add_child(access_hatch)
	world.escape_pod.build_hatch(access_hatch,Vector3.ZERO,.085)
	hide_cues()

func hide_cues():
	invitation.hide()
	prop.hide()
	access_hatch.hide()

func known() -> bool:
	return step>=Step.SHELTER

func linked() -> bool:
	return step==Step.LINKED or world.lan_coop.is_guest() and world.lan_coop.shared_pod_link

func partner_access() -> Vector3:
	var bounds: Rect2 = world.lan_coop.lots.other_bounds
	if not bounds.has_area(): return Vector3.INF
	return world.clear_item_position(Vector3(bounds.get_center().x,0,bounds.end.y+1.25))

func host_front() -> Vector3:
	var bounds: Rect2 = world.lot.footprint()
	return world.clear_item_position(Vector3(bounds.get_center().x,0,bounds.end.y+1.45))

func rare_morning(day: int, lot: int) -> bool:
	return day>=5 and posmod(day+lot*3,12)==8

func advance_visit(delta: float) -> bool:
	var buddy = world.lan_coop.offline_resident
	if not is_instance_valid(buddy.actor) or not world.starter_home:
		visit = null
		visitor = null
		return false
	if visitor!=buddy.actor: visit = null
	if visit:
		if step!=Step.INVITATION or world.day!=visit_day or world.day_time>=LAST_CALL:
			Trips.turn_back(visit)
		if Trips.advance(world,visitor,visit,world.clock,delta,3.4):
			visit = null
			Motion.set_pose(visitor,Motion.Pose.IDLE)
			return false
		var waving := Trips.at_destination(visit)
		Motion.set_pose(visitor,Motion.Pose.WAVE if waving else Motion.Pose.IDLE)
		if waving:
			buddy.face_player(delta)
			Motion.animate_mesh(visitor,world.clock,1.0)
		return true
	if step>Step.INVITATION or world.day_time<CALL_TIME or world.day_time>=LAST_CALL or visit_day==world.day: return false
	var lot: int = world.coop_player_two.lot
	if step==Step.WAITING and not rare_morning(world.day,lot): return false
	visit_day = world.day
	var to := host_front()
	if not to.is_finite(): return false
	var porch: Vector3 = buddy.porch
	var cross_x := 117.0 if lot==0 else -117.0
	var outing := Trips.Outing.new()
	var outside: Vector3 = buddy.gate+Vector3(0,0,.9) if buddy.has_tent else porch
	outing.route = PackedVector3Array([buddy.actor.position,porch,outside,Vector3(cross_x,0,outside.z),
		Vector3(cross_x,0,1.8),Vector3(to.x,0,1.8),to])
	if not Trips.first_leg_clear(world,outing): return false
	outing.stay_seconds = INF
	outing.next_point = 1
	visit = outing
	visitor = buddy.actor
	buddy.walk_until = 0.0
	step = Step.INVITATION
	return true

func update_view():
	hide_cues()
	if not world.technology.outdoor_safe() or not world.alien.visible: return
	var access := partner_access() if linked() or step==Step.PARCEL else Vector3.INF
	if linked() and access.is_finite():
		access_hatch.position = access
		access_hatch.show()
	if step==Step.INVITATION and Trips.at_destination(visit) and is_instance_valid(visitor):
		if near(visitor.position,10.0):
			invitation.position = visitor.position+Vector3(0,2.72,0)
			invitation.show()
		if ready_at(visitor.position): world.town_activities.offer("Talk to Player 2",offer_intro,"partner_pod_intro")
	elif step in [Step.SHELTER,Step.PIER,Step.PARCEL]:
		var at := SHELTER_AT if step==Step.SHELTER else (PIER_AT if step==Step.PIER else access)
		if not at.is_finite(): return
		prop.position = at
		prop.show()
		if ready_at(at):
			var words: String = ["Read the bus receipt","Tune the lake receiver","Open the misdelivered parcel"][step-Step.SHELTER]
			world.town_activities.offer(words,interact.bind(step),"partner_pod/"+str(step))

func near(at: Vector3, distance: float = 2.7) -> bool:
	return at.distance_squared_to(world.alien.position)<distance*distance and world.police_has_sight(at,world.alien.position)

func ready_at(at: Vector3) -> bool:
	return world.town_activities.town_ready() and world.technology.outdoor_safe() and near(at)

func offer_intro():
	if step!=Step.INVITATION or not Trips.at_destination(visit) or not is_instance_valid(visitor) or not ready_at(visitor.position): return
	world.town_activities.hide_prompt()
	world.technology.open_panel(TITLE,"Player 2",
		"Both pods keep paging ‘Captain Quack.’ Mine even printed a bus ticket. I’m pretty sure that’s nobody’s real name. Want to see what got crossed?")
	world.technology.add_choice("Follow the signal",accept)
	world.technology.add_choice("Maybe later",world.technology.close_panel)

func accept():
	if step!=Step.INVITATION: return
	step = Step.SHELTER
	world.technology.goals.discover(world.technology.goals.pod_link_quest(),true)
	show_log()

func interact(expected: int):
	if step!=expected or not ready_at(details().at): return
	world.town_activities.hide_prompt()
	match step:
		Step.SHELTER:
			step = Step.PIER
			show_page("The bus receipt","‘Captain Quack, collect your parcel at the lake receiver.’ Someone scribbled the call underneath. Two short beeps, then one long one.")
		Step.PIER:
			tones_played = 0
			show_receiver("The receiver is waiting for three tones. The receipt said two short, then one long.")
		Step.PARCEL:
			step = Step.WORKBENCH
			show_page("A delivery for Captain Quack","Inside is a rubber duck in a little pilot cap and an older pod relay. Take the relay to your own pod’s repair console.")

func show_receiver(words: String):
	world.technology.open_panel(TITLE,"Maple Lake receiver",words)
	world.technology.add_choice("Short beep",play_tone.bind(false))
	world.technology.add_choice("Long beep",play_tone.bind(true))
	world.technology.add_choice("Step away",world.technology.close_panel)

func play_tone(long_tone: bool):
	if step!=Step.PIER or not world.technology.panel.visible or not near(PIER_AT): return
	if TONES[tones_played]!=long_tone:
		tones_played = 0
		show_receiver("That didn’t match. It reset to the first tone. Try two short beeps, then one long one.")
		return
	tones_played += 1
	if tones_played<TONES.size():
		show_receiver("The receiver accepted %d of 3 tones." % tones_played)
		return
	step = Step.PARCEL
	show_page("Signal traced","‘Parcel delivered to the other crash site. Please retrieve from the front path.’ At least now you know where to look.")

func assemble():
	var pod = world.escape_pod
	if step!=Step.WORKBENCH or not pod.inside or pod.visiting_partner or not pod.near_workstation(world.alien.position-Pod.ORIGIN): return
	step = Step.LINKED
	if not world.hat_owned.has(HAT): world.hat_owned.append(HAT)
	world.technology.goals.update_tracked_route()
	show_page("Delivery complete","You received the Captain Quack Cap and built a Pod Link Key. Step into the teleport tube and choose the other pod to travel there.")

func show_page(subtitle: String, words: String):
	world.technology.open_panel(TITLE,subtitle,words)
	world.technology.add_choice("Close",world.technology.close_panel)

func show_log():
	var next := details()
	show_page(next.label,next.bring)

func details() -> Dictionary:
	match step:
		Step.SHELTER: return {"label":"Read the bus receipt","bring":"Check the old bus shelter west of Community Plaza.","at":SHELTER_AT}
		Step.PIER: return {"label":"Tune the lake receiver","bring":"Find the first pier at Maple Lake. Play two short beeps, then one long beep.","at":PIER_AT}
		Step.PARCEL: return {"label":"Find the parcel","bring":"Look on the front path at Player 2’s lot.","at":partner_access()}
		Step.WORKBENCH: return {"label":"Build the Pod Link Key","bring":"Take the old relay to your pod’s repair console.","at":world.escape_pod.hole()}
	return {"label":"Delivery complete","bring":"Use the teleport tube to visit the other pod.","at":world.escape_pod.hole()}

func snapshot() -> Dictionary:
	return {"step":step}

func valid_snapshot(data: Variant, partner: Variant) -> bool:
	if not data is Dictionary: return false
	var saved: Variant = data.get("step",Step.WAITING)
	return saved is int and saved in Step.values() and (saved==Step.WAITING or partner is Dictionary and partner.get("landed",false)==true)

func restore(data: Dictionary):
	step = data.get("step",Step.WAITING)
	visit = null
	visitor = null
	visit_day = 0
	tones_played = 0
	hide_cues()
