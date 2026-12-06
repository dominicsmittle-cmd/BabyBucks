extends Node3D

const Areas := preload("res://OuterAreas.gd")
const Rig := preload("res://WildlifeRig.gd")
const SWIM_LEVEL := -.09
const LAND_LEVEL := .29
const LUNGE_TIME := .63

enum State { PATROL, BASK, WATCH, APPROACH, WINDUP, LUNGE, RECOVER }

var world: Node3D
var route: Array
var waypoint := 0
var state := State.PATROL
var elapsed := 0.0
var phase := 0.0
var heading := Vector3.FORWARD
var home: Vector3
var swim_speed: float
var bank_speed: float
var bask_time: float
var curiosity: float
var owns_bank := false
var marked_player := false
var body: Node3D
var jaw: Node3D
var tail: Node3D
var tail_tip: Node3D
var legs: Array[Node3D] = []
var grab_start := Vector3.ZERO
var grab_on_land := false

func setup(game: Node3D, waypoints: Array, temperament: Vector4, palette: float):
	world = game
	name = "Alligator"
	route = waypoints
	home = route[0]
	swim_speed = temperament.x
	bank_speed = temperament.y
	bask_time = temperament.z
	curiosity = temperament.w
	var olive := Color("#4a6749").lerp(Color("#757043"),palette)
	var back := olive.darkened(.24)
	var jaw_color := Color("#839465").lerp(olive,.35)
	body = pivot(self,Vector3.ZERO)
	Rig.part(body,Vector3(0,0,-.34),Vector3(1.13,.61,2.48),olive)
	Rig.part(body,Vector3(0,.21,-.39),Vector3(.84,.27,1.84),back)
	Rig.part(body,Vector3(0,.13,.83),Vector3(.84,.46,1.5),olive)
	Rig.part(body,Vector3(0,.10,1.61),Vector3(.65,.30,.89),back)
	jaw = pivot(body,Vector3(0,.02,.61))
	Rig.part(jaw,Vector3(0,-.07,.75),Vector3(.59,.22,1.55),jaw_color)
	for side in [-1.0,1.0]:
		Rig.part(body,Vector3(.28*side,.34,.96),Vector3(.29,.23,.28),olive)
		Rig.part(body,Vector3(.325*side,.397,1.03),Vector3(.11,.084,.11),Color("#eccd73"))
		Rig.part(body,Vector3(.329*side,.401,1.071),Vector3(.041,.076,.036),Color("#202a26"))
		for i in range(4):
			Rig.part(jaw,Vector3(side*.25,.012,.72+i*.13),Vector3(.052,.082,.044),Color("#e5debd"))
		for z in [-.98,.14]:
			var leg := pivot(body,Vector3(side*.39,-.04,z))
			legs.append(leg)
			Rig.part(leg,Vector3(side*.18,-.12,0),Vector3(.45,.20,.30),olive)
			Rig.part(leg,Vector3(side*.29,-.19,.11),Vector3(.24,.13,.32),back)
	for i in range(5):
		Rig.part(body,Vector3(0,.32,-1.25+i*.28),Vector3(.27,.20,.29),Color("#667653"))
	tail = pivot(body,Vector3(0,-.025,-1.39))
	Rig.part(tail,Vector3(0,-.04,-.43),Vector3(.68,.33,1.24),back)
	tail_tip = pivot(tail,Vector3(0,-.06,-.94))
	Rig.part(tail_tip,Vector3(0,0,-.38),Vector3(.35,.20,.99),olive)
	reset()

func pivot(parent: Node3D, at: Vector3) -> Node3D:
	var node := Node3D.new()
	parent.add_child(node)
	node.position = at
	return node

func reset():
	waypoint = 1
	position = home
	position.y = level(home)
	var first: Vector3 = route[1]-home
	rotation = Vector3(0,atan2(first.x,first.z),0)
	body.rotation = Vector3.ZERO
	jaw.rotation.x = 0.0
	marked_player = false
	enter(State.PATROL)

func level(at: Vector3) -> float:
	return SWIM_LEVEL if Areas.in_bog_water(at) else world.ground_height(at)+LAND_LEVEL

func gap(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x-b.x,a.z-b.z).length()

func enter(next: State):
	state = next
	elapsed = 0.0

func face(direction: Vector3, delta: float):
	if direction.length_squared()>.000001:
		rotation.y = lerp_angle(rotation.y,atan2(direction.x,direction.z),minf(1.0,delta*6.5))

func move(direction: Vector3, distance: float, delta: float, turn: bool = true) -> float:
	var course := Vector3(direction.x,0,direction.z).normalized()
	var angles := [0.0,.62,-.62,1.16,-1.16] if turn else [0.0]
	for angle in angles:
		var step := course.rotated(Vector3.UP,angle)
		var next := position+step*distance
		if Areas.on_bog_boardwalk(next) or world.world_blocked(next,position): continue
		if gap(next,home)>28.0: continue
		if turn: face(step,delta)
		position = next
		return distance
	return 0.0

func step(delta: float, player: Vector3, can_chase: bool) -> bool:
	elapsed += delta
	var swimming := Areas.in_bog_water(position)
	var wading := Areas.in_bog_water(player)
	var distance := gap(position,player)
	var detects := can_chase and distance<(curiosity if wading else 3.9) and gap(player,home)<25.0
	detects = detects and absf(player.y-world.ground_height(player))<1.0 and world.wildlife_clear_between(position,player)
	var moved := 0.0
	var open_jaw := .03
	marked_player = false
	if not can_chase and state in [State.WATCH,State.APPROACH,State.WINDUP,State.LUNGE]:
		enter(State.RECOVER)
	match state:
		State.PATROL:
			if detects:
				enter(State.WATCH)
			else:
				var target: Vector3 = route[waypoint]
				var speed := swim_speed if swimming else bank_speed
				var remaining := gap(position,target)
				moved = move(target-position,minf(remaining,speed*delta),delta)
				if remaining<.20:
					waypoint = (waypoint+1)%route.size()
					if not Areas.in_bog_water(target): enter(State.BASK)
				elif elapsed>36.0:
					waypoint = (waypoint+1)%route.size()
					enter(State.PATROL)
		State.BASK:
			open_jaw = .21+.13*sin(elapsed*.87)
			if detects:
				enter(State.WATCH)
			elif elapsed>=bask_time:
				enter(State.PATROL)
		State.WATCH:
			marked_player = detects
			open_jaw = .28
			face(player-position,delta)
			if not detects: enter(State.PATROL)
			elif elapsed>.52+(11.0-curiosity)*.125: enter(State.APPROACH)
		State.APPROACH:
			marked_player = detects
			if not detects or elapsed>5.0: enter(State.RECOVER)
			elif distance<3.05: enter(State.WINDUP)
			else:
				moved = move(player-position,(2.35 if swimming else bank_speed*1.27)*delta,delta)
		State.WINDUP:
			marked_player = detects
			open_jaw = .55
			if elapsed<.42: face(player-position,delta)
			if elapsed>=.62:
				heading = Vector3(sin(rotation.y),0,cos(rotation.y))
				enter(State.LUNGE)
		State.LUNGE:
			marked_player = detects
			open_jaw = .51
			moved = move(heading,(3.6 if swimming else 1.48)*delta,delta,false)
			var grip := position+heading*1.48
			if can_chase and elapsed<LUNGE_TIME and gap(grip,player)<.92 and world.wildlife_clear_between(position,player):
				grab_on_land = not wading
				grab_start = position
				enter(State.RECOVER)
				return true
			if elapsed>=LUNGE_TIME: enter(State.RECOVER)
		State.RECOVER:
			if elapsed>2.0: enter(State.PATROL)
	var pace := moved/maxf(.001,delta)
	var stride := smoothstep(.04,.40,pace)
	phase = fposmod(phase+delta*(2.2+pace*3.1),TAU)
	position.y = move_toward(position.y,level(position),delta*.90)
	body.position.y = sin(phase)*(.028 if swimming else lerpf(.008,.029,stride))
	tail.rotation.y = sin(phase)*(.28 if swimming else .17)*lerpf(.21,1.0,stride)
	tail_tip.rotation.y = sin(phase-.78)*(.40 if swimming else .23)*lerpf(.21,1.0,stride)
	for i in range(legs.size()):
		var sway := sin(phase+PI*float(i==1 or i==2))*stride
		legs[i].rotation.y = sway*(.30 if swimming else .48)
		legs[i].rotation.x = maxf(0.0,sway)*.16
	jaw.rotation.x = move_toward(jaw.rotation.x,open_jaw,delta*3.0)
	return false

func animate_grab(progress: float):
	jaw.rotation.x = .49*(1.0-smoothstep(.01,.23,progress))
	var roll := smoothstep(.12,.79,progress)*TAU
	body.rotation.z = roll if grab_on_land else roll+sin(progress*PI)*.25
	body.position.y = sin(roll*.5)*.37 if grab_on_land else 0.0
	if not grab_on_land:
		position = grab_start-heading*smoothstep(.14,.83,progress)*.82
		position.y = SWIM_LEVEL-smoothstep(.49,.98,progress)*.72
	tail.rotation.y = sin(progress*TAU*2.4)*.39
	tail_tip.rotation.y = sin(progress*TAU*2.4-.8)*.50
