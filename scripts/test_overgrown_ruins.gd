extends SceneTree

const Game := preload("res://Main.tscn")
const Surface := preload("res://RuinsSurface.gd")
const Catacombs := preload("res://RuinsCatacombs.gd")
const Chapters := preload("res://StoryChapters.gd")
const Wildlife := preload("res://RuinsWildlife.gd")
const Sync := preload("res://LanCoopProgress.gd")

var failures := 0

func _initialize():
	call_deferred("run")

func check(condition: bool, message: String):
	if condition: return
	failures += 1
	printerr(message)

func reachable(cave: Catacombs, start: Vector2i) -> Dictionary:
	var seen := {start:true}
	var queue: Array[Vector2i] = [start]
	while not queue.is_empty():
		var at: Vector2i = queue.pop_front()
		for direction in [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]:
			var next: Vector2i = at+direction
			if seen.has(next) or not cave.edge_open(at,next) or not cave.permitted(cave.zone(next)): continue
			seen[next] = true
			queue.append(next)
	return seen

func run():
	var town := Game.instantiate()
	root.add_child(town)
	town.set_process(false)
	town.apply_save_menu_choice(town.save_defaults)
	town.alien.show()
	var cave: Catacombs = town.adventure.ruins.catacombs
	var chapters: Chapters = town.adventure.chapters

	var legacy: Dictionary = town.capture_progress()
	legacy.erase("ruins_caches")
	legacy.adventure.ruins.erase("catacombs")
	check(town.valid_saved_progress(legacy),"Ruins save migration rejected a prior save.")
	legacy.position = Vector3(-152,0,-183)
	town.restore_progress(legacy)
	check(not town.world_blocked(town.alien.position,Vector3.INF),"A prior save loaded inside a new ruin wall.")
	var ramp: Vector3 = Vector3(Surface.TERRACE.get_center().x,0,Surface.TERRACE.end.y+.1)
	ramp = town.solid_walk(ramp,Vector3(0,0,-10))
	check(ramp.z<Surface.TERRACE.end.y-9.0 and is_equal_approx(town.ground_height(ramp),Surface.TERRACE_HEIGHT),"Tower stairs did not reach the overlook.")

	town.day_time = 60.0
	town.rain_today = false
	town.teleport_player(Surface.DRAIN)
	cave.update_surface(.1,true)
	check(cave.surface_action<0 and not cave.portal_ready(1),"The night or weather shortcut appeared in dry daylight.")
	town.rain_today = true
	cave.update_surface(.1,true)
	check(cave.surface_action==1 and cave.drain_light.visible,"Rain did not reveal the overflow grate.")
	town.rain_today = false
	town.teleport_player(Surface.ENTRANCE)
	town.adventure.tick(.1)
	check(town.adventure.action.visible and town.adventure.action.text==Catacombs.PORTAL_NAMES[0],"The sanctuary descent did not appear through the normal action button.")
	town.adventure.action.pressed.emit()
	check(cave.inside() and cave.room.visible and not town.sunlight.visible,"The sanctuary descent did not enter the underground room.")
	var arrival := Catacombs.ARRIVALS[0]
	var early := reachable(cave,arrival)
	check(early.has(Catacombs.ARRIVALS[1]) and not early.has(Vector2i(7,4)) and not early.has(Catacombs.ARRIVALS[2]),"Early exploration or the chapter gates have disconnected routes.")
	var crossing := Catacombs.center(Vector2i(7,5))
	check(cave.walk(crossing,Vector3(0,0,-7)).z>crossing.z-5.5,"The chapter gate could be walked through.")
	check(town.capture_progress().position.is_equal_approx(cave.surface_exit(0)),"Underground save did not preserve a valid surface return.")

	town.teleport_player(cave.room.position+cave.marker_at(0))
	town.object_action(0)
	check(bool(cave.flags&Catacombs.LINTEL),"The burial inscription did not record its clue.")
	town.technology.close_panel()
	town.teleport_player(cave.room.position+cave.marker_at(2))
	cave.solve("Reed, moon, spring")
	check(not cave.flags&Catacombs.SEAL,"A correct combination bypassed the chapter gate.")
	chapters.flags = Chapters.SETTLED|Chapters.FOG_RELEASED
	cave.solve("Moon, spring, reed")
	check(not cave.flags&Catacombs.SEAL,"The wrong combination opened the seal.")
	cave.solve("Reed, moon, spring")
	town.technology.close_panel()
	check(bool(cave.flags&Catacombs.SEAL) and cave.walk(crossing,Vector3(0,0,-7)).z<crossing.z-5.5,"The correct solution did not open the route.")
	var cases = town.adventure.casebook
	cases.write_state(cases.graywater_case,{"evidence":3,"step":1,"choice":-1})
	chapters.flags |= Chapters.FILE_COPIED
	var full := reachable(cave,arrival)
	var area := Surface.AREA.get_area()+full.size()*Catacombs.CELL*Catacombs.CELL
	check(area>=4.0*70.0*54.0 and area<=5.0*70.0*54.0 and full.has(Catacombs.ARRIVALS[2]),"The connected ruins do not achieve the intended expansion.")
	for marker in Catacombs.MARKERS:
		check(full.has(marker[0]),"An authored chamber or cache is unreachable.")

	town.teleport_player(cave.room.position+cave.marker_at(6))
	var cash: float = town.recycling_cash
	town.object_action(0)
	town.technology.close_panel()
	town.object_action(0)
	town.technology.close_panel()
	check(is_equal_approx(town.recycling_cash-cash,650.0) and town.neith.shards==Catacombs.VAULT_SHARDS,"A vault reward was missing or repeatable.")
	var save: Dictionary = town.capture_progress()
	check(town.valid_saved_progress(save),"New ruins progress did not validate as a save.")
	var base := Sync.capture(town)
	var host := base.duplicate(true)
	var guest := base.duplicate(true)
	host.ruins.catacombs |= Catacombs.REGISTER
	guest.ruins.catacombs |= Catacombs.RECORDER
	var merged := Sync.merge(host,base,guest)
	check(Sync.valid(town,merged,town.day) and merged.ruins.catacombs&Catacombs.REGISTER and merged.ruins.catacombs&Catacombs.RECORDER,
		"Concurrent co-op discoveries overwrote one another.")
	Sync.apply(town,merged)
	check(cave.flags==merged.ruins.catacombs,"Co-op did not apply shared ruin discoveries.")
	check(cave.valid_remote(cave.room.position+Catacombs.center(Vector2i(3,0))),"The co-op avatar was rejected deep underground.")
	town.reset_for_load()
	town.restore_progress(save)
	check(not cave.inside() and not cave.room.visible and town.sunlight.visible and town.ruins_caches==4 and cave.flags==save.adventure.ruins.catacombs,
		"Reload did not restore personal loot, shared clues, and the surface environment.")

	var monster: Wildlife = cave.wildlife
	var aggressive_count := 0
	for i in range(1000):
		if Wildlife.aggressive(float(i)/1000.0): aggressive_count += 1
	check(aggressive_count==50,"Monster aggression threshold is not 5 percent.")
	town.teleport_player(Wildlife.PERCHES[0]+Vector3(0,0,4))
	monster.tick(.1,true,true)
	monster.actor.position = Wildlife.PERCHES[0]
	monster.actor.show()
	monster.outside_time = 0.0
	monster.change_state(Wildlife.State.WATCHING)
	town.teleport_player(monster.actor.position+Vector3(0,0,2))
	monster.tick(.1,true,true)
	check(monster.state==Wildlife.State.FLEEING,"The ordinary stalker did not retreat from a nearby player.")
	for shot in [Wildlife.Shot.PASSAGE,Wildlife.Shot.LEDGE]:
		monster.actor.position = Wildlife.PERCHES[0]
		monster.actor.show()
		monster.start_shot(shot)
		town.world_cutscenes.advance(.78)
		check(town.world_cutscenes.active() and monster.actor.position.distance_to(Wildlife.PERCHES[0])>.15,"A jump scare did not animate.")
		town.world_cutscenes.finish()
		check(not town.emergency_active and not monster.actor.visible,"A jump scare injured the player or kept the creature visible.")
	monster.actor.position = Wildlife.PERCHES[0]
	monster.actor.show()
	town.teleport_player(monster.actor.position+Vector3(0,0,1.1))
	town.collision_cooldown = 0.0
	monster.change_state(Wildlife.State.CHASING)
	monster.tick(.02,true,true)
	check(town.world_cutscenes.active() and monster.scene_kind==Wildlife.Shot.ATTACK,"The aggressive contact failed to start the attack cutscene.")
	town.world_cutscenes.advance(1.34)
	check(absf(town.alien.rotation.z)>.8,"The lunge did not knock the player down.")
	town.world_cutscenes.finish()
	check(town.emergency_active and town.alien.position.distance_to(Wildlife.PICKUP)<.3,"Attack did not hand off to normal hospital transport.")
	root.remove_child(town)
	town.free()
	if failures==0: print("Overgrown Ruins: expansion, routes, gates, loot, saves, co-op and stalker passed.")
	quit(1 if failures else 0)
