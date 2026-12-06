extends RefCounted

const WorldExpansion := preload("res://WorldExpansion.gd")

const GROUNDS := Rect2(-246+WorldExpansion.COMPOUND_SHIFT.x,164+WorldExpansion.COMPOUND_SHIFT.z,26,22)
const PIPE_RESERVE := Rect2(124,-144,9,8)
const GATE := (Vector3(-220,0,176)+WorldExpansion.COMPOUND_SHIFT)
const POSTS := [(Vector3(-217.72,0,173.15)+WorldExpansion.COMPOUND_SHIFT),(Vector3(-217.72,0,178.85)+WorldExpansion.COMPOUND_SHIFT)]
const WORK_ORDER := (Vector3(-242,0,162.4)+WorldExpansion.COMPOUND_SHIFT)
const HATCH := (Vector3(-247.62,0,178.68)+WorldExpansion.COMPOUND_SHIFT)
const LADDER_EXIT := (Vector3(-247.68,0,177.53)+WorldExpansion.COMPOUND_SHIFT)
const PIPE_MOUTH := Vector3(128.1,.18,-140.15)
const VENT_EXIT := Vector3(128.1,0,-137.89)
const FENCE := Color("#58636b")
const METAL := Color("#444e57")
const CONCRETE := Color("#8e9191")

var world: Node3D
var sentries: Array[Node3D] = []
var pressure := 0.0
var hold := 0.0
var warned := false
var challenged := false

static func reserves(at: Vector3, margin: float = 0.0) -> bool:
	var point := Vector2(at.x,at.z)
	return GROUNDS.grow(2.1+margin).has_point(point) or PIPE_RESERVE.grow(margin).has_point(point)

func setup(game: Node3D):
	world = game
	build_grounds()
	build_pipe()
	for i in range(POSTS.size()):
		var sentry: Node3D = world.area51.task_force.make_actor(world,POSTS[i],Color("#242b34"),3+i*4,7+i*3,"agent")
		var tag: Label3D = world.area51.task_force.make_marker(sentry,"Compound guard",Color("#f2e8d4"))
		sentry.set_meta("compound_tag",tag)
		sentries.append(sentry)
	reset()

func structure(at: Vector3, dims: Vector3, color: Color):
	world.box(at,dims,color)
	world.register_world_solid(Rect2(at.x-dims.x*.5,at.z-dims.z*.5,dims.x,dims.z),true)

func fence(a: Vector2, b: Vector2, gate: bool = false):
	var along := b-a
	var center := (a+b)*.5
	var size := Vector2(absf(along.x),absf(along.y))+Vector2.ONE*.12
	world.register_world_solid(Rect2(center-size*.5,size),false)
	var metal := METAL if gate else FENCE
	for y in [.31,1.06,1.79,2.22]:
		world.box(Vector3(center.x,y,center.y),Vector3(size.x,.095,size.y),metal)
	var count := ceili(along.length()/(.28 if gate else .58))
	for i in range(count+1):
		var post := a.lerp(b,float(i)/float(count))
		var wide := .18 if i%5==0 or i==count else .047
		world.box(Vector3(post.x,1.13,post.y),Vector3(wide,2.32,wide),metal)

func build_grounds():
	var center := GROUNDS.get_center()
	var base: MeshInstance3D = world.box(Vector3(center.x,.033,center.y),Vector3(GROUNDS.size.x,.11,GROUNDS.size.y),Color("#838b7c"))
	base.material_override = world.district_art.surface("concrete",Color("#838b7c"))
	world.town_strip(PackedVector3Array([(Vector3(-210,0,169)+WorldExpansion.COMPOUND_SHIFT),(Vector3(-213.8,0,172)+WorldExpansion.COMPOUND_SHIFT),(Vector3(-215.5,0,176)+WorldExpansion.COMPOUND_SHIFT),GATE]),1.88,.109,Color("#8d887f"))
	var a := GROUNDS.position
	var b := GROUNDS.end
	fence(a,Vector2(b.x,a.y))
	fence(a,Vector2(a.x,b.y))
	fence(Vector2(a.x,b.y),b)
	fence(Vector2(b.x,a.y),Vector2(b.x,GATE.z-2.65))
	fence(Vector2(b.x,GATE.z+2.65),b)
	fence(Vector2(b.x,GATE.z-2.65),Vector2(b.x,GATE.z+2.65),true)
	for z in [GATE.z-2.65,GATE.z+2.65]:
		world.box(Vector3(b.x,1.41,z),Vector3(.35,2.85,.36),METAL)
		world.box(Vector3(b.x,2.90,z),Vector3(.38,.17,.38),Color("#e7b77d"))
	structure((Vector3(-234,1.72,176.2)+WorldExpansion.COMPOUND_SHIFT),Vector3(16,3.42,12.4),Color("#7d8584"))
	var roof: MeshInstance3D = world.box((Vector3(-234,3.53,176.2)+WorldExpansion.COMPOUND_SHIFT),Vector3(16.62,.34,13.04),Color("#394951"))
	roof.material_override = world.district_art.surface("roof",Color("#394951"))
	world.box((Vector3(-225.91,1.60,176.1)+WorldExpansion.COMPOUND_SHIFT),Vector3(.19,2.77,4.68),METAL)
	for z in [171.8,180.7]:
		world.box((Vector3(-225.87,1.97,z)+WorldExpansion.COMPOUND_SHIFT),Vector3(.20,1.10,2.92),Color("#354b58"))
	for x in [-238.7,-232.7]:
		world.box((Vector3(x,3.94,175.6)+WorldExpansion.COMPOUND_SHIFT),Vector3(2.35,.61,1.46),Color("#556267"))
		world.box((Vector3(x,4.27,175.6)+WorldExpansion.COMPOUND_SHIFT),Vector3(2.55,.18,1.63),Color("#7a888b"))
		structure((Vector3(x,.61,166.3)+WorldExpansion.COMPOUND_SHIFT),Vector3(2.7,1.22,1.41),Color("#696e6a"))
	structure((Vector3(-222.84,1.21,168.55)+WorldExpansion.COMPOUND_SHIFT),Vector3(2.73,2.42,2.78),Color("#717b76"))
	world.box((Vector3(-222.84,2.51,168.55)+WorldExpansion.COMPOUND_SHIFT),Vector3(3.02,.24,3.02),METAL)
	world.box((Vector3(-221.40,1.67,168.55)+WorldExpansion.COMPOUND_SHIFT),Vector3(.10,.70,1.81),Color("#354b58"))
	world.destination_sign("RESTRICTED ACCESS",GATE+Vector3(.13,2.66,0),34)
	world.box(WORK_ORDER+Vector3(0,.42,.46),Vector3(.57,.84,.45),Color("#72766f"))
	world.box(WORK_ORDER+Vector3(0,.76,.213),Vector3(.34,.22,.03),Color("#d2cba6"))
	world.box(HATCH+Vector3(0,.045,0),Vector3(1.07,.065,.82),Color("#636c63"))
	for z in [-.26,-.12,.02,.16,.30]:
		world.box(HATCH+Vector3(0,.077,z),Vector3(.87,.016,.035),Color("#737a6f"))
	for at in [(Vector3(-249.1,0,179.55)+WorldExpansion.COMPOUND_SHIFT),(Vector3(-248.45,0,181.1)+WorldExpansion.COMPOUND_SHIFT),(Vector3(-249.6,0,177.6)+WorldExpansion.COMPOUND_SHIFT)]:
		world.ball(at+Vector3.UP*.56,Vector3(1.47,1.05,1.38),Color("#637454"))

func build_pipe():
	var center := PIPE_MOUTH+Vector3(0,.66,-1.6)
	structure(center+Vector3(0,0,-.06),Vector3(4.17,1.66,2.79),CONCRETE)
	var pipe := CylinderMesh.new()
	pipe.top_radius = 1.02
	pipe.bottom_radius = 1.02
	pipe.height = 2.6
	pipe.radial_segments = 18
	var tube: MeshInstance3D = world.mesh_at(pipe,center+Vector3(0,0,.44),Color("#63696b"))
	tube.rotation.x = PI*.5
	var lip := TorusMesh.new()
	lip.inner_radius = .74
	lip.outer_radius = 1.04
	lip.rings = 20
	lip.ring_segments = 8
	var mouth: MeshInstance3D = world.mesh_at(lip,PIPE_MOUTH+Vector3.UP*.66,Color("#929894"))
	mouth.rotation.x = PI*.5
	var inner := CylinderMesh.new()
	inner.top_radius = .81
	inner.bottom_radius = .81
	inner.height = .11
	inner.radial_segments = 20
	var shadow: MeshInstance3D = world.mesh_at(inner,PIPE_MOUTH+Vector3(0,.66,.035),Color("#212d30"))
	shadow.rotation.x = PI*.5
	world.box(VENT_EXIT+Vector3(0,.027,-.83),Vector3(2.4,.10,2.22),Color("#827e70"))
	world.town_strip(PackedVector3Array([VENT_EXIT,Vector3(126,0,-138.27),Vector3(120,0,-140.0),Vector3(113.3,0,-142)]),.93,.083,Color("#8c8b70"))
	for x in [-2.35,2.44]:
		for i in range(4):
			world.ball(PIPE_MOUTH+Vector3(x+.24*sin(float(i)),.22,float(i)*.63-1.1),
				Vector3(.57,.33,.7),Color("#667958"))

func reset():
	pressure = 0.0
	hold = 0.0
	warned = false
	challenged = false
	for i in range(sentries.size()):
		sentries[i].position = POSTS[i]
		sentries[i].rotation.y = PI*.5
		sentries[i].get_meta("compound_tag").hide()
		world.animate_walking_pose(sentries[i],0.0)

func step(delta: float) -> Node3D:
	if not world.disguise.playable() or not world.disguise.outdoors() or not world.can_control_after_recall(): return null
	var here: Vector3 = world.alien.position
	var gate_gap := here.distance_to(GATE)
	var near_gate := gate_gap<8.65 and here.x>GATE.x-.05 and absf(here.z-GATE.z)<6.05
	var seen := false
	if near_gate:
		for sentry in sentries:
			if world.police_has_sight(sentry.position,here):
				seen = true
				break
	pressure = pressure+delta if seen else maxf(0.0,pressure-delta*2.1)
	if pressure>.26 and not warned:
		warned = true
		world.disguise.note("Compound guard • Stay back from the gate.")
	if pressure>=2.3 and not challenged:
		challenged = true
		world.disguise.report(here,"Compound guards challenged a trespasser")
	if not seen and pressure<=0.0:
		challenged = false
		warned = false
		hold = 0.0
	var closest: Node3D
	var reach := 1.16
	for i in range(sentries.size()):
		var sentry := sentries[i]
		var label: Label3D = sentry.get_meta("compound_tag")
		label.visible = seen and gate_gap<10.0
		label.text = "Compound guard • Back away" if challenged else "Compound guard"
		var destination: Vector3 = here if seen and challenged else POSTS[i]
		var offset := destination-sentry.position
		if offset.length_squared()>.04:
			var stride := offset.limit_length((3.4 if challenged else 1.8)*delta)
			sentry.position = world.solid_walk(sentry.position,stride)
			sentry.rotation.y = atan2(offset.x,offset.z)
			world.animate_walking_pose(sentry,sin(world.clock*10.0)*.49)
		else:
			world.animate_walking_pose(sentry,0.0)
		var distance := sentry.position.distance_to(here)
		if seen and challenged and distance<reach:
			closest = sentry
			reach = distance
	hold = hold+delta if closest else maxf(0.0,hold-delta*3.0)
	return closest if hold>=.6 else null
