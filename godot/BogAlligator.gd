extends Node3D

const Areas := preload("res://OuterAreas.gd")
const SWIM_LEVEL := -.09
const PATROL_SPEED := 1.05
const CHASE_SPEED := 2.26
const LUNGE_SPEED := 4.10
const SIGHT_RANGE := 9.5

var pool: Vector4
var phase := 0.0
var aim := 0.0
var windup := 0.0
var lunge := 0.0
var jaw: Node3D
var tail: Node3D
var tail_tip: Node3D

func setup(world: Node3D, habitat: Vector4, starting_phase: float):
	pool = habitat
	phase = starting_phase
	var olive := Color("#4a6749")
	var back := Color("#354e3b")
	var jaw_color := Color("#839465")
	world.ball(Vector3(0,.0,-.34),Vector3(1.13,.61,2.48),olive,self)
	world.ball(Vector3(0,.21,-.39),Vector3(.84,.27,1.84),back,self)
	world.ball(Vector3(0,.13,.83),Vector3(.84,.46,1.5),olive,self)
	world.ball(Vector3(0,.10,1.61),Vector3(.65,.30,.89),back,self)
	jaw = Node3D.new()
	add_child(jaw)
	jaw.position = Vector3(0,.02,.61)
	world.ball(Vector3(0,-.07,.75),Vector3(.59,.22,1.55),jaw_color,jaw)
	for side in [-1.0,1.0]:
		world.ball(Vector3(.28*side,.34,.96),Vector3(.29,.23,.28),olive,self)
		world.ball(Vector3(.325*side,.397,1.03),Vector3(.11,.084,.11),Color("#eccd73"),self)
		world.ball(Vector3(.329*side,.401,1.071),Vector3(.041,.076,.036),Color("#202a26"),self)
		for i in range(4):
			world.ball(Vector3(side*.25,.012,.72+i*.13),Vector3(.052,.082,.044),Color("#e5debd"),jaw)
		for z in [-.98,.14]:
			world.ball(Vector3(side*.58,-.10,z),Vector3(.50,.19,.44),olive,self)
	for i in range(5):
		world.ball(Vector3(.0,.32,-1.25+i*.28),Vector3(.27,.20,.29),Color("#667653"),self)
	tail = Node3D.new()
	add_child(tail)
	tail.position = Vector3(0,-.025,-1.39)
	world.ball(Vector3(0,-.04,-.43),Vector3(.68,.33,1.24),back,tail)
	tail_tip = Node3D.new()
	tail.add_child(tail_tip)
	tail_tip.position = Vector3(0,-.06,-.94)
	world.ball(Vector3(0,0,-.38),Vector3(.35,.20,.99),olive,tail_tip)
	reset()

func reset():
	position = patrol_point()
	rotation = Vector3.ZERO
	windup = 0.0
	lunge = 0.0
	jaw.rotation.x = 0.0

func patrol_point() -> Vector3:
	return Vector3(pool.x+cos(phase)*pool.z*.51,SWIM_LEVEL,pool.y+sin(phase)*pool.w*.51)

func step(delta: float, player: Vector3, can_chase: bool) -> bool:
	var gap := Vector2(player.x-position.x,player.z-position.z)
	var pursuing := can_chase and Areas.ellipse_contains(player,pool) and gap.length()<SIGHT_RANGE
	phase += delta*.12
	var target := patrol_point()
	var speed := PATROL_SPEED
	if pursuing:
		target = Vector3(player.x,SWIM_LEVEL,player.z)
		speed = CHASE_SPEED
		if lunge>0.0:
			lunge = maxf(lunge-delta,0.0)
			speed = LUNGE_SPEED
		elif gap.length()<2.85:
			windup += delta
			speed = .25
			if windup>=.52:
				lunge = .52
				windup = 0.0
		else:
			windup = 0.0
	else:
		lunge = 0.0
		windup = 0.0
	var direction := target-position
	direction.y = 0.0
	if direction.length_squared()>.005:
		aim = atan2(direction.x,direction.z)
		rotation.y = lerp_angle(rotation.y,aim,minf(1.0,delta*6.0))
	position = position.move_toward(target,delta*speed)
	position.y = SWIM_LEVEL+sin(phase*26.0)*.035
	tail.rotation.y = sin(phase*49.0)*(.31 if pursuing else .18)
	tail_tip.rotation.y = sin(phase*49.0-.78)*.38
	jaw.rotation.x = move_toward(jaw.rotation.x,.51 if lunge>0.0 else .33 if windup>0.0 else .04,delta*3.4)
	var grip := position+Vector3(sin(rotation.y),0,cos(rotation.y))*1.13
	return pursuing and lunge>0.0 and Vector2(player.x-grip.x,player.z-grip.z).length()<.93

func animate_grab(progress: float):
	jaw.rotation.x = .49*(1.0-smoothstep(.03,.28,progress))
	rotation.z = sin(progress*TAU*1.4)*.21
	position.y = SWIM_LEVEL-smoothstep(.19,.85,progress)*.72
	tail.rotation.y = sin(progress*TAU*2.4)*.39
	tail_tip.rotation.y = sin(progress*TAU*2.4-.8)*.50
