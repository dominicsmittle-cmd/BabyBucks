extends RefCounted

const Areas := preload("res://OuterAreas.gd")
var world: Node3D
var keeper: Node3D
var ducks: Array[Node3D] = []

func setup(game: Node3D):
	world = game
	keeper = Node3D.new()
	world.add_child(keeper)
	keeper.position = Areas.PARK_DESK+Vector3(0,0,-1.37)
	world.build_cozy_person(keeper,Color("#438379"))
	var nameboard := Label3D.new()
	keeper.add_child(nameboard)
	nameboard.text = "Park Keeper June"
	nameboard.font_size = 32
	nameboard.pixel_size = .01
	nameboard.position.y = 2.1
	nameboard.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	for i in range(4):
		var duck := Node3D.new()
		world.add_child(duck)
		world.ball(Vector3(0,.15,0),Vector3(.60,.27,.74),Color("#dbd2b3"),duck)
		world.ball(Vector3(0,.38,.27),Vector3(.29,.3,.29),Color("#567c68"),duck)
		world.ball(Vector3(0,.35,.45),Vector3(.22,.11,.25),Color("#ddb26d"),duck)
		ducks.append(duck)
	move_ducks()
func move_ducks():
	for i in range(ducks.size()):
		var angle: float = world.clock*.115+i*.38
		ducks[i].position = Vector3(Areas.LAKE.x+cos(angle)*15.2,.095,Areas.LAKE.y+sin(angle)*10.9)
		ducks[i].rotation.y = atan2(-sin(angle)*15.2,cos(angle)*10.9)

func updates():
	var p: Vector3 = world.alien.position
	if Areas.PARK_AREA.grow(12.0).has_point(Vector2(p.x,p.z)): move_ducks()
