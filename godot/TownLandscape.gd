extends RefCounted

const WorldExpansion := preload("res://WorldExpansion.gd")
const Water := preload("res://TownWater.gdshader")
const Ground := preload("res://TownGround.gdshader")
const OuterAreas := preload("res://OuterAreas.gd")
const VERGE := Color("#9e936c")
const TRACK := Color("#b5a27c")
const BANK_TRAIL_HALF_WIDTH := .73
const LAND_TEXTURES := ["spring", "summer", "autumn", "winter"]

var water_surfaces: Array[ShaderMaterial] = []
var last_light := 1.0
var land_material: ShaderMaterial
var quarry_material: ShaderMaterial
var ridge_material: ShaderMaterial
var season_textures: Dictionary = {}
var last_season := -1

# The map's seasonal color maps are baked for its fixed dimensions.
func terrain_texture(season: int = 0) -> Texture2D:
	if not season_textures.has(season):
		season_textures[season] = load("res://terrain/%s.png" % LAND_TEXTURES[season])
	return season_textures[season]

func build_ground_material() -> ShaderMaterial:
	land_material = ShaderMaterial.new()
	land_material.shader = Ground
	set_season(0)
	return land_material

func ridge_ground_material() -> ShaderMaterial:
	ridge_material = land_material.duplicate()
	ridge_material.set_shader_parameter("rocky_ridge",true)
	return ridge_material

func set_season(season: int):
	if season == last_season: return
	last_season = season
	apply_ground_palette(land_material,season)
	if quarry_material: apply_ground_palette(quarry_material,season)
	if ridge_material: apply_ground_palette(ridge_material,season)

func apply_ground_palette(material: ShaderMaterial, season: int):
	var meadows := [Color("#82a74a"),Color("#80994b"),Color("#a48e54"),Color("#dbe0cf")]
	var woodlands := [Color("#4b7139"),Color("#526838"),Color("#836043"),Color("#a5b6a4")]
	var marshes := [Color("#687c53"),Color("#66714b"),Color("#857d55"),Color("#a9beb4")]
	material.set_shader_parameter("season_texture",terrain_texture(season))
	material.set_shader_parameter("meadow",meadows[season])
	material.set_shader_parameter("woods",woodlands[season])
	material.set_shader_parameter("marsh",marshes[season])

func paint_water(mesh: MeshInstance3D, shape: Vector4, marsh: bool = false, channel: int = -1, maple: bool = false):
	var material := ShaderMaterial.new()
	material.shader = Water
	material.set_shader_parameter("center",Vector2(shape.x,shape.y))
	material.set_shader_parameter("radius",Vector2(shape.z,shape.w))
	material.set_shader_parameter("channel",channel)
	material.set_shader_parameter("maple",maple)
	material.set_shader_parameter("marsh",marsh)
	material.set_shader_parameter("shallows",Color("#758a6f") if marsh else (Color("#8bddcc") if maple else Color("#76c7c6")))
	material.set_shader_parameter("deep",Color("#364d4d") if marsh else (Color("#156e92") if maple else Color("#2387a3")))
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
		for x in range(-286,291):
			path.append(bank_trail_point(world,x,bank))
		walk(world,path,BANK_TRAIL_HALF_WIDTH,.069)
		for bridge in world.BRIDGES:
			var landing := bank_trail_point(world,bridge,bank)
			var stripes := PackedVector3Array()
			for i in range(7):
				stripes.append(landing+Vector3(-2.07+i*.69,.201,0))
			world.repeated_road_boxes(stripes,Vector3(.27,.016,1.35),Color("#e5dcbe"),true)
	walk(world,OuterAreas.smooth_walk([Vector3(-88,0,1.8),Vector3(-89,0,-12),bank_trail_point(world,-89.0,1.0)]),.68)
	walk(world,OuterAreas.smooth_walk([bank_trail_point(world,88.0,1.0),Vector3(91,0,-13),Vector3(91,0,-8),Vector3(92,0,1.6)]),.72)
	walk(world,OuterAreas.smooth_walk([Vector3(-88,0,7.9),Vector3(-89,0,17),Vector3(-83,0,23),Vector3(-77,0,28)]),.87)
	for p in [bank_trail_point(world,-68.0,1.0)+Vector3(0,0,1.15),bank_trail_point(world,29.0,-1.0)+Vector3(0,0,-1.15),Vector3(-120,0,-62),Vector3(133,0,-78),Vector3(-149,0,74)]:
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
