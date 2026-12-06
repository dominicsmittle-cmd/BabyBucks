extends SceneTree

const GAME := preload("res://Main.tscn")
const OldTown := preload("res://HistoricOldTown.gd")
const Art := OldTown.Art
const Rooms := OldTown.Rooms
const Hall := OldTown.Hall
const Progress := preload("res://LanCoopProgress.gd")
const Westwood := preload("res://Westwood.gd")
const Cases := preload("res://FieldCaseCatalog.gd")

var town: Node3D
var district: OldTown
var failures := 0

func _initialize():
	call_deferred("run")

func check(condition: bool, message: String):
	if condition: return
	failures += 1
	printerr(message)

func run():
	town = GAME.instantiate()
	root.add_child(town)
	town.set_process(false)
	town.save_ready = false
	town.escape_pod.reset()
	town.alien.show()
	district = town.old_town
	town.day = 1
	town.day_time = 30.0
	town.rain_today = false
	check_layout()
	check_services()
	check_story()
	check_save_and_coop()
	print("Historic Old Town: %d failures" % failures)
	town.free()
	quit(0 if failures==0 else 1)

func clear(at: Vector3) -> bool:
	return not town.world_blocked(at,Vector3.INF) and not Westwood.inside(at) and not town.water.river_entry(at)

func check_layout():
	check(not Art.AREA.intersects(Westwood.PROPERTY),"Old Town overlaps Westwood")
	var stop := Vector3.INF
	for entry: Dictionary in town.BUS_STOPS:
		if entry.get("branch",-1)==town.BusBranch.OLD_TOWN: stop = entry.shelter
	check(stop.is_finite() and clear(stop),"Historic Old Town bus shelter is blocked or missing")
	for index in range(Art.DOORS.size()):
		var door: Vector3 = Art.DOORS[index]
		var business: int = town.OLD_TOWN_FIRST+index
		var approach := door+Vector3(0,0,.63)
		check(clear(approach),"Shop entrance blocked: "+Rooms.NAMES[index])
		check(clear(town.business_doorstep(business)),"Shop exit blocked: "+Rooms.NAMES[index])
		town.door_delay = 0.0
		town.teleport_player(approach)
		town.check_business_door(.1,Vector3.FORWARD)
		check(town.active_business==business,"Door failed to open by walking up: "+Rooms.NAMES[index])
		town.leave_business_room()
	for at in [Hall.DOOR+Vector3(0,0,.63),Art.BULLETIN,Art.GRAVE,OldTown.NIGHT_CONTACT,OldTown.MILL_CONTACT,OldTown.FESTIVAL_CONTACT]:
		check(clear(at),"Blocked district stop: "+str(at))
	var pier_x := Art.FERRY_PIER.get_center().x
	for i in range(6):
		var z := Art.FERRY_PIER.position.y+.38+float(i)
		check(clear(Vector3(pier_x,0,z)),"Ferry pier walk is blocked or enters the river")
	check(town.water.river_entry(Vector3(pier_x+2.3,0,town.WorldExpansion.channel_center(town.WorldExpansion.EAST_RIVER,pier_x+2.3))),"Ferry pier disables the river outside its deck")
	for item in [Cases.CASES[1].evidence[0],Cases.CASES[4].evidence[1],Cases.CASES[8].evidence[0],Cases.CASES[8].terminal]:
		check(clear(item.at),"An original field clue became unreachable: "+item.name)
	var named := 0
	for citizen in town.resident_life.residents:
		var role: int = citizen.actor.get_meta("old_town_role",-1)
		if role<0: continue
		named += 1
		var route: PackedVector3Array = citizen.home_route
		for i in range(int(route.size()/2)):
			var start := route[i]
			var end := route[i+1]
			var steps := maxi(1,ceili(start.distance_to(end)*3.0))
			for step in range(steps+1):
				var at := start.lerp(end,float(step)/steps)
				if not clear(at):
					check(false,"%s cannot reach their work along %s to %s at %s" % [Art.RESIDENTS[role],start,end,at])
					break
	check(named==5,"Five permanent residents were not registered")

func enter(index: int, local: Vector3):
	town.technology.close_panel()
	town.enter_business_room(index)
	town.teleport_player(town.business_rooms[index].position+local)
	town.update_business_room(0.0)

func choose(label: String):
	for button in town.technology.actions.find_children("*","Button",true,false):
		if button.text!=label: continue
		check(not button.disabled,"Disabled Old Town choice: "+label)
		if not button.disabled: button.pressed.emit()
		return
	check(false,"Missing Old Town choice: "+label)

func check_services():
	town.recycling_cash = 25.0
	enter(town.OLD_TOWN_FIRST+Rooms.Room.ANTIQUES,Rooms.COUNTER)
	town.object_action(0)
	choose("Buy brass paperweight  •  $6")
	choose("Appraise the paperweight")
	check(district.relic==OldTown.Relic.APPRAISED and town.cash_cents()==1900,"Appraisal or purchase did not persist")
	enter(town.OLD_TOWN_FIRST+Rooms.Room.WORKSHOP,Rooms.COUNTER)
	town.object_action(0)
	choose("Restore tide gauge  •  $9")
	check(district.pack_item()=="Restored tide gauge" and town.cash_cents()==1000,"Restoration did not create the pack item")
	enter(town.OLD_TOWN_FIRST+Rooms.Room.ANTIQUES,Rooms.COUNTER)
	town.object_action(0)
	choose("Sell restored gauge  •  $26.50")
	district.sell_relic()
	check(town.cash_cents()==3650 and district.relic==OldTown.Relic.SOLD,"Sale failed or paid twice")
	enter(town.OLD_TOWN_FIRST+Rooms.Room.INN,Rooms.COUNTER)
	town.object_action(0)
	choose("Find the names on the memorial")
	town.technology.close_panel()
	town.leave_business_room()
	town.teleport_player(Art.GRAVE)
	town.town_activities.begin_prompt_frame()
	town.town_activities.tick(0.0)
	check(town.town_activities.button.text=="Read the ferry memorial","Ferry memorial was not offered through the world prompt")
	district.show_memorial()
	check(district.inn_job==2,"Memorial did not advance the inn quest")
	enter(town.OLD_TOWN_FIRST+Rooms.Room.INN,Rooms.COUNTER)
	town.object_action(0)
	choose("Give Leona the rubbing  •  $16")
	district.finish_inn_job()
	check(town.cash_cents()==5250 and district.inn_job==3,"Inn job failed or paid twice")
	choose("Talk to Owen")
	choose("Look for the mill’s brass plate")
	town.technology.close_panel()
	town.leave_business_room()
	town.teleport_player(OldTown.MILL_CONTACT)
	district.show_mill()
	check(district.clock_job==2,"The mill plaque did not advance Owen’s quest")
	enter(town.OLD_TOWN_FIRST+Rooms.Room.INN,Rooms.COUNTER)
	town.object_action(0)
	choose("Talk to Owen")
	choose("Explain the ferry delay  •  $12")
	district.finish_clock_job()
	check(town.cash_cents()==6450 and district.clock_job==3,"The clock job failed or paid twice")
	town.technology.close_panel()
	town.leave_business_room()

func check_story():
	district.flags = 0
	check(district.chapter()==OldTown.Chapter.ARRIVAL,"New game skipped the calm chapter")
	town.day = 2
	town.teleport_player(OldTown.FESTIVAL_CONTACT)
	district.update_actors(.1,true)
	check(district.busker.visible and district.festival_open(),"Founders’ Fair did not open")
	district.show_festival()
	choose("Listen to Iris play")
	check(district.festival_playback.playing and district.chapter()==OldTown.Chapter.BECOMING_HUMAN,"Ferry song did not reveal the legend")
	town.technology.close_panel()
	town.day_time = 96.0
	town.teleport_player(OldTown.NIGHT_CONTACT)
	district.update_actors(.1,true)
	check(district.echo.visible and not district.busker.visible,"Churchyard echo or festival has the wrong schedule")
	enter(town.OLD_TOWN_FIRST+Rooms.Room.TOWER,Rooms.GEAR+Vector3(0,0,.55))
	town.object_action(0)
	check(district.has(OldTown.BELL_LOG),"Tower bell log did not unlock")
	enter(town.HISTORY_HALL,OldTown.HATCH_RETURN)
	town.object_action(0)
	check(town.active_business==town.HISTORY_HALL,"Cellar opened before the archive event")
	town.day = 17
	town.adventure.chapters.flags = town.adventure.Chapters.SETTLED|town.adventure.Chapters.FOG_RELEASED
	town.day_time = 20.0
	town.technology.close_panel()
	town.object_action(0)
	check(district.chapter()==OldTown.Chapter.SOMETHING_WRONG and town.active_business==town.OLD_TOWN_CELLAR,"Archive event did not unlock the cellar")
	var from := Rooms.INNER_GATE+Vector3(0,0,.58)
	check(district.rooms.walk(Rooms.Room.CELLAR,from,Vector3(0,0,-.22),false)==from,"Sealed cellar gate can be crossed")
	town.teleport_player(Rooms.POSITIONS[Rooms.Room.CELLAR]+Rooms.LEDGER+Vector3(0,0,.8))
	town.update_business_room(0.0)
	town.object_action(0)
	check(district.has(OldTown.FERRY_REGISTER),"Ferry register was not reachable")
	town.technology.close_panel()
	town.teleport_player(Rooms.POSITIONS[Rooms.Room.CELLAR]+from)
	town.update_business_room(0.0)
	town.object_action(0)
	choose("Two long, one short")
	check(not district.has(OldTown.INNER_OPEN),"Wrong rhythm opened the cellar gate")
	town.technology.close_panel()
	town.object_action(0)
	choose("One long, two short")
	check(district.has(OldTown.INNER_OPEN) and not district.rooms.gate.visible,"Correct rhythm failed to open the cellar gate")
	town.technology.close_panel()
	town.area51.hatch_discovered = true
	check(district.chapter()==OldTown.Chapter.CONSPIRACY,"Government investigation did not activate")
	town.teleport_player(Rooms.POSITIONS[Rooms.Room.CELLAR]+Rooms.EVIDENCE+Vector3(0,0,.6))
	town.update_business_room(0.0)
	town.object_action(0)
	check(not district.has(OldTown.PROOF),"Evidence was available before the final chapter")
	town.technology.close_panel()
	town.adventure.recovered = town.adventure.PART_MASK
	town.adventure.installed = town.adventure.PART_MASK
	town.object_action(0)
	check(district.chapter()==OldTown.Chapter.DECISION and district.has(OldTown.PROOF),"Final chapter did not reveal the testimony")
	town.technology.close_panel()
	district.enter_cellar_return()
	check(town.active_business==town.HISTORY_HALL and town.alien.position.is_equal_approx(Hall.ROOM+OldTown.HATCH_RETURN),"Cellar exit did not return to Hall stairs")
	town.teleport_player(Hall.ROOM+Hall.HATCH+Vector3(0,0,.35))
	town.update_business_room(0.0)
	town.object_action(0)
	check(town.active_business==town.NEITH_MARKET,"Existing Neith hatch stopped working")
	town.leave_business_room()
	town.teleport_player(Art.BULLETIN)
	district.show_board()
	choose("Post the founders’ testimony")
	check(district.has(OldTown.PUBLISHED),"Testimony was not published")
	town.technology.close_panel()

func check_save_and_coop():
	var saved: Dictionary = town.capture_progress()
	check(town.valid_saved_progress(saved),"New Old Town save failed validation")
	var previous := saved.duplicate(true)
	for key in ["old_town_flags","old_town_relic","old_town_inn"]: previous.erase(key)
	previous.erase("old_town_clock_job")
	previous.land_layout = 7
	previous.position = Art.LIBRARY
	check(town.valid_saved_progress(previous),"Pre-overhaul save failed validation")
	town.restore_progress(previous)
	check(district.flags==0 and district.relic==OldTown.Relic.NONE and clear(town.alien.position),"Legacy save did not migrate out of the new building")
	town.restore_progress(saved)
	check(district.has(OldTown.PUBLISHED) and district.relic==OldTown.Relic.SOLD and district.inn_job==3 and district.clock_job==3,"Old Town progress did not round-trip")
	var complete := Progress.capture(town)
	check(Progress.valid(town,complete,town.day),"Old Town co-op state failed validation")
	district.flags = OldTown.LEGEND
	var base := Progress.capture(town)
	district.flags = OldTown.LEGEND|OldTown.BELL_LOG
	var current := Progress.capture(town)
	var combined := Progress.merge(current,base,complete)
	check(combined.old_town==complete.old_town,"Co-op merge lost cellar progress")
	Progress.apply(town,combined)
	check(district.has(OldTown.PUBLISHED),"Co-op apply did not restore the testimony")
	var invalid := complete.duplicate(true)
	invalid.old_town = OldTown.PROOF
	check(not Progress.valid(town,invalid,town.day),"Co-op accepted evidence with missing prerequisites")
