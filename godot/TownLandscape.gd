extends RefCounted

const RuinsSurface := preload("res://RuinsSurface.gd")
const Water := preload("res://TownWater.gdshader")
const OuterAreas := preload("res://OuterAreas.gd")
const MEADOW := Color("#738759")
const HIGHLAND := Color("#777b5c")
const WOOD := Color("#536c53")
const MARSH := Color("#596f59")
const VERGE := Color("#9e936c")
const TRACK := Color("#b5a27c")
const BANK_TRAIL_HALF_WIDTH := .73

var water_surfaces: Array[ShaderMaterial] = []
var last_light := 1.0
var land_texture: ImageTexture
var land_texture_extent := Vector2.ZERO
var land_material: StandardMaterial3D
var base_land_image: Image
var season_textures: Dictionary = {}
var last_season := -1

func terrain_texture(width: float, depth: float) -> ImageTexture:
	var extent := Vector2(width,depth)
	if land_texture_extent==extent and land_texture!=null: return land_texture
	var clouds := FastNoiseLite.new()
	clouds.seed = 8921
	clouds.frequency = .039
	var details := FastNoiseLite.new()
	details.seed = 9602
	details.frequency = .51
	var tile := Image.create(384,288,false,Image.FORMAT_RGB8)
	for y in range(tile.get_height()):
		var z := lerpf(-depth,depth,float(y)/float(tile.get_height()-1))
		for x in range(tile.get_width()):
			var px := lerpf(-width,width,float(x)/float(tile.get_width()-1))
			var wind := clouds.get_noise_2d(px,z)
			var grain := details.get_noise_2d(px,z)
			var woods := smoothstep(50.0,125.0,z+13.0*wind)*smoothstep(54.0,153.0,absf(px))
			var bog := smoothstep(60.0,134.0,px+14.0*wind)*smoothstep(64.0,130.0,-z)
			var ridge := smoothstep(70.0,152.0,-z+13.0*wind)*(1.0-smoothstep(34.0,86.0,absf(px)))
			var bank := 1.0-smoothstep(4.0,10.4,absf(z+27.0-sin(px*.065)*2))
			var grass := MEADOW.lerp(WOOD,woods*.83).lerp(MARSH,bog*.95).lerp(HIGHLAND,ridge*.79)
			grass = grass.lerp(VERGE,bank*.72)
			var ruins := RuinsSurface.AREA
			var rough_ground := smoothstep(0.0,8.0,minf(minf(px-ruins.position.x,ruins.end.x-px),
				minf(z-ruins.position.y,ruins.end.y-z))+2.6*wind)
			grass = grass.lerp(Color("#5b5f47").lerp(Color("#83745b"),smoothstep(-.39,.46,wind+.4*grain)),rough_ground)
			var light := wind*.065+grain*.037
			tile.set_pixel(x,y,Color(grass.r+light,grass.g+light,grass.b+light))
	tile.generate_mipmaps()
	base_land_image = tile
	season_textures.clear()
	last_season = -1
	land_texture = ImageTexture.create_from_image(tile)
	land_texture_extent = extent
	return land_texture

func set_season(season: int):
	if season==last_season: return
	last_season = season
	if season==0:
		land_material.albedo_texture = land_texture
		return
	if not season_textures.has(season):
		var image := base_land_image.duplicate() as Image
		var tint: Color = [Color.WHITE,Color("#b1a06a"),Color("#bb8d57"),Color("#dce6e2")][season]
		var amount: float = [0.0,.20,.53,.76][season]
		for y in range(image.get_height()):
			for x in range(image.get_width()):
				image.set_pixel(x,y,image.get_pixel(x,y).lerp(tint,amount))
		image.generate_mipmaps()
		season_textures[season] = ImageTexture.create_from_image(image)
	land_material.albedo_texture = season_textures[season]

func paint_water(mesh: MeshInstance3D, shape: Vector4, marsh: bool = false, river: bool = false):
	var material := ShaderMaterial.new()
	material.shader = Water
	material.set_shader_parameter("center",Vector2(shape.x,shape.y))
	material.set_shader_parameter("radius",Vector2(shape.z,shape.w))
	material.set_shader_parameter("river",river)
	material.set_shader_parameter("shallows",Color("#769388") if marsh else Color("#87b0a2"))
	material.set_shader_parameter("deep",Color("#466465") if marsh else Color("#367182"))
	mesh.material_override = material
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	water_surfaces.append(material)

func light_water(amount: float):
	if absf(amount-last_light)<.012: return
	last_light = amount
	for material in water_surfaces:
		material.set_shader_parameter("day_light",amount)

func walk(world: Node3D, points: PackedVector3Array, width: float, y: float = .076):
	world.town_strip(points,width+.33,y-.016,VERGE)
	var path: MeshInstance3D = world.town_strip(points,width,y,TRACK)
	path.material_override = world.district_art.surface("earth",TRACK)
	path.material_override.cull_mode = BaseMaterial3D.CULL_DISABLED

func roadside_walk(world: Node3D, road: Curve3D, offset: float):
	var path := PackedVector3Array()
	var stations := ceili(road.get_baked_length()/1.9)
	for i in range(stations+1):
		var distance := road.get_baked_length()*float(i)/float(stations)
		var p := road.sample_baked(distance)
		var before := road.sample_baked(maxf(0,distance-.5))
		var after := road.sample_baked(minf(road.get_baked_length(),distance+.5))
		var heading := (after-before).normalized()
		path.append(p+Vector3(-heading.z,0,heading.x)*offset)
	walk(world,path,.83,.069)

func bank_trail_point(world: Node3D, x: float, bank: float) -> Vector3:
	# Swing onto the bridge approach beyond the ends of its guardrails.
	var bridge_gap: float = world.bridge_distance(x)
	var bridge_apron := 1.91*(1.0-smoothstep(3.6,9.5,bridge_gap))
	var distance := 5.0+.13*sin(x*.097)+bridge_apron
	return Vector3(x,0,world.river_z(x)+bank*distance)

func stitch_town(world: Node3D):
	for i in [0,1,2,3]:
		roadside_walk(world,world.outer_areas.access_roads[i],4.5 if i==0 or i==2 else -4.5)
	for bank in [-1.0,1.0]:
		var path := PackedVector3Array()
		for x in range(-203,162):
			path.append(bank_trail_point(world,x,bank))
		walk(world,path,BANK_TRAIL_HALF_WIDTH,.069)
		for bridge in [-197.0,-145.0,-53.0,60.0,145.0]:
			var landing := bank_trail_point(world,bridge,bank)
			var stripes := PackedVector3Array()
			for i in range(7):
				stripes.append(landing+Vector3(-2.07+i*.69,.201,0))
			world.repeated_road_boxes(stripes,Vector3(.27,.016,1.35),Color("#e5dcbe"),true)
	walk(world,OuterAreas.smooth_walk([Vector3(-88,0,1.8),Vector3(-89,0,-12),bank_trail_point(world,-89.0,1.0)]),.68)
	walk(world,OuterAreas.smooth_walk([bank_trail_point(world,88.0,1.0),Vector3(91,0,-13),Vector3(91,0,-8),Vector3(92,0,1.6)]),.72)
	walk(world,OuterAreas.smooth_walk([Vector3(-88,0,7.9),Vector3(-89,0,17),Vector3(-83,0,23),Vector3(-77,0,28)]),.87)
	walk(world,OuterAreas.smooth_walk([Vector3(76,0,49),Vector3(80,0,64),Vector3(77,0,74),Vector3(72,0,76)]),.9)
	for p in [bank_trail_point(world,-68.0,1.0)+Vector3(0,0,1.15),bank_trail_point(world,29.0,-1.0)+Vector3(0,0,-1.15),Vector3(-120,0,-62),Vector3(133,0,-78),Vector3(74,0,70),Vector3(-149,0,74)]:
		path_marker(world,p)
	var patches: Array[Vector3] = []
	for bank in [-1.0,1.0]:
		for x in range(-159,160,3):
			if world.bridge_distance(x)<6 or world.fishing_clearance(Vector3(x,0,world.river_z(x))): continue
			patches.append(Vector3(x,0,world.river_z(x)+bank*3.92))
	add_rushes(world,patches)

func path_marker(world: Node3D, at: Vector3):
	world.box(at+Vector3(0,.49,0),Vector3(.16,.98,.16),Color("#6b5c4a"))
	world.box(at+Vector3(0,1.01,0),Vector3(.33,.19,.28),Color("#47716c"))
	world.box(at+Vector3(0,1.02,.156),Vector3(.21,.08,.027),Color("#e7d5a7"))

func add_rushes(world: Node3D, sites: Array[Vector3]):
	if sites.is_empty(): return
	var blade := PrismMesh.new()
	blade.size = Vector3(.18,.75,.055)
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.mesh = blade
	batch.instance_count = sites.size()*4
	var rng := RandomNumberGenerator.new()
	rng.seed = 1374
	for i in range(batch.instance_count):
		var p := sites[floori(i/4.0)]
		var height := rng.randf_range(.41,.94)
		var axis := Basis.from_euler(Vector3(rng.randf_range(-.3,.3),rng.randf()*TAU,rng.randf_range(-.3,.3)))
		batch.set_instance_transform(i,Transform3D(axis.scaled(Vector3(1.05,height,1)),p+Vector3(rng.randf_range(-.57,.57),height*.32,rng.randf_range(-.31,.31))))
		batch.set_instance_color(i,Color("#55734c").lerp(Color("#99a56c"),rng.randf()))
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = .95
	var reeds := MultiMeshInstance3D.new()
	reeds.multimesh = batch
	reeds.material_override = material
	reeds.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(reeds)
