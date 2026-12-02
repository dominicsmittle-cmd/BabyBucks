extends Node3D

var pole: Node3D
var line: MeshInstance3D
var bobber: Node3D
var ripple: MeshInstance3D

func _ready():
	pole = Node3D.new()
	add_child(pole)
	make_rod_section(.045,.038,.32,.15,Color("#423934"))
	make_rod_section(.038,.021,.72,.62,Color("#52807c"))
	make_rod_section(.021,.009,.67,1.31,Color("#76b9ac"))
	var reel := CylinderMesh.new()
	reel.top_radius = .11
	reel.bottom_radius = .11
	reel.height = .12
	var reel_mesh := piece(reel,Vector3(.06,-.055,.32),Color("#b79760"),pole)
	reel_mesh.rotation.z = PI/2

	var line_shape := CylinderMesh.new()
	line_shape.top_radius = .016
	line_shape.bottom_radius = .016
	line_shape.height = 1.0
	line_shape.radial_segments = 5
	line = piece(line_shape,Vector3.ZERO,Color("#e2eee6"),self,true)
	bobber = Node3D.new()
	add_child(bobber)
	for half in range(2):
		var shape := SphereMesh.new()
		shape.radius = .115
		shape.height = .19
		shape.radial_segments = 10
		shape.rings = 5
		piece(shape,Vector3(0,half*.076,0),Color("#e7e7c9") if half==0 else Color("#f06b48"),bobber,true)
	var ring := TorusMesh.new()
	ring.inner_radius = .20
	ring.outer_radius = .224
	ring.rings = 20
	ring.ring_segments = 6
	ripple = piece(ring,Vector3.ZERO,Color("#c0edf2"),self,true)
	hide()

func make_rod_section(base: float, tip: float, length: float, offset: float, tint: Color):
	var shape := CylinderMesh.new()
	shape.top_radius = tip
	shape.bottom_radius = base
	shape.height = length
	shape.radial_segments = 7
	var section := piece(shape,Vector3(0,0,offset),tint,pole)
	section.rotation.x = PI/2.0

func piece(shape: Mesh, at: Vector3, tint: Color, parent: Node3D, emissive: bool = false) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	mesh.mesh = shape
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	if emissive: material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material_override = material
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mesh)
	mesh.position = at
	return mesh

func draw_cast(hand: Vector3, rod_angle: float, target: Vector3, ripple_scale: float):
	show()
	pole.global_position = hand
	pole.look_at(hand+Vector3(.08,sin(rod_angle),cos(rod_angle)),Vector3.UP,true)
	var tip := pole.to_global(Vector3(0,0,1.64))
	var line_vector := target-tip
	var length := maxf(.001,line_vector.length())
	var alignment := Basis(Quaternion(Vector3.UP,line_vector.normalized())) if length>.001 else Basis.IDENTITY
	line.global_transform = Transform3D(alignment*Basis.from_scale(Vector3(1,length,1)),tip.lerp(target,.5))
	bobber.global_position = target
	ripple.visible = ripple_scale>0.0
	if ripple.visible:
		ripple.global_position = Vector3(target.x,.115,target.z)
		ripple.scale = Vector3(ripple_scale,.35,ripple_scale)
