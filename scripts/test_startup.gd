extends SceneTree

var failures := 0

func _initialize():
	call_deferred("run")

func check(condition: bool, message: String):
	if not condition:
		failures += 1
		printerr(message)

func open_game() -> Node:
	var main_scene: String = ProjectSettings.get_setting("application/run/main_scene")
	if change_scene_to_file(main_scene) != OK: return null
	await process_frame
	var deadline := Time.get_ticks_msec()+30000
	var saw_disabled_world := false
	while Time.get_ticks_msec()<deadline:
		var world := root.get_node_or_null("Market")
		if is_instance_valid(world) and current_scene==world:
			check(saw_disabled_world,"Gameplay became active before the loading screen finished")
			check(world.save_ready and not root.disable_3d,"The loading screen left the game unplayable")
			return world
		if root.has_node("Loading") and is_instance_valid(world):
			saw_disabled_world = saw_disabled_world or (world.process_mode==Node.PROCESS_MODE_DISABLED
				and root.disable_3d)
		await process_frame
	return null

func run():
	# This test uses an isolated user directory selected by the workflow.
	var world := await open_game()
	if not is_instance_valid(world):
		printerr("The startup scene never handed off to the town")
		quit(1)
		return
	world.set_process(false)
	check(world.escape_pod.crash_time>=0.0,"A fresh launch did not start the crash intro")
	for index: int in [world.QUARRY_MINE,world.RUINS_VAULT,world.AREA_51]:
		var room: Node3D = world.business_rooms[index]
		check(not room.has_meta("interior_built"),"An unused room was built during startup")
		world.enter_business_room(index)
		check(room.has_meta("interior_built") and world.active_business==index,
			"First entry did not build the room")
		var count := room.get_child_count()
		world.leave_business_room()
		world.enter_business_room(index)
		check(room.get_child_count()==count,"Reentering the room built duplicate scenery")
		world.leave_business_room()
	world.reset_for_load()
	world.area51.place_in_cell(world.day,true,1,0)
	check(world.save_progress(true),"Could not write a custody autosave for the relaunch test")
	world = await open_game()
	if is_instance_valid(world):
		check(world.active_business==world.AREA_51 and world.area51.detained
			and world.area51.wing.lab_step==1,"Cold startup failed to restore Area 51 custody")
		check(not world.business_rooms[world.RUINS_VAULT].has_meta("interior_built"),
			"Restoring a save built an unrelated room")
	else:
		check(false,"The startup scene never finished restoring the autosave")
	if failures==0: print("Startup and save restoration checks passed")
	quit(failures)
