extends RefCounted

const Art := preload("res://OldTownArt.gd")
const Rooms := preload("res://OldTownRooms.gd")
const Hall := preload("res://HistoryHall.gd")
const Motion := preload("res://ResidentMotion.gd")
enum Chapter { ARRIVAL = 1, BECOMING_HUMAN, SOMETHING_WRONG, CONSPIRACY, DECISION }
enum Relic { NONE, UNAPPRAISED, APPRAISED, RESTORED, SOLD }
const LEGEND := 1
const BELL_LOG := 2
const FERRY_REGISTER := 4
const INNER_OPEN := 8
const PROOF := 16
const PUBLISHED := 32
const KNOWN_FLAGS := LEGEND|BELL_LOG|FERRY_REGISTER|INNER_OPEN|PROOF|PUBLISHED
const CELLAR_HATCH := Vector3(-2.9,0,-3.76)
const HATCH_RETURN := CELLAR_HATCH+Vector3(0,0,1.12)
const ARCHIVE_TABLE := Vector3(2.78,0,-3.86)
const LIBRARY_CLEARANCE := Art.LIBRARY+Vector3(0,0,5.15)
const FESTIVAL_CONTACT := Art.STAGE+Vector3(0,0,2.14)
const MILL_CONTACT := Art.MILL_WALK+Vector3(.48,0,0)
const NIGHT_CONTACT := Art.GRAVE+Vector3(-1.25,0,0)
const ACQUIRE_CENTS := 600
const RESTORE_CENTS := 900
const SALE_CENTS := 2650
const INN_REWARD := 1600
const CLOCK_JOB_REWARD := 1200

var world: Node3D
var ui: RefCounted
var rooms := Rooms.new()
var flags := 0
var relic := Relic.NONE
var inn_job := 0
var clock_job := 0
var busker: Node3D
var official: Node3D
var records_clerk: Node3D
var echo: Node3D
var sealed_boxes: Node3D
var festival_playback: AudioStreamPlayer

func setup(game: Node3D):
	world = game
	ui = world.technology
	busker = world.town_activities.person(world,Art.STAGE+Vector3(0,.39,.15),"Iris",Color("#845d83"))
	official = world.town_activities.person(world,LIBRARY_CLEARANCE+Vector3(-2.38,0,.86),"Records officer",Color("#565b67"))
	records_clerk = world.town_activities.person(world,LIBRARY_CLEARANCE+Vector3(-3.08,0,-.63),"Records clerk",Color("#666579"))
	echo = world.town_activities.person(world,NIGHT_CONTACT+Vector3(-.55,0,-.48),"Ferry keeper’s echo",Color("#698278"))
	sealed_boxes = Node3D.new()
	world.add_child(sealed_boxes)
	sealed_boxes.position = LIBRARY_CLEARANCE+Vector3(-3.03,0,-1.45)
	for at in [Vector3(0,.29,0),Vector3(.71,.29,-.14),Vector3(.03,.73,-.05)]:
		world.room_piece(sealed_boxes,at,Vector3(.67,.46,.50),Color("#7e7159"))
		world.room_piece(sealed_boxes,at+Vector3(0,0,.257),Vector3(.29,.11,.023),Color("#b46451"))
	festival_playback = AudioStreamPlayer.new()
	world.add_child(festival_playback)
	festival_playback.bus = &"Sound Effects"
	festival_playback.volume_db = -15.0
	for prop in [busker,official,records_clerk,echo,sealed_boxes]: prop.hide()

func build_hall_fixtures(game: Node3D, room: Node3D):
	game.room_piece(room,CELLAR_HATCH+Vector3(0,.048,0),Vector3(1.42,.105,.85),Art.WOOD)
	for i in range(4):
		game.room_piece(room,CELLAR_HATCH+Vector3((i-1.5)*.28,.11,0),Vector3(.035,.035,.78),Art.IRON)
	Hall.add_sign(room,CELLAR_HATCH+Vector3(0,.76,-.14),"CELLAR STAIRS",23)
	game.room_piece(room,ARCHIVE_TABLE+Vector3(0,.39,0),Vector3(1.37,.72,.59),Art.WOOD)
	game.room_piece(room,ARCHIVE_TABLE+Vector3(.03,.79,0),Vector3(.68,.10,.47),Art.SCALLOP)
	Hall.add_sign(room,ARCHIVE_TABLE+Vector3(0,1.13,-.03),"ARCHIVE",24)

func chapter() -> int:
	var story = world.adventure
	if story.flight_ready() or story.orbit_complete: return Chapter.DECISION
	if world.area51.hatch_discovered or world.area51.fog_known or story.seen_count(story.recovered&story.EVENT_MASK)>=3: return Chapter.CONSPIRACY
	if story.chapters.current()>=story.Chapters.Chapter.MYSTERY or story.lead_available(story.Part.COMPUTER):
		return Chapter.SOMETHING_WRONG
	if has(LEGEND) or world.day>=3 or bool(story.recovered&story.EVENT_MASK): return Chapter.BECOMING_HUMAN
	return Chapter.ARRIVAL

func has(flag: int) -> bool:
	return flags&flag!=0

static func valid_flags(value: Variant) -> bool:
	if not value is int or value<0 or value>KNOWN_FLAGS: return false
	if value&BELL_LOG and not value&LEGEND: return false
	if value&FERRY_REGISTER and (value&(BELL_LOG|LEGEND))!=(BELL_LOG|LEGEND): return false
	if value&INNER_OPEN and not value&FERRY_REGISTER: return false
	if value&PROOF and not value&INNER_OPEN: return false
	return not value&PUBLISHED or bool(value&PROOF)

func festival_open() -> bool:
	return posmod(world.day-2,7)==0 and world.day_time>=25.0 and world.day_time<75.0 and not world.rain_today

func near(at: Vector3, reach: float = 1.8) -> bool:
	return world.alien.position.distance_squared_to(at)<=reach*reach

func update_actors(delta: float, outdoors: bool):
	var in_district := Art.AREA.has_point(Vector2(world.alien.position.x,world.alien.position.z))
	var nearby := outdoors and in_district
	var stage := chapter() if nearby else Chapter.ARRIVAL
	busker.visible = nearby and festival_open()
	official.visible = nearby and stage==Chapter.CONSPIRACY and world.day_time>=13.0 and world.day_time<83.0
	records_clerk.visible = official.visible
	sealed_boxes.visible = stage==Chapter.CONSPIRACY or (world.wall_map_open and chapter()==Chapter.CONSPIRACY)
	echo.visible = nearby and world.day_time>=93.75 and world.day_time<145.0
	if busker.visible:
		Motion.set_pose(busker,Motion.Pose.TALK)
		world.sync_cozy_arms(busker)
		Motion.animate_mesh(busker,world.clock,1.0)
	if official.visible:
		var route_left := LIBRARY_CLEARANCE+Vector3(-2.4,0,1.42)
		var route_right := LIBRARY_CLEARANCE+Vector3(2.4,0,1.42)
		var weight := .5+.5*sin(world.clock*.4)
		var target := route_left.lerp(route_right,weight)
		world.walk_npc(official,target,delta,1.07,.08)
		Motion.set_pose(records_clerk,Motion.Pose.READ)
		world.sync_cozy_arms(records_clerk)
		Motion.animate_mesh(records_clerk,world.clock,1.0)
	if echo.visible:
		echo.position.y = .10+sin(world.clock*1.5)*.06
	if festival_playback.playing and (not busker.visible or not near(FESTIVAL_CONTACT,10.0)):
		festival_playback.stop()

func offer_activity(activities) -> bool:
	if not Art.AREA.has_point(Vector2(world.alien.position.x,world.alien.position.z)): return false
	if near(Art.BULLETIN):
		activities.offer("Read the Old Town board",show_board)
	elif busker.visible and near(FESTIVAL_CONTACT,2.30):
		activities.offer("Hear the ferry song",show_festival)
	elif near(Art.GRAVE):
		activities.offer("Read the ferry memorial",show_memorial)
	elif echo.visible and near(NIGHT_CONTACT):
		activities.offer("Listen to the ferry keeper",meet_echo)
	elif near(MILL_CONTACT):
		activities.offer("Inspect the ferry mill",show_mill)
	else:
		return false
	return true

func note(title: String, sub: String, words: String):
	ui.open_panel(title,sub,words)

func close_choice():
	ui.add_choice("Close",ui.close_panel)

func show_board():
	if not ui.outdoor_safe() or not near(Art.BULLETIN): return
	var schedule := "Founders’ Fair runs every seven days, starting on Day 2, from 10 AM to 6 PM in dry weather."
	if festival_open(): schedule = "Founders’ Fair is on now. Iris is singing by the fountain."
	note("Founder’s Square","Historic Old Town",schedule+"\n\nThe archive is north of the square. The chapel, mill and ferry memorial are to the west.")
	if chapter()==Chapter.CONSPIRACY:
		ui.add_choice("Read the records seizure notice",show_seizure)
	if has(PROOF) and not has(PUBLISHED) and chapter()==Chapter.DECISION:
		ui.add_choice("Post the founders’ testimony",publish)
	if has(PUBLISHED):
		ui.add_choice("Read the founders’ testimony",show_proof)
	close_choice()

func show_festival():
	if not ui.outdoor_safe() or not busker.visible or not near(FESTIVAL_CONTACT,2.30): return
	note("Founders’ Fair","Iris • Ferry ballad","“Two bells for the boat home, one for the fog. If the river goes quiet, look for the light by the clock.”")
	ui.add_choice("Listen to Iris play",play_ferry_song)
	close_choice()

func play_ferry_song():
	if not festival_open() or not near(FESTIVAL_CONTACT,2.3): return
	if festival_playback.stream==null:
		const RATE := 16000
		const NOTE_LENGTH := 4000
		var notes := [392.0,493.88,587.33,523.25,493.88,440.0,392.0,293.66,392.0]
		var data := PackedByteArray()
		data.resize(notes.size()*NOTE_LENGTH*2)
		for i in range(notes.size()):
			for j in range(NOTE_LENGTH):
				var t := float(j)/RATE
				var envelope := minf(1.0,t*115.0)*exp(-t*14.0)
				var harmonic := TAU*float(notes[i])*t
				data.encode_s16((i*NOTE_LENGTH+j)*2,roundi((sin(harmonic)+.24*sin(harmonic*2.0))*envelope*14000.0))
		var song := AudioStreamWAV.new()
		song.format = AudioStreamWAV.FORMAT_16_BITS
		song.mix_rate = RATE
		song.data = data
		festival_playback.stream = song
	festival_playback.play()
	flags |= LEGEND

func show_mill():
	if not ui.outdoor_safe() or not near(MILL_CONTACT): return
	flags |= LEGEND
	var words := "The mill ran a water clock for the first ferry dock. A brass plate says spare parts were logged in the tower and stored below the Hall."
	if clock_job==1:
		clock_job = 2
		words += "\n\nThe plate gives you the missing number. The mill clock runs seven minutes slow so the crew never casts off before all the passengers are aboard."
	note("Old Ferry Mill","Heritage walk",words)
	close_choice()

func show_memorial():
	if not ui.outdoor_safe() or not near(Art.GRAVE): return
	flags |= LEGEND
	var words := "The names on this stone belong to the crew that kept the ferry running the night the sky caught fire."
	if inn_job==1:
		inn_job = 2
		words += "\n\nYou make a rubbing of the worn names for the traveler at the Ferry Inn."
	note("Ferry crew memorial","Ferry Chapel churchyard",words)
	close_choice()

func meet_echo():
	if not ui.outdoor_safe() or not echo.visible or not near(NIGHT_CONTACT): return
	flags |= LEGEND
	note("Ferry keeper’s echo","After dark","“There was no storm. Something came down beside us and knocked three times. Go to the old clock. I left the signal in the bell log.”")
	close_choice()

func resident_line(role: int, entry: Dictionary) -> String:
	match role:
		0:
			return "I remember lights on the river before your time. Someone at the chapel still leaves a lamp for the crew." if chapter()<Chapter.CONSPIRACY else "Those officials asked about a storm. There wasn’t a cloud in the sky that night."
		1:
			return "Start with the founding ledger at the Library. Once you know whose names were erased, I can show you where we kept their papers." if int(entry.trust)<1 else "You’ve been kind to the people here. Check the old bell log, then try the cellar stairs in the Hall."
		2:
			return "A visitor sold me a paperweight that hums in the rain. I’ll put it on the appraisal tray if you want a look."
		3:
			if entry.get("heard",0)>0 and entry.get("heard_day",0)>0 and world.day-int(entry.heard_day)<=2:
				return "Word gets round quickly when visitors start helping or poking around. People talk by the fountain when they think nobody’s listening."
			return "Try the square when Iris is playing. Half this town tells its secrets over a good ferry song."
		_:
			return "I wind the town clock before the evening bell. If I’m gone after that, look for the lantern at the chapel."

func room_index(index: int) -> int:
	return index-world.OLD_TOWN_FIRST

func hall_actions(local: Vector3) -> Array:
	if local.distance_to(CELLAR_HATCH)<1.47: return ["Hall cellar stairs","",""]
	if local.distance_to(ARCHIVE_TABLE)<1.49: return ["Read the Hall archive","",""]
	return Hall.actions(local)

func hall_interact(local: Vector3):
	if local.distance_to(CELLAR_HATCH)<1.47:
		if chapter()<Chapter.SOMETHING_WRONG or not has(BELL_LOG):
			note("Hall cellar stairs","Locked","Read the founding ledger in the Library and check the bell log in the Clock Tower. The archive opens during the town’s scheduled archive event.")
			close_choice()
		else:
			world.enter_business_room(world.OLD_TOWN_CELLAR)
	elif local.distance_to(ARCHIVE_TABLE)<1.49:
		show_archive(true)
	else:
		Hall.interact(world,0,local)

func enter_cellar_return():
	world.enter_business_room(world.HISTORY_HALL)
	world.teleport_player(Hall.ROOM+HATCH_RETURN)
	world.update_business_room(0.0)

func room_action(index: int, local: Vector3) -> String:
	match index:
		Rooms.Room.TOWER:
			return "Read the bell log" if local.distance_to(Rooms.GEAR)<1.61 else ""
		Rooms.Room.CELLAR:
			if local.distance_to(Rooms.LEDGER)<1.51: return "Inspect the ferry register"
			if not has(INNER_OPEN) and local.distance_to(Rooms.INNER_GATE)<1.53: return "Tune the iron gate"
			if local.distance_to(Rooms.EVIDENCE)<1.59: return "Open the survey safe"
			return ""
		_:
			if local.distance_to(Rooms.COUNTER)>1.56: return ""
			return ["Appraisal and sales","Search the archive","Talk to the traveler","Use the repair bench"][index]

func interact_room(index: int, local: Vector3):
	if room_action(index,local).is_empty(): return
	match index:
		Rooms.Room.ANTIQUES: show_antiques()
		Rooms.Room.LIBRARY: show_archive()
		Rooms.Room.INN: show_inn()
		Rooms.Room.WORKSHOP: show_workshop()
		Rooms.Room.TOWER: show_bell_log()
		Rooms.Room.CELLAR:
			if local.distance_to(Rooms.LEDGER)<1.51: show_register()
			elif not has(INNER_OPEN): show_gate()
			else: open_safe()

func at_counter(index: int) -> bool:
	return world.active_business==world.OLD_TOWN_FIRST+index and not room_action(index,world.alien.position-Rooms.POSITIONS[index]).is_empty()

func show_antiques():
	var words := "Arthur has a brass paperweight on the tray. It hums in the rain."
	match relic:
		Relic.UNAPPRAISED: words = "Arthur thinks you bought a fancy egg timer. He’ll compare the marks with his catalog."
		Relic.APPRAISED: words = "Arthur’s catalog calls it a tide gauge. Someone scratched a star chart into the case. The workshop can clean the contacts."
		Relic.RESTORED: words = "The gauge lights up when you point it toward the river. Arthur will put it in his rare finds cabinet if you sell it."
		Relic.SOLD: words = "Arthur put the restored gauge in his rare finds cabinet under ‘Very Fancy Egg Timer’."
	note("Arthur’s Antiques","Tide gauge",words)
	match relic:
		Relic.NONE: ui.add_choice("Buy brass paperweight  •  $6",buy_relic,world.cash_cents()<ACQUIRE_CENTS)
		Relic.UNAPPRAISED: ui.add_choice("Appraise the paperweight",appraise)
		Relic.RESTORED: ui.add_choice("Sell restored gauge  •  $26.50",sell_relic)
	close_choice()

func buy_relic():
	if not at_counter(Rooms.Room.ANTIQUES) or relic!=Relic.NONE or not world.town_economy.spend(ACQUIRE_CENTS): return
	relic = Relic.UNAPPRAISED
	show_antiques()

func appraise():
	if not at_counter(Rooms.Room.ANTIQUES) or relic!=Relic.UNAPPRAISED: return
	relic = Relic.APPRAISED
	show_antiques()

func show_workshop():
	var words := "The workbench has a lens polisher, fine screwdrivers, and a bowl of clean contacts."
	if relic==Relic.RESTORED: words = "The tide gauge is working. You can keep it in your pack or sell it at Arthur’s."
	elif relic==Relic.UNAPPRAISED: words = "Get Arthur to identify the paperweight before opening the seal."
	note("Restoration Workshop","Repair bench",words)
	if relic==Relic.APPRAISED: ui.add_choice("Restore tide gauge  •  $9",restore_relic,world.cash_cents()<RESTORE_CENTS)
	close_choice()

func restore_relic():
	if not at_counter(Rooms.Room.WORKSHOP) or relic!=Relic.APPRAISED or not world.town_economy.spend(RESTORE_CENTS): return
	relic = Relic.RESTORED
	show_workshop()

func sell_relic():
	if not at_counter(Rooms.Room.ANTIQUES) or relic!=Relic.RESTORED: return
	relic = Relic.SOLD
	pay(SALE_CENTS)
	show_antiques()

func pay(cents: int):
	world.recycling_cash = float(world.cash_cents()+cents)/100.0
	world.refresh_recycling_hud()

func pack_item() -> String:
	return ["","Humming paperweight","Appraised tide gauge","Restored tide gauge",""][relic]

func show_inn():
	var words: String = [
		"Leona came to find her great-grandmother’s name. The Ferry Chapel memorial has the crew list, but the stone’s badly worn.",
		"Leona lends you charcoal and paper. Follow the path west of the square to the Ferry Chapel churchyard.",
		"Leona traces one of the names with her finger. Her great-grandmother was the one who brought the last ferry in.",
		"Leona framed your rubbing beside the guest book. The old crew finally has all its names up again.",
	][inn_job]
	note("Names on the Last Ferry","Leona • Ferry Inn",words)
	if inn_job==0: ui.add_choice("Find the names on the memorial",accept_inn_job)
	if inn_job==2: ui.add_choice("Give Leona the rubbing  •  $16",finish_inn_job)
	ui.add_choice("Talk to Owen",show_clock_job)
	close_choice()

func accept_inn_job():
	if not at_counter(Rooms.Room.INN) or inn_job!=0: return
	inn_job = 1
	show_inn()

func finish_inn_job():
	if not at_counter(Rooms.Room.INN) or inn_job!=2: return
	inn_job = 3
	pay(INN_REWARD)
	show_inn()

func show_clock_job():
	if not at_counter(Rooms.Room.INN): return
	var words: String = [
		"Owen promised to deliver a perfect clock to the mayor. The old ferry clock he copied loses time with astonishing precision. Read the mill’s brass plate to find out why.",
		"Owen hands you his notes. The mill still has its original brass plate by the lower wharf.",
		"Owen needs the number and the reason for the delay, or he’ll wind both clocks to the wrong time again.",
		"Owen left the clock seven minutes slow and delivered it with a sign so nobody misses the bus.",
	][clock_job]
	note("The Late Clock","Owen • Ferry Inn",words)
	if clock_job==0: ui.add_choice("Look for the mill’s brass plate",accept_clock_job)
	if clock_job==2: ui.add_choice("Explain the ferry delay  •  $12",finish_clock_job)
	ui.add_choice("Talk to Leona",show_inn)
	close_choice()

func accept_clock_job():
	if not at_counter(Rooms.Room.INN) or clock_job!=0: return
	clock_job = 1
	show_clock_job()

func finish_clock_job():
	if not at_counter(Rooms.Room.INN) or clock_job!=2: return
	clock_job = 3
	pay(CLOCK_JOB_REWARD)
	show_clock_job()

func show_archive(in_hall: bool = false):
	var stage := chapter()
	var words := "The founding ledger begins with five homes, the ferry mill and a hand-drawn map of Founder’s Square."
	match stage:
		Chapter.BECOMING_HUMAN:
			words += "\n\nThe ferry crew used the bell to guide boats through fog. Walter remembers a night when something answered from the water."
		Chapter.SOMETHING_WRONG:
			words += "\n\nThe archive index records three crashes decades apart, each filed as a ‘dry storm’. A handwritten cross-reference points to a second register beneath the Hall."
		Chapter.CONSPIRACY:
			words = "Government officers have taken the original crash files. Eleanor left a note inside the founding ledger. ‘The crew kept their own register below the Hall. Read the clock before trying the gate.’"
		Chapter.DECISION:
			words = "A copied survey sits beside the founding ledger. The proof in the Hall cellars can fill the last gap in the town’s account."
	note("History Hall archive" if in_hall else "Archive & Library","Founding ledger",words)
	if not has(LEGEND): ui.add_choice("Record the ferry legend",record_legend.bind(in_hall))
	if has(PROOF): ui.add_choice("Read the founders’ testimony",show_proof)
	close_choice()

func record_legend(in_hall: bool):
	flags |= LEGEND
	show_archive(in_hall)

func show_bell_log():
	if not has(LEGEND):
		note("Clock Tower","The bell log","The binder is sorted by founding families. Read the library’s founding ledger, the ferry memorial or the mill plaque to identify the old ferry crew.")
	else:
		flags |= BELL_LOG
		note("Clock Tower","Ferry keeper’s bell log","The inside cover reads ‘One long bell and two short bells, starting at twelve.’ The cellar lock was rebuilt to take the same signal.")
	close_choice()

func show_register():
	flags |= FERRY_REGISTER
	note("Ferry register","History Hall cellars","Two crews recorded an object falling out of a clear sky years before your own crash. The survey safe holds the original signed depositions. The lock takes the keeper’s signal.")
	close_choice()

func show_gate():
	note("Keeper’s gate","History Hall cellars","Three keys on the iron gate ring three different rhythms. Read the ferry register here and match the bell log from the Clock Tower.")
	ui.add_choice("Two long, one short",try_gate.bind(false),not has(FERRY_REGISTER))
	ui.add_choice("One long, two short",try_gate.bind(true),not has(FERRY_REGISTER))
	close_choice()

func try_gate(correct: bool):
	if not at_counter(Rooms.Room.CELLAR) or not has(FERRY_REGISTER) or has(INNER_OPEN): return
	if correct:
		flags |= INNER_OPEN
		rooms.gate.hide()
		note("Keeper’s gate","History Hall cellars","The gate slides up. There’s a survey safe at the end of the next passage.")
	else:
		note("Keeper’s gate","History Hall cellars","The gate stays shut. Check which note comes first in the tower’s bell log.")
	close_choice()

func open_safe():
	if chapter()<Chapter.DECISION:
		note("Survey safe","Inner cellar","The safe’s reader needs a ship signature. Come back after the ship is flight-ready.")
		close_choice()
		return
	flags |= PROOF
	show_proof()

func show_seizure():
	note("Records seizure notice","Government archive order","Original ferry survey sheets, crash reports and recovered materials have been removed for review. Public museum exhibits and local family records remain available.")
	close_choice()

func show_proof():
	note("Founders’ testimony","Original signed depositions","A survivor from another world helped the ferry crews bring people home. The town hid the survivor while officials took everything they could search. The signed copies prove someone who arrived the way you did already chose to stay.")
	close_choice()

func publish():
	if not ui.outdoor_safe() or not near(Art.BULLETIN) or not has(PROOF) or chapter()!=Chapter.DECISION: return
	flags |= PUBLISHED
	note("Founders’ testimony","Posted in Founder’s Square","You post the original depositions. Now the people who live here can read what their own families did that night.")
	close_choice()
