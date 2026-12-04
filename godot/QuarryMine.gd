extends RefCounted

const WIDTH := 16.0
const BACK := 17.0
const EXIT := 4.8
const VEINS := [Vector3(-5.8,0,-4.2),Vector3(5.5,0,-9.0),Vector3(-4.4,0,-14.35)]
const NAMES := ["Copper","Amethyst","Quartz"]
const VALUES := [160,290,220]
const ORE := [Color("#d18f5f"),Color("#b18bd1"),Color("#accfd0")]
const ROCK := Color("#665c58")
const WOOD := Color("#805e47")
const STEEL := Color("#636977")

var world: Node3D
var room: Node3D
var environment := Environment.new()
var previous_environment: Environment
var previous_sun := true
var clusters: Array[Node3D] = []
var mine_day := 0
var ore_mask := 0

func build(game: Node3D, interior: Node3D):
	world = game
	room = interior
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("#292831")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#d1c3ba")
	environment.ambient_light_energy = .57
	var floor_tint := Color("#a8957d")
	piece(Vector3(0,-.08,-6.1),Vector3(WIDTH,.16,22.4),floor_tint).material_override = world.district_art.surface("stone",floor_tint)
	for i in range(9):
		var z := 4.0-float(i)*2.55
		for side in [-1.0,1.0]:
			piece(Vector3(side*7.71,1.05,z),Vector3(.85,2.1,2.64),ROCK.lightened(.036*float(i%3)))
			piece(Vector3(side*7.18,1.45,z),Vector3(.32,2.9,.35),WOOD)
			piece(Vector3(side*7.02,.15,z),Vector3(.45,.3,.49),ROCK.darkened(.14))
			world.imported_prop("survival-rock-a",Vector3(side*(7.5-float(i%2)*.43),.12,z+.94),1.75,room)
		piece(Vector3(0,2.9,z),Vector3(14.7,.32,.40),WOOD.darkened(.13))
	piece(Vector3(0,1.3,-17.1),Vector3(WIDTH,2.6,.4),ROCK)
	for i in range(49):
		piece(Vector3(-1.1,.036,4.1-float(i)*.42),Vector3(1.42,.072,.17),WOOD.darkened(.16))
	for side in [-1.0,1.0]:
		piece(Vector3(-1.1+side*.44,.08,-5.98),Vector3(.063,.082,20.75),STEEL)
	build_cart(Vector3(-1.1,0,-10.85))
	piece(Vector3(4.15,.58,-1.4),Vector3(2.3,1.15,.75),WOOD)
	world.imported_prop("survival-tool-pickaxe",Vector3(4.1,1.19,-1.4),.96,room)
	for at in [Vector3(5.8,0,1.6),Vector3(5.7,0,2.7),Vector3(5.96,0,-12.6)]:
		world.imported_prop("survival-barrel",at,.88,room)
	for i in range(3):
		var at: Vector3 = VEINS[i]
		world.imported_prop("survival-rock-b",at,1.7,room)
		var cluster := Node3D.new()
		room.add_child(cluster)
		cluster.position = at
		clusters.append(cluster)
		for j in range(5):
			var crystal := world.room_piece(cluster,Vector3((j-2)*.24,.83+.12*float(j%3),sin(float(j))*.27),Vector3(.20,.32+float(j%3)*.10,.19),ORE[i]) as MeshInstance3D
			crystal.rotation = Vector3(.16*float(j),float(j)*.81,.17*float(j-2))
			crystal.material_override.emission_enabled = true
			crystal.material_override.emission = ORE[i]
			crystal.material_override.emission_energy_multiplier = .34
	for at in [Vector3(-6.94,2.1,2.4),Vector3(6.94,2.1,-3.8),Vector3(-6.94,2.1,-10.6),Vector3(6.94,2.1,-15.5)]:
		lantern(at)
	world.fishing_shop_sign(room,"QUARRY MINE",Vector3(3.8,2.35,-1.74))
	world.fishing_shop_sign(room,"EXIT",Vector3(0,1.25,4.55))
	world.fishing_shop_sign(room,"DEEP SEAM",Vector3(0,2.26,-16.74))

func piece(at: Vector3, size: Vector3, tint: Color) -> MeshInstance3D:
	return world.room_piece(room,at,size,tint)

func lantern(at: Vector3):
	piece(at+Vector3(0,.20,0),Vector3(.31,.10,.28),STEEL)
	piece(at+Vector3(0,-.17,0),Vector3(.30,.095,.28),STEEL)
	var flame := piece(at,Vector3(.21,.32,.19),Color("#e8ad54"))
	flame.material_override.emission_enabled = true
	flame.material_override.emission = Color("#ffd779")
	var light := OmniLight3D.new()
	room.add_child(light)
	light.position = at
	light.light_color = Color("#ffd27f")
	light.light_energy = 1.45
	light.omni_range = 7.3

func build_cart(at: Vector3):
	piece(at+Vector3(0,.35,0),Vector3(1.31,.32,1.82),STEEL.darkened(.3))
	for x in [-.62,.62]:
		var rim := piece(at+Vector3(x,.62,0),Vector3(.12,.38,1.84),STEEL)
		rim.rotation.z = -x*.25
		for z in [-.64,.64]:
			world.ball(at+Vector3(x,.18,z),Vector3(.14,.38,.38),Color("#47444a"),room)
	for z in [-.86,.86]:
		piece(at+Vector3(0,.61,z),Vector3(1.22,.36,.09),STEEL)
	for i in range(5):
		world.ball(at+Vector3(sin(float(i)*2.5)*.39,.60,cos(float(i)*2.5)*.63),Vector3(.38,.36,.48),ROCK,room)

func clear_step(from: Vector3, to: Vector3) -> Vector3:
	var at := to-room.position
	var old := from-room.position
	for obstacle in [Rect2(-1.84,-11.86,1.48,2.02),Rect2(2.9,-1.9,2.5,1.0),
		Rect2(-6.55,-4.95,1.5,1.5),Rect2(4.75,-9.75,1.5,1.5),Rect2(-5.15,-15.1,1.5,1.5)]:
		if obstacle.has_point(Vector2(at.x,at.z)) and not obstacle.has_point(Vector2(old.x,old.z)): return from
	return to

func enter():
	previous_environment = world.view_camera.environment
	previous_sun = world.sunlight.visible
	world.view_camera.environment = environment
	world.sunlight.hide()
	update_controls()

func leave():
	world.view_camera.environment = previous_environment
	world.sunlight.visible = previous_sun

func mined() -> int:
	return ore_mask if mine_day==world.day else 0

func nearest_vein() -> int:
	for i in range(VEINS.size()):
		if not (mined()&(1<<i)) and world.alien.position.distance_to(room.position+VEINS[i])<2.05:
			return i
	return -1

func update_controls():
	var mask := mined()
	for i in range(clusters.size()):
		clusters[i].visible = not (mask&(1<<i))
	var index := nearest_vein()
	world.apply_home_actions(["Chip out "+NAMES[index].to_lower() if index>=0 else "","","Leave the mine"])

func collect_vein():
	var index := nearest_vein()
	if index<0: return
	ore_mask = mined()|(1<<index)
	mine_day = world.day
	var pieces := 2 if world.town_economy.has_gear(world.TownEconomy.Upgrade.PICKAXE) else 1
	world.add_crate_stock(2,pieces,0.0)
	world.recycling_cash = (world.cash_cents()+VALUES[index])/100.0
	world.recycle_notice = "%s sample • +$%.2f and %d collectible%s" % [NAMES[index],VALUES[index]/100.0,pieces,"s" if pieces>1 else ""]
	world.recycle_notice_time = 4.5
	update_controls()
	world.refresh_recycling_hud()

func valid_snapshot(data: Dictionary, day: int) -> bool:
	var date: Variant = data.get("mine_day",0)
	var mask: Variant = data.get("ore_mask",0)
	return date is int and mask is int and date>=0 and date<=day and mask in range(8) and (date>0 or mask==0)
