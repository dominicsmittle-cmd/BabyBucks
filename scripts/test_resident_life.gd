extends SceneTree

const GAME := preload("res://Main.tscn")
const Life := preload("res://ResidentLife.gd")
const Motion := preload("res://ResidentMotion.gd")

var failures := 0
var town: Node3D

func _initialize():
	call_deferred("run")

func check(value: bool, message: String) -> bool:
	if not value:
		failures += 1
		printerr(message)
	return value

func choose(label: String):
	for button in town.technology.actions.find_children("*","Button",true,false):
		if button is Button and button.text==label:
			button.pressed.emit()
			return
	check(false,"Missing resident dialogue choice: "+label)

func run():
	town = GAME.instantiate()
	root.add_child(town)
	town.set_process(false)
	town.save_ready = false
	town.escape_pod.reset()
	town.alien.show()
	town.starter_home = true
	town.lot.rebuild()
	town.day = 3
	town.day_time = 40.0
	var life: Life = town.resident_life
	check(life.residents.size()>30 and life.by_id.size()==life.residents.size(),"Household residents need unique stable IDs")
	check(life.valid_snapshot({},town.day),"Legacy saves need an empty resident state")
	var old_save: Dictionary = town.capture_progress()
	old_save.erase("resident_life")
	check(town.valid_saved_progress(old_save),"A previous build's save needs to load")
	check_schedules(life)
	check_social_play(life)
	check_gestures()
	if failures==0: print("Resident schedules, emergent dialogue, memories, gossip, disguise, save restore and gesture transitions passed.")
	quit(0 if failures==0 else 1)

func check_schedules(life: Life):
	var personalities := {}
	for citizen in life.residents:
		personalities[citizen.personality] = true
	check(personalities.size()==Life.PROFILE.size(),"The neighborhood is missing a personality")
	var workers := 0
	var rain_shelter := 0
	for citizen in life.residents:
		if life.choose_need(citizen,3,15.0,false)==Life.Need.WORK: workers += 1
		if life.choose_need(citizen,3,15.0,true)==Life.Need.SHELTER: rain_shelter += 1
		check(life.choose_need(citizen,3,39.0,false)==Life.Need.FOOD,"Residents did not schedule a meal")
	check(workers>0 and rain_shelter>0,"Working and weather behavior should vary across personalities")
	var first := life.residents[0]
	var first_index: int = town.local_residents.find(first.actor)
	var start: Vector3 = town.local_routes[first_index][0]
	town.day_time = 0.0
	town.update_local_residents(.8)
	check(not first.actor.visible,"Residents should spend the early morning at home")
	town.day_time = 10.0
	town.rain_today = false
	town.update_local_residents(.8)
	check(first.actor.visible,"The resident never left home")
	first.actor.set_meta("wait",0.0)
	for i in range(20):
		town.clock += .10
		town.update_local_residents(.10)
	check(first.actor.position.distance_to(start)>.4,"The playing scene never moved the household member down its route")
	town.reset_civilian_routes()

func check_social_play(life: Life):
	var from := life.residents[0]
	var to := life.residents[1]
	var third := life.residents[2]
	from.personality = Life.Personality.SHORT_TEMPERED
	third.personality = Life.Personality.CURIOUS
	for citizen in life.residents:
		citizen.actor.hide()
		citizen.resume_after = 0.0
		citizen.hold_until = 0.0
	var safe := Vector3(-8,0,2)
	town.teleport_player(safe+Vector3(0,0,.72))
	from.actor.position = safe
	to.actor.position = safe+Vector3(1.5,0,0)
	third.actor.position = safe+Vector3(-1.5,0,0)
	for citizen in [from,to,third]:
		citizen.actor.show()
		citizen.purpose = Life.Need.COMPANY
	town.day_time = 48.0
	life.remember(from,Life.Memory.HELPED,1)
	life.household_rapport[from.household] = -2
	var pair := life.relationship_id(from.id,to.id)
	life.relationships[pair] = -1
	# At this time and day the two nearby residents disagree without a quest trigger.
	town.day = 3
	check(life.consider_company(from,town.day),"Nearby residents did not interact")
	check(third.pose==Motion.Pose.LISTEN,"The curious neighbor did not join the conversation")
	check(life.contact(third.id).heard==Life.Memory.HELPED,"A nearby listener did not pick up gossip")
	if not check(not life.favor.is_empty(),"The disagreement did not create a favor"): return
	check(life.relationships[pair]<-1,"The pair did not remember their disagreement")
	town.settings_panel.hide()
	town.town_activities.hide_prompt()
	town.adventure.hide_action()
	life.offer_dialogue()
	check(town.town_activities.button.visible,"No touch prompt appeared for the nearby resident")
	town.town_activities.button.pressed.emit()
	choose("I’ll ask")
	check(life.favor.stage==Life.Favor.DELIVER,"Accepting the favor did not reach the delivery step")
	var partial: Dictionary = town.capture_progress()
	check(town.valid_saved_progress(partial),"A pending favor did not validate for save")
	life.restore(partial.resident_life)
	check(life.favor.stage==Life.Favor.DELIVER,"Loading the snapshot lost the pending favor")
	var malformed := partial.duplicate(true)
	malformed.resident_life.favor.to = "unknown resident"
	check(not town.valid_saved_progress(malformed),"A corrupt favor was accepted")
	life.talk(to)
	choose("They want to make peace")
	choose("Back to "+life.display_name(from))
	var money: int = town.cash_cents()
	life.talk(from)
	choose("Tell them what happened")
	check(life.favor.is_empty() and town.cash_cents()==money+200,"Resolving the favor did not pay the correct reward")
	life.choose_favor(Life.Favor.RETURN,true)
	check(town.cash_cents()==money+200,"The same favor paid twice")
	town.technology.close_panel()
	check(life.contact(to.id).memory==Life.Memory.HELPED,"Recipient did not remember the successful favor")
	var delay := life.report_delay(to.actor)
	life.witness(to.actor)
	check(to.pose==Motion.Pose.STARTLED and life.report_delay(to.actor)<delay,"Suspicion did not change witness behavior")
	life.clear_identity()
	check(life.contact(to.id).suspicion==0 and life.contact(to.id).trust>0,"Disguise reset lost personal trust or left suspicion behind")
	var after: Dictionary = town.capture_progress()
	town.restore_progress(after)
	check(life.contact(to.id).trust>0 and life.favor.is_empty(),"Normal world restore lost social progress")

func check_gestures():
	var actor: Node3D = town.shop_owners[0]
	var costume = actor.get_meta("gobkit_character")
	if not check(is_instance_valid(costume),"The rigged asset is unavailable"): return
	costume.set_process(false)
	var bone: int = costume.rig.find_bone("RightUpperArm")
	var idle: Quaternion = costume.rig.get_bone_pose_rotation(bone)
	Motion.set_pose(actor,Motion.Pose.WAVE)
	for i in range(18): costume.animate_at_speed(1.0/60.0,0.0)
	var wave: Quaternion = costume.rig.get_bone_pose_rotation(bone)
	check(wave.angle_to(idle)>.55,"The wave did not move the actual arm bone")
	check(is_equal_approx(costume.gesture_blend,1.0),"The gesture did not settle")
	Motion.set_pose(actor,Motion.Pose.IDLE)
	costume.animate_at_speed(1.0/60.0,0.0)
	var transition: Quaternion = costume.rig.get_bone_pose_rotation(bone)
	check(transition.angle_to(wave)<.5 and transition.angle_to(idle)>.35,"Leaving a gesture snapped straight to idle")
	for i in range(25): costume.animate_at_speed(1.0/60.0,0.0)
	check(costume.rig.get_bone_pose_rotation(bone).angle_to(idle)<.22,"The rig did not settle back to idle")
