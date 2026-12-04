extends SceneTree

const GAME := preload("res://Main.tscn")
const Technology := preload("res://AlienTechnology.gd")
const West := preload("res://WestFieldwork.gd")
const Districts := preload("res://WestDistricts.gd")
const South := preload("res://Southside.gd")
const Pod := preload("res://EscapePod.gd")
const Cliffs := preload("res://NorthsideCliffs.gd")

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
	town.leave_home_mode()
	await check_wick()
	check_weather()
	if failures==0: print("Quest and save tests passed, including Wick’s button and the Northside storm route.")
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

func test_mouse(at: Vector2, down: bool):
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = at
	event.global_position = at
	event.pressed = down
	root.push_input(event,true)

func check_wick():
	town.day = 13
	town.day_time = town.CIVILIAN_EVENING-1.0
	town.recycling_cash = 2.0
	town.southside_swap_day = 0
	town.teleport_player(South.WICK_STAND+Vector3(0,0,-2.3))
	var south = town.southside
	var initial_stock: int = town.crate_goods[0]+town.crate_goods[1]+town.crate_goods[2]
	south.refresh_action()
	south.action.pressed.emit()
	check(town.cash_cents()==200 and town.recycle_notice.contains("dusk"),"Wick sold stock before dusk")
	town.day_time += 3.0
	south.refresh_action()
	await process_frame
	var at: Vector2 = south.action.get_global_rect().get_center()
	test_mouse(at,true)
	await process_frame
	south.refresh_action()
	await process_frame
	south.refresh_action()
	test_mouse(at,false)
	await process_frame
	check(town.cash_cents()==100 and town.southside_swap_day==town.day,"Wick dropped a held tap when the action refreshed")
	var purchased: int = town.crate_goods[0]+town.crate_goods[1]+town.crate_goods[2]
	check(purchased==initial_stock+1 and town.recycle_notice.contains("resale stock"),"Wick did not award and name the bag’s contents")
	var saved: Dictionary = town.capture_progress()
	town.restore_progress(saved)
	south.refresh_action()
	south.action.pressed.emit()
	check(town.cash_cents()==100 and south.action.text.contains("Sold out"),"Wick’s one-bag limit failed after reload")
	town.day += 1
	town.recycling_cash = .99
	south.refresh_action()
	south.action.pressed.emit()
	check(town.cash_cents()==99 and town.recycle_notice.contains("$1.00"),"Wick charged a short balance")
	town.recycling_cash = 1.0
	south.action.pressed.emit()
	check(town.cash_cents()==0 and town.southside_swap_day==town.day,"Wick did not restock the next evening")

func check_walk(label: String, route: Curve3D, side: float, reverse: bool):
	var length := route.get_baked_length()
	var previous := Vector3.INF
	for i in range(ceili(length/.28)+1):
		var distance := minf(i*.28,length)
		if reverse: distance = length-distance
		var at := route.sample_baked(distance)
		var tangent := route.sample_baked(minf(distance+.3,length))-route.sample_baked(maxf(distance-.3,0.0))
		at += Vector3(-tangent.z,0,tangent.x).normalized()*side
		if previous.is_finite():
			var target := Vector3(at.x,previous.y,at.z)
			var reached: Vector3 = town.solid_walk(previous,target-previous)
			if not check(reached.distance_to(target)<.075,"Walking blocked on "+label+" near "+str(at)):
				return
		previous = Vector3(at.x,town.ground_height(at),at.z)

func check_weather():
	for side in [-.65,0.0,.65]:
		for reverse in [false,true]:
			check_walk("Quarry bus approach",Districts.craft_street(Districts.QUARRY_APPROACH),side,reverse)
			check_walk("Ruins trail",Districts.craft_street(Districts.RUINS_TRAIL),side,reverse)
			check_walk("Cliffs bus trail",Cliffs.trail_curve(Cliffs.BUS_TRAIL),side,reverse)
			check_walk("Eastbank trail",Cliffs.trail_curve(Cliffs.EAST_TRAIL),side,reverse)
			check_walk("Lightning shelf",Cliffs.trail_curve(Cliffs.LIGHTNING_PATH),side,reverse)
	town.day = 13
	town.day_time = 45.0
	town.rain_today = true
	notes.found = true
	town.northside.reset_visitors()
	use_site("kit")
	check(notes.description.text.contains("Day 16"),"Kit gave no usable forecast")
	close()
	check(not notes.field_ready("storm_0"),"A shower incorrectly started the storm trail")
	town.day = 16
	town.choose_weather()
	check(notes.storm() and notes.storm_forecast().contains("today"),"Day 16 did not start the forecast storm")
	for i in range(Cliffs.LIGHTNING_MARKS.size()):
		use_site("storm_%d" % i)
		close()
	check(notes.stage[Technology.Project.WEATHER]==Technology.FINISH[Technology.Project.WEATHER],"Could not finish the storm quest")
	check(town.valid_saved_progress(town.capture_progress()),"The weather objective did not validate in a save")
