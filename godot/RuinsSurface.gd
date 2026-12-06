extends RefCounted

const WorldExpansion := preload("res://WorldExpansion.gd")

const AREA := Rect2(-155+WorldExpansion.RUINS_SHIFT.x,-194+WorldExpansion.RUINS_SHIFT.z,89,56)
const ENTRANCE := (Vector3(-143,0,-181)+WorldExpansion.RUINS_SHIFT)
const DRAIN := (Vector3(-71,0,-159)+WorldExpansion.RUINS_SHIFT)
const EXCAVATION := (Vector3(-74,0,-185)+WorldExpansion.RUINS_SHIFT)
const RECOVERY := (Vector3(-116,0,-138)+WorldExpansion.RUINS_SHIFT)
const AMPHITHEATRE_CENTER := Vector3(-79,0,130)
const ARCADE_STONE := Color("#a69b78")
const STONE := Color("#7a7867")
const MOSS := Color("#4a5838")
const TERRACE := Rect2(-119+WorldExpansion.RUINS_SHIFT.x,-192+WorldExpansion.RUINS_SHIFT.z,14,15)
const TERRACE_HEIGHT := 2.6

var game: Node3D
var rng := RandomNumberGenerator.new()
var batches := {}

static func height(at: Vector3) -> float:
	if not TERRACE.has_point(Vector2(at.x,at.z)): return 0.0
	return TERRACE_HEIGHT*clampf((-at.z+WorldExpansion.RUINS_SHIFT.z-177.0)/7.0,0.0,1.0)

func build(world: Node3D):
	game = world
	rng.seed = 934761
	arch((Vector3(-116,0,-142)+WorldExpansion.RUINS_SHIFT),3.0,3.8)
	arch((Vector3(-143,0,-177)+WorldExpansion.RUINS_SHIFT),3.7,5.0)
	arch((Vector3(-72,0,-177)+WorldExpansion.RUINS_SHIFT),2.3,2.8)
	# Stepped sanctuary with an open nave and a collapsed east aisle.
	wall((Vector3(-152,0,-189)+WorldExpansion.RUINS_SHIFT),(Vector3(-152,0,-176)+WorldExpansion.RUINS_SHIFT),4.5)
	wall((Vector3(-152,0,-190)+WorldExpansion.RUINS_SHIFT),(Vector3(-135,0,-190)+WorldExpansion.RUINS_SHIFT),5.8)
	wall((Vector3(-135,0,-187)+WorldExpansion.RUINS_SHIFT),(Vector3(-135,0,-181)+WorldExpansion.RUINS_SHIFT),3.7)
	wall((Vector3(-152,0,-176)+WorldExpansion.RUINS_SHIFT),(Vector3(-147,0,-176)+WorldExpansion.RUINS_SHIFT),2.5)
	wall((Vector3(-139,0,-176)+WorldExpansion.RUINS_SHIFT),(Vector3(-134,0,-176)+WorldExpansion.RUINS_SHIFT),2.0)
	for x in [-149.0,-138.0]:
		for z in [-179.4,-184.5,-188.0]:
			column((Vector3(x,0,z)+WorldExpansion.RUINS_SHIFT),rng.randf_range(2.5,6.0))
	for z in range(-189,-178,2):
		piece((Vector3(-143,.03,z)+WorldExpansion.RUINS_SHIFT),Vector3(5.8,.12,1.72),STONE.darkened(.19))

	# Fallen aqueduct, pockets of rubble and crumbled rooms off both main routes.
	wall((Vector3(-151,0,-166)+WorldExpansion.RUINS_SHIFT),(Vector3(-143,0,-166)+WorldExpansion.RUINS_SHIFT),3.4)
	wall((Vector3(-146,0,-154)+WorldExpansion.RUINS_SHIFT),(Vector3(-146,0,-144)+WorldExpansion.RUINS_SHIFT),2.6)
	wall((Vector3(-145,0,-144)+WorldExpansion.RUINS_SHIFT),(Vector3(-136,0,-144)+WorldExpansion.RUINS_SHIFT),2.2)
	wall((Vector3(-139,0,-161)+WorldExpansion.RUINS_SHIFT),(Vector3(-132,0,-161)+WorldExpansion.RUINS_SHIFT),3.5)
	wall((Vector3(-126,0,-186)+WorldExpansion.RUINS_SHIFT),(Vector3(-123,0,-176)+WorldExpansion.RUINS_SHIFT),3.2)
	wall((Vector3(-124,0,-182)+WorldExpansion.RUINS_SHIFT),(Vector3(-119,0,-182)+WorldExpansion.RUINS_SHIFT),2.7)
	wall((Vector3(-103,0,-190)+WorldExpansion.RUINS_SHIFT),(Vector3(-89,0,-190)+WorldExpansion.RUINS_SHIFT),4.2)
	wall((Vector3(-99,0,-181)+WorldExpansion.RUINS_SHIFT),(Vector3(-99,0,-169)+WorldExpansion.RUINS_SHIFT),4.6)
	wall((Vector3(-89,0,-187)+WorldExpansion.RUINS_SHIFT),(Vector3(-89,0,-178)+WorldExpansion.RUINS_SHIFT),3.2)
	wall((Vector3(-86,0,-174)+WorldExpansion.RUINS_SHIFT),(Vector3(-77,0,-174)+WorldExpansion.RUINS_SHIFT),3.1)
	wall((Vector3(-70,0,-153)+WorldExpansion.RUINS_SHIFT),(Vector3(-70,0,-144)+WorldExpansion.RUINS_SHIFT),3.7)
	wall((Vector3(-97,0,-142)+WorldExpansion.RUINS_SHIFT),(Vector3(-88,0,-142)+WorldExpansion.RUINS_SHIFT),3.5)
	arch((Vector3(-97,0,-175)+WorldExpansion.RUINS_SHIFT),2.2,2.9)
	arch((Vector3(-87,0,-185)+WorldExpansion.RUINS_SHIFT),2.2,3.4)
	for x in range(-117,-105,3):
		column((Vector3(x,TERRACE_HEIGHT,-190.8)+WorldExpansion.RUINS_SHIFT),rng.randf_range(1.7,4.4))
	for step in range(14):
		var z := -177.25-step*.5
		var y := height((Vector3(-112,0,z)+WorldExpansion.RUINS_SHIFT))
		piece((Vector3(-112,y*.5-.04,z)+WorldExpansion.RUINS_SHIFT),Vector3(14,y+.09,.51),STONE)
	piece((Vector3(-112,1.28,-189)+WorldExpansion.RUINS_SHIFT),Vector3(14,2.64,6),STONE)
	for x in [-118.45,-105.55]:
		piece((Vector3(x,2.93,-188)+WorldExpansion.RUINS_SHIFT),Vector3(.86,.65,7.8),STONE.darkened(.19))
		block((Vector3(x,0,-188)+WorldExpansion.RUINS_SHIFT),Vector2(.86,7.8))
	game.destination_sign("FALLEN LOOKOUT",(Vector3(-111,3.3,-190)+WorldExpansion.RUINS_SHIFT),34)
	hatch(ENTRANCE,Color("#b2aa6d"))
	hatch(DRAIN,Color("#648884"))
	hatch(EXCAVATION,Color("#c5885d"))
	for j in range(4):
		piece(EXCAVATION+Vector3(-4+j*1.65,.32,-3.0),Vector3(1.25,.65,1.0),Color("#6e5943"))
	for side in [-1.0,1.0]:
		var post := EXCAVATION+Vector3(side*2.8,0,1.7)
		piece(post+Vector3.UP*.65,Vector3(.15,1.3,.15),Color("#766449"))
	piece(EXCAVATION+Vector3(0,1.07,1.7),Vector3(5.6,.24,.13),Color("#ad7950"))
	game.destination_sign("GRAYWATER SURVEY",EXCAVATION+Vector3(0,1.55,1.84),26)
	for route in [
		[(Vector3(-116,0,-138)+WorldExpansion.RUINS_SHIFT),(Vector3(-124,0,-144)+WorldExpansion.RUINS_SHIFT),(Vector3(-134,0,-150)+WorldExpansion.RUINS_SHIFT),(Vector3(-142,0,-157)+WorldExpansion.RUINS_SHIFT),(Vector3(-142,0,-178)+WorldExpansion.RUINS_SHIFT)],
		[(Vector3(-144,0,-177)+WorldExpansion.RUINS_SHIFT),(Vector3(-131,0,-172)+WorldExpansion.RUINS_SHIFT),(Vector3(-120,0,-172)+WorldExpansion.RUINS_SHIFT),(Vector3(-112,0,-176)+WorldExpansion.RUINS_SHIFT)],
		[(Vector3(-116,0,-144)+WorldExpansion.RUINS_SHIFT),(Vector3(-110,0,-152)+WorldExpansion.RUINS_SHIFT),(Vector3(-103,0,-159)+WorldExpansion.RUINS_SHIFT),(Vector3(-91,0,-161)+WorldExpansion.RUINS_SHIFT),(Vector3(-82,0,-159)+WorldExpansion.RUINS_SHIFT)],
		[(Vector3(-82,0,-158)+WorldExpansion.RUINS_SHIFT),(Vector3(-73,0,-166)+WorldExpansion.RUINS_SHIFT),(Vector3(-73,0,-181)+WorldExpansion.RUINS_SHIFT),EXCAVATION],
	]:
		breadcrumbs(route)
	for i in range(110):
		var at := Vector3(rng.randf_range(-153.9,-67.3),0,rng.randf_range(-192.7,-139.2))+WorldExpansion.RUINS_SHIFT
		if height(at)>.01: continue
		var center := Vector2(at.x,at.z)
		if not game.world_blocked(at,Vector3.INF) and i%4==0 and not Rect2(-147+WorldExpansion.RUINS_SHIFT.x,-188+WorldExpansion.RUINS_SHIFT.z,9,17).has_point(center):
			game.imported_prop("tree-oak-dark",at,rng.randf_range(3.6,6.8),game)
		else:
			var size := rng.randf_range(.28,1.3)
			piece(at+Vector3.UP*.13,Vector3(size,.24,size*.68),MOSS if i%3==0 else STONE, rng.randf()*TAU)
	build_amphitheatre()
	build_north_amphitheatre()
	flush_batches()

func build_amphitheatre():
	var center := Vector3(-136,0,192)
	# Broken rings surround the old rooms. The three openings align with the exploration paths.
	for ring in range(3):
		var radius := Vector2(26.0+ring*3.1,14.0+ring*2.35)
		for i in range(48):
			var angle := TAU*float(i)/48.0
			if i in [0,1,2,11,12,13,14,22,23,24,25,32,33,34,39,40,41,42]: continue
			var at := center+Vector3(cos(angle)*radius.x,0,sin(angle)*radius.y)
			if height(at)>.10 or game.world_blocked(at,Vector3.INF): continue
			if at.distance_to(ENTRANCE)<5.5 or at.distance_to(EXCAVATION)<5.5 or at.distance_to(DRAIN)<5.5: continue
			var tangent := Vector3(-sin(angle)*radius.x,0,cos(angle)*radius.y)
			var yaw := atan2(-tangent.z,tangent.x)
			var thickness := .23+ring*.13
			piece(at+Vector3.UP*(thickness*.25),Vector3(tangent.length()*TAU/48.0+.11,thickness,1.75),
				STONE.lightened(.18 if (i+ring)%3==0 else .08),yaw)
			if ring!=2 or i%3!=0: continue
			var column_height := 2.35+2.4*absf(sin(i*1.8))
			piece(at+Vector3.UP*(column_height*.5),Vector3(.83,column_height,.82),STONE,yaw)
			block(at,Vector2(.83,.82))

	# Tall fragments define the amphitheatre silhouette, with gaps at the existing approaches.
	for fragment in [[3,6],[16,19],[26,29],[43,46]]:
		for i in range(fragment[0],fragment[1]+1):
			var angle := TAU*float(i)/48.0
			var at := center+Vector3(cos(angle)*33.4,0,sin(angle)*19.7)
			if game.world_blocked(at,Vector3.INF): continue
			var yaw := atan2(-cos(angle)*19.7,-sin(angle)*33.4)
			var height := 1.4+.53*float(i%3)
			piece(at+Vector3.UP*height*.5,Vector3(3.0,height,1.24),STONE,yaw)
			piece(at+Vector3.UP*(height+.09),Vector3(3.06,.21,1.31),MOSS.lightened(.16),yaw)
			block(at,Vector2(1.10,1.10))
			for stone in range(3):
				var rubble := at+Vector3(sin(stone*3.15+i)*2.2,.19,cos(stone*2.1+i)*1.95)
				piece(rubble,Vector3(1.08,.37,.78),STONE.lightened(.17),angle+stone*.4)

func build_north_amphitheatre():
	var center := AMPHITHEATRE_CENTER
	var pale := ARCADE_STONE.lightened(.13)
	var deep := ARCADE_STONE.darkened(.30)
	var grass := MOSS.lightened(.12)
	for i in range(28):
		var a := TAU*float(i)/28.0
		var at := center+Vector3(cos(a)*30.0,0,sin(a)*26.0)
		var tangent := Vector3(-sin(a)*30.0,0,cos(a)*26.0).normalized()
		var yaw := atan2(-tangent.z,tangent.x)
		var inward := (center-at).normalized()
		# Gates interrupt the arc at the lookout walk, the undercroft and the east approach.
		if i in [0,1,6,7,8,13,14,20,21,22,26,27]: continue
		var columns := [at-tangent*2.68,at+tangent*2.68]
		var spring := 4.25+.72*float(i%3)
		for pier: Vector3 in columns:
			block(pier,Vector2(1.45,1.45))
			for row in range(6):
				piece(pier+Vector3.UP*(row+.50)*spring/6.0,Vector3(1.42,spring/6.0-.025,1.44),pale if row%3==0 else ARCADE_STONE,yaw)
			piece(pier+Vector3.UP*.23,Vector3(1.82,.46,1.78),deep,yaw)
			piece(pier+Vector3.UP*(spring+.13),Vector3(1.57,.25,1.62),pale,yaw)
			if i%2==0:
				for row in range(3):
					piece(pier-inward*.75+Vector3.UP*(.55+row*.69),Vector3(.54,.83,.24),grass,yaw+row*.2)
		if i%4!=2:
			for stone in range(9):
				var angle := PI*(float(stone)+.5)/9.0
				var top := at+tangent*(cos(angle)*2.66)+Vector3.UP*(spring+sin(angle)*2.54)
				piece(top,Vector3(.88,.94,1.44),pale if stone==4 else ARCADE_STONE,yaw,angle-PI*.5)
		if i in [11,12,15,16,17,18,19]:
			for row in range(7):
				var wall_height := row*.95+.46
				var wall_at := at+Vector3.UP*wall_height-inward*1.61
				var variation := .40 if row%2==0 else 0.0
				for side in [-1,1]:
					piece(wall_at+tangent*(side*(1.53+variation*.3)),Vector3(3.05-variation,.92,1.25),
						deep if (row+i)%3==0 else ARCADE_STONE,yaw)
			block(at-inward*1.61,Vector2(2.0,2.0))
		if i in [3,4,10,16,17,18,24,25]:
			for tier in range(3):
				var seat := at+inward*(2.1+tier*1.3)
				piece(seat+Vector3.UP*(1.40-tier*.43)*.5,Vector3(5.6,1.40-tier*.43,1.40),deep if tier==0 else ARCADE_STONE,yaw)
		for rubble in range(4):
			var debris := at-inward*(.9+rubble*.45)+tangent*sin(i*2.1+rubble)*1.8
			piece(debris+Vector3.UP*.21,Vector3(1.08,.42,.78),grass if rubble==2 else deep,yaw+rubble*.62)
	# A collapsed stage forms a low focal point in the courtyard.
	for row in range(3):
		piece(Vector3(-72.5,.12+row*.12,131.5-row*.68),Vector3(8.6-row*.9,.24+row*.24,1.05),ARCADE_STONE)
	for i in range(7):
		var at := Vector3(-76.8+i*1.37,.23,-.21+130.2+sin(i*1.81)*.63)
		piece(at,Vector3(1.06,.45,1.04),deep,.35*i)
	for site in [Vector3(-110,0,115),Vector3(-105,0,147),Vector3(-101,0,158),Vector3(-62,0,152),Vector3(-54,0,143)]:
		var sizes: Array[float] = [1.48,1.73]
		var trees: Array[Vector3] = [site,site+Vector3(1.65,0,2.33)]
		game.build_tree_grove(trees,sizes,false,.92)

func hatch(at: Vector3, tint: Color):
	piece(at+Vector3.UP*.08,Vector3(2.35,.16,2.02),STONE.darkened(.25))
	piece(at+Vector3.UP*.18,Vector3(1.58,.08,1.38),tint.darkened(.56))
	for z in [-.47,0.0,.47]:
		piece(at+Vector3(0,.24,z),Vector3(1.64,.07,.11),tint)

func breadcrumbs(route: Array):
	for i in range(1,route.size()):
		var start: Vector3 = route[i-1]
		var finish: Vector3 = route[i]
		var steps := maxi(1,int(start.distance_to(finish)/1.7))
		for j in range(steps):
			if rng.randf()<.29: continue
			var at := start.lerp(finish,float(j)/steps)+Vector3(rng.randf_range(-.82,.82),.018,rng.randf_range(-.52,.52))
			piece(at,Vector3(rng.randf_range(.65,1.51),.09,.68),STONE.darkened(.16),rng.randf()*TAU)

func arch(at: Vector3, half_span: float, spring: float):
	for side in [-1.0,1.0]:
		column(at+Vector3(side*half_span,0,0),spring)
	for i in range(13):
		var angle := PI*float(i)/12.0
		piece(at+Vector3(cos(angle)*half_span,spring+sin(angle)*half_span*.63,0),
			Vector3(half_span*.36,.74,1.19),STONE.lightened(.10),0.0,angle-PI*.5)

func column(at: Vector3, h: float):
	var rows := ceili(h/.66)
	for i in range(rows):
		var tint := STONE.lightened(.08) if i%3==0 else STONE
		piece(at+Vector3(0,(i+.5)*h/rows,0),Vector3(1.12,h/rows-.025,1.12),tint,rng.randf_range(-.08,.08))
	block(at,Vector2(1.16,1.16))

func wall(start: Vector3, finish: Vector3, h: float):
	var heading := finish-start
	var count := ceili(heading.length()/1.65)
	var length := heading.length()/count
	var angle := atan2(-heading.z,heading.x)
	for i in range(count):
		var at := start.lerp(finish,(i+.5)/count)
		var rows := maxi(2,roundi((h-rng.randf_range(0.0,1.65))/.62))
		for row in range(rows):
			var tint := STONE.lightened(.09) if (i+row)%3==0 else STONE
			piece(at+Vector3.UP*(row*.62+.3),Vector3(length-.045,.60,1.10),tint,angle)
		if i%3==0:
			for v in range(rows-1):
				var offset := heading.normalized()*sin(v*.79)*.23
				piece(at+offset+Vector3(.10,v*.58+.52,.63),Vector3(.32,.70,.26),MOSS,.16)
		var width := Vector2(absf(heading.x),absf(heading.z))/count+Vector2(.92,.92)
		block(at,width)

func block(at: Vector3, dimensions: Vector2):
	game.register_world_solid(Rect2(Vector2(at.x,at.z)-dimensions*.5,dimensions),true)

func piece(at: Vector3, size: Vector3, tint: Color, yaw: float = 0.0, tilt: float = 0.0):
	var key := [Vector2i(floori(at.x/23.0),floori(at.z/23.0)),tint]
	if not batches.has(key): batches[key] = []
	var basis := Basis(Vector3.UP,yaw)*Basis(Vector3.BACK,tilt)*Basis.from_scale(size)
	batches[key].append(Transform3D(basis,at))

func flush_batches():
	var mesh := BoxMesh.new()
	for key in batches:
		var transforms: Array = batches[key]
		var instances := MultiMesh.new()
		instances.transform_format = MultiMesh.TRANSFORM_3D
		instances.mesh = mesh
		instances.instance_count = transforms.size()
		for i in range(transforms.size()):
			instances.set_instance_transform(i,transforms[i])
		var geometry := MultiMeshInstance3D.new()
		geometry.multimesh = instances
		geometry.material_override = game.district_art.surface("stone",key[1])
		geometry.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		game.add_child(geometry)
	batches.clear()
