extends RefCounted

const WorldExpansion := preload("res://WorldExpansion.gd")

const DROP_LINE := -195.0
const AREA := Rect2(-64,DROP_LINE,128,105)
const TERRAIN := Rect2(-165,-214,234,125)
const WEST_TRAIL := [Vector3(-132,0,-149),Vector3(-120,0,-147),Vector3(-105,0,-145),
	Vector3(-91,0,-140),Vector3(-77,0,-139),Vector3(-60,0,-132),Vector3(-40,0,-121),TRAIL[2]]
const ROCK_RIBS := [
	Vector4(-46,-181,17.5,26),Vector4(-39,-174,12,18),Vector4(-52,-161,15,9),
	Vector4(-38,-190,12,10),Vector4(57,-180,10,21),Vector4(54,-160,8,7),
	Vector4(-88,-188,15,19),Vector4(-109,-189,13,8),Vector4(-128,-186,14,9),
]
const FORMER_LOOKOUT := Rect2(-24,-166,48,25)
const RAIL := Rect2(-14.25,DROP_LINE+4.03,28.5,.64)
const LOOKOUT := Vector3(0,0,-181)
const HOST := Vector3(-7,0,-177)
const TRAIL := [Vector3(-17,0,-75),Vector3(-17,0,-92),Vector3(-21,0,-106),Vector3(-15,0,-121),Vector3(4,0,-137),Vector3(11,0,-152),Vector3(-3,0,-167),LOOKOUT]
const BUS_PLATFORM := Vector3(-30,0,-92.76)
const STOP_WALK := [Vector3(-14,0,-54.96),Vector3(-18.5,0,-55.05),Vector3(-20,0,-60),Vector3(-19.5,0,-69),TRAIL[0]]
const BUS_TRAIL := [BUS_PLATFORM+Vector3(0,0,1.5),Vector3(-26.3,0,-91.8),Vector3(-25.4,0,-95.2),TRAIL[1]]
const EAST_TRAIL := [LOOKOUT,Vector3(25,0,-177),Vector3(39,0,-162),Vector3(29,0,-147),Vector3(40,0,-134),Vector3(48,0,-121),
	Vector3(64,0,-115),Vector3(70,0,-102),Vector3(74,0,-96),Vector3(89,0,-88),Vector3(101,0,-89),Vector3(117,0,-88.7),Vector3(150,0,-90),Vector3(138,0,-90)+WorldExpansion.EASTBANK_SHIFT]
const LIGHTNING_MARKS := [Vector3(27,0,-177.8), Vector3(39.8,0,-181.8), Vector3(45,0,-186.5)]
const LIGHTNING_PATH := [Vector3(22,0,-177.8), LIGHTNING_MARKS[0], Vector3(33,0,-179),
	LIGHTNING_MARKS[1], Vector3(43.6,0,-184.0), LIGHTNING_MARKS[2]]
const LEAVE_TIME := 100.5
const PICNICS := [Vector3(-5,0,-180.5),Vector3(-3.4,0,-181.5),Vector3(6,0,-180.5),Vector3(7.65,0,-181.3)]
var world: Node3D
var wildlife := preload("res://CliffWildlife.gd").new()
var visitors: Array[Node3D] = []
var departure_steps: Array[int] = []
var visitor_day := -1

static func height(p: Vector3) -> float:
	if not TERRAIN.has_point(Vector2(p.x,p.z)): return 0.0
	var shoulders := 1.0-smoothstep(36.0+4.1*sin(p.z*.19),64.0,absf(p.x))
	var foothills := 94.0+4.0*cos(p.x*.09)+2.1*sin(p.x*.22)
	var rise := smoothstep(foothills,173.0,-p.z)
	var terraces := (sin(p.x*.12+p.z*.18)*.63+cos(p.x*.28)*.29)*(1.0-smoothstep(169.0,178.0,-p.z))
	var plateau := (17.7+terraces)*shoulders*rise if p.z>=DROP_LINE else 0.0
	var foothill := Vector2((p.x+94.0)/71.0,(p.z+177.0)/36.0).length()
	var woodland := (1.0-smoothstep(.0,1.0,foothill))*(5.9+1.5*sin(p.x*.15-p.z*.07))
	var falls := Vector2((p.x+116.0)/22.0,(p.z+181.0)/19.0).length()
	var bedrock := maxf(woodland,(1.0-smoothstep(.06,1.0,falls))*14.0)
	var ridges := 0.0
	for rib: Vector4 in ROCK_RIBS:
		if absf(p.x-rib.x)>rib.z or absf(p.z-rib.y)>rib.z*.84: continue
		var slope := Vector2((p.x-rib.x)/rib.z,(p.z-rib.y)/(rib.z*.82)).length()
		var grain := 1.0+.16*sin(p.x*.72+p.z*.42)+.09*cos(p.x*.42-p.z*.91)
		var fade := smoothstep(DROP_LINE,DROP_LINE+4.0,p.z) if absf(p.x)<64.0 else 1.0
		ridges = maxf(ridges,rib.w*maxf(0.0,1.0-slope*grain)*fade)
	return maxf(plateau,bedrock)+ridges

static func on_ground(p: Vector3) -> Vector3:
	return Vector3(p.x,height(p),p.z)

static func crossed_ledge(from: Vector3, to: Vector3) -> bool:
	return from.z>DROP_LINE and to.z<=DROP_LINE and absf(to.x)<55.0 and height(from)>3.0

static func walkable(from: Vector3, to: Vector3) -> bool:
	if crossed_ledge(from,to): return true
	if RAIL.has_point(Vector2(to.x,to.z)) and not RAIL.has_point(Vector2(from.x,from.z)): return false
	var step := Vector2(to.x-from.x,to.z-from.z).length()
	return step<=.00001 or absf(height(from)-height(to)) <= step*.9

static func frame_terrain(world: Node3D):
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for x in range(-165,69,2):
		for z in range(-215,-89,2):
			var corners := [Vector3(x,0,z),Vector3(x+2,0,z),Vector3(x+2,0,z+2),Vector3(x,0,z+2)]
			var ridge_edge := x>=-63 and z<DROP_LINE and z+2>=DROP_LINE
			if ridge_edge or corners.all(func(point): return height(point)<.025): continue
			for j in [0,1,2,0,2,3]:
				var site: Vector3 = corners[j]
				var y := height(site)
				var dx := (height(site+Vector3.RIGHT)-height(site+Vector3.LEFT))*.5
				var dz := (height(site+Vector3.BACK)-height(site+Vector3.FORWARD))*.5
				var slope := Vector2(dx,dz).length()
				var bed := sin(y*1.32+site.x*.19+site.z*.17)
				var stone := maxf(smoothstep(.46,1.08,slope),smoothstep(18.1,24.0,y))
				surface.set_color(Color(stone,.5+.34*bed,0,1))
				surface.set_uv(Vector2(site.x/(2*WorldExpansion.HALF_WIDTH)+.5,site.z/(2*WorldExpansion.HALF_DEPTH)+.5))
				surface.set_normal(Vector3(-dx,1,-dz).normalized())
				surface.add_vertex(Vector3(site.x,y-.067,site.z))
	surface.index()
	var mesh: MeshInstance3D = world.mesh_at(surface.commit(),Vector3.ZERO,Color.WHITE)
	mesh.material_override = world.landscape.ridge_ground_material()
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func build_face(world: Node3D):
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for x in range(-64,64,2):
		for layer in range(4):
			for corner in [Vector2i(x,layer),Vector2i(x+2,layer),Vector2i(x+2,layer+1),
					Vector2i(x,layer),Vector2i(x+2,layer+1),Vector2i(x,layer+1)]:
				var crest := on_ground(Vector3(corner.x,0,DROP_LINE))
				var fraction := float(corner.y)/4.0
				var spread := maxf(0.0,1.0-absf(crest.x)/64.0)
				var bedding := sin(crest.x*.53+fraction*7.0)*spread
				crest.z -= fraction*spread*(2.8+bedding)
				crest.y = lerpf(crest.y-.075,-10.0,fraction)
				surface.set_color(Color("#5a6059").lerp(Color("#969388"),.22+fraction*.22+bedding*.17))
				surface.add_vertex(crest)
	surface.generate_normals()
	var face: MeshInstance3D = world.mesh_at(surface.commit(),Vector3.ZERO,Color.WHITE)
	face.material_override.vertex_color_use_as_albedo = true
	face.material_override.cull_mode = BaseMaterial3D.CULL_DISABLED

static func build_northern_shelf(world: Node3D):
	var shelf := SurfaceTool.new()
	shelf.begin(Mesh.PRIMITIVE_TRIANGLES)
	for x in range(-85,85,5):
		for point in [Vector2(x,0),Vector2(x+5,0),Vector2(x+5,1),Vector2(x,0),Vector2(x+5,1),Vector2(x,1)]:
			var coast_x: float = point.x
			var coast_z := -232.0+5.0*cos(coast_x*.062)
			var y := -7.8+4.0*smoothstep(34.0,83.0,absf(coast_x))
			shelf.set_color(Color("#6d7e56").lerp(Color("#919e68"),.5+.33*sin(coast_x*.79)))
			shelf.add_vertex(Vector3(coast_x,y,lerpf(DROP_LINE+3.0,coast_z,point.y)))
	shelf.generate_normals()
	var coast: MeshInstance3D = world.mesh_at(shelf.commit(),Vector3.ZERO,Color.WHITE)
	coast.material_override.vertex_color_use_as_albedo = true
	coast.material_override.cull_mode = BaseMaterial3D.CULL_DISABLED
	coast.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func build_ridge_woodland(world: Node3D):
	var trails := [trail_curve(TRAIL),trail_curve(EAST_TRAIL),trail_curve(WEST_TRAIL)]
	var sites: Array[Vector3] = []
	var sizes: Array[float] = []
	for i in range(340):
		var site := Vector3(-155.0+fmod(i*13.77,217.0),0,-205.0+fmod(i*9.13,83.0))
		if site.x<-147 or (site.x>-61 and site.z<DROP_LINE+1.5): continue
		if site.distance_to(LOOKOUT)<16 or site.distance_to(Vector3(-116,0,-173))<9.0: continue
		if trails.any(func(trail): return trail.get_closest_point(site).distance_squared_to(site)<19.0): continue
		var grounded := on_ground(site)
		if grounded.y>22.0 or not walkable(site,site+Vector3(.6,0,.6)): continue
		if grounded.y<.35: continue
		sites.append(grounded)
		sizes.append(1.16+.86*absf(sin(i*1.284)))
	world.build_tree_grove(sites,sizes,true,1.44)

static func trail_curve(trail: Array) -> Curve3D:
	var route := Curve3D.new()
	route.bake_interval = .38
	for i in range(trail.size()):
		var here: Vector3 = trail[i]
		var before: Vector3 = trail[maxi(0,i-1)]
		var after: Vector3 = trail[mini(trail.size()-1,i+1)]
		var heading := (after-before).normalized()
		route.add_point(here,-heading*here.distance_to(before)*.28,heading*here.distance_to(after)*.28)
	return route

static func trace_trail(world: Node3D, trail: Array, width: float, tint: Color):
	world.town_strip(trail_curve(trail).get_baked_points(),width,.18,tint,height)

static func build(world: Node3D):
	build_northern_shelf(world)
	frame_terrain(world)
	build_face(world)
	build_ridge_woodland(world)
	trace_trail(world,STOP_WALK,1.12,Color("#b39b77"))
	trace_trail(world,BUS_TRAIL,1.02,Color("#b39b77"))
	trace_trail(world,TRAIL,1.84,Color("#b39b77"))
	trace_trail(world,WEST_TRAIL,1.23,Color("#bca17b"))
	trace_trail(world,EAST_TRAIL,1.42,Color("#b39b77"))
	trace_trail(world,LIGHTNING_PATH,1.05,Color("#918d73"))
	var deck := on_ground(LOOKOUT)+Vector3(0,0,-2.4)
	world.box(deck+Vector3.UP*.12,Vector3(12,.24,7.4),Color("#a28965"))
	var planks := PackedVector3Array()
	for i in range(13): planks.append(deck+Vector3(-5.5+i*.91,.248,0))
	world.repeated_road_boxes(planks,Vector3(.043,.018,7.32),Color("#766047"))
	for x in [-5.1,5.1]:
		for z in [-3.0,3.0]:
			world.box(deck+Vector3(x,1.6,z),Vector3(.27,3.2,.27),Color("#7d6048"))
	world.district_art.gable(world,world,deck+Vector3.UP*3.25,Vector3(12.4,1.65,7.9),Color("#555f54"))
	world.destination_sign("PINEWATCH FALLS ←",on_ground(WEST_TRAIL[4])+Vector3.UP*1.5,33)
	world.destination_sign("NORTHSIDE CLIFFS",Vector3(-17,2.75,-78),51)
	world.destination_sign("CLIFFS FOOTPATH",Vector3(-18.6,1.78,-60.5),33)
	world.destination_sign("LOOKOUT TRAIL →",on_ground(BUS_PLATFORM+Vector3(4.9,0,-2.3))+Vector3(0,1.32,0),32)
	world.destination_sign("EASTBANK TRAIL →",on_ground(Vector3(18,0,-178))+Vector3(0,1.72,0),34)
	world.destination_sign("← CLIFFS FOOTPATH",Vector3(115,1.52,-88.7),34)
	var rim := Color("#536264")
	var posts := PackedVector3Array()
	for x in range(-14,15,2):
		posts.append(on_ground(Vector3(x,0,-190.65))+Vector3(0,.63,0))
	world.repeated_road_boxes(posts,Vector3(.13,1.26,.13),rim)
	world.box(on_ground(Vector3(0,0,-190.65))+Vector3(0,1.14,0),Vector3(28.18,.10,.11),rim)
	world.box(on_ground(Vector3(0,0,-190.65))+Vector3(0,.59,0),Vector3(28.18,.095,.10),rim)
	for x in [-20.5,20.5]:
		build_drop_sign(world,on_ground(Vector3(x,0,-190.20)))
	for x in [-10.0,-.6,10.0]:
		var bench := on_ground(Vector3(x,0,-184.1))
		world.box(bench+Vector3(0,.40,0),Vector3(2.7,.18,.73),Color("#967052"))
		world.box(bench+Vector3(0,.74,-.35),Vector3(2.7,.43,.14),Color("#967052"))
		for side in [-.92,.92]:
			world.box(bench+Vector3(side,.21,0),Vector3(.15,.42,.57),rim)
	for site in [Vector3(-12.5,0,-149),Vector3(12.5,0,-148),Vector3(-21,0,-116),Vector3(-6,0,-133)]:
		world.community_lamp(on_ground(site))
	for i in range(18):
		var site := Vector3(-44+i*5.2,0,-121.0-19.0*sin(i*2.0))
		if absf(site.x)<23.0 or site.x>22.0: continue
		world.imported_prop("tree-oak-dark",on_ground(site),3.1+float(i%3)*.5,world)
		world.ball(on_ground(site+Vector3(1.5,0,3))+Vector3(0,.25,0),Vector3(1.8,.85,1.25),Color("#747970"))
	for site in [Vector3(-43,0,-119),Vector3(-31,0,-151),Vector3(-40,0,-180),Vector3(39,0,-113),Vector3(50,0,-151),Vector3(47,0,-183)]:
		for i in range(4):
			var boulder: Vector3 = site+Vector3(sin(i*2.5)*3.6,0,cos(i*2.5)*2.7)
			var scale_factor := 1.25+absf(sin(boulder.x))*.9
			world.ball(on_ground(boulder)+Vector3(0,.235,0),Vector3(1.7,.76,1.14)*scale_factor,Color("#738074"))
	for x in [-5.0,7.0]:
		var picnic := on_ground(Vector3(x,0,-181.8))
		world.box(picnic+Vector3(0,.092,0),Vector3(2.15,.06,1.65),Color("#bf766d"))
		world.box(picnic+Vector3(.45,.22,.35),Vector3(.53,.28,.38),Color("#ab8054"))
	build_trail_rest(world,Vector3(-25,0,-119),"SWITCHBACK REST")
	build_trail_rest(world,Vector3(7,0,-145),"VALLEY VIEW")
	build_trail_rest(world,Vector3(41,0,-156),"EAST RIDGE")
	world.destination_sign("WILDLIFE CROSSING",on_ground(Vector3(-13,0,-110))+Vector3(0,1.37,0),30)

static func build_trail_rest(world: Node3D, at: Vector3, title: String):
	var pad := on_ground(at)
	var timber := Color("#906e55")
	var building: MeshInstance3D = world.box(pad+Vector3(0,.10,0),Vector3(3.25,.26,2.55),timber.lightened(.15))
	building.material_override = world.district_art.surface("plank",timber.lightened(.16))
	world.box(pad+Vector3(0,.56,-.78),Vector3(2.54,.21,.71),timber)
	world.box(pad+Vector3(0,.84,-1.04),Vector3(2.53,.43,.13),timber)
	for x in [-1.29,1.29]:
		world.box(pad+Vector3(x,.52,-1.09),Vector3(.19,1.04,.19),Color("#796155"))
	world.destination_sign(title,pad+Vector3(0,1.59,-.88),31)

static func build_drop_sign(world: Node3D, at: Vector3):
	var sign := Node3D.new()
	sign.name = "CliffWarningSign"
	world.add_child(sign)
	sign.position = at
	sign.rotation.y = .26
	for offset in [-.83,.83]:
		world.room_piece(sign,Vector3(offset,.68,0),Vector3(.12,1.36,.13),Color("#544331"))
	var rim: MeshInstance3D = world.room_piece(sign,Vector3(0,1.45,0),Vector3(2.40,.85,.15),Color("#68442a"))
	var face: MeshInstance3D = world.room_piece(sign,Vector3(0,1.45,.085),Vector3(2.27,.72,.05),Color("#e5b558"))
	for panel in [rim,face]:
		panel.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var text := Label3D.new()
	text.text = "DANGER\nSTEEP DROP"
	text.font_size = 42
	text.pixel_size = .008
	text.modulate = Color("#392519")
	text.outline_size = 0
	text.position = Vector3(0,1.45,.118)
	sign.add_child(text)

func setup(game: Node3D):
	world = game
	wildlife.setup(game)
	visitors.append(visitor("Kit",HOST,Color("#9f6b79")))
	for i in range(PICNICS.size()):
		visitors.append(visitor(["Jules","Rin","Avery","Basil"][i],PICNICS[i],[Color("#766c91"),Color("#b28b59"),Color("#58877e"),Color("#7987ab")][i]))
	reset()

func visitor(title: String, site: Vector3, tint: Color) -> Node3D:
	var person := Node3D.new()
	world.add_child(person)
	world.build_cozy_person(person,tint)
	person.position = on_ground(site)
	var nameplate := Label3D.new()
	person.add_child(nameplate)
	nameplate.text = title
	nameplate.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	nameplate.pixel_size = .009
	nameplate.position.y = 1.94
	return person

func updates(delta: float):
	if visitor_day!=world.day: reset_visitors()
	if world.day_time>=LEAVE_TIME:
		for i in range(visitors.size()):
			var person := visitors[i]
			if not person.visible: continue
			var step := departure_steps[i]
			var trail_point: Vector3 = TRAIL[step]
			trail_point.x += (float(i)-2.0)*.58
			if world.walk_npc(person,on_ground(trail_point),delta,3.6):
				if step==0:
					person.hide()
				else:
					departure_steps[i] -= 1
			person.position.y = height(person.position)

func reset():
	reset_visitors()
	if world.night_patrol_active():
		for guest in visitors: guest.hide()

func reset_visitors():
	visitor_day = world.day
	departure_steps.resize(visitors.size())
	for i in range(visitors.size()):
		var site: Vector3 = HOST if i==0 else PICNICS[i-1]
		visitors[i].position = on_ground(site)
		visitors[i].rotation.y = .95 if i%2==1 else -1.55
		visitors[i].show()
		departure_steps[i] = TRAIL.size()-2
