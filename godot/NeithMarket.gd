extends RefCounted

const HATCH := Vector3(-230.0,0,-67.5)
const ROOM := Vector3(280,0,325)
const ARRIVAL := Vector3(0,0,3.30)
const STALLS := [Vector3(-4.55,0,-1.10),Vector3(0,0,-1.10),Vector3(4.55,0,-1.10)]
const NAMES := ["Ossa • Currency trader","Sera • Relay outfitter","Iven • Lost & Found"]
const ACTIONS := ["Trade Pyrite Shards","Browse alien gear","Open Lost & Found"]
const WALL := Color("#33424d")
const METAL := Color("#557078")
const GOLD := Color("#eac274")
const MINT := Color("#8ae1d0")
const VIOLET := Color("#c1a6ea")
const COUNTERS := [Rect2(-6.1,-2.54,3.1,1.19),Rect2(-1.55,-2.54,3.1,1.19),Rect2(3.0,-2.54,3.1,1.19)]

var world: Node3D
var hatch: Node3D
var lighting := Environment.new()

func setup(game: Node3D):
	world = game
	hatch = Node3D.new()
	world.add_child(hatch)
	hatch.position = HATCH
	hatch.name = "NeithServiceHatch"
	world.room_piece(hatch,Vector3(0,.045,0),Vector3(1.45,.09,1.07),Color("#585b51"))
	for x in [-.47,-.22,0.0,.22,.47]:
		world.room_piece(hatch,Vector3(x,.096,0),Vector3(.04,.025,.82),Color("#838971"))
	glow(hatch,Vector3(0,.109,.49),Vector3(.27,.026,.043),GOLD)

func build(game: Node3D, room: Node3D):
	world = game
	room.position = ROOM
	lighting.background_mode = Environment.BG_COLOR
	lighting.background_color = Color("#26333c")
	lighting.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	lighting.ambient_light_color = Color("#b9dbdf")
	lighting.ambient_light_energy = .52
	world.room_piece(room,Vector3(0,-.12,0),Vector3(15,.24,10.2),Color("#3d5459"))
	world.room_piece(room,Vector3(0,1.65,-5.0),Vector3(15,3.3,.25),WALL)
	world.room_piece(room,Vector3(-7.46,1.06,0),Vector3(.2,2.12,10),WALL)
	for x in range(-6,7,2):
		world.room_piece(room,Vector3(x,.008,.33),Vector3(.035,.019,9.2),METAL)
	for z in [-.65,1.56,4.26]:
		world.room_piece(room,Vector3(0,.018,z),Vector3(14.4,.022,.11),Color("#78918a"))
	glow(room,Vector3(0,.037,3.16),Vector3(2.1,.025,.09),MINT)
	glow(room,Vector3(0,.037,4.44),Vector3(2.1,.025,.09),MINT)
	world.room_piece(room,Vector3(0,.035,3.80),Vector3(2.0,.046,1.2),WALL)
	label(room,Vector3(0,2.95,-4.79),"NEITH UNDERMARKET",MINT,48,.016)
	label(room,Vector3(0,.7,4.45),"SERVICE LIFT",MINT,28,.011)
	for i in range(STALLS.size()):
		build_stall(room,i)
	for x in [-5.1,0.0,5.1]:
		var lamp := OmniLight3D.new()
		room.add_child(lamp)
		lamp.position = Vector3(x,3.0,.2)
		lamp.light_color = Color("#c1decb")
		lamp.light_energy = .56
		lamp.omni_range = 7.0

func build_stall(room: Node3D, i: int):
	var x: float = STALLS[i].x
	var tint: Color = [GOLD,VIOLET,MINT][i]
	world.room_piece(room,Vector3(x,.42,-1.95),Vector3(3.10,.82,1.19),WALL)
	world.room_piece(room,Vector3(x,.87,-1.95),Vector3(3.24,.15,1.22),METAL)
	for side in [-1.0,1.0]:
		world.room_piece(room,Vector3(x+side*1.48,1.65,-4.16),Vector3(.14,3.0,.15),METAL)
		glow(room,Vector3(x+side*1.48,1.61,-4.06),Vector3(.065,1.88,.035),tint)
	world.room_piece(room,Vector3(x,2.54,-4.16),Vector3(2.93,.44,.18),WALL)
	label(room,Vector3(x,2.58,-4.03),NAMES[i],tint,34,.010)
	var actor := Node3D.new()
	room.add_child(actor)
	actor.position = Vector3(x,0,-3.12)
	world.build_cozy_person(actor,[Color("#74633b"),Color("#555081"),Color("#4e7970")][i])
	# Visible signal fins are part of the off-duty Neith look.
	for side in [-1.0,1.0]:
		var fin: MeshInstance3D = world.room_piece(actor,Vector3(side*.24,1.89,-.04),Vector3(.08,.29,.16),tint)
		fin.rotation.z = -.34*side
		glow(actor,Vector3(side*.28,2.03,-.04),Vector3(.075,.075,.075),tint)
	for j in range(4):
		var display: MeshInstance3D = glow(room,Vector3(x-.94+j*.54,.99,-1.83),Vector3(.14,.15+.06*(j%2),.13),tint)
		display.rotation.y = .4*j

func label(parent: Node3D, at: Vector3, words: String, tint: Color, size: int, pixels: float):
	var tag := Label3D.new()
	parent.add_child(tag)
	tag.position = at
	tag.text = words
	tag.font_size = size
	tag.pixel_size = pixels
	tag.modulate = tint
	tag.outline_size = 9
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED

func glow(parent: Node3D, at: Vector3, size: Vector3, tint: Color) -> MeshInstance3D:
	var mesh: MeshInstance3D = world.room_piece(parent,at,size,tint)
	mesh.material_override.emission_enabled = true
	mesh.material_override.emission = tint
	mesh.material_override.emission_energy_multiplier = .55
	return mesh

func walk(local: Vector3, step: Vector3) -> Vector3:
	var next := Vector3(clampf(local.x+step.x,-7.05,7.05),0,local.z)
	if floor_clear(next): local = next
	next = Vector3(local.x,0,clampf(local.z+step.z,-4.65,4.73))
	return next if floor_clear(next) else local

func floor_clear(local: Vector3) -> bool:
	for counter: Rect2 in COUNTERS:
		if counter.grow(.27).has_point(Vector2(local.x,local.z)): return false
	return true

func nearest_stall(local: Vector3) -> int:
	for i in range(STALLS.size()):
		if local.distance_to(STALLS[i])<1.23: return i
	return -1
