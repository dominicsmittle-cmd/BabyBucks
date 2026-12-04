extends RefCounted

const LION_LOOP := [Vector3(-32,0,-108),Vector3(-33,0,-126),Vector3(-18,0,-139),
	Vector3(-12,0,-151),Vector3(-29,0,-156),Vector3(-41,0,-137),Vector3(-43,0,-120)]
const SNAKE_SITES := [Vector3(-18,0,-115),Vector3(34,0,-151)]
const TUMBLE_START := Vector3(2,0,-137)
const TUMBLE_END := Vector3(-12,0,-118)
const GOLD := Color("#ad7c50")
const CREAM := Color("#d9b48b")
const SNAKE_GREEN := Color("#6b7746")

var world: Node3D
var lion: Node3D
var lion_legs: Array[Node3D] = []
var tail: Node3D
var lion_target := 1
var lion_phase := 0.0
var snakes: Array[Node3D] = []
var snake_parts: Array = []
var snake_phase := 0.0
var hiker: Node3D
var event_day := -1
var tumble_state := 0
var tumble_time := 0.0
var warned_lion := false
var warned_snakes := [false,false]

func setup(game: Node3D):
	world = game
	lion = Node3D.new()
	world.add_child(lion)
	lion.position = ground(LION_LOOP[0])
	lion.set_meta("no_character_shadow",true)
	world.ball(Vector3(0,.70,-.08),Vector3(.66,.59,1.62),GOLD,lion)
	world.ball(Vector3(0,.82,.57),Vector3(.56,.60,.66),GOLD.lightened(.08),lion)
	world.ball(Vector3(0,1.10,.91),Vector3(.44,.45,.46),GOLD,lion)
	world.ball(Vector3(0,1.01,1.13),Vector3(.29,.21,.24),CREAM,lion)
	world.ball(Vector3(0,1.07,1.24),Vector3(.13,.087,.069),Color("#483333"),lion)
	for side in [-1.0,1.0]:
		world.ball(Vector3(side*.138,1.28,.86),Vector3(.13,.16,.115),GOLD.darkened(.11),lion)
		world.ball(Vector3(side*.143,1.14,1.061),Vector3(.062,.062,.050),Color("#2c2623"),lion)
		for z in [-.56,.47]:
			var leg := Node3D.new()
			lion.add_child(leg)
			leg.position = Vector3(side*.235,.63,z)
			lion_legs.append(leg)
			world.ball(Vector3(0,-.23,0),Vector3(.208,.55,.21),GOLD.darkened(.11),leg)
			world.ball(Vector3(0,-.51,.055),Vector3(.23,.18,.30),CREAM.darkened(.09),leg)
	tail = Node3D.new()
	lion.add_child(tail)
	tail.position = Vector3(0,.82,-.78)
	for i in range(7):
		world.ball(Vector3(float(i*i)*.011,-sin(float(i)*.47)*.14,-float(i)*.127),Vector3(.16-float(i)*.01,.155-float(i)*.01,.255),GOLD.darkened(.035*float(i)),tail)

	for site: Vector3 in SNAKE_SITES:
		var snake := Node3D.new()
		world.add_child(snake)
		snake.position = ground(site)
		snake.set_meta("no_character_shadow",true)
		var pieces: Array[MeshInstance3D] = []
		for i in range(9):
			var width := .16-float(i)*.008
			pieces.append(world.ball(Vector3.ZERO,Vector3(width,.109,.245),SNAKE_GREEN.darkened(.13*float(i%2)),snake))
		world.ball(Vector3(0,.093,.16),Vector3(.136,.11,.21),SNAKE_GREEN.lightened(.11),snake)
		snake_parts.append(pieces)
		snakes.append(snake)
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
		warned_lion = false
		warned_snakes = [false,false]
		hiker.hide()
	var player: Vector3 = world.alien.position
	if player.distance_squared_to(lion.position)<90.0*90.0: walk_lion(delta,player)
	snake_phase += delta
	for i in range(snakes.size()):
		if player.distance_squared_to(SNAKE_SITES[i])<44.0*44.0:
			step_snake(i,player)
	if tumble_state<3: tumble(delta,player)

func warn(text: String):
	if world.recycle_notice_time>0.2: return
	world.recycle_notice = text
	world.recycle_notice_time = 3.6

func walk_lion(delta: float, player: Vector3):
	var target := ground(LION_LOOP[lion_target])
	var close := lion.position.distance_squared_to(player)<26.0
	if close and not warned_lion:
		warn("A mountain lion watches from the rocks. Give it room.")
	warned_lion = close
	if lion.position.distance_to(target)<.32:
		lion_target = (lion_target+1)%LION_LOOP.size()
		target = ground(LION_LOOP[lion_target])
	var pace := 3.2 if close else 1.55
	var step := lion.position.move_toward(target,delta*pace)
	var movement := step-lion.position
	lion.position = ground(step)
	if movement.length_squared()>.000001:
		lion.rotation.y = lerp_angle(lion.rotation.y,atan2(movement.x,movement.z),minf(delta*5.0,1.0))
	lion_phase += delta*pace*5.3
	for i in range(lion_legs.size()):
		lion_legs[i].rotation.x = sin(lion_phase+PI*float(i==1 or i==2))*.43
	tail.rotation.y = sin(lion_phase*.49)*.36

func step_snake(index: int, player: Vector3):
	var snake := snakes[index]
	var at: Vector3 = SNAKE_SITES[index]
	var motion := snake_phase*.54+float(index)*2.2
	snake.position = ground(at+Vector3(sin(motion)*2.1,0,cos(motion*.73)*.73))
	snake.rotation.y = PI*.5 if cos(motion)>0.0 else -PI*.5
	for i in range(snake_parts[index].size()):
		var part: MeshInstance3D = snake_parts[index][i]
		part.position = Vector3(sin(snake_phase*7.5-float(i)*.72)*.14,.062,-float(i)*.126)
	var close := snake.position.distance_squared_to(player)<8.0
	if close and not warned_snakes[index]:
		warn("A snake rustles across the trail.")
	warned_snakes[index] = close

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
