extends SceneTree

const GAME := preload("res://Main.tscn")
const Areas := preload("res://OuterAreas.gd")
const Animal := preload("res://LandWildlife.gd")
const Gator := preload("res://BogAlligator.gd")
const Water := preload("res://WaterHazards.gd")
const STEP := 1.0/30.0

var failures := 0
var town: Node3D

func _initialize():
	call_deferred("run")

func check(condition: bool, message: String):
	if not condition:
		failures += 1
		printerr(message)

func run():
	town = GAME.instantiate()
	root.add_child(town)
	town.set_process(false)
	town.save_ready = false
	town.escape_pod.crash_time = -1.0
	town.leave_home_mode()
	check_map_and_habitats()
	check_predator_moves()
	check_passive_flight()
	check_shore_routes()
	check_gator_attack()
	if failures==0: print("Wildlife habitats, observation, movement, attacks, and recovery passed.")
	quit(0 if failures==0 else 1)

func check_map_and_habitats():
	var counts := {}
	for animal: Animal in town.wild_animals:
		counts[animal.kind] = counts.get(animal.kind,0)+1
		check(animal.rig.get_child_count()>0,"Wildlife is missing its visual rig")
	check(counts.get("bear",0)==10 and counts.get("snake",0)>=3 and counts.get("lion",0)>=2,"Predator habitats are missing animals")
	for species in ["deer","fox","rabbit","duck"]:
		check(counts.get(species,0)>0,"Passive habitat is missing "+species)
	var entry: Vector3 = Areas.BEAR_CAVE+Vector3(0,0,5.5)
	var interior: Vector3 = Areas.BEAR_CAVE-Vector3(0,0,4)
	check(town.wildlife_clear_between(entry,interior),"The cave entrance is blocked")
	check(not town.wildlife_clear_between(interior,interior-Vector3(12,0,0)),"The cave wall does not block movement")
	town.teleport_player(interior)
	town.update_wildlife(STEP,interior)
	check(not town.outer_areas.cave_roof.visible,"The camera cannot see into the cave")
	var bear: Animal
	for candidate: Animal in town.wild_animals:
		if candidate.kind=="bear" and candidate.home.distance_to(Areas.BEAR_CAVE)<6.0:
			bear = candidate
			break
	town.open_wall_map()
	town.camera_focus = Areas.BEAR_CAVE
	var before := bear.position
	for i in range(150): town.update_alien(STEP)
	check(before.distance_to(bear.position)>.5,"Wildlife froze while observing the Town Map")
	check(town.outer_areas.cave_roof.visible,"The bear cave disappeared from the Town Map")
	check(town.alien.position.is_equal_approx(interior) and not town.emergency_active,"Observing the map allowed an animal to attack")
	town.close_wall_map()

func check_predator_moves():
	var clearing := Vector3(0,0,-105)
	for kind in ["bear","lion","snake"]:
		var animal: Animal = town.spawn_wildlife(kind,clearing,10.0,12,[clearing,clearing+Vector3(0,0,6)])
		for i in range(110): animal.think(STEP,Vector3.INF,false)
		check(animal.position.distance_to(clearing)>.30,"%s did not move along its habitat route" % kind)
		animal.position = animal.grounded(clearing)
		animal.rotation.y = 0
		animal.enter(Animal.State.ROAM)
		var observed := false
		var lunged := false
		var contact := false
		var distance := 1.14 if kind=="snake" else 1.75
		var player := animal.grounded(clearing+Vector3(0,0,distance))
		for i in range(150):
			contact = animal.think(STEP,player,true) or contact
			observed = observed or animal.state==Animal.State.ALERT
			lunged = lunged or animal.state==Animal.State.STRIKE
			if contact: break
		check(observed and lunged and contact,"%s lacked a telegraphed attack with timed contact" % kind)
		var impact_time := animal.elapsed
		animal.think(STEP,player,false)
		check(animal.state==Animal.State.STRIKE and animal.elapsed>impact_time,"%s stopped animating as soon as the attack connected" % kind)
		var side := Vector3(2.0,0,0)
		animal.position = animal.grounded(clearing)
		animal.rotation.y = 0
		animal.heading = Vector3.BACK
		animal.enter(Animal.State.STRIKE,animal.profile[5])
		var dodged := true
		for i in range(18): dodged = not animal.think(STEP,animal.grounded(clearing+side),true) and dodged
		check(dodged,"%s redirected its committed attack to a dodging player" % kind)
		town.wild_animals.erase(animal)
		animal.queue_free()

func check_passive_flight():
	var clearing := Vector3(0,0,-105)
	var deer: Animal = town.spawn_wildlife("deer",clearing,13.0,17)
	var player := clearing+Vector3(0,0,-3)
	deer.think(STEP,player,true)
	check(deer.state==Animal.State.FLEE,"A deer did not react to someone coming close")
	for i in range(24): deer.think(STEP,player,true)
	check(deer.position.distance_to(player)>5,"A deer stayed in place instead of fleeing")
	town.wild_animals.erase(deer)
	deer.queue_free()

func check_shore_routes():
	check(town.water.alligators.size()==5,"Eastbank is missing its alligator population")
	var bask_times := {}
	for gator: Gator in town.water.alligators:
		gator.reset()
		var basked := false
		var returned := false
		var on_boardwalk := false
		for i in range(2100):
			gator.step(STEP,Vector3.INF,false)
			basked = basked or (gator.state==Gator.State.BASK and not Areas.in_bog_water(gator.position))
			returned = returned or (basked and Areas.in_bog_water(gator.position))
			on_boardwalk = on_boardwalk or Areas.on_bog_boardwalk(gator.position)
		check(basked and returned,"Alligator at %s could not reach its bank and return to the water" % gator.home)
		check(not on_boardwalk,"An alligator crossed a boardwalk")
		check(gator.bank_speed<gator.swim_speed*.65,"An alligator moves too quickly on land")
		bask_times[gator.bask_time] = true
	check(bask_times.size()==5,"Alligators share a single basking schedule")

func check_gator_attack():
	town.water.reset()
	town.emergency_active = false
	town.collision_cooldown = 0.0
	town.recovery_time = 0.0
	var gator: Gator = town.water.alligators[0]
	var bank: Vector3 = Vector3(96,0,-120)+town.WorldExpansion.EASTBANK_SHIFT
	var player: Vector3 = bank+Vector3(0,0,2.23)
	town.teleport_player(player)
	gator.position = bank
	gator.rotation.y = 0.0
	gator.enter(Gator.State.BASK)
	for i in range(110):
		town.update_wildlife(STEP,player)
		if town.water.in_recovery(): break
	check(town.water.in_recovery() and town.water.cause==Water.Cause.ALLIGATOR_BANK,"A close approach failed to trigger the land death roll")
	if not town.water.in_recovery(): return
	check(not town.water.ripple.visible,"An alligator spawned a splash on dry land")
	for i in range(28): town.water.step_recovery(STEP)
	check(gator.body.rotation.z>PI and town.alien.position.y>-.16,"The land roll did not spin the alligator above the ground")
	for i in range(65): town.water.step_recovery(STEP)
	check(town.escape_pod.inside and not town.water.in_recovery(),"The land attack did not finish at the escape pod")
	town.escape_pod.inside = false
	town.water.reset()
	gator = town.water.alligators[0]
	player = Vector3(108,-.25,-118.7)+town.WorldExpansion.EASTBANK_SHIFT
	town.teleport_player(player)
	gator.position = Vector3(108,Gator.SWIM_LEVEL,-121)+town.WorldExpansion.EASTBANK_SHIFT
	gator.rotation.y = 0.0
	town.water.update_footing(STEP,false)
	for i in range(110):
		town.update_wildlife(STEP,player)
		if town.water.in_recovery(): break
	check(town.water.in_recovery() and town.water.cause==Water.Cause.ALLIGATOR,"Wading in the bog did not trigger the existing water attack")

	town.water.reset()
	player = Vector3(111,0,-113)+town.WorldExpansion.EASTBANK_SHIFT
	town.teleport_player(player)
	gator.position = Vector3(111,Gator.SWIM_LEVEL,-115)+town.WorldExpansion.EASTBANK_SHIFT
	gator.heading = Vector3.BACK
	gator.enter(Gator.State.LUNGE)
	for i in range(24): town.update_wildlife(STEP,player)
	check(Areas.on_bog_boardwalk(player) and not town.water.in_recovery(),"A boardwalk failed to protect the player from a lunge")
