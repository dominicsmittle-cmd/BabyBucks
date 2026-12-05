extends RefCounted

enum Shift { CLOSED, LAB, YARD }

const CELL_GATE_X := Vector2(-3.23,-1.92)
const LAB_BOUNDARY := 4.91
const YARD_BOUNDARY := 14.82
const LAB_BRIEF := Vector3(6.48,0,2.30)
const LAB_STATIONS := [Vector3(6.82,0,-.78),Vector3(9.66,0,-1.47),Vector3(13.18,0,-.78)]
const LAB_NAMES := ["Amber","Teal","Violet"]
const LAB_COLORS := [Color("#e2ac5d"),Color("#74c6ba"),Color("#b4a5e0")]
const YARD_STATIONS := [Vector3(17.06,0,-.84),Vector3(21.75,0,-2.21),Vector3(23.17,0,2.40)]
const YARD_NAMES := ["Bench","Pump","Drain hatch"]
const DESKS := [Rect2(6.17,-2.0,1.29,.60),Rect2(8.9,-2.65,1.47,.60),Rect2(12.50,-2.0,1.41,.60)]
const YARD_SOLIDS := [Rect2(16.37,-1.77,1.38,.46),Rect2(21.24,-3.26,1.05,.52)]
const AMBER := Color("#d8ae72")
const GATE_POST := Vector3(-2.5,0,-.35)
const ESCORT_PATH := [GATE_POST,Vector3(-.26,0,-.25),Vector3(-.26,0,3.44),Vector3(5.34,0,3.44),
	Vector3(8.10,0,2.86),Vector3(15.05,0,2.86),Vector3(16.91,0,2.67)]

var world: Node3D
var cell_gate: Node3D
var shift_gate: Node3D
var lab_tags: Array[Label3D] = []
var yard_tags: Array[Label3D] = []
var lab_step := 0
var yard_step := 0
var active_shift := Shift.CLOSED
var escorted := false
var returned := false
var escort_index := 0
var escort_wait := 0.0
var briefed := false

func setup(game: Node3D, room: Node3D):
	world = game
	cell_gate = room.get_node("CellGate")
	shift_gate = room.get_node("YardGate")
	for i in range(LAB_STATIONS.size()):
		lab_tags.append(label(room,LAB_STATIONS[i]+Vector3(0,1.66,-.93),LAB_NAMES[i],LAB_COLORS[i]))
	for i in range(YARD_STATIONS.size()):
		yard_tags.append(label(room,YARD_STATIONS[i]+Vector3.UP*.93,YARD_NAMES[i],AMBER))
	var examiner: Node3D = game.area51.task_force.make_actor(room,Vector3(11.77,0,-2.72),Color("#c1c9bc"),5,21,"worker")
	examiner.rotation.y = .15
	label(examiner,Vector3.UP*1.98,"Dr. Mercer",Color("#d9ece2"))
	var watcher: Node3D = game.area51.task_force.make_actor(room,Vector3(18.84,0,-2.84),Color("#343c4e"),7,4,"agent")
	watcher.rotation.y = -.48
	label(watcher,Vector3.UP*1.98,"Agent Rowe",Color("#f0d8ad"))

static func label(parent: Node3D, at: Vector3, words: String, tint: Color) -> Label3D:
	var tag := Label3D.new()
	parent.add_child(tag)
	tag.position = at
	tag.text = words
	tag.font_size = 32
	tag.pixel_size = .009
	tag.outline_size = 10
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.modulate = tint
	return tag

static func build(game: Node3D, room: Node3D):
	var wall := Color("#445a60")
	var steel := Color("#6a8080")
	var tile := Color("#7e9391")
	var soil := Color("#78836c")
	game.room_piece(room,Vector3(9.84,-.105,0),Vector3(9.68,.21,8),tile)
	game.room_piece(room,Vector3(19.85,-.11,0),Vector3(10.16,.21,8),soil)
	game.room_piece(room,Vector3(9.85,1.25,-3.92),Vector3(9.72,2.5,.15),wall)
	for x in range(5,15):
		game.room_piece(room,Vector3(x,.014,-.12),Vector3(.024,.018,7.6),steel)
	for z in [-2.70,-1.35,0.0,1.35,2.70]:
		game.room_piece(room,Vector3(9.85,.014,z),Vector3(9.72,.018,.024),steel)
	game.room_piece(room,Vector3(4.92,1.0,-.94),Vector3(.17,2.0,5.93),wall)
	game.room_piece(room,Vector3(14.83,1.02,-.94),Vector3(.17,2.04,5.93),wall)
	game.room_piece(room,Vector3(14.83,.02,2.87),Vector3(.61,.039,1.95),AMBER)
	for y in [.78,1.57,2.06]:
		game.room_piece(room,Vector3(19.86,y,-3.91),Vector3(10.22,.058,.062),steel)
		game.room_piece(room,Vector3(24.89,y,0),Vector3(.07,.059,7.9),steel)
	for i in range(21):
		game.room_piece(room,Vector3(14.91+float(i)*.5,1.02,-3.91),Vector3(.047,2.04,.049),steel)
	for i in range(17):
		game.room_piece(room,Vector3(24.90,1.02,-3.90+float(i)*.485),Vector3(.047,2.04,.049),steel)
	for x in [16.74,19.28,21.82,23.91]:
		for z in [-2.6,2.39]:
			game.room_piece(room,Vector3(x,.009,z),Vector3(1.75,.025,.17),Color("#cab791"))
	label(room,Vector3(9.7,2.28,-3.78),"SIGNAL TEST LAB",Color("#deeee8"))
	label(room,Vector3(20.0,2.46,-3.63),"EXERCISE YARD",Color("#e9e1c7"))
	for i in range(LAB_STATIONS.size()):
		var at: Vector3 = LAB_STATIONS[i]+Vector3(0,0,-.93)
		game.room_piece(room,at+Vector3.UP*.52,Vector3(1.31,1.04,.58),wall)
		game.room_piece(room,at+Vector3(0,1.18,-.03),Vector3(.89,.39,.19),steel)
		game.room_piece(room,at+Vector3(0,1.19,.074),Vector3(.72,.28,.038),LAB_COLORS[i])
		game.room_piece(room,at+Vector3(.34,1.06,.25),Vector3(.18,.043,.17),LAB_COLORS[i])
	game.room_piece(room,LAB_BRIEF+Vector3(-.15,.43,-.66),Vector3(.9,.86,.46),steel)
	game.room_piece(room,LAB_BRIEF+Vector3(-.15,.90,-.66),Vector3(.78,.091,.34),Color("#b3c6ad"))
	for light_at in [Vector3(9.7,2.85,.37),Vector3(19.6,3.21,.22)]:
		var lamp := OmniLight3D.new()
		room.add_child(lamp)
		lamp.position = light_at
		lamp.light_color = Color("#def5e1")
		lamp.light_energy = .78
		lamp.omni_range = 8.1
	for x in [16.54,17.57]:
		game.room_piece(room,Vector3(x,.21,-1.55),Vector3(.16,.42,.35),wall)
	game.room_piece(room,Vector3(17.055,.44,-1.55),Vector3(1.43,.11,.42),Color("#aa936e"))
	game.room_piece(room,Vector3(21.76,.62,-2.99),Vector3(1.0,1.24,.51),wall)
	game.room_piece(room,Vector3(21.76,1.27,-2.99),Vector3(.78,.18,.37),steel)
	game.room_piece(room,Vector3(23.17,.047,2.4),Vector3(.99,.093,.75),Color("#515e55"))
	for z in [2.15,2.28,2.47,2.64]:
		game.room_piece(room,Vector3(23.17,.098,z),Vector3(.79,.016,.04),steel)
	var gate := Node3D.new()
	gate.name = "YardGate"
	room.add_child(gate)
	gate.position = Vector3(14.83,0,2.91)
	for z in [-.90,-.62,-.3,0.0,.3,.62,.90]:
		game.room_piece(gate,Vector3(0,.94,z),Vector3(.09,1.86,.065),steel)
	for y in [.30,1.62]:
		game.room_piece(gate,Vector3(0,y,0),Vector3(.09,.08,1.91),steel)

func reset():
	lab_step = 0
	yard_step = 0
	reset_escort()

func reset_escort():
	active_shift = Shift.CLOSED
	escorted = false
	returned = false
	escort_wait = 0.0
	escort_index = 0
	briefed = false
	update_doors()

func wanted_shift() -> Shift:
	if not world.area51.intake_done: return Shift.CLOSED
	if world.day<=world.area51.captured_day: return Shift.LAB
	if world.day<world.area51.captured_day+world.area51.HOLD_DAYS or yard_step<YARD_STATIONS.size(): return Shift.YARD
	return Shift.CLOSED

func restore_progress(lab_progress: int, yard_progress: int):
	reset_escort()
	lab_step = lab_progress
	yard_step = yard_progress
	active_shift = wanted_shift()
	returned = complete()
	update_doors()

func complete() -> bool:
	return (active_shift==Shift.LAB and lab_step>=LAB_STATIONS.size()) or (active_shift==Shift.YARD and yard_step>=YARD_STATIONS.size())

func gate_open() -> bool:
	return active_shift!=Shift.CLOSED and escorted and not returned

func update_doors():
	cell_gate.position.y = 2.05 if gate_open() else 0.0
	shift_gate.position.y = 2.05 if gate_open() and active_shift==Shift.YARD else 0.0

func advance(delta: float):
	var desired := wanted_shift()
	if desired!=active_shift:
		reset_escort()
		active_shift = desired
	var local: Vector3 = world.area51.local_position()
	var vale: Node3D = world.area51.guard
	if active_shift==Shift.CLOSED or returned:
		world.area51.update_staff(delta)
		return
	var station: Vector3 = ESCORT_PATH[escort_index]
	world.area51.step_staff(vale,station,2.55,delta)
	if vale.position.distance_to(station)<.12:
		var last := 4 if active_shift==Shift.LAB else ESCORT_PATH.size()-1
		if not escorted:
			escort_wait += delta
			vale.rotation.y = PI
			if escort_wait>=.72:
				escorted = true
				update_doors()
				world.disguise.note("Vale • Follow me to the signal lab." if active_shift==Shift.LAB else "Vale • Time for yard rounds.",5.0)
		elif escort_index<last and vale.position.distance_to(local)<5.2:
			escort_index += 1
	if active_shift==Shift.LAB and not briefed and local.x>LAB_BOUNDARY+.3:
		briefed = true
		show_order()
	for i in range(lab_tags.size()):
		lab_tags[i].visible = active_shift==Shift.LAB and local.x>3.9
	for i in range(yard_tags.size()):
		yard_tags[i].visible = active_shift==Shift.YARD and local.x>13.4
		yard_tags[i].modulate = AMBER if i==yard_step else Color("#b1bbb1")

func move(from: Vector3, to: Vector3) -> Vector3:
	if not gate_open():
		return Vector3(clampf(to.x,-4.48,-1.14),0,clampf(to.z,-3.42,-.98))
	var cell_side := Vector2(-4.58,-.81)
	if to.x<cell_side.y and to.z<-.75 and (to.x<cell_side.x or to.z<-3.51): return from
	if (from.z<-.75)!=(to.z<-.75) and to.x<-.79:
		if to.x<CELL_GATE_X.x+.13 or to.x>CELL_GATE_X.y-.13: return from
	if (from.x<-.79)!=(to.x<-.79) and to.z<-.75: return from
	if (absf(to.x-LAB_BOUNDARY)<.22 or absf(to.x-YARD_BOUNDARY)<.23) and to.z<1.88: return from
	if to.x>YARD_BOUNDARY-.20 and active_shift!=Shift.YARD: return from
	var point := Vector2(to.x,to.z)
	for footprint: Rect2 in DESKS:
		if footprint.has_point(point): return from
	for footprint: Rect2 in YARD_SOLIDS:
		if footprint.has_point(point): return from
	if to.x<LAB_BOUNDARY-.23 and (to.z>=-.51 or to.x>=-.59):
		return world.area51.clear_room_step(from,to)
	return to

func action(local: Vector3) -> String:
	if not gate_open(): return ""
	if complete() and local.z<-.94 and local.x<-.97: return "End lab session" if active_shift==Shift.LAB else "End yard time"
	if active_shift==Shift.LAB and not complete():
		if local.distance_to(LAB_BRIEF)<1.08: return "Read pulse order"
		for i in range(LAB_STATIONS.size()):
			if local.distance_to(LAB_STATIONS[i])<1.10: return "Play "+LAB_NAMES[i]+" pulse"
	if active_shift==Shift.YARD and not complete() and local.distance_to(YARD_STATIONS[yard_step])<1.14:
		return "Study drain hatch" if yard_step==2 else "Check "+YARD_NAMES[yard_step].to_lower()
	return ""

func order(offset: int) -> int:
	return posmod((world.area51.captured_day%3)+offset*2,LAB_NAMES.size())

func show_order():
	world.disguise.note("Mercer • Play %s, then %s, then %s at the consoles." % [LAB_NAMES[order(0)],LAB_NAMES[order(1)],LAB_NAMES[order(2)]],12.0)

func interact(choice: String, local: Vector3):
	if choice.begins_with("End "):
		returned = true
		update_doors()
		world.disguise.note("Vale • Back in the cell. Rest on the bunk until morning.")
		return
	if choice=="Read pulse order":
		show_order()
		return
	if active_shift==Shift.LAB and not complete():
		for i in range(LAB_STATIONS.size()):
			if local.distance_to(LAB_STATIONS[i])>=1.10: continue
			if i!=order(lab_step):
				lab_step = 0
				world.disguise.note("Mercer • That pulse was out of sequence. Check the order and try again.")
			else:
				lab_step += 1
				if complete():
					world.disguise.note("Mercer • Same signal as the crash site. Vale, return the subject to the cell.",9.0)
				else:
					world.disguise.note("Pulse accepted • %d/3" % lab_step)
			return
	if active_shift==Shift.YARD and not complete():
		yard_step += 1
		match yard_step:
			1: world.disguise.note("Rowe's rounds pass the bench before the pump. Follow the painted yard marks.")
			2: world.disguise.note("The pump runs toward Eastbank. The drain hatch should tell you where it comes out.")
			3: world.disguise.note("A Graywater plate links the fog pumps to the cell vent. Maintenance opens the drain tomorrow.",9.0)

func shift_status() -> String:
	if not gate_open(): return "Containment • Vale is coming"
	if complete(): return "Containment • Return to your cell"
	if active_shift==Shift.LAB: return "Signal lab • Pulse sequence %d/3" % lab_step
	return "Yard rounds • %s (%d/3)" % [YARD_NAMES[yard_step],yard_step]
