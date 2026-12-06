extends RefCounted

const Art := preload("res://OldTownArt.gd")
const Hall := preload("res://HistoryHall.gd")
enum Room { ANTIQUES, LIBRARY, INN, WORKSHOP, TOWER, CELLAR }
const NAMES := ["Arthur’s Antiques","Archive & Library","Ferry Inn","Restoration Workshop","Clock Tower","Hall Cellars"]
const POSITIONS := [
	Vector3(-240,0,351),Vector3(-212,0,351),Vector3(-184,0,351),
	Vector3(-156,0,351),Vector3(-128,0,351),Vector3(-94,0,351),
]
const COUNTER := Vector3(0,0,-1.07)
const GEAR := Vector3(0,0,-3.42)
const INNER_GATE := Vector3(0,0,-3.05)
const LEDGER := Vector3(-2.82,0,-.42)
const EVIDENCE := Vector3(0,0,-6.3)
const WOOD := Color("#785744")
const STONE := Color("#a3988a")
const TRIM := Color("#e5c69a")

var gate: Node3D
var gear: Node3D

func build(world: Node3D, room: Node3D, index: int):
	room.position = POSITIONS[index]
	var cellar := index==Room.CELLAR
	var length := 12.1 if cellar else 9.0
	var center := -1.55 if cellar else 0.0
	var high := 3.18 if index==Room.TOWER else 2.75
	var floor_color := STONE.darkened(.22) if cellar else WOOD.lightened(.22)
	world.room_piece(room,Vector3(0,-.11,center),Vector3(10.2,.22,length),floor_color)
	world.room_piece(room,Vector3(0,high*.5,center-length*.5),Vector3(10.2,high,.25),STONE if cellar else TRIM)
	world.room_piece(room,Vector3(-5.04,1.04,center),Vector3(.20,2.08,length),STONE.darkened(.13) if cellar else TRIM.darkened(.14))
	for i in range(-6,7):
		world.room_piece(room,Vector3(float(i)*.75,.009,center),Vector3(.022,.012,length-.2),floor_color.darkened(.17))
	var runner := Art.COPPER if index in [Room.LIBRARY,Room.TOWER] else Color("#985e50")
	world.room_piece(room,Vector3(0,.017,2.1),Vector3(2.15,.025,3.3),runner)
	Hall.add_sign(room,Vector3(0,high-.26,center-length*.5+.2),NAMES[index].to_upper(),37)
	Hall.add_sign(room,Vector3(0,.31,4.18),"EXIT",27)
	for x in [-4.1,4.1]:
		var bulb: MeshInstance3D = world.room_piece(room,Vector3(x,2.04,center-length*.5+.22),Vector3(.19,.28,.16),Color("#eec582"))
		bulb.material_override.emission_enabled = true
		bulb.material_override.emission = Color("#eec582")
	if cellar:
		build_cellar(world,room)
	elif index==Room.TOWER:
		build_tower(world,room)
	else:
		build_shop(world,room,index)

func build_shop(world: Node3D, room: Node3D, index: int):
	var trim: Color = [Color("#a4835d"),Art.COPPER,Color("#8e5c53"),Color("#65766f")][index]
	world.room_piece(room,Vector3(0,.43,-2.05),Vector3(3.25,.85,.94),WOOD)
	world.room_piece(room,Vector3(0,.89,-2.05),Vector3(3.4,.15,1.10),trim)
	Hall.add_sign(room,Vector3(0,1.25,-2.02),["APPRAISAL","READING DESK","GUEST BOOK","REPAIR BENCH"][index],26)
	for x in [-3.57,3.57]:
		world.room_piece(room,Vector3(x,1.1,-3.90),Vector3(1.8,2.2,.52),WOOD)
		for shelf in range(3):
			var y := .34+float(shelf)*.64
			world.room_piece(room,Vector3(x,y,-3.58),Vector3(1.8,.12,.47),trim)
			for item in range(5):
				var h := .21+.076*float((shelf+item)%4)
				var prop: MeshInstance3D = world.room_piece(room,Vector3(x+(item-2)*.32,y+h*.56+.065,-3.54),
					Vector3(.15 if index in [Room.LIBRARY,Room.INN] else .24,h,.24),
					[TRIM,Art.COPPER,Color("#96605b"),STONE][(item+shelf)%4])
				if index==Room.LIBRARY: prop.rotation.z = sin(float(item)*.8)*.13
	world.room_piece(room,Vector3(-.39,.995,-2.03),Vector3(.64,.076,.49),TRIM.lightened(.15)).rotation.y = -.22
	world.room_piece(room,Vector3(.46,.995,-2.13),Vector3(.42,.075,.28),Art.IRON)
	for x in [-3.3,3.3]:
		world.room_piece(room,Vector3(x,.27,1.13),Vector3(1.6,.54,.63),WOOD)
		world.room_piece(room,Vector3(x,.54,1.13),Vector3(1.59,.12,.61),trim)
		if index==Room.INN:
			world.room_piece(room,Vector3(x,.78,.88),Vector3(1.6,.57,.15),trim)
			world.room_piece(room,Vector3(x,.12,2.36),Vector3(1.43,.24,.74),WOOD)
		else:
			for i in range(3):
				world.room_piece(room,Vector3(x+(i-1)*.38,.66,1.13),Vector3(.24,.22,.28),[TRIM,Art.COPPER,STONE][i])

func build_tower(world: Node3D, room: Node3D):
	var art := Art.new()
	art.world = world
	art.art = world.district_art
	art.clock_face(room,Vector3(0,2.03,-4.25),1.1)
	gear = Node3D.new()
	room.add_child(gear)
	gear.position = Vector3(0,1.06,-3.91)
	for i in range(8):
		var angle := float(i)*TAU/8.0
		var spoke: MeshInstance3D = world.room_piece(gear,Vector3(cos(angle)*.39,sin(angle)*.39,0),Vector3(.74,.065,.11),TRIM)
		spoke.rotation.z = angle
	var wheel := CylinderMesh.new()
	wheel.top_radius = .24
	wheel.bottom_radius = .24
	wheel.height = .21
	wheel.radial_segments = 12
	world.mesh_at(wheel,Vector3.ZERO,Art.IRON,gear).rotation.x = PI*.5
	for x in [-2.8,2.8]:
		world.room_piece(room,Vector3(x,1.17,-3.76),Vector3(.97,2.32,.72),WOOD)
		world.room_piece(room,Vector3(x,.68,-3.33),Vector3(.21,1.05,.16),TRIM)
	Hall.add_sign(room,Vector3(.04,1.19,-3.55),"BELL LOG",25)
	for i in range(4):
		world.room_piece(room,Vector3(-3.7,float(i)*.12,-.35-float(i)*.44),Vector3(1.55,.20,.45),WOOD)

func build_cellar(world: Node3D, room: Node3D):
	for x in [-3.15,3.15]:
		world.room_piece(room,Vector3(x,1.16,-3.05),Vector3(3.64,2.32,.46),STONE)
		world.room_piece(room,Vector3(x,.97,-6.25),Vector3(1.54,1.94,.58),WOOD)
		for i in range(3):
			world.room_piece(room,Vector3(x+(i-1)*.46,.39,-.75),Vector3(.43,.76,.63),WOOD)
	world.room_piece(room,Vector3(0,2.42,-3.05),Vector3(3.0,.41,.46),STONE.lightened(.13))
	gate = Node3D.new()
	room.add_child(gate)
	gate.position = INNER_GATE
	for x in range(-4,5):
		world.room_piece(gate,Vector3(float(x)*.28,1.18,0),Vector3(.09,2.38,.16),Art.IRON)
	for y in [.38,1.63]:
		world.room_piece(gate,Vector3(0,y,0),Vector3(2.49,.12,.24),Art.IRON)
	world.room_piece(room,LEDGER+Vector3(0,.61,0),Vector3(1.12,.24,.69),WOOD)
	world.room_piece(room,LEDGER+Vector3(0,.75,0),Vector3(.75,.085,.48),TRIM)
	Hall.add_sign(room,LEDGER+Vector3(0,1.14,0),"FERRY REGISTER",26)
	world.room_piece(room,EVIDENCE+Vector3(0,.43,-.55),Vector3(1.64,.83,.86),WOOD)
	world.room_piece(room,EVIDENCE+Vector3(0,.87,-.55),Vector3(1.55,.15,.78),Art.COPPER)
	Hall.add_sign(room,EVIDENCE+Vector3(0,1.32,-.53),"SURVEY SAFE",28)
	for z in [-5.02,-2.28,1.1]:
		for x in [-4.45,4.45]:
			var lamp: MeshInstance3D = world.room_piece(room,Vector3(x,1.90,z),Vector3(.18,.29,.23),Color("#f1ba64"))
			lamp.material_override.emission_enabled = true
			lamp.material_override.emission = Color("#e4a960")

func walk(index: int, local: Vector3, step: Vector3, opened: bool) -> Vector3:
	var next := Vector3(clampf(local.x+step.x,-4.7,4.7),0,local.z)
	if clear(index,next,opened): local = next
	var back := -7.12 if index==Room.CELLAR else -4.12
	next = Vector3(local.x,0,clampf(local.z+step.z,back,4.42))
	return next if clear(index,next,opened) else local

func clear(index: int, local: Vector3, opened: bool) -> bool:
	if index==Room.CELLAR:
		if absf(local.z-INNER_GATE.z)<.42 and (not opened or absf(local.x)>1.12): return false
		if local.distance_to(LEDGER)<.66 or local.distance_to(EVIDENCE+Vector3(0,0,-.55))<.75: return false
		return not (local.z<-5.7 and absf(local.x)>2.23)
	if index==Room.TOWER: return not (local.z<-3.61 or local.x<-2.83 and local.z> -2.2 and local.z<.12)
	if local.z < -3.43 and absf(local.x)>2.45: return false
	if absf(local.x)<1.9 and absf(local.z+2.05)<.71: return false
	if absf(absf(local.x)-3.3)<.94 and absf(local.z-1.13)<.56: return false
	return index!=Room.INN or absf(absf(local.x)-3.3)>.83 or absf(local.z-2.36)>.47
