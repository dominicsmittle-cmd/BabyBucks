extends RefCounted

const LION_LOOP := [Vector3(-32,0,-108),Vector3(-33,0,-126),Vector3(-18,0,-139),
	Vector3(-12,0,-151),Vector3(-29,0,-156),Vector3(-41,0,-137),Vector3(-43,0,-120)]
const SNAKE_SITES := [Vector3(-18,0,-115),Vector3(34,0,-151)]
const TUMBLE_START := Vector3(2,0,-137)
const TUMBLE_END := Vector3(-12,0,-118)
var world: Node3D
var lion: Node3D

var hiker: Node3D
var event_day := -1
var tumble_state := 0
var tumble_time := 0.0

func setup(game: Node3D):
	world = game
	lion = world.spawn_wildlife("lion",LION_LOOP[0],51.0,1251,LION_LOOP)
	world.spawn_wildlife("lion",Vector3(46,0,-153),15.0,1252)
	for i in range(SNAKE_SITES.size()):
		world.spawn_wildlife("snake",SNAKE_SITES[i],7.8,611+i)
	world.spawn_wildlife("snake",Vector3(-47,0,-157),8.6,614)
	hiker = Node3D.new()
	world.add_child(hiker)
	world.build_cozy_person(hiker,Color("#cf7c61"))
	hiker.hide()

func ground(at: Vector3) -> Vector3:
	return Vector3(at.x,world.ground_height(at),at.z)

static func tumble_day(day: int) -> bool:
	var random := RandomNumberGenerator.new()
	random.seed = 8431+day*91169
	return random.randi_range(0,99)<8

func update(delta: float):
	if world.day!=event_day:
		event_day = world.day
		tumble_state = 0 if tumble_day(event_day) else 3
		tumble_time = 0.0
		hiker.hide()
	var player: Vector3 = world.alien.position
	if tumble_state<3: tumble(delta,player)

func warn(text: String):
	world.wildlife_notice(text)

func tumble(delta: float, player: Vector3):
	if tumble_state==0:
		if player.distance_to(ground(TUMBLE_START))>10.0: return
		hiker.position = ground(TUMBLE_START)
		hiker.show()
		tumble_state = 1
		warn("A hiker slips on the switchback!")
	tumble_time += delta
	if tumble_state==1:
		var progress := clampf(tumble_time/2.55,0.0,1.0)
		var roll := ease(progress,1.46)
		hiker.position = ground(TUMBLE_START.lerp(TUMBLE_END,roll))
		hiker.position.y += .62*absf(sin(roll*PI*5.0))
		var heading := TUMBLE_END-TUMBLE_START
		hiker.rotation = Vector3(roll*TAU*3.0,atan2(heading.x,heading.z),.25*sin(roll*TAU*2.0))
		if progress>=1.0:
			tumble_time = 0.0
			tumble_state = 2
			hiker.rotation = Vector3(0,atan2(heading.x,heading.z),0)
	elif tumble_state==2:
		if tumble_time<.65: return
		if tumble_time<1.0: warn("The hiker dusts off and gives you a thumbs-up.")
		hiker.position = ground(hiker.position.move_toward(TUMBLE_END+Vector3(-7,0,9),delta*2.2))
		if tumble_time>5.6:
			hiker.hide()
			tumble_state = 3
