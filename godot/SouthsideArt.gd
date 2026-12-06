extends RefCounted

const WorldExpansion := preload("res://WorldExpansion.gd")

const ROOM_TINTS := ["#827461","#886080","#7f8a76","#627d83","#b87754",
	"#634d78","#898070","#608179","#627b86","#87745d"]
const ROOM_SIGNS := ["UNIT KEY DESK","SAL’S RETURNS","CLAIM TICKETS","UNCLAIMED PARCELS","PIE & COFFEE",
	"LATE SET","BELL’S APARTMENT","REPAIR BENCH","WASH & FOLD","SCRAP SCALE"]

static func street(world: Node3D, curve: Curve3D):
	var points := curve.get_baked_points()
	world.town_strip(points,3.25,.112,Color("#a28f7d"))
	var asphalt: MeshInstance3D = world.town_strip(points,2.55,.176,Color("#55505b"))
	asphalt.material_override = world.district_art.surface("asphalt",Color("#55505b"))
	var horizontal := PackedVector3Array()
	var vertical := PackedVector3Array()
	for distance in range(4,int(curve.get_baked_length())-3,4):
		var point := curve.sample_baked(distance)
		var forward := curve.sample_baked(distance+.5)-point
		if absf(forward.x)>absf(forward.z):
			horizontal.append(point+Vector3.UP*.184)
		else:
			vertical.append(point+Vector3.UP*.184)
	world.repeated_road_boxes(horizontal,Vector3(1.15,.012,.085),Color("#c7aa79"),true)
	world.repeated_road_boxes(vertical,Vector3(.085,.012,1.15),Color("#c7aa79"),true)

static func facade(world: Node3D, door: Vector3, variant: int, title: String):
	var art: RefCounted = world.district_art
	var building := Node3D.new()
	world.add_child(building)
	var dimensions: Vector3 = [Vector3(11,2.95,7.0),Vector3(9.2,4.8,8.0),
		Vector3(10.6,7.5,8.7),Vector3(10.8,3.85,8.8),Vector3(8.9,4.8,6.6),Vector3(6.3,2.9,5.2)][variant]
	var primary := Color(ROOM_TINTS[variant+4])
	var trim := primary.darkened(.33)
	var half_front := dimensions.z*.5
	building.position = door-Vector3(0,0,half_front+.36)
	var shell := dimensions
	if variant in [0,3,5]: shell.x *= .72
	art.piece(world,building,Vector3(0,dimensions.y*.5,0),shell,primary,"brick" if variant in [1,2,4] else "siding")
	if variant in [0,3,5]:
		for direction in [-1,1]:
			var wing := Vector3(dimensions.x*.24,dimensions.y*.79,dimensions.z*.78)
			var at := Vector3(direction*dimensions.x*.37,wing.y*.5,-.37)
			art.piece(world,building,at,wing,primary.darkened(.13),"siding")
			art.piece(world,building,at+Vector3.UP*(wing.y*.5+.09),Vector3(wing.x+.32,.19,wing.z+.29),trim,"roof")
	if variant in [1,3,5]:
		art.gable(world,building,Vector3(0,dimensions.y+.39,0),Vector3(shell.x+.49,1.22,dimensions.z+.45),trim)
	else:
		art.piece(world,building,Vector3(0,dimensions.y+.13,0),Vector3(shell.x+.55,.31,dimensions.z+.45),trim,"roof")
	if variant in [1,2,4]:
		var height := dimensions.y
		var glass := Color("#949575") if variant==2 else primary.lightened(.24)
		for x in [-2.4,2.4]:
			art.piece(world,building,Vector3(x,height+.42,-.72),Vector3(2.91,.8,3.19),trim,"brick")
			art.gable(world,building,Vector3(x,height+1.00,-.72),Vector3(3.10,1.13,3.48),trim)
			art.window(world,building,Vector3(x,height+.56,.90),Vector2(1.20,.55),glass)
		art.piece(world,building,Vector3(shell.x*.37,height+1.20,-1.45),Vector3(.67,2.36,.66),trim,"brick")
		art.piece(world,building,Vector3(shell.x*.37,height+2.39,-1.45),Vector3(.83,.21,.81),Color("#5d534c"))
	if variant==2:
		for level in range(1,3):
			var y := 1.15+level*2.05
			for x in [-3.6,-1.2,1.2,3.6]:
				art.window(world,building,Vector3(x,y,half_front+.08),Vector2(.95,1.33))
			art.piece(world,building,Vector3(-2.4,y-.77,half_front+.45),Vector3(3.32,.15,.95),trim)
			for x in [-3.9,-2.9,-1.9,-.9]:
				art.piece(world,building,Vector3(x,y-.37,half_front+.89),Vector3(.09,.69,.09),trim)
	elif variant==3:
		for x in [-2.55,2.55]:
			art.piece(world,building,Vector3(x,1.18,half_front+.07),Vector3(1.9,2.18,.18),trim,"siding")
			for stripe in range(5):
				art.piece(world,building,Vector3(x,.36+stripe*.43,half_front+.17),Vector3(1.82,.07,.07),primary.lightened(.17))
	else:
		for x in [-2.25,2.25]:
			art.window(world,building,Vector3(x,1.51,half_front+.07),Vector2(1.58,.94))
	art.door(world,building,Vector3(0,1.1,half_front+.07),trim)
	art.piece(world,building,Vector3(0,.06,half_front+.58),Vector3(2.45,.12,1.13),Color("#948675"),"concrete")
	if variant in [0,1,4]:
		for i in range(8):
			var stripe: MeshInstance3D = art.piece(world,building,Vector3((i-3.5)*.63,2.52,half_front+.51),
				Vector3(.635,.15,1.20),primary.lightened(.25) if i%2==0 else trim)
			stripe.rotation.x = .16
	var sign_y := 2.83 if variant==0 else 3.08 if variant!=5 else 2.67
	art.piece(world,building,Vector3(0,sign_y,half_front+.10),Vector3(minf(shell.x,6.4),.49,.15),trim)
	art.paint_sign(building,title,Vector3(0,sign_y,half_front+.20),37,Color("#ffd4ad") if variant==1 else Color("#f2dfb7"))

static func yards(world: Node3D):
	var art: RefCounted = world.district_art
	var yard: MeshInstance3D = world.box((Vector3(-232,.054,118)+WorldExpansion.SOUTHSIDE_SHIFT),Vector3(10,.12,8.3),Color("#8a7e70"))
	yard.material_override = art.surface("concrete",Color("#8a7e70"))
	for pos in [(Vector3(-235,0,117)+WorldExpansion.SOUTHSIDE_SHIFT),(Vector3(-230,0,116)+WorldExpansion.SOUTHSIDE_SHIFT),(Vector3(-219,0,139)+WorldExpansion.SOUTHSIDE_SHIFT),(Vector3(-184,0,142)+WorldExpansion.SOUTHSIDE_SHIFT),(Vector3(-166,0,160)+WorldExpansion.SOUTHSIDE_SHIFT)]:
		world.box(pos+Vector3.UP*.46,Vector3(1.49,.91,.83),Color("#4e6763"))
		world.box(pos+Vector3.UP*.97,Vector3(1.61,.15,.91),Color("#343f43"))
		world.register_world_solid(Rect2(Vector2(pos.x-.75,pos.z-.42),Vector2(1.5,.84)),false)
	# The scrap stacks, damaged siding, and utility lines use shared meshes/materials.
	for i in range(5):
		var pos := (Vector3(-234.8+i*1.15,.21,118.4)+WorldExpansion.SOUTHSIDE_SHIFT)
		world.box(pos,Vector3(.91,.42,.69),Color("#82766d") if i%2==0 else Color("#9c725c"))
		world.box(pos+Vector3(.12,.35,.04),Vector3(.82,.34,.68),Color("#6f7679"))
	for pos in [(Vector3(-238,0,111)+WorldExpansion.SOUTHSIDE_SHIFT),(Vector3(-238,0,137)+WorldExpansion.SOUTHSIDE_SHIFT),(Vector3(-238,0,162)+WorldExpansion.SOUTHSIDE_SHIFT),(Vector3(-200,0,145)+WorldExpansion.SOUTHSIDE_SHIFT),(Vector3(-171,0,145)+WorldExpansion.SOUTHSIDE_SHIFT)]:
		world.community_lamp(pos)
		world.box(pos+Vector3(0,3.37,0),Vector3(1.25,.10,.14),Color("#51494b"))
	for z in [124.0,149.5]:
		world.box((Vector3(-238,3.34,z)+WorldExpansion.SOUTHSIDE_SHIFT),Vector3(.037,.037,26),Color("#51494b"))
	for i in range(3):
		var x := -226.4+i*.65
		world.box((Vector3(x,.027,143)+WorldExpansion.SOUTHSIDE_SHIFT),Vector3(.47,.022,1.13),Color("#746e6b"))
	world.destination_sign("SCRAP & SALVAGE",(Vector3(-232,1.8,118.5)+WorldExpansion.SOUTHSIDE_SHIFT),33)
	world.destination_sign("BELL COURT",(Vector3(-218,2.01,151)+WorldExpansion.SOUTHSIDE_SHIFT),34)

static func decorate(world: Node3D, room: Node3D, style: int):
	var tint := Color(ROOM_TINTS[style])
	var dark := tint.darkened(.34)
	var steel := Color("#7d9097")
	if style in [0,2,3,6]:
		for i in range(3):
			var x := (i-1)*2.76
			world.room_piece(room,Vector3(x,.74,-3.36),Vector3(1.9,1.48,.70),dark)
			world.room_piece(room,Vector3(x,1.31,-2.98),Vector3(1.94,.08,.10),tint.lightened(.25))
			for j in range(2):
				var color := Color("#b38c69") if style!=6 else Color("#767471")
				world.room_piece(room,Vector3(x-.46+j*.78,1.69,-3.29),Vector3(.63,.39,.54),color)
	elif style in [1,7,8,9]:
		for x in [-3.45,3.45]:
			for z in [-2.73,.36]:
				world.room_piece(room,Vector3(x,.56,z),Vector3(1.25,1.1,.94),steel if style==8 else dark)
				world.room_piece(room,Vector3(x,.70,z+.49),Vector3(.75,.57,.08),Color("#3b4b58"))
				world.room_piece(room,Vector3(x,1.13,z),Vector3(1.28,.07,1.01),tint.lightened(.31))
	else:
		for x in [-3.45,3.45]:
			for z in [-1.15,1.28]:
				world.room_piece(room,Vector3(x,.27,z+.62),Vector3(1.52,.53,.41),tint)
				world.room_piece(room,Vector3(x,.54,z),Vector3(1.09,.13,.72),Color("#e4c5a0") if style==4 else dark)
		if style==5:
			world.room_piece(room,Vector3(0,.15,-3.20),Vector3(6.1,.30,1.47),dark)
			for x in [-2.3,2.3]:
				world.room_piece(room,Vector3(x,1.24,-3.37),Vector3(.64,1.24,.48),Color("#343141"))
	world.room_piece(room,Vector3(0,.49,-1.87),Vector3(3.44,.97,.78),dark)
	world.room_piece(room,Vector3(0,1.01,-1.87),Vector3(3.58,.11,.89),tint.lightened(.32))
	world.fishing_shop_sign(room,ROOM_SIGNS[style],Vector3(0,2.2,-3.79))
	if style==6: return
	var staff := Node3D.new()
	room.add_child(staff)
	staff.position = Vector3(.55,0,-2.86)
	world.build_cozy_person(staff,tint,null,"worker",style)
	world.shop_life.add_clerk(world.business_rooms.size(),staff)

static func walk(site: int, at: Vector3, step: Vector3) -> Vector3:
	var walls: Array[Rect2] = [Rect2(-1.91,-2.44,3.82,1.11)]
	if site in [1,3,4,7]:
		walls.append(Rect2(-4.5,-3.6,9.0,.75))
	else:
		var rows := [-1.15,1.28] if site in [5,6] else [-2.73,.36]
		for x in [-3.45,3.45]:
			for z in rows:
				walls.append(Rect2(x-.86,z-.60,1.72,1.5))
	for move in [Vector3(step.x,0,0),Vector3(0,0,step.z)]:
		var next: Vector3 = at+move
		if not walls.any(func(wall: Rect2): return wall.has_point(Vector2(next.x,next.z))):
			at = next
	return at
