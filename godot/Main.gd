extends Node3D

var walkers: Array[Node3D] = []
var clock := 0.0

func mesh_at(mesh: Mesh, p: Vector3, tint: Color, parent: Node3D = self) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.roughness = 0.85
	node.material_override = mat
	parent.add_child(node)
	node.position = p
	return node

func box(p: Vector3, dimensions: Vector3, tint: Color) -> MeshInstance3D:
	var m := BoxMesh.new()
	m.size = dimensions
	return mesh_at(m, p, tint)

func ball(p: Vector3, dimensions: Vector3, tint: Color, parent: Node3D = self) -> MeshInstance3D:
	var m := SphereMesh.new()
	var n := mesh_at(m,p,tint,parent)
	n.scale = dimensions
	return n

func _ready():
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("#ff9fbd")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("#fff1de")
	env.environment.ambient_light_energy = 0.65
	add_child(env)
	var sun := DirectionalLight3D.new()
	add_child(sun)
	sun.rotation_degrees = Vector3(-55,-35,0)
	sun.shadow_enabled = true
	var camera := Camera3D.new()
	add_child(camera)
	camera.position = Vector3(9,11,13)
	camera.look_at(Vector3(0,0,0))
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 13
	camera.current = true
	box(Vector3(0,-0.25,0),Vector3(60,.4,60),Color("#f995b4"))
	for i in range(-8,9):
		box(Vector3(i*1.2,0,2.2),Vector3(1.17,.22,2),Color("#d7badb"))
	box(Vector3(0,.65,0),Vector3(2.6,1.3,1.25),Color("#98705c"))
	box(Vector3(0,1.35,0),Vector3(2.9,.18,1.5),Color("#deb38b"))
	for x in [-1.15,1.15]:
		box(Vector3(x,2,0),Vector3(.13,2,.13),Color("#6e4b40"))
	box(Vector3(0,2.65,0),Vector3(2.8,.48,.16),Color("#6e4b40"))
	var sign_label := Label3D.new()
	sign_label.text = "BABY BUCKS"
	sign_label.font_size = 64
	sign_label.pixel_size = .006
	sign_label.modulate = Color("#ffe33c")
	sign_label.position = Vector3(0,2.65,.1)
	add_child(sign_label)
	ball(Vector3(3,1.4,-1.4),Vector3(2.6,3,2.4),Color("#ffdf22"))
	var straw := box(Vector3(3.35,3.2,-1.4),Vector3(.17,1.2,.17),Color("#f1ebff"))
	straw.rotation_degrees.z = -15
	for i in range(5):
		ball(Vector3(-4+i*.8,.35,-2.5),Vector3(1.2,.9,1.1),Color("#e7739d"))
	for i in range(3):
		var person := Node3D.new()
		add_child(person)
		person.position = Vector3(-7+i*5,0,2.2+i*.3)
		ball(Vector3(0,1.35,0),Vector3(.6,.65,.6),Color("#dfb08b"),person)
		ball(Vector3(0,.85,0),Vector3(.65,.85,.48),Color("#769db9"),person)
		for x in [-.16,.16]:
			ball(Vector3(x,.3,0),Vector3(.23,.65,.25),Color("#574866"),person)
		walkers.append(person)
	var hud := CanvasLayer.new()
	add_child(hud)
	var label := Label.new()
	label.text = "BABY BUCKS 3D   |   ENGINE PREVIEW"
	label.position = Vector2(20,40)
	hud.add_child(label)

func _process(delta):
	clock += delta
	for i in range(walkers.size()):
		var p := walkers[i]
		p.position.x += delta*(.8+i*.24)*(1 if i%2==0 else -1)
		if p.position.x > 9: p.position.x = -9
		if p.position.x < -9: p.position.x = 9
		p.position.y = abs(sin(clock*7+i))*0.06
