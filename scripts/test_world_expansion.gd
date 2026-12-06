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
	var growth := float(town.MAP_HALF_WIDTH*town.MAP_HALF_DEPTH)/(299.0*229.0)-1.0
	check(growth>.60,"The reference map needs more space for the coast and districts")
	for index in [4,6,7,8,9,10,13]:
		var stop: Dictionary = town.BUS_STOPS[index]
		var dock: int = town.bus_docks[index]
		var home: int = town.bus_docks[0]
		check(not town.bus_graph.get_point_path(home,dock).is_empty() and not town.bus_graph.get_point_path(dock,home).is_empty(),
			"Both directions of the bus route must reach "+stop.name)
		check(town.item_ground_is_clear(stop.shelter),"Blocked bus shelter in "+stop.name)

	var roads: Dictionary = town.outer_areas.expansion.streets.duplicate()
	var access: Array[Curve3D] = town.outer_areas.access_roads
	for index in range(access.size()):
		roads["District approach %d" % index] = access[index]
	roads["East countryside"] = town.outer_areas.countryside_road
	roads["Westwood to Southside"] = town.outer_areas.western_bypass
	roads["Westwood Mall"] = town.outer_areas.market_road
	roads["Maple Lake"] = town.outer_areas.park_road
	roads["Town through road"] = town.highway_curve()
	for name in roads:
		var road: Curve3D = roads[name]
		for distance in range(1,int(road.get_baked_length()),2):
			var at := road.sample_baked(float(distance))
			check(not town.world_blocked(at,Vector3.INF) and not town.water.river_entry(at)
				and not town.OuterAreas.in_district_water(at),"Road blocked at %s on %s" % [at,name])
		var from: int = town.road_graph.get_closest_point(road.get_point_position(0))
		var to: int = town.road_graph.get_closest_point(road.get_point_position(road.point_count-1))
		check(not town.road_graph.get_point_path(from,to).is_empty(),"%s is missing from vehicle routes" % name)
	for point in [Layout.WEST_MEADOW,Layout.EAST_MEADOW,Layout.PARK_MEADOW]:
		check(town.item_ground_is_clear(point),"Wildlife starts on an obstruction at "+str(point))

	var anchors: Array[Vector3] = town.outer_areas.map_label_positions
	var center := anchors[9]
	check(anchors[0].x<center.x-120,"Westwood is west of the civic district")
	check(anchors[1].x>center.x+100 and anchors[1].z<center.z-100,"Eastbank is in the northeast")
	check(anchors[2].x>center.x+40 and anchors[2].z>center.z+75,"Maple Lake is in the southeast")
	check(anchors[3].x<center.x-130 and anchors[3].z<center.z-110,"Pinewatch is in the northwest")
	check(absf(anchors[4].x-center.x)<55 and anchors[4].z<center.z-120,"The cliffs are on the northern ridge")
	check(anchors[5].x<anchors[7].x-70 and anchors[5].z>center.z+90,"Southside is southwest, west of the ruins")
	check(anchors[6].x>center.x+160 and absf(anchors[6].z-center.z)<50,"Historic Old Town is east of Town Center")
	check(anchors[7].x<center.x-85 and anchors[7].z>center.z+100,"The ruins overlook the southwestern countryside")
	for channel in [Layout.EAST_RIVER,Layout.WEST_BROOK]:
		var crossing := 259.0 if channel==Layout.EAST_RIVER else -260.0
		var under_bridge := Vector3(crossing,0,Layout.channel_center(channel,crossing))
		var beyond_bridge := Vector3(crossing+7,0,Layout.channel_center(channel,crossing+7))
		check(town.water.river_channel(under_bridge) and not town.water.river_entry(under_bridge),"A bridge crossing triggers the current")
		check(town.water.river_entry(beyond_bridge),"A new river channel has no current hazard")

	var stream_bridge := Layout.channel_point(Layout.SOUTH_STREAM,Layout.COAST_TRAIL_BRIDGE)
	var stream_water := Layout.channel_point(Layout.SOUTH_STREAM,Layout.COAST_TRAIL_BRIDGE+8.0)
	check(town.water.river_channel(stream_bridge) and not town.water.river_entry(stream_bridge),
		"The southern coastal bridge registered as water")
	check(town.water.river_entry(stream_water)
		and not town.water.river_channel(town.water.river_save_position(stream_water)),
		"The southern stream must recover to a dry bank")
	var south_walk: Vector3 = town.solid_walk(stream_bridge+Vector3.FORWARD*5.0,Vector3.BACK*10.0)
	check(south_walk.z>stream_bridge.z+4.7,"The coastal timber bridge blocks foot travel")

	var north_join := Layout.channel_point(Layout.WEST_FORK,Layout.CHANNEL_STARTS[Layout.WEST_FORK]+.3)
	var south_join := Layout.channel_point(Layout.WEST_FORK,Layout.CHANNEL_ENDS[Layout.WEST_FORK]-.3)
	check(absf(north_join.z-Layout.river_z(north_join.x))<Layout.CHANNEL_WIDTHS[Layout.MAIN_RIVER],
		"The west fork does not join the northern river")
	check(absf(south_join.z-Layout.channel_center(Layout.WEST_BROOK,south_join.x))<Layout.CHANNEL_WIDTHS[Layout.WEST_BROOK],
		"The west fork does not reach the Southside brook")
	for crossing in [Layout.WEST_FORK_ROAD,Layout.WEST_FORK_FOOTPATH]:
		var deck := Layout.channel_point(Layout.WEST_FORK,crossing)
		check(town.water.river_channel(deck) and not town.water.river_entry(deck),"A west fork bridge triggers the current")
		var walk: Vector3 = town.solid_walk(deck+Vector3.LEFT*5.0,Vector3.RIGHT*10.0)
		check(walk.x>deck.x+4.6,"A west fork bridge blocks passage")
	var fork := Layout.channel_point(Layout.WEST_FORK,30.0)
	town.teleport_player(fork)
	check(town.water.update_footing(0.0,false),"The new river branch has no current")
	town.water.step_current(.35,Vector3.ZERO)
	check(town.alien.position.z>fork.z+.5,"The west fork current should move south")
	check(not town.water.river_channel(town.water.river_save_position(town.alien.position)),
		"Loading in the west fork must put the player on a dry bank")
	town.water.reset()
	town.teleport_player(town.alien_home)
	var corner := Vector3(Layout.HALF_WIDTH,0,Layout.HALF_DEPTH)
	var shore := Layout.walkable_shore(corner)
	check(shore.x<corner.x-8 and shore.z<corner.z-8,"The southeast corner still has a rectangular play boundary")

	check(not town.water.river_channel(Vector3(0,0,-27)),
		"The former cross-town channel still cuts through the civic district")
	var inlet := Layout.channel_point(Layout.BOG_OUTLET,Layout.BOG_PATH_CROSSING)
	check(town.water.river_channel(inlet) and not town.water.river_entry(inlet),
		"The Eastbank inlet footbridge registered as water")
	check(town.water.river_entry(Layout.channel_point(Layout.BOG_OUTLET,Layout.BOG_PATH_CROSSING+5.0)),
		"The Eastbank outlet needs a current beside its bridge")

	var lake: Vector4 = town.OuterAreas.LAKE
	var island: Vector4 = town.OuterAreas.MAPLE_ISLET
	check(lake.z>=60.0,"Maple Lake lost its expanded shoreline")
	check(town.OuterAreas.maple_depth(Vector3(lake.x,0,lake.y))>3.0,"Deep water no longer starts a lake recovery")
	check(town.OuterAreas.maple_depth(Vector3(island.x,0,island.y))==0.0,"The Maple Lake gazebo registered as deep water")
	for i in range(town.OuterAreas.LAKE_DOCKS.size()):
		var tip: Vector3 = town.OuterAreas.LAKE_DOCKS[i]
		var bank: Vector3 = town.OuterAreas.LAKE_DOCK_BANKS[i]
		check(town.OuterAreas.maple_depth(bank)==0.0,"A Maple Lake pier has no dry landing")
		for step in range(1,10):
			var crossing := bank.lerp(tip,float(step)/10.0)
			check(town.on_fishing_dock(crossing) and town.OuterAreas.maple_depth(crossing)==0.0,
				"A Maple Lake fishing pier registered as water")

	check(lake.w>=37.0,"Maple Lake should extend farther into the southern park")
	for angle in [0.0,.76,1.84,3.0,4.17,5.46]:
		check(town.OuterAreas.maple_depth(town.OuterAreas.maple_shore(angle,-1.2))>0.1,
			"The shape of the shoreline and swim area disagree")
		check(town.OuterAreas.maple_depth(town.OuterAreas.maple_shore(angle,3.55))==0.0,
			"The Maple Lake perimeter walk crosses the water")
	for site in town.OuterAreas.PARK_LITTER + town.OuterAreas.PARK_PHOTOS + [town.OuterAreas.PARK_DESK]:
		check(not town.OuterAreas.in_district_water(site),"A Maple Lake quest point moved underwater")
	var ridge: GDScript = town.NorthsideCliffs
	check(ridge.height(Vector3(-116,0,-181))>10.0 and ridge.height(Vector3(-85,0,-175))>3.0,
		"The Pinewatch waterfall and Northside ridge have no raised foothills between them")
	var ridge_path: Curve3D = ridge.trail_curve(ridge.WEST_TRAIL)
	var previous_step := ridge_path.sample_baked(0.0)
	for d in range(1,ceili(ridge_path.get_baked_length()/.45)):
		var step := ridge_path.sample_baked(d*.45)
		check(town.can_step_on_land(previous_step,step),"Pinewatch ridge trail is blocked at "+str(step))
		previous_step = step
	check(town.OuterAreas.in_bog_water(Vector3(164,0,-116)),"The Eastbank channel should join the southern pools")
	check(not town.OuterAreas.in_bog_water(Vector3(164,0,-113.2)),"A boardwalk through the Eastbank channel is submerged")

	var fixture: Dictionary = town.capture_progress()
	var on_old_shore: Dictionary = fixture.duplicate(true)
	on_old_shore.position = Vector3(88,0,149)
	on_old_shore.land_layout = Layout.REFERENCE_LAYOUT
	town.reset_for_load()
	town.restore_progress(on_old_shore)
	check(town.alien.position.is_equal_approx(town.OuterAreas.PARK_DESK),
		"Loading on the flooded former shoreline should recover to the park desk")
	var below_old_quarry: Dictionary = fixture.duplicate(true)
	below_old_quarry.position = Vector3(-80, -9.5, 127)
	town.reset_for_load()
	town.restore_progress(below_old_quarry)
	check(town.alien.position.is_equal_approx(Vector3(-80,0,127)),
		"A save inside the former quarry should load at ground level")
	var future_cottage: Dictionary = fixture.duplicate(true)
	future_cottage.position = town.OuterAreas.RIVERSIDE_COTTAGES[0]
	town.reset_for_load()
	town.restore_progress(future_cottage)
	check(not town.world_blocked(town.alien.position,Vector3.INF)
		and town.alien.position.distance_to(future_cottage.position)<5.0,
		"A save on a new cottage footprint should load outside the building")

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
	# Compare the actual orthographic overview to traced shore anchors at the
	# reference aspect ratio. Camera and shoreline drift used to flatten the lake.
	var viewport := root.get_visible_rect().size
	if is_equal_approx(viewport.aspect(),16.0/9.0):
		var reference := Layout.ReferenceMap
		for pixel in [Vector2(780,618),Vector2(1113,634),Vector2(948,718),Vector2(1015,577)]:
			var point: Vector2 = reference.ground(pixel)
			var direction := (point-Vector2(lake.x,lake.y)).angle()
			var traced_shore: Vector3 = town.OuterAreas.maple_shore(direction)
			var projected: Vector2 = town.view_camera.unproject_position(traced_shore)*Vector2(1536,864)/viewport
			check(projected.distance_to(pixel)<2.0,"The Maple Lake render moved away from the traced reference")
	var labels: Array[PanelContainer] = town.outer_areas.map_labels
	var overview := 0
	var playable_screen := root.get_visible_rect()
	for panel in labels:
		if not panel.visible: continue
		overview += 1
		check(playable_screen.encloses(panel.get_global_rect()),"A district label is clipped in the overview")
		check(panel.get_global_rect().size.x<playable_screen.size.x*.16,"A district label hides too much of the map")
	check(overview==9,"The overview should show the nine district labels from the reference")
	check(town.town_hud.get_global_rect().size.x<playable_screen.size.x*.20,"The clock panel hides too much of the map")
	check(labels[3].position.x<labels[9].position.x and labels[3].position.y<labels[9].position.y,
		"Pinewatch does not render to the upper left")
	check(labels[6].position.x>labels[9].position.x,"Historic Old Town does not render to the right")
	check(labels[7].position.x<labels[9].position.x and labels[7].position.y>labels[9].position.y,
		"The ruins do not render to the lower left")
	var label_at := labels[9].position
	town.pan_camera(Vector2(25,10))
	town.outer_areas.update_map_names(town.view_camera)
	check(labels[9].position!=label_at,"The Town Center label did not follow map panning")
	town.close_wall_map()
	check(labels.all(func(panel): return not panel.visible),"Map labels stayed visible outside the map")
	check(town.town_hud.scale==Vector2.ONE,"The clock panel did not return to gameplay size")
	print("World expansion: %d failures" % failures)
	town.free()
	quit(0 if failures==0 else 1)
