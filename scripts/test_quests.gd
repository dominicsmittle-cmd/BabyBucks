extends SceneTree

const GAME := preload("res://Main.tscn")
const Technology := preload("res://AlienTechnology.gd")
const West := preload("res://WestFieldwork.gd")
const Districts := preload("res://WestDistricts.gd")
const South := preload("res://Southside.gd")
const Pod := preload("res://EscapePod.gd")

var failures := 0
var town: Node3D
var notes: RefCounted

func _initialize():
	call_deferred("run")

func check(value: bool, message: String) -> bool:
	if not value:
		failures += 1
		printerr(message)
	return value

func choose(label: String):
	for button in notes.actions.get_children():
		if button.text==label:
			button.pressed.emit()
			return
	check(false,"Missing quest choice: "+label)

func use_site(id: String, offset: Vector3 = Vector3.ZERO):
	var at: Vector3 = notes.points[id].node.position+offset
	at.y = town.ground_height(at)
	check(not town.world_blocked(at,Vector3.INF) and not town.OuterAreas.in_district_water(at),"Unreachable quest interaction: "+id)
	town.teleport_player(at)
	notes.tick(0.0)
	if check(notes.near_action==id and notes.use_button.visible,"Missing quest prompt for "+id):
		notes.use_button.pressed.emit()

func close():
	if notes.panel.visible: notes.close_panel()

func run():
	town = GAME.instantiate()
	root.add_child(town)
	town.set_process(false)
	town.save_ready = false
	town.escape_pod.crash_time = -1.0
	town.escape_pod.inside = false
	town.starter_home = true
	town.day = 2
	town.day_time = 35.0
	town.alien.show()
	notes = town.technology
	notes.tick(0.0)
	check(notes.field_button.visible,"Quest journal missing before finding the recorder")
	notes.field_button.pressed.emit()
	choose("Crash investigation")
	check(notes.description.text.contains("workstation"),"The journal does not explain how to start the crash quest")
	close()

	check_west()
	check_southside()
	await check_hatches()
	check_pod()
	if failures==0: print("Quest journal, delivery, hatches, quarry, ruins and legacy saves passed.")
	quit(0 if failures==0 else 1)

func check_west():
	use_site("quarry_desk")
	choose("Accept survey")
	close()
	check(notes.west.quarry_step==1 and notes.tracked_quest=="quarry","Quarry survey failed to start or pin")
	check(not notes.field_ready("quarry_sample_1"),"A later sample was active too early")
	var ramp := Districts.spiral_route()
	var path := PackedVector3Array([Vector3(-77,0,92)])
	path.append_array(ramp)
	var pos := path[0]
	for stop in path:
		var reached: Vector3 = town.solid_walk(pos,(stop-pos)*Vector3(1,0,1))
		check(Vector2(reached.x,reached.z).distance_to(Vector2(stop.x,stop.z))<.12,"Quarry ramp blocked going down at "+str(stop))
		pos = Vector3(stop.x,town.ground_height(stop),stop.z)
	path.reverse()
	for stop in path:
		var reached: Vector3 = town.solid_walk(pos,(stop-pos)*Vector3(1,0,1))
		check(Vector2(reached.x,reached.z).distance_to(Vector2(stop.x,stop.z))<.12,"Quarry ramp blocked going up at "+str(stop))
		pos = Vector3(stop.x,town.ground_height(stop),stop.z)
	use_site("quarry_sample_0")
	close()
	var checkpoint: Dictionary = town.capture_progress()
	check(town.valid_saved_progress(checkpoint),"Quarry checkpoint rejected")
	notes.restore({})
	check(notes.west.quarry_step==0,"Fresh quarry progress did not reset")
	town.restore_progress(checkpoint)
	check(notes.west.quarry_step==2 and notes.tracked_quest=="quarry","Quarry samples or pinned objective lost on load")
	town.day += 1
	for i in range(1,3):
		use_site("quarry_sample_%d" % i)
		close()
	var cash: int = town.cash_cents()
	use_site("quarry_desk")
	close()
	check(town.cash_cents()==cash+650,"Quarry payment missing after getting three samples")
	use_site("quarry_desk")
	close()
	check(town.cash_cents()==cash+650 and notes.west.quarry_step==0,"Quarry payout could be repeated on the same day")
	town.day += 1
	use_site("quarry_desk")
	choose("Accept survey")
	close()
	check(notes.west.quarry_step==1,"Quarry survey did not reopen on the next day")

	use_site("ruins_desk")
	choose("Accept investigation")
	close()
	for i in [1,0,2]:
		use_site("ruins_relic_%d" % i)
		close()
	check(notes.west.relics==West.ALL_RELICS,"Ruins did not record all three inscriptions")
	use_site("ruins_cistern")
	choose("Wheel → Bell → Gate")
	close()
	check(not notes.west.cistern_open,"Wrong combination opened the cistern")
	use_site("ruins_cistern")
	choose("Gate → Wheel → Bell")
	close()
	check(notes.west.cistern_open and notes.west.cistern_lid.position.x>1.0,"Correct combination did not open the cistern")
	cash = town.cash_cents()
	use_site("ruins_desk")
	close()
	check(notes.west.ruins_paid and town.cash_cents()==cash+1000 and not notes.field_ready("ruins_desk"),"Ruins payment was missing or repeatable")
	var finished: Dictionary = town.capture_progress()
	check(town.valid_saved_progress(finished),"Completed ruins save was rejected")

func check_southside():
	notes.found = true
	town.day_time = Technology.LARRY_START
	town.shop_owners[1].show()
	town.shop_owners[1].position = Technology.LARRY
	use_site("larry")
	close()
	check(notes.stage[Technology.Project.QUANTUM]==1 and not notes.ticket_ready(),"Larry did not schedule the next-night delivery")
	check(not notes.field_ready("washer"),"Laundry hatch accepted a missing ticket")
	town.day_time = 110.0
	notes.tick(0.0)
	check(not town.southside.delivery_truck.visible,"Delivery appeared on the day Larry scheduled it")
	town.day += 1
	town.day_time = town.CIVILIAN_EVENING
	notes.tick(0.0)
	var truck: Node3D = town.southside.delivery_truck
	check(truck.visible and truck.position.distance_to(South.ENTER)<.5 and not notes.ticket_ready(),"Truck did not arrive on the road at dusk")
	town.day_time += South.DELIVERY_TRAVEL*.5
	notes.tick(0.0)
	check(truck.position.distance_to(South.ENTER)>18.0 and truck.position.distance_to(South.DELIVERY_BAY)>18.0,"Truck did not drive toward the swap")
	town.day_time = town.southside.delivery_arrival()+1.0
	notes.tick(0.0)
	check(truck.position.distance_to(South.DELIVERY_BAY)<.22 and notes.ticket_ready(),"Truck failed to unload at the swap")
	var delivery_save: Dictionary = town.capture_progress()
	check(town.valid_saved_progress(delivery_save),"Night delivery could not be saved")
	town.restore_progress(delivery_save)
	check(truck.visible and notes.ticket_ready(),"Reloading the night lost the truck or ticket")
	use_site("ticket")
	close()
	check(truck.visible and not notes.ticket_ready(),"Collecting the ticket instantly removed the parked truck")
	var pickup_save: Dictionary = town.capture_progress()
	town.restore_progress(pickup_save)
	check(truck.visible,"Reloading after pickup removed the parked truck")
	town.restore_progress(delivery_save)
	town.day_time = South.DELIVERY_LEAVES+South.DELIVERY_TRAVEL
	notes.tick(0.0)
	check(not truck.visible and notes.ticket_ready(),"Truck departure removed the unclaimed ticket")
	town.day += 2
	town.day_time = 42
	use_site("ticket")
	close()
	check(notes.stage[Technology.Project.QUANTUM]==2 and notes.quiet_laundry(),"Missed delivery was not recoverable")
	use_site("washer",Vector3(.94,0,0))
	choose("Hot / Fast / Stop")
	close()
	check(notes.stage[Technology.Project.QUANTUM]==2,"Wrong program skipped the service latch puzzle")
	use_site("washer",Vector3(.94,0,0))
	choose("Cold / Gentle / Repeat")
	close()
	check(notes.stage[Technology.Project.QUANTUM]==3 and not notes.field_ready("washer"),"Correct program failed to recover the Quantum Module")

	town.day_time = town.CIVILIAN_EVENING
	town.teleport_player(South.NIGHT_BOARD+Vector3(0,0,1.0))
	town.southside.refresh_action()
	check(town.southside.action.visible,"Night board did not offer a job")
	town.southside.action.pressed.emit()
	choose("Accept night job")
	check(town.southside.job_stage==South.Job.PICKUP,"The board did not start the pickup step")
	var night_save: Dictionary = town.capture_progress()
	check(town.valid_saved_progress(night_save),"New night job phase failed save validation")
	town.restore_progress(night_save)
	var job: Dictionary = town.southside.night_job()
	town.teleport_player(South.JOB_SITES[job.from])
	town.southside.refresh_action()
	town.southside.action.pressed.emit()
	check(town.southside.job_stage==South.Job.ACTIVE,"Night job pickup did not work after reload")
	var cash: int = town.cash_cents()
	town.teleport_player(South.JOB_SITES[job.to])
	town.southside.refresh_action()
	town.southside.action.pressed.emit()
	check(town.southside.job_stage==South.Job.DONE and town.cash_cents()==cash+int(job.pay),"Night job paid incorrectly")

func check_hatches():
	var legacy: Dictionary = notes.snapshot()
	legacy.erase("west_fieldwork")
	legacy.erase("tracked_quest")
	legacy.stage[Technology.Project.GRAVITY] = Technology.FINISH[Technology.Project.GRAVITY]
	legacy.unlocked |= 1<<Technology.Project.GRAVITY
	check(notes.valid_snapshot(legacy,town.day),"Build 188 quest data was rejected")
	notes.restore(legacy)
	for i in range(Technology.STASHES.size()):
		var id := "stash_%d" % i
		use_site(id)
		check(notes.lifted&(1<<i)!=0 and notes.emptied&(1<<i)==0,"Glove did not open "+id+" before searching")
		await create_timer(.37).timeout
		notes.refresh_sites()
		check(notes.lifted_parts[i].position.y>.5,"Refresh interrupted the hatch opening")
		close()
		var opened: Dictionary = town.capture_progress()
		town.restore_progress(opened)
		check(notes.lifted_parts[i].position.is_equal_approx(Technology.OPEN_LID),"Open hatch pose did not restore")
		use_site(id)
		close()
		check(notes.emptied&(1<<i)!=0 and not notes.field_ready(id),"Hatch loot missing or repeatable")

func check_pod():
	town.open_interior()
	town.teleport_player(town.interior_origin+Pod.HOME_HATCH)
	town.update_walkable_home(0.0)
	check(town.object_buttons[0].visible,"Home hatch prompt missing in range")
	town.object_buttons[0].pressed.emit()
	check(town.escape_pod.inside and not town.inside_mode,"The home hatch did not open the pod")
	town.escape_pod.update_room(0.0)
	var hatch := town.view_camera.unproject_position(Pod.ORIGIN+Pod.HATCH) as Vector2
	check(town.escape_pod.tap_hatch(hatch),"The pod hatch did not respond to a tap")
	check(not town.escape_pod.inside and town.inside_mode,"Pod hatch did not return to the home")
