extends RefCounted

const WorldExpansion := preload("res://WorldExpansion.gd")

enum State { HIDING, WATCHING, FLEEING, CHASING, CINEMATIC }
enum Shot { PASSAGE, LEDGE, ATTACK }
const ENCOUNTER_BOUNDS := Rect2(-153+WorldExpansion.RUINS_SHIFT.x,-185+WorldExpansion.RUINS_SHIFT.z,35,36)
const PERCHES := [
	(Vector3(-148,0,-172.4)+WorldExpansion.RUINS_SHIFT),(Vector3(-138,0,-181)+WorldExpansion.RUINS_SHIFT),(Vector3(-148,0,-157)+WorldExpansion.RUINS_SHIFT),
	(Vector3(-142,0,-166)+WorldExpansion.RUINS_SHIFT),(Vector3(-131,0,-166)+WorldExpansion.RUINS_SHIFT),(Vector3(-129,0,-177)+WorldExpansion.RUINS_SHIFT),
]
const SNAKE_PATH := [(Vector3(-139,0,-154)+WorldExpansion.RUINS_SHIFT),(Vector3(-138,0,-151)+WorldExpansion.RUINS_SHIFT),(Vector3(-141,0,-148)+WorldExpansion.RUINS_SHIFT),(Vector3(-142,0,-151)+WorldExpansion.RUINS_SHIFT)]
const BIRD_PERCH := (Vector3(-121,1.75,-177.8)+WorldExpansion.RUINS_SHIFT)
const PICKUP := ((Vector3(-116,0,-132)+WorldExpansion.RUINS_SHIFT)+WorldExpansion.RUINS_SHIFT)
const STALKER := Color("#353f36")
const EYES := Color("#e4c678")

var world: Node3D
var rng := RandomNumberGenerator.new()
var state := State.HIDING
var actor: Node3D
var head: Node3D
var limbs: Array[Node3D] = []
var snake: Node3D
var coils: Array[Node3D] = []
var birds: Array[Node3D] = []
var wings: Array[Node3D] = []
var audio: AudioStreamPlayer3D
var cue: AudioStreamWAV
var state_time := 0.0
var outside_time := 4.0
var scene_count := 0
var linger := 9.0
var flight := -1.0
var snake_phase := 0.0
var gait := 0.0
var scene_kind := Shot.PASSAGE
var scene_origin := Vector3.ZERO
var scene_target := Vector3.ZERO
var scene_player_tilt := 0.0
var cue_fired := false

func setup(game: Node3D):
	world = game
	rng.randomize()

static func aggressive(roll: float) -> bool:
	return roll<.05

func build():
	actor = Node3D.new()
	actor.name = "RuinsStalker"
	actor.set_meta("no_character_shadow",true)
	world.add_child(actor)
	world.ball(Vector3(0,1.28,-.16),Vector3(.82,1.27,.58),STALKER,actor).rotation.x = .33
	world.ball(Vector3(0,.72,-.32),Vector3(.54,.68,.44),STALKER.darkened(.18),actor)
	head = Node3D.new()
	actor.add_child(head)
	head.position = Vector3(0,1.77,.12)
	world.ball(Vector3(0,.08,.12),Vector3(.59,.59,.59),STALKER.lightened(.09),head)
	world.ball(Vector3(0,-.12,.37),Vector3(.44,.31,.31),STALKER.darkened(.4),head)
	for side in [-1.0,1.0]:
		var eye: MeshInstance3D = world.ball(Vector3(side*.146,.095,.37),Vector3(.084,.056,.045),EYES,head)
		eye.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		var horn: MeshInstance3D = world.ball(Vector3(side*.2,.40,-.03),Vector3(.13,.54,.13),STALKER.lightened(.18),head)
		horn.rotation.z = -side*.40
		for arm in [true,false]:
			var joint := Node3D.new()
			actor.add_child(joint)
			joint.position = Vector3(side*(.37 if arm else .21),1.50 if arm else .78,-.25)
			var length := 1.18 if arm else .72
			world.ball(Vector3(0,-length*.38,.06),Vector3(.22,length,.24),STALKER,joint)
			world.ball(Vector3(0,-length*.83,.16),Vector3(.30,.18,.38),STALKER.darkened(.2),joint)
			limbs.append(joint)
	actor.hide()
	snake = Node3D.new()
	snake.name = "RubbleSnake"
	snake.set_meta("no_character_shadow",true)
	world.add_child(snake)
	for i in range(9):
		var taper := 1.0-float(i)*.065
		var segment: Node3D = world.ball(Vector3.ZERO,Vector3(.24,.18,.32)*taper,
			Color("#8f8452") if i%2==0 else Color("#564f36"),snake)
		coils.append(segment)
	snake.hide()
	for i in range(3):
		var bird := Node3D.new()
		bird.set_meta("no_character_shadow",true)
		world.add_child(bird)
		world.ball(Vector3.ZERO,Vector3(.25,.23,.49),Color("#5d5853"),bird)
		world.ball(Vector3(0,.08,.21),Vector3(.18,.18,.21),Color("#747067"),bird)
		for side in [-1.0,1.0]:
			var wing := Node3D.new()
			bird.add_child(wing)
			wing.position.x = side*.10
			var feather: MeshInstance3D = world.ball(Vector3(side*.20,0,0),Vector3(.45,.052,.30),Color("#83796a"),wing)
			feather.rotation.y = side*.38
			wings.append(wing)
		birds.append(bird)
		bird.hide()
	audio = AudioStreamPlayer3D.new()
	audio.bus = &"Sound Effects"
	audio.unit_size = 8.0
	audio.max_distance = 24.0
	audio.volume_db = -11
	world.add_child(audio)
	cue = make_cue()

func make_cue() -> AudioStreamWAV:
	var sound := AudioStreamWAV.new()
	sound.format = AudioStreamWAV.FORMAT_16_BITS
	sound.mix_rate = 16000
	var data := PackedByteArray()
	data.resize(16000)
	for i in range(8000):
		var t := float(i)/16000.0
		var envelope := smoothstep(0.0,.026,t)*(1.0-smoothstep(.12,.50,t))
		var wave := sin(TAU*(99.0*t-63.0*t*t))*.44+sin(TAU*(283.0*t-104.0*t*t))*.21
		data.encode_s16(i*2,roundi(wave*envelope*26000.0))
	sound.data = data
	return sound

func tick(delta: float, nearby: bool, ready: bool):
	if not nearby:
		outside_time += delta
		hide_models()
		return
	if not is_instance_valid(actor): build()
	var at: Vector3 = world.alien.position
	var in_zone := ENCOUNTER_BOUNDS.has_point(Vector2(at.x,at.z))
	update_animals(delta,at)
	if not in_zone:
		outside_time += delta
		actor.hide()
		if outside_time>=4.0: state = State.HIDING
		return
	if not ready or delta<=0.0: return
	if outside_time>=4.0:
		state = State.HIDING
		state_time = 0.0
		linger = 5.0+rng.randf()*4.0
		scene_count = 0
	outside_time = 0.0
	state_time += delta
	match state:
		State.HIDING:
			if state_time>=linger: reveal(at)
		State.WATCHING:
			face(at,delta)
			head.rotation.x = sin(state_time*3.7)*.12
			var gap: float = actor.position.distance_to(at)
			if gap<4.1:
				change_state(State.FLEEING)
			elif gap<10.0 and state_time>2.4 and scene_count<2:
				start_shot(Shot.PASSAGE if scene_count==0 else Shot.LEDGE)
			elif state_time>10.0:
				change_state(State.FLEEING)
			elif gap>7.5:
				walk_toward(at,delta,1.65)
		State.FLEEING:
			var flee := actor.position-at
			if flee.length_squared()<.1: flee = Vector3.BACK
			walk_toward(actor.position+flee.normalized()*5.0,delta,6.8)
			if state_time>=1.1:
				disappear(7.0)
		State.CHASING:
			var old := actor.position
			walk_toward(at,delta,6.35)
			if actor.position.distance_squared_to(at)<1.55*1.55 and world.police_has_sight(actor.position,at):
				start_shot(Shot.ATTACK)
			elif state_time>7.0 or (state_time>1.4 and old.distance_squared_to(actor.position)<.000003):
				disappear(12.0)

func reveal(at: Vector3):
	var candidates := PERCHES.duplicate()
	candidates.sort_custom(func(a: Vector3,b: Vector3): return absf(a.distance_to(at)-8.0)<absf(b.distance_to(at)-8.0))
	for spot: Vector3 in candidates:
		if spot.distance_squared_to(at)<4.5*4.5 or world.world_blocked(spot,Vector3.INF): continue
		actor.position = spot
		actor.rotation.y = atan2(at.x-spot.x,at.z-spot.z)
		actor.show()
		var hostile := aggressive(rng.randf())
		change_state(State.CHASING if hostile else State.WATCHING)
		if hostile: play_cue(spot,.70)
		return
	disappear(4.0)

func change_state(next: State):
	state = next
	state_time = 0.0

func disappear(wait: float):
	actor.hide()
	linger = wait
	change_state(State.HIDING)

func face(at: Vector3, delta: float):
	var dir := at-actor.position
	if Vector2(dir.x,dir.z).length_squared()>.001:
		actor.rotation.y = lerp_angle(actor.rotation.y,atan2(dir.x,dir.z),minf(1.0,delta*10.0))

func walk_toward(at: Vector3, delta: float, speed: float):
	face(at,delta)
	var previous := actor.position
	actor.position = world.solid_walk(previous,(at-previous).limit_length(delta*speed))
	actor.position.y = world.ground_height(actor.position)
	gait += previous.distance_to(actor.position)*3.9
	pose(gait,.78)

func pose(phase: float, effort: float):
	for i in range(limbs.size()):
		var offset := PI if i in [0,3] else 0.0
		limbs[i].rotation.x = sin(phase+offset)*effort
	head.rotation.x = sin(phase)*.09

func play_cue(at: Vector3, pitch: float):
	audio.position = at
	audio.stream = cue
	audio.pitch_scale = pitch
	audio.play()

func start_shot(kind: Shot):
	if world.world_cutscenes.active(): return
	if kind==Shot.ATTACK and world.collision_cooldown>0.0:
		disappear(8.0)
		return
	scene_kind = kind
	if kind!=Shot.ATTACK: scene_count += 1
	change_state(State.CINEMATIC)
	scene_origin = actor.position
	scene_player_tilt = world.alien.rotation.z
	var player: Vector3 = world.alien.position
	var heading := (player-scene_origin).normalized()
	scene_target = player-heading*.63 if kind==Shot.ATTACK else scene_origin+Vector3(heading.z,0,-heading.x)*3.4
	cue_fired = false
	var focal := player.lerp(scene_origin,.38) if kind==Shot.ATTACK else scene_origin+Vector3.UP*.7
	var title := "Something lunges from the stones" if kind==Shot.ATTACK else ""
	var end := "The creature vanishes into the ruins." if kind==Shot.ATTACK else ""
	world.world_cutscenes.town_event(focal,title,end,world.day_time,animate_shot,close_shot,finish_shot)

func animate_shot(elapsed: float):
	if not cue_fired and elapsed>=.52:
		cue_fired = true
		play_cue(actor.position, .63 if scene_kind==Shot.ATTACK else (1.16 if scene_kind==Shot.LEDGE else .88))
	var move := smoothstep(.47,.90 if scene_kind==Shot.ATTACK else 1.04,elapsed)
	if scene_kind==Shot.ATTACK:
		actor.position = scene_origin.lerp(scene_target,move)+Vector3.UP*sin(move*PI)*.63
		face(scene_target,.2)
		pose(move*TAU,1.25)
		world.alien.rotation.z = lerpf(scene_player_tilt,PI*.49,smoothstep(.77,1.54,elapsed))
		if elapsed>1.73:
			actor.position = scene_target.lerp(scene_origin,smoothstep(1.73,2.26,elapsed))
			pose(elapsed*18.0,.95)
		if elapsed>=2.35: actor.hide()
	elif scene_kind==Shot.LEDGE:
		actor.position = scene_origin.lerp(scene_target,move)+Vector3.UP*(1.45*sin(move*PI))
		face(scene_target,.2)
		pose(move*TAU,.94)
		if elapsed>=1.10: actor.hide()
	else:
		actor.position = scene_origin.lerp(scene_target,move)
		face(scene_target,.2)
		pose(move*TAU,1.08)
		if elapsed>=1.10: actor.hide()

func close_shot():
	world.alien.rotation.z = scene_player_tilt
	disappear(11.0)

func finish_shot():
	if scene_kind!=Shot.ATTACK: return
	world.teleport_player(PICKUP)
	world.begin_emergency(true)

func hide_models():
	if not is_instance_valid(actor): return
	if state!=State.CINEMATIC: actor.hide()
	for bird in birds: bird.hide()
	snake.hide()

func reset():
	hide_models()
	if is_instance_valid(audio): audio.stop()
	outside_time = 4.0
	flight = -1.0
	change_state(State.HIDING)

func update_animals(delta: float, at: Vector3):
	var near_snake := at.distance_squared_to(SNAKE_PATH[0])<17.0*17.0
	snake.visible = near_snake
	if near_snake:
		var speed := .44 if at.distance_squared_to(snake.position)<3.0*3.0 else .22
		snake_phase = fposmod(snake_phase+delta*speed,SNAKE_PATH.size())
		var segment := floori(snake_phase)
		var from: Vector3 = SNAKE_PATH[segment]
		var to: Vector3 = SNAKE_PATH[(segment+1)%SNAKE_PATH.size()]
		snake.position = from.lerp(to,fmod(snake_phase,1.0))
		snake.rotation.y = atan2(to.x-from.x,to.z-from.z)
		for i in range(coils.size()):
			coils[i].position = Vector3(sin(snake_phase*18.0-i*.67)*.14,.13,-i*.17)
	var near_birds := at.distance_squared_to(BIRD_PERCH)<24.0*24.0
	if flight<0.0 and at.distance_squared_to(BIRD_PERCH)<5.2*5.2:
		flight = 0.0
	if flight>=0.0: flight += delta
	if not near_birds and flight>=3.0: flight = -1.0
	for i in range(birds.size()):
		var time := maxf(0.0,flight-i*.13)
		birds[i].visible = near_birds and time<3.0
		if not birds[i].visible: continue
		birds[i].position = BIRD_PERCH+Vector3(i*.53+time*2.25,time*1.54,-time*3.8)
		birds[i].rotation.y = 2.56
		var flap := sin(time*26.0)*.93 if time>0.0 else .64
		wings[2*i].rotation.z = -flap
		wings[2*i+1].rotation.z = flap
