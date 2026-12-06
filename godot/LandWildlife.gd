extends Node3D

const Rig := preload("res://WildlifeRig.gd")
const PROFILES := {
	"bear": [1.22,3.7,8.4,2.35,.80,.46,1.24,1.10],
	"lion": [1.65,4.7,11.5,2.65,.72,.54,1.48,1.05],
	"snake": [.74,2.05,3.4,1.37,.58,.29,.72,.73],
	"deer": [1.45,4.6,8.8,0.0,0.0,0.0,0.0,0.0],
	"fox": [1.28,3.8,6.4,0.0,0.0,0.0,0.0,0.0],
	"rabbit": [.96,3.35,5.4,0.0,0.0,0.0,0.0,0.0],
	"duck": [.85,1.92,3.9,0.0,0.0,0.0,0.0,0.0],
}
const WARNINGS := {
	"bear": "A bear is huffing. Back away.",
	"lion": "A mountain lion is stalking you. Back away.",
	"snake": "A snake coils up. Give it room.",
}

enum State { ROAM, REST, ALERT, CHASE, FLEE, WINDUP, STRIKE, RECOVER }

var world: Node3D
var rig: Rig
var kind: String
var profile: Array
var home: Vector3
var range_limit: float
var personality: float
var route: Array
var waypoint := 0
var target: Vector3
var heading := Vector3.FORWARD
var state := State.ROAM
var elapsed := 0.0
var state_length := 0.0
var phase := 0.0
var movement_stalled := 0.0
var detour_turn := 1.0
var impatience := 0.0
var rng := RandomNumberGenerator.new()
var can_warn := true
var strike_connected := false

func setup(game: Node3D, species: String, origin: Vector3, territory: float, seed_value: int, patrol: Array = []):
	world = game
	kind = species
	name = species.capitalize()
	profile = PROFILES[kind]
	rng.seed = seed_value
	personality = rng.randf_range(.82,1.20)
	detour_turn = -1.0 if seed_value%2==0 else 1.0
	range_limit = territory
	home = origin
	route = patrol
	position = grounded(origin)
	rig = Rig.new()
	add_child(rig)
	rig.build(kind,rng.randf())
	rig.scale *= rng.randf_range(.89,1.13)
	target = position
	if not route.is_empty(): pick_destination()

func grounded(at: Vector3) -> Vector3:
	var y: float = world.ground_height(at)
	if kind=="duck" and absf(at.z-world.river_z(at.x))<2.35:
		y = -.10
	return Vector3(at.x,y,at.z)

func gap(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x-b.x,a.z-b.z).length()

func valid_step(from: Vector3, to: Vector3) -> bool:
	if world.wildlife_step_allowed(from,to): return true
	return kind=="duck" and absf(to.z-world.river_z(to.x))<2.35 and not world.world_blocked(to,from)

func pick_destination():
	if not route.is_empty():
		waypoint = (waypoint+1)%route.size()
		target = route[waypoint]
		return
	for i in range(10):
		var angle := rng.randf_range(0,TAU)
		var radius := range_limit*rng.randf_range(.25,.85)
		var candidate := home+Vector3(sin(angle)*radius,0,cos(angle)*radius)
		if kind=="duck": candidate.z = world.river_z(candidate.x)+rng.randf_range(-1.3,1.3)
		if gap(candidate,position)>1.3 and not world.world_blocked(candidate,Vector3.INF) and valid_step(grounded(candidate),candidate):
			target = candidate
			return
	target = home

func enter(next: State, duration: float = 0.0):
	state = next
	elapsed = 0.0
	state_length = duration
	movement_stalled = 0.0
	if state==State.ROAM: pick_destination()
	if state==State.STRIKE: strike_connected = false

func face(direction: Vector3, delta: float):
	if direction.length_squared()>.000001:
		rotation.y = lerp_angle(rotation.y,atan2(direction.x,direction.z),minf(1.0,delta*8.0))

func move(direction: Vector3, distance: float, delta: float, avoid_obstacles: bool = true) -> float:
	if distance<=0.0 or direction.length_squared()<.000001: return 0.0
	var toward := Vector3(direction.x,0,direction.z).normalized()
	if not avoid_obstacles:
		var at := position+toward*distance
		if not valid_step(position,at): return 0.0
		position = grounded(at)
		return distance
	# Try forward first, then use the same side of an obstacle across frames.
	for turn in [0.0,.62*detour_turn,1.19*detour_turn,-.62*detour_turn,-1.19*detour_turn,1.75*detour_turn]:
		var step := toward.rotated(Vector3.UP,turn)
		var at := position+step*distance
		if gap(at,home)>range_limit+3.0 and gap(at,home)>=gap(position,home): continue
		if not valid_step(position,at): continue
		position = grounded(at)
		face(step,delta)
		return distance
	detour_turn = -detour_turn
	return 0.0

func think(delta: float, player: Vector3, can_attack: bool) -> bool:
	elapsed += delta
	phase += delta
	var distance := gap(position,player)
	var reacts: bool = can_attack and absf(player.y-position.y)<1.8 and gap(home,player)<range_limit+3.0
	var seen: bool = reacts and distance<profile[2]*personality and world.wildlife_clear_between(position,player)
	var moved := 0.0
	var activity := 0.0
	var alert := 0.0
	var strike := 0.0
	var hit := false
	if not can_attack and state in [State.ALERT,State.CHASE,State.FLEE,State.WINDUP]:
		enter(State.RECOVER,.5)
	if distance>profile[2]*1.25 or not reacts: can_warn = true
	match state:
		State.ROAM, State.REST:
			if seen and WARNINGS.has(kind):
				enter(State.ALERT,(.54 if kind=="snake" else .94)*personality)
				if can_warn: world.wildlife_notice(WARNINGS[kind])
				can_warn = false
			elif seen:
				enter(State.FLEE,rng.randf_range(1.0,2.1))
			elif state==State.REST:
				activity = smoothstep(0.0,.45,elapsed)*(1.0-smoothstep(state_length-.5,state_length,elapsed))*(.67+.29*sin(phase*3.0))
				if elapsed>=state_length: enter(State.ROAM)
			else:
				var remaining := gap(position,target)
				moved = move(target-position,minf(profile[0]*personality*delta,remaining),delta)
				movement_stalled = movement_stalled+delta if moved<.001 else 0.0
				if remaining<.24 or movement_stalled>1.1 or elapsed>range_limit*3.3:
					enter(State.REST,rng.randf_range(.7,3.1))
		State.FLEE:
			var escape := position-player
			if gap(position,home)>range_limit*.76: escape = escape.rotated(Vector3.UP,detour_turn*1.1)+(home-position)*.75
			moved = move(escape,profile[1]*delta,delta)
			if elapsed>=state_length: enter(State.REST,.55)
		State.ALERT:
			alert = 1.0
			face(player-position,delta)
			if not seen: enter(State.ROAM)
			elif distance<profile[3]: enter(State.WINDUP,profile[4])
			elif elapsed>=state_length:
				if kind=="snake":
					enter(State.FLEE,1.6)
				elif kind=="bear" and personality<.96 and distance>4.6:
					enter(State.RECOVER,1.8)
				else:
					impatience = 0.0
					enter(State.CHASE)
		State.CHASE:
			alert = .65
			if not seen or elapsed>4.5:
				enter(State.RECOVER,1.3)
			elif distance<profile[3]:
				enter(State.WINDUP,profile[4])
			else:
				var pace: float = profile[1]
				if kind=="lion" and distance>5.7 and elapsed<2.0: pace = 1.45
				moved = move(player-position,pace*delta,delta)
				impatience = impatience+delta if moved<.001 else 0.0
				if impatience>.6: enter(State.RECOVER,1.0)
		State.WINDUP:
			alert = 1.0
			if elapsed<state_length*.66: face(player-position,delta)
			if elapsed>=state_length:
				heading = Vector3(sin(rotation.y),0,cos(rotation.y))
				enter(State.STRIKE,profile[5])
		State.STRIKE:
			strike = clampf(elapsed/state_length,0.0,1.0)
			moved = move(heading,profile[6]*delta/state_length,delta,false)
			var contact := position+heading*(.48 if kind=="snake" else .74)
			if not strike_connected and strike>=.20 and strike<=.88 and reacts and gap(contact,player)<profile[7] and world.wildlife_clear_between(position,player):
				strike_connected = true
				hit = true
			if elapsed>=state_length:
				enter(State.RECOVER,2.1 if kind!="snake" else 3.2)
		State.RECOVER:
			if elapsed>=state_length: enter(State.ROAM)
	var swimming: bool = kind=="duck" and absf(position.z-world.river_z(position.x))<2.35
	rig.pose(delta,moved/maxf(.001,delta),activity,alert,strike,swimming)
	return hit
