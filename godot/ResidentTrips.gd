extends RefCounted
## Optional pedestrian outings branching from the four houses beside the plaza.

const Motion := preload("res://ResidentMotion.gd")
enum Destination { BOARD, LUNCH, BENCHES, MARKET, VISIT, DUTY, ERRAND, LOCAL_REST, MERCHANT }

const SITES := [
	Vector3(-7.4,0,62.0), Vector3(-13.8,0,67.3),
	Vector3(16.8,0,68.1), Vector3(15.5,0,63.0),
]
const NAMES := ["plaza notice board","west plaza","plaza benches","plaza market","neighbor’s block","usual work spot","neighborhood path","nearby resting spot","Rowe’s cart"]
const EXPRESSIONS := [Motion.Pose.READ,Motion.Pose.EAT,Motion.Pose.REST,Motion.Pose.BROWSE,Motion.Pose.WAVE,Motion.Pose.WORK,Motion.Pose.BROWSE,Motion.Pose.REST,Motion.Pose.BROWSE]
const STOP_SECONDS := 17.0
const DESCRIPTIONS := [
	"I came to see what’s on the notice board.",
	"I brought my lunch out to the plaza.",
	"I’m meeting the neighbors by the benches.",
	"I’m looking to see what’s at the market today.",
	"I’m visiting someone who lives down the street.",
	"I’m getting a few things done before lunch.",
	"I came out to take care of an errand.",
	"I’m taking a break close to home.",
	"I’m seeing what Rowe brought into town today.",
]

class Outing:
	var route: PackedVector3Array
	var destination: int
	var next_point := 0
	var direction := 1
	var leave_at := 0.0
	var stay_seconds := STOP_SECONDS
	var blocked_time := 0.0
	var plaza_meeting := false

static func has_plaza_access(route: PackedVector3Array) -> bool:
	if route.size()<4: return false
	var at := route[int(route.size()/2)]
	return absf(at.z-57.4)<.25 and absf(at.x)<48.0

static func plan(route: PackedVector3Array, destination: int, slot: int) -> Outing:
	if destination not in range(SITES.size()): return null
	var seat: Vector3 = SITES[destination]+Vector3(float(slot%4)*1.28,0,float(slot/4)*1.18)
	return plan_to(route,destination,slot,seat)

static func plan_to(route: PackedVector3Array, destination: int, slot: int, seat: Vector3) -> Outing:
	if not has_plaza_access(route) or slot not in range(8): return null
	var cut := route[int(route.size()/2)]
	var outing := Outing.new()
	var footpath_z := 57.22 if slot%2==0 else 57.45
	outing.route = PackedVector3Array([cut,Vector3(cut.x,0,footpath_z),Vector3(seat.x,0,footpath_z),
		Vector3(seat.x,0,60.6),seat])
	outing.destination = destination
	outing.next_point = 1
	return outing

static func visit(from: Vector3, host: Vector3, member: int) -> Outing:
	var distance := absf(host.x-from.x)
	if absf(from.z-host.z)>.35 or distance<6.0 or distance>27.0: return null
	var outing := Outing.new()
	outing.destination = Destination.VISIT
	var stop := host+Vector3(-signf(host.x-from.x)*(1.0+member*.95),0,0)
	outing.route = PackedVector3Array([from,Vector3(stop.x,0,from.z),stop])
	outing.next_point = 1
	return outing

static func local_stop(world: Node3D, home: PackedVector3Array, destination: int, member: int) -> Outing:
	var anchor := home[int(home.size()/2)]
	var previous := home[maxi(0,int(home.size()/2)-1)]
	var heading := anchor-previous
	heading.y = 0.0
	var forward := heading.normalized() if heading.length_squared()>.1 else Vector3.RIGHT
	var side := Vector3(-forward.z,0,forward.x)
	var distance := 2.8 if destination==Destination.DUTY else (4.7 if destination==Destination.ERRAND else 1.8)
	for sign_in_lane in [1.0,-1.0]:
		var stop: Vector3 = anchor+forward*distance+side*(.6+member*.75)*sign_in_lane
		var outing := Outing.new()
		outing.destination = destination
		outing.route = PackedVector3Array([anchor,stop])
		outing.next_point = 1
		if first_leg_clear(world,outing): return outing
	return null

static func first_leg_clear(world: Node3D, outing: Outing) -> bool:
	if not outing: return false
	# Check the authored route when starting. Follow the live ground collision during travel.
	for i in range(1,outing.route.size()):
		var from := outing.route[i-1]
		var to := outing.route[i]
		var steps := maxi(1,ceili(from.distance_to(to)/.40))
		for step in range(1,steps+1):
			var next := outing.route[i-1].lerp(to,float(step)/steps)
			if not world.can_step_on_land(from,next): return false
			from = next
	return true

static func turn_back(outing: Outing):
	if outing.direction<0: return
	outing.next_point = maxi(0,outing.next_point-1)
	outing.direction = -1
	outing.blocked_time = 0.0

static func advance(world: Node3D, actor: Node3D, outing: Outing, clock: float, delta: float, pace: float) -> bool:
	var target := outing.route[outing.next_point]
	var from := actor.position
	var offset := target-from
	if offset.length_squared()<.11*.11:
		if outing.direction<0 and outing.next_point==0: return true
		if outing.direction>0 and outing.next_point==outing.route.size()-1:
			if outing.leave_at<=0.0: outing.leave_at = clock+outing.stay_seconds
			world.animate_walking_pose(actor,0.0)
			if clock>=outing.leave_at: turn_back(outing)
			return false
		outing.next_point += outing.direction
		return false
	var step := offset.limit_length(pace*delta)
	var next: Vector3 = world.solid_walk(from,step)
	var distance := next.distance_to(from)
	var moved := distance>.0005
	actor.position = next
	if moved:
		actor.rotation.y = lerp_angle(actor.rotation.y,atan2(offset.x,offset.z),minf(1.0,delta*8.0))
	outing.blocked_time = 0.0 if moved else outing.blocked_time+delta
	if outing.blocked_time>=1.6 and outing.direction>0: turn_back(outing)
	world.animate_npc_stride(actor,distance,delta)
	return false

static func at_destination(outing: Outing) -> bool:
	return outing!=null and outing.direction>0 and outing.leave_at>0.0
