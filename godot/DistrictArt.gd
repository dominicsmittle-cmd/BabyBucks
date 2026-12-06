extends RefCounted

const ASPHALT := Color("#515462")
const INK := Color("#34404a")
const TRIM := Color("#e2d5bb")
const PAVING := Color("#bcb3a5")
const WINDOWS := Color("#456974")
const WALLS := [Color("#b88262"),Color("#8ba6a3"),Color("#b6a78b"),Color("#a9a382"),Color("#b199a8"),Color("#b9c0ad")]
const ROOFS := [Color("#4a585d"),Color("#62766b"),Color("#665046"),Color("#4b5559"),Color("#654f50"),Color("#3e5c6c")]

var material_cache := {}
var texture_cache := {}
var pieces := {}
var fuel_canopy: Node3D

func surface(kind: String, tint: Color) -> StandardMaterial3D:
	var key := kind+tint.to_html()
	if material_cache.has(key): return material_cache[key]
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.roughness = .91
	if not kind.is_empty():
		material.uv1_triplanar = true
		material.uv1_world_triplanar = true
		var frequency := .42 if kind=="asphalt" else .73
		material.uv1_scale = Vector3.ONE*frequency
		material.albedo_texture = surface_pattern(kind)
	if kind=="asphalt":
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material_cache[key] = material
	return material

func surface_pattern(kind: String) -> ImageTexture:
	if texture_cache.has(kind): return texture_cache[kind]
	var noise := FastNoiseLite.new()
	noise.seed = 671
	noise.frequency = .097
	var rng := RandomNumberGenerator.new()
	rng.seed = 16057
	var tile := Image.create(64,64,false,Image.FORMAT_RGB8)
	for y in range(64):
		for x in range(64):
			var grain := .95+noise.get_noise_2d(x,y)*.09+rng.randf_range(-.048,.048)
			match kind:
				"siding":
					var course := y%13
					if course<2: grain -= .13
					elif course==2: grain += .035
				"brick":
					var column := posmod(x+int(y/8)*8,16)
					if y%8==0 or column==0: grain -= .17
				"cobble":
					var course := y/11
					var joint := posmod(x+posmod(course,2)*6,13)
					if y%11<2 or joint<2: grain -= .24
					else: grain += .10*sin(float(x/13)*2.3+float(course)*3.4)
				"roof":
					if y%9==0 or posmod(x+int(y/9)*5,10)==0: grain -= .14
			tile.set_pixel(x,y,Color(grain,grain,grain))
	tile.generate_mipmaps()
	var pattern := ImageTexture.create_from_image(tile)
	texture_cache[kind] = pattern
	return pattern

func piece(world: Node3D, parent: Node3D, at: Vector3, size: Vector3, tint: Color, kind: String = "") -> MeshInstance3D:
	if not pieces.has(size):
		var mesh := BoxMesh.new()
		mesh.size = size
		pieces[size] = mesh
	var part: MeshInstance3D = world.mesh_at(pieces[size],at,tint,parent)
	part.material_override = surface(kind,tint)
	if minf(size.x,minf(size.y,size.z))<.19:
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return part

func window(world: Node3D, parent: Node3D, at: Vector3, size: Vector2, trim: Color = TRIM):
	piece(world,parent,at,Vector3(size.x+.17,size.y+.17,.13),trim)
	piece(world,parent,at+Vector3(0,0,.073),Vector3(size.x,size.y,.05),WINDOWS)
	piece(world,parent,at+Vector3(0,size.y*.33,.102),Vector3(size.x*.94,size.y*.22,.023),Color("#799da6"))
	piece(world,parent,at+Vector3(0,0,.111),Vector3(.052,size.y,.029),trim)
	piece(world,parent,at+Vector3(0,-size.y*.55,.13),Vector3(size.x+.30,.085,.25),trim.darkened(.13))

func door(world: Node3D, parent: Node3D, at: Vector3, tint: Color):
	var frame := Node3D.new()
	parent.add_child(frame)
	frame.position = at
	frame.set_meta("exterior_door",true)
	piece(world,frame,Vector3.ZERO,Vector3(1.28,2.16,.16),TRIM)
	piece(world,frame,Vector3(0,0,.092),Vector3(1.06,2.02,.075),tint)
	piece(world,frame,Vector3(0,.375,.138),Vector3(.82,.64,.029),WINDOWS)
	piece(world,frame,Vector3(.32,-.1,.15),Vector3(.11,.08,.042),Color("#dbc18c"))

func gable(world: Node3D, parent: Node3D, at: Vector3, size: Vector3, tint: Color) -> MeshInstance3D:
	var roof: MeshInstance3D = world.mesh_at(PrismMesh.new(),at,tint,parent)
	roof.scale = size
	roof.material_override = surface("roof",tint)
	return roof

func paint_sign(parent: Node3D, words: String, at: Vector3, magnitude: int, color: Color, front: float = 1.0):
	var label := Label3D.new()
	parent.add_child(label)
	label.text = words
	label.position = at
	label.rotation.y = PI if front<0.0 else 0.0
	label.font_size = magnitude
	label.pixel_size = .012
	label.outline_size = 0
	label.modulate = color
	label.no_depth_test = false

func planter(world: Node3D, parent: Node3D, at: Vector3, tint: Color, count: int = 3):
	piece(world,parent,at+Vector3(0,.21,0),Vector3(1.05,.36,.64),tint,"brick")
	for i in range(count):
		var point := at+Vector3((i-(count-1)*.5)*.3,.47,0)
		world.ball(point,Vector3(.43,.42,.42),Color("#587e58").lightened(i*.065),parent)

func neighborhood_house(world: Node3D, at: Vector3, variant: int):
	var home := Node3D.new()
	world.add_child(home)
	home.position = at
	var wall: Color = WALLS[variant%WALLS.size()]
	var roof: Color = ROOFS[variant%ROOFS.size()]
	var design := variant%4
	var height := 3.55 if design==2 else (2.65 if design==3 else 2.94)
	piece(world,home,Vector3(0,.14,0),Vector3(6.15,.27,5.5),PAVING,"brick")
	piece(world,home,Vector3(0,height*.5,0),Vector3(5.98,height,5.36),wall,"brick" if design==0 else "siding")
	if design==3:
		piece(world,home,Vector3(0,height+.18,0),Vector3(6.39,.36,5.93),roof,"roof")
		piece(world,home,Vector3(-1.38,height+.49,-.16),Vector3(3.17,.58,4.89),wall.lightened(.11),"siding")
		piece(world,home,Vector3(-1.38,height+.82,-.16),Vector3(3.44,.16,5.10),roof,"roof")
	else:
		var peak := 1.52 if design==2 else 1.20
		gable(world,home,Vector3(0,height+.38,0),Vector3(6.55,peak,5.95),roof)
		if design==1:
			var dormer := gable(world,home,Vector3(-1.23,height+.67,1.58),Vector3(2.51,.92,2.46),roof.lightened(.11))
			dormer.rotation.y = PI*.5
		if design==0:
			piece(world,home,Vector3(1.88,height+.67,-.92),Vector3(.55,1.42,.63),wall.darkened(.22),"brick")
			piece(world,home,Vector3(1.88,height+1.4,-.92),Vector3(.76,.17,.84),TRIM)
		if design==2:
			piece(world,home,Vector3(0,2.94,2.72),Vector3(5.98,.13,.17),TRIM)
			for x in [-1.95,1.95]:
				window(world,home,Vector3(x,2.59,2.73),Vector2(.64,.62))
	door(world,home,Vector3(0,1.08,2.74),roof.darkened(.15))
	var back := Node3D.new()
	home.add_child(back)
	back.rotation.y = PI
	for x in [-1.90,1.90]:
		window(world,home,Vector3(x,1.57,2.74),Vector2(1.27 if design==3 else 1.08,.91))
		window(world,back,Vector3(x,1.56,2.76),Vector2(1.0,.86))
		piece(world,home,Vector3(x*.93,.24,2.75),Vector3(1.28,.15,.29),TRIM.darkened(.13))
		if design!=2: planter(world,home,Vector3(x,0,3.03),wall.darkened(.28))
	var deck := 3.06 if design==1 else 1.92
	piece(world,home,Vector3(0,.08,3.17),Vector3(deck,.15,.84),PAVING)
	piece(world,home,Vector3(0,2.26,3.11),Vector3(deck+.12,.15,.89),roof,"roof")
	if design==1:
		for x in [-1.34,1.34]:
			piece(world,home,Vector3(x,1.13,3.43),Vector3(.16,2.08,.16),TRIM)

func storefronts(world: Node3D):
	var gas := storefront(world,Vector3(-8,0,15),Color("#b27556"),Color("#863d32"),"TOM’S FUEL","GAS • COFFEE")
	var laundry := storefront(world,Vector3(7,0,15),Color("#8caaa3"),Color("#2d6064"),"NEON LAUNDRY","WASH • DRY • FOLD")
	piece(world,gas,Vector3(0,.08,4.58),Vector3(6.98,.14,2.56),PAVING,"concrete")
	fuel_canopy = Node3D.new()
	gas.add_child(fuel_canopy)
	piece(world,fuel_canopy,Vector3(0,3.51,4.76),Vector3(7.18,.27,3.65),Color("#854234"),"roof")
	piece(world,fuel_canopy,Vector3(0,3.36,4.76),Vector3(7.03,.12,3.52),TRIM)
	piece(world,fuel_canopy,Vector3(0,3.66,6.6),Vector3(7.14,.48,.13),Color("#854234"))
	paint_sign(fuel_canopy,"TOM’S FUEL",Vector3(0,3.68,6.681),34,TRIM)
	for x in [-2.97,2.97]:
		piece(world,gas,Vector3(x,1.70,5.71),Vector3(.25,3.27,.25),Color("#6d5c4d"))
	for x in [-1.97,1.97]:
		piece(world,gas,Vector3(x,.76,4.64),Vector3(.66,1.47,.59),Color("#9f5d47"))
		piece(world,gas,Vector3(x,1.64,4.64),Vector3(.74,.36,.65),TRIM)
		piece(world,gas,Vector3(x,1.25,4.96),Vector3(.43,.33,.045),INK)
		piece(world,gas,Vector3(x+.34,.82,4.67),Vector3(.084,.93,.13),INK)
	for x in [-2.9,2.9]:
		planter(world,laundry,Vector3(x,0,3.06),Color("#818d7d"))
	piece(world,laundry,Vector3(-2.1,.42,3.31),Vector3(1.53,.14,.43),Color("#987960"))
	for x in [-2.63,-1.55]:
		piece(world,laundry,Vector3(x,.23,3.31),Vector3(.13,.41,.28),INK)
	for i in range(8):
		var x := -3.02+i*.86
		var cloth := Color("#487c7e") if i%2==0 else TRIM
		var awning := piece(world,laundry,Vector3(x,2.59,2.96),Vector3(.87,.13,1.14),cloth)
		awning.rotation.x = .17
		piece(world,laundry,Vector3(x,2.46,3.51),Vector3(.86,.24,.08),cloth)
	for parent in [gas,laundry]:
		var rear := Node3D.new()
		parent.add_child(rear)
		rear.rotation.y = PI
		for x in [-2.45,2.45]:
			window(world,rear,Vector3(x,1.71,2.38),Vector2(1.63,1.15))

func storefront(world: Node3D, at: Vector3, wall: Color, accent: Color, name_text: String, service: String) -> Node3D:
	var parent := Node3D.new()
	world.add_child(parent)
	parent.position = at
	piece(world,parent,Vector3(0,1.72,0),Vector3(7.77,3.44,4.61),wall,"brick")
	piece(world,parent,Vector3(0,3.57,0),Vector3(8.2,.34,4.98),accent.darkened(.21),"roof")
	piece(world,parent,Vector3(0,3.78,0),Vector3(8.06,.12,4.86),accent.lightened(.24))
	piece(world,parent,Vector3(0,3.07,2.35),Vector3(7.67,.65,.16),accent)
	piece(world,parent,Vector3(0,.25,2.34),Vector3(7.77,.47,.13),wall.darkened(.24),"brick")
	piece(world,parent,Vector3(0,.061,3.14),Vector3(8.45,.12,1.7),PAVING,"concrete")
	door(world,parent,Vector3(0,1.04,2.40),accent.darkened(.21))
	for x in [-2.19,2.19]:
		window(world,parent,Vector3(x,1.54,2.37),Vector2(1.86,1.5))
	paint_sign(parent,name_text,Vector3(0,3.08,2.45),51,TRIM)
	paint_sign(parent,name_text,Vector3(0,3.24,-2.48),42,TRIM,-1.0)
	piece(world,parent,Vector3(0,3.23,-2.342),Vector3(6.8,.59,.20),accent)
	paint_sign(parent,service,Vector3(0,2.58,2.43),26,INK)
	return parent

func starter_yard(world: Node3D):
	var yard := Node3D.new()
	world.add_child(yard)
	var hole: Vector3 = world.EscapePod.HOLE
	var rim: Vector2 = world.EscapePod.OPENING+Vector2.ONE*.32
	var lawn := Color("#7b935c")
	var north := hole.z-rim.y
	var south := hole.z+rim.y
	var west := hole.x-rim.x
	var east := hole.x+rim.x
	# Keep the original cutout in the terrain open during the crash intro.
	piece(world,yard,Vector3(0,.014,(north-18.38)*.5),Vector3(23.8,.06,north+18.38),lawn,"earth")
	piece(world,yard,Vector3(0,.014,(south-.78)*.5),Vector3(23.8,.06,-.78-south),lawn,"earth")
	piece(world,yard,Vector3((west-11.9)*.5,.014,hole.z),Vector3(west+11.9,.06,rim.y*2.0),lawn,"earth")
	piece(world,yard,Vector3((east+11.9)*.5,.014,hole.z),Vector3(11.9-east,.06,rim.y*2.0),lawn,"earth")
	var border_points := PackedVector3Array()
	for side in [-1.0,1.0]:
		for j in range(12):
			border_points.append(Vector3(side*10.9,.08,-2.6-j*.93))
		planter(world,yard,Vector3(side*3.1,0,-1.55),Color("#8f7455"))
	world.repeated_road_boxes(border_points,Vector3(.68,.14,.53),Color("#a09677"))
	for i in range(7):
		var x := -6.0+i*1.92
		planter(world,yard,Vector3(x,0,-17.5),Color("#7e7460"),2)
	for x in [-5.6,4.4]:
		piece(world,yard,Vector3(x,.43,-10.75),Vector3(1.55,.16,.61),Color("#97775c"))
		for leg in [-.54,.54]:
			piece(world,yard,Vector3(x+leg,.23,-10.75),Vector3(.14,.45,.50),Color("#66584d"))
