extends SceneTree

const GAME := preload("res://Main.tscn")
const Layout := preload("res://WorldExpansion.gd")

var failures := 0

func _initialize():
	call_deferred("run")

func check(condition: bool, message: String):
	if condition: return
	failures += 1
	printerr(message)

func run():
	var town := GAME.instantiate()
	root.add_child(town)
	await process_frame
	town.set_process(false)
	town.escape_pod.reset()
	town.escape_pod.inside = false
	var growth := float(town.MAP_HALF_WIDTH*town.MAP_HALF_DEPTH)/(255.0*195.0)-1.0
	check(growth>=.35 and growth<=.40,"Playable area is outside the requested expansion")
	for index in [9,10,13]:
		var stop: Dictionary = town.BUS_STOPS[index]
		var dock: int = town.bus_docks[index]
		var home: int = town.bus_docks[0]
		check(not town.bus_graph.get_point_path(home,dock).is_empty() and not town.bus_graph.get_point_path(dock,home).is_empty(),
			"Both directions of the bus route must reach "+stop.name)
		check(town.item_ground_is_clear(stop.shelter),"Blocked bus shelter in "+stop.name)

	var country: Curve3D = town.outer_areas.countryside_road
	for distance in range(4,int(country.get_baked_length())-3,2):
		check(not town.world_blocked(country.sample_baked(float(distance)),Vector3.INF),"An obstruction blocks the countryside road")
	var highway: int = town.road_graph.get_closest_point(country.get_point_position(0))
	var pinewatch: int = town.road_graph.get_closest_point(country.get_point_position(country.point_count-1))
	check(not town.road_graph.get_point_path(highway,pinewatch).is_empty(),"The countryside road is missing from vehicle routes")
	for point in [Layout.WEST_MEADOW,Layout.EAST_MEADOW,Layout.PARK_MEADOW]:
		check(town.item_ground_is_clear(point),"Wildlife starts on an obstruction")

	var fixture: Dictionary = town.capture_progress()
	var previous: Dictionary = fixture.duplicate(true)
	previous.land_layout = 8
	for migration in [
		[Vector3(-240,0,-94),Layout.OLD_TOWN_SHIFT],
		[Vector3(-160,0,106),Layout.SOUTHSIDE_SHIFT],
		[Vector3(138,0,-90),Layout.EASTBANK_SHIFT],
		[Vector3(19,0,1),Vector3.ZERO],
	]:
		town.reset_for_load()
		previous.position = migration[0]
		town.restore_progress(previous)
		check(town.alien.position.is_equal_approx(migration[0]+migration[1]),"Old save location migrated incorrectly")
		var updated: Dictionary = town.capture_progress()
		town.reset_for_load()
		town.restore_progress(updated)
		check(town.alien.position.is_equal_approx(updated.position),"The saved migration applied more than once")

	town.open_wall_map()
	await process_frame
	town.outer_areas.update_map_names(town.view_camera)
	var labels: Array[PanelContainer] = town.outer_areas.map_labels
	var overview := 0
	var playable_screen := root.get_visible_rect()
	for panel in labels:
		if not panel.visible: continue
		overview += 1
		check(playable_screen.encloses(panel.get_global_rect()),"A district label is clipped in the overview")
	check(overview==9,"The overview should show the nine district labels from the reference")
	var label_at := labels[10].position
	town.pan_camera(Vector2(25,10))
	town.outer_areas.update_map_names(town.view_camera)
	check(labels[10].position!=label_at,"The Town Center label did not follow map panning")
	town.close_wall_map()
	check(labels.all(func(panel): return not panel.visible),"Map labels stayed visible outside the map")
	print("World expansion: %d failures" % failures)
	town.free()
	quit(0 if failures==0 else 1)
