extends RefCounted

const WorldExpansion := preload("res://WorldExpansion.gd")

const Art := preload("res://SouthsideArt.gd")
const Stories := preload("res://SouthsideStories.gd")
const Motion := preload("res://ResidentMotion.gd")
const FIRST_VENUE := 28
const EXTRA_NAMES := ["Southside Diner","The Low Lantern","Bell Court Apartments","Underpass Workshop","Larry’s Laundry","Southside Scrapyard"]
const EXTRA_DOORS := [(Vector3(-202,0,104.9)+WorldExpansion.SOUTHSIDE_SHIFT),(Vector3(-228,0,137)+WorldExpansion.SOUTHSIDE_SHIFT),(Vector3(-224,0,159)+WorldExpansion.SOUTHSIDE_SHIFT),
	(Vector3(-177,0,154)+WorldExpansion.SOUTHSIDE_SHIFT),(Vector3(-199,0,148)+WorldExpansion.SOUTHSIDE_SHIFT),(Vector3(-232.3,0,125)+WorldExpansion.SOUTHSIDE_SHIFT)]
const RANKS := ["Outsider","Familiar Face","Trusted Associate","Inner Circle","Southside Legend"]
const SITE_NAMES := ["Southside Scrapyard","Backlot Storage","No Refunds","Lost Property","Return to Sender",
	"Southside Diner","The Low Lantern","Bell Court Apartments","Underpass Workshop","Larry’s Laundry","Swap stalls"]
const DARK := 94.0
# One route per resident: morning, afternoon, evening, night. The actor’s home is the last stop.
const ROUTINES := [[10,3,5,7],[4,2,10,5],[0,5,10,7],[9,1,8,6]]
const JOB_POSES := [Motion.Pose.BROWSE,Motion.Pose.WORK,Motion.Pose.WORK,Motion.Pose.READ,
	Motion.Pose.WORK,Motion.Pose.EAT,Motion.Pose.LAUGH,Motion.Pose.REST,Motion.Pose.REPAIR,
	Motion.Pose.WORK,Motion.Pose.BROWSE]
const CHAT := [
	"I can tell the year of a coat by how many pockets it’s lost. I trade at the swap stalls.",
	"If a receipt has two prices, I honor the one written in ink. Ask me about the radio.",
	"I watch what people throw away. A loose heel is worth a second look.",
	"Larry wants to know who can keep a promise. You’ll find me near the laundry in the morning.",
]
const POLICE_EVENTS := [0,18]
static func reward_limit() -> int:
	return 1<<Stories.QUESTS.size()
const LOT_STOCK := ["a sealed box of stationery","copper parts","an alien contact pin","wrapped spare laces"]


const OFFSET := Vector3(-202,0,12)+WorldExpansion.SOUTHSIDE_SHIFT
const OLD_AREA := Rect2(-44,73,121,105)
const AREA := Rect2(OLD_AREA.position+Vector2(OFFSET.x,OFFSET.z),OLD_AREA.size)
const ENTER := Vector3(-145,0,52)
const POLICE_START := Vector3(-145,0,24)
const PREVIOUS_AREA := Rect2(OLD_AREA.position+Vector2(-166,0),OLD_AREA.size)
const PREVIOUS_SHIFT := Vector3(-36,0,12)+WorldExpansion.SOUTHSIDE_SHIFT
const BAY := Vector3(42,0,94)+OFFSET
const FOUNDRY_CHART := (Vector3(-157,0,99.4)+WorldExpansion.SOUTHSIDE_SHIFT)
const WALKWAY := Vector3(36,0,95.8)+OFFSET
const MEMBER_SPOTS := [Vector3(22,0,102)+OFFSET,Vector3(29,0,99.2)+OFFSET,Vector3(20,0,94.5)+OFFSET,Vector3(13,0,101)+OFFSET]
const NAMES := ["Mona Two-Coats","Sal the Receipt","No-Shoes Nico","Vinny Velvet"]
const SWAP_STALL := Vector3(39,0,150)+OFFSET
const WICK_STAND := SWAP_STALL+Vector3(0,0,2.05)
const DELIVERY_BAY := (Vector3(-149.5,0,170)+WorldExpansion.SOUTHSIDE_SHIFT)
const LOADING_CRATE := (Vector3(-152.5,0,169.0)+WorldExpansion.SOUTHSIDE_SHIFT)
const SERVICE_LANE := [
	(Vector3(-160,0,106)+WorldExpansion.SOUTHSIDE_SHIFT), (Vector3(-167,0,110)+WorldExpansion.SOUTHSIDE_SHIFT), (Vector3(-170,0,123)+WorldExpansion.SOUTHSIDE_SHIFT), (Vector3(-167,0,141)+WorldExpansion.SOUTHSIDE_SHIFT),
	(Vector3(-162,0,157)+WorldExpansion.SOUTHSIDE_SHIFT), (Vector3(-154.5,0,160.7)+WorldExpansion.SOUTHSIDE_SHIFT), (Vector3(-148,0,164.5)+WorldExpansion.SOUTHSIDE_SHIFT), DELIVERY_BAY,
]
const BACKLOT_DOOR := Vector3(13,0,122.62)+OFFSET
const NO_REFUNDS_DOOR := Vector3(49,0,113.27)+OFFSET
const LOST_PROPERTY_DOOR := Vector3(-18,0,110.67)+OFFSET
const RETURN_DOOR := Vector3(8,0,154.37)+OFFSET
const SHOP_DOORS := [BACKLOT_DOOR,NO_REFUNDS_DOOR,LOST_PROPERTY_DOOR,RETURN_DOOR]

enum Visit { WAITING, ARRIVING, APPROACHING, QUESTIONING, WALKING_BACK, LEAVING }

var world: Node3D
var crew: Array[Node3D] = []
var action: Button
var vendor: Node3D
var shop_entrance := -1
var officer: Node3D
var car: Node3D
var beacon: StandardMaterial3D
var phase := Visit.WAITING
var police_stamp := -1
var arrested_slot := -1
var questioning_time := 0.0
var nav := AStar3D.new()
var actor_paths: Array[PackedVector3Array] = []
var actor_goals: Array[Vector3] = []
var actor_sites: Array[int] = []
var marker: Label3D
var event_id := -1
var event_slot := 0
var event_day := 0
var claimed := 0
var trade_stamps := {}
var rented_locker := false
var stored_scrap := 0
var steps: Array = []
var paid := 0
var ledger_choice := 0
var offered_site := -1
var offered_actor := -1
var close_to_district := false
var talk_time := 0.0
var talk_actor := -1
var fog: MeshInstance3D
var outage: Node3D
var investigators: Node3D
var delivery: Node3D
var delivery_route: Curve3D
var selected := 0
var rng := RandomNumberGenerator.new()

static func service_lane() -> Curve3D:
	var route := Curve3D.new()
	route.bake_interval = .35
	for i in range(SERVICE_LANE.size()):
		var tangent: Vector3 = (SERVICE_LANE[mini(i+1,SERVICE_LANE.size()-1)]-SERVICE_LANE[maxi(i-1,0)])*.14
		route.add_point(SERVICE_LANE[i],-tangent,tangent)
	return route

static func build(world: Node3D) -> Curve3D:
	var route := Curve3D.new()
	route.add_point(ENTER,Vector3.ZERO,Vector3(0,0,11))
	route.add_point(Vector3(-178,0,72),Vector3(12,0,-5),Vector3(-12,0,5))
	route.add_point((Vector3(-142,0,95)+WorldExpansion.SOUTHSIDE_SHIFT),Vector3(4,0,-7),Vector3(-2,0,5))
	route.add_point(Vector3(-150+WorldExpansion.SOUTHSIDE_SHIFT.x,0,BAY.z),Vector3(8,0,0),Vector3(-4,0,0))
	route.add_point(Vector3(-183+WorldExpansion.SOUTHSIDE_SHIFT.x,0,BAY.z))
	Art.street(world,route)
	for street in neighborhood_streets(route):
		Art.street(world,street)
	for i in range(EXTRA_DOORS.size()):
		Art.facade(world,EXTRA_DOORS[i],i,EXTRA_NAMES[i].to_upper())
	var first_lamp: int = world.community_lights.size()
	Art.yards(world)
	for i in range(first_lamp,world.community_lights.size()):
		world.community_lights[i].set_meta("southside_light",true)
	for route_points in [
		[(Vector3(-238,0,128)+WorldExpansion.SOUTHSIDE_SHIFT),(Vector3(-232,0,128)+WorldExpansion.SOUTHSIDE_SHIFT),(Vector3(-220,0,127)+WorldExpansion.SOUTHSIDE_SHIFT),(Vector3(-207,0,127)+WorldExpansion.SOUTHSIDE_SHIFT),(Vector3(-207,0,137)+WorldExpansion.SOUTHSIDE_SHIFT),(Vector3(-191,0,137)+WorldExpansion.SOUTHSIDE_SHIFT)],
		[(Vector3(-238,0,161.6)+WorldExpansion.SOUTHSIDE_SHIFT),(Vector3(-222,0,161.6)+WorldExpansion.SOUTHSIDE_SHIFT),(Vector3(-209,0,161.6)+WorldExpansion.SOUTHSIDE_SHIFT),(Vector3(-209,0,149.0)+WorldExpansion.SOUTHSIDE_SHIFT),(Vector3(-197,0,150.6)+WorldExpansion.SOUTHSIDE_SHIFT),(Vector3(-184,0,151.0)+WorldExpansion.SOUTHSIDE_SHIFT),(Vector3(-184,0,156.6)+WorldExpansion.SOUTHSIDE_SHIFT),(Vector3(-177,0,156.6)+WorldExpansion.SOUTHSIDE_SHIFT)],
	]:
		world.landscape.walk(world,PackedVector3Array(route_points),1.22,.108)
	world.town_strip(PackedVector3Array([Vector3(45,0,94)+OFFSET,Vector3(25,0,101)+OFFSET,Vector3(6,0,109)+OFFSET,Vector3(-13,0,109)+OFFSET]),6.8,.085,Color("#8d8070"))
	world.town_strip(service_lane().get_baked_points(),2.6,.099,Color("#968673"))
	var pad: MeshInstance3D = world.box(DELIVERY_BAY+Vector3(-.5,.063,-.4),Vector3(7.5,.12,6.7),Color("#8d8171"))
	pad.material_override = world.district_art.surface("concrete",Color("#8d8171"))
	world.community_lamp(DELIVERY_BAY+Vector3(3.9,0,-1.1))
	world.box(LOADING_CRATE+Vector3(-.1,.21,0),Vector3(.88,.42,.72),Color("#92734f"))
	world.box(LOADING_CRATE+Vector3(-.1,.45,0),Vector3(.93,.09,.78),Color("#bf9d69"))
	world.destination_sign("SWAP DELIVERIES",DELIVERY_BAY+Vector3(.5,1.65,3.0),28)
	var yard := world.box(Vector3(42,.089,94.6)+OFFSET,Vector3(9,.14,6),Color("#7c8278")) as MeshInstance3D
	yard.material_override = world.district_art.surface("concrete",Color("#77796f"))
	build_foundry_yard(world)
	for i in range(SHOP_DOORS.size()):
		var threshold: Vector3 = SHOP_DOORS[i]
		var corner_x: float = [29.0,41.5,-11.0,20.5][i]+OFFSET.x
		var lane_z: float = [105.5,98.0,106.0,143.0][i]+OFFSET.z
		var apron := threshold+Vector3(0,0,1.95)
		world.landscape.walk(world,PackedVector3Array([threshold,apron,Vector3(corner_x,0,apron.z),
			Vector3(corner_x,0,lane_z)]),1.02,.105)
	world.landscape.walk(world,PackedVector3Array([SWAP_STALL+Vector3(-9,0,1.4),SWAP_STALL+Vector3(10,0,1.4)]),1.4,.111)
	world.destination_sign("SOUTHSIDE",Vector3(30,3.55,89.3)+OFFSET,57)
	warehouse(world,Vector3(13,0,118)+OFFSET,Vector3(26,6.0,8.5),Color("#766768"),"BACKLOT STORAGE")
	warehouse(world,Vector3(49,0,108)+OFFSET,Vector3(11,4.1,9.8),Color("#70666e"),"NO REFUNDS")
	warehouse(world,Vector3(-18,0,105)+OFFSET,Vector3(9,3.5,10.6),Color("#777267"),"LOST PROPERTY")
	for x in [-8.0,4.0,28.0]:
		world.community_lamp(Vector3(x,0,110)+OFFSET)
	for x in [-7.0,2.0,11.0]:
		world.box(Vector3(x,.33,112)+OFFSET,Vector3(2.45,.64,1.73),Color("#7e6d57"))
		world.box(Vector3(x,.70,112)+OFFSET,Vector3(2.5,.11,1.77),Color("#a08969"))
	for i in range(6):
		var x := -9.0+float(i)*5.85
		world.box(Vector3(x,1.05,125.8)+OFFSET,Vector3(.17,2.10,.17),Color("#666d63"))
	world.box(Vector3(5.45,.63,125.8)+OFFSET,Vector3(29.1,.12,.12),Color("#5e605b"))
	world.box(Vector3(5.45,1.76,125.8)+OFFSET,Vector3(29.1,.12,.12),Color("#5e605b"))
	for x in [-34.0,-27.0,59.0,65.0]:
		world.imported_prop("tree-oak-dark",Vector3(x,0,115+sin(x)*7)+OFFSET,3.4,world)
	for x in [-12.0,-8.0,31.0,56.0]:
		world.box(Vector3(x,.43,115)+OFFSET,Vector3(.65,.86,.65),Color("#4d6162"))
		world.box(Vector3(x,.90,115)+OFFSET,Vector3(.7,.10,.70),Color("#7f8d82"))
	warehouse(world,Vector3(8,0,149)+OFFSET,Vector3(20,4.3,10),Color("#69655f"),"RETURN TO SENDER")
	for i in range(4):
		var market := SWAP_STALL+Vector3(-8+float(i)*5.5,0,3.4)
		world.box(market+Vector3(0,.46,0),Vector3(3.6,.89,1.5),Color("#73634f"))
		world.box(market+Vector3(0,.92,0),Vector3(3.82,.14,1.72),Color("#9d7f5d"))
		for x in [-1.56,1.56]:
			world.box(market+Vector3(x,1.25,.54),Vector3(.12,2.5,.12),Color("#615650"))
		var awning: Color = [Color("#916666"),Color("#a4865e"),Color("#687e76"),Color("#726983")][i]
		world.box(market+Vector3(0,2.54,0),Vector3(4.21,.16,2.21),awning)
		world.box(market+Vector3(.55,1.14,.02),Vector3(.61,.30,.51),Color("#b29677"))
	for pos in [Vector3(30,0,131)+OFFSET,Vector3(28,0,150)+OFFSET,Vector3(53,0,147)+OFFSET,Vector3(56,0,165)+OFFSET]:
		world.community_lamp(pos)
	for post in [Vector3(-170,0,74),Vector3(-186,0,88)]:
		world.box(post+Vector3(0,.85,0),Vector3(.14,1.7,.14),Color("#6c6a5c"))
	world.destination_sign("SOUTHSIDE • FOUNDRY ROAD",Vector3(-170,1.88,74),35)
	world.destination_sign("NIGHT SWAP",SWAP_STALL+Vector3(0,2.82,-3.8),45)
	return route

static func neighborhood_streets(access: Curve3D) -> Array[Curve3D]:
	var west := Curve3D.new()
	for point in [access.get_point_position(access.point_count-1),(Vector3(-192,0,109.1)+WorldExpansion.SOUTHSIDE_SHIFT),(Vector3(-209,0,109.1)+WorldExpansion.SOUTHSIDE_SHIFT),
		(Vector3(-239,0,109.1)+WorldExpansion.SOUTHSIDE_SHIFT),(Vector3(-239,0,169)+WorldExpansion.SOUTHSIDE_SHIFT),(Vector3(-209,0,169)+WorldExpansion.SOUTHSIDE_SHIFT),(Vector3(-174,0,169)+WorldExpansion.SOUTHSIDE_SHIFT),(Vector3(-149.5,0,169)+WorldExpansion.SOUTHSIDE_SHIFT)]:
		west.add_point(point)
	var east := Curve3D.new()
	for point in [BAY,(Vector3(-140,0,106)+WorldExpansion.SOUTHSIDE_SHIFT),(Vector3(-140,0,153)+WorldExpansion.SOUTHSIDE_SHIFT),(Vector3(-144,0,169)+WorldExpansion.SOUTHSIDE_SHIFT),(Vector3(-149.5,0,169)+WorldExpansion.SOUTHSIDE_SHIFT)]:
		east.add_point(point)
	return [west,east]

static func build_foundry_yard(world: Node3D):
	var slab: MeshInstance3D = world.box((Vector3(-159,.03,98.6)+WorldExpansion.SOUTHSIDE_SHIFT),Vector3(8,.18,6.6),Color("#a39882"))
	slab.material_override = world.district_art.surface("concrete",Color("#a39882"))
	world.landscape.walk(world,PackedVector3Array([(Vector3(-157,0,102)+WorldExpansion.SOUTHSIDE_SHIFT),(Vector3(-157,0,103.4)+WorldExpansion.SOUTHSIDE_SHIFT)]),.85,.106)
	var brick := Color("#8e5948")
	var wall: MeshInstance3D = world.box((Vector3(-159,.74,95.85)+WorldExpansion.SOUTHSIDE_SHIFT),Vector3(7.7,1.48,.55),brick)
	wall.material_override = world.district_art.surface("brick",brick)
	world.register_world_solid(Rect2(-162.85+WorldExpansion.SOUTHSIDE_SHIFT.x,95.575+WorldExpansion.SOUTHSIDE_SHIFT.z,7.7,.55),true)
	for x in [-161.65,-159.2]:
		var furnace: MeshInstance3D = world.box((Vector3(x,.78,96.55)+WorldExpansion.SOUTHSIDE_SHIFT),Vector3(1.30,1.56,1.18),brick)
		furnace.material_override = wall.material_override
		world.box((Vector3(x,1.66,96.55)+WorldExpansion.SOUTHSIDE_SHIFT),Vector3(1.46,.21,1.32),Color("#6d5146"))
		world.box((Vector3(x,.46,97.16)+WorldExpansion.SOUTHSIDE_SHIFT),Vector3(.65,.58,.09),Color("#483936"))
		world.register_world_solid(Rect2(x-.65+WorldExpansion.SOUTHSIDE_SHIFT.x,95.96+WorldExpansion.SOUTHSIDE_SHIFT.z,1.30,1.18),true)
	world.box((Vector3(-163,.61,99.2)+WorldExpansion.SOUTHSIDE_SHIFT),Vector3(.27,1.22,3.6),brick)
	world.box((Vector3(-161.7,.26,100.7)+WorldExpansion.SOUTHSIDE_SHIFT),Vector3(1.1,.52,.75),Color("#827b69"))
	world.destination_sign("OLD FOUNDRY YARD",(Vector3(-158.1,1.92,98.3)+WorldExpansion.SOUTHSIDE_SHIFT),39)

static func warehouse(world: Node3D, center: Vector3, size: Vector3, tint: Color, title: String):
	var building := Node3D.new()
	world.add_child(building)
	building.position = center
	var art: RefCounted = world.district_art
	var index := ["BACKLOT STORAGE","NO REFUNDS","LOST PROPERTY","RETURN TO SENDER"].find(title)
	var shell: Color = [Color("#8b6b60"),Color("#987861"),Color("#8f9080"),Color("#78908b")][maxi(0,index)]
	var roof: Color = [Color("#586264"),Color("#665351"),Color("#5b6a68"),Color("#4d676c")][maxi(0,index)]
	art.piece(world,building,Vector3(0,size.y*.5,0),size,shell.lerp(tint,.25),"brick" if index!=3 else "siding")
	art.piece(world,building,Vector3(0,.23,0),Vector3(size.x+.24,.43,size.z+.24),Color("#77756e"),"concrete")
	if index==0:
		for i in range(3):
			var crown: MeshInstance3D = art.gable(world,building,Vector3((i-1)*size.x/3.0,size.y+.48,0),Vector3(size.x/3.0+.4,1.40,size.z+.35),roof)
			crown.rotation.y = PI
			art.piece(world,building,Vector3((i-1)*size.x/3.0,size.y+.57,size.z*.19),Vector3(size.x*.21,.25,1.60),Color("#8ca3a2"),"siding")
	elif index==1:
		art.gable(world,building,Vector3(0,size.y+.37,0),Vector3(size.x+.62,1.76,size.z+.81),roof)
	else:
		art.piece(world,building,Vector3(0,size.y+.11,0),Vector3(size.x+.42,.29,size.z+.37),roof,"roof")
		var upper := Vector3(size.x*.16,size.y+.25,-size.z*.14)
		art.piece(world,building,upper+Vector3.UP*.40,Vector3(size.x*.34,1.0,3.35),roof.lightened(.19),"siding")
		art.piece(world,building,upper+Vector3.UP*.93,Vector3(size.x*.36,.15,3.52),roof)
	var front := size.z*.5
	art.door(world,building,Vector3(0,1.11,front+.06),roof.darkened(.24))
	art.piece(world,building,Vector3(0,.085,front+.79),Vector3(3.16,.15,1.51),Color("#a3937d"))
	art.piece(world,building,Vector3(0,2.65,front+.51),Vector3(3.24,.19,1.35),roof)
	art.piece(world,building,Vector3(0,3.07,front+.067),Vector3(minf(7.9,size.x-.6),.56,.15),roof)
	art.paint_sign(building,title,Vector3(0,3.08,front+.15),39,Color("#efe0bf"))
	var rear := Node3D.new()
	building.add_child(rear)
	rear.rotation.y = PI
	for sign_x in [-1.0,1.0]:
		var x: float = sign_x*size.x*.31
		art.window(world,building,Vector3(x,size.y*.60,front+.07),Vector2(1.42,.85))
		art.window(world,rear,Vector3(x,size.y*.62,front+.09),Vector2(1.62,.82))
		if index in [1,2]:
			art.planter(world,rear,Vector3(x,0,front+.5),shell.darkened(.23))
	art.piece(world,rear,Vector3(0,size.y*.74,front+.08),Vector3(minf(8.4,size.x-.8),.52,.14),roof)
	art.paint_sign(rear,title,Vector3(0,size.y*.74,front+.17),36,Color("#e3d6b1"))

static func venue_site(venue: int) -> int:
	if venue in range(18,22): return venue-17
	if venue in range(FIRST_VENUE,FIRST_VENUE+EXTRA_NAMES.size()):
		return [5,6,7,8,9,0][venue-FIRST_VENUE]
	return -1

static func site_at(site: int) -> Vector3:
	var doors := [EXTRA_DOORS[5],SHOP_DOORS[0],SHOP_DOORS[1],SHOP_DOORS[2],SHOP_DOORS[3],
		EXTRA_DOORS[0],EXTRA_DOORS[1],EXTRA_DOORS[2],EXTRA_DOORS[3],EXTRA_DOORS[4],SWAP_STALL]
	return doors[site]+Vector3(0,0,2.6)

func setup(game: Node3D, root: Control):
	world = game
	rng.randomize()
	steps.resize(Stories.QUESTS.size())
	steps.fill(0)
	vendor = Node3D.new()
	world.add_child(vendor)
	vendor.position = WICK_STAND
	world.build_cozy_person(vendor,Color("#755d88"),null,"market")
	vendor.rotation.y = PI
	nameplate(vendor,"Wick",2.12)
	for i in range(MEMBER_SPOTS.size()):
		var person := Node3D.new()
		world.add_child(person)
		person.position = MEMBER_SPOTS[i]
		world.build_cozy_person(person,[Color("#855b77"),Color("#a88451"),Color("#657c85"),Color("#4a4049")][i],
			null,["market","worker","resident","larry"][i],i)
		var label := nameplate(person,NAMES[i],2.12)
		label.modulate = Color("#ffe3ab")
		crew.append(person)
		actor_paths.append(PackedVector3Array())
		actor_goals.append(Vector3.INF)
		actor_sites.append(-1)
	marker = nameplate(world,"",0)
	marker.pixel_size = .007
	fog = MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(103,60)
	fog.mesh = plane
	var mist := ShaderMaterial.new()
	mist.shader = preload("res://BogMist.gdshader")
	mist.set_shader_parameter("density",.34)
	fog.material_override = mist
	fog.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(fog)
	fog.position = (Vector3(-191,.44,138)+WorldExpansion.SOUTHSIDE_SHIFT)
	investigators = Node3D.new()
	world.add_child(investigators)
	investigators.position = (Vector3(-184,0,173)+WorldExpansion.SOUTHSIDE_SHIFT)
	world.imported_prop("van",Vector3.ZERO,3.5,investigators)
	world.district_art.paint_sign(investigators,"COUNTY INSPECTION",Vector3(0,1.55,.6),28,Color("#eeddbd"))
	outage = Node3D.new()
	world.add_child(outage)
	outage.position = site_at(6)+Vector3(2.3,0,-1)
	world.room_piece(outage,Vector3(0,.54,0),Vector3(.72,1.08,.38),Color("#6b5c65"))
	world.room_piece(outage,Vector3(0,.62,.22),Vector3(.32,.14,.07),Color("#dc795b"))
	delivery = Node3D.new()
	world.add_child(delivery)
	if not world.imported_prop("delivery",Vector3.ZERO,3.9,delivery):
		world.room_piece(delivery,Vector3(0,.86,0),Vector3(1.8,1.72,3.9),Color("#958777"))
	delivery_route = service_lane()
	build_walk_graph()
	action = Button.new()
	root.add_child(action)
	action.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	action.position += Vector2(-299,-194)
	action.size = Vector2(278,57)
	action.add_theme_font_size_override("font_size",18)
	action.pressed.connect(interact)
	reset()

func nameplate(parent: Node3D, words: String, height: float) -> Label3D:
	var label := Label3D.new()
	parent.add_child(label)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.pixel_size = .008
	label.font_size = 36
	label.position.y = height
	label.text = words
	label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return label

func build_walk_graph():
	# Sample a compact district grid once, after the town has registered its buildings.
	var cells := {}
	for z in range(102,176,4):
		for x in range(-242,-134,4):
			var point := Vector3(x,0,z)+WorldExpansion.SOUTHSIDE_SHIFT
			if world.world_blocked(point,Vector3.INF): continue
			var key := Vector2i(x,z)
			var id := nav.get_available_point_id()
			cells[key] = id
			nav.add_point(id,point)
			for step in [Vector2i(-4,0),Vector2i(0,-4)]:
				var neighbor: Vector2i = key+step
				if not cells.has(neighbor): continue
				if clear_walk_line(point,nav.get_point_position(cells[neighbor])):
					nav.connect_points(id,cells[neighbor])
	# Every doorstep and event anchor receives reachable local connections.
	for site in range(SITE_NAMES.size()):
		for actor in range(crew.size()):
			var point := actor_at(site,actor)
			var id := nav.get_available_point_id()
			nav.add_point(id,point)
			for key: Vector2i in cells:
				var other := nav.get_point_position(cells[key])
				if other.distance_squared_to(point)<49 and clear_walk_line(point,other):
					nav.connect_points(id,cells[key])

func clear_walk_line(from: Vector3, to: Vector3) -> bool:
	var increments := maxi(1,ceili(from.distance_to(to)/.4))
	for i in range(increments+1):
		if world.world_blocked(from.lerp(to,float(i)/increments),Vector3.INF): return false
	return true

func actor_at(site: int, actor: int) -> Vector3:
	return site_at(site)+Vector3((actor-1.5)*1.2,0,.34*(actor%2))

func chapter() -> int:
	var story = world.adventure
	if story.orbit_complete or story.ending!=story.Ending.NONE: return 5
	if world.area51.hatch_discovered or world.day>=36: return 4
	if world.area51.fog_known or world.day>=21: return 3
	if bool(story.recovered&story.EVENT_MASK) or world.day>=8: return 2
	return 1

func rank() -> String:
	var points := Stories.reputation(steps)
	return RANKS[0] if points<10 else RANKS[1] if points<20 else RANKS[2] if points<35 else RANKS[3] if points<65 else RANKS[4]

func visit_allowed(venue: int, notify: bool = true) -> bool:
	var site := venue_site(venue)
	var message := ""
	match site:
		6:
			if world.day_time<DARK: message = "The Low Lantern opens after dark."
			elif chapter()<2: message = "Ask around Southside before trying the club door."
		8:
			if Stories.reputation(steps)<10: message = "The workshop opens to familiar faces. Do a few neighborhood favors."
		9:
			if chapter()<2: message = "Larry’s laundry is closed until you’ve spent more time in town."
	if message.is_empty(): return true
	if notify: notice(message)
	return false

func time_slot() -> int:
	if world.day_time<36: return 0
	if world.day_time<76: return 1
	if world.day_time<DARK: return 2
	return 3

func pick_event(slot: int, story: int) -> int:
	var pool: Array = [
		[2,3,10,13,15,16,17],[1,4,5,10,11,12,14,16,17],
		[0,1,2,3,4,5,13,15],[2,9,11,13,17],
	][slot].duplicate()
	if story>=2:
		if slot in [2,3]: pool.append_array([6,7,8,9])
		if slot==1: pool.append(14)
	if story>=4 and slot in [0,1,2]: pool.append_array([18,19] if story>=5 else [18])
	return pool[posmod(world.day+slot*3,pool.size())]

func update(delta: float):
	var at: Vector3 = world.alien.position
	var near: bool = AREA.grow(11.0).has_point(Vector2(at.x,at.z)) and world.active_business<0
	var slot := time_slot()
	var story := chapter()
	if event_id<0 or event_day!=world.day or event_slot!=slot:
		event_id = pick_event(slot,story)
		event_slot = slot
		if event_day!=world.day: claimed = 0
		event_day = world.day
	var event: Array = Stories.EVENTS[event_id]
	var minute: float = float(world.day_time)-[0.0,36.0,76.0,DARK][slot]
	var showing: bool = minute>=1.5 and minute<(17.6 if slot==2 else 24.0)
	var quiet: bool = story==3 and steps[2]>0 and steps[2]<4 and slot==3
	marker.visible = near and showing and not quiet
	vendor.visible = near and slot==3 and not quiet
	fog.visible = near and story==3 and (world.area51.fog_known or steps[2]>0) and steps[2]<4
	outage.visible = near and showing and event_id==7
	delivery.visible = near and showing and event_id==3
	if delivery.visible:
		var distance := delivery_route.get_baked_length()*smoothstep(2.0,5.5,minute)
		var transform := delivery_route.sample_baked_with_rotation(distance)
		delivery.transform = transform.rotated_local(Vector3.UP,PI)
	investigators.visible = near and story==4
	if marker.visible:
		var point := site_at(event[1])
		marker.position = point+Vector3(0,2.65,0)
		marker.text = event[0]
	var new_police_visit: bool = phase==Visit.WAITING and police_stamp!=world.day*4+slot
	if near and showing and event_id in POLICE_EVENTS and new_police_visit:
		police_stamp = world.day*4+slot
		start_visit()
	if phase!=Visit.WAITING: update_patrol(delta,at)
	for i in range(crew.size()):
		if phase!=Visit.WAITING and i==selected: continue
		var site: int = ROUTINES[i][slot]
		if quiet: site = 7
		if story==5 and i==3 and ledger_choice==1: site = 9
		if story==5 and i==3 and ledger_choice==2: site = 5
		if showing and not quiet and i in [event[2],event[3]] and event_id not in POLICE_EVENTS: site = event[1]
		var hidden: bool = quiet or (slot==3 and i==0 and site==7) or (i==selected and arrested_slot==world.day*4+slot)
		crew[i].visible = near and not hidden
		var target := actor_at(site,i)
		if target!=actor_goals[i]:
			actor_goals[i] = target
			actor_sites[i] = site
			if near:
				actor_paths[i] = nav.get_point_path(nav.get_closest_point(crew[i].position),nav.get_closest_point(target))
		if not near:
			if crew[i].position!=target: crew[i].position = target
			actor_paths[i].clear()
		elif not hidden:
			var pose: int = JOB_POSES[site]
			if showing and site==event[1] and i in [event[2],event[3]]:
				pose = Motion.Pose.get(event[4],Motion.Pose.TALK)
			var moving := not actor_paths[i].is_empty()
			if moving:
				Motion.set_pose(crew[i],Motion.Pose.IDLE)
				if world.walk_npc(crew[i],actor_paths[i][0],delta,2.45): actor_paths[i].remove_at(0)
			else:
				pose = Motion.Pose.TALK if talk_actor==i and world.technology.panel.visible else pose
				animate_at_site(i,pose,float(world.clock))
	if not world.technology.panel.visible: talk_actor = -1
	close_to_district = near
	refresh_action()

func animate_conversation(delta: float):
	if talk_actor<0 or not world.technology.panel.visible: return
	talk_time += delta
	animate_at_site(talk_actor,Motion.Pose.TALK,world.clock+talk_time)

func animate_at_site(actor: int, pose: int, phase_time: float):
	var person := crew[actor]
	if pose==Motion.Pose.TALK and talk_actor==actor:
		var heading: Vector3 = world.alien.position-person.position
		person.rotation.y = atan2(heading.x,heading.z)
	elif pose in [Motion.Pose.ARGUE,Motion.Pose.HUDDLE,Motion.Pose.TALK]:
		person.rotation.y = PI*.5 if actor%2==0 else -PI*.5
	Motion.set_pose(person,pose)
	world.animate_walking_pose(person,0.0)
	Motion.animate_mesh(person,phase_time+actor*.8,1.0)

func update_patrol(delta: float, at: Vector3):
	match phase:
		Visit.ARRIVING:
			if world.drive_road_route(car,BAY,delta,11.0):
				officer = world.make_patrol_officer(WALKWAY)
				beacon = officer.get_meta("hat_beacon")
				beacon.emission_enabled = true
				beacon.emission_energy_multiplier = 1.4
				phase = Visit.APPROACHING
		Visit.APPROACHING:
			flash()
			var person := crew[selected]
			if world.walk_npc(officer,person.position+Vector3(1.2,0,.25),delta,3.5):
				if at.distance_to(person.position)<24.0:
					notice("Police are questioning %s about the delivery." % NAMES[selected])
				questioning_time = 2.4
				phase = Visit.QUESTIONING
		Visit.QUESTIONING:
			flash()
			questioning_time -= delta
			animate_at_site(selected,Motion.Pose.STARTLED,world.clock)
			Motion.set_pose(officer,Motion.Pose.RADIO)
			world.animate_walking_pose(officer,0.0)
			Motion.animate_mesh(officer,world.clock,1.0)
			if questioning_time<=0.0:
				if world.day%3==0:
					arrested_slot = police_stamp
					if at.distance_to(crew[selected].position)<24.0:
						notice("%s is going to the station for the rest of this shift." % NAMES[selected])
				phase = Visit.WALKING_BACK
		Visit.WALKING_BACK:
			flash()
			var arrived: bool = world.walk_npc(officer,WALKWAY+Vector3(1.5,0,-.9),delta,2.75)
			var walked: bool = world.walk_npc(crew[selected],WALKWAY,delta,2.75)
			if arrived and walked:
				officer.queue_free()
				officer = null
				crew[selected].hide()
				phase = Visit.LEAVING
		Visit.LEAVING:
			if world.drive_road_route(car,POLICE_START,delta,12.0):
				car.queue_free()
				car = null
				phase = Visit.WAITING
				actor_goals[selected] = Vector3.INF
				Motion.set_pose(crew[selected],Motion.Pose.IDLE)

func start_visit():
	selected = posmod(world.day,crew.size())
	crew[selected].position = WALKWAY+Vector3(-1.7-float(selected),0,-.5)
	crew[selected].show()
	car = Node3D.new()
	world.add_child(car)
	car.position = world.road_position(POLICE_START)
	if not world.imported_prop("police",Vector3.ZERO,3.2,car):
		world.room_piece(car,Vector3(0,.62,0),Vector3(1.55,1.24,3.2),Color("#4b607d"))
	phase = Visit.ARRIVING

func flash():
	var color := Color("#ff4656") if int(world.clock*5.0)%2==0 else Color("#4283ff")
	beacon.albedo_color = color
	beacon.emission = color

func refresh_action():
	shop_entrance = -1
	offered_site = -1
	offered_actor = -1
	if not world.technology.outdoor_safe() or world.technology.panel.visible or world.door_delay>0.0:
		hide_action()
		return
	for venue in range(18,FIRST_VENUE+EXTRA_NAMES.size()):
		if venue_site(venue)<0: continue
		if not world.near_business_door(venue): continue
		shop_entrance = venue
		action.text = ("Enter " if visit_allowed(venue,false) else "Check door · ")+world.business_names[venue]
		action.show()
		return
	if not close_to_district:
		hide_action()
		return
	var distance := 2.55
	for i in range(crew.size()):
		var gap: float = crew[i].position.distance_to(world.alien.position)
		if crew[i].visible and actor_paths[i].is_empty() and gap<distance:
			distance = gap
			offered_actor = i
	if offered_actor>=0:
		action.text = "Talk to "+NAMES[offered_actor]
		action.show()
		return
	for i in range(SITE_NAMES.size()):
		if world.alien.position.distance_to(site_at(i))>=2.45: continue
		if i!=10 and (not marker.visible or Stories.EVENTS[event_id][1]!=i): continue
		offered_site = i
		action.text = "Night swap" if i==10 and vendor.visible else "Check "+SITE_NAMES[i]
		action.show()
		return
	hide_action()

func interact():
	if not world.technology.outdoor_safe() or not action.visible: return
	if shop_entrance>=0:
		if visit_allowed(shop_entrance): world.enter_business_room(shop_entrance)
		return
	if offered_actor>=0:
		talk_actor = offered_actor
		talk_time = 0.0
		show_site(actor_sites[offered_actor],offered_actor)
	elif offered_site>=0:
		show_site(offered_site)
	hide_action()

func show_site(site: int, actor: int = -1):
	if site not in range(SITE_NAMES.size()): return
	var ui = world.technology
	var words: String = CHAT[actor] if actor>=0 else "Southside standing: "+rank()
	if actor==3 and ledger_choice==1: words = "Larry isn’t taking jobs from you after the ledger went public. The diner has a place for you."
	if actor==3 and ledger_choice==2: words = "Larry’s backing you now. He’s been using the diner to settle disagreements."
	if actor==2 and Stories.done(steps,0): words = "I keep the spare key in a jar now. Found another shoe yesterday. No key, just a foot warmer."
	if site==10 and vendor.visible: words += "\nWick’s night swap is open."
	ui.open_panel(NAMES[actor] if actor>=0 else SITE_NAMES[site],rank(),words)
	add_quest_choices(site,ui)
	if marker.visible and Stories.EVENTS[event_id][1]==site and not claimed&(1<<event_slot):
		ui.add_choice(Stories.EVENTS[event_id][0],witness_event.bind(event_id,site,actor))
	if site==10 and vendor.visible:
		ui.add_choice("Buy a swap crate · $2.20",outdoor_trade.bind("swap"),not can_trade("swap") or world.cash_cents()<220)
	ui.add_choice("Southside jobs",show_journal)
	ui.add_choice("Close",ui.close_panel)

func show_journal(page: int = 0):
	var ui = world.technology
	var lines: PackedStringArray = []
	var pages := ceili(Stories.QUESTS.size()/4.0)
	for i in range(page*4,mini(page*4+4,Stories.QUESTS.size())):
		var quest: Array = Stories.QUESTS[i]
		var status: String = "Complete" if Stories.done(steps,i) else "Next · "+SITE_NAMES[quest[5][steps[i]][0]]
		if steps[i]==0 and not unlocked(i): status = "Requires more story progress or Southside trust"
		lines.append("%s\n%s" % [quest[0],status])
	ui.open_panel("Southside jobs",rank()+"   %d/%d" % [page+1,pages],"\n\n".join(lines))
	var row: HBoxContainer = ui.add_row()
	if page>0: ui.add_choice("Previous",show_journal.bind(page-1),false,row)
	if page+1<pages: ui.add_choice("Next",show_journal.bind(page+1),false,row)
	ui.add_choice("Close",ui.close_panel,false,row)

func unlocked(id: int) -> bool:
	var quest: Array = Stories.QUESTS[id]
	return chapter()>=quest[1] and Stories.reputation(steps)>=quest[2]

func needs_dark(id: int, step: int) -> bool:
	return (id==1 and step==1) or (id==2 and step in [1,2]) or (id in [7,11] and Stories.QUESTS[id][5][step][0] in [6,10])

func add_quest_choices(site: int, ui: RefCounted):
	for id in range(Stories.QUESTS.size()):
		if not unlocked(id) or Stories.done(steps,id): continue
		var step: int = steps[id]
		var stop: Array = Stories.QUESTS[id][5][step]
		if int(stop[0])!=site: continue
		var dark: bool = needs_dark(id,step) and world.day_time<DARK
		if id==3 and step==3:
			ui.add_choice("Publish the ledger",advance_job.bind(id,step,site,1),false)
			ui.add_choice("Give the ledger to Larry",advance_job.bind(id,step,site,2),false)
		else:
			ui.add_choice(stop[1]+(" · after dark" if dark else ""),advance_job.bind(id,step,site,0),dark)

func can_use_site(site: int) -> bool:
	if world.active_business>=0:
		return venue_site(world.active_business)==site and world.shop_life.counter_open()
	if not world.technology.outdoor_safe() or not world.technology.panel.visible: return false
	if talk_actor>=0 and actor_sites[talk_actor]==site and crew[talk_actor].visible:
		if world.alien.position.distance_to(crew[talk_actor].position)<3.25: return true
	return world.alien.position.distance_to(site_at(site))<3.25

func advance_job(id: int, step: int, site: int, decision: int):
	if steps[id]!=step or not unlocked(id) or not can_use_site(site): return
	if needs_dark(id,step) and world.day_time<DARK: return
	var quest: Array = Stories.QUESTS[id]
	var result: String = quest[5][step][2]
	if id==3 and step==3:
		ledger_choice = decision
		if decision==2: result = "Larry promises protection for the businesses. Bell’s neighbor wants nothing to do with him."
	if id==3 and step==4 and ledger_choice==2:
		result = "Larry takes over the buyout properties. The diner becomes a place to settle neighborhood disputes."
	steps[id] += 1
	if Stories.done(steps,id):
		var bit := 1<<id
		if not world.lan_coop.is_guest():
			apply_rewards(bit)
			world.lan_coop.share_southside_rewards(bit)
		result += "\nComplete · $%.2f%s" % [quest[3]/100.0," + %d Pyrite Shards" % quest[4] if quest[4]>0 else ""]
	else:
		result += "\nNext stop · "+SITE_NAMES[quest[5][steps[id]][0]]
	if world.active_business>=0:
		world.shop_life.show_catalog(result)
	else:
		world.technology.open_panel(quest[0],rank(),result)
		world.technology.add_choice("Southside jobs",show_journal)
		world.technology.add_choice("Close",world.technology.close_panel)

func witness_event(id: int, site: int, actor: int):
	if event_id!=id or claimed&(1<<event_slot) or not marker.visible or not can_use_site(site): return
	claimed |= 1<<event_slot
	world.recycling_cash += .50
	world.refresh_recycling_hud()
	world.technology.open_panel(Stories.EVENTS[id][0],SITE_NAMES[site],Stories.EVENTS[id][5]+"\nEarned $0.50.")
	world.technology.add_choice("Back",show_site.bind(site,actor))
	world.technology.add_choice("Close",world.technology.close_panel)

func counters(venue: int, ui: RefCounted):
	var site := venue_site(venue)
	match site:
		0: offer_trade(ui,"Sort a scrap load","scrap_run",0)
		1:
			if not rented_locker:
				ui.add_choice("Rent a salvage locker · $1.75",rent_locker,world.cash_cents()<175)
			else:
				ui.add_choice("Store 3 scrap pieces (%d/12)" % stored_scrap,store_scrap.bind(true),stored_scrap>=12 or world.collected_litter[3]<3)
				ui.add_choice("Collect 3 scrap pieces",store_scrap.bind(false),stored_scrap==0 or world.litter_count()>27)
			offer_trade(ui,"Open an abandoned unit","abandoned",360)
		2:
			offer_trade(ui,"Buy a mystery item","mystery",140)
			offer_trade(ui,"Sell 3 scrap pieces","resale",0,world.collected_litter[3]<3)
		3: offer_trade(ui,"Return 2 found items","claim",0,world.collected_litter[0]<2)
		4: offer_trade(ui,"Buy an unclaimed parcel","parcel",190)
		5:
			offer_trade(ui,"Ask for today’s rumor","rumor",0)
			offer_trade(ui,"Order pie and coffee","diner",135)
		6: offer_trade(ui,"Join tonight’s lucky draw","draw",235)
		7: offer_trade(ui,"Search the apartment","apartment",0)
		8: offer_trade(ui,"Tune your fishing rod","tune",475,not world.fishing_pole or world.town_economy.reinforced_rod or world.collected_litter[3]<3)
		9:
			if ledger_choice!=1:
				offer_trade(ui,"Help finish a wash load","laundry",0)
	add_quest_choices(site,ui)

func rent_locker():
	if not can_use_site(1) or rented_locker or not world.town_economy.spend(175): return
	rented_locker = true
	world.shop_life.show_catalog("Locker B-08 is yours. Store up to twelve scrap pieces between visits.")

func store_scrap(deposit: bool):
	if not can_use_site(1) or not rented_locker: return
	if deposit and (stored_scrap>=12 or world.collected_litter[3]<3): return
	if not deposit and (stored_scrap==0 or world.litter_count()>27): return
	var amount := 3 if deposit else -3
	stored_scrap += amount
	world.collected_litter[3] -= amount
	world.refresh_recycling_hud()
	world.shop_life.show_catalog("Locker B-08 holds %d scrap pieces." % stored_scrap)

func offer_trade(ui: RefCounted,label: String,key: String,cost: int,blocked: bool = false):
	if cost>0: label += " · $%.2f" % (cost/100.0)
	ui.add_choice(label,trade.bind(key,cost),blocked or not can_trade(key) or world.cash_cents()<cost)

func can_trade(key: String) -> bool:
	return int(trade_stamps.get(key,0))!=world.day

func outdoor_trade(key: String):
	if not can_use_site(10) or not vendor.visible: return
	if not can_trade(key) or world.litter_count()>27 or not world.town_economy.spend(220): return
	var result := trade_result(key)
	world.technology.open_panel("Wick’s night swap",rank(),result)
	world.technology.add_choice("Close",world.technology.close_panel)

func trade(key: String,cost: int):
	var sites := {"scrap_run":0,"abandoned":1,"mystery":2,"resale":2,"claim":3,
		"parcel":4,"rumor":5,"diner":5,"draw":6,"apartment":7,"tune":8,"laundry":9}
	if not can_use_site(sites[key]) or not can_trade(key): return
	if key=="tune" and (not world.fishing_pole or world.town_economy.reinforced_rod or world.collected_litter[3]<3): return
	if key=="resale" and world.collected_litter[3]<3: return
	if key=="claim" and world.collected_litter[0]<2: return
	if key in ["abandoned","mystery","parcel","apartment"] and world.litter_count()>27:
		world.shop_life.show_catalog("Make room for three items in your recycling bag first.")
		return
	if not world.town_economy.spend(cost): return
	world.shop_life.show_catalog(trade_result(key))

func trade_result(key: String) -> String:
	trade_stamps[key] = world.day
	var result := ""
	match key:
		"tune":
			world.collected_litter[3] -= 3
			world.town_economy.reinforced_rod = true
			result = "Rod reinforced. Your next fish has a longer bite window."
		"scrap_run","laundry","resale","claim":
			var amounts := {"scrap_run":120,"laundry":85,"resale":155,"claim":65}
			if key=="resale": world.collected_litter[3] -= 3
			if key=="claim": world.collected_litter[0] -= 2
			world.recycling_cash += amounts[key]/100.0
			result = "Earned $%.2f." % (amounts[key]/100.0)
		"rumor":
			var next: Array = Stories.EVENTS[event_id] if event_id>=0 else Stories.EVENTS[2]
			result = "Watch for %s near %s." % [str(next[0]).to_lower(),SITE_NAMES[next[1]]]
		"diner":
			world.shop_life.snack_expiry = float(world.day)*150.0+world.day_time+24.0
			result = "The diner special gives you a short sprint boost."
		"draw":
			var winnings: int = [0,150,425,625][rng.randi_range(0,3)]
			world.recycling_cash += winnings/100.0
			result = "Your ticket paid $%.2f." % (winnings/100.0) if winnings>0 else "Wick drew a different ticket tonight."
		_:
			var pick := posmod(world.day+key.hash(),LOT_STOCK.size())
			if pick==2:
				world.neith.shards = mini(world.neith.SHARD_LIMIT,world.neith.shards+(3 if key=="abandoned" else 1))
			else:
				var material: int = [2,3,3,0][pick]
				world.collected_litter[material] += 3 if key=="abandoned" else 2
			result = "You found %s." % LOT_STOCK[pick]
	world.refresh_recycling_hud()
	return result

func notice(message: String):
	world.show_notice(message)

func lamp_power() -> bool:
	return not outage.visible

func hide_action():
	action.hide()

func reset():
	for node in [car,officer]:
		if is_instance_valid(node):
			node.hide()
			node.queue_free()
	car = null
	officer = null
	phase = Visit.WAITING
	event_day = 0
	event_id = -1
	police_stamp = -1
	arrested_slot = -1
	talk_actor = -1
	for i in range(crew.size()):
		crew[i].position = actor_at(ROUTINES[i][0],i)
		crew[i].hide()
		actor_goals[i] = Vector3.INF
		actor_paths[i].clear()
	for node in [vendor,marker,fog,outage,investigators,delivery]: node.hide()
	hide_action()

func snapshot() -> Dictionary:
	return {"steps":steps.duplicate(),"choice":ledger_choice,"paid":paid,
		"event_day":event_day if claimed!=0 else 0,"claimed":claimed,"trades":trade_stamps.duplicate(),
		"rented":rented_locker,"storage":stored_scrap}

func valid_snapshot(data: Variant, day: int) -> bool:
	if not data is Dictionary: return false
	var district_steps: Variant = data.get("steps",steps.map(func(_step): return 0))
	var trades: Variant = data.get("trades",{})
	var stored: Variant = data.get("storage",0)
	var rented: Variant = data.get("rented",false)
	if not rented is bool or not stored is int or stored not in [0,3,6,9,12] or (stored>0 and not rented): return false
	if not valid_story(district_steps,data.get("choice",0)) or not trades is Dictionary or trades.size()>13: return false
	for key in trades:
		if key not in ["scrap_run","diner","abandoned","mystery","resale","claim","parcel","rumor","draw","apartment","tune","laundry","swap"]: return false
		if not trades[key] is int or trades[key] not in range(1,day+1): return false
	var claim_day: Variant = data.get("event_day",0)
	var claims: Variant = data.get("claimed",0)
	var receipt: Variant = data.get("paid",0)
	return claim_day is int and claim_day in range(day+1) and claims is int and claims in range(16) \
		and receipt is int and receipt in range(reward_limit())

func valid_story(district_steps: Variant, choice: Variant) -> bool:
	return Stories.valid_steps(district_steps) and choice is int and choice in range(3) \
		and (district_steps[3]>=4)==(choice!=0)

func restore(data: Dictionary):
	steps.fill(0)
	if data.has("steps"): steps = data.steps.duplicate()
	ledger_choice = data.get("choice",0)
	paid = data.get("paid",0)
	rented_locker = data.get("rented",false)
	stored_scrap = data.get("storage",0)
	event_day = data.get("event_day",0)
	claimed = data.get("claimed",0)
	trade_stamps = data.get("trades",{}).duplicate()
	event_id = -1

func apply_rewards(mask: int):
	for id in range(Stories.QUESTS.size()):
		var bit := 1<<id
		if mask&bit==0 or paid&bit!=0: continue
		paid |= bit
		world.town_economy.outfits |= Stories.outfit(id)
		world.recycling_cash += Stories.QUESTS[id][3]/100.0
		world.neith.shards = mini(world.neith.SHARD_LIMIT,world.neith.shards+Stories.QUESTS[id][4])
	world.refresh_recycling_hud()

func settle_profile(profile: Dictionary, mask: int):
	if mask==0: return
	if not profile.has("southside"): profile.southside = {}
	var receipt: int = profile.southside.get("paid",0)
	for id in range(Stories.QUESTS.size()):
		var bit := 1<<id
		if mask&bit==0 or receipt&bit!=0: continue
		receipt |= bit
		profile.town_economy.outfits = int(profile.town_economy.get("outfits",0))|Stories.outfit(id)
		profile.recycling_cash += Stories.QUESTS[id][3]/100.0
		profile.neith_network.shards = mini(world.neith.SHARD_LIMIT,profile.neith_network.shards+Stories.QUESTS[id][4])
	profile.southside.paid = receipt
