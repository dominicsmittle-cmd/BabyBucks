extends RefCounted

const MAIN_Z := 4.7
const BEATS := [
	[Vector2(-87,3.6),Vector2(-110,5.8),Vector2(-22,5.8),Vector2(-54.2,25),Vector2(-37,51.8)],
	[Vector2(88,5.8),Vector2(116,3.6),Vector2(48,5.8),Vector2(61.2,-20),Vector2(33,-48.8)],
	[Vector2(-17,-51.2),Vector2(-44,-48.8),Vector2(40,-51.2),Vector2(-51.8,-20),Vector2(58.8,-32)],
	[Vector2(20,54.2),Vector2(62,75.91),Vector2(72,74.09),Vector2(-17,51.8),Vector2(58.8,29)],
	[Vector2(-146.1,-31),Vector2(-175,-127.95),Vector2(-131,-73),Vector2(-112,-55.9),Vector2(-150,3.6)],
	[Vector2(-165,107.05),Vector2(-224,3.6),Vector2(-144,48),Vector2(-155,77),Vector2(-181,104.95)],
	[Vector2(165,69.05),Vector2(226,5.8),Vector2(146.1,36),Vector2(112,51.1),Vector2(142,3.6)],
	[Vector2(161,-83.95),Vector2(127,-75),Vector2(117,-56),Vector2(143.9,-27),Vector2(151,5.8)],
]

var world: Node3D
var graph: AStar3D
var cars: Array[Node3D] = []
var officers_out: Node3D
var units: Array[Dictionary] = []
var rng := RandomNumberGenerator.new()

func setup(game: Node3D, lanes: AStar3D):
	world = game
	graph = lanes
	rng.randomize()
	for beat in BEATS:
		var destinations := PackedInt32Array()
		for point in beat:
			var id := graph.get_closest_point(Vector3(point.x,.18,point.y))
			if not destinations.has(id): destinations.append(id)
		var car := Node3D.new()
		world.add_child(car)
		if not world.imported_prop("police",Vector3.ZERO,3.1,car):
			world.room_piece(car,Vector3(0,.65,0),Vector3(1.5,1.3,3.1),Color("#344d73"))
		var start := destinations[0]
		car.position = graph.get_point_position(start)
		var unit := {"car":car,"stops":destinations,"current":start,"previous":-1,
			"pace":rng.randf_range(4.9,7.25),"delay":rng.randf_range(.1,2.1),
			"moving":false,"crossing":false}
		cars.append(car)
		units.append(unit)
		choose_route(unit)
		var heading := look_ahead(car)
		car.rotation.y = atan2(heading.x,heading.y)

func choose_route(unit: Dictionary):
	var choices: Array[int] = []
	for id in unit.stops:
		if id!=unit.current and id!=unit.previous: choices.append(id)
	if choices.is_empty():
		for id in unit.stops:
			if id!=unit.current: choices.append(id)
	if choices.is_empty(): return
	var target: int = choices[rng.randi_range(0,choices.size()-1)]
	var car: Node3D = unit.car
	var route := graph.get_point_path(unit.current,target)
	if route.size()<2: return
	car.set_meta("road_points",route)
	car.set_meta("road_index",0)
	unit.previous = unit.current
	unit.current = target

func look_ahead(car: Node3D) -> Vector2:
	var points: PackedVector3Array = car.get_meta("road_points",PackedVector3Array())
	var index: int = car.get_meta("road_index",0)
	for i in range(index,points.size()):
		var gap := points[i]-car.position
		var along := Vector2(gap.x,gap.z)
		if along.length_squared()>.09: return along.normalized()
	return Vector2(sin(car.rotation.y),cos(car.rotation.y))

func step(delta: float):
	for unit in units:
		var car: Node3D = unit.car
		unit.moving = false
		unit.crossing = false
		if car==officers_out: continue
		unit.delay = maxf(0.0,float(unit.delay)-delta)
		if unit.delay>0.0: continue
		var direction := look_ahead(car)
		var crossing := absf(car.position.z-MAIN_Z)<2.65 and absf(direction.y)>.39
		# Reserve a lane only after entering it, so a patrol waiting at the edge
		# cannot stop the through car it is waiting for.
		unit.crossing = crossing
		if waiting_for_traffic(car,direction,crossing): continue
		unit.moving = true
		if world.advance_vehicle_route(car,delta,unit.pace):
			unit.crossing = false
			choose_route(unit)
			unit.delay = rng.randf_range(.30,1.85)

func waiting_for_traffic(car: Node3D, direction: Vector2, crossing: bool) -> bool:
	var across := Vector2(-direction.y,direction.x)
	for other in cars:
		if other==car: continue
		var delta := other.position-car.position
		var gap := Vector2(delta.x,delta.z)
		var ahead := gap.dot(direction)
		# Separate travel lanes and yield behind vehicles traveling in our direction.
		if ahead<=.20 or ahead>=4.55 or absf(gap.dot(across))>=1.45: continue
		var alignment := look_ahead(other).dot(direction)
		if other==officers_out or alignment>.48: return true
		if ahead<2.7 and car.get_index()>other.get_index(): return true
	if world.yield_to_bus(car.position,direction): return true
	if absf(car.position.z-MAIN_Z)>6.0: return false
	if absf(car.position.z-MAIN_Z)<2.6 and absf(direction.x)>=.65:
		if world.yield_to_crosswalk(car.position,signf(direction.x)): return true
	for pedestrian: Node3D in world.walkers:
		if not pedestrian.visible or not pedestrian.get_meta("crossing",false): continue
		var gap := Vector2(pedestrian.position.x-car.position.x,pedestrian.position.z-car.position.z)
		if gap.dot(direction)>0 and gap.dot(direction)<4.5 and absf(gap.dot(across))<2.1: return true
	for civilian: Node3D in world.traffic:
		if civilian.get_meta("route_mode",0)!=0: continue
		var gap := Vector2(civilian.position.x-car.position.x,civilian.position.z-car.position.z)
		var ahead := gap.dot(direction)
		if not crossing and ahead>.15 and ahead<4.45 and absf(gap.dot(across))<1.40:
			if direction.x*float(civilian.get_meta("dir"))>.37 or absf(car.position.z-MAIN_Z)>=2.65: return true
		if absf(car.position.z-MAIN_Z)>=2.65 and absf(direction.y)>.40 and direction.y*signf(MAIN_Z-car.position.z)>0.0:
			var lane: float = civilian.position.z
			var time_to_lane := (lane-car.position.z)/direction.y
			if time_to_lane<0 or time_to_lane>4.4: continue
			var projection := car.position.x+direction.x*time_to_lane
			var approach := (projection-civilian.position.x)*float(civilian.get_meta("dir"))
			if approach>-2.9 and approach<4.8: return true
	return false

func blocks_main_traffic(from: Vector3, direction: float) -> bool:
	for unit in units:
		var other: Node3D = unit.car
		var gap := (other.position.x-from.x)*direction
		if gap<=0 or gap>=5.5: continue
		if unit.crossing and absf(other.position.z-from.z)<2.75 or absf(other.position.z-from.z)<1.5 and (
				other==officers_out or direction*look_ahead(other).x>.4):
			return true
	return false

func moving_cars() -> Array[Node3D]:
	var result: Array[Node3D] = []
	for unit in units:
		if unit.moving: result.append(unit.car)
	return result
