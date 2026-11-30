extends Node3D

var walkers: Array[Node3D] = []
var clock := 0.0
var customer: Node3D
var phase := 0
var patience := 0.0
var until_customer := 1
var offer := 1.0
var panel: VBoxContainer
var request_label: Label
var sold := 0
var stock := 20
var direction := 1.0

func finish_sale(accepted: bool):
	if phase != 2:
		return
	if accepted and stock > 0:
		stock -= 1
		sold += 1
	phase = 3
	panel.hide()

func haggle():
	if phase != 2:
		return
	if randf() < .55:
		offer += .15
		request_label.text = "Lemonade • $%.2f offer" % offer
	else:
		patience -= 3.0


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
	env.environment.background_color = Color("#b9def5")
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
	camera.look_at(Vector3(-.8,0,-.8))
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 19
	camera.current = true
	box(Vector3(0,-0.25,0),Vector3(60,.4,60),Color("#80b95b"))
	for i in range(-8,9):
		box(Vector3(i*1.2,0,2.2),Vector3(1.17,.22,2),Color("#d4d1c9"))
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
	# Neighborhood house and front yard.
	box(Vector3(-2,1.45,-5),Vector3(5.6,2.9,3.4),Color("#f4dfb8"))
	var roof := mesh_at(PrismMesh.new(),Vector3(-2,3.45,-5),Color("#a75b49"))
	roof.scale = Vector3(6.1,1.5,3.9)
	box(Vector3(-2,1,-3.25),Vector3(.85,2,.12),Color("#77513b"))
	for x in [-3.65,-.35]:
		box(Vector3(x,1.65,-3.25),Vector3(1.1,1.1,.14),Color("#fff9e9"))
		box(Vector3(x,1.65,-3.15),Vector3(.88,.88,.08),Color("#81b8d3"))
	box(Vector3(-2,.015,-1.85),Vector3(1.05,.08,2.8),Color("#d6c6aa"))
	box(Vector3(0,3.02,0),Vector3(3.1,.16,1.8),Color("#f5cf49"))
	for i in range(5):
		box(Vector3(-1.24+i*.62,3.12,0),Vector3(.31,.06,1.8),Color("#fff5d5"))
	for i in range(4):
		ball(Vector3(-.8+i*.25,1.52,.35),Vector3(.2,.2,.2),Color("#f9d52e"))
	box(Vector3(.65,1.65,0),Vector3(.4,.45,.4),Color("#f7e6a0"))
	box(Vector3(0,-.03,4.7),Vector3(60,.15,2.8),Color("#656b72"))
	for i in range(-8,9):
		box(Vector3(i*1.8,.06,4.7),Vector3(.9,.025,.08),Color("#f4df9a"))
	for x in [-5.5,4.5]:
		var trunk := CylinderMesh.new()
		trunk.top_radius = .14
		trunk.bottom_radius = .22
		trunk.height = 2.1
		mesh_at(trunk,Vector3(x,1,-2.8),Color("#79553b"))
		ball(Vector3(x,2.6,-2.8),Vector3(2.4,2.4,2.2),Color("#498f48"))
	for i in range(5):
		ball(Vector3(-4+i*.8,.35,-2.5),Vector3(1.2,.9,1.1),Color("#43844b"))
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
	panel = VBoxContainer.new()
	panel.position = Vector2(24,300)
	panel.custom_minimum_size = Vector2(300,0)
	hud.add_child(panel)
	request_label = Label.new()
	request_label.add_theme_font_size_override("font_size",26)
	panel.add_child(request_label)
	for action in ["Accept offer","Counter +$0.15","Decline"]:
		var button := Button.new()
		button.text = action
		button.custom_minimum_size = Vector2(300,48)
		panel.add_child(button)
		if action == "Accept offer":
			button.pressed.connect(func(): finish_sale(true))
		elif action == "Decline":
			button.pressed.connect(func(): finish_sale(false))
		else:
			button.pressed.connect(haggle)
	panel.hide()

func _process(delta):
	clock += delta
	for i in range(walkers.size()):
		var p := walkers[i]
		var dir := 1.0 if i%2==0 else -1.0
		if p == customer:
			if phase == 1:
				p.position = p.position.move_toward(Vector3(0,0,1.15),delta*2.5)
				if p.position.distance_to(Vector3(0,0,1.15)) < .08:
					phase = 2
					patience = randf_range(8,20)
					offer = randf_range(.45,1.15)
					request_label.text = "Lemonade • $%.2f offer" % offer
					panel.show()
			elif phase == 2:
				patience -= delta
				if patience <= 0:
					finish_sale(false)
			elif phase == 3:
				p.position = p.position.move_toward(Vector3(0,0,2.2),delta*2.5)
				if p.position.distance_to(Vector3(0,0,2.2)) < .08:
					customer = null
					phase = 0
			continue
		var old_x := p.position.x
		p.position.x += delta*(1.5+i*.24)*dir
		if phase == 0 and stock > 0 and old_x* p.position.x <= 0:
			until_customer -= 1
			if until_customer <= 0:
				customer = p
				phase = 1
				until_customer = randi_range(1,5)
		if p.position.x > 12: p.position.x = -12
		if p.position.x < -12: p.position.x = 12
		p.position.y = abs(sin(clock*9+i))*0.06
