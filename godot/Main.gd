extends Node3D

var walkers: Array[Node3D] = []
var traffic: Array[Node3D] = []
var side_route := Curve3D.new()
var clock := 0.0
var office_workers: Array[Node3D] = []
var office_routes: Array[PackedVector3Array] = []
const CIVILIAN_EVENING := 93.75
const MAP_HALF_WIDTH := 255.0
const MAP_HALF_DEPTH := 195.0
const GROUND_HALF_WIDTH := MAP_HALF_WIDTH+5.0
const GROUND_HALF_DEPTH := MAP_HALF_DEPTH+5.0
const OuterAreas := preload("res://OuterAreas.gd")
var outer_areas := OuterAreas.new()
const ForestRanger := preload("res://ForestRanger.gd")
var forest := ForestRanger.new()
const BogTown := preload("res://BogTown.gd")
const MaplePark := preload("res://MaplePark.gd")
const Westwood := preload("res://Westwood.gd")
const WestwoodMarket := preload("res://WestwoodMarket.gd")
const ShopLife := preload("res://ShopLife.gd")
var shop_life := ShopLife.new()
const EscapePod := preload("res://EscapePod.gd")
var escape_pod := EscapePod.new()
var recall_button: Button
const HouseCoOwner := preload("res://HouseCoOwner.gd")
var house_co_owner := HouseCoOwner.new()
var starter_home := false
const NorthsideCliffs := preload("res://NorthsideCliffs.gd")
const Southside := preload("res://Southside.gd")
var bog_town := BogTown.new()
var maple_park := MaplePark.new()
var westwood := Westwood.new()
var northside := NorthsideCliffs.new()
var southside := Southside.new()
const TownSocial := preload("res://TownSocial.gd")
var social := TownSocial.new()
const AlienTechnology := preload("res://AlienTechnology.gd")
var technology := AlienTechnology.new()
const CommunityPlaza := preload("res://CommunityPlaza.gd")
const WeeklyMarket := preload("res://WeeklyMarket.gd")
var weekly_market := WeeklyMarket.new()
const PlazaMerchant := preload("res://PlazaMerchant.gd")
var plaza_merchant := PlazaMerchant.new()
const PersonalAssistant := preload("res://PersonalAssistant.gd")
var pda := PersonalAssistant.new()
const HomeLot := preload("res://HomeLot.gd")
var lot: HomeLot
var indoor_contacts: Array[Dictionary] = []
var outfit_button: Button
var westwood_cache_day := 0
var westwood_cache_mask := 0
var eastbank_trade_day := 0
var southside_swap_day := 0
var ranger_recovered := false
const ROAD_END := 236.0
const TRAFFIC_EDGE := 280.0
const TRAFFIC_PORTAL := 277.0
const TRAFFIC_MODELS := ["taxi","van","sedan-sports","delivery"]
const CROSSWALK_STOP_LINE := 3.8
const CROSSWALK_BRAKE_RANGE := 6.0
const CROSSWALK_TAIL_CLEARANCE := 2.0
var traffic_spawn_timer := 9.0
const WestDistricts := preload("res://WestDistricts.gd")
const BRIDGES := [WestDistricts.OLD_BRIDGE_X,-145.0,-53.0,60.0,145.0,OuterAreas.EAST_FOOTBRIDGE]
var office_door_user: Node3D
var customer: Node3D
var phase := 0
var patience := 0.0
var until_customer := 1
var offer := 1.0
var panel: VBoxContainer
var sale_back: PanelContainer
var request_label: Label
var sold := 0
var stock := 21
var items := ["Lemonade","Candy bar","Mystery DVD"]
var costs := [.25,.70,1.50]
var prices := [1.0,1.25,3.0]
var inventory := [8,10,3]
var item := 0
var personality := 0
var personalities := ["Mad","Sad","Unpredictable","Broke","Bargain hunter","In a hurry","Generous"]
var mood := ""
var budget := 0.0
var counters := 0
var wallet := 20.0
var reputation := 50
var day := 1
var day_time := 0.0
const DAY_CLOCK_RATE := .4/1.30
var daily_profit := 0.0
var closed := false
var status_label: Label
var day_bar: ProgressBar
var stand_title: Button
var stand_name := "My Street Stand"
var business_heading: Label
var customer_gap := 0.0
var night_panel: VBoxContainer
var sunlight: DirectionalLight3D
var view_camera: Camera3D
var camera_focus := Vector3(0,0,-1)
var fingers: Dictionary = {}
var camera_home: Button
var house_wall: MeshInstance3D
var upgraded := false
var property_tier := 1
var shack := Node3D.new()
var stand := Node3D.new()
var tent := Node3D.new()
var shed := Node3D.new()
var crate := Node3D.new()
var upgrade_button: Button

func sync_property():
	tent.visible = property_tier == 1
	shed.visible = property_tier == 2
	shack.visible = property_tier >= 3
	crate.hide()
	stand.hide()
	roof_damage.visible = not upgraded

func starter_assets():
	for n in [tent,shed,crate]:
		add_child(n)
	exterior_canvas = mesh_at(PrismMesh.new(),Vector3(-2,.95,-4),Color("#b78c51"),tent)
	exterior_canvas.scale = Vector3(2.8,2,3.2)
	var flap := mesh_at(PrismMesh.new(),Vector3(-2,.78,-2.38),Color("#554638"),tent)
	flap.scale = Vector3(1.4,1.6,.08)
	var hut := BoxMesh.new()
	hut.size = Vector3(3.2,2.1,2.7)
	mesh_at(hut,Vector3(-2,1.05,-4),Color("#8a795e"),shed)
	var top := mesh_at(PrismMesh.new(),Vector3(-2,2.4,-4),Color("#59666b"),shed)
	top.scale = Vector3(3.6,.8,3)
	var door := BoxMesh.new()
	door.size = Vector3(.85,1.7,.08)
	mesh_at(door,Vector3(-2,.85,-2.62),Color("#554638"),shed)
	var base := BoxMesh.new()
	base.size = Vector3(1.35,.65,.9)
	mesh_at(base,Vector3(0,.33,0),Color("#ad8054"),crate)
	for j in range(5):
		var slat := BoxMesh.new()
		slat.size = Vector3(.09,.48,.04)
		mesh_at(slat,Vector3(-.5+j*.25,.34,.47),Color("#785236"),crate)
	var pole := CylinderMesh.new()
	pole.top_radius = .035
	pole.bottom_radius = .035
	pole.height = 2.5
	mesh_at(pole,Vector3(-.5,1.25,0),Color("#77736b"),crate)
	var umbrella := CylinderMesh.new()
	umbrella.top_radius = .05
	umbrella.bottom_radius = 1.35
	umbrella.height = .48
	umbrella.radial_segments = 8
	mesh_at(umbrella,Vector3(-.5,2.45,0),Color("#d47b43"),crate)
	for j in range(3):
		ball(Vector3(-.25+j*.23,.77,.15),Vector3(.18,.18,.18),Color("#f9d52e"),crate)
	var note := Label3D.new()
	note.text = "LEMONADE $1"
	note.font_size = 48
	note.pixel_size = .004
	note.position = Vector3(0,.42,.49)
	crate.add_child(note)
	sync_property()

var roof_damage: Node3D
var rain_today := false
var rain_mesh: MultiMeshInstance3D
var rain_time := 0.0
var rain_loss := 0

func choose_weather():
	rain_today = randf() < .25 or day%AlienTechnology.STORM_INTERVAL==0
	rain_mesh.visible = rain_today
	rain_loss = 0

func water_damage():
	if not rain_today or upgraded or property_tier < 3:
		return
	for n in range(inventory.size()):
		var lost := mini(int(inventory[n]),randi_range(0,2))
		inventory[n] -= lost
		stock -= lost
		rain_loss += lost


func refresh_offer():
	request_label.text = "%s | %d left\nOffer: $%.2f\nStock: %d | Ask: $%.2f\n%s • %s" % [items[item],inventory[item],offer,stock,prices[item],personalities[personality],mood]

func refresh_status():
	day_bar.value = day_time
	status_label.text = "DAY %d  /  %s\nSales %d   •   Reputation %d%%   •   Stock %d" % [day,"Morning" if day_time < 45 else ("Afternoon" if day_time < 100 else "Evening"),sold,reputation,stock]
	if day % 7 == 0: status_label.text += "\nTrash day • " + ("Collected" if sanitation_done else "Collection today")
	if rain_today: status_label.text += "\nRain • " + ("Roof safe" if upgraded else ("Roof leaking" if property_tier == 3 else "Camping weather"))

func restock():
	if wallet >= 4.9:
		wallet -= 4.9
		inventory[0] += 8
		inventory[1] += 2
		inventory[2] += 1
		stock += 11
		update_night()

var management_screen: ColorRect
var management_summary: Label
var stock_buttons: Array[Button] = []
var price_labels: Array[Label] = []
var daily_revenue := 0.0
var daily_cogs := 0.0
var daily_overhead := 0.0
var daily_purchases := 0.0
var pending_stock := [0,0,0]

func update_night():
	for i in range(shop_buttons.size()):
		shop_buttons[i].text = shop_names[i]+" • "+("Owned" if shop_owned[i] else "$%d | %s" % [shop_prices[i],shop_moods[i]])
		shop_buttons[i].disabled = shop_owned[i] or wallet < shop_prices[i]+10 or reputation < 85
	management_summary.text = "DAY %d  |  Cash $%.2f  |  Reputation %d\nSales $%.2f  •  Product cost $%.2f  •  Operating fee $%.2f  •  Net $%.2f\nOrders $%.2f  •  Weather losses %d  •  %s" % [day,wallet,reputation,daily_revenue,daily_cogs,daily_overhead,daily_profit-daily_overhead,daily_purchases,rain_loss,["Tent","Storage shed","Leaky shack"][property_tier-1]]
	for i in range(3):
		stock_buttons[i].text = "%s: %d in stock | %d incoming | Buy 1 $%.2f" % [items[i],inventory[i],pending_stock[i],costs[i]]
		stock_buttons[i].disabled = wallet < costs[i] or stock+int(pending_stock[0])+int(pending_stock[1])+int(pending_stock[2]) >= [24,40,65][property_tier-1]
		price_labels[i].text = "$%.2f" % prices[i]
	var price: int = [85,240,100][property_tier-1]
	var required_day: int = [4,10,12][property_tier-1]
	var required_rep: int = [58,75,80][property_tier-1]
	upgrade_button.text = "Roof repaired" if upgraded else "%s $%d  |  Day %d+  |  Rep %d+" % [["Buy shed","Buy shack","Repair roof"][property_tier-1],price,required_day,required_rep]
	upgrade_button.disabled = upgraded or wallet < price+10 or day < required_day or reputation < required_rep

func order_product(i: int):
	if stock_buttons[i].disabled: return
	wallet -= costs[i]
	daily_purchases += costs[i]
	pending_stock[i] += 1
	update_night()

func change_price(i: int, amount: float):
	prices[i] = snappedf(clampf(prices[i]+amount,.25,8.0),.01)
	update_night()

func management_button(label_text: String, parent: Control) -> Button:
	var button := Button.new()
	button.text = label_text
	button.custom_minimum_size = Vector2(0,36)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(button)
	return button

func next_day():
	closed = false
	day += 1
	reset_sanitation()
	roll_shop_moods()
	choose_weather()
	day_time = 0
	sold = 0
	daily_profit = 0
	daily_revenue = 0
	daily_cogs = 0
	daily_overhead = 0
	daily_purchases = 0
	postal_delivered = false
	postal_step = 0
	if is_instance_valid(postal_worker):
		postal_worker.position = postal_path[0]
		postal_worker.hide()
	management_screen.hide()
	night_panel.hide()
	reset_camera()
	camera_home.show()
	refresh_status()

func upgrade_house():
	var price: int = [85,240,100][property_tier-1]
	if not upgrade_button.disabled and wallet >= price+10 and not upgraded:
		wallet -= price
		if property_tier < 3:
			property_tier += 1
		else:
			upgraded = true
		sync_property()
		update_night()

var direction := 1.0

func finish_sale(accepted: bool):
	if phase != 2:
		return
	if accepted and inventory[item] > 0:
		inventory[item] -= 1
		stock -= 1
		sold += 1
		trash_units += 1
		wallet += offer
		daily_revenue += offer
		daily_cogs += costs[item]
		daily_profit += offer-costs[item]
		reputation = mini(100,reputation+1)
	refresh_status()
	if customer.has_meta("head"):
		customer.get_meta("head").material_override.albedo_color = customer.get_meta("skin")
	phase = 3
	sale_back.hide()

func haggle():
	if phase != 2:
		return
	counters += 1
	match personality:
		0:
			patience -= 4.0
			mood = "Furious"
			if randf() < .2: offer += .15
		1:
			if randf() < .55:
				offer += .15
				mood = "Hopeful"
			else:
				mood = "Disappointed"
				patience -= 2.0
		2:
			offer = maxf(.05, snappedf(offer + [-.25,-.10,.15,.40].pick_random(),.01))
			mood = ["Excited","Annoyed","Confused"].pick_random()
			if randf() < .15: patience = 0
		3:
			offer = minf(budget,offer + .05)
			mood = "Out of money" if offer >= budget else "Counting coins"
		4:
			if counters % 2 == 0:
				offer += .10
				mood = "Considering"
			else:
				mood = "Holding firm"
			patience -= 1.0
		5:
			patience -= 2.5
			if randf() < .5: offer += .15
			mood = "Impatient"
		6:
			offer += .20
			mood = "Happy"
	refresh_offer()
	if patience <= 0: finish_sale(false)

const DistrictArt := preload("res://DistrictArt.gd")
var district_art := DistrictArt.new()
const TownLandscape := preload("res://TownLandscape.gd")
var landscape := TownLandscape.new()

var surface_textures: Dictionary = {}

func surface_texture(tint: Color) -> ImageTexture:
	var key := tint.to_html()
	if surface_textures.has(key):
		return surface_textures[key]
	var noise := FastNoiseLite.new()
	noise.seed = 42
	noise.frequency = .12
	var img := Image.create(128,128,false,Image.FORMAT_RGB8)
	for y in range(128):
		for x in range(128):
			var v := noise.get_noise_2d(x,y)*.065
			img.set_pixel(x,y,Color(clampf(.88+v,0,1),clampf(.88+v,0,1),clampf(.88+v,0,1)))
	var tex := ImageTexture.create_from_image(img)
	surface_textures[key] = tex
	return tex

func mesh_at(mesh: Mesh, p: Vector3, tint: Color, parent: Node3D = self) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	if parent.has_meta("no_character_shadow") or (parent.get_parent() is Node3D and parent.get_parent().has_meta("no_character_shadow")):
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.roughness = 1.0
	mat.diffuse_mode = BaseMaterial3D.DIFFUSE_BURLEY
	mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	if mesh is BoxMesh and mesh.size.x > 100 and mesh.size.z > 100:
		mat.albedo_texture = surface_texture(tint)
		mat.uv1_scale = Vector3(24,24,24)
	node.material_override = district_art.surface("asphalt",tint) if tint==DistrictArt.ASPHALT else mat
	parent.add_child(node)
	node.position = p
	return node

var box_meshes: Dictionary = {}
var ball_mesh := SphereMesh.new()

func box(p: Vector3, dimensions: Vector3, tint: Color) -> MeshInstance3D:
	if not box_meshes.has(dimensions):
		var mesh := BoxMesh.new()
		mesh.size = dimensions
		box_meshes[dimensions] = mesh
	return mesh_at(box_meshes[dimensions],p,tint)

func ball(p: Vector3, dimensions: Vector3, tint: Color, parent: Node3D = self) -> MeshInstance3D:
	var n := mesh_at(ball_mesh,p,tint,parent)
	n.scale = dimensions
	return n

func group_since(parent: Node3D, start: int):
	var nodes := get_children().slice(start)
	add_child(parent)
	for n in nodes:
		n.reparent(parent)

func _ready():
	ball_mesh.radial_segments = 12
	ball_mesh.rings = 6
	var env := WorldEnvironment.new()
	day_environment = env
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("#b9def5")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("#fff1de")
	env.environment.ambient_light_energy = 0.48
	add_child(env)
	var sun := DirectionalLight3D.new()
	sunlight = sun
	add_child(sun)
	sun.rotation_degrees = Vector3(-55,-35,0)
	sun.shadow_enabled = true
	sun.light_energy = 0.65
	sun.directional_shadow_max_distance = 32.0
	sun.shadow_opacity = .35
	sun.shadow_bias = .12
	sun.shadow_normal_bias = 1.2
	var camera := Camera3D.new()
	view_camera = camera
	add_child(camera)
	camera.position = Vector3(12,30,43)
	camera.look_at(Vector3(0,0,-1))
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.near = .1
	camera.far = 1400.0
	camera.size = 35.0
	camera.current = true
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED
	OuterAreas.build_land(self,GROUND_HALF_WIDTH,GROUND_HALF_DEPTH)
	var paving := PackedVector3Array()
	for i in range(-162,163): paving.append(Vector3(i*1.2,0,1.55))
	repeated_road_boxes(paving,Vector3(1.17,.22,1.6),Color("#b5ada0"))
	var stand_start := get_child_count()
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
	group_since(stand,stand_start)
	# Load pre-imported Godot scenes, not runtime GLTF files.
	var variants := ["a","d","n"]
	var locations := [-22.0,22.0,34.0]
	for i in range(locations.size()):
		var hx: float = locations[i]
		var path := "res://houses/building-type-%s.glb" % next_house_design()
		var model: Node3D = null
		if ResourceLoader.exists(path, "PackedScene"):
			var packed := load(path) as PackedScene
			if packed != null:
				model = packed.instantiate() as Node3D
		if model != null:
			add_child(model)
			model.scale = Vector3.ONE * 4.8
			model.position = Vector3(hx,0,-6)
			model.rotation.y = PI
			vary_roof(model,[Color("#a66e54"),Color("#55788a"),Color("#78805a")][i])
		else:
			push_warning("Suburban model failed to load: " + variants[i])
			box(Vector3(hx,1.65,-6),Vector3(6,3.3,4),Color("#e8e3d7"))
			var fallback_roof := mesh_at(PrismMesh.new(),Vector3(hx,3.9,-6),Color("#475969"))
			fallback_roof.scale = Vector3(6.5,1.5,4.5)

	var shack_start := get_child_count()
	house_wall = box(Vector3(-2,1.45,-5),Vector3(5.6,2.9,3.4),Color("#8e8875"))
	var roof := mesh_at(PrismMesh.new(),Vector3(-2,3.45,-5),Color("#65594e"))
	roof.scale = Vector3(6.1,1.5,3.9)
	roof_damage = Node3D.new()
	add_child(roof_damage)
	var hole := box(Vector3(-.65,3.88,-4.15),Vector3(2.5,.08,1.65),Color("#292725"))
	hole.rotation_degrees.x = 0
	hole.rotation_degrees.z = -26
	hole.reparent(roof_damage)
	for j in range(4):
		var broken := box(Vector3(-1.35+j*.42,3.94,-4.15),Vector3(.15,.12,.96),Color("#9a7958"))
		broken.rotation_degrees = Vector3(0,0,-26+j*5)
		broken.reparent(roof_damage)
	group_since(shack,shack_start)
	# Lightweight instanced rain streaks.
	rain_mesh = MultiMeshInstance3D.new()
	var drops := MultiMesh.new()
	drops.transform_format = MultiMesh.TRANSFORM_3D
	var streak := BoxMesh.new()
	streak.size = Vector3(.025,.35,.025)
	var rain_mat := StandardMaterial3D.new()
	rain_mat.albedo_color = Color("#a5c7dc")
	rain_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	streak.material = rain_mat
	drops.mesh = streak
	drops.instance_count = 720
	rain_mesh.multimesh = drops
	add_child(rain_mesh)
	rain_mesh.hide()

	var facade_start := get_child_count()
	box(Vector3(-2,1,-3.25),Vector3(.85,2,.12),Color("#77513b"))
	for x in [-3.65,-.35]:
		box(Vector3(x,1.65,-3.25),Vector3(1.1,1.1,.14),Color("#746b5b"))
		box(Vector3(x,1.65,-3.15),Vector3(.88,.88,.08),Color("#536a72"))
	for j in range(9):
		box(Vector3(-2,.22+j*.29,-3.19),Vector3(5.5,.035,.05),Color("#615b50"))
	for j in range(3):
		var plank := box(Vector3(-3.65,1.4+j*.27,-3.04),Vector3(1.35,.17,.09),Color("#8c7356"))
		plank.rotation_degrees.z = -8+j*7
	box(Vector3(-2,.015,-1.85),Vector3(1.05,.08,2.8),Color("#d6c6aa"))
	for n in get_children().slice(facade_start):
		n.reparent(shack)
	var canopy_start := get_child_count()
	box(Vector3(0,3.02,0),Vector3(3.1,.16,1.8),Color("#f5cf49"))
	for i in range(5):
		box(Vector3(-1.24+i*.62,3.12,0),Vector3(.31,.06,1.8),Color("#fff5d5"))
	for i in range(4):
		ball(Vector3(-.8+i*.25,1.52,.35),Vector3(.2,.2,.2),Color("#f9d52e"))
	box(Vector3(.65,1.65,0),Vector3(.4,.45,.4),Color("#f7e6a0"))
	for n in get_children().slice(canopy_start):
		n.reparent(stand)
	var main_asphalt := box(Vector3(0,-.03,4.7),Vector3((TRAFFIC_EDGE+1)*2,.15,4.4),Color("#515462"))
	main_asphalt.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var lane_marks := PackedVector3Array()
	for i in range(-floori(TRAFFIC_EDGE/1.8),floori(TRAFFIC_EDGE/1.8)+1):
		var at := Vector3(i*1.8,.06,4.7)
		if absf(absf(at.x)-108.0)>3.0 and absf(absf(at.x)-145.0)>3.0 and absf(absf(at.x)-OuterAreas.FOREST_CROSSING)>1.30:
			lane_marks.append(at)
	repeated_road_boxes(lane_marks,Vector3(.9,.025,.08),Color("#f4df9a"),true)
	for x in [-225.0,225.0]:
		for i in range(6):
			box(Vector3(x,.081,3.05+i*.66),Vector3(1.83,.024,.31),Color("#ddd5c2"))
	for x in [-9.5,9.5]:
		imported_prop("tree-oak",Vector3(x,0,-2.8),3.8,self)

	var car_index := 0
	for hx in [-22.0,22.0,34.0]:
		box(Vector3(hx+3.8,.01,-.5),Vector3(2.4,.08,5.4),Color("#aaa9a2"))
		var car_path: String = ["sedan","suv","sedan-sports"][car_index]
		if not imported_prop(car_path, Vector3(hx+3.8,.06,-.5), 3.1, self):
			box(Vector3(hx+3.8,.45,-.5),Vector3(1.65,.7,3.1),Color("#476e91"))
		car_index += 1
	# Painted curbs and handmade garden details.
	for curb in [Vector2(-90,11.7),Vector2(26.3,90)]:
		box(Vector3((curb.x+curb.y)/2,.05,2.42),Vector3(curb.y-curb.x,.22,.18),Color("#a79a89"))
	for segment in [Vector2(-90,-27.3),Vector2(-20.7,20.7),Vector2(27.3,55.8),Vector2(62.2,90)]:
		if segment.x==-90:
			for curb in [Vector2(-90,-88.3),Vector2(-73.7,-27.3)]:
				box(Vector3((curb.x+curb.y)/2,.03,6.98),Vector3(curb.y-curb.x,.18,.18),Color("#a79a89"))
		else:
			box(Vector3((segment.x+segment.y)/2,.03,6.98),Vector3(segment.y-segment.x,.18,.18),Color("#a79a89"))
	for hx in [-22.0,22.0,34.0]:
		if hx!=22.0:
			for j in range(9):
				var px: float = hx-3.2+j*.32
				box(Vector3(px,.38,1.0),Vector3(.19,.76,.13),Color("#eee2ce"))
			box(Vector3(hx-1.92,.48,1.0),Vector3(2.8,.13,.12),Color("#eee2ce"))
		for j in range(7):
			var fx: float = hx-2.7+j*.35
			ball(Vector3(fx,.19,-2.5),Vector3(.45,.38,.45),Color("#416c4a"))
			ball(Vector3(fx,.43,-2.5),Vector3(.19,.16,.19),Color("#e69b83") if j%2==0 else Color("#eac66d"))
	for tx in [-24.0,26.0]:
		imported_prop("tree-oak-dark",Vector3(tx,0,-2.8),4.0,self)
	var decor_start := get_child_count()
	for j in range(8):
		box(Vector3(-1.12+j*.32,.65,.68),Vector3(.035,1.15,.04),Color("#76513e"))
	for j in range(5):
		ball(Vector3(-1.1+j*.55,2.86,.78),Vector3(.13,.13,.13),Color("#f7c66b"))
	for n in get_children().slice(decor_start):
		n.reparent(stand)
	starter_assets()
	for booth in [crate,stand]:
		booth.scale = Vector3.ONE * 1.5
		booth.position = Vector3(0,0,-4)
	for home in [tent,shed,shack]:
		home.position.z -= 10.0
	# Replace primitive tent only once its imported replacement exists.
	var old_tent := tent.get_children()
	if imported_prop("tent-detailedopen",Vector3(-2,0,-4),3.2,tent):
		for child in old_tent:
			child.queue_free()
		var model := tent.get_child(-1)
		exterior_canvas = model.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
		exterior_canvas_base = exterior_canvas.mesh.surface_get_material(0) as StandardMaterial3D
		var bounds := exterior_canvas.global_transform * exterior_canvas.get_aabb()
		tent_footprint = Rect2(Vector2(bounds.position.x,bounds.position.z),Vector2(bounds.size.x,bounds.size.z)).grow(-.12)
	else:
		exterior_canvas_base = exterior_canvas.material_override as StandardMaterial3D
		exterior_canvas.material_override = null
		var center := tent.to_global(Vector3(-2,0,-4))
		tent_footprint = Rect2(Vector2(center.x-1.4,center.z-1.6),Vector2(2.8,3.2))
	# Fill the opposite verge and add street furniture.
	for segment in [Vector2(-90,-27.3),Vector2(-20.7,20.7),Vector2(27.3,55.8),Vector2(62.2,90)]:
		box(Vector3((segment.x+segment.y)/2,.01,8),Vector3(segment.y-segment.x,.12,1.8),Color("#b5ada0"))
	for hx in range(-18,19,6):
		for j in range(3):
			ball(Vector3(hx+j*.65,.28,9),Vector3(.9,.65,.8),Color("#557d49"))
	for hx in [-17.0,-7.0,6.0,16.0]:
		box(Vector3(hx,1.5,3.0),Vector3(.09,3,.09),Color("#48545b"))
		box(Vector3(hx,3,3.35),Vector3(.28,.16,.8),Color("#48545b"))
		box(Vector3(hx,2.89,3.6),Vector3(.24,.08,.35),Color("#ffe4a1"))
	district_art.storefronts(self)
	district_art.starter_yard(self)
	build_loop_road()
	build_backyards()
	blueprint_details()
	seed_frontage_traffic()
	build_town_exits()
	neighborhood_details()
	street_polish()
	garden_finish()
	build_office()
	final_neighborhood()
	build_neighborhood_part_one()
	improve_business_access()
	build_wild_edges()
	build_living_town()
	build_main_crosswalks()
	build_shop_owners()
	build_laundry_crew()
	build_new_destinations()
	build_riverside_district()
	build_outer_loop()
	build_outer_districts()
	outer_areas.build(self)
	landscape.stitch_town(self)
	build_road_network()
	build_bus_routes()
	patrols.setup(self,bus_graph)
	setup_ambulance()
	build_sanitation()
	build_residential_details()
	build_community_update()
	build_fishing_shop()
	build_laundry_visitors()
	for i in range(16):
		var person := Node3D.new()
		add_child(person)
		person.position = Vector3(-38+i*5.0+randf_range(-1,1),0,1.55+randf()*.55)
		person.scale = Vector3.ONE*randf_range(.72,.88)
		person.set_meta("speed",randf_range(2.0,3.0))
		person.set_meta("walk_dir",1.0 if i%2==0 else -1.0)
		person.set_meta("day_spawn",person.position)
		build_cozy_person(person,[Color("#769db9"),Color("#bd7759"),Color("#55865b"),Color("#ad83b4")].pick_random())
		walkers.append(person)
		if person.has_meta("gobkit_model"): continue
		var hat_color: Color = [Color("#b84e48"),Color("#386b9b"),Color("#d5a449"),Color("#78518c"),Color("#466e50")].pick_random()
		match i % 5:
			0:
				ball(Vector3(0,1.65,0),Vector3(.69,.32,.69),hat_color,person)
				ball(Vector3(0,1.57,.34),Vector3(.57,.075,.55),hat_color,person)
			1:
				ball(Vector3(0,1.67,0),Vector3(.68,.44,.68),hat_color,person)
				ball(Vector3(0,1.91,0),Vector3(.18,.18,.18),Color("#f0d7b2"),person)
			2:
				ball(Vector3(0,1.6,0),Vector3(.96,.09,.96),hat_color,person)
				ball(Vector3(0,1.74,0),Vector3(.56,.38,.56),hat_color,person)
			3:
				ball(Vector3(0,1.65,0),Vector3(.7,.32,.7),hat_color,person)
				ball(Vector3(0,1.58,-.34),Vector3(.55,.075,.55),hat_color,person)
		if i%3==0:
			ball(Vector3(0,.86,-.28),Vector3(.48,.58,.28),hat_color,person)
	var hud := CanvasLayer.new()
	add_child(hud)
	var hud_back := Panel.new()
	hud_back.position = Vector2(12,12)
	hud_back.size = Vector2(440,148)
	hud_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var wood := StyleBoxFlat.new()
	wood.bg_color = Color("#39291fee")
	wood.border_color = Color("#d9a15b")
	wood.set_border_width_all(3)
	wood.set_corner_radius_all(16)
	hud_back.add_theme_stylebox_override("panel",wood)
	hud.add_child(hud_back)
	var label := Button.new()
	stand_title = label
	var cfg := ConfigFile.new()
	if cfg.load("user://business.cfg") == OK:
		stand_name = str(cfg.get_value("business","name",stand_name))
	label.text = stand_name + ("  ✎" if not cfg.has_section_key("business","name") else "")
	label.pressed.connect(rename_stand)
	label.size = Vector2(416,40)
	label.add_theme_stylebox_override("normal",StyleBoxEmpty.new())
	label.position = Vector2(24,24)
	label.add_theme_font_size_override("font_size",32)
	label.add_theme_color_override("font_color",Color("#ffd477"))
	label.add_theme_color_override("font_outline_color",Color("#24372d"))
	label.add_theme_constant_override("outline_size",6)
	hud.add_child(label)
	status_label = Label.new()
	status_label.position = Vector2(24,69)
	status_label.add_theme_font_size_override("font_size",19)
	status_label.add_theme_color_override("font_outline_color",Color("#24372d"))
	status_label.add_theme_constant_override("outline_size",6)
	hud.add_child(status_label)
	day_bar = ProgressBar.new()
	day_bar.position = Vector2(24,128)
	day_bar.size = Vector2(416,18)
	day_bar.max_value = 150
	day_bar.show_percentage = false
	day_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var track := StyleBoxFlat.new()
	track.bg_color = Color("#365477")
	track.set_corner_radius_all(9)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color("#ffc45b")
	fill.set_corner_radius_all(9)
	day_bar.add_theme_stylebox_override("background",track)
	day_bar.add_theme_stylebox_override("fill",fill)
	hud.add_child(day_bar)
	camera_home = Button.new()
	camera_home.text = "Home view"
	camera_home.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	camera_home.offset_left = -140
	camera_home.offset_right = -16
	camera_home.offset_top = 16
	camera_home.offset_bottom = 54
	hud.add_child(camera_home)
	camera_home.pressed.connect(reset_camera)
	refresh_status()
	sale_back = PanelContainer.new()
	sale_back.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	sale_back.offset_left = 16
	sale_back.offset_right = 270
	sale_back.offset_top = -260
	sale_back.offset_bottom = -16
	var sale_style := StyleBoxFlat.new()
	sale_style.bg_color = Color("#172b28f5")
	sale_style.set_corner_radius_all(14)
	sale_style.set_content_margin_all(12)
	sale_back.add_theme_stylebox_override("panel",sale_style)
	hud.add_child(sale_back)
	panel = VBoxContainer.new()
	panel.add_theme_constant_override("separation",5)
	panel.custom_minimum_size = Vector2(230,0)
	sale_back.add_child(panel)
	request_label = Label.new()
	request_label.add_theme_font_size_override("font_size",16)
	request_label.add_theme_color_override("font_color",Color("#fff6dc"))
	request_label.add_theme_color_override("font_outline_color",Color("#24372d"))
	request_label.add_theme_constant_override("outline_size",5)
	panel.add_child(request_label)
	for action in ["Accept offer","Counter +$0.15","Decline"]:
		var button := Button.new()
		button.text = action
		button.add_theme_font_size_override("font_size",17)
		button.add_theme_color_override("font_color",Color("#fff9ed"))
		for state in ["normal","hover","pressed"]:
			var style := StyleBoxFlat.new()
			style.bg_color = Color("#24734e") if action == "Accept offer" else (Color("#b16b29") if action == "Counter +$0.15" else Color("#884b48"))
			if state == "pressed": style.bg_color = style.bg_color.darkened(.2)
			style.set_corner_radius_all(12)
			style.set_border_width_all(2)
			style.border_color = Color("#ffffff55")
			button.add_theme_stylebox_override(state,style)
		button.custom_minimum_size = Vector2(230,32)
		panel.add_child(button)
		if action == "Accept offer":
			button.pressed.connect(func(): finish_sale(true))
		elif action == "Decline":
			button.pressed.connect(func(): finish_sale(false))
		else:
			button.pressed.connect(haggle)
	sale_back.hide()
	management_screen = ColorRect.new()
	hud.add_child(management_screen)
	management_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	management_screen.color = Color("#15251f")
	var margin := MarginContainer.new()
	management_screen.add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for edge in ["left","right","top","bottom"]:
		margin.add_theme_constant_override("margin_"+edge,20)
	var scroll := ScrollContainer.new()
	margin.add_child(scroll)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	night_panel = VBoxContainer.new()
	night_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	night_panel.add_theme_constant_override("separation",8)
	scroll.add_child(night_panel)
	var heading := Label.new()
	business_heading = heading
	heading.text = stand_name + "  /  BUSINESS DESK"
	heading.add_theme_font_size_override("font_size",25)
	night_panel.add_child(heading)
	management_summary = Label.new()
	management_summary.add_theme_font_size_override("font_size",17)
	management_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	night_panel.add_child(management_summary)
	var section := Label.new()
	section.text = "SUPPLY ORDERS  •  Delivered by mail carrier next day"
	night_panel.add_child(section)
	for i in range(3):
		var row := HBoxContainer.new()
		night_panel.add_child(row)
		var buy := management_button("",row)
		buy.pressed.connect(order_product.bind(i))
		stock_buttons.append(buy)
		var minus := management_button("-",row)
		minus.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		minus.custom_minimum_size.x = 42
		minus.pressed.connect(change_price.bind(i,-.10))
		var price_label := Label.new()
		price_label.custom_minimum_size.x = 65
		row.add_child(price_label)
		price_labels.append(price_label)
		var plus := management_button("+",row)
		plus.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		plus.custom_minimum_size.x = 42
		plus.pressed.connect(change_price.bind(i,.10))
	var upgrade_section := Label.new()
	upgrade_section.text = "PROPERTY  •  Keep $10 in reserve after upgrades"
	night_panel.add_child(upgrade_section)
	upgrade_button = management_button("",night_panel)
	upgrade_button.pressed.connect(upgrade_house)
	for i in range(1):
		var buy_shop := management_button("",night_panel)
		buy_shop.pressed.connect(purchase_shop.bind(i))
		shop_buttons.append(buy_shop)
	var next := management_button("OPEN FOR BUSINESS  /  NEXT DAY",night_panel)
	next.pressed.connect(next_day)
	management_screen.hide()
	hud.hide()
	setup_alien()
	save_defaults = capture_progress()
	if not load_progress(): escape_pod.start_crash()
	spawn_litter()
	save_ready = true

func _process(delta):
	lan_coop.tick(delta)
	if lan_coop.controls_game(): return
	update_alien(delta)
	update_rain(delta)
	if alien.visible and not player_character:
		var moving: bool = absf(alien.get_node("LeftLeg").rotation.x)>.025
		player_art.animate(delta,alien_stride,moving)

func legacy_business_process(delta):
	clock += delta
	update_wild_edges(delta)
	update_civilian_traffic(delta)
	if rain_today:
		for j in range(720):
			var pos := Vector3(camera_focus.x + float(j%36)*2.0-35.0+sin(float(j)*7.1)*.7, fposmod(float(j)*1.73-clock*8.0,14.0),camera_focus.z+float(j/36)*2.7-26.0)
			rain_mesh.multimesh.set_instance_transform(j,Transform3D(Basis.IDENTITY,pos))
	if closed:
		return
	day_time += delta
	update_sanitation(delta)
	customer_gap += delta
	update_office(delta)
	update_local_residents(delta)
	update_living_town(delta)
	update_bike_patrol(delta)
	patrols.step(delta)
	update_shop_owners(delta)
	update_laundry_crew(delta)
	update_laundry_visitors(delta)
	sunlight.light_energy = (.45 if rain_today else .65) if day_time < 100 else lerpf(.45 if rain_today else .65,.15,clampf((day_time-100)/50,0,1))
	refresh_status()
	if day_time >= 150 and phase == 0:
		closed = true
		fingers.clear()
		camera_home.hide()
		water_damage()
		daily_overhead = minf(wallet,1.25+float(property_tier-1)*.75)
		wallet -= daily_overhead
		view_camera.position = Vector3(3,6,4)
		view_camera.look_at(Vector3(-2,1,-8))
		update_night()
		management_screen.show()
		night_panel.show()
		return
	for i in range(walkers.size()):
		var p := walkers[i]
		var dir: float = p.get_meta("walk_dir",1.0 if i%2==0 else -1.0)
		if p == customer:
			if phase == 1:
				p.rotation.y = PI
				p.position = p.position.move_toward(Vector3(0,0,-2.35),delta*2.5)
				p.get_node("LeftLeg").rotation.x = sin(clock*9+i)*.5
				p.get_node("RightLeg").rotation.x = -sin(clock*9+i)*.5
				sync_cozy_arms(p)
				if p.position.distance_to(Vector3(0,0,-2.35)) < .08:
					phase = 2
					p.get_node("LeftLeg").rotation.x = 0
					p.get_node("RightLeg").rotation.x = 0
					sync_cozy_arms(p)
					personality = randi_range(0,6)
					counters = 0
					mood = ["Irritated","Downhearted","Curious","Worried","Confident","Rushed","Happy"][personality]
					patience = [8.0,24.0,16.0,22.0,30.0,6.0,20.0][personality]
					var available: Array[int] = []
					for n in range(inventory.size()):
						if inventory[n] > 0: available.append(n)
					item = available.pick_random()
					var factors: Array = [[.65,.95],[.45,.85],[.25,1.6],[.25,.55],[.4,.7],[.75,1.2],[1.0,1.5]][personality]
					offer = snappedf(prices[item]*randf_range(factors[0],factors[1]),.01)
					budget = offer + .10
					refresh_offer()
					sale_back.show()
			elif phase == 2:
				patience -= delta
				if p.has_meta("head"):
					p.get_meta("head").material_override.albedo_color = Color("#e76b55") if patience < 3 else Color(["#e76b55","#79a9e8","#b58ae8","#b6b6b6","#e6c65b","#f0ad49","#81d28a"][personality])
				if patience < 3 and mood != "About to leave":
					mood = "About to leave"
					refresh_offer()
				if patience <= 0:
					finish_sale(false)
			elif phase == 3:
				p.rotation.y = 0
				p.get_node("LeftLeg").rotation.x = sin(clock*9+i)*.5
				p.get_node("RightLeg").rotation.x = -sin(clock*9+i)*.5
				sync_cozy_arms(p)
				p.position = p.position.move_toward(Vector3(0,0,2.2),delta*2.5)
				if p.position.distance_to(Vector3(0,0,2.2)) < .08:
					customer = null
					phase = 0
			continue
		if phase == 0 and stock > 0 and day_time < 150 and customer_gap > 12.0 and absf(p.position.x) < 12 and p.position.z < 3:
			customer = p
			phase = 1
			customer_gap = 0.0
			until_customer = randi_range(1,5)
			continue
		if walk_crossing(p,delta,i): continue
		var old_x := p.position.x
		var pace: float = p.get_meta("speed")
		for other in walkers:
			if other==p: continue
			var gap := (other.position.x-p.position.x)*dir
			if gap>0 and gap<.85 and absf(other.position.z-p.position.z)<.5 and other.get_meta("walk_dir",1.0)==dir: pace = minf(pace,float(other.get_meta("speed"))*.85)
		p.position.x += delta*pace*dir
		if phase == 0 and day_time < 150 and stock > 0 and p.position.z < 3 and old_x* p.position.x <= 0:
			until_customer -= 1
			if until_customer <= 0:
				customer = p
				phase = 1
				until_customer = randi_range(1,5)
				customer_gap = 0.0
		if absf(p.position.x) > 89:
			p.position.x = -dir*89
			p.position.z = 2.2 if randf()<.6 else 8.0
			p.set_meta("crossed",false)
		p.position.y = abs(sin(clock*9+i))*0.06
		p.rotation.y = dir*PI/2
		p.get_node("LeftLeg").rotation.x = sin(clock*9+i)*.5
		p.get_node("RightLeg").rotation.x = -sin(clock*9+i)*.5
		sync_cozy_arms(p)

var prop_scenes: Dictionary = {}
var vegetation_materials: Dictionary = {}

func prop_scene(path: String) -> PackedScene:
	if not prop_scenes.has(path):
		prop_scenes[path] = load(path) as PackedScene if ResourceLoader.exists(path,"PackedScene") else null
	return prop_scenes[path]

func imported_prop(asset: String, pos: Vector3, extent: float, parent: Node3D) -> bool:
	var tree := asset.begins_with("tree")
	var site := parent.to_global(pos) if tree else pos
	if tree and park_road_clearance(site): return false
	if tree and OuterAreas.EAST_FOREST.grow(7.0).has_point(Vector2(site.x,site.z)) and not cover_is_clear(site,extent*.4):
		return false
	var path := "res://visuals/" + asset + ".glb"
	if asset.begins_with("city/"):
		path = "res://city_kit/" + asset.trim_prefix("city/") + ".glb"
	var packed := prop_scene(path)
	if packed == null:
		return false
	var model := packed.instantiate() as Node3D
	if model == null:
		return false
	var holder := Node3D.new()
	parent.add_child(holder)
	holder.add_child(model)
	var bounds := AABB()
	var found := false
	for child in model.find_children("*","MeshInstance3D",true,false):
		var mesh_node := child as MeshInstance3D
		if asset.begins_with("tree") or asset == "plant-bush":
			for surface in range(mesh_node.mesh.get_surface_count()):
				var original := mesh_node.mesh.surface_get_material(surface) as StandardMaterial3D
				if original != null:
					var key := original.get_instance_id()
					if not vegetation_materials.has(key):
						var mat := original.duplicate() as StandardMaterial3D
						mat.albedo_color = Color("#795238") if original.albedo_color.r > original.albedo_color.g * 1.1 else Color("#688954")
						vegetation_materials[key] = mat
					mesh_node.set_surface_override_material(surface,vegetation_materials[key])
		var local_transform := holder.global_transform.affine_inverse() * mesh_node.global_transform
		var mesh_bounds: AABB = local_transform * mesh_node.get_aabb()
		bounds = bounds.merge(mesh_bounds) if found else mesh_bounds
		found = true
	var span := maxf(bounds.size.x,maxf(bounds.size.y,bounds.size.z))
	if not found or span < .001:
		holder.queue_free()
		return false
	var factor := extent / span
	holder.scale = Vector3.ONE * factor
	holder.position = pos - Vector3(bounds.get_center().x,bounds.position.y,bounds.get_center().z) * factor
	if tree:
		var radius := maxf(bounds.size.x,bounds.size.z)*factor*.5
		register_cover(site,radius,maxf(.22,radius*.26))
	return true

func build_backyards():
	# Enclose the actual rear gardens, rather than fencing in front of furniture.
	for hx in [-22.0,22.0,34.0]:
		for j in range(13):
			box(Vector3(hx-5.2+j*.8,.55,-16),Vector3(.72,1.1,.12),Color("#d9c9ad"))
		for side in [-1.0,1.0]:
			for j in range(10):
				box(Vector3(hx+side*5.5,.55,-15.6+j*.8),Vector3(.12,1.1,.72),Color("#d9c9ad"))
		imported_prop("tree-oak-dark",Vector3(hx-3.7,0,-14),3.4,self)
	for x in [-10.1,10.1]:
		for j in range(3):
			imported_prop("plant-bush",Vector3(x,0,-7.5-j*1.3),.65,self)

func build_loop_road():
	var curve := Curve3D.new()
	curve.add_point(Vector3(-24,.05,6.65),Vector3.ZERO,Vector3(0,0,6))
	curve.add_point(Vector3(-21,.05,23),Vector3(-4,0,-5),Vector3(4,0,5))
	curve.add_point(Vector3(0,.05,28),Vector3(-8,0,0),Vector3(8,0,0))
	curve.add_point(Vector3(21,.05,23),Vector3(-4,0,5),Vector3(4,0,-5))
	curve.add_point(Vector3(24,.05,6.65),Vector3(0,0,6),Vector3.ZERO)
	curve.bake_interval = .3
	side_route = curve
	var pts := curve.get_baked_points()
	for width in [3.2,2.2]:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var edges: Array[Vector3] = []
		for i in range(pts.size()):
			var tangent := pts[mini(i+1,pts.size()-1)]-pts[maxi(i-1,0)]
			var side := Vector3(-tangent.z,0,tangent.x).normalized()*float(width)
			var p := pts[i] + Vector3(0,.035 if width < 3 else 0,0)
			edges.append(p-side)
			edges.append(p+side)
		for i in range(pts.size()-1):
			var j := i*2
			for v in [edges[j],edges[j+1],edges[j+3],edges[j],edges[j+3],edges[j+2]]:
				st.add_vertex(v)
		st.generate_normals()
		var road := mesh_at(st.commit(),Vector3.ZERO,Color("#515462") if width < 3 else Color("#b5ada0"))
		road.material_override.cull_mode = BaseMaterial3D.CULL_DISABLED
		road.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		road.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in range(2,pts.size()-2,7):
		var dash := box(pts[i]+Vector3(0,.06,0),Vector3(.08,.025,.8),Color("#f4df9a"))
		var tangent := pts[i+1]-pts[i]
		dash.rotation.y = atan2(tangent.x,tangent.z)

func blueprint_details():
	# Continuous property boundary with open frontage for customers.
	for x in [-13.0,13.0]:
		for j in range(20):
			box(Vector3(x,.55,-.5-j*.9),Vector3(.12,1.1,.78),Color("#e2d9c6"))
		box(Vector3(x,.78,-9),Vector3(.14,.12,18),Color("#b4a28a"))
	for j in range(29):
		box(Vector3(-12.6+j*.9,.55,-19),Vector3(.78,1.1,.12),Color("#e2d9c6"))
	box(Vector3(0,.78,-19),Vector3(26,.12,.14),Color("#b4a28a"))
	for x in [-8.0,7.0]:
		box(Vector3(x,.04,20.5),Vector3(11,.12,6),Color("#aaa69c"))
		for j in range(5):
			box(Vector3(x-4+j*2,.115,22),Vector3(.08,.02,2.6),Color("#e5dfcf"))
		for side in [-1.0,1.0]:
			box(Vector3(x+side*3.95,1.65,15),Vector3(.15,3.3,4.7),Color("#a59c8c"))
		if x > 0: continue
		box(Vector3(x+4,.65,23),Vector3(.12,1.3,.12),Color("#806b50"))
		box(Vector3(x+4,1.35,23),Vector3(1.7,.7,.12),Color("#f0e4d0"))
		var sale := Label3D.new()
		sale.text = "FOR SALE"
		sale.modulate = Color("#a13b31")
		sale.font_size = 48
		sale.pixel_size = .005
		sale.position = Vector3(x+4,1.35,23.08)
		add_child(sale)

func seed_frontage_traffic():
	for x in [-12.0,12.0]:
		for j in range(8):
			ball(Vector3(x,.15,-2-j*1.9),Vector3(.55,.35,.65),Color("#527b3f"))
			ball(Vector3(x,.36,-2-j*1.9),Vector3(.16,.16,.16),Color("#e7c56e"))
	for i in range(4):
		var dir := 1.0 if i%2==0 else -1.0
		spawn_civilian_car(dir,[-87.0,72.0,-42.0,143.0][i],i,i%3)

func spawn_civilian_car(dir: float, x: float, model: int, purpose: int) -> Node3D:
	var car := Node3D.new()
	add_child(car)
	if not imported_prop(TRAFFIC_MODELS[model],Vector3.ZERO,3.1,car):
		room_piece(car,Vector3(0,.46,0),Vector3(1.40,.65,2.88),Color("#a57351"))
		room_piece(car,Vector3(0,.91,-.12),Vector3(1.11,.44,1.32),Color("#81999a"))
	car.position = Vector3(x,.18,5.8 if dir>0 else 3.6)
	car.rotation.y = dir*PI/2
	car.set_meta("dir",dir)
	car.set_meta("trip",purpose if dir>0 else mini(purpose,1))
	car.set_meta("take_loop",purpose>0)
	car.set_meta("tuner",model==2 and purpose==0)
	car.set_meta("drift_wait",randf_range(35.0,75.0))
	car.set_meta("drift_left",0.0)
	traffic.append(car)
	return car

func update_civilian_traffic(delta: float):
	for car in traffic.duplicate():
		advance_traffic(car,delta)
	traffic_spawn_timer -= delta
	if traffic_spawn_timer>0 or traffic.size()>=9: return
	var dir := 1.0 if randf()<.5 else -1.0
	var x := -dir*TRAFFIC_PORTAL
	for car in traffic:
		if absf(car.position.x-x)<13 and float(car.get_meta("dir"))==dir:
			traffic_spawn_timer = 2.0
			return
	var purpose := 0
	var roll := randf()
	if roll>.58: purpose = 1
	if roll>.84: purpose = 2
	spawn_civilian_car(dir,x,randi_range(0,TRAFFIC_MODELS.size()-1),purpose)
	traffic_spawn_timer = randf_range(9.0,16.0)

func build_town_exits():
	for side in [-1.0,1.0]:
		var shoulder := box(Vector3(side*264,-.14,4.7),Vector3(37,.24,15),Color("#6d905c"))
		shoulder.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		box(Vector3(side*263,-.03,4.7),Vector3(37,.11,6.4),Color("#a79b82"))
		for lane in [-1.0,1.0]:
			var line := box(Vector3(side*255,.061,4.7+lane*2.02),Vector3(47,.014,.055),Color("#d4c9a0"))
			line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for index in range(6):
			var x: float = side*(234.0+index*6.4)
			box(Vector3(x,.47,8.65),Vector3(.15,.92,.15),Color("#9e896a"))
			box(Vector3(x+side*2.65,.62,8.65),Vector3(5.45,.13,.15),Color("#bfb098"))
			imported_prop("tree-oak-dark",Vector3(x,0,11.3+sin(index*1.56)*1.4),4.8+float(index%2),self)
			imported_prop("tree-oak",Vector3(x+side*1.1,0,-.3-cos(index*.75)*1.5),4.9,self)
		destination_sign("WEST ROAD" if side<0 else "EAST ROAD",Vector3(side*247,1.35,7.65),34)

func neighborhood_details():
	for x in [-24.0,24.0]:
		box(Vector3(x+3.5,1.1,9.2),Vector3(.09,2.2,.09),Color("#777777"))
		var oct := CylinderMesh.new()
		oct.top_radius = .42
		oct.bottom_radius = .42
		oct.height = .08
		oct.radial_segments = 8
		var sign := mesh_at(oct,Vector3(x+3.5,2.2,9.2),Color("#b82e32"))
		sign.rotation_degrees.x = 90
		var word := Label3D.new()
		word.text = "STOP"
		word.font_size = 40
		word.pixel_size = .0045
		word.position = Vector3(x+3.5,2.2,9.26)
		add_child(word)
		box(Vector3(x,.115,9.0),Vector3(3.8,.025,.15),Color("#f4f1df"))
	for hx in [-22.0,22.0,34.0]:
		box(Vector3(hx,0,-12.4),Vector3(5,.12,3.2),Color("#b8a58e"))
		box(Vector3(hx,.85,-12.4),Vector3(2.2,.16,.85),Color("#9b6945"))
		for side in [-1.0,1.0]:
			box(Vector3(hx+side*.8,.4,-12.4),Vector3(.15,.8,.7),Color("#75523c"))
			box(Vector3(hx,.45,-12.4+side*.85),Vector3(2.2,.15,.4),Color("#aa7950"))
		for j in range(6):
			var px: float = hx-3.2+j*1.15
			ball(Vector3(px,.25,-10.9),Vector3(.85,.5,.7),Color("#46753e"))
			ball(Vector3(px,.5,-10.9),Vector3(.25,.22,.25),Color("#e8a2a5") if j%2==0 else Color("#f4d477"))
		box(Vector3(hx+3.4,.15,-13),Vector3(1.6,.3,2.2),Color("#806044"))
		for j in range(4):
			ball(Vector3(hx+3.4,.4,-13.7+j*.45),Vector3(.65,.55,.65),Color("#5d913d"))

func reset_camera():
	fingers.clear()
	camera_focus = Vector3(0,0,-7)
	view_camera.size = 17.0
	view_camera.position = camera_focus + Vector3(36,90,132)
	view_camera.look_at(camera_focus)

func pan_camera(relative: Vector2):
	var units := view_camera.size / maxf(1.0,get_viewport().get_visible_rect().size.y)
	var right := view_camera.global_transform.basis.x
	var forward := -view_camera.global_transform.basis.z
	right.y = 0
	forward.y = 0
	camera_focus += (-right.normalized()*relative.x + forward.normalized()*relative.y)*units
	camera_focus.x = clampf(camera_focus.x,-MAP_HALF_WIDTH,MAP_HALF_WIDTH)
	camera_focus.z = clampf(camera_focus.z,-MAP_HALF_DEPTH,MAP_HALF_DEPTH)
	view_camera.position = camera_focus + map_offset()

func map_offset() -> Vector3:
	return Vector3(36,90,132)*(3.7 if wall_map_open else 1.0)

func _input(event: InputEvent):
	if lan_coop.controls_game():
		if lan_coop.accepts_movement(): joystick_touch(event)
		return
	if not wall_map_open and is_instance_valid(alien) and (not at_home_mode or inside_mode):
		alien_touch(event)
		return
	if event is InputEventScreenTouch and not event.pressed:
		fingers.erase(event.index)

func _unhandled_input(event: InputEvent):
	if lan_coop.controls_game() or forced_player_motion(): return
	if is_instance_valid(options_menu) and options_menu.visible: return
	if is_instance_valid(bus_picker) and bus_picker.visible: return
	if is_instance_valid(appearance_menu) and appearance_menu.visible: return
	if home_computer_open or technology.panel.visible or shop_life.panel.visible or house_co_owner.panel.visible or escape_pod.storage.visible: return
	if social.stage!=TownSocial.Stage.NONE: return
	if event is InputEventScreenTouch or (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT):
		if event.pressed and not wall_map_open and (tap_waiting_bus(event.position) or escape_pod.tap_hatch(event.position) or technology.tap_site(event.position) or tap_shop_monitor(event.position) or social.tap_person(event.position)):
			get_viewport().set_input_as_handled()
			return
	if not wall_map_open and (inside_mode or (is_instance_valid(alien) and not at_home_mode)): return
	if closed or not is_instance_valid(view_camera):
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			fingers[event.index] = event.position
	elif event is InputEventScreenDrag:
		if not fingers.has(event.index):
			return
		if fingers.size() == 2:
			var ids := fingers.keys()
			var old_distance: float = fingers[ids[0]].distance_to(fingers[ids[1]])
			fingers[event.index] = event.position
			var new_distance: float = fingers[ids[0]].distance_to(fingers[ids[1]])
			if old_distance > 4 and new_distance > 4:
				view_camera.size = clampf(view_camera.size * old_distance / new_distance,7,440)
		elif fingers.size() == 1:
			fingers[event.index] = event.position
			pan_camera(event.relative)
	elif event is InputEventMouseMotion and wall_map_open and event.button_mask&MOUSE_BUTTON_MASK_LEFT:
		pan_camera(event.relative)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			view_camera.size = clampf(view_camera.size*.9,7,440)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			view_camera.size = clampf(view_camera.size*1.1,7,440)

func yield_to_side_route(car: Node3D, dir: float, lane: float) -> bool:
	for other in traffic:
		if other==car or other.get_meta("route_mode",0)!=3: continue
		var other_dir: float = other.get_meta("dir")
		var junction := 24.0*other_dir
		# A westbound exit crosses the eastbound lane on its way out.
		if other_dir!=dir and other_dir>0: continue
		var gap := (junction-car.position.x)*dir
		if gap<=0.0 or gap>7.6: continue
		if other.get_meta("merging",false):
			if (other.position.x-car.position.x)*dir>0 and absf(other.position.z-lane)<3.6: return true
		elif gap>=4.1 and float(other.get_meta("stop_time",1.5))<=0.0:
			return true
	return false

func yield_to_bus(position: Vector3, direction: Vector2) -> bool:
	if not is_instance_valid(bus_vehicle) or bus_state not in [BusState.COMING,BusState.RIDING,BusState.LEAVING]: return false
	var gap := Vector2(bus_vehicle.position.x-position.x,bus_vehicle.position.z-position.z)
	var ahead := gap.dot(direction)
	if ahead<=.0 or ahead>=6.1 or absf(gap.cross(direction))>=1.65: return false
	var heading := patrols.look_ahead(bus_vehicle)
	return heading.dot(direction)>.25 or absf(heading.dot(direction))<.65 and ahead<3.8

func yield_to_crosswalk(position: Vector3, direction: float) -> bool:
	for pedestrian in walkers:
		if not pedestrian.visible: continue
		var gap := (pedestrian.position.x-position.x)*direction
		if gap<=0.0 or gap>=CROSSWALK_BRAKE_RANGE: continue
		if pedestrian.get_meta("crossing",false): return true
		if gap>=CROSSWALK_STOP_LINE and pedestrian.has_meta("cross_target"): return true
	return false

func crosswalk_occupied(crossing_x: float, vehicle: Node3D, direction: float) -> bool:
	if absf(vehicle.position.z-PolicePatrols.MAIN_Z)>2.6: return false
	var offset := crossing_x-vehicle.position.x
	if absf(direction)<.65: return absf(offset)<CROSSWALK_TAIL_CLEARANCE
	var gap := offset*signf(direction)
	# Waiting vehicles hold upstream. Vehicles already past the line can clear it.
	return gap > -CROSSWALK_TAIL_CLEARANCE and gap < CROSSWALK_STOP_LINE

func advance_traffic(car: Node3D, delta: float):
	var dir: float = car.get_meta("dir")
	var lane: float = 5.8 if dir > 0 else 3.6
	var mode: int = car.get_meta("route_mode",0)
	if mode == 4:
		advance_fuel_visit(car,delta)
		return
	var entry := -24.0 if dir > 0 else 24.0
	var exit_x := -entry
	var length := side_route.get_baked_length()
	if mode == 0:
		car.rotation.y = dir*PI/2
		car.position.z = lane
		var previous := car.position.x
		for other in traffic:
			if other == car or float(other.get_meta("dir")) != dir: continue
			var other_mode: int = other.get_meta("route_mode",0)
			if other_mode != 0 and other_mode != 1 and not other.get_meta("merging",false): continue
			var ahead := (other.position.x-car.position.x)*dir
			if ahead > 0 and ahead < 5.5 and absf(other.position.z-lane)<2.0:
				return
		if yield_to_crosswalk(car.position,dir): return
		if yield_to_side_route(car,dir,lane) or yield_to_bus(car.position,Vector2(dir,0)): return
		if patrols.blocks_main_traffic(car.position,dir): return
		car.position.x += dir*delta*6.0
		if car.get_meta("tuner",false):
			var cooldown: float = car.get_meta("drift_wait",45.0)-delta
			var remaining: float = car.get_meta("drift_left",0.0)
			if cooldown <= 0.0 and absf(car.position.x)<17.0 and not car.get_meta("take_loop",false):
				remaining = 1.5
				cooldown = randf_range(45.0,95.0)
			if remaining > 0.0:
				remaining = maxf(0.0,remaining-delta)
				car.rotation.y += sin(remaining/1.5*PI)*.55*dir
			car.set_meta("drift_wait",cooldown)
			car.set_meta("drift_left",remaining)
		if car.get_meta("take_loop",false) and (previous-entry)*dir <= 0 and (car.position.x-entry)*dir >= 0:
			var clear := true
			for other in traffic:
				if other != car and int(other.get_meta("route_mode",0)) != 0 and absf(other.position.x-entry)<5.0:
					clear = false
			if clear and dir<0:
				for other in traffic:
					if other==car or other.get_meta("route_mode",0)!=0 or float(other.get_meta("dir"))!=1.0: continue
					var approach := entry-other.position.x
					if approach>-3.6 and approach<6.0:
						clear = false
						break
			if clear:
				car.position.x = entry
				car.set_meta("route_mode",1)
		if car.position.x*dir>TRAFFIC_EDGE:
			traffic.erase(car)
			car.queue_free()
	elif mode == 1:
		car.position.z = move_toward(car.position.z,6.8,delta*3.0)
		car.rotation.y = lerp_angle(car.rotation.y,0,minf(1.0,delta*8.0))
		if absf(car.position.z-6.8)<.02:
			car.set_meta("route_mode",2)
			car.set_meta("route_distance",0.0 if dir>0 else length)
	elif mode == 2:
		var d: float = car.get_meta("route_distance")
		var end := length if dir>0 else 0.0
		for other in traffic:
			if other == car or int(other.get_meta("route_mode",0)) not in [2,3]: continue
			var gap := (float(other.get_meta("route_distance",0.0))-d)*dir
			if float(other.get_meta("dir"))==dir and gap>=0 and gap<4.0:
				if gap>.01 or other.get_index()<car.get_index(): return
		var previous_d := d
		d = move_toward(d,end,delta*4.0)
		var p := side_route.sample_baked(d)
		var tangent := (side_route.sample_baked(minf(length,d+.4))-side_route.sample_baked(maxf(0,d-.4))).normalized()*dir
		var offset := Vector3(-tangent.z,0,tangent.x)*1.05
		p += offset
		if tangent.length()>.001:
			car.rotation.y = lerp_angle(car.rotation.y,atan2(tangent.x,tangent.z),minf(1,delta*8))
		car.position = Vector3(p.x,.20,p.z)
		car.set_meta("route_distance",d)
		var fuel_entry := side_route.get_closest_offset(Vector3(-12,0,26))
		if dir > 0 and previous_d <= fuel_entry and d >= fuel_entry and fuel_active == null and int(car.get_meta("trip",0))==2:
			fuel_active = car
			car.set_meta("route_mode",4)
			car.set_meta("fuel_index",0)
			car.set_meta("fuel_pause",0.0)
			fuel_return = side_route.get_closest_offset(Vector3(-4,0,28))
			var exit_point := side_route.sample_baked(fuel_return)
			fuel_path = PackedVector3Array([Vector3(-12,.18,23),Vector3(-12,.18,21.7),Vector3(-9,.18,21.7),Vector3(-4,.18,23),Vector3(exit_point.x,.20,exit_point.z+1.05)])
			return
		if absf(d-end)<.02:
			car.set_meta("route_mode",3)
			car.set_meta("stop_time",1.5)
	elif mode == 3:
		var wait: float = car.get_meta("stop_time")
		wait -= delta
		car.set_meta("stop_time",wait)
		if wait>0: return
		if not car.get_meta("merging",false):
			for other in traffic:
				if other==car or other.get_meta("route_mode",0) not in [0,1]: continue
				var other_dir: float = other.get_meta("dir")
				if other_dir!=dir and dir>0: continue
				var approach := (exit_x-other.position.x)*other_dir
				if approach>-4.0 and approach<4.1: return
			if yield_to_bus(Vector3(exit_x,.20,lane),Vector2(dir,0)): return
			car.set_meta("merging",true)
		var merge_point := Vector3(exit_x+dir*1.6,.20,lane)
		car.position = car.position.move_toward(merge_point,delta*2.8)
		car.rotation.y = lerp_angle(car.rotation.y,dir*PI/2,minf(1,delta*4))
		if car.position.distance_to(merge_point)<.02:
			car.rotation.y = dir*PI/2
			car.set_meta("route_mode",0)
			car.set_meta("merging",false)
			car.set_meta("take_loop",false)

func street_polish():
	for x in [-24.0,24.0]:
		for j in range(5):
			box(Vector3(x-1.65+j*.82,.115,8.0),Vector3(.38,.025,1.3),Color("#e9e6db"))
		for side in [-1.0,1.0]:
			box(Vector3(x+side*3.15,.06,8),Vector3(1.0,.12,1.8),Color("#d9b66c"))
	for i in range(-74,75):
		var x := float(i)*1.2
		if absf(absf(x)-24)>3.5 and (x < 55.8 or x > 62.2):
			box(Vector3(x,.085,8),Vector3(.025,.02,1.8),Color("#a99e8e"))
	for hx in [-36.0,36.0]:
		var packed := load("res://houses/building-type-%s.glb" % next_house_design()) as PackedScene
		if packed != null:
			var home := packed.instantiate() as Node3D
			add_child(home)
			home.scale = Vector3.ONE*4.8
			home.position = Vector3(hx,0,17)
			home.rotation.y = PI
			vary_roof(home,Color.WHITE)
		box(Vector3(hx+3.5,.03,11),Vector3(2.4,.1,6.0),Color("#b9b4aa"))
		for j in range(12):
			box(Vector3(hx-5+j*.9,.55,24),Vector3(.78,1.1,.12),Color("#e2d9c6"))
		for j in range(6):
			ball(Vector3(hx-3+j*.65,.25,13),Vector3(.65,.5,.65),Color("#497b42"))
			ball(Vector3(hx-3+j*.65,.49,13),Vector3(.18,.18,.18),Color("#e9ad83"))
		imported_prop("tree-oak",Vector3(hx-4,0,22),3.8,self)

func garden_finish():
	for hx in [-22.0,22.0,34.0]:
		for j in range(5):
			ball(Vector3(hx-4.5+j*.75,.28,-14.9),Vector3(.8,.56,.8),Color("#487344"))
		box(Vector3(hx+3.8,.75,-14.5),Vector3(1.5,1.5,1.4),Color("#a58a6d"))
		var cap := mesh_at(PrismMesh.new(),Vector3(hx+3.8,1.65,-14.5),Color("#626d65"))
		cap.scale = Vector3(1.7,.45,1.6)
	for hx in [-36.0,36.0]:
		for side in [-1.0,1.0]:
			for j in range(9):
				box(Vector3(hx+side*5.2,.55,16+j*.9),Vector3(.12,1.1,.78),Color("#e2d9c6"))
		for j in range(5):
			ball(Vector3(hx-3+j*.9,.25,22.5),Vector3(.8,.5,.8),Color("#527b43"))
		box(Vector3(hx,.03,21),Vector3(3,.1,2),Color("#b9a68c"))

func build_office():
	var ox := -40.0
	box(Vector3(ox,.015,-8),Vector3(15,.12,18),Color("#aaa9a2"))
	box(Vector3(ox,3,-10),Vector3(10,6,7),Color("#c8c9c3"))
	box(Vector3(ox,6.15,-10),Vector3(10.5,.3,7.5),Color("#53646b"))
	for floor_index in range(2):
		for j in range(5):
			box(Vector3(ox-4+j*2,2.2+floor_index*2.4,-6.45),Vector3(1.5,1.35,.12),Color("#527e91"))
			box(Vector3(ox-4+j*2,2.2+floor_index*2.4,-6.35),Vector3(.07,1.35,.08),Color("#dce5e4"))
	box(Vector3(ox,1.1,-6.28),Vector3(1.6,2.2,.16),Color("#375969"))
	box(Vector3(ox,2.9,-5.9),Vector3(3.8,.2,1.2),Color("#53646b"))
	var sign := Label3D.new()
	sign.text = "OFFICES"
	sign.font_size = 64
	sign.pixel_size = .012
	sign.position = Vector3(ox,5.65,-6.3)
	add_child(sign)
	box(Vector3(ox,.045,-2.5),Vector3(1.6,.08,8),Color("#b5ada0"))
	for j in range(4):
		box(Vector3(ox-6+j*3,.09,-3),Vector3(.07,.02,3.8),Color("#eee9d8"))
	imported_prop("sedan",Vector3(ox-4,.1,-3),3.1,self)
	imported_prop("suv",Vector3(ox+4,.1,-3),3.1,self)
	for x in [-49.0,-31.0]:
		for z in [-14.0,-8.0,14.0,22.0]:
			imported_prop("tree-oak-dark",Vector3(x,0,z),3.8,self)
			ball(Vector3(x+1,.25,z+1),Vector3(1,.5,.8),Color("#527b43"))
	for j in range(6):
		var worker := Node3D.new()
		add_child(worker)
		worker.position = Vector3(ox,0,-6)
		worker.hide()
		build_cozy_person(worker,[Color("#394d62"),Color("#677e70"),Color("#986f59"),Color("#75668c"),Color("#527c91"),Color("#a17d45")][j],null,"office",j)
		office_workers.append(worker)
		var door := Vector3(ox+float(j%2)*.65-.325,0,-6.15)
		var turn_x: float = [-49.0,-27.8,-43.0,-17.0,-47.0,-4.5][j]
		office_routes.append(office_walk(door,turn_x))
		office_routes.append(office_walk(door,-83.0-turn_x))

func office_walk(door: Vector3, turn_x: float) -> PackedVector3Array:
	var side := signf(turn_x-door.x)
	var outbound := 1.24 if side<0 else 2.18
	var inbound := 2.18 if side<0 else 1.24
	var entry := Vector3(-40.0,0,-6.15)
	var approach := Vector3(entry.x+side*1.3,0,inbound)
	return PackedVector3Array([
		entry,Vector3(entry.x,0,-3.9),Vector3(entry.x+side*.49,0,outbound),Vector3(turn_x,0,outbound),
		Vector3(turn_x,0,inbound),approach,Vector3(entry.x+side*.68,0,-1.1),entry,
	])

func update_office(delta: float):
	for j in range(office_workers.size()):
		var worker := office_workers[j]
		var start := 25.0+float(j)*5.1+float((day+j)%3)*.6
		var second := 57.0+float(j)*4.1
		var tour := -1
		if day_time>=second and day_time<second+13.0:
			tour = 1
		elif day_time>=start and day_time<start+13.0 and day_time<57.0:
			tour = 0
		if not worker.visible:
			if tour<0 or worker.get_meta("office_tour",-1)==tour or is_instance_valid(office_door_user): continue
			if office_workers.any(func(other): return other.visible and int(other.get_meta("office_step",0))>=6): continue
			worker.set_meta("office_tour",tour)
			worker.set_meta("office_step",1)
			worker.position = office_routes[j*2+tour][0]
			worker.show()
			office_door_user = worker
		var route := office_routes[j*2+int(worker.get_meta("office_tour"))]
		var step: int = worker.get_meta("office_step")
		var target := route[step]
		var pace := 2.45+float(j%3)*.12
		if step>=6:
			if is_instance_valid(office_door_user) and office_door_user!=worker: continue
			office_door_user = worker
		if step==3 and office_door_user==worker and absf(worker.position.x-route[0].x)>1.7:
			office_door_user = null
		if not office_walk_has_space(worker,target,delta*pace): continue
		if walk_crate_customer(worker,target,delta,pace):
			worker.position = target
			if step==route.size()-1:
				office_door_user = null
				worker.hide()
			else:
				worker.set_meta("office_step",step+1)

func office_walk_has_space(worker: Node3D, target: Vector3, distance: float) -> bool:
	var next := worker.position.move_toward(target,distance)
	for neighbor in office_workers:
		if neighbor==worker or not neighbor.visible: continue
		var gap := next.distance_to(neighbor.position)
		var closing := gap+.001<worker.position.distance_to(neighbor.position)
		if gap>=.68 or not closing: continue
		# Let a doorway user finish the crossing while waiting workers hold at the curb.
		if worker==office_door_user and int(neighbor.get_meta("office_step",0))>=6: continue
		if office_door_user==neighbor or worker.get_index()>neighbor.get_index(): return false
	return true

var house_palette_index: int = 0
var house_model_index: int = 0
var house_designs: Array[String] = []

func next_house_design() -> String:
	if house_designs.is_empty():
		for letter in "abcdefghijklmnopqrstuvwxzy":
			var path := "res://houses/building-type-%s.glb" % letter
			if ResourceLoader.exists(path,"PackedScene"):
				house_designs.append(letter)
	if house_designs.is_empty(): return "a"
	var choice: String = house_designs[house_model_index % house_designs.size()]
	house_model_index += 1
	return choice

func vary_roof(model: Node3D, _tint: Color):
	model.set_meta("solid_house",true)
	var walls := ["#dce8eb","#f4e8cf","#a5aaa8","#9caf91","#e8ac90","#83a7ca","#b7a4cb","#eac56f","#ad6653","#a5d6c4","#d4b28b","#637e63","#e0d1bc","#a8b5c9","#c9a38e","#e0dfc4"]
	var roofs := ["#416681","#934b3e","#343b42","#605344","#785247","#34475e","#65566e","#526b55","#41434a","#537f83","#8d5943","#403b35","#677e91","#806c55","#514d68","#97684d"]
	var idx := house_palette_index % walls.size()
	house_palette_index += 1
	var wall := Color(walls[idx])
	var roof := Color(roofs[idx])
	var materials: Dictionary = {}
	for child in model.find_children("*","MeshInstance3D",true,false):
		var part := child as MeshInstance3D
		if part.mesh == null: continue
		for i in range(part.mesh.get_surface_count()):
			var original := part.get_active_material(i) as StandardMaterial3D
			if original == null: continue
			var key := original.get_instance_id()
			if not materials.has(key):
				if original.albedo_texture!=null:
					var palette := ShaderMaterial.new()
					palette.shader = preload("res://HousePalette.gdshader")
					palette.set_shader_parameter("house_texture",original.albedo_texture)
					palette.set_shader_parameter("wall_tint",wall)
					palette.set_shader_parameter("roof_tint",roof)
					materials[key] = palette
				else:
					var tint := original.duplicate() as StandardMaterial3D
					tint.albedo_color = house_color(original.albedo_color,wall,roof)
					materials[key] = tint
			part.set_surface_override_material(i,materials[key])

func house_color(c: Color, wall: Color, roof: Color) -> Color:
	var target := c
	if c.g > c.r*1.12 and c.g > c.b*1.06:
		target = roof * clampf(c.v/.65,.45,1.25)
	elif c.r > c.g*1.12 and c.r > c.b*1.04 and c.v>.35:
		target = wall * clampf(c.v/.8,.45,1.2)
	target.a = c.a
	return target

func final_neighborhood():
	# Keep all additions inside the existing street and camera footprint.
	var packed := load("res://houses/building-type-%s.glb" % next_house_design()) as PackedScene
	if packed != null:
		var home := packed.instantiate() as Node3D
		add_child(home)
		home.position = Vector3(46,0,-7)
		home.scale = Vector3.ONE*4.8
		vary_roof(home,Color("#795d50"))
	box(Vector3(48,.035,-.8),Vector3(2.4,.1,5.8),Color("#a7a39a"))
	for j in range(12):
		box(Vector3(41+j*.85,.55,-16),Vector3(.78,1.1,.12),Color("#b8a38b"))
	for j in range(8):
		box(Vector3(51,.55,-15+j*.9),Vector3(.12,1.1,.8),Color("#b8a38b"))
	imported_prop("tree-oak-dark",Vector3(43,0,-13),3.7,self)
	for j in range(5):
		ball(Vector3(43+j*.7,.25,-3),Vector3(.65,.5,.65),Color("#557d49"))
	# Former pocket park is now an open community yard.
	box(Vector3(-46,.015,18),Vector3(7,.1,12),Color("#829b65"))
	# Starter stall countertop and camping equipment.
	var start := get_child_count()
	box(Vector3(0,.72,0),Vector3(1.48,.12,1.02),Color("#d5ad78"))
	for j in range(3):
		var cup := CylinderMesh.new()
		cup.top_radius = .07
		cup.bottom_radius = .05
		cup.height = .16
		mesh_at(cup,Vector3(-.35+j*.19,.86,.32),Color("#fff0cc"))
	var pitcher := CylinderMesh.new()
	pitcher.top_radius = .15
	pitcher.bottom_radius = .12
	pitcher.height = .35
	mesh_at(pitcher,Vector3(.48,.96,-.18),Color("#e9cc66"))
	for n in get_children().slice(start):
		n.reparent(crate,false)
	var camp_start := get_child_count()
	box(Vector3(-4,.23,-4),Vector3(.9,.46,.65),Color("#8e7656"))
	box(Vector3(-4,.49,-4),Vector3(.94,.08,.69),Color("#bca47b"))
	for offset in [-.32,.32]:
		box(Vector3(-4+offset,.27,-3.66),Vector3(.11,.41,.055),Color("#a68459"))
	for y in [.13,.33]:
		box(Vector3(-4,y,-3.671),Vector3(.85,.022,.042),Color("#655541"))
	box(Vector3(-4,.43,-3.64),Vector3(.15,.14,.04),Color("#d9b875"))
	box(Vector3(-.1,.25,-4),Vector3(.7,.5,.55),Color("#55788a"))
	box(Vector3(-.1,.477,-4),Vector3(.75,.083,.60),Color("#84999e"))
	box(Vector3(-.1,.31,-3.70),Vector3(.29,.067,.049),Color("#3f5363"))
	for n in get_children().slice(camp_start):
		n.reparent(tent,false)
	# Office facade trim.
	for y in [.35,3.15,5.45]:
		box(Vector3(-40,y,-6.39),Vector3(10,.15,.16),Color("#a07863"))
	for x in [-44.9,-35.1]:
		box(Vector3(x,3,-6.34),Vector3(.28,6,.2),Color("#a07863"))
	# Street furniture and curb transitions.
	for x in [-31.0,17.0,40.0]:
		var bin := CylinderMesh.new()
		bin.top_radius = .23
		bin.bottom_radius = .2
		bin.height = .75
		mesh_at(bin,Vector3(x,.38,.55),Color("#52665c"))
	for x in [-15.0,30.0]:
		var hydrant := CylinderMesh.new()
		hydrant.top_radius = .16
		hydrant.bottom_radius = .18
		hydrant.height = .65
		mesh_at(hydrant,Vector3(x,.33,.55),Color("#b74e40"))
		ball(Vector3(x,.7,.55),Vector3(.36,.2,.36),Color("#b74e40"))
	for x in [-24.0,24.0]:
		for side in [-1.0,1.0]:
			box(Vector3(x+side*2.85,.055,7.45),Vector3(.95,.11,.95),Color("#b5ada0"))
	for side in [-1.0,1.0]:
		var shoulder: float = side*58.25 if side<0 else 55.0
		for j in range(5):
			imported_prop("tree-oak-dark",Vector3(shoulder,0,-3-j*3),3.4,self)


var local_residents: Array[Node3D] = []
var local_routes: Array[PackedVector3Array] = []

func town_strip(points: PackedVector3Array, width: float, height: float, tint: Color, elevation: Callable = Callable()) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var divisions := 4 if elevation.is_valid() else 1
	var columns := divisions+1
	var edges := PackedVector3Array()
	for i in range(points.size()):
		var tangent := points[mini(i+1,points.size()-1)]-points[maxi(i-1,0)]
		var side := Vector3(-tangent.z,0,tangent.x).normalized()*width
		for j in range(columns):
			var vertex := points[i]+side*lerpf(-1.0,1.0,float(j)/divisions)
			if elevation.is_valid(): vertex.y = elevation.call(vertex)
			vertex.y += height
			edges.append(vertex)
	for i in range(points.size()-1):
		for col in range(divisions):
			var j := i*columns+col
			for vertex in [edges[j],edges[j+1],edges[j+columns+1],edges[j],edges[j+columns+1],edges[j+columns]]:
				st.add_vertex(vertex)
	st.generate_normals()
	var m := mesh_at(st.commit(),Vector3.ZERO,tint)
	m.material_override.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m

func build_neighborhood_part_one():
	var river := PackedVector3Array()
	for x in range(-int(GROUND_HALF_WIDTH),int(GROUND_HALF_WIDTH)+1):
		river.append(Vector3(x,0,river_z(x)))
	town_strip(river,4.38,.024,Color("#929269"))
	var river_surface := town_strip(river,3.4,.042,Color("#5899b1"))
	landscape.paint_water(river_surface,Vector4(0,-27,1,1),false,true)
	for i in range(0,181,6):
		var p := river[i+int(GROUND_HALF_WIDTH)-90]
		if absf(p.x-60)<5 or absf(p.x+53)<5: continue
		var side := -1.0 if i%12 == 0 else 1.0
		if not fishing_clearance(p+Vector3(0,0,side*4.02)):
			imported_prop("tree-oak-dark",p+Vector3(0,0,side*4.02),3.5+float(i%5)*.3,self)
		if not fishing_clearance(p+Vector3(1,0,side*3.9)):
			ball(p+Vector3(1,.2,side*3.9),Vector3(.8,.5,.6),Color("#8c9387"))

	var colors := [Color("#a46e50"),Color("#536e83"),Color("#84775d"),Color("#826078"),Color("#596d55")]
	var variants := ["a","d","n","d","a"]
	for i in range(5):
		var distance := side_route.get_baked_length()*(.20+float(i)*.15)
		var road := side_route.sample_baked(distance)
		var tangent := (side_route.sample_baked(distance+.4)-side_route.sample_baked(distance-.4)).normalized()
		var outward := Vector3(-tangent.z,0,tangent.x)
		var lot := Node3D.new()
		add_child(lot)
		lot.position = Vector3(road.x,0,road.z)+outward*11.0
		lot.rotation.y = atan2(outward.x,outward.z)
		var start := get_child_count()
		box(Vector3(0,.005,0),Vector3(9.0,.06,11.0),Color("#78965e"))
		box(Vector3(-3.15,.055,-5.6),Vector3(2.5,.10,6.8),Color("#b9b4aa"))
		box(Vector3(0,.055,-5.1),Vector3(1.1,.10,5.0),Color("#c6baa6"))
		box(Vector3(0,.055,3.8),Vector3(3.5,.10,2.0),Color("#c6baa6"))
		for side in [-1.0,1.0]:
			for j in range(9):
				box(Vector3(side*4.45,.48,-2.6+j*.95),Vector3(.12,.96,.88),Color("#d9c9ad"))
		for j in range(10):
			box(Vector3(-4.05+j*.9,.48,5.45),Vector3(.83,.96,.12),Color("#d9c9ad"))
		for j in range(4):
			ball(Vector3(1.5+j*.65,.25,-2.5),Vector3(.65,.5,.65),Color("#557d49"))
		if i%2 == 0:
			box(Vector3(2.8,.42,3.6),Vector3(1.8,.84,1.2),Color("#8e6948"))
			for j in range(3):
				ball(Vector3(2.2+j*.6,.92,3.6),Vector3(.45,.35,.45),Color("#68994b"))
		else:
			box(Vector3(0,.65,3.8),Vector3(1.5,.15,.75),Color("#a77b50"))
			for side in [-1.0,1.0]:
				box(Vector3(side*.5,.3,3.8),Vector3(.15,.6,.6),Color("#6d5947"))
		for node in get_children().slice(start):
			node.reparent(lot,false)
		var packed := load("res://houses/building-type-%s.glb" % next_house_design()) as PackedScene
		if packed != null:
			var home := packed.instantiate() as Node3D
			lot.add_child(home)
			home.position = Vector3(.6,0,0)
			home.scale = Vector3.ONE*4.4
			home.rotation.y = 0.0
			vary_roof(home,colors[i])
		imported_prop("tree-oak-dark",Vector3(3.1,0,3.7),3.1,lot)
		if i%2 == 1:
			imported_prop("sedan",Vector3(-3.15,.1,-3.5),2.8,lot)
		var door := lot.to_global(Vector3(0,0,-2.5))
		var gate := lot.to_global(Vector3(0,0,-5.7))
		var walk := Vector3(road.x,0,road.z)+outward*3.25
		add_household(PackedVector3Array([door,gate,walk,walk+tangent*5,walk+tangent*9,walk+tangent*5,walk,gate,door]),colors[i])
	var access := Curve3D.new()
	access.add_point(Vector3(59,0,6.5),Vector3.ZERO,Vector3(0,0,2))
	access.add_point(Vector3(59,0,12))
	access.add_point(Vector3(59,0,20))
	town_strip(access.get_baked_points(),3.1,.046,Color("#b5ada0"))
	town_strip(access.get_baked_points(),2.2,.085,Color("#515462"))
	for side in [-1.0,1.0]:
		var curb := box(Vector3(59+side*2.7,.07,7.5),Vector3(.9,.06,2.0),Color("#e2d9c6"))
		curb.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for j in range(5):
		box(Vector3(59-1.6+j*.8,.11,8.5),Vector3(.38,.025,.85),Color("#f4eee0"))
	for j in range(4):
		box(Vector3(59,.11,11+j*2.1),Vector3(.08,.025,.85),Color("#f4df9a"))
	box(Vector3(60.1,.11,9.5),Vector3(1.8,.025,.10),Color("#f4eee0"))
	box(Vector3(48,.075,23),Vector3(16,.12,9),Color("#aaa9a2"))
	box(Vector3(48,2,29),Vector3(10,4,6),Color("#e4e2d8"))
	box(Vector3(48,4.15,29),Vector3(10.6,.3,6.6),Color("#315e83"))
	box(Vector3(48,3.45,25.94),Vector3(9,.8,.16),Color("#315e83"))
	var sign := Label3D.new()
	sign.text = "POST OFFICE"
	sign.font_size = 64
	sign.pixel_size = .012
	sign.position = Vector3(48,3.45,25.83)
	sign.rotation.y = PI
	add_child(sign)
	for x in [45.0,51.0]:
		box(Vector3(x,1.7,25.93),Vector3(2,1.6,.12),Color("#7195a6"))
	box(Vector3(48,1.1,25.92),Vector3(1.5,2.2,.12),Color("#43596a"))
	box(Vector3(42,.65,24),Vector3(.65,1.3,.65),Color("#315e83"))
	imported_prop("suv",Vector3(51,0,22),3.3,self)
	box(Vector3(48,3.45,32.08),Vector3(9,.8,.16),Color("#315e83"))
	var rear_sign := Label3D.new()
	rear_sign.text = "POST OFFICE"
	rear_sign.font_size = 64
	rear_sign.pixel_size = .012
	rear_sign.position = Vector3(48,3.45,32.19)
	add_child(rear_sign)
	for px in [45.0,51.0]:
		box(Vector3(px,1.7,32.08),Vector3(2,1.6,.16),Color("#7195a6"))
	box(Vector3(48,1.1,32.08),Vector3(1.5,2.2,.16),Color("#43596a"))
	box(Vector3(48,2.65,32.55),Vector3(3.2,.2,1.2),Color("#315e83"))
	for j in range(5):
		box(Vector3(42.5+j*3.0,.15,22),Vector3(.08,.025,3.5),Color("#f6f0dd"))
	for j in range(3):
		box(Vector3(52+j*.55,.35,32.8),Vector3(.48,.65,.5),Color("#b78b58"))
	box(Vector3(48,.055,36),Vector3(2,.1,8),Color("#c9c1b0"))
	box(Vector3(52.5,.065,39),Vector3(10,.12,2),Color("#c9c1b0"))
	box(Vector3(48,.07,33.3),Vector3(5,.14,2.4),Color("#c9c1b0"))
	for dx in [-2.0,2.0]:
		box(Vector3(48+dx,1.3,33.0),Vector3(.22,2.6,.22),Color("#e7e2d4"))
		box(Vector3(48+dx*1.5,.35,34.4),Vector3(.8,.7,.8),Color("#9b7756"))
		ball(Vector3(48+dx*1.5,.9,34.4),Vector3(.9,.85,.9),Color("#658b50"))
	box(Vector3(48,2.65,33.0),Vector3(5,.24,2.1),Color("#315e83"))
	for px in [45.0,51.0]:
		box(Vector3(px,1.7,32.18),Vector3(.10,1.6,.10),Color("#e7e2d4"))
	box(Vector3(53,.65,34.8),Vector3(.65,1.3,.65),Color("#315e83"))
	add_local_resident(PackedVector3Array([Vector3(48,0,25),Vector3(59,0,20),Vector3(59,0,11),Vector3(54,0,8),Vector3(30,0,8),Vector3(0,0,8),Vector3(-20,0,8),Vector3(0,0,8),Vector3(54,0,8),Vector3(59,0,20),Vector3(48,0,25)]),Color("#315e83"),"postal")

func sync_cozy_arms(p: Node3D):
	if p.has_node("LeftArm") and p.has_node("RightArm"):
		var swing: float = p.get_meta("arm_swing",.7)
		p.get_node("LeftArm").rotation.x = p.get_node("RightLeg").rotation.x*swing
		p.get_node("RightArm").rotation.x = p.get_node("LeftLeg").rotation.x*swing

const TownCharacters := preload("res://TownCharacters.gd")
var character_art := TownCharacters.new()
const PlayerCharacter := preload("res://PlayerCharacter.gd")
var player_art := PlayerCharacter.new()
const GobkitCast := preload("res://GobkitCast.gd")
var gobkit_cast := GobkitCast.new()
var player_character: GobkitCast.Character

func build_cozy_person(p: Node3D, tint: Color, random_source: RandomNumberGenerator = null, style: String = "", fixed_index: int = -1):
	var skin := randi() if random_source==null else random_source.randi()
	var hair := randi() if random_source==null else random_source.randi()
	var group := style if gobkit_cast.roster.has(style) else "resident"
	var variant := skin if random_source and group == "resident" and fixed_index < 0 else fixed_index
	if not gobkit_cast.dress(p,group,variant):
		character_art.build(p,tint,skin,hair,style)

func set_character_temperament(person: Node3D, temperament: int):
	if person.has_meta("gobkit_character"):
		var costume := person.get_meta("gobkit_character") as GobkitCast.Character
		costume.set_temperament(temperament)
	else:
		character_art.set_personality(person,temperament)

var household_count := 0
var household_names := ["Miller","Parker","Garcia","Bennett","Wilson","Brooks","Reed","Hayes","Kim","Patel","Rivera","Morgan","Clark","Young"]
var household_first := ["James","Henry","Miguel","Jack","Robert","Daniel","Evan","Alex","Min","Ravi","Luis","Sam","Theo","Leo"]
var household_partner := ["Sarah","Margaret","Elena","Emily","Noah","Ashley","June","Robin","Hana","Priya","Rosa","Taylor","Grace","Anna"]

func add_household(route: PackedVector3Array, tint: Color):
	var index := household_count
	household_count += 1
	var surname: String = household_names[index % household_names.size()]
	for member in range(2):
		add_local_resident(route,tint.lightened(float(member)*.18))
		var p := local_residents.back() as Node3D
		var first_index := index+int(index/household_names.size())
		var first: String = household_first[first_index % household_first.size()] if member==0 else household_partner[first_index % household_partner.size()]
		p.set_meta("resident_name",first+" "+surname)
		p.set_meta("household",index)
		p.set_meta("wait",float(index%5)*3.0+member*9.0)
		p.set_meta("home_wait",12.0+float(index%4)*4.0+member*5.0)
		var label := Label3D.new()
		label.text = first+" "+surname
		label.font_size = 32
		label.pixel_size = .009
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.position.y = 2.0
		p.add_child(label)

func add_local_resident(route: PackedVector3Array, tint: Color, style: String = ""):
	var p := Node3D.new()
	add_child(p)
	p.position = route[0]
	build_cozy_person(p,tint,null,style)
	p.set_meta("waypoint",1)
	p.set_meta("wait",randf_range(0,3))
	local_residents.append(p)
	local_routes.append(route)

var travelers: Array[Node3D] = []
var traveler_next := 12.0

func update_travelers(delta: float):
	traveler_next -= delta
	if day_time<67.0 and traveler_next<=0 and travelers.size()<3:
		traveler_next = randf_range(20,40)
		var p := Node3D.new()
		add_child(p)
		build_cozy_person(p,Color("#b48b68"),null,"traveler")
		p.position = Vector3(72,0,-58)
		p.set_meta("step",0)
		p.set_meta("pause",0.0)
		var label := Label3D.new()
		label.text = "Traveler"
		label.font_size = 32
		label.pixel_size = .009
		label.position.y = 2
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		p.add_child(label)
		travelers.append(p)
	var route := PackedVector3Array([
		Vector3(72,0,-54),Vector3(72,0,-46),Vector3(64,0,-40),
		Vector3(58.1,0,-34),Vector3(58.1,0,-20),Vector3(58.1,0,1.95),
		Vector3(-91,0,1.95),
	])
	for p in travelers.duplicate():
		var step: int = p.get_meta("step")
		var motion: Vector3 = route[step]-p.position
		if motion.length()<.12:
			if step+1>=route.size():
				travelers.erase(p)
				p.queue_free()
			else:
				p.set_meta("step",step+1)
			continue
		p.rotation.y = lerp_angle(p.rotation.y,atan2(motion.x,motion.z),minf(delta*7,1))
		p.position = p.position.move_toward(route[step],delta*2.7)
		p.get_node("LeftLeg").rotation.x = sin(clock*10)*.5
		p.get_node("RightLeg").rotation.x = -sin(clock*10)*.5
		sync_cozy_arms(p)

func update_local_residents(delta: float):
	update_travelers(delta)
	for i in range(local_residents.size()):
		var p := local_residents[i]
		var route := local_routes[i]
		if social.handle_resident(p,delta): continue
		var evening := 88.0+float(i%7)*.8
		if day_time>=evening:
			update_resident_return(p,route,delta)
			continue
		var departure := social.resident_departure(p,1.0+float(i%7)*.72)
		if day_time<departure and (p.has_meta("night_home") or p.position.distance_to(route[0])<.12):
			if not p.has_meta("night_home"): put_resident_home(p,route[0])
			continue
		if p.has_meta("night_home"):
			p.remove_meta("night_home")
			p.show()
		var wait: float = p.get_meta("wait")
		if wait > 0:
			p.set_meta("wait",wait-delta)
			continue
		var j: int = p.get_meta("waypoint")
		var target := route[j]
		if target.z > 17 and target.z < 24 and absf(target.x-7)<5 and not shop_owned[1] and j>0 and j<route.size()-1 and p.get_meta("shop_checked",-1)!=j:
			p.set_meta("shop_checked",j)
			if randf()<(.8 if shop_moods[1]=="Angry" else .18 if shop_moods[1]=="Friendly" else .45):
				p.set_meta("waypoint",route.size()-1)
				if shop_moods[1]=="Angry" or randf()<.35:
					shop_chase[1] = p
					p.set_meta("flee_until",clock+5.0)
				continue
		if j==0: p.set_meta("shop_checked",-1)
		target = pedestrian_target(p.position,target)
		var movement := target-p.position
		if movement.length() < .08:
			if p.position.distance_to(route[j])>.15: continue
			p.set_meta("waypoint",(j+1)%route.size())
			p.set_meta("wait",social.resident_pause(p,j,route))
			continue
		p.rotation.y = lerp_angle(p.rotation.y,atan2(movement.x,movement.z),minf(delta*7.0,1.0))
		p.position = p.position.move_toward(target,delta*(4.0 if float(p.get_meta("flee_until",0.0))>clock else 2.2))
		p.get_node("LeftLeg").rotation.x = sin(clock*9+i)*.5
		p.get_node("RightLeg").rotation.x = -sin(clock*9+i)*.5
		sync_cozy_arms(p)

func update_resident_return(person: Node3D, route: PackedVector3Array, delta: float, pace: float = 3.5):
	if not person.visible: return
	if not person.has_meta("night_step"):
		var current: int = person.get_meta("waypoint",1)
		var forward := current>route.size()/2
		var first := current if forward else maxi(0,current-1)
		person.set_meta("night_step",first)
		person.set_meta("night_direction",1 if forward else -1)
	var step: int = person.get_meta("night_step")
	var target := route[step] if step<route.size() else route[0]
	var approach := pedestrian_target(person.position,target)
	if not walk_crate_customer(person,approach,delta,pace) or approach.distance_to(target)>.13: return
	if step==0 or step==route.size() or (step==route.size()-1 and target.is_equal_approx(route[0])):
		put_resident_home(person,route[0])
	else:
		person.set_meta("night_step",step+int(person.get_meta("night_direction")))

func put_resident_home(person: Node3D, home: Vector3):
	person.position = home
	person.hide()
	person.set_meta("night_home",true)
	person.set_meta("waypoint",1)
	person.set_meta("wait",float(person.get_meta("home_wait",3.0))*.35)
	person.set_meta("shop_checked",-1)
	if person.has_meta("night_step"): person.remove_meta("night_step")

var wild_animals: Array[Node3D] = []
var wild_rng := RandomNumberGenerator.new()
var wildlife_queue: Array[Dictionary] = []
var wildlife_loading := ""
var visual_files := PackedStringArray()

func visual_models() -> PackedStringArray:
	if visual_files.is_empty(): visual_files = ResourceLoader.list_directory("res://visuals/")
	return visual_files

func build_wild_edges():
	wild_rng.randomize()
	var forest: Array[Vector3] = []
	for side in [-1.0,1.0]:
		for col in range(8):
			for row in range(7):
				for band in [-1.0,1.0]:
					var x: float = side*(56.0+col*4.1+wild_rng.randf_range(-1.4,1.4))
					var z: float = 4.7+band*(9.0+row*4.1)+wild_rng.randf_range(-1.4,1.4)
					if absf(x-60)<8 or absf(x+53)<8: continue
					if x > 65 and x < 87 and z > 7 and z < 22: continue
					if x < -65 and x > -87 and z > 8 and z < 23: continue
					if absf(z-53)<5 or absf(z-(-50))<4: continue
					if absf(z-(-27+sin(x*.065)*2)) < 6.5:
						continue
					if x > 0 and x < 65 and z > 7 and z < 36:
						continue
					if x < -57 and x > -89 and z > -24 and z < 10: continue
					if absf(z-4.7)<8: continue
					forest.append(Vector3(x,0,z))
	var sizes: Array[float] = []
	for p in forest:
		sizes.append(wild_rng.randf_range(.8,1.5))
	build_tree_grove(forest,sizes)
	var extra_species: Array[String] = []
	for file in visual_models():
		if file.begins_with("wild-extra-") and file.ends_with(".glb"):
			var animal_name := file.trim_prefix("wild-extra-").trim_suffix(".glb")
			if animal_name in ["rabbit","fox","deer","hedgehog","squirrel","raccoon","badger","wolf","bear","cat","sheep","pig","cow","horse","chicken","frog","turtle"]: extra_species.append(animal_name)
	extra_species.shuffle()
	for i in range(12+mini(6,extra_species.size())):
		var duck := i < 4
		var species: String = "duck" if duck else ["corgi","goat","boar","marmot","beaver"][i%5]
		var extent: float = {"duck":.7,"corgi":.95,"goat":1.25,"boar":1.15,"marmot":.55,"beaver":.75}[species]
		var asset := "gobkit-"+species
		if i >= 12:
			species = extra_species[i-12]
			asset = "wild-extra-"+species
			extent = float({"rabbit":.55,"fox":1.05,"deer":1.65,"hedgehog":.35,"squirrel":.4,"raccoon":.7,"badger":.8,"wolf":1.4,"bear":1.8,"cat":.65,"sheep":1.2,"pig":1.1,"cow":1.7,"horse":1.8,"chicken":.5,"frog":.3,"turtle":.4}.get(species,.8))
		wildlife_queue.append({"asset":asset,"extent":extent,"species":species,"duck":duck})

func stream_wildlife():
	if wildlife_queue.is_empty(): return
	var entry := wildlife_queue[0]
	var path := "res://visuals/"+str(entry.asset)+".glb"
	if wildlife_loading==path:
		var status := ResourceLoader.load_threaded_get_status(path)
		if status==ResourceLoader.THREAD_LOAD_IN_PROGRESS: return
		prop_scenes[path] = ResourceLoader.load_threaded_get(path) as PackedScene if status==ResourceLoader.THREAD_LOAD_LOADED else null
		wildlife_loading = ""
	elif not prop_scenes.has(path):
		if ResourceLoader.exists(path,"PackedScene") and ResourceLoader.load_threaded_request(path)==OK:
			wildlife_loading = path
			return
		prop_scenes[path] = null
	wildlife_queue.pop_front()
	var animal := Node3D.new()
	add_child(animal)
	if safe_static_model(entry.asset,entry.extent,animal):
		animal.set_meta("gobkit",true)
	else:
		ball(Vector3(0,.24,0),Vector3(.62,.38,.38),Color("#9a8067"),animal)
	animal.set_meta("species",entry.species)
	animal.set_meta("duck",entry.duck)
	animal.hide()
	wild_animals.append(animal)

func update_wild_edges(delta: float):
	stream_wildlife()
	for a in wild_animals:
		var duck: bool = a.get_meta("duck")
		if not a.visible:
			var idx := wild_animals.find(a)
			var x := -72.0+idx*46.0 if duck else (-74.0 if idx%2==0 else 74.0)
			var z := -27+sin(x*.065)*2 if duck else 8.0+float(idx%6)*5.0
			if a.get_meta("species") == "corgi":
				x = -18.0 + float(idx)*3.0
				z = -42.0
			a.position = Vector3(x,.06,z)
			a.set_meta("home",a.position)
			a.set_meta("target",a.position)
			a.set_meta("rest",float(idx)*.7)
			a.show()
		var rest := float(a.get_meta("rest",0.0))
		if rest>0:
			a.rotation.z = 0.0
			a.position.y = .06
			play_wild_animation(a,"idle")
			a.set_meta("rest",rest-delta)
			continue
		var target: Vector3 = a.get_meta("target")
		var home: Vector3 = a.get_meta("home")
		var pos := Vector3(a.position.x,.06,a.position.z)
		if pos.distance_to(target)<.15:
			var x := clampf(home.x+wild_rng.randf_range(-8,8),-80,80)
			var z := -27+sin(x*.065)*2 if duck else home.z+wild_rng.randf_range(-3,3)
			a.set_meta("target",Vector3(x,.06,z))
			a.set_meta("rest",wild_rng.randf_range(.8,4.5))
			continue
		play_wild_animation(a,"walk")
		var motion := target-pos
		a.rotation.y = lerp_angle(a.rotation.y,atan2(motion.x,motion.z),minf(delta*5,1))
		a.position = pos.move_toward(target,delta*(.65 if duck else .95))
		if a.get_meta("gobkit",false):
			a.position.y = .06 + absf(sin(clock*8.0+float(a.get_instance_id()%19)))*.045
			a.rotation.z = sin(clock*8.0+float(a.get_instance_id()%19))*.055
			continue
		a.position.y = .06+sin(clock*3+a.get_instance_id()%19)*.025 if duck else .06+pow(maxf(0.0,sin(clock*6+a.get_instance_id()%19)),2.0)*.18


func prepare_wild_animation(a: Node3D):
	var players := a.find_children("*","AnimationPlayer",true,false)
	if players.is_empty():
		return
	var player := players[0] as AnimationPlayer
	var names := player.get_animation_list()
	var library := AnimationLibrary.new()
	for clip in ["idle","walk"]:
		var anim: Animation
		for n in names:
			if String(n).to_lower().get_file() == clip:
				anim = player.get_animation(n).duplicate() as Animation
				break
		if anim == null and not names.is_empty():
			var source := player.get_animation(names[0])
			var offset := 0.0 if clip == "idle" else 90.0/24.0
			if source.length < offset+1.0:
				continue
			anim = Animation.new()
			anim.length = 29.0/24.0
			for k in range(source.get_track_count()):
				var track := anim.add_track(source.track_get_type(k))
				anim.track_set_path(track,source.track_get_path(k))
				for key in range(source.track_get_key_count(k)):
					var time := source.track_get_key_time(k,key)
					if time >= offset-.001 and time <= offset+anim.length+.001:
						anim.track_insert_key(track,maxf(0,time-offset),source.track_get_key_value(k,key))
		if anim != null:
			anim.loop_mode = Animation.LOOP_LINEAR
			library.add_animation(clip,anim)
	player.add_animation_library("wild",library)
	a.set_meta("wild_player",player)
	play_wild_animation(a,"idle")

func play_wild_animation(a: Node3D, clip: String):
	var player := a.get_meta("wild_player",null) as AnimationPlayer if a.has_meta("wild_player") else null
	if player != null and player.has_animation("wild/"+clip) and player.current_animation != "wild/"+clip:
		player.play("wild/"+clip,.12)

func build_tree_grove(candidates: Array[Vector3], heights: Array[float], pine: bool = false):
	var positions: Array[Vector3] = []
	var sizes: Array[float] = []
	for i in range(candidates.size()):
		var at := candidates[i]
		var h := heights[i]
		var radius := h*(1.34 if pine else 1.25)
		if not cover_is_clear(at,radius): continue
		register_cover(at,radius,radius*.91 if pine else h*.23)
		positions.append(at)
		sizes.append(h)
	var trunk := CylinderMesh.new()
	trunk.top_radius = .11
	trunk.bottom_radius = .22
	trunk.height = 1.7
	trunk.radial_segments = 5
	forest_batch(trunk,positions,sizes,Vector3.ONE,.85,false)
	if pine:
		var canopy := character_art.profile("conifer",[
			Vector4(-1.25,.12,.12,0),Vector4(-.91,.90,.86,0),Vector4(-.72,1.14,1.05,0),
			Vector4(-.20,.64,.63,0),Vector4(-.07,.82,.82,0),Vector4(.48,.38,.40,0),
			Vector4(.55,.54,.52,0),Vector4(1.13,.15,.14,0),Vector4(1.49,.015,.015,0)])
		forest_batch(canopy,positions,sizes,Vector3(1.13,1.34,1.13),2.0,true)
	else:
		var crown := SphereMesh.new()
		crown.radial_segments = 7
		crown.rings = 4
		forest_batch(crown,positions,sizes,Vector3(2.5,3.0,2.5),2.25,true)

func forest_batch(mesh: Mesh, positions: Array[Vector3], sizes: Array[float], dimensions: Vector3, height: float, foliage: bool):
	if positions.is_empty(): return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = positions.size()
	for i in range(positions.size()):
		var h := sizes[i]
		var scale_vec := dimensions*h
		var offset := Vector3(0,height*h,0)
		mm.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(scale_vec),positions[i]+offset))
		mm.set_instance_color(i,Color("#77945b").lerp(Color("#3e6350"),wild_rng.randf()) if foliage else Color("#876343"))
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 1.0
	var batch := MultiMeshInstance3D.new()
	batch.multimesh = mm
	batch.material_override = mat
	batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(batch)

func improve_business_access():
	# Driveway aprons stop at the inner asphalt edge, not the traffic lane.
	for px in [-12.0,-4.0,3.0,11.0]:
		var closest := side_route.get_closest_point(Vector3(px,0,28))
		var end_z: float = closest.z-2.25
		var start_z: float = 23.0
		if end_z > start_z:
			box(Vector3(px,.075,(start_z+end_z)*.5),Vector3(2.8,.12,end_z-start_z),Color("#aaa69c"))
	# Separate fuel circulation and parking from the pedestrian entrance.
	box(Vector3(-8,.12,22.1),Vector3(10.5,.08,2.5),Color("#aaa69c"))
	for px in [-10.0,-6.0]:
		box(Vector3(px,.18,19.6),Vector3(1.0,.12,1.1),Color("#d5c7af"))
	box(Vector3(7,.13,21.0),Vector3(10.5,.08,4.6),Color("#aaa69c"))
	for j in range(5):
		box(Vector3(2.8+j*2.1,.19,21.4),Vector3(.065,.025,3.0),Color("#f5efdf"))
	box(Vector3(7,.18,18.5),Vector3(8.0,.12,1.3),Color("#e4d8c1"))
	box(Vector3(12.0,.16,21.0),Vector3(1.0,.12,5.8),Color("#e4d8c1"))
	for j in range(4):
		box(Vector3(12,.23,23.0+j*.36),Vector3(.85,.025,.18),Color("#f5efdf"))


var postal_delivered := false
var postal_worker: Node3D
var postal_path := PackedVector3Array()
var postal_step := 0
var fuel_car: Node3D
var fuel_step := 0
var fuel_wait := 0.0
var fuel_path := PackedVector3Array()
var town_lights: Array[MeshInstance3D] = []
var town_event := ""

func build_living_town():
	# Reuse the existing postal worker rather than adding another character.
	if local_residents.size() >= 1:
		var idx := local_residents.size()-1
		postal_worker = local_residents[idx]
		local_residents.remove_at(idx)
		local_routes.remove_at(idx)
		postal_path = PackedVector3Array([Vector3(48,0,25),Vector3(59,0,20),Vector3(59,0,10),Vector3(59,0,8),Vector3(24,0,8),Vector3(24,0,2),Vector3(0,0,2),Vector3(0,0,-2),Vector3(0,0,2),Vector3(24,0,2),Vector3(24,0,8),Vector3(59,0,8),Vector3(59,0,20),Vector3(48,0,25)])
		postal_worker.position = postal_path[0]
		postal_worker.hide()
	for x in range(-30,35,10):
		var lamp := box(Vector3(x,2.35,1.1),Vector3(.18,.12,.28),Color("#ffe6a3"))
		lamp.material_override.emission_enabled = true
		lamp.material_override.emission = Color("#ffe6a3")
		lamp.material_override.emission_energy_multiplier = 1.2
		lamp.hide()
		town_lights.append(lamp)

func update_living_town(delta: float):
	for lamp in town_lights:
		lamp.visible = day_time >= 93.75 and day_time < 150 or rain_today
	if not is_instance_valid(postal_worker): return
	if postal_delivered and postal_step == 0: return
	if day_time < 8: return
	postal_worker.show()
	if social.pose_held(postal_worker): return
	var destination := postal_path[postal_step]
	var motion := destination-postal_worker.position
	if motion.length() < .1:
		if destination.distance_to(Vector3(0,0,-2)) < .2 and not postal_delivered:
			for i in range(3):
				inventory[i] += pending_stock[i]
				stock += pending_stock[i]
				pending_stock[i] = 0
			postal_delivered = true
		postal_step += 1
		if postal_step >= postal_path.size():
			postal_step = 0
			postal_worker.hide()
	else:
		postal_worker.rotation.y = atan2(motion.x,motion.z)
		postal_worker.position = postal_worker.position.move_toward(destination,delta*3.2)
		postal_worker.get_node("LeftLeg").rotation.x = sin(clock*10)*.5
		postal_worker.get_node("RightLeg").rotation.x = -sin(clock*10)*.5
		sync_cozy_arms(postal_worker)

var fuel_active: Node3D
var fuel_return := 0.0

func advance_fuel_visit(car: Node3D, delta: float):
	var pause: float = car.get_meta("fuel_pause",0.0)
	if pause > 0:
		car.set_meta("fuel_pause",pause-delta)
		return
	var idx: int = car.get_meta("fuel_index",0)
	var target := fuel_path[idx]
	if idx == fuel_path.size()-1:
		for other in traffic:
			if int(other.get_meta("route_mode",0)) != 2 or float(other.get_meta("dir")) < 0: continue
			var gap := fuel_return-float(other.get_meta("route_distance"))
			if gap>-3.0 and gap<4.0: return
	var movement := target-car.position
	if movement.length()<.08:
		idx += 1
		if idx == 3: car.set_meta("fuel_pause",randf_range(5,10))
		if idx >= fuel_path.size():
			car.set_meta("route_distance",fuel_return)
			car.set_meta("route_mode",2)
			fuel_active = null
		else:
			car.set_meta("fuel_index",idx)
		return
	car.rotation.y = lerp_angle(car.rotation.y,atan2(movement.x,movement.z),minf(1.0,delta*5))
	car.position = car.position.move_toward(target,delta*2.2)

func build_main_crosswalks():
	for x in [-32.0,0.0,44.0]:
		for j in range(7):
			box(Vector3(x,.10,2.85+j*.62),Vector3(1.5,.025,.32),Color("#f4eee0"))

func walk_crossing(p: Node3D, delta: float, i: int) -> bool:
	if not p.get_meta("crossing",false):
		if p.get_meta("crossed",false): return false
		var crossing_x := 0.0
		if absf(p.position.x+32)<absf(p.position.x): crossing_x = -32.0
		if absf(p.position.x-44)<absf(p.position.x-crossing_x): crossing_x = 44.0
		if absf(p.position.x-crossing_x)>maxf(.16,delta*float(p.get_meta("speed"))): return false
		if not p.has_meta("cross_target"):
			if randf()>(.75 if crossing_x==0 and p.position.z>4 else .35):
				p.set_meta("crossed",true)
				return false
			p.position.x = crossing_x
			p.set_meta("cross_target",8.0 if p.position.z<4 else 2.05)
		for other in walkers:
			if other!=p and other.visible and absf(other.position.x-crossing_x)<.3 and other.get_meta("crossing",false): return true
		for car in traffic:
			var mode: int = car.get_meta("route_mode",0)
			if mode != 0: continue
			if crosswalk_occupied(crossing_x,car,float(car.get_meta("dir"))): return true
		for car in patrols.cars:
			if crosswalk_occupied(crossing_x,car,patrols.look_ahead(car).x): return true
		p.set_meta("crossing",true)
	var target: float = p.get_meta("cross_target")
	p.rotation.y = 0.0 if target>p.position.z else PI
	p.position.z = move_toward(p.position.z,target,delta*2.5)
	p.get_node("LeftLeg").rotation.x = sin(clock*9+i)*.5
	p.get_node("RightLeg").rotation.x = -sin(clock*9+i)*.5
	sync_cozy_arms(p)
	if absf(p.position.z-target)<.02:
		p.set_meta("crossing",false)
		p.set_meta("crossed",true)
		p.remove_meta("cross_target")
	return true

var shop_names := ["Gas station","Mafia headquarters"]
var shop_prices := [1800,1200]
var shop_owned := [false,false]
var shop_moods := ["Greedy","Angry"]
var shop_owners: Array[Node3D] = []
var shop_buttons: Array[Button] = []
var shop_chase: Array[Node3D] = [null,null]
var shop_home := [Vector3(-8,0,18.3),Vector3(7,0,18.3)]
const TOM_FORECOURT := [
	TownSocial.DISTRACTION_SPOT, Vector3(-11.35,0,22.3), Vector3(-11.15,0,21.2),
	Vector3(-8.0,0,21.25), Vector3(-8.0,0,18.55), Vector3(-8.0,0,20.4),
	Vector3(-5.65,0,20.4), Vector3(-5.55,0,22.3),
]
var tom_waypoint := 1
var tom_pause := .6
var shop_labels: Array[Label3D] = []

func build_shop_owners():
	for i in range(2):
		var p := Node3D.new()
		add_child(p)
		p.position = TownSocial.DISTRACTION_SPOT if i==0 else shop_home[i]
		build_cozy_person(p,Color("#55767b") if i==0 else Color("#765044"),null,"tom" if i==0 else "larry")
		var label := Label3D.new()
		label.position = Vector3(0,1.95,0)
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.font_size = 32
		label.pixel_size = .009
		p.add_child(label)
		shop_labels.append(label)
		shop_owners.append(p)
	roll_shop_moods()

func roll_shop_moods():
	for i in range(2):
		shop_moods[i] = ["Greedy","Dishonest","Grumpy","Angry","Lazy","Friendly"].pick_random()
		shop_chase[i] = null

func purchase_shop(i: int):
	if i != 0 or not closed or shop_owned[i] or wallet<shop_prices[i]+10 or reputation<85: return
	wallet -= shop_prices[i]
	shop_owned[i] = true
	shop_chase[i] = null
	update_night()

func update_shop_owners(delta: float):
	for i in range(shop_owners.size()):
		var p := shop_owners[i]
		if not is_instance_valid(p): continue
		shop_labels[i].text = ["Tom","Larry"][i]
		if i==0 and not shop_owned[i]:
			update_tom(p,delta)
			continue
		if social.pose_held(p): continue
		var target: Vector3 = shop_home[i]
		if shop_owned[i]:
			target = Vector3(89,0,8)
		elif is_instance_valid(shop_chase[i]):
			var visitor := shop_chase[i]
			if float(visitor.get_meta("flee_until",0.0))>clock and visitor.position.distance_to(shop_home[i])<8:
				target = visitor.position
			else:
				shop_chase[i] = null
		var movement := target-p.position
		if movement.length()>.035:
			p.rotation.y = lerp_angle(p.rotation.y,atan2(movement.x,movement.z),minf(delta*5.0,1.0))
			var step := minf(movement.length(),delta*minf(3.0,movement.length()*3.0))
			p.position += movement.normalized()*step
			var stride := minf(step/maxf(delta,.001)/2.0,1.0)
			var phase := float(p.get_meta("walk_phase",0.0))+step*7.0
			p.set_meta("walk_phase",phase)
			p.get_node("LeftLeg").rotation.x = sin(phase)*.5*stride
			p.get_node("RightLeg").rotation.x = -sin(phase)*.5*stride
			sync_cozy_arms(p)
		else:
			p.get_node("LeftLeg").rotation.x = lerpf(p.get_node("LeftLeg").rotation.x,0.0,minf(delta*10.0,1.0))
			p.get_node("RightLeg").rotation.x = lerpf(p.get_node("RightLeg").rotation.x,0.0,minf(delta*10.0,1.0))
			sync_cozy_arms(p)
			if shop_owned[i]: p.hide()

func update_tom(person: Node3D, delta: float):
	if social.pose_held(person): return
	if day_time >= CIVILIAN_EVENING:
		if not person.visible: return
		var door: Vector3 = shop_home[0]
		var target := door if absf(person.position.x-door.x)<.22 else Vector3(door.x,0,person.position.z)
		if walk_crate_customer(person,target,delta,2.5) and target==door:
			person.hide()
			tom_waypoint = 0
			tom_pause = 0.0
		return
	if not person.visible:
		person.show()
	if social.waiting_for_distraction(person):
		walk_crate_customer(person,TownSocial.DISTRACTION_SPOT,delta,2.3)
		return
	if tom_pause>0.0:
		tom_pause -= delta
		return
	if walk_crate_customer(person,TOM_FORECOURT[tom_waypoint],delta,2.15):
		tom_waypoint = (tom_waypoint+1)%TOM_FORECOURT.size()
		tom_pause = 1.65 if tom_waypoint in [1,5] else .45

var laundry_crew: Array[Node3D] = []

func build_laundry_crew():
	for i in range(2):
		var p := Node3D.new()
		add_child(p)
		p.position = Vector3(5+i*4,0,19.5)
		build_cozy_person(p,Color("#353b48"))
		ball(Vector3(0,1.65,0),Vector3(.85,.10,.85),Color("#30343d"),p)
		ball(Vector3(0,1.78,0),Vector3(.56,.28,.56),Color("#30343d"),p)
		laundry_crew.append(p)

func update_laundry_crew(delta: float):
	for i in range(laundry_crew.size()):
		var p := laundry_crew[i]
		var target := Vector3(5+i*4+sin(clock*.45+i*PI)*1.6,0,19.5+cos(clock*.45+i*PI)*1.2)
		if shop_owned[1]:
			target = Vector3(89,0,8)
		elif is_instance_valid(shop_chase[1]):
			var visitor := shop_chase[1]
			if visitor.position.distance_to(shop_home[1])<9:
				target = visitor.position+Vector3(-.8+i*1.6,0,-.7)
		if is_instance_valid(alien) and mafia_chasing and not shop_owned[1]:
			target = alien.position+Vector3(-.6+i*1.2,0,0)
		var motion := target-p.position
		if motion.length()>.035:
			p.rotation.y = lerp_angle(p.rotation.y,atan2(motion.x,motion.z),minf(delta*5.0,1.0))
			var step := minf(motion.length(),delta*minf(3.4,motion.length()*3.0))
			p.position += motion.normalized()*step
			var stride := minf(step/maxf(delta,.001)/2.0,1.0)
			var phase := float(p.get_meta("walk_phase",0.0))+step*7.0
			p.set_meta("walk_phase",phase)
			p.get_node("LeftLeg").rotation.x = sin(phase)*.5*stride
			p.get_node("RightLeg").rotation.x = -sin(phase)*.5*stride
			sync_cozy_arms(p)
		else:
			p.get_node("LeftLeg").rotation.x = lerpf(p.get_node("LeftLeg").rotation.x,0.0,minf(delta*10.0,1.0))
			p.get_node("RightLeg").rotation.x = lerpf(p.get_node("RightLeg").rotation.x,0.0,minf(delta*10.0,1.0))
			sync_cozy_arms(p)
			if shop_owned[1]: p.hide()

func rename_stand():
	var dialog := ConfirmationDialog.new()
	dialog.title = "Name your stand"
	var entry := LineEdit.new()
	entry.text = stand_name
	entry.max_length = 24
	entry.custom_minimum_size = Vector2(300,44)
	dialog.add_child(entry)
	add_child(dialog)
	dialog.confirmed.connect(func():
		stand_name = entry.text.strip_edges() if not entry.text.strip_edges().is_empty() else "My Street Stand"
		stand_title.text = stand_name
		business_heading.text = stand_name + "  /  BUSINESS DESK"
		var cfg := ConfigFile.new()
		cfg.set_value("business","name",stand_name)
		cfg.save("user://business.cfg")
		dialog.queue_free())
	dialog.canceled.connect(dialog.queue_free)
	dialog.popup_centered(Vector2i(360,150))
	entry.grab_focus()

func destination_sign(words: String, pos: Vector3, size_px: int = 56):
	var sign := Label3D.new()
	sign.text = words
	sign.position = pos
	sign.font_size = size_px
	sign.pixel_size = .012
	add_child(sign)

func build_new_destinations():
	# Permanent headquarters; no purchase or lending mechanics yet.
	# Larry operates discreetly behind the laundromat.
	# Store at the eastern end of the main street.
	var x := 76.0
	box(Vector3(x,.06,14),Vector3(15,.12,12),Color("#aaa69c"))
	box(Vector3(x,1.9,17),Vector3(10,3.8,5),Color("#e7d4ac"))
	box(Vector3(x,3.9,17),Vector3(10.5,.3,5.5),Color("#47655b"))
	box(Vector3(x,3.35,14.43),Vector3(10,.8,.2),Color("#347e55"))
	var front := Label3D.new()
	front.text = "CONVENIENCE STORE"
	front.font_size = 58
	front.pixel_size = .012
	front.position = Vector3(x,3.35,14.29)
	front.rotation.y = PI
	add_child(front)
	for dx in [-3.2,3.2]:
		box(Vector3(x+dx,1.65,14.43),Vector3(2.6,1.8,.12),Color("#78b4c0"))
		box(Vector3(x+dx,2.65,14.3),Vector3(2.8,.16,.3),Color("#c65442"))
	box(Vector3(x,1.15,14.4),Vector3(1.5,2.3,.15),Color("#476b72"))
	for j in range(6):
		box(Vector3(x-6+j*2.4,.14,10.5),Vector3(.07,.02,3.0),Color("#f5efdf"))
	# Flea market grounds, with space reserved for future gameplay.
	var mx := -76.0
	box(Vector3(mx,.055,15),Vector3(19,.1,12),Color("#c6b99e"))
	for i in range(3):
		var sx := mx-6+i*6
		var tint: Color = [Color("#bf5146"),Color("#e0b04c"),Color("#477ba7")][i]
		if i==1:
			box(Vector3(sx,1.4,16),Vector3(4.4,2.8,3.7),Color("#b18961"))
			box(Vector3(sx,2.9,16),Vector3(4.72,.22,4.09),Color("#93694e"))
			box(Vector3(sx,1.04,14.09),Vector3(1.20,2.05,.11),Color("#74543e"))
			box(Vector3(sx-1.49,1.45,14.10),Vector3(.78,.81,.12),Color("#a4bbb2"))
			destination_sign("TRADING BOOTH",Vector3(sx,2.42,18),32)
			continue
		for dx in [-1.8,1.8]:
			for dz in [-1.2,1.2]:
				box(Vector3(sx+dx,1.35,16+dz),Vector3(.12,2.7,.12),Color("#80684d"))
		box(Vector3(sx,2.75,16),Vector3(4.1,.2,2.8),tint)
		box(Vector3(sx,.85,16),Vector3(3.4,.16,1.5),Color("#936d46"))
		for j in range(3):
			box(Vector3(sx-1+j,.99,16),Vector3(.55,.25,.55),Color("#d2a66b"))
	box(Vector3(mx,2.5,10),Vector3(8,.85,.2),Color("#8b5936"))
	for dx in [-3.8,3.8]:
		box(Vector3(mx+dx,1.2,10),Vector3(.2,2.4,.2),Color("#8b5936"))
	var market_sign := Label3D.new()
	market_sign.text = "FLEA MARKET"
	market_sign.font_size = 64
	market_sign.pixel_size = .012
	market_sign.position = Vector3(mx,2.5,9.86)
	market_sign.rotation.y = PI
	add_child(market_sign)

var laundry_visitors: Array[Node3D] = []
var laundry_visit_clock := 4.0

func build_laundry_visitors():
	for i in range(3):
		var p := Node3D.new()
		add_child(p)
		var tint: Color = [Color("#b35e63"),Color("#588d79"),Color("#8176ad")][i]
		build_cozy_person(p,tint)
		var basket := ball(Vector3(.4,.8,.15),Vector3(.45,.35,.4),Color("#e4d6b8"),p)
		basket.name = "LaundryBasket"
		p.set_meta("stage",-1)
		p.hide()
		laundry_visitors.append(p)

func update_laundry_visitors(delta: float):
	laundry_visit_clock -= delta
	if day_time<85.0 and laundry_visit_clock <= 0:
		laundry_visit_clock = randf_range(12,24)
		for p in laundry_visitors:
			if int(p.get_meta("stage")) == -1:
				p.position = Vector3(12,0,8)
				p.set_meta("stage",0)
				p.show()
				break
	var route := PackedVector3Array([Vector3(12,0,18.5),Vector3(7,0,18.5),Vector3(12,0,18.5),Vector3(12,0,8)])
	for p in laundry_visitors:
		var stage: int = p.get_meta("stage")
		if stage < 0: continue
		if stage == 4:
			var remaining: float = p.get_meta("wash") - delta
			p.set_meta("wash",remaining)
			if remaining <= 0:
				p.set_meta("stage",2)
				p.show()
			continue
		var target := route[stage]
		var motion := target-p.position
		if motion.length() < .08:
			if stage == 1:
				p.hide()
				p.set_meta("stage",4)
				p.set_meta("wash",randf_range(8,16))
			elif stage == 3:
				p.hide()
				p.set_meta("stage",-1)
			else:
				p.set_meta("stage",stage+1)
			continue
		p.rotation.y = atan2(motion.x,motion.z)
		p.position = p.position.move_toward(target,delta*2.3)
		p.get_node("LeftLeg").rotation.x = sin(clock*9)*.5
		p.get_node("RightLeg").rotation.x = -sin(clock*9)*.5
		sync_cozy_arms(p)

func build_riverside_district():
	# Road connects to the existing main street, with a bridge over the river.
	for side in [-1.0,1.0]:
		box(Vector3(60+side*2.85,.32,-27),Vector3(.65,.45,9),Color("#b7b4aa"))
		for j in range(5):
			box(Vector3(60+side*3.1,.85,-31+j*2),Vector3(.18,1.2,.18),Color("#7e8587"))
		box(Vector3(60+side*3.1,1.35,-27),Vector3(.15,.15,9),Color("#7e8587"))
	# Police station on the north side of the new road.
	var police_paving := box(Vector3(44,.056,-59.7),Vector3(18,.152,14.0),Color("#b8b5ad"))
	police_paving.material_override = district_art.surface("concrete",Color("#b8b5ad"))
	var police_apron := box(Vector3(49.52,.097,-54.94),Vector3(3.9,.145,5.9),DistrictArt.ASPHALT)
	police_apron.name = "Detention driveway"
	police_apron.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for x in [47.6,51.45]:
		box(Vector3(x,.102,-55.47),Vector3(.14,.126,4.1),Color("#b6aa96"))
	box(Vector3(44,2.1,-63),Vector3(13,4.2,7),Color("#b2b8b7")).material_override = district_art.surface("brick",Color("#b2b8b7"))
	box(Vector3(44,4.3,-63),Vector3(13.5,.35,7.5),Color("#345d8d"))
	box(Vector3(44,3.55,-59.43),Vector3(12,.85,.18),Color("#345d8d"))
	destination_sign("POLICE STATION",Vector3(44,3.55,-59.31),62)
	box(Vector3(44,1.15,-59.4),Vector3(1.8,2.3,.16),Color("#456579"))
	for dx in [-4.0,4.0]:
		box(Vector3(44+dx,1.75,-59.4),Vector3(2.8,1.6,.15),Color("#78a4ba"))
		box(Vector3(44+dx,1.75,-59.29),Vector3(.10,1.6,.10),Color("#e5e9e8"))
		box(Vector3(44+dx,2.65,-59.15),Vector3(3.1,.18,.55),Color("#345d8d"))
		# Patrol cars replace parked bikes.
	box(Vector3(44,2.5,-59.1),Vector3(2.4,.2,1.1),Color("#345d8d"))
	box(Vector3(48,4.65,-63),Vector3(2,.6,1.5),Color("#8d999d"))
	# Attached detention wing.
	box(Vector3(53,1.6,-63),Vector3(5,3.2,7),Color("#aab3b9")).material_override = district_art.surface("brick",Color("#aab3b9"))
	box(Vector3(53,3.3,-63),Vector3(5.3,.3,7.3),Color("#345d8d"))
	destination_sign("JAIL",Vector3(53,2.8,-59.4),40)
	for dx in [-1.4,1.4]:
		box(Vector3(53+dx,1.65,-59.43),Vector3(1.2,1.1,.12),Color("#45515c"))
		for j in range(4):
			box(Vector3(53+dx-.45+j*.3,1.65,-59.32),Vector3(.07,1.1,.08),Color("#bac3c7"))
	box(Vector3(53,1.13,-66.55),Vector3(1.42,2.26,.09),Color("#3d5661"))
	box(Vector3(53,2.48,-66.63),Vector3(.45,.17,.15),Color("#c9d9b5"))
	box(Vector3(53,.018,-67.32),Vector3(2.7,.12,1.55),Color("#aaaeb1"))
	# Recycling yard farther west, with separate collection bays.
	box(Vector3(-9,.04,-60),Vector3(20,.15,15),Color("#a8aa9c"))
	box(Vector3(-7,1.8,-65),Vector3(14,3.6,5),Color("#b8c5aa"))
	box(Vector3(-7,3.7,-65),Vector3(14.5,.3,5.5),Color("#486e52"))
	box(Vector3(-7,3.1,-62.43),Vector3(13,.8,.18),Color("#486e52"))
	destination_sign("RECYCLING CENTER",Vector3(-7,3.1,-62.31),60)
	box(Vector3(-13,.85,-58),Vector3(4.5,1.7,2.8),Color("#486e52"))
	box(Vector3(-13,1.75,-58),Vector3(4.7,.18,3),Color("#344f3b"))
	box(Vector3(-5,1.35,-62.35),Vector3(4,2.7,.16),Color("#777f80"))
	for j in range(8):
		box(Vector3(-5,.2+j*.32,-62.24),Vector3(4,.05,.08),Color("#aab1af"))
	box(Vector3(-11,1.9,-62.3),Vector3(3,1.3,.16),Color("#789ca4"))
	box(Vector3(-11,1.9,-62.18),Vector3(.12,1.3,.08),Color("#e4e7e1"))
	box(Vector3(-.5,1.15,-62.3),Vector3(1.3,2.3,.15),Color("#56635d"))
	for dx in [-6.8,6.8]:
		box(Vector3(-7+dx,1.8,-62.22),Vector3(.25,3.6,.25),Color("#738574"))
	box(Vector3(-10,4,-65),Vector3(1.5,.6,1.2),Color("#929b97"))
	for side in [-1.0,1.0]:
		for j in range(13):
			box(Vector3(-9+side*10,.7,-54-j),Vector3(.12,1.4,.12),Color("#737b72"))
		box(Vector3(-9+side*10,1.1,-60),Vector3(.12,.1,12),Color("#737b72"))

var bike_patrol: Node3D
var bike_distance := 0.0
var bike_route := Curve3D.new()

func make_police_bike(p: Vector3) -> Node3D:
	var bike := Node3D.new()
	add_child(bike)
	bike.position = p
	for z in [-.65,.65]:
		var wheel := TorusMesh.new()
		wheel.inner_radius = .30
		wheel.outer_radius = .39
		var w := mesh_at(wheel,Vector3(0,.39,z),Color("#252b30"),bike)
		w.rotation.z = PI/2
		ball(Vector3(0,.39,z),Vector3(.15,.15,.15),Color("#a9b3b9"),bike)
	for pair in [[Vector3(0,.39,-.65),Vector3(0,.9,0)],[Vector3(0,.9,0),Vector3(0,.39,.65)],[Vector3(0,.39,-.65),Vector3(0,.39,.65)],[Vector3(0,.39,.65),Vector3(0,1.05,.48)]]:
		var m := CylinderMesh.new()
		m.top_radius = .045
		m.bottom_radius = .045
		m.height = pair[0].distance_to(pair[1])
		var tube := mesh_at(m,(pair[0]+pair[1])/2,Color("#315b89"),bike)
		tube.quaternion = Quaternion(Vector3.UP,(pair[1]-pair[0]).normalized())
	ball(Vector3(0,.93,-.12),Vector3(.22,.10,.32),Color("#252b30"),bike)
	ball(Vector3(0,1.07,.48),Vector3(.65,.08,.10),Color("#252b30"),bike)
	return bike

func build_outer_loop():
	var route := Curve3D.new()
	route.add_point(Vector3(32,0,-50),Vector3.ZERO,Vector3(5,0,0))
	route.add_point(Vector3(47,0,-50),Vector3(-5,0,0),Vector3(7,0,0))
	route.add_point(Vector3(60,0,-37),Vector3(0,0,-7),Vector3(0,0,7))
	route.add_point(Vector3(60,0,40),Vector3(0,0,-7),Vector3(0,0,7))
	route.add_point(Vector3(47,0,53),Vector3(7,0,0),Vector3(-7,0,0))
	route.add_point(Vector3(-40,0,53),Vector3(7,0,0),Vector3(-7,0,0))
	route.add_point(Vector3(-53,0,40),Vector3(0,0,7),Vector3(0,0,-7))
	route.add_point(Vector3(-53,0,-37),Vector3(0,0,7),Vector3(0,0,-7))
	route.add_point(Vector3(-40,0,-50),Vector3(-7,0,0),Vector3(7,0,0))
	route.add_point(Vector3(32,0,-50),Vector3(-5,0,0))
	var points := route.get_baked_points()
	town_strip(points,3.7,.12,Color("#b5ada0"))
	town_strip(points,2.7,.18,Color("#515462"))
	for i in range(1,int(route.get_baked_length()/3.0)):
		var d := float(i)*3.0
		var p := route.sample_baked(d)
		if absf(p.z-4.7)<5: continue
		var tangent := route.sample_baked(d+.3)-p
		var mark := box(p+Vector3(0,.21,0),Vector3(.10,.025,1.5),Color("#e9d89d"))
		mark.rotation.y = atan2(tangent.x,tangent.z)
	for x in [-53.0,60.0]:
		box(Vector3(x,.19,4.7),Vector3(5.5,.08,8.4),Color("#515462")).material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		for j in range(6):
			for z in [1.1,8.3]:
				box(Vector3(x-2.1+j*.84,.25,z),Vector3(.42,.025,.65),Color("#f4eee0"))
			for side in [-1.0,1.0]:
				box(Vector3(x+side*3.4,.25,2.9+j*.72),Vector3(.65,.025,.36),Color("#f4eee0"))
	for side in [-1.0,1.0]:
		box(Vector3(-53+side*2.85,.4,-27),Vector3(.3,.6,11),Color("#b7b4aa"))
		box(Vector3(-53+side*2.85,1.0,-27),Vector3(.16,.18,11),Color("#7e8587"))
		for j in range(6):
			box(Vector3(-53+side*2.85,.65,-32+j*2),Vector3(.16,1.3,.16),Color("#7e8587"))
	bike_route = route
	build_north_businesses()
	build_south_district()
	build_nature_polish()

func update_bike_patrol(delta: float):
	if not is_instance_valid(bike_patrol):
		return
	var length := bike_route.get_baked_length()
	bike_distance = fposmod(bike_distance+delta*3.2,length)
	var p := bike_route.sample_baked(bike_distance)
	var next := bike_route.sample_baked(fposmod(bike_distance+.3,length))
	bike_patrol.position = p+Vector3(0,.20,0)
	var direction := next-p
	if direction.length()>.01:
		var tangent := direction.normalized()
		var shoulder := Vector3(-tangent.z,0,tangent.x)*2.8
		bike_patrol.position += shoulder
		bike_patrol.rotation.y = atan2(direction.x,direction.z)

const PolicePatrols := preload("res://PolicePatrols.gd")
var patrols := PolicePatrols.new()

func build_north_businesses():
	# Civic storefronts on the far side of the street, facing the home camera.
	for i in range(4):
		var x: float = [-68.0,-37.0,13.0,72.0][i]
		var z: float = -64.0
		var tint: Color = [Color("#b84d43"),Color("#58969a"),Color("#676f78"),Color("#c49a58")][i]
		var title: String = ["FIRE STATION","HOSPITAL","AUTO & TOW","MOTEL"][i]
		var w: float = 13.0 if i==0 else (19.0 if i==1 else 10.0)
		if i!=1: box(Vector3(x,.055,z),Vector3(18,.10,13),Color("#d8cbb5"))
		var asset: String = ["publicos/bombeiros","publicos/posto_saude","industrial/oficina","comercial/hotel"][i]
		var building := Node3D.new()
		add_child(building)
		var loaded := false
		if i == 1:
			box(Vector3(x,2.6,z),Vector3(19,5.2,8),Color("#d4d9d2")).material_override = district_art.surface("brick",Color("#d4d9d2"))
			box(Vector3(x,5.3,z),Vector3(19.4,.3,8.4),tint)
			for j in range(6):
				box(Vector3(x-7.5+j*3,3.5,z+4.05),Vector3(1.8,1.5,.12),Color("#78a4ba"))
			box(Vector3(x,1.2,z+4.08),Vector3(3,2.4,.16),Color("#456579"))
			box(Vector3(x,2.55,z+4.68),Vector3(4.9,.21,1.56),Color("#547e8b"))
			for dx in [-2.16,2.16]:
				box(Vector3(x+dx,1.29,z+5.28),Vector3(.13,2.58,.13),Color("#547e8b"))
			box(Vector3(x,.11,z+4.95),Vector3(4.75,.20,1.8),Color("#dbd6c4"))
			loaded = true
		elif i != 3:
			loaded = imported_prop("city/"+asset,Vector3.ZERO,w,building)
		else:
			build_roadside_motel(x,z)
			loaded = true
		building.position = Vector3(x,.12,z)
		building.rotation.y = PI
		if not loaded:
			box(Vector3(x,1.8,z),Vector3(w,3.6,6),Color("#eee0c7"))
			box(Vector3(x,3.75,z),Vector3(w+.5,.3,6.5),tint)
			box(Vector3(x,1.1,z+3.08),Vector3(1.8,2.2,.18),Color("#45616b"))
		destination_sign(title,Vector3(x,4.8,z+5.8),52)
		var road_x: float = clampf(x,-40.0,47.0)
		if i==0 or i==3:
			var access := Curve3D.new()
			access.add_point(Vector3(-53 if i==0 else 60,0,-37),Vector3.ZERO,Vector3(-5 if i==0 else 5,0,0))
			access.add_point(Vector3(x,0,-46),Vector3(0,0,5),Vector3(0,0,-5))
			access.add_point(Vector3(x,0,-57))
			road_branches.append(access)
			town_strip(access.get_baked_points(),3.0,.12,Color("#b5ada0"))
			town_strip(access.get_baked_points(),2.2,.18,Color("#515462"))
			road_x = x
		elif i!=1:
			box(Vector3(x,.10,-55.5),Vector3(4,.12,3.8),Color("#515462"))
		if i!=1:
			if i<3:
				box(Vector3(x+5,.12,-58),Vector3(5,.12,4),Color("#777b80"))
				var vehicle := "city/veiculos/caminhao_bombeiros" if i==0 else "suv"
				imported_prop(vehicle,Vector3(x+5,.19,-58),3.5,self)
			box(Vector3(x,.065,-56),Vector3(2,.12,5),Color("#c9c1b0"))
			box(Vector3((x+road_x)*.5,.07,-54),Vector3(absf(x-road_x)+2,.12,2),Color("#c9c1b0"))
			box(Vector3(road_x,.07,-53.8),Vector3(2,.12,1.6),Color("#c9c1b0"))
		add_local_resident(PackedVector3Array([Vector3(x,0,-58),Vector3(x,0,-54),Vector3(road_x,0,-54),Vector3(x,0,-54),Vector3(x,0,-58)]),tint)
		var visitor := local_residents[local_residents.size()-1]
		visitor.set_meta("wait",randf_range(2,15))

	build_hospital_forecourt()
	build_civic_expansions()
	build_river_homes()

func build_hospital_forecourt():
	var paving := Color("#ded6c4")
	var paint := Color("#f5ebd1")
	var trim := Color("#7c9c9e")
	# A single pedestrian plaza joins the ward entrance and the bus platform.
	box(Vector3(-35.1,.07,-57.39),Vector3(27.1,.16,6.4),paving).material_override = district_art.surface("concrete",paving)
	box(Vector3(-37,.151,-56.40),Vector3(1.88,.025,6.28),paving.lightened(.18))
	box(Vector3(-32.36,.153,-55.45),Vector3(10.8,.026,1.55),paving.lightened(.18))
	box(Vector3(-32.34,.143,-54.64),Vector3(10.75,.099,.16),trim)
	for x in [-47.5,-45.4,-40.26,-34.5,-32.4,-30.3,-28.2,-26.1,-24.0]:
		box(Vector3(x,.154,-57.26),Vector3(.028,.01,5.92),paving.darkened(.14))
	box(Vector3(-44,.115,-55.29),Vector3(4.65,.12,7.24),DistrictArt.ASPHALT)
	for x in [-45.70,-42.30]:
		box(Vector3(x,.185,-56.13),Vector3(.075,.019,4.8),paint)
	box(Vector3(-44,.185,-58.50),Vector3(3.45,.017,.09),paint)
	for side in [-1.0,1.0]:
		box(Vector3(-37+side*2.72,.27,-59.13),Vector3(1.0,.33,1.18),trim)
		for x in [-.25,.25]:
			ball(Vector3(-37+side*2.72+x,.58,-59.13),Vector3(.52,.47,.54),Color("#65937a"))
	destination_sign("AMBULANCE",Vector3(-44,1.27,-59.74),34)

func build_civic_expansions():
	# Used-car forecourt beside the workshop.
	box(Vector3(27,.09,-63),Vector3(12,.14,13),Color("#8e9397"))
	destination_sign("USED CARS",Vector3(27,2.6,-56.5),48)
	for i in range(4):
		var x := 24.0+float(i%2)*5.5
		var z := -66.0+float(i/2)*5.0
		imported_prop("sedan" if i%2==0 else "suv",Vector3(x,.17,z),3.3,self)
		box(Vector3(x+2,.18,z),Vector3(.08,.02,4),Color("#f3e9d6"))
	box(Vector3(27,.09,-55),Vector3(5,.12,4),Color("#8e9397"))

func build_roadside_motel(x: float,z: float):
	var motel := Node3D.new()
	add_child(motel)
	motel.position = Vector3(x,0,z)
	var mortar := Color("#bca489")
	var trim := Color("#d4a478")
	var roof := Color("#735b53")
	var art := district_art
	art.piece(self,motel,Vector3(0,1.58,0),Vector3(16,3.16,5.5),mortar,"brick")
	art.gable(self,motel,Vector3(0,3.39,0),Vector3(16.5,1.18,6.04),roof)
	art.piece(self,motel,Vector3(0,2.60,3.43),Vector3(16.28,.18,1.72),Color("#96664c"),"roof")
	art.piece(self,motel,Vector3(0,2.70,4.31),Vector3(16.22,.24,.16),roof)
	art.piece(self,motel,Vector3(0,.067,3.51),Vector3(16.4,.12,1.68),Color("#b9af9e"),"concrete")
	art.paint_sign(motel,"RIVERBEND MOTEL",Vector3(0,2.71,4.42),47,Color("#f4e3b8"))
	for dx in [-6.0,-3.05,3.05,6.0]:
		art.door(self,motel,Vector3(dx,1.05,2.811),roof.darkened(.16))
		art.window(self,motel,Vector3(dx+.99,1.47,2.805),Vector2(.71,.78),trim)
		art.piece(self,motel,Vector3(dx-1.03,1.29,4.18),Vector3(.18,2.54,.18),trim)
		art.piece(self,motel,Vector3(dx,.125,5.11),Vector3(2.74,.12,2.50),DistrictArt.ASPHALT,"asphalt")
	art.door(self,motel,Vector3(0,1.09,2.84),Color("#505950"))
	art.paint_sign(motel,"OFFICE",Vector3(0,2.42,2.91),24,Color("#4b4542"))
	for dx in [-1.34,1.34]:
		art.planter(self,motel,Vector3(dx,0,3.64),roof)
		art.window(self,motel,Vector3(dx,1.59,2.80),Vector2(.96,1.03),trim)

func build_river_homes():
	box(Vector3(3,.095,-46.3),Vector3(82,.08,1.4),Color("#c9c1b0"))
	box(Vector3(3,.095,-53.7),Vector3(82,.08,1.4),Color("#c9c1b0"))
	for i in range(5):
		var x: float = -35.0+i*17.0
		var z: float = -40.0
		var lot := Node3D.new()
		add_child(lot)
		lot.position = Vector3(x,0,z)
		box(Vector3(x,.035,z),Vector3(12,.07,9),Color("#78965e"))
		var variant: String = ["a","d","n","a","d"][i]
		var packed := load("res://houses/building-type-%s.glb" % next_house_design()) as PackedScene
		if packed != null:
			var home := packed.instantiate() as Node3D
			lot.add_child(home)
			home.scale = Vector3.ONE*4.0
			home.rotation.y = PI
			vary_roof(home,[Color("#9a7257"),Color("#65869b"),Color("#8c768f"),Color("#687e60"),Color("#b39161")][i])
		box(Vector3(x,.065,-45.5),Vector3(1.6,.12,4),Color("#c9c1b0"))
		box(Vector3(x+4,.065,-45.5),Vector3(2.6,.12,4.8),Color("#b9b4aa"))
		for side in [-1.0,1.0]:
			box(Vector3(x+side*5.8,.35,z),Vector3(.12,.7,8.5),Color("#c6b69c"))
		for j in range(3):
			ball(Vector3(x-4+j*.8,.25,z+3),Vector3(.7,.5,.7),Color("#557d49"))
		add_household(PackedVector3Array([Vector3(x,0,-43),Vector3(x,0,-47),Vector3(x+4,0,-47),Vector3(x,0,-47),Vector3(x,0,-43)]),Color("#728b9c"))

func build_south_district():
	for side in [-1.0,1.0]:
		var x: float = -72.0 if side<0 else 76.0
		var junction: float = -53.0 if side<0 else 60.0
		var access := Curve3D.new()
		access.add_point(Vector3(junction,0,40),Vector3.ZERO,Vector3(side*5,0,0))
		access.add_point(Vector3(x,0,49),Vector3(0,0,-5),Vector3(0,0,5))
		access.add_point(Vector3(x,0,57))
		road_branches.append(access)
		town_strip(access.get_baked_points(),3.0,.14,Color("#b5ada0"))
		town_strip(access.get_baked_points(),2.2,.20,Color("#515462"))
		box(Vector3(x,.04,65),Vector3(18,.08,14),Color("#ad9878"))
		for dx in [-8.5,8.5]:
			box(Vector3(x+dx,.55,65),Vector3(.15,1.1,13),Color("#b7a58b"))
		box(Vector3(x,.55,71.5),Vector3(17,1.1,.15),Color("#b7a58b"))
		for j in range(5):
			var px: float = x-7+j*3.5
			box(Vector3(px,.45,59),Vector3(1.8,.9,.16),Color("#e4a34e"))
			box(Vector3(px,.65,58.9),Vector3(1.8,.16,.06),Color("#f4e7d1"))
		box(Vector3(x-4,.35,66),Vector3(3,.7,2),Color("#947653"))
		box(Vector3(x+4,.25,68),Vector3(3,.5,2),Color("#aaa39a"))
		destination_sign("CONSTRUCTION",Vector3(x,2.0,60),48)
	box(Vector3(3,.095,57.4),Vector3(78,.08,1.4),Color("#c9c1b0"))
	for i in range(4):
		var x: float = [-31.0,-12.0,20.0,39.0][i]
		var design := next_house_design()
		if i in [1,2]:
			# Retain resident IDs and put both households near neighboring lots.
			var home_x := -33.2 if i==1 else 41.0
			var lane_x := -34.8 if i==1 else 42.7
			add_household(PackedVector3Array([Vector3(home_x,0,62.1),Vector3(home_x,0,57.4),
				Vector3(lane_x,0,57.4),Vector3(home_x,0,57.4),Vector3(home_x,0,62.1)]),Color("#728b9c"))
			continue
		var z: float = 66.0
		box(Vector3(x,.035,z),Vector3(15,.07,14),Color("#78965e"))
		var packed := load("res://houses/building-type-%s.glb" % design) as PackedScene
		if packed != null:
			var home := packed.instantiate() as Node3D
			add_child(home)
			home.position = Vector3(x,0,z)
			home.scale = Vector3.ONE*5.0
			home.rotation.y = PI
			vary_roof(home,Color.WHITE)
		box(Vector3(x,.065,59.5),Vector3(1.6,.12,5),Color("#c9c1b0"))
		box(Vector3(x+5,.065,58.5),Vector3(2.8,.12,6.4),Color("#b9b4aa"))
		for side in [-1.0,1.0]:
			box(Vector3(x+side*7.3,.35,z),Vector3(.12,.7,13),Color("#c6b69c"))
		for j in range(3):
			ball(Vector3(x-5+j*.8,.25,69),Vector3(.7,.5,.7),Color("#557d49"))
		add_household(PackedVector3Array([Vector3(x,0,62),Vector3(x,0,57.4),Vector3(x+6,0,57.4),Vector3(x,0,57.4),Vector3(x,0,62)]),Color("#728b9c"))
	build_community_center()

var district_spines: Array[Curve3D] = []
var district_links: Array[Curve3D] = []

func repeated_road_boxes(points: PackedVector3Array, dimensions: Vector3, tint: Color, unshaded: bool = false):
	var shape := BoxMesh.new()
	shape.size = dimensions
	var instances := MultiMesh.new()
	instances.transform_format = MultiMesh.TRANSFORM_3D
	instances.mesh = shape
	instances.instance_count = points.size()
	for i in range(points.size()):
		instances.set_instance_transform(i,Transform3D(Basis.IDENTITY,points[i]))
	var batch := MultiMeshInstance3D.new()
	batch.multimesh = instances
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	if unshaded: material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	batch.material_override = material
	batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(batch)

func build_outer_districts():
	for side in [-1.0,1.0]:
		var bridge_x: float = side*145.0
		var street_x: float = side*108.0
		var nameplate := "WESTWOOD" if side<0 else "EASTBANK"
		var spine := Curve3D.new()
		spine.add_point(Vector3(bridge_x,0,52))
		spine.add_point(Vector3(bridge_x,0,-49),Vector3(0,0,4),Vector3(0,0,-3))
		spine.add_point(Vector3(side*138,0,-57),Vector3(side*4,0,0),Vector3(-side*5,0,0))
		spine.add_point(Vector3(side*103,0,-57))
		district_spines.append(spine)
		var link := Curve3D.new()
		link.add_point(Vector3(street_x,0,4.7))
		link.add_point(Vector3(street_x,0,45),Vector3(0,0,-5),Vector3(0,0,4))
		link.add_point(Vector3(side*115,0,52),Vector3(-side*4,0,0),Vector3(side*5,0,0))
		link.add_point(Vector3(bridge_x,0,52))
		district_links.append(link)
		for curve in [spine,link]:
			town_strip(curve.get_baked_points(),3.25,.095,Color("#b5ada0"))
			town_strip(curve.get_baked_points(),2.5,.155,Color("#515462"))
		for x in [bridge_x,street_x]:
			box(Vector3(x,.095,4.7),Vector3(5.1,.14,7),Color("#515462"))
		for rail in [-1.0,1.0]:
			box(Vector3(bridge_x+rail*2.7,.47,river_z(bridge_x)),Vector3(.22,.94,10.4),Color("#a3aaa1"))
			for z in [-4.7,0.0,4.7]:
				box(Vector3(bridge_x+rail*2.7,.57,river_z(bridge_x)+z),Vector3(.29,1.14,.28),Color("#cfcec0"))
		box(Vector3(side*133,.02,8.0),Vector3(86,.12,1.75),Color("#c5bba8"))
		destination_sign(nameplate,Vector3(side*97,2.4,-1.3),54)
		var trail_x: float = side*160.6
		destination_sign(nameplate+" TRAIL",Vector3(trail_x+side*2.1,1.62,24),39)
		var river_landing := landscape.bank_trail_point(self,trail_x,1.0)
		landscape.walk(self,PackedVector3Array([river_landing,Vector3(trail_x,0,2.52)]),.79,.086)
		landscape.walk(self,PackedVector3Array([Vector3(trail_x,0,7.18),Vector3(trail_x,0,42)]),.79,.084)
		var crosswalk := PackedVector3Array()
		for i in range(6):
			crosswalk.append(Vector3(trail_x,.198,2.98+i*.67))
		repeated_road_boxes(crosswalk,Vector3(1.73,.017,.28),Color("#e5dcbe"),true)
		box(Vector3(side*162,.02,42),Vector3(17,.10,9.5),Color("#b5aa8b"))
		for offset in [-5.0,0.0,5.0]:
			box(Vector3(side*(162+offset),.46,42),Vector3(2.7,.17,.83),Color("#8e6748"))
			for bench_end in [-.94,.94]:
				box(Vector3(side*(162+offset)+bench_end,.24,42),Vector3(.17,.46,.68),Color("#626b63"))
		for x in [117.0,132.0,153.0,168.0]:
			build_district_home(side*x,-9.0,1.55,side)
		for x in [109.0,123.0,136.0]:
			build_district_home(side*x,-64.0,-59.55,side)
		for x in [118.0,132.0]:
			build_district_home(side*x,60.0,55.2,side)
		build_district_grove(side)

func build_district_home(x: float, z: float, sidewalk: float, side: float):
	var toward_street := signf(sidewalk-z)
	var variant := posmod(roundi(absf(x)*3.0+absf(z)*7.0)+(5 if side>0.0 else 0),12)
	var roof_color: Color = DistrictArt.ROOFS[variant%DistrictArt.ROOFS.size()]
	box(Vector3(x,.025,z),Vector3(9.3,.12,8.5),Color("#83a26b")).material_override = district_art.surface("earth",Color("#799663"))
	district_art.neighborhood_house(self,Vector3(x,0,z),toward_street,variant)
	var front := z+toward_street*2.78
	var doorway := Vector3(x,0,front+toward_street*.36)
	var walk := Vector3(x,0,sidewalk)
	var path_length := absf(walk.z-doorway.z)
	box(doorway.lerp(walk,.5)+Vector3(0,.045,0),Vector3(1.45,.10,path_length+.35),Color("#d6c3a7"))
	add_household(PackedVector3Array([doorway,walk,walk+Vector3(side*4.0,0,0),walk,doorway]),roof_color)

func build_district_grove(side: float):
	var sites: Array[Vector3] = []
	var heights: Array[float] = []
	for x in [98.0,114.0,122.0,136.0,152.0,166.0,172.0]:
		for z in [-47.0,-40.0,-16.0,16.0,26.0,36.0,48.0,68.0]:
			if (x>=152.0 and z>=16.0 and z<=48.0) or (x==114.0 and z==48.0): continue
			sites.append(Vector3(side*(x+sin(z)*1.8),0,z))
			heights.append(1.25+absf(sin(z+x))*.67)
	build_tree_grove(sites,heights)

func build_nature_polish():
	var rng := RandomNumberGenerator.new()
	rng.seed = 82417
	var patches: Array[Vector3] = []
	# Keep vegetation outside road, driveway, building and construction footprints.
	for i in range(34):
		var x := -84.0+i*5.0
		if absf(x+53)<7 or absf(x-60)<7: continue
		var river_z := -27+sin(x*.065)*2
		for side in [-1.0,1.0]:
			patches.append(Vector3(x+rng.randf_range(-.8,.8),0,river_z+side*3.96))
	for x in [-84.0,-63.0,64.0,85.0]:
		for z in [-20.0,-15.0,28.0,33.0]:
			patches.append(Vector3(x,0,z))
	for x in [-46.0,49.0]:
		for z in [63.0,69.0]:
			patches.append(Vector3(x,0,z))
	for i in range(patches.size()-1,-1,-1):
		if fishing_clearance(patches[i]) or park_road_clearance(patches[i]): patches.remove_at(i)
	var shrub := SphereMesh.new()
	shrub.radial_segments = 6
	shrub.rings = 3
	var rock := SphereMesh.new()
	rock.radial_segments = 5
	rock.rings = 3
	var flower := SphereMesh.new()
	flower.radial_segments = 5
	flower.rings = 3
	nature_batch(shrub,patches,Vector3(1.8,1.05,1.5),Color("#426d38"),Color("#81a958"),rng)
	nature_batch(rock,patches,Vector3(.85,.52,.72),Color("#8c9386"),Color("#b9b8a8"),rng)
	nature_batch(flower,patches,Vector3(.24,.30,.24),Color("#e9c45d"),Color("#f4e5d8"),rng)

	# Distinct groves in unused land, leaving the civic and future development lots open.
	var grove: Array[Vector3] = []
	var zones := [Rect2(-86,-49,10,12),Rect2(-85,-72,8,12),Rect2(-57,-72,10,9),Rect2(59,-72,4,12),Rect2(83,-49,4,12),Rect2(83,-72,4,13),Rect2(-85,44,8,10),Rect2(83,44,4,10),Rect2(-56,61,13,10),Rect2(49,62,13,10),Rect2(-44,36,12,9),Rect2(40,45,9,4)]
	for zone in zones:
		for x in range(int(zone.position.x),int(zone.end.x),4):
			for z in range(int(zone.position.y),int(zone.end.y),4):
				var candidate := Vector3(x+rng.randf_range(-.7,.7),0,z+rng.randf_range(-.7,.7))
				if bike_route.get_closest_point(candidate).distance_to(candidate)>7.0 and not fishing_clearance(candidate) and not park_road_clearance(candidate):
					grove.append(candidate)
	var sizes: Array[float] = []
	for p in grove:
		sizes.append(rng.randf_range(1.05,1.75))
	build_tree_grove(grove,sizes)
	var grass := CylinderMesh.new()
	grass.top_radius = 0.0
	grass.bottom_radius = .18
	grass.height = 1.0
	grass.radial_segments = 4
	nature_batch(grass,patches,Vector3(1.1,.95,1.1),Color("#527a36"),Color("#9db65d"),rng)

func nature_batch(mesh: Mesh, patches: Array[Vector3], dimensions: Vector3, low: Color, high: Color, rng: RandomNumberGenerator):
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = patches.size()*3
	for i in range(mm.instance_count):
		var p := patches[int(i/3.0)]
		var offset := Vector3(rng.randf_range(-1.0,1.0),dimensions.y*.5,rng.randf_range(-.65,.65))
		var scale_vec := dimensions*rng.randf_range(.65,1.3)
		mm.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(scale_vec),p+offset))
		mm.set_instance_color(i,low.lerp(high,rng.randf()))
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 1.0
	var batch := MultiMeshInstance3D.new()
	batch.multimesh = mm
	batch.material_override = mat
	batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(batch)

var trash_units := 0
var sanitation_done := false
var sanitation_truck: Node3D
var sanitation_bins: Array[Node3D] = []
var sanitation_stops: Array[float] = []
var sanitation_distance := 0.0
var sanitation_pause := 0.0
var sanitation_index := 0

func build_sanitation():
	sanitation_truck = Node3D.new()
	add_child(sanitation_truck)
	var body := BoxMesh.new()
	body.size = Vector3(1.6,1.5,2.5)
	mesh_at(body,Vector3(0,1.1,-.45),Color("#507c51"),sanitation_truck)
	var cab := BoxMesh.new()
	cab.size = Vector3(1.5,1.3,1.0)
	mesh_at(cab,Vector3(0,1.0,1.25),Color("#e0e5dc"),sanitation_truck)
	for x in [-.78,.78]:
		for z in [-1.2,1.2]:
			ball(Vector3(x,.35,z),Vector3(.35,.65,.65),Color("#252b30"),sanitation_truck)
	sanitation_truck.hide()
	var length := bike_route.get_baked_length()
	if length < 1.0: return
	for i in range(12):
		var d := (float(i)+.5)*length/12.0
		sanitation_stops.append(d)
		var p := bike_route.sample_baked(d)
		var t := (bike_route.sample_baked(minf(d+.3,length))-p).normalized()
		var bin := Node3D.new()
		add_child(bin)
		bin.position = p+Vector3(-t.z,0,t.x)*3.1
		var b := BoxMesh.new()
		b.size = Vector3(.55,.8,.55)
		mesh_at(b,Vector3(0,.4,0),Color("#385d42"),bin)
		var lid := BoxMesh.new()
		lid.size = Vector3(.62,.1,.62)
		mesh_at(lid,Vector3(0,.85,0),Color("#273d32"),bin)
		bin.hide()
		sanitation_bins.append(bin)

func reset_sanitation():
	sanitation_done = false
	sanitation_distance = 0.0
	sanitation_pause = 0.0
	sanitation_index = 0
	if is_instance_valid(sanitation_truck): sanitation_truck.hide()
	for bin in sanitation_bins: bin.visible = day % 7 == 0

func update_sanitation(delta: float):
	if day % 7 != 0 or sanitation_done or not is_instance_valid(sanitation_truck): return
	if day_time < 5.0: return
	var length := bike_route.get_baked_length()
	if length < 1.0: return
	sanitation_truck.show()
	if sanitation_pause > 0.0:
		sanitation_pause -= delta
		return
	sanitation_distance = minf(length,sanitation_distance+delta*5.0)
	var p := bike_route.sample_baked(sanitation_distance)
	var t := (bike_route.sample_baked(minf(sanitation_distance+.4,length))-p).normalized()
	sanitation_truck.position = p+Vector3(-t.z,.2,t.x)*1.2
	if t.length() > .01: sanitation_truck.rotation.y = atan2(t.x,t.z)
	if sanitation_index < sanitation_stops.size() and sanitation_distance >= sanitation_stops[sanitation_index]:
		sanitation_bins[sanitation_index].hide()
		sanitation_index += 1
		sanitation_pause = 1.4
	if sanitation_distance >= length:
		sanitation_done = true
		trash_units = 0
		sanitation_truck.hide()

# Rebuild unskinned render meshes outside the imported skeleton and animation tree.
func safe_static_model(asset: String, extent: float, parent: Node3D) -> bool:
	var path := "res://visuals/"+asset+".glb"
	var packed := prop_scene(path)
	if packed == null: return false
	var source := packed.instantiate() as Node3D
	if source == null: return false
	var holder := Node3D.new()
	parent.add_child(holder)
	var bounds := AABB()
	var found := false
	for child in source.find_children("*","MeshInstance3D",true,false):
		var original := child as MeshInstance3D
		if original.mesh == null: continue
		var transform := original.transform
		var ancestor := original.get_parent()
		while ancestor is Node3D:
			transform = ancestor.transform * transform
			ancestor = ancestor.get_parent()
		var copy := MeshInstance3D.new()
		copy.mesh = original.mesh
		holder.add_child(copy)
		copy.transform = transform
		var b: AABB = transform * copy.get_aabb()
		bounds = bounds.merge(b) if found else b
		found = true
	source.free()
	var span := maxf(bounds.size.x,maxf(bounds.size.y,bounds.size.z))
	if not found or span < .00001 or not is_finite(span):
		holder.queue_free()
		return false
	var factor := extent/span
	holder.scale = Vector3.ONE*factor
	holder.position = -Vector3(bounds.get_center().x,bounds.position.y,bounds.get_center().z)*factor
	return true

func residential_mailbox(p: Vector3, facing: float):
	var post := Node3D.new()
	add_child(post)
	post.position = p
	post.rotation.y = facing
	var pole := BoxMesh.new()
	pole.size = Vector3(.10,.85,.10)
	mesh_at(pole,Vector3(0,.425,0),Color("#79624c"),post)
	var mail := BoxMesh.new()
	mail.size = Vector3(.35,.27,.50)
	mesh_at(mail,Vector3(0,.93,0),Color("#547789"),post)
	var flag := BoxMesh.new()
	flag.size = Vector3(.04,.22,.08)
	mesh_at(flag,Vector3(.19,.99,0),Color("#bf5141"),post)

func build_residential_details():
	for x in [-22.0,0.0,22.0,34.0]:
		residential_mailbox(Vector3(x-1.8,0,1.25),0.0)
	for i in range(5):
		var d := side_route.get_baked_length()*(.20+float(i)*.15)
		var road := side_route.sample_baked(d)
		var tangent := (side_route.sample_baked(d+.4)-side_route.sample_baked(d-.4)).normalized()
		var outward := Vector3(-tangent.z,0,tangent.x)
		residential_mailbox(road+outward*3.5+tangent*1.6,atan2(outward.x,outward.z)+PI)
	for i in range(5):
		residential_mailbox(Vector3(-35.0+i*17.0-1.8,0,-46.9),PI)
	for x in [-31.0,-12.0,20.0,39.0]:
		residential_mailbox(Vector3(x-1.8,0,56.5),PI)
	# Select small decorative assets by filename, with no dependency on a particular pack layout.
	add_pack_prop("survival",["backpack","bedroll","crate"],Vector3(-4,0,-4),.75,tent)
	add_pack_prop("furniture",["desk","table"],Vector3(-2,0,-4),1.2,shed)
	add_pack_prop("furniture",["chair"],Vector3(-3,0,-4),.8,shed)
	add_pack_prop("survival",["campfire","lantern"],Vector3(1,0,-4),.55,tent)
	add_pack_prop("furniture",["shelf","cabinet"],Vector3(-4,0,-5),1.3,shed)
	for i in range(10):
		var x := -43.0+float(i)*9.0
		var z := -27.0+sin(x*.065)*2.0+5.1
		add_pack_prop("nature",["rock","bush","flower"],Vector3(x,0,z),.7,self)

func add_pack_prop(pack: String, keywords: Array, pos: Vector3, extent: float, parent: Node3D):
	var choices: Array[String] = []
	for file in visual_models():
		if not file.begins_with(pack+"-") or not file.ends_with(".glb"): continue
		for word in keywords:
			if file.contains(word):
				choices.append(file.trim_suffix(".glb"))
				break
	if not choices.is_empty():
		imported_prop(choices.pick_random(),pos,extent,parent)

var alien: Node3D
const TownHUD := preload("res://TownHUD.gd")
var alien_hud: CanvasLayer
var town_hud: TownHUD
var alien_status: Label
const STICK_NEUTRAL := Vector2(45,45)
const STICK_TRAVEL := 55.0
const STICK_SIZES := [.80,1.0,1.25]
const OPTIONS_PATH := "user://baby_bucks_options.cfg"
const SPRINT_START := .84
const SPRINT_RELEASE := .70
var stick_base: Panel
var stick_knob: Panel
var stick_ring: StyleBoxFlat
var stick_thumb: StyleBoxFlat
var stick_id := -1
var stick_vector := Vector2.ZERO
var stick_size_index := 1
var alien_running := false
var settings_panel: PanelContainer
const LanCoop := preload("res://LanCoop.gd")
var lan_coop := LanCoop.new()
var traffic_impact := preload("res://TrafficImpact.gd").new()
var cemetery := preload("res://Cemetery.gd").new()
const TownEconomy := preload("res://TownEconomy.gd")
var town_economy := TownEconomy.new()
const OptionsMenu := preload("res://OptionsMenu.gd")
var options_menu: OptionsMenu
var options_file := ConfigFile.new()
const WaterHazards := preload("res://WaterHazards.gd")
var water := WaterHazards.new()
var recovery_time := 0.0
var hospital_spawn := Vector3(-37,0,-57.8)
var alien_home := Vector3(-2,0,-11)
var alien_stride := 0.0

func setup_alien():
	collect_world_solids(self)
	crate.hide()
	stand.hide()
	shed.hide()
	shack.hide()
	tent.hide()
	alien = Node3D.new()
	add_child(alien)
	alien.position = alien_home
	player_character = gobkit_cast.dress(alien,"player",appearance_preset)
	if not player_character:
		var design := player_art.build(alien,character_art)
		appearance_parts = design.parts
		shoe_collars.assign(design.collars)
	paint_player_appearance()
	alien.scale = Vector3.ONE*.95
	traffic_impact.setup(self)
	view_camera.size = 17.0
	alien_hud = CanvasLayer.new()
	add_child(alien_hud)
	var root := Control.new()
	alien_hud.add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = preload("res://CozyTheme.gd").make()
	cemetery.setup(self,root)
	town_hud = TownHUD.new()
	root.add_child(town_hud)
	alien_status = town_hud.status
	police_status = town_hud.alert
	refresh_day_hud()
	refresh_recycling_hud()
	alien_status.text = "Home • Tent"
	stick_base = Panel.new()
	root.add_child(stick_base)
	stick_base.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	stick_base.position += Vector2(24,-180)
	stick_base.size = Vector2(150,150)
	stick_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stick_ring = StyleBoxFlat.new()
	stick_ring.bg_color = Color("#85664c70")
	stick_ring.set_border_width_all(2)
	stick_ring.set_corner_radius_all(80)
	stick_base.add_theme_stylebox_override("panel",stick_ring)
	stick_knob = Panel.new()
	stick_base.add_child(stick_knob)
	stick_knob.size = Vector2(60,60)
	stick_knob.position = STICK_NEUTRAL
	stick_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stick_thumb = StyleBoxFlat.new()
	stick_thumb.set_corner_radius_all(32)
	stick_knob.add_theme_stylebox_override("panel",stick_thumb)
	show_sprint_feedback()
	var home := Button.new()
	root.add_child(home)
	home.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	home.position += Vector2(-284,16)
	home.size = Vector2(208,48)
	home.add_theme_font_size_override("font_size",17)
	home.text = "Return to Escape Pod"
	home.pressed.connect(return_to_escape_pod)
	recall_button = home
	var gear := Button.new()
	root.add_child(gear)
	gear.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	gear.position += Vector2(-66,16)
	gear.size = Vector2(48,48)
	gear.text = "⚙"
	settings_panel = PanelContainer.new()
	root.add_child(settings_panel)
	settings_panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	settings_panel.position += Vector2(-250,76)
	settings_panel.custom_minimum_size = Vector2(230,90)
	var settings_text := Label.new()
	settings_text.text = "Settings"
	var save_menu := VBoxContainer.new()
	settings_panel.add_child(save_menu)
	save_menu.add_child(settings_text)
	var save_button := Button.new()
	save_button.text = "Save game"
	save_menu.add_child(save_button)
	save_button.pressed.connect(show_manual_save)
	var load_button := Button.new()
	load_button.text = "Load game"
	save_menu.add_child(load_button)
	load_button.pressed.connect(show_load_history)
	var options_button := Button.new()
	options_button.text = "Options"
	save_menu.add_child(options_button)
	options_button.pressed.connect(show_options)
	var coop_button := Button.new()
	coop_button.text = "Local Co-op"
	save_menu.add_child(coop_button)
	coop_button.pressed.connect(func():
		settings_panel.hide()
		lan_coop.open(can_start_coop()))
	var quit_button := Button.new()
	quit_button.text = "Quit"
	save_menu.add_child(quit_button)
	quit_button.pressed.connect(func():
		var confirm := ConfirmationDialog.new()
		confirm.title = "Quit game?"
		confirm.dialog_text = "Unsaved progress will be lost."
		confirm.ok_button_text = "Quit without saving"
		settings_panel.add_child(confirm)
		confirm.confirmed.connect(func():
			save_ready = false
			get_tree().quit())
		confirm.canceled.connect(confirm.queue_free)
		confirm.popup_centered())
	settings_panel.hide()
	gear.pressed.connect(func(): settings_panel.visible = not settings_panel.visible)
	setup_bus_controls(root)
	setup_load_menu(root)
	setup_options_menu(root)
	setup_recycling(root)
	setup_home_mode(root)
	setup_hat_cart(root)
	setup_yard_sale(root)
	setup_fishing_controls(root)
	setup_bear_guard()
	setup_interior(root)
	setup_police(root)
	shop_life.world = self
	setup_business_rooms()
	shop_life.setup(self,root)
	setup_second_bear()
	forest.setup(self)
	bog_town.setup(self,root)
	maple_park.setup(self)
	westwood.setup(self,root)
	northside.setup(self,root)
	southside.setup(self,root)
	social.setup(self,root)
	lot = HomeLot.new()
	root.add_child(lot)
	lot.setup(self)
	setup_sleep_overlay(root)
	water.setup(self,root)
	technology.setup(self,root)
	escape_pod.setup(self,root)
	lan_coop.setup(self,root)
	house_co_owner.setup(self,root,shop_life.clerks[ShopLife.Venue.HOUSE_CO])
	camera_focus = alien.position
	view_camera.position = camera_focus+Vector3(36,90,132)
	view_camera.look_at(camera_focus)

func can_start_coop() -> bool:
	return not (escape_pod.crash_time>=0.0 or escape_pod.inside or house_co_owner.panel.visible
		or inside_mode or active_business>=0 or at_home_mode or jailed or wall_map_open
		or sleeping_transition or cliff_fall_elapsed>=0.0 or emergency_active or police_escort
		or water.wet() or water.in_recovery() or bus_state in [BusState.BOARDING,BusState.RIDING]
		or social.stage!=TownSocial.Stage.NONE or social.stun_left>0 or shop_life.panel.visible
		or technology.panel.visible or load_menu.visible or options_menu.visible or appearance_menu.visible
		or bus_picker.visible or forced_player_motion() or not alien.visible)

func walk_direction(motion: Vector2) -> Vector3:
	var right := view_camera.global_transform.basis.x
	right.y = 0
	var forward := -view_camera.global_transform.basis.z
	forward.y = 0
	return right.normalized()*motion.x-forward.normalized()*motion.y

func forced_player_motion() -> bool:
	return traffic_impact.active() or cemetery.player_locked()

func lock_player_controls():
	stop_player_input()
	close_fishing()
	cancel_bus_trip()
	social.hide_actions()
	escape_pod.hide_actions()
	settings_panel.hide()
	stick_base.hide()
	for control in [technology.field_button,technology.use_button,enter_home_button,inside_button,pickup_button,recycle_button,yard_buy,hat_buy,hat_wear]:
		control.hide()

func animate_walking_pose(actor: Node3D, swing: float):
	actor.get_node("LeftLeg").rotation.x = swing
	actor.get_node("RightLeg").rotation.x = -swing
	sync_cozy_arms(actor)

func return_to_escape_pod():
	if escape_pod.crash_time>=0.0 or sleeping_transition or house_co_owner.panel.visible: return
	if water.in_recovery() or cliff_fall_elapsed>=0.0 or forced_player_motion(): return
	if wall_map_open: close_wall_map()
	if escape_pod.inside:
		escape_pod.use_door()
		return
	if not technology.field_safe() or technology.panel.visible or shop_life.panel.visible: return
	if active_business>=0: leave_business_room()
	if inside_mode: close_interior()
	at_home_mode = false
	apply_home_actions(["","",""])
	escape_pod.enter(EscapePod.TELEPORT_TUBE)

func alien_touch(event: InputEvent):
	if event is InputEventScreenTouch and not event.pressed and event.index==stick_id:
		stop_player_input()
		return
	if not is_instance_valid(stick_base) or not stick_base.visible or home_computer_open or sleeping_transition or emergency_active or water.in_recovery() or bus_picker.visible or load_menu.visible or options_menu.visible or appearance_menu.visible or social.stage!=TownSocial.Stage.NONE or social.stun_left>0 or technology.panel.visible or shop_life.panel.visible: return
	joystick_touch(event)

func joystick_touch(event: InputEvent):
	if event is InputEventScreenTouch:
		if not event.pressed and event.index==stick_id:
			stop_player_input()
			return
		if event.pressed and stick_id == -1 and stick_base.get_global_rect().has_point(event.position):
			stick_id = event.index
			move_alien_stick(event.position)
	elif event is InputEventScreenDrag and event.index == stick_id:
		move_alien_stick(event.position)

func move_alien_stick(point: Vector2):
	var offset := point-stick_base.get_global_rect().get_center()
	var scale_factor: float = STICK_SIZES[stick_size_index]
	stick_vector = (offset/(STICK_TRAVEL*scale_factor)).limit_length()
	stick_knob.position = (STICK_NEUTRAL+stick_vector*STICK_NEUTRAL.x)*scale_factor

func show_sprint_feedback():
	stick_ring.border_color = Color("#ffd48c") if alien_running else Color("#ffffff77")
	stick_thumb.bg_color = Color("#ffe2a7") if alien_running else Color("#d6e7e3bb")

func update_alien(delta: float):
	shop_life.flower_button.hide()
	if escape_pod.crash_time>=0.0:
		escape_pod.advance_crash(delta)
		return
	if traffic_impact.active():
		traffic_impact.step(delta)
		return
	if cemetery.player_locked():
		cemetery.step_player(delta)
		return
	if house_co_owner.panel.visible or escape_pod.storage.visible: return
	technology.tick(delta)
	if home_computer_open or technology.panel.visible or shop_life.panel.visible:
		escape_pod.hide_actions()
		return
	if social.stage!=TownSocial.Stage.NONE:
		social.animate(delta)
		return
	if social.stun_left>0:
		social.step_stun(delta)
		return
	if wall_map_open or load_menu.visible or options_menu.visible or bus_picker.visible or appearance_menu.visible:
		escape_pod.hide_actions()
		return
	if water.in_recovery():
		escape_pod.hide_actions()
		water.step_recovery(delta)
		return
	if cliff_fall_elapsed>=0.0:
		update_cliff_fall(delta)
		return
	update_hat_controls()
	if sleeping_transition:
		update_sleep_transition(delta)
		return
	if escape_pod.inside:
		recycle_notice_time = maxf(0.0,recycle_notice_time-delta)
		escape_pod.update_room(delta)
		return
	if inside_mode:
		update_walkable_home(delta)
		return
	if active_business>=0:
		clock += delta
		update_business_room(delta)
		if active_business>=0 and not shop_life.blocks_shop(): social.update(delta)
		return
	clock += delta
	day_time += delta*DAY_CLOCK_RATE
	if day_time >= 150:
		advance_alien_day()
	update_wild_edges(delta)
	update_civilian_traffic(delta)
	update_sanitation(delta)
	update_office(delta)
	update_local_residents(delta)
	update_living_town(delta)
	update_bike_patrol(delta)
	patrols.step(delta)
	update_shop_owners(delta)
	update_laundry_crew(delta)
	update_laundry_visitors(delta)
	update_sidewalk_walkers(delta)
	if jailed:
		social.hide_actions()
		update_jail_room(delta)
		return
	if update_bus(delta):
		social.hide_actions()
		follow_player(delta)
		refresh_day_hud()
		update_daylight()
		return
	var motion := Vector2.ZERO
	if not at_home_mode and not emergency_active and not police_escort and not jailed and not bus_picker.visible:
		motion = stick_vector+Input.get_vector("ui_left","ui_right","ui_up","ui_down")
	motion = motion.limit_length()
	var direction_3d := walk_direction(motion)
	if water.in_current():
		water.step_current(delta,direction_3d)
		update_water_view(delta)
		return
	var sneaking := westwood.is_sneaking()
	var sprint_threshold := SPRINT_RELEASE if alien_running else SPRINT_START
	var sprinting := not water.wet() and not sneaking and motion.length()>.08 and stick_vector.length()>=sprint_threshold
	if sprinting!=alien_running:
		alien_running = sprinting
		show_sprint_feedback()
	var boost := .60 if alien_running and shop_life.has_energy() else 0.0
	var speed := water.walk_speed(1.9 if sneaking else (5.5+boost if alien_running else walking_pace(2.8,not water.wet())))
	if shop_life.trail_boots and water.phase in [WaterHazards.Phase.BOG,WaterHazards.Phase.LAKE_SHALLOWS]:
		speed += .28
	var previous_player_position := alien.position
	if motion.length()>.08:
		alien.position = solid_walk(alien.position,direction_3d*speed*delta,true)
		alien.position.x = clampf(alien.position.x,-MAP_HALF_WIDTH,MAP_HALF_WIDTH)
		alien.position.z = clampf(alien.position.z,-MAP_HALF_DEPTH,MAP_HALF_DEPTH)
		if NorthsideCliffs.crossed_ledge(previous_player_position,alien.position):
			start_cliff_fall()
			return
		alien.position.y = ground_height(alien.position)
		alien.rotation.y = lerp_angle(alien.rotation.y,atan2(direction_3d.x,direction_3d.z),minf(delta*14,1))
		var cadence := 5.2 if water.wet() else (7.5 if sneaking else (15.0 if alien_running else 9.0))
		alien_stride += delta*cadence*motion.length()
		animate_walking_pose(alien,sin(alien_stride)*.65)
	else:
		animate_walking_pose(alien,0.0)
	recovery_time = maxf(0,recovery_time-delta)
	if not at_home_mode and not emergency_active and not police_escort:
		var already_wet := water.wet()
		var in_water := water.update_footing(delta,motion.length()>.08)
		water.update_alligators(delta)
		if in_water:
			social.hide_actions()
			if not already_wet: enter_water()
			update_water_view(delta)
			return
	water.fade_splash(delta)
	update_emergency(delta)
	if traffic_impact.active(): return
	cemetery.tick(delta)
	if cemetery.player_locked(): return
	town_economy.update_tow(delta)
	update_danger(delta)
	if social.stun_left>0: return
	forest.updates(delta)
	bog_town.updates(delta)
	maple_park.updates()
	northside.updates(delta)
	southside.update(delta)
	westwood.step(delta)
	update_night_police(delta,alien.position-previous_player_position)
	if jailed:
		update_jail_room(0.0)
		return
	update_recycling(delta)
	enter_home_button.hide()
	var can_enter_tent := not at_home_mode and not emergency_active and not police_escort and not jailed and door_delay<=0 and near_tent_entrance()
	inside_button.text = "Enter "+lot.home_name().to_lower()
	inside_button.position = Vector2(get_viewport().get_visible_rect().size.x-230,get_viewport().get_visible_rect().size.y-205)
	inside_button.visible = can_enter_tent
	if can_enter_tent and motion.length()>.12 and direction_3d.z<-.15:
		open_interior()
		return
	if at_home_mode:
		pickup_button.hide()
		recycle_button.hide()
	elif not northside.frame_date_view():
		follow_player(delta)
	sunlight.light_energy = lerpf(.65,.18,clampf((day_time-100)/50,0,1))
	var district := OuterAreas.area_at(alien.position)
	alien_status.text = OuterAreas.AREA_NAMES[district] if district>=0 else "Explore town • Find work"
	if WestwoodMarket.AREA.has_point(Vector2(alien.position.x,alien.position.z)): alien_status.text = "Westwood Mall"
	if CommunityPlaza.AREA.has_point(Vector2(alien.position.x,alien.position.z)): alien_status.text = "Community Plaza"
	if alien.position.distance_to(alien_home)<5:
		alien_status.text = "Home • "+lot.home_name() if starter_home else "Crash site • Collect your tent at House Co"
	escape_pod.update_outside()
	house_co_owner.update_outside(delta)
	if house_co_owner.panel.visible:
		escape_pod.hide_actions()
		return
	if at_home_mode: alien_status.text = "Town management"
	if emergency_active:
		if forest.rescue_phase==ForestRanger.Rescue.NONE:
			alien_status.text = "Ambulance responding"
		elif forest.rescue_phase==ForestRanger.Rescue.CARRYING:
			alien_status.text = "Ranger bringing you back"
		else:
			alien_status.text = "Ranger responding"
	elif recovery_time>0:
		alien_status.text = "Pinewatch Ranger Station" if ranger_recovered else "Hospital • Recovered"
	refresh_day_hud()
	update_daylight()
	update_community()
	weekly_market.update(delta)
	plaza_merchant.update()
	update_fishing(delta)
	social.update(delta)
	shop_life.outdoor_update()
	check_business_door(delta,direction_3d)

func update_rain(delta: float):
	var outdoors := not escape_pod.inside and not inside_mode and active_business<0 and not jailed and not wall_map_open
	rain_mesh.visible = rain_today and outdoors
	animate_rain(delta)

func animate_rain(delta: float):
	if not rain_mesh.visible: return
	rain_time = fposmod(rain_time + delta*8.0,14.0)
	for j in range(rain_mesh.multimesh.instance_count):
		var pos := Vector3(camera_focus.x+float(j%36)*2-35,fposmod(float(j)*1.73-rain_time,14),camera_focus.z+floorf(j/36.0)*2.7-26)
		rain_mesh.multimesh.set_instance_transform(j,Transform3D(Basis.IDENTITY,pos))

func enter_water():

	close_fishing()
	end_police_contact(3.0)
	if bus_state in [BusState.COMING,BusState.WAITING]: cancel_bus_trip()
	bog_town.hide_actions()
	northside.end_date()
	northside.hide_action()
	southside.hide_action()
	westwood.reset_controls()
	for control in [pickup_button,recycle_button,enter_home_button,inside_button,yard_buy]:
		control.hide()
	if alien_running:
		alien_running = false
		show_sprint_feedback()

func update_water_view(delta: float):
	water.fade_splash(delta)
	follow_player(delta)
	if water.wet(): alien_status.text = water.location_label()
	recycle_notice_time = maxf(0.0,recycle_notice_time-delta)
	refresh_recycling_hud()
	refresh_day_hud()
	update_daylight()

func update_sidewalk_walkers(delta: float):
	for i in range(walkers.size()):
		var person := walkers[i]
		var evening := 87.0+float(i%8)*.65
		var direction: float = person.get_meta("walk_dir",1.0)
		if day_time>=evening:
			if not person.visible: continue
			if person.get_meta("crossing",false) and walk_crossing(person,delta,i): continue
			if not person.has_meta("night_exit"):
				person.set_meta("night_exit",-91.0 if person.position.x<0 else 91.0)
				if person.has_meta("cross_target"): person.remove_meta("cross_target")
			var exit: float = person.get_meta("night_exit")
			var sidewalk_z := 1.65 if person.position.z<4.0 else 8.0
			if walk_crate_customer(person,Vector3(exit,0,sidewalk_z),delta,3.65):
				person.hide()
			continue
		if not person.visible:
			if day_time<1.0+i*.39: continue
			var exit: float = person.get_meta("night_exit",91.0)
			direction = -signf(exit)
			person.set_meta("walk_dir",direction)
			person.set_meta("crossed",false)
			if person.has_meta("night_exit"): person.remove_meta("night_exit")
			person.show()
		if social.pose_held(person): continue
		if walk_crossing(person,delta,i): continue
		var sidewalk := (1.52 if direction>0 else 2.17) if person.position.z<4 else (7.68 if direction>0 else 8.32)
		person.position.z = move_toward(person.position.z,sidewalk,delta*2.0)
		var distance := delta*float(person.get_meta("speed"))
		for neighbor in walkers:
			if neighbor==person or not neighbor.visible or absf(neighbor.position.z-person.position.z)>.52: continue
			if float(neighbor.get_meta("walk_dir"))!=direction and not neighbor.get_meta("crossing",false): continue
			var gap := (neighbor.position.x-person.position.x)*direction
			if gap>0 and gap<distance+.82: distance = maxf(0.0,gap-.82)
		person.position.x += distance*direction
		if absf(person.position.x)>92.0 and person.position.x*direction>0.0:
			person.position.x = -direction*91.0
			person.set_meta("crossed",false)
		person.rotation.y = direction*PI/2
		person.get_node("LeftLeg").rotation.x = sin(clock*9+i)*.5
		person.get_node("RightLeg").rotation.x = -sin(clock*9+i)*.5
		sync_cozy_arms(person)

func reset_civilian_routes():
	office_door_user = null
	for i in range(local_residents.size()):
		put_resident_home(local_residents[i],local_routes[i][0])
	for worker in office_workers:
		worker.hide()
		worker.set_meta("office_tour",-1)
	for person in walkers:
		if person.has_meta("cross_target"): person.remove_meta("cross_target")
		person.set_meta("crossing",false)
		person.set_meta("crossed",false)
		if day_time>=CIVILIAN_EVENING:
			var exit := -91.0 if person.position.x<0 else 91.0
			person.position = Vector3(exit,0,1.7)
			person.set_meta("night_exit",exit)
			person.hide()
		else:
			var spawn: Vector3 = person.get_meta("day_spawn")
			person.position = spawn
			if person.has_meta("night_exit"): person.remove_meta("night_exit")
			person.show()
	for traveler in travelers: traveler.queue_free()
	travelers.clear()
	traveler_next = 12.0
	for visitor in laundry_visitors:
		visitor.set_meta("stage",-1)
		visitor.hide()
	laundry_visit_clock = 4.0

func follow_player(delta: float):
	camera_focus = camera_focus.lerp(alien.position,minf(delta*7,1))
	view_camera.position = camera_focus+Vector3(36,90,132)
	view_camera.look_at(camera_focus)

func teleport_player(target: Vector3):
	alien.position = target
	camera_focus = target
	stop_player_input()

func stop_player_input():
	stick_vector = Vector2.ZERO
	stick_id = -1
	stick_knob.position = STICK_NEUTRAL*STICK_SIZES[stick_size_index]
	if alien_running:
		alien_running = false
		show_sprint_feedback()

enum BusState { IDLE, COMING, WAITING, BOARDING, RIDING, LEAVING }

const BusMenu := preload("res://BusMenu.gd")
const BUS_DETOUR_CHANCE := .10

enum BusBranch { WESTWOOD, FORGOTTEN_TOWN, SOUTHSIDE, PINEWATCH, MAPLE_LAKE, MARKET, CLIFFS, TACKLE, OLD_TOWN, QUARRY }
const BUS_STOPS := [
	{"name":"Neighborhood","shelter":Vector3(19,0,.27),"bay":Vector3(19,0,1.76),"road_z":4.7},
	{"name":"Hospital","shelter":Vector3(-29,0,-55),"bay":Vector3(-29,0,-53.42),"road_z":-50.0},
	{"name":"Flea Market","shelter":Vector3(-81,0,9.28),"bay":Vector3(-81,0,7.64),"road_z":4.7},
	{"name":"Community Center","shelter":Vector3(3,0,57.97),"bay":Vector3(3,0,56.42),"road_z":53.0},
	{"name":"Westwood Estates","shelter":Vector3(-206,0,-138.11),"bay":Vector3(-206,0,-139.60),"road_z":-143.0,"branch":BusBranch.WESTWOOD},
	{"name":"Eastbank Junction","shelter":Vector3(124,0,.27),"bay":Vector3(124,0,1.76),"road_z":4.7},
	{"name":"Maple Lake","shelter":Vector3(61,0,79.48),"bay":Vector3(61,0,77.9),"road_z":75.0,"branch":BusBranch.MAPLE_LAKE},
	{"name":"Pinewatch Forest","shelter":Vector3(158,0,72.64),"bay":Vector3(158,0,71.14),"road_z":68.0,"branch":BusBranch.PINEWATCH},
	{"name":"Northside Cliffs","shelter":NorthsideCliffs.BUS_PLATFORM,"bay":Vector3(-30,0,-91.14),"road_z":-88.0,"branch":BusBranch.CLIFFS,"color":Color("#846752")},
	{"name":"Forgotten Town","shelter":Vector3(158,0,-89.96),"bay":Vector3(158,0,-88.42),"road_z":-85.0,"branch":BusBranch.FORGOTTEN_TOWN},
	{"name":"Southside","shelter":Vector3(-164,0,101.04),"bay":Vector3(-164,0,102.58),"road_z":106.0,"branch":BusBranch.SOUTHSIDE},
	{"name":"Westwood Mall","shelter":Vector3(-108,0,-94.30),"bay":Vector3(-108,0,-96.0),"road_z":-99.0,"branch":BusBranch.MARKET,"color":Color("#886749")},
	{"name":"Bait & Tackle","shelter":Vector3(-73.6,0,-38.05),"bay":Vector3(-73.6,0,-36.48),"road_z":-33.4,"branch":BusBranch.TACKLE},
	{"name":"Historic Old Town","shelter":Vector3(-174,0,-74.34),"bay":Vector3(-174,0,-75.84),"road_z":-79.0,"branch":BusBranch.OLD_TOWN,"color":Color("#976951")},
	{"name":"Cemetery","shelter":Vector3(-213,0,9.30),"bay":Vector3(-213,0,7.65),"road_z":4.7,"color":Color("#647568")},
	{"name":"Quarry Gate","shelter":Vector3(-77,0,89.78),"bay":Vector3(-77,0,88.13),"road_z":85.0,"branch":BusBranch.QUARRY,"color":Color("#8f754f")},
]
# Neighborhood and Westwood Mall are available during the starter-tent introduction.
const STARTER_BUS_STOPS := (1<<0)|(1<<11)
var discovered_bus_stops := STARTER_BUS_STOPS
var bus_state := BusState.IDLE
var bus_vehicle: Node3D
var bus_picker: BusMenu
var bus_circuit := PackedInt32Array()
var bus_circuit_entries := PackedInt32Array()
var bus_detour := false
const TransitArt := preload("res://TransitArt.gd")
var bus_door: Node3D
var bus_platform_stop := -1
var bus_board_time := 0.0
var bus_departure := -1
var bus_destination := -1
var bus_wait := 0.0
var bus_graph := AStar3D.new()
var bus_docks: Array[int] = []
var bus_pickup_nodes: Array[int] = []
var bus_exit_nodes: Array[int] = []
var bus_stop_markers: Array[Label3D] = []

func setup_bus_controls(root: Control):
	bus_picker = BusMenu.new()
	root.add_child(bus_picker)
	bus_picker.build(BUS_STOPS)
	bus_picker.destination_selected.connect(request_bus)

func nearest_bus_stop() -> int:
	for i in range(BUS_STOPS.size()):
		var stop: Dictionary = BUS_STOPS[i]
		var platform: Vector3 = stop.shelter
		var side := signf(platform.z-float(stop.road_z))
		var distance_to_curb := (platform.z-alien.position.z)*side
		if absf(alien.position.x-platform.x)<2.15 and distance_to_curb>-.40 and distance_to_curb<1.08:
			return i
	return -1

func discover_bus_stop(index: int):
	if index not in range(BUS_STOPS.size()) or discovered_bus_stops&(1<<index): return
	discovered_bus_stops |= 1<<index
	recycle_notice = "Bus map updated • "+str(BUS_STOPS[index].name)
	recycle_notice_time = 5.0
	refresh_recycling_hud()

func can_board_waiting_bus() -> bool:
	return bus_state==BusState.WAITING and bus_door.position.z<-.87 and not (
		at_home_mode or inside_mode or escape_pod.inside or active_business>=0 or emergency_active
		or police_escort or jailed or water.wet() or water.in_recovery() or settings_panel.visible)

func touches_waiting_bus() -> bool:
	var local := bus_vehicle.to_local(alien.position)
	return absf(local.y)<.95 and TransitArt.BOARDING_FOOTPRINT.has_point(Vector2(local.x,local.z))

func tap_waiting_bus(point: Vector2) -> bool:
	if not can_board_waiting_bus(): return false
	var local := bus_vehicle.to_local(alien.position)
	if not TransitArt.BOARDING_FOOTPRINT.grow(1.15).has_point(Vector2(local.x,local.z)): return false
	var inverse := bus_vehicle.global_transform.affine_inverse()
	var from := inverse*view_camera.project_ray_origin(point)
	var direction := inverse.basis*view_camera.project_ray_normal(point)
	if TransitArt.BUS_HITBOX.intersects_ray(from,direction)==null: return false
	start_bus_boarding()
	return true

func start_bus_boarding():
	escape_pod.hide_actions()
	bus_state = BusState.BOARDING
	bus_board_time = .27
	stop_player_input()
	var toward_bus := bus_vehicle.position-alien.position
	alien.rotation.y = atan2(toward_bus.x,toward_bus.z)
	alien.get_node("LeftLeg").rotation.x = 0.0
	alien.get_node("RightLeg").rotation.x = 0.0
	sync_cozy_arms(alien)
	end_police_contact(5.0)
	clear_bus_stop_marker(bus_departure)
	for control in [stick_base,pickup_button,recycle_button,yard_buy]:
		control.hide()
	close_fishing()

func finish_bus_boarding():
	bus_state = BusState.RIDING
	bus_door.position.z = 0.0
	teleport_player(bus_vehicle.position)
	alien.hide()
	var from := bus_docks[bus_departure]
	var destination := bus_docks[bus_destination]
	if bus_detour:
		set_bus_points(bus_scenic_route(from,destination))
	else:
		set_bus_route(from,destination)

func bus_scenic_route(from: int, destination: int) -> PackedVector3Array:
	var best := INF
	var loop_start := -1
	var points := PackedVector3Array()
	var remainder := PackedVector3Array()
	for entry in bus_circuit_entries:
		var approach := bus_graph.get_point_path(from,entry)
		var departure := bus_graph.get_point_path(entry,destination)
		var distance := bus_path_length(approach)+bus_path_length(departure)
		if distance<best:
			best = distance
			loop_start = entry
			points = approach
			remainder = departure
	var index := bus_circuit.find(loop_start)
	for i in range(1,bus_circuit.size()+1):
		points.append(bus_graph.get_point_position(bus_circuit[(index+i)%bus_circuit.size()]))
	points.append_array(remainder)
	return points

func bus_path_length(points: PackedVector3Array) -> float:
	var length := 0.0
	for i in range(1,points.size()):
		length += points[i-1].distance_to(points[i])
	return length

func request_bus(destination: int):
	var here := nearest_bus_stop()
	bus_picker.hide()
	if bus_state not in [BusState.IDLE,BusState.LEAVING] or here<0 or destination<0 or destination>=BUS_STOPS.size() or here==destination or emergency_active or police_escort or jailed or water.wet(): return
	if (discovered_bus_stops&(1<<destination))==0: return
	if bus_state==BusState.LEAVING: cancel_bus_trip()
	bus_departure = here
	bus_destination = destination
	bus_detour = bus_driver_detours(randf())
	bus_state = BusState.COMING
	bus_stop_markers[here].text = BUS_STOPS[here].name+"\nArriving"
	bus_stop_markers[here].modulate = Color("#ffe2a9")
	bus_vehicle = Node3D.new()
	add_child(bus_vehicle)
	var start := bus_pickup_nodes[here]
	bus_vehicle.position = bus_graph.get_point_position(start)
	bus_vehicle.rotation.y = signf(BUS_STOPS[here].bay.z-BUS_STOPS[here].road_z)*PI/2.0
	bus_door = TransitArt.bus(self,bus_vehicle)
	set_bus_route(start,bus_docks[here])

func bus_driver_detours(roll: float) -> bool:
	return roll<BUS_DETOUR_CHANCE

func set_bus_route(from: int, to: int):
	set_bus_points(bus_graph.get_point_path(from,to))

func set_bus_points(points: PackedVector3Array):
	bus_vehicle.set_meta("road_points",points)
	bus_vehicle.set_meta("road_index",0)

func update_bus(delta: float) -> bool:
	if at_home_mode or emergency_active or police_escort or jailed or water.wet():
		if bus_state!=BusState.IDLE: cancel_bus_trip()
		bus_platform_stop = -1
		return false
	var here := nearest_bus_stop()
	var entered_platform := here>=0 and here!=bus_platform_stop
	bus_platform_stop = here
	if entered_platform: discover_bus_stop(here)
	if entered_platform and bus_state in [BusState.IDLE,BusState.LEAVING] and not settings_panel.visible:
		stop_player_input()
		bus_picker.open(here,BUS_STOPS[here].name,discovered_bus_stops)
	match bus_state:
		BusState.COMING:
			if advance_vehicle_route(bus_vehicle,delta,9.0):
				var stop: Dictionary = BUS_STOPS[bus_departure]
				bus_vehicle.rotation.y = signf(stop.bay.z-stop.road_z)*PI/2.0
				bus_state = BusState.WAITING
				bus_wait = 55.0
				bus_stop_markers[bus_departure].text = stop.name+"\nDoors open"
				bus_stop_markers[bus_departure].modulate = Color("#bdf2d5")
		BusState.WAITING:
			bus_door.position.z = move_toward(bus_door.position.z,-1.12,4.5*delta)
			if can_board_waiting_bus() and touches_waiting_bus():
				start_bus_boarding()
				return true
			bus_wait -= delta
			if bus_wait<=0: leave_bus_stop(bus_departure)
		BusState.BOARDING:
			bus_board_time -= delta
			if bus_board_time<=0.0: finish_bus_boarding()
			return true
		BusState.RIDING:
			var stop: Dictionary = BUS_STOPS[bus_destination]
			alien_status.text = "Scenic detour → "+stop.name if bus_detour else "Town bus → "+stop.name
			if advance_vehicle_route(bus_vehicle,delta,18.5 if bus_detour else 15.5):
				bus_platform_stop = bus_destination
				leave_bus_stop(bus_destination)
				teleport_player(NorthsideCliffs.on_ground(stop.shelter))
				alien.show()
				stick_base.show()
				collision_cooldown = maxf(collision_cooldown,2.5)
			else:
				alien.position = bus_vehicle.position
			return true
		BusState.LEAVING:
			if advance_vehicle_route(bus_vehicle,delta,9.0):
				# The run is already closed to riders once it leaves the shelter.
				bus_vehicle.queue_free()
				bus_vehicle = null
				bus_state = BusState.IDLE
	return false

func leave_bus_stop(stop_index: int):
	bus_door.position.z = 0.0
	clear_bus_stop_marker(stop_index)
	set_bus_route(bus_docks[stop_index],bus_exit_nodes[stop_index])
	bus_departure = -1
	bus_destination = -1
	bus_state = BusState.LEAVING

func clear_bus_stop_marker(stop_index: int):
	if stop_index<0: return
	bus_stop_markers[stop_index].text = BUS_STOPS[stop_index].name
	bus_stop_markers[stop_index].modulate = TransitArt.CREAM

func cancel_bus_trip():
	bus_platform_stop = -1
	clear_bus_stop_marker(bus_departure)
	if is_instance_valid(bus_vehicle): bus_vehicle.queue_free()
	bus_vehicle = null
	bus_state = BusState.IDLE
	bus_departure = -1
	bus_destination = -1
	bus_picker.hide()

var litter: Array[Node3D] = []
var collected_litter := [0,0,0,0,0,0]
var litter_names := ["Bottle","Can","Cardboard","Scrap metal","Vintage watch","Rare figurine"]
var litter_prices := [.10,.15,.05,.35,.50,.75]
var recycling_cash := 0.0
var recycle_button: Button
var pickup_button: Button
var nearest_litter: Node3D
var recycle_notice := ""
var recycle_notice_time := 0.0
var recycler_location := Vector3(-5,0,-59.5)

func setup_recycling(root: Control):
	pickup_button = Button.new()
	root.add_child(pickup_button)
	pickup_button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	pickup_button.position += Vector2(-230,-295)
	pickup_button.size = Vector2(206,70)
	pickup_button.hide()
	pickup_button.pressed.connect(collect_litter)
	recycle_button = Button.new()
	root.add_child(recycle_button)
	recycle_button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	recycle_button.position += Vector2(-230,-205)
	recycle_button.size = Vector2(206,70)
	recycle_button.hide()
	recycle_button.pressed.connect(sell_litter)

func spawn_litter():
	for i in range(randi_range(3,5)):
		if litter.size()>=8: break
		var p := Vector3.ZERO
		match randi_range(0,3):
			0: p = Vector3(randf_range(-80,80),0,randf_range(1.4,2.1))
			1: p = Vector3(randf_range(-80,80),0,randf_range(7.5,8.2))
			2: p = Vector3(randf_range(-35,40),0,-46.3)
			3: p = Vector3(randf_range(-35,40),0,57.4)
		p = clear_item_position(p)
		if not p.is_finite(): continue
		var kind := randi_range(0,3)
		var item_node := Node3D.new()
		add_child(item_node)
		item_node.position = p
		item_node.rotation.y = randf_range(0,TAU)
		item_node.set_meta("kind",kind)
		var shape := BoxMesh.new()
		shape.size = Vector3(.42,.16,.32)
		if kind<2:
			var cylinder := CylinderMesh.new()
			cylinder.top_radius = .12
			cylinder.bottom_radius = .12
			cylinder.height = .42 if kind==0 else .28
			var model := mesh_at(cylinder,Vector3(0,.17,0),Color("#7dbbd3") if kind==0 else Color("#d95749"),item_node)
			model.rotation.z = PI/2
		else:
			mesh_at(shape,Vector3(0,.12,0),Color("#ba9362") if kind==2 else Color("#9aa4ac"),item_node)
		var marker := Label3D.new()
		marker.text = "•"
		marker.font_size = 48
		marker.pixel_size = .008
		marker.position.y = .65
		marker.modulate = Color("#ffe18a")
		marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		item_node.add_child(marker)
		litter.append(item_node)
	if (day==1 or day%2==0) and not litter.any(func(n): return int(n.get_meta("kind"))==4):
		spawn_rare_find(4)
	if (day==1 or day%4==0) and not litter.any(func(n): return int(n.get_meta("kind"))==5):
		spawn_rare_find(5)

func litter_count() -> int:
	var count := wet_boots+wet_tires
	for n in collected_litter: count += int(n)
	return count

func litter_value() -> float:
	var total := wet_boots*.25+wet_tires*.65
	for i in range(6): total += int(collected_litter[i])*float(litter_prices[i])
	return total

func collect_litter():
	if emergency_active or at_home_mode or not is_instance_valid(nearest_litter): return
	if alien.position.distance_to(nearest_litter.position)>2.0 or litter_count()>=30: return
	var kind := int(nearest_litter.get_meta("kind"))
	if kind>=4:
		add_crate_stock(kind-3, 1, 0.0)
	else:
		collected_litter[kind] += 1
	litter.erase(nearest_litter)
	nearest_litter.queue_free()
	nearest_litter = null
	recycle_notice = "+1 "+(crate_names[kind-3] if kind>=4 else litter_names[kind])
	recycle_notice_time = 2.0

func sell_litter():
	if alien.position.distance_to(recycler_location)>4.0: return
	cash_out_recycling()

func cash_out_recycling():
	if litter_count()==0: return
	var amount := litter_value()
	recycling_cash += amount
	collected_litter = [0,0,0,0,0,0]
	wet_boots = 0
	wet_tires = 0
	recycle_notice = "Recycled • +$%.2f" % amount
	recycle_notice_time = 4.0

func update_recycling(delta: float):
	recycle_notice_time = maxf(0,recycle_notice_time-delta)
	nearest_litter = null
	if jailed or police_escort or emergency_active:
		pickup_button.hide()
		recycle_button.hide()
		refresh_recycling_hud()
		return
	var best := 2.0
	for n in litter:
		var distance := alien.position.distance_to(n.position)
		if distance<best:
			best = distance
			nearest_litter = n
	pickup_button.visible = is_instance_valid(nearest_litter) and litter_count()<30
	if pickup_button.visible:
		pickup_button.text = "Pick up "+litter_names[int(nearest_litter.get_meta("kind"))]
	recycle_button.visible = alien.position.distance_to(recycler_location)<4.0
	recycle_button.disabled = litter_count()==0
	recycle_button.text = "Recycle • $%.2f" % litter_value()
	refresh_recycling_hud()

func refresh_recycling_hud():
	pda.observe_balance(cash_cents()+bank_cents)
	town_hud.show_resources(recycling_cash,litter_count(),recycle_notice if recycle_notice_time>0 else "")

var at_home_mode := false
var enter_home_button: Button
const ShopComputer := preload("res://ShopComputer.gd")
const HouseCatalog := preload("res://HouseCatalog.gd")
var bank_cents := 0

func walking_pace(base: float, dry: bool = true) -> float:
	return base*(1.0+shop_life.speed_shoe_tier*.10) if dry else base

func claim_starter_home() -> bool:
	if starter_home or not home_computer_open: return false
	if active_business!=ShopLife.Venue.HOUSE_CO: return false
	starter_home = true
	escape_pod.sync_surface()
	if house_co_owner.introduction==HouseCoOwner.Introduction.WAITING:
		house_co_owner.introduction = HouseCoOwner.Introduction.INVITED
	house_co_owner.return_to_shop()
	lot.rebuild()
	pda.start_first_sale()
	social.notice("Ellis gave you a DVD for your first sale at Community Plaza.")
	return true
var house_owned := {}
var house_installed := {}

func cash_cents() -> int:
	return roundi(recycling_cash*100.0)

func transfer_bank(cents: int, deposit: bool) -> bool:
	if not home_computer_open or cents<=0: return false
	var cash := cash_cents()
	if deposit and cents>cash or not deposit and cents>bank_cents: return false
	var signed_amount := cents if deposit else -cents
	bank_cents += signed_amount
	recycling_cash = (cash-signed_amount)/100.0
	refresh_recycling_hud()
	return true

func buy_house_product(id: int) -> bool:
	if not starter_home or not home_computer_open or id<0 or id>=HouseCatalog.PRODUCTS.size(): return false
	var slot := HouseCatalog.slot(id)
	if house_installed.get(slot,-1)==id: return false
	if not house_owned.has(id):
		var price: int = HouseCatalog.PRODUCTS[id][1]
		if cash_cents()<price: return false
		recycling_cash = (cash_cents()-price)/100.0
		house_owned[id] = true
	house_installed[slot] = id
	lot.rebuild()
	return true

func valid_house_account(progress: Dictionary) -> bool:
	var balance: Variant = progress.get("bank_cents",0)
	var owned: Variant = progress.get("house_owned",[])
	var installed: Variant = progress.get("house_installed",{})
	if not balance is int or balance<0 or not owned is Array or not installed is Dictionary: return false
	if owned.size()>HouseCatalog.PRODUCTS.size() or installed.size()>HouseCatalog.GROUPS.size()+1: return false
	for id in owned:
		if not id is int or id<0 or id>=HouseCatalog.PRODUCTS.size(): return false
	for group in installed:
		var id: Variant = installed[group]
		if not group is int or not id is int or not owned.has(id): return false
		if HouseCatalog.slot(id)!=group and not (id==HouseCatalog.CHAIR and group==2 and not installed.has(HouseCatalog.CHAIR_SLOT)):
			return false
	return true

func restore_house_account(progress: Dictionary):
	bank_cents = progress.get("bank_cents",0)
	house_owned.clear()
	for id in progress.get("house_owned",[]): house_owned[id] = true
	house_installed = progress.get("house_installed",{}).duplicate()
	if not house_installed.has(HouseCatalog.CHAIR_SLOT):
		if house_installed.get(2)==HouseCatalog.CHAIR:
			house_installed.erase(2)
			if house_owned.has(14): house_installed[2] = 14
			elif house_owned.has(10): house_installed[2] = 10
		if house_owned.has(HouseCatalog.CHAIR):
			house_installed[HouseCatalog.CHAIR_SLOT] = HouseCatalog.CHAIR
	# Retired stand purchases and undelivered orders become cash on migration.
	if progress.get("dvd_owned",false)==true: recycling_cash += 10.0
	for field in ["crate_orders","crate_delivery_stock"]:
		var order: Variant = progress.get(field,[])
		if order is Array and not order.is_empty() and order[0] is int:
			recycling_cash += clampi(order[0],0,20)

const COMPUTER_SEAT := Vector3(-1.8, 0, -.85)
var home_controls: ShopComputer
var shop_monitor: MeshInstance3D

func setup_home_mode(root: Control):
	enter_home_button = Button.new()
	root.add_child(enter_home_button)
	enter_home_button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	enter_home_button.position += Vector2(-230,-205)
	enter_home_button.size = Vector2(206,68)
	enter_home_button.text = "Management"
	enter_home_button.pressed.connect(enter_home_mode)
	enter_home_button.hide()
	home_controls = ShopComputer.new()
	root.add_child(home_controls)
	home_controls.build(self)
	home_controls.closed.connect(close_shop_computer)

func enter_home_mode():
	if emergency_active or police_escort or jailed or alien.position.distance_to(alien_home)>4.0: return
	open_interior()

func can_reach_shop_computer() -> bool:
	return inside_mode and not sleeping_transition and not wall_map_open and alien.position.distance_to(interior_origin + Vector3(-1.8, 0, -1.15)) < 1.05

func tap_shop_monitor(point: Vector2) -> bool:
	if home_computer_open or not can_reach_shop_computer(): return false
	var screen_center := shop_monitor.global_position
	var bounds := Rect2(view_camera.unproject_position(screen_center), Vector2.ZERO)
	for x in [-.52, .52]:
		for y in [-.30, .30]:
			bounds = bounds.expand(view_camera.unproject_position(screen_center + Vector3(x, y, 0)))
	if not bounds.grow(10).has_point(point): return false
	open_shop_computer()
	return true

func open_shop_computer():
	if not can_reach_shop_computer(): return
	home_computer_open = true
	teleport_player(interior_origin + COMPUTER_SEAT)
	alien.rotation.y = PI
	alien.get_node("LeftLeg").rotation.x = -PI/2
	alien.get_node("RightLeg").rotation.x = -PI/2
	sync_cozy_arms(alien)
	stick_base.hide()
	inside_button.hide()
	apply_home_actions(["", "", ""])
	home_controls.open()

func open_business_catalog(site: int):
	var venue := ShopLife.Venue.BANK if site==0 else ShopLife.Venue.HOUSE_CO
	if active_business!=venue or shop_life.blocks_shop(): return
	home_computer_open = true
	stop_player_input()
	social.hide_actions()
	stick_base.hide()
	shop_life.counter_button.hide()
	home_controls.open(site)

func close_shop_computer():
	home_computer_open = false
	home_controls.hide()
	if not sleeping_transition and not emergency_active and not police_escort and not jailed: stick_base.show()

func leave_home_mode():
	var was_inside := inside_mode
	if inside_mode: close_interior()
	for b in object_buttons: b.hide()
	at_home_mode = false
	home_controls.hide()
	alien.show()
	stick_base.show()
	teleport_player(Vector3(lot.footprint().get_center().x,0,lot.footprint().end.y+1.25) if was_inside else alien_home)
	door_delay = 2.0
	reset_camera()

func rest_at_home():
	if not starter_home or not at_home_mode or sleeping_transition or emergency_active or jailed: return
	if not inside_mode: open_interior()
	if not inside_mode: return
	if home_computer_open: close_shop_computer()
	begin_sleep(SleepRoom.HOME,home_bed_pillow(),home_bed_approach())

func rest_at_motel():
	if active_business!=ShopLife.Venue.MOTEL or sleeping_transition: return
	var origin := business_rooms[ShopLife.Venue.MOTEL].position
	begin_sleep(SleepRoom.MOTEL,origin+MOTEL_PILLOW+Vector3.UP*.0575,origin+Vector3(2.08,0,1.92))

func rest_in_jail():
	if not jailed or sleeping_transition: return
	var pillow := JailRoom.ORIGIN+JailRoom.BUNK_PILLOW+Vector3.UP*.06
	begin_sleep(SleepRoom.JAIL,pillow,JailRoom.ORIGIN+JailRoom.BUNK)

const AMBULANCE_BAY := Vector3(-44,.20,-56.5)
var emergency_active := false
var emergency_vehicle: Node3D
var parked_ambulance: Node3D
var ambulance_beacon: OmniLight3D
var emergency_elapsed := 0.0
var collision_cooldown := 0.0

func begin_emergency(force_ambulance: bool = false):
	if emergency_active or police_escort or jailed or at_home_mode or collision_cooldown>0: return
	social.hide_actions()
	emergency_active = true
	emergency_elapsed = 0
	ambulance_loaded = false
	stop_player_input()
	alien.rotation.z = PI/2
	alien.position.y = ground_height(alien.position)+.25
	ranger_recovered = false
	if not force_ambulance and OuterAreas.is_forest(alien.position):
		forest.start_rescue()
		return
	emergency_vehicle = parked_ambulance
	ambulance_beacon.show()

func setup_ambulance():
	parked_ambulance = Node3D.new()
	parked_ambulance.name = "HospitalAmbulance"
	add_child(parked_ambulance)
	if not imported_prop("ambulance",Vector3.ZERO,3.3,parked_ambulance):
		room_piece(parked_ambulance,Vector3(0,.9,0),Vector3(1.6,1.7,3.3),Color.WHITE)
	ambulance_beacon = OmniLight3D.new()
	ambulance_beacon.light_color = Color("#ff3333")
	ambulance_beacon.omni_range = 5
	ambulance_beacon.position.y = 2
	parked_ambulance.add_child(ambulance_beacon)
	park_ambulance()

func park_ambulance():
	emergency_vehicle = null
	parked_ambulance.position = AMBULANCE_BAY
	parked_ambulance.rotation.y = 0
	if parked_ambulance.has_meta("road_destination"): parked_ambulance.remove_meta("road_destination")
	ambulance_beacon.hide()

func update_emergency(delta: float):
	collision_cooldown = maxf(0,collision_cooldown-delta)
	if emergency_active:
		emergency_elapsed += delta
		if forest.rescue_phase!=ForestRanger.Rescue.NONE:
			forest.step_rescue(delta)
			return
		var target := AMBULANCE_BAY if ambulance_loaded else Vector3(alien.position.x,0,alien.position.z)
		var arrived := drive_road_route(emergency_vehicle,target,delta,18.0 if ambulance_loaded else 28.0)
		if ambulance_loaded:
			alien.position = emergency_vehicle.position
			if arrived:
				park_ambulance()
				emergency_active = false
				ambulance_loaded = false
				alien.rotation.z = 0
				alien.show()
				stick_base.show()
				teleport_player(hospital_spawn)
				recovery_time = 20
				collision_cooldown = 20
		elif arrived:
			ambulance_loaded = true
			alien.hide()
			recycle_notice = "Ambulance • On the way to hospital"
			recycle_notice_time = 15
		return
	if at_home_mode or police_escort or jailed or collision_cooldown>0: return
	for car in traffic+patrols.moving_cars():
		if alien.position.distance_to(car.position)<1.3:
			traffic_impact.begin(car.position,randf()<.5)
			break

func setup_yard_sale(root: Control):
	yard_buy = Button.new()
	root.add_child(yard_buy)
	yard_buy.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	yard_buy.position += Vector2(-230,-385)
	yard_buy.size = Vector2(206,70)
	yard_buy.pressed.connect(buy_yard_item)
	yard_buy.hide()

var crate_names := ["Mystery DVD", "Watch", "Rare collectible"]
var crate_goods := [0, 0, 0]
var crate_stock_cost_cents := [0, 0, 0]
var crate_costs := [1.0, 2.0, 3.5]

func add_crate_stock(item_index: int, units: int, unit_cost: float):
	crate_goods[item_index] += units
	crate_stock_cost_cents[item_index] += units * roundi(unit_cost * 100)

func record_crate_sale(item_index: int, units: int, unit_price_cents: int):
	var stock: int = crate_goods[item_index]
	var total_cost: int = crate_stock_cost_cents[item_index]
	var sold_cost := roundi(float(total_cost) * units / stock)
	crate_goods[item_index] -= units
	crate_stock_cost_cents[item_index] -= sold_cost
	recycling_cash += float(units * unit_price_cents) / 100.0

func walk_crate_customer(person: Node3D, target: Vector3, delta: float, pace: float = 2.8) -> bool:
	var motion := target - person.position
	if motion.length() <= .12:
		person.get_node("LeftLeg").rotation.x = 0
		person.get_node("RightLeg").rotation.x = 0
		sync_cozy_arms(person)
		return true
	person.position = person.position.move_toward(target, delta * pace)
	person.rotation.y = atan2(motion.x, motion.z)
	var stride := sin(clock * 4.0 * pace) * .55
	person.get_node("LeftLeg").rotation.x = stride
	person.get_node("RightLeg").rotation.x = -stride
	sync_cozy_arms(person)
	return false

var mafia_chasing := false
var mafia_loiter := 0.0
var bear_guard: Node3D
var bear_den := Vector3(77,0,39)
var danger_cooldown := 0.0

func setup_bear_guard():
	bear_guard = Node3D.new()
	add_child(bear_guard)
	bear_guard.position = bear_den
	if not safe_static_model("wild-extra-bear",1.8,bear_guard):
		ball(Vector3(0,.65,0),Vector3(1.05,1.05,1.65),Color("#73523a"),bear_guard)
		ball(Vector3(0,.9,.75),Vector3(.7,.7,.7),Color("#73523a"),bear_guard)
		for x in [-.25,.25]:
			ball(Vector3(x,1.2,.7),Vector3(.24,.24,.22),Color("#73523a"),bear_guard)
		for x in [-.36,.36]:
			for z in [-.48,.48]:
				ball(Vector3(x,.25,z),Vector3(.34,.5,.35),Color("#60432e"),bear_guard)

func spawn_rare_find(kind: int):
	var location := clear_item_position(Vector3(8,0,20) if kind==4 else bear_den+Vector3(-5,0,1))
	if not location.is_finite(): return
	var n := Node3D.new()
	add_child(n)
	n.position = location
	n.set_meta("kind",kind)
	var shape := BoxMesh.new()
	shape.size = Vector3(.35,.22,.35)
	mesh_at(shape,Vector3(0,.14,0),Color("#d8b64b") if kind==4 else Color("#9d72bf"),n)
	var marker := Label3D.new()
	marker.text = "★"
	marker.font_size = 48
	marker.pixel_size = .008
	marker.position.y = .65
	marker.modulate = Color("#ffd56b")
	marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	n.add_child(marker)
	litter.append(n)

func update_danger(delta: float):
	danger_cooldown = maxf(0,danger_cooldown-delta)
	var distance := alien.position.distance_to(Vector3(7,0,19.5))
	if at_home_mode or emergency_active or shop_owned[1] or distance>15 or social.carries_larrys_errand() or technology.quiet_laundry() or town_economy.larry_work_safe():
		mafia_chasing = false
		mafia_loiter = 0
	elif distance<7:
		mafia_loiter += delta
		if mafia_loiter>5 and not mafia_chasing:
			mafia_chasing = true
			recycle_notice = "Mafia: Get out of here!"
			recycle_notice_time = 4
	elif not mafia_chasing:
		mafia_loiter = maxf(0,mafia_loiter-delta)
	if mafia_chasing and danger_cooldown<=0:
		for p in laundry_crew:
			if p.position.distance_to(alien.position)<1.2 and social.knock_down(p.position,"The laundromat crew knocked you dizzy."):
				danger_cooldown = 5.5
				mafia_chasing = false
				mafia_loiter = 0
				return
	update_second_bear(delta)
	var bear_target := bear_den
	if not at_home_mode and not emergency_active and alien.position.distance_to(bear_den)<9:
		bear_target = alien.position
		if alien.position.distance_to(bear_guard.position)<5 and danger_cooldown<=0:
			recycle_notice = "Bear nearby! Run!"
			recycle_notice_time = 2
		if alien.position.distance_to(bear_guard.position)<1.2:
			danger_cooldown = 5
			begin_emergency()
	var direction := bear_target-bear_guard.position
	direction.y = 0
	if direction.length()>.1:
		bear_guard.rotation.y = atan2(direction.x,direction.z)
		bear_guard.position = bear_guard.position.move_toward(bear_target,delta*3.8)

var inside_mode := false
var inside_button: Button
var interior_controls: VBoxContainer
var interior_room: Node3D
var interior_bed: MeshInstance3D
var interior_pillow: MeshInstance3D
var interior_rug: MeshInstance3D
var interior_canvas: MeshInstance3D
var interior_side_canvas: MeshInstance3D
var exterior_canvas: MeshInstance3D
var exterior_canvas_base: StandardMaterial3D
var interior_info: Label
var interior_palette := [Color("#b29a72"),Color("#64806c"),Color("#54758c"),Color("#ad7864")]
var bed_index := 0
var rug_index := 0
var canvas_index := 0
var interior_origin := Vector3(0,0,280)
const DEFAULT_BED := Vector3(-1.85,.09,.25)
const DEFAULT_PILLOW := Vector3(-1.85,.17,-.48)
const MOTEL_PILLOW := Vector3(3.24,.713,1.32)

func home_bed_pillow() -> Vector3:
	var id: int = house_installed.get(0,-1)
	if id>=0: return interior_origin+HouseCatalog.BED_ORIGIN+HouseCatalog.bed_pillow(id)+Vector3.UP*.09
	return interior_origin+DEFAULT_PILLOW+Vector3.UP*.06

func home_bed_approach() -> Vector3:
	var bed := HouseCatalog.BED_ORIGIN if house_installed.has(0) else DEFAULT_BED
	return interior_origin+Vector3(bed.x+.85,0,bed.z+.34)

func near_home_bed() -> bool:
	var side := home_bed_approach()
	return Vector2(alien.position.x-side.x,alien.position.z-side.z).length()<1.12

func setup_interior(root: Control):
	inside_button = Button.new()
	root.add_child(inside_button)
	inside_button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	inside_button.position += Vector2(-230,-295)
	inside_button.size = Vector2(206,70)
	inside_button.text = "Enter tent"
	inside_button.hide()
	inside_button.pressed.connect(func():
		if inside_mode: leave_home_mode()
		elif door_delay<=0 and near_tent_entrance(): open_interior())
	interior_controls = VBoxContainer.new()
	root.add_child(interior_controls)
	interior_controls.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	interior_controls.position += Vector2(24,-380)
	interior_controls.custom_minimum_size = Vector2(260,0)
	interior_info = Label.new()
	interior_controls.add_child(interior_info)
	interior_info.text = "YOUR TENT • 1 room\nCustomize your living space"
	var b := management_button("Change bedding",interior_controls)
	b.pressed.connect(func():
		bed_index = (bed_index+1)%interior_palette.size()
		paint_interior())
	var rug := management_button("Change floor mat",interior_controls)
	rug.pressed.connect(func():
		rug_index = (rug_index+1)%interior_palette.size()
		paint_interior())
	var wall := management_button("Change wall color",interior_controls)
	wall.pressed.connect(change_tent_canvas)
	var mirror := management_button("Mirror • Change appearance",interior_controls)
	mirror.pressed.connect(open_appearance_menu)
	appearance_menu = AppearanceMenu.new()
	root.add_child(appearance_menu)
	appearance_menu.build()
	appearance_menu.color_selected.connect(set_appearance_color)
	appearance_menu.preset_selected.connect(set_appearance_preset)
	appearance_menu.hat_selected.connect(equip_hat)
	outfit_button = Button.new()
	root.add_child(outfit_button)
	outfit_button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	outfit_button.position += Vector2(-258,-245)
	outfit_button.size = Vector2(238,50)
	outfit_button.add_theme_font_size_override("font_size",16)
	outfit_button.pressed.connect(social.cycle_outfit)
	outfit_button.pressed.connect(refresh_outfit_button)
	outfit_button.hide()
	var computer := management_button("Use touchscreen",interior_controls)
	computer.pressed.connect(open_shop_computer)
	var sleep := management_button("Go to bed • End day",interior_controls)
	sleep.pressed.connect(rest_at_home)
	var exit := management_button("Go outside",interior_controls)
	exit.pressed.connect(leave_home_mode)
	interior_controls.hide()
	interior_room = Node3D.new()
	add_child(interior_room)
	interior_room.position = interior_origin
	setup_wall_map(root)
	var backdrop := interior_piece(Vector3(0,-.37,0),Vector3(54,.22,52),Color("#526c5a"))
	backdrop.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	interior_piece(Vector3(0,-.105,0),Vector3(6.24,.18,5.23),Color("#a57b54"))
	interior_piece(Vector3(0,.05,0),Vector3(6,.1,5),Color("#b7a489"))
	interior_canvas = interior_piece(Vector3(0,1,-2.45),Vector3(6,2,.08),interior_palette[0])
	interior_side_canvas = interior_piece(Vector3(-2.95,.7,0),Vector3(.08,1.4,5),interior_palette[0])
	for y in [.17,1.87]:
		interior_piece(Vector3(0,y,-2.394),Vector3(5.91,.041,.028),Color("#b69f81"))
	for x in [-2.84,2.85]:
		interior_piece(Vector3(x,1.02,-2.392),Vector3(.065,1.86,.037),Color("#a58f75"))
	for z in range(-2,3):
		interior_piece(Vector3(0,.102,z+.035),Vector3(5.91,.009,.016),Color("#a9997e"))
	interior_bed = interior_piece(DEFAULT_BED,Vector3(.85,.12,2.0),interior_palette[0])
	interior_pillow = interior_piece(DEFAULT_PILLOW,Vector3(.65,.12,.36),Color("#d5c8a8"))
	interior_rug = interior_piece(Vector3(0,-.03,0),Vector3(.01,.01,.01),interior_palette[0])
	# The mirror hangs flush against the back wall beside the trim.
	interior_piece(Vector3(2.27,1.04,-2.345),Vector3(.58,1.1,.10),Color("#80684d"))
	interior_piece(Vector3(2.27,1.04,-2.283),Vector3(.46,.88,.035),Color("#b7d6df"))
	# Touchscreen and compact stand on a low camp desk.
	interior_piece(Vector3(-1.8,.52,-1.83), Vector3(1.45,.13,.8), Color("#87674f"))
	for x in [-2.35, -1.25]:
		interior_piece(Vector3(x,.25,-1.83), Vector3(.12,.49,.62), Color("#554d44"))
		var brace := interior_piece(Vector3(x,.235,-1.50),Vector3(.10,.346,.031),Color("#746354"))
		brace.rotation.z = .33 if x<-1.8 else -.33
	interior_piece(Vector3(-1.8,.53,-1.42),Vector3(1.40,.08,.055),Color("#af8961"))
	interior_piece(Vector3(-1.8,.64,-1.86), Vector3(.62,.08,.39), Color("#29383c"))
	interior_piece(Vector3(-1.8,.77,-1.88), Vector3(.15,.23,.10), Color("#29383c"))
	interior_piece(Vector3(-1.8,1.08,-1.90), Vector3(1.12,.69,.09), Color("#28373d"))
	shop_monitor = interior_piece(Vector3(-1.8,1.09,-1.85), Vector3(1.02,.58,.02), Color("#226562"))
	var display := shop_monitor.material_override as StandardMaterial3D
	display.emission_enabled = true
	display.emission = Color("#235c58")
	interior_piece(Vector3(-1.8,1.29,-1.83), Vector3(.94,.085,.015), Color("#9edac5"))
	for x in [-2.07, -1.80, -1.53]:
		interior_piece(Vector3(x,1.06,-1.83), Vector3(.20,.16,.015), Color("#64a89e"))
	setup_object_controls(root)
	interior_piece(Vector3(-2.48,.16,1.87),Vector3(.32,.32,.32),Color("#66523b"))
	var lantern_glass := interior_piece(Vector3(-2.48,.43,1.87),Vector3(.24,.3,.24),Color("#ffd68a"))
	var glow := lantern_glass.material_override as StandardMaterial3D
	glow.emission_enabled = true
	glow.emission = Color("#ffd68a")
	interior_piece(Vector3(-2.48,.62,1.87),Vector3(.34,.09,.34),Color("#66523b"))
	var lantern := OmniLight3D.new()
	interior_room.add_child(lantern)
	lantern.position = Vector3(-2.35,1.4,1.80)
	lantern.light_color = Color("#ffe1ae")
	lantern.light_energy = 2.5
	lantern.omni_range = 9
	paint_interior()
	interior_room.hide()

func interior_piece(pos: Vector3, dimensions: Vector3, tint: Color) -> MeshInstance3D:
	var shape := BoxMesh.new()
	shape.size = dimensions
	return mesh_at(shape,pos,tint,interior_room)

func change_tent_canvas():
	canvas_index = (canvas_index+1)%interior_palette.size()
	paint_interior()

func paint_interior():
	for pair in [[interior_bed,bed_index],[interior_rug,rug_index],[interior_canvas,canvas_index],[interior_side_canvas,canvas_index]]:
		var material := StandardMaterial3D.new()
		material.albedo_color = interior_palette[int(pair[1])]
		pair[0].material_override = material
	var fabric := exterior_canvas_base.duplicate() as StandardMaterial3D
	if canvas_index!=0: fabric.albedo_color = interior_palette[canvas_index]
	exterior_canvas.set_surface_override_material(0,fabric)

func open_interior():
	social.hide_actions()

	if not starter_home or escape_pod.inside or emergency_active or police_escort or jailed or bus_state in [BusState.BOARDING,BusState.RIDING]: return
	escape_pod.hide_actions()
	cancel_bus_trip()
	end_police_contact(5.0)
	at_home_mode = true
	enter_home_button.hide()
	inside_mode = true
	inside_button.hide()
	enter_home_button.hide()
	close_fishing()
	home_controls.hide()
	interior_controls.hide()
	stick_base.show()
	interior_room.show()
	teleport_player(interior_origin+Vector3(.25,0,.7))
	alien.show()
	update_interior_view()

func update_interior_view():
	view_camera.size = 8.5
	view_camera.position = interior_origin+Vector3(4,9,12)
	view_camera.look_at(interior_origin+Vector3(0,.4,0))
	alien_status.text = "Home • "+lot.home_name()+" interior"

func close_interior():
	close_shop_computer()
	outfit_button.hide()
	appearance_menu.hide()
	inside_mode = false
	interior_room.hide()
	interior_controls.hide()
	alien.position = alien_home
	view_camera.size = 17

const PATROL_START := 112.5
const CHASE_SECONDS := 15.0
const CLOSE_CHASE_RANGE := 4.5
const POLICE_REACH := 1.13
const POLICE_SIGHT_GRACE := .9

var police_escort := false
var active_officer: Node3D
var officer_hat: StandardMaterial3D
var police_watch: Array[Node3D] = []
var watch_on_duty: Node3D
var police_start_position := Vector3.ZERO
var police_last_seen := Vector3.ZERO
var chasing_police := false
var pursuit_time := 0.0
var lost_sight_time := 0.0
var blocked_officer_time := 0.0
var police_cooldown := 0.0
var police_status: Label
var jailed := false
var escort_vehicle: Node3D
const JailRoom := preload("res://JailRoom.gd")
const JAIL_REAR_EXIT := Vector3(53,0,-68.4)
var jail_room := JailRoom.new()
var jail_location := Vector3(53,0,-57.5)
var jail_release_day := 0
var jail_losses := 0
var jail_cellmate := -1
var jail_escape_ready := false

func setup_police(root: Control):
	for point in [Vector3(7.2,0,1.75),Vector3(-33.9,0,2.05),Vector3(39.0,0,8.25)]:
		var watcher := make_patrol_officer(point)
		watcher.hide()
		police_watch.append(watcher)
	jail_room.setup(self,root)

func night_patrol_active() -> bool:
	return day_time>=PATROL_START and day_time<150.0

func refresh_day_hud():
	town_hud.show_day(day,"Night patrol" if night_patrol_active() else community_period(),day_time/150.0)

func make_patrol_officer(at: Vector3, random_source: RandomNumberGenerator = null) -> Node3D:
	var officer := Node3D.new()
	add_child(officer)
	build_cozy_person(officer,Color("#2c405e"),random_source,"police")
	officer.position = at
	if officer.has_meta("gobkit_model"):
		var badge := ball(Vector3(.18,.88,.37),Vector3(.12,.115,.045),Color("#e5b660"),officer)
		officer.set_meta("hat_beacon",badge.material_override)
		return officer
	var cap := CylinderMesh.new()
	cap.top_radius = .30
	cap.bottom_radius = .34
	cap.height = .24
	cap.radial_segments = 10
	var hat := mesh_at(cap,Vector3(0,1.73,0),Color("#354867"),officer)
	var brim := ball(Vector3(0,1.64,.22),Vector3(.62,.075,.53),Color("#27364d"),officer)
	var beacon := hat.material_override as StandardMaterial3D
	brim.material_override = beacon
	officer.set_meta("hat_beacon",beacon)
	return officer

func start_police_stop(at: Vector3, watcher: Node3D = null):
	if is_instance_valid(active_officer): return
	watch_on_duty = watcher
	if is_instance_valid(watcher): watcher.hide()
	active_officer = make_patrol_officer(at)
	officer_hat = active_officer.get_meta("hat_beacon")
	officer_hat.emission_enabled = true
	officer_hat.emission_energy_multiplier = 1.35
	police_start_position = alien.position
	police_last_seen = alien.position
	chasing_police = false
	lost_sight_time = 0.0
	blocked_officer_time = 0.0
	pursuit_time = CHASE_SECONDS
	update_officer_hat()
	police_status.text = "Officer approaching • Stay put to cooperate"
	police_status.show()

func update_officer_hat():
	var tint := Color("#ff3e4a") if int(floor(clock*4.0))%2==0 else Color("#327aff")
	officer_hat.albedo_color = tint
	officer_hat.emission = tint

func end_police_contact(cooldown: float = 0.0, notice: String = ""):
	if is_instance_valid(active_officer): active_officer.queue_free()
	active_officer = null
	officer_hat = null
	patrols.officers_out = null
	watch_on_duty = null
	chasing_police = false
	police_cooldown = maxf(police_cooldown,cooldown)
	if is_instance_valid(police_status): police_status.hide()
	if not notice.is_empty():
		recycle_notice = notice
		recycle_notice_time = 5.0

func patrol_source() -> Node3D:
	var sources: Array[Node3D] = police_watch.duplicate()
	sources.append_array(patrols.cars)
	if is_instance_valid(bike_patrol): sources.append(bike_patrol)
	if is_instance_valid(southside.car): sources.append(southside.car)
	var nearest: Node3D
	var best := 17.0
	for source in sources:
		var distance := source.position.distance_to(alien.position)
		if distance<best and police_has_sight(source.position,alien.position):
			nearest = source
			best = distance
	return nearest

func update_night_police(delta: float, player_step: Vector3 = Vector3.ZERO):
	var on_duty := night_patrol_active()
	for watcher in police_watch:
		watcher.visible = on_duty and watcher!=watch_on_duty
	police_cooldown = maxf(0.0,police_cooldown-delta)
	if jailed: return
	if police_escort:
		if not on_duty:
			if is_instance_valid(escort_vehicle): escort_vehicle.queue_free()
			police_escort = false
			release_jail()
		elif drive_road_route(escort_vehicle,jail_location,delta,16.0):
			escort_vehicle.queue_free()
			police_escort = false
			book_into_jail()
		else:
			alien.position = escort_vehicle.position
		return
	if not on_duty or at_home_mode or emergency_active or recovery_time>0 or alien.position.distance_to(alien_home)<4.0 or alien.position.distance_to(EscapePod.EXIT)<2.2:
		if is_instance_valid(active_officer): end_police_contact()
		return
	if not is_instance_valid(active_officer):
		if police_cooldown>0.0: return
		var source := patrol_source()
		if not is_instance_valid(source): return
		var origin := source.position
		origin.y = 0.0
		if source in police_watch:
			start_police_stop(origin,source)
		else:
			var verge := (alien.position-origin).limit_length(1.7)
			if source in patrols.cars: patrols.officers_out = source
			start_police_stop(solid_walk(origin,verge))
		return
	update_police_contact(delta,player_step)

func update_police_contact(delta: float, player_step: Vector3):
	update_officer_hat()
	var offset := alien.position-active_officer.position
	var distance := offset.length()
	var visible := police_has_sight(active_officer.position,alien.position)
	var sprinting_away := alien_running and player_step.dot(offset.normalized())>delta*.55
	if not chasing_police and (sprinting_away or alien.position.distance_to(police_start_position)>4.0):
		chasing_police = true
		pursuit_time = CHASE_SECONDS
	if visible:
		lost_sight_time = 0.0
		police_last_seen = alien.position
	else:
		lost_sight_time += delta
		if lost_sight_time>=POLICE_SIGHT_GRACE:
			end_police_contact(16.0,"You lost the officer")
			return
	if chasing_police:
		if visible and distance<=CLOSE_CHASE_RANGE:
			pursuit_time = CHASE_SECONDS
		else:
			pursuit_time = maxf(0.0,pursuit_time-delta)
		if pursuit_time<=0.0:
			end_police_contact(16.0,"The officer called off the chase")
			return
		police_status.text = "Police chase • %ds" % ceili(pursuit_time)
		if not visible: police_status.text = "Out of sight • Keep moving"
	if visible and distance<=POLICE_REACH:
		finish_police_stop(chasing_police,active_officer.position)
		return
	var target := pedestrian_target(active_officer.position,police_last_seen)
	var step := target-active_officer.position
	var speed := 4.4 if chasing_police else 2.85
	var previous := active_officer.position
	active_officer.position = solid_walk(previous,step.limit_length(delta*speed))
	if WestDistricts.in_quarry_cut(previous) or WestDistricts.in_quarry_cut(active_officer.position):
		active_officer.position.y = ground_height(active_officer.position)
	if step.length_squared()>.02: active_officer.rotation.y = atan2(step.x,step.z)
	var moved := active_officer.position.distance_to(previous)>.001
	blocked_officer_time = 0.0 if moved else blocked_officer_time+delta
	if blocked_officer_time>=2.4:
		end_police_contact(16.0,"The officer lost interest")
		return
	var stride := sin(clock*12.0)*.65 if moved else 0.0
	active_officer.get_node("LeftLeg").rotation.x = stride
	active_officer.get_node("RightLeg").rotation.x = -stride
	sync_cozy_arms(active_officer)
	if visible and active_officer.position.distance_to(alien.position)<=POLICE_REACH:
		finish_police_stop(chasing_police,active_officer.position)

func detention_probability(fled: bool) -> float:
	return .70 if fled else .20

func finish_police_stop(fled: bool, at: Vector3):
	var detained := randf()<detention_probability(fled)
	end_police_contact(20.0)
	if detained:
		begin_police_escort(at)
	else:
		recycle_notice = "Officer released you with a warning"
		recycle_notice_time = 5.0

func begin_police_escort(pos: Vector3):
	social.cancel_job("Job canceled • You were detained.")
	southside.cancel_job()
	social.hide_actions()
	police_escort = true
	stop_player_input()
	close_fishing()
	cancel_bus_trip()
	for control in [stick_base,pickup_button,recycle_button]:
		control.hide()
	alien.hide()
	escort_vehicle = Node3D.new()
	add_child(escort_vehicle)
	escort_vehicle.position = road_position(pos)
	if not imported_prop("police",Vector3.ZERO,3.3,escort_vehicle):
		room_piece(escort_vehicle,Vector3(0,.65,0),Vector3(1.6,1.2,3.3),Color("#344d73"))
	police_status.text = "Detained • Riding to the station"
	police_status.show()

func detain_at_westwood():
	if jailed or emergency_active or police_escort: return
	end_police_contact()
	close_fishing()
	cancel_bus_trip()
	westwood.reset_controls()
	recovery_time = 0.0
	recycle_notice = "Caught by Westwood security"
	recycle_notice_time = 6.0
	book_into_jail()

func book_into_jail():
	social.record_arrest()
	social.cancel_job("Job canceled • You were detained.")
	jail_release_day = day+1
	jail_losses = 0
	jail_escape_ready = false
	jail_cellmate = randi_range(0,JailRoom.CELL_NAMES.size()-1)
	enter_jail_room()

func enter_jail_room():
	jailed = true
	teleport_player(JailRoom.ORIGIN+JailRoom.ENTRY)
	alien.show()
	stick_base.show()
	for control in [pickup_button,recycle_button,inside_button,yard_buy,recall_button,enter_home_button]:
		control.hide()
	police_status.hide()
	northside.end_date()
	northside.hide_action()
	southside.hide_action()
	jail_room.show_room()

func update_jail_room(delta: float):
	jail_room.update(delta)
	refresh_day_hud()
	update_daylight()
	update_recycling(delta)

func escape_jail():
	if not jailed or not jail_escape_ready: return
	release_jail(JAIL_REAR_EXIT)
	police_cooldown = maxf(police_cooldown,20.0)
	recycle_notice = "You slipped out the back"
	recycle_notice_time = 5.0

func clear_jail_sentence():
	if jailed: recall_button.show()
	jailed = false
	jail_release_day = 0
	jail_losses = 0
	jail_cellmate = -1
	jail_escape_ready = false
	jail_room.hide_room()

func release_jail(destination: Vector3 = alien_home):
	clear_jail_sentence()
	police_status.hide()
	alien.show()
	stick_base.show()
	teleport_player(destination)
	view_camera.size = 17
	follow_player(0.0)
	alien_status.text = ("Home • "+lot.home_name() if starter_home else "Crash site") if destination==alien_home else "Behind the police station"

const AppearanceMenu := preload("res://AppearanceMenu.gd")
const MIRROR_STAND := Vector3(2.22,0,-1.87)
const SHOE_SILHOUETTES := [Vector3(.232,.22,.318),Vector3(.239,.25,.326),Vector3(.228,.21,.34),Vector3(.233,.19,.31)]
var appearance_menu: AppearanceMenu
var appearance_parts := [[],[],[],[],[]]
var shoe_collars: Array[MeshInstance3D] = []
var appearance_preset := 0
var disguise_indices: Array = AppearanceMenu.PRESET_COLORS[0].slice(0,3)
var eye_color_index: int = AppearanceMenu.PRESET_COLORS[0][3]
var shoe_color_index: int = AppearanceMenu.PRESET_COLORS[0][4]
const WESTWOOD_SHOES := 10
const WESTWOOD_OUTFITTERS := 11
const QUARRY_MINE := 22
const QuarryMine := preload("res://QuarryMine.gd")
var quarry_mine := QuarryMine.new()
var mall_room: Node3D
var business_names := ["Gas station","Laundromat","Hospital","Auto shop","Motel","Police station","Recycling center","Community center",
	"Bait & tackle","Crooked Hook Tackle","Pippin’s Shoes","Trail Outfitters","Westwood Bank","House Co",
	"Convenience store","Post office","Flea Market Booth","Fire station",
	"Backlot Storage","No Refunds","Lost Property","Return to Sender","Quarry Mine"]
var business_doors := [Vector3(-8,0,17.95),Vector3(7,0,17.95),Vector3(-37,0,-59.8),Vector3(13,0,-59.8),Vector3(72,0,-60.45),
	Vector3(44,0,-59.2),Vector3(-5,0,-62.1),Vector3(4,0,69.38),Vector3(-76,0,-37.0),OuterAreas.BOG_TACKLE_DOOR,
	WestwoodMarket.DOOR,WestwoodMarket.DOOR,WestwoodMarket.DOOR,WestwoodMarket.DOOR,
	Vector3(76,0,13.98),Vector3(48,0,25.58),Vector3(-76,0,13.74),Vector3(-68,0,-59.5),
	Southside.BACKLOT_DOOR,Southside.NO_REFUNDS_DOOR,Southside.LOST_PROPERTY_DOOR,Southside.RETURN_DOOR,WestDistricts.MINE_DOOR]
const NORTH_FACING_SHOPS := [ShopLife.Venue.COMMUNITY,ShopLife.Venue.CONVENIENCE,ShopLife.Venue.POST,ShopLife.Venue.FLEA,
	ShopLife.Venue.BACKLOT,ShopLife.Venue.NO_REFUNDS,ShopLife.Venue.LOST_PROPERTY,ShopLife.Venue.RETURN_DEPOT]
var business_rooms: Array[Node3D] = []
var active_business := -1
var door_delay := 0.0

func appearance_colors() -> Array:
	return town_economy.outfit_colors(disguise_indices+[eye_color_index,shoe_color_index])

func paint_player_appearance():
	var indices := appearance_colors()
	if player_character:
		var colors: Array[Color] = []
		for category in range(indices.size()):
			colors.append(AppearanceMenu.COLORS[category][indices[category]])
		player_character.set_wardrobe(colors)
		alien.set_meta("skin",colors[2])
		return
	for category in range(indices.size()):
		var tint: Color = AppearanceMenu.COLORS[category][indices[category]]
		for part: MeshInstance3D in appearance_parts[category]:
			part.material_override.albedo_color = tint
	for shoe: MeshInstance3D in appearance_parts[4]:
		shoe.scale = SHOE_SILHOUETTES[indices[4]%SHOE_SILHOUETTES.size()]
	for collar in shoe_collars:
		collar.visible = indices[4]==1
	alien.set_meta("skin",AppearanceMenu.COLORS[2][disguise_indices[2]])

func set_appearance_color(category: int, index: int):
	if category not in range(AppearanceMenu.COLORS.size()) or index not in range(AppearanceMenu.COLORS[category].size()): return
	if category in [0,4]: town_economy.outfit = -1
	match category:
		3: eye_color_index = index
		4: shoe_color_index = index
		_: disguise_indices[category] = index
	paint_player_appearance()
	if appearance_menu.visible:
		appearance_menu.show_look(gobkit_cast,appearance_preset,appearance_colors())

func replace_player_character(preset: int) -> bool:
	var replacement := gobkit_cast.dress(alien,"player",preset)
	if not replacement:
		return false
	if player_character:
		player_character.hide()
		if is_instance_valid(worn_hat):
			worn_hat.reparent(replacement.hat_mount,false)
		player_character.queue_free()
	player_character = replacement
	return true

func set_appearance_preset(index: int):
	if index==appearance_preset or index not in range(AppearanceMenu.PRESETS.size()): return
	if not replace_player_character(index): return
	appearance_preset = index
	town_economy.outfit = -1
	var colors: Array = AppearanceMenu.PRESET_COLORS[index]
	disguise_indices = colors.slice(0,3)
	eye_color_index = colors[3]
	shoe_color_index = colors[4]
	paint_player_appearance()
	appearance_menu.show_look(gobkit_cast,index,appearance_colors())

func open_appearance_menu():
	if not inside_mode or sleeping_transition or wall_map_open or home_computer_open: return
	if alien.position.distance_to(interior_origin+MIRROR_STAND)>=1.2: return
	stop_player_input()
	alien.rotation.y = 0.16
	appearance_menu.show_hat_options(hat_names,hat_owned,hat_equipped,make_hat)
	appearance_menu.open(gobkit_cast,appearance_preset,appearance_colors())

func room_piece(parent: Node3D,pos: Vector3,dimensions: Vector3,tint: Color) -> MeshInstance3D:
	var shape := BoxMesh.new()
	shape.size = dimensions
	return mesh_at(shape,pos,tint,parent)

func setup_business_rooms():
	mall_room = Node3D.new()
	add_child(mall_room)
	mall_room.position = Vector3(200,0,294)
	WestwoodMarket.decorate_hall(self,mall_room)
	mall_room.hide()
	for i in range(business_names.size()):
		var before := indoor_contacts.size()
		var room := Node3D.new()
		if i in WestwoodMarket.DEPARTMENTS:
			mall_room.add_child(room)
			room.position = WestwoodMarket.department_offset(i)
			if i in [WESTWOOD_SHOES,WESTWOOD_OUTFITTERS]:
				WestwoodMarket.decorate_room(self,room,i==WESTWOOD_SHOES)
				shop_life.add_clerk(i,indoor_contacts[before].person)
			else:
				shop_life.decorate_new_room(i,room)
			business_rooms.append(room)
			continue
		add_child(room)
		if i==QUARRY_MINE:
			room.position = Vector3(150,0,294)
			quarry_mine.build(self,room)
			room.hide()
			business_rooms.append(room)
			continue
		room.position = Vector3(i*18,0,250)
		var width := CommunityPlaza.INSIDE_WIDTH if i==ShopLife.Venue.COMMUNITY else 10.0
		var depth := CommunityPlaza.INSIDE_DEPTH if i==ShopLife.Venue.COMMUNITY else 8.0
		room_piece(room,Vector3(0,-.05,0),Vector3(width,.1,depth),Color("#d2c7b5"))
		room_piece(room,Vector3(0,1,-depth*.5),Vector3(width,2,.15),Color("#e4ded2"))
		room_piece(room,Vector3(-width*.5,1,0),Vector3(.15,2,depth),Color("#d8d2c5"))
		if i==ShopLife.Venue.COMMUNITY:
			decorate_community_center(room)
		elif i in [FISHING_SHOP,BOG_TACKLE_SHOP]:
			decorate_fishing_shop(room,i)
		elif i==2:
			decorate_hospital(room)
		elif i>=ShopLife.Venue.BANK:
			shop_life.decorate_new_room(i,room)
		else:
			room_piece(room,Vector3(0,.55,-2.5),Vector3(4,1.1,.8),Color("#89765e"))
			for j in range(3):
				var x := -3.5+j*3.5
				room_piece(room,Vector3(x,.6,-.8),Vector3(1.4,1.2,.7),Color("#8198a0") if i==1 else Color("#9b866e"))
				if i==1:
					room_piece(room,Vector3(x,.65,-.42),Vector3(.8,.7,.08),Color("#354f61"))
				else:
					for k in range(3):
						room_piece(room,Vector3(x-.4+k*.4,1.3,-.8),Vector3(.25,.22,.35),interior_palette[k])
			decorate_community_shop(room,i)
		var sign := Label3D.new()
		sign.text = "EXIT"
		sign.font_size = 48
		sign.pixel_size = .012
		sign.position = Vector3(0,.4,CommunityPlaza.ROOM_EXIT if i==ShopLife.Venue.COMMUNITY else 3.7)
		sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		room.add_child(sign)
		if before<indoor_contacts.size(): shop_life.add_clerk(i,indoor_contacts[before].person)
		var lighting := OmniLight3D.new()
		lighting.position = Vector3(1.8,4.5,.5)
		lighting.light_color = Color("#ffe8c9")
		lighting.light_energy = 1.0
		lighting.omni_range = 12.0
		room.add_child(lighting)
		room.hide()
		business_rooms.append(room)

func decorate_hospital(room: Node3D):
	var blue := Color("#8eb6b5")
	var white := Color("#f0eee3")
	room_piece(room,Vector3(-3.1,.30,-1.65),Vector3(1.5,.60,2.15),blue)
	room_piece(room,Vector3(-3.1,.67,-1.65),Vector3(1.39,.16,2.03),white)
	room_piece(room,Vector3(-3.1,.78,-2.31),Vector3(.95,.16,.40),Color("#f7f3e7"))
	room_piece(room,Vector3(-3.1,.78,-1.23),Vector3(1.42,.12,1.17),Color("#b3ced7"))
	room_piece(room,Vector3(-3.1,1.10,-2.78),Vector3(1.54,.91,.14),blue)
	room_piece(room,Vector3(2.65,.54,-2.05),Vector3(2.85,1.08,.91),blue)
	room_piece(room,Vector3(2.65,1.14,-2.05),Vector3(2.95,.14,1.02),white)
	var nurse := Node3D.new()
	room.add_child(nurse)
	nurse.position = Vector3(2.6,0,-3.2)
	build_cozy_person(nurse,Color("#5f9a91"),null,"nurse")
	for staff in [["doctor",Vector3(-1.6,0,-2.5)],["paramedic",Vector3(3.05,0,.1)]]:
		var person := Node3D.new()
		room.add_child(person)
		person.position = staff[1]
		build_cozy_person(person,Color("#86aba7"),null,staff[0])
	shop_life.add_clerk(ShopLife.Venue.HOSPITAL,nurse)
	fishing_shop_sign(room,"RECOVERY WARD",Vector3(0,2.28,-3.80))

func business_exit_direction(index: int) -> float:
	return -1.0 if index in NORTH_FACING_SHOPS else 1.0

func check_business_door(delta: float, direction: Vector3 = Vector3.ZERO):
	door_delay = maxf(0,door_delay-delta)
	if door_delay>0 or at_home_mode or emergency_active or police_escort or jailed: return
	if direction==Vector3.ZERO and stick_vector.length()>.15:
		direction = view_camera.global_transform.basis.x*stick_vector.x+view_camera.global_transform.basis.z*stick_vector.y
	if absf(direction.z)<.12: return
	for i in range(business_doors.size()):
		if i in WestwoodMarket.DEPARTMENTS and i!=ShopLife.Venue.HOUSE_CO: continue
		if direction.z*business_exit_direction(i)>=-.12: continue
		var door: Vector3 = business_doors[i]
		var offset := alien.position-door
		if absf(offset.x)<.91 and absf(offset.z)<.90:
			enter_business_room(i)
			return

func enter_business_room(index: int):
	escape_pod.hide_actions()
	if active_business>=0: leave_business_room()
	cancel_bus_trip()
	end_police_contact(5.0)
	close_fishing()
	social.hide_actions()
	southside.hide_action()
	active_business = index
	if index==ShopLife.Venue.HOUSE_CO: house_co_owner.return_to_shop()
	if index!=QUARRY_MINE: shop_life.enter(index)
	if fishing_scales.has(index):
		var parts: Array = fishing_scales[index]
		scale_seller_arm = parts[0]
		scale_needle = parts[1]
		scale_tray = parts[2]
		scale_parcel = parts[3]
	var at_mall := index in WestwoodMarket.DEPARTMENTS
	var room := mall_room if at_mall else business_rooms[index]
	room.show()
	var spawn := Vector3(WestwoodMarket.department_offset(index).x,0,2.8) if at_mall and index!=ShopLife.Venue.HOUSE_CO else Vector3(0,0,2.8)
	teleport_player(room.position+spawn)
	view_camera.size = 16.5 if at_mall or index==QUARRY_MINE else (14.2 if index==ShopLife.Venue.COMMUNITY else 10.0)
	if index==QUARRY_MINE: quarry_mine.enter()
	door_delay = 1
	for control in [pickup_button,recycle_button,enter_home_button,inside_button,yard_buy]:
		control.hide()

func update_business_room(delta: float):
	door_delay = maxf(0,door_delay-delta)
	var at_mall := active_business in WestwoodMarket.DEPARTMENTS
	var in_mine := active_business==QUARRY_MINE
	var room := mall_room if at_mall else business_rooms[active_business]
	var right := view_camera.global_transform.basis.x
	right.y = 0
	var forward := -view_camera.global_transform.basis.z
	forward.y = 0
	var motion := (stick_vector+Input.get_vector("ui_left","ui_right","ui_up","ui_down")).limit_length()
	var direction := right.normalized()*motion.x-forward.normalized()*motion.y
	var step := direction*delta*walking_pace(2.8)
	if in_mine:
		alien.position = quarry_mine.clear_step(alien.position,alien.position+Vector3(step.x,0,0))
		alien.position = quarry_mine.clear_step(alien.position,alien.position+Vector3(0,0,step.z))
	elif at_mall:
		var local := alien.position-room.position
		local = WestwoodMarket.clear_hall_step(local,local+Vector3(step.x,0,0))
		local = WestwoodMarket.clear_hall_step(local,local+Vector3(0,0,step.z))
		alien.position = room.position+local
	else:
		alien.position += step
	var community := active_business==ShopLife.Venue.COMMUNITY
	var reach_x := CommunityPlaza.INSIDE_WIDTH*.5-.49 if community else 4.5
	var reach_back := CommunityPlaza.INSIDE_DEPTH*.5-.49 if community else 3.5
	var reach_front := CommunityPlaza.ROOM_EXIT+.16 if community else 3.9
	if at_mall:
		reach_x = WestwoodMarket.WIDTH*.5-.4
		reach_back = WestwoodMarket.DEPTH*.5-.45
		reach_front = WestwoodMarket.DEPTH*.5-.24
	if in_mine:
		reach_x = QuarryMine.WIDTH*.5-1.12
		reach_back = QuarryMine.BACK-.46
		reach_front = QuarryMine.EXIT+.25
	alien.position.x = clampf(alien.position.x,room.position.x-reach_x,room.position.x+reach_x)
	alien.position.z = clampf(alien.position.z,room.position.z-reach_back,room.position.z+reach_front)
	if motion.length()>.08:
		alien.rotation.y = atan2(direction.x,direction.z)
		alien_stride += delta*9
		alien.get_node("LeftLeg").rotation.x = sin(alien_stride)*.65
		alien.get_node("RightLeg").rotation.x = -sin(alien_stride)*.65
	else:
		alien.get_node("LeftLeg").rotation.x = 0
		alien.get_node("RightLeg").rotation.x = 0
	sync_cozy_arms(alien)
	var focus := alien.position if at_mall or in_mine else room.position
	view_camera.position = focus+Vector3(6,15,22)
	view_camera.look_at(focus)
	if at_mall:
		var local := alien.position-room.position
		var department := WestwoodMarket.nearest_department(local)
		if absf(local.x-WestwoodMarket.department_offset(department).x)<3.6 and local.z<1.65 and department!=active_business:
			active_business = department
			if department==ShopLife.Venue.HOUSE_CO: house_co_owner.return_to_shop()
			shop_life.enter(department)
		alien_status.text = "Westwood Mall • "+business_names[active_business]
		shop_life.indoors_update(delta)
	elif in_mine:
		alien_status.text = "Quarry Mine • Ore veins"
		quarry_mine.update_controls()
	else:
		alien_status.text = business_names[active_business]+" • Inside"
		shop_life.indoors_update(delta)
	update_main_building_controls(room,delta)
	var exit_line := CommunityPlaza.ROOM_EXIT-.25 if community else 3.4
	if at_mall: exit_line = 4.86
	if in_mine: exit_line = QuarryMine.EXIT
	if door_delay<=0 and absf(alien.position.x-room.position.x)<1.1 and alien.position.z>room.position.z+exit_line:
		leave_business_room()

func leave_business_room():
	if active_business<0: return
	var index := active_business
	if home_computer_open: close_shop_computer()
	for b in object_buttons: b.hide()
	shop_life.leave()
	close_fishing()
	var at_mall := index in WestwoodMarket.DEPARTMENTS
	var room := mall_room if at_mall else business_rooms[index]
	room.hide()
	active_business = -1
	var exit: Vector3 = business_doors[index]+Vector3(0,0,1.8*business_exit_direction(index))
	if index==QUARRY_MINE:
		quarry_mine.leave()
		exit = WestDistricts.MINE_EXIT
	if at_mall: exit = WestwoodMarket.EXIT_AT
	teleport_player(exit)
	view_camera.size = 17
	door_delay = 2

var day_environment: WorldEnvironment
var ambulance_loaded := false
var second_bear: Node3D
var second_den := Vector3(-77,0,38)

func update_daylight(at_time: float = -1.0):
	var time := day_time if at_time<0.0 else at_time
	var hour := fposmod(6.0+time/150.0*24.0,24.0)
	var daylight := smoothstep(6.0,8.0,hour)*(1.0-smoothstep(21.0,23.5,hour))
	var twilight := clampf(1.0-absf(hour-21.75)/.75,0,1)
	var sky_color := Color("#273749").lerp(Color("#b6cfcc"),daylight)
	sky_color = sky_color.lerp(Color("#ca957d"),twilight*.48)
	day_environment.environment.background_color = sky_color
	day_environment.environment.ambient_light_color = Color("#e2e8ed").lerp(Color("#fff1df"),daylight)
	day_environment.environment.ambient_light_energy = lerpf(.42,.49,daylight)
	sunlight.light_color = Color("#e0e8f1").lerp(Color.WHITE,daylight)
	sunlight.light_energy = lerpf(.16,.59,daylight)+(technology.weather_flash() if at_time<0.0 else 0.0)
	sunlight.shadow_opacity = lerpf(.20,.35,daylight)
	sunlight.rotation_degrees.x = lerpf(-36.0,-65.0,daylight)
	landscape.light_water(daylight)

func setup_second_bear():
	second_bear = Node3D.new()
	add_child(second_bear)
	second_bear.position = second_den
	if not safe_static_model("wild-extra-bear",1.8,second_bear):
		ball(Vector3(0,.65,0),Vector3(1.05,1.05,1.65),Color("#60432e"),second_bear)
		ball(Vector3(0,.9,.75),Vector3(.7,.7,.7),Color("#60432e"),second_bear)
		for x in [-.25,.25]:
			ball(Vector3(x,1.2,.7),Vector3(.24,.24,.22),Color("#60432e"),second_bear)
		for x in [-.36,.36]:
			for z in [-.48,.48]:
				ball(Vector3(x,.25,z),Vector3(.34,.5,.35),Color("#60432e"),second_bear)

func update_second_bear(delta: float):
	var target := second_den
	if not at_home_mode and not emergency_active and not jailed and not police_escort and alien.position.distance_to(second_den)<9:
		target = alien.position
		if second_bear.position.distance_to(alien.position)<1.2:
			begin_emergency()
	var direction := target-second_bear.position
	direction.y = 0
	if direction.length()>.1:
		second_bear.rotation.y = atan2(direction.x,direction.z)
		second_bear.position = second_bear.position.move_toward(target,delta*3.8)

enum SleepRoom { HOME, MOTEL, JAIL }
const SLEEP_APPROACH := 1.15
const SLEEP_LIE_DOWN := 1.80
const SLEEP_FADE := 2.25
const SLEEP_DAWN := 3.05
const SLEEP_RISE := 3.75
const SLEEP_END := 4.70
var sleeping_transition := false
var sleep_room := SleepRoom.HOME
var sleep_start := Vector3.ZERO
var sleep_approach := Vector3.ZERO
var sleep_resting := Vector3.ZERO
var sleep_start_yaw := 0.0
var sleep_side_yaw := 0.0
var sleep_elapsed := 0.0
var sleep_advanced := false
var sleep_overlay: ColorRect
var sleep_caption: Label
var cliff_fall_elapsed := -1.0

func start_cliff_fall():
	social.hide_actions()
	northside.end_date()
	northside.hide_action()
	close_fishing()
	stop_player_input()
	cliff_fall_elapsed = 0.0
	sleep_caption.text = ""
	sleep_overlay.color.a = 0.0
	sleep_overlay.show()

func update_cliff_fall(delta: float):
	var before := cliff_fall_elapsed
	cliff_fall_elapsed += delta
	if before<.82:
		alien.position.y -= 19.0*delta
		alien.position.z -= 1.8*delta
		alien.rotation.z = minf(PI/2,alien.rotation.z+4.1*delta)
		sleep_overlay.color.a = smoothstep(.20,.72,cliff_fall_elapsed)
		follow_player(delta)
		if cliff_fall_elapsed>=.82:
			wake_in_respawn_tube("The pod revived you after the fall.")
	else:
		sleep_overlay.color.a = 1.0-smoothstep(1.45,2.25,cliff_fall_elapsed)
	if cliff_fall_elapsed>=2.25:
		cliff_fall_elapsed = -1.0
		sleep_overlay.hide()
		stop_player_input()

func wake_in_respawn_tube(message: String):
	advance_alien_day()
	escape_pod.enter(EscapePod.RESPAWN_TUBE)
	refresh_day_hud()
	update_daylight()
	sleep_caption.text = "NEXT MORNING • ESCAPE POD"
	recycle_notice = message
	recycle_notice_time = 7.0
	refresh_recycling_hud()

func advance_alien_day():
	social.cancel_job("The job ended at dawn.")
	var interrupted_day := day_time<CIVILIAN_EVENING
	town_economy.end_day()
	day_time = 0
	day += 1
	town_economy.prepare_day()
	social.update_gathering()
	westwood.refresh_cache()
	if interrupted_day: reset_civilian_routes()
	for worker in office_workers: worker.set_meta("office_tour",-1)
	roll_hat_cart()
	police_cooldown = 0.0
	if is_instance_valid(active_officer): end_police_contact()
	if jailed and day>=jail_release_day: release_jail()
	spawn_litter()
	reset_sanitation()
	roll_shop_moods()
	choose_weather()
	technology.next_day()
	shop_life.refresh_day()
	postal_delivered = false
	postal_step = 0
	if is_instance_valid(postal_worker):
		postal_worker.position = postal_path[0]
		postal_worker.hide()

func setup_sleep_overlay(root: Control):
	sleep_overlay = ColorRect.new()
	root.add_child(sleep_overlay)
	sleep_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sleep_overlay.color = Color(0,0,0,0)
	sleep_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	sleep_overlay.z_index = 100
	sleep_caption = Label.new()
	sleep_overlay.add_child(sleep_caption)
	sleep_caption.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sleep_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sleep_caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	sleep_caption.add_theme_font_size_override("font_size",28)
	sleep_caption.add_theme_color_override("font_color",Color("#fff1d5"))
	sleep_caption.add_theme_constant_override("shadow_offset_y",2)
	sleep_caption.add_theme_color_override("font_shadow_color",Color("#211c19"))
	sleep_overlay.hide()

func begin_sleep(room: SleepRoom, pillow: Vector3, approach: Vector3):
	sleep_room = room
	if room==SleepRoom.HOME: lot.show_bed_canopy(false)
	sleeping_transition = true
	sleep_elapsed = 0.0
	sleep_advanced = false
	sleep_start = alien.position
	sleep_start_yaw = alien.rotation.y
	sleep_approach = approach
	sleep_side_yaw = -PI/2 if approach.x>pillow.x else PI/2
	var head_offset: float = GobkitCast.PLAYER_FRAMES[appearance_preset].x*.76 if player_character else 1.49
	sleep_resting = pillow+Vector3(0,.19,head_offset*alien.scale.y)
	lock_player_controls()
	shop_life.counter_button.hide()
	if jailed:
		jail_room.wait_button.hide()
		jail_room.action.hide()
		jail_room.read_button.hide()
	apply_home_actions(["","",""])
	interior_controls.hide()
	home_controls.hide()
	outfit_button.hide()
	recall_button.hide()
	alien.show()
	sleep_overlay.color.a = 0
	sleep_caption.text = ""
	sleep_overlay.show()

func frame_sleep_view():
	match sleep_room:
		SleepRoom.HOME:
			update_interior_view()
		SleepRoom.MOTEL:
			var center := business_rooms[ShopLife.Venue.MOTEL].position+Vector3(1.3,0,1.3)
			view_camera.position = center+Vector3(6,15,22)
			view_camera.look_at(center)
			alien_status.text = "Riverbend Motel • Guest room"
		SleepRoom.JAIL:
			if jailed: jail_room.frame_camera()

func update_sleep_transition(delta: float):
	sleep_elapsed += delta
	frame_sleep_view()
	if sleep_elapsed<SLEEP_APPROACH:
		var progress := smoothstep(0,SLEEP_APPROACH,sleep_elapsed)
		var path := sleep_approach-sleep_start
		alien.position = sleep_start.lerp(sleep_approach,progress)
		var yaw := atan2(path.x,path.z) if path.length_squared()>.01 else sleep_side_yaw
		alien.rotation.y = lerp_angle(sleep_start_yaw,yaw,minf(1.0,progress*3.0))
		animate_walking_pose(alien,sin(sleep_elapsed*16.0)*.48 if path.length_squared()>.01 else 0.0)
		return
	if sleep_elapsed<SLEEP_DAWN or not sleep_advanced:
		var t := smoothstep(SLEEP_APPROACH,SLEEP_LIE_DOWN,sleep_elapsed)
		alien.position = sleep_approach.lerp(sleep_resting,t)
		alien.rotation = Vector3(-PI/2*t,lerp_angle(sleep_side_yaw,0.0,t),0)
		animate_walking_pose(alien,0.0)
		if player_character: player_character.resting = t>.1
		sleep_caption.text = "Good night…" if sleep_elapsed>=SLEEP_LIE_DOWN else ""
		sleep_overlay.color.a = smoothstep(SLEEP_FADE,SLEEP_DAWN,sleep_elapsed)
		if sleep_elapsed<SLEEP_DAWN: return
	if not sleep_advanced:
		sleep_advanced = true
		advance_alien_day()
		if sleep_room==SleepRoom.MOTEL:
			shop_life.daily[ShopLife.Venue.MOTEL] = ShopLife.Visit.ORDINARY
			shop_life.enter(ShopLife.Venue.MOTEL)
		stick_base.hide()
		recall_button.hide()
		refresh_day_hud()
		update_daylight()
	if sleep_elapsed<SLEEP_RISE:
		sleep_overlay.color.a = 1.0
		sleep_caption.text = "Day %d • 6:00 AM" % day
		return
	var rising := smoothstep(SLEEP_RISE,SLEEP_END-.15,sleep_elapsed)
	if sleep_room!=SleepRoom.JAIL or jailed:
		alien.position = sleep_resting.lerp(sleep_approach,rising)
		alien.rotation = Vector3(lerpf(-PI/2,0.0,rising),lerp_angle(0.0,sleep_side_yaw,rising),0)
	else:
		alien.rotation = Vector3.ZERO
	if player_character: player_character.resting = rising<.90 and (sleep_room!=SleepRoom.JAIL or jailed)
	sleep_overlay.color.a = 1.0-smoothstep(SLEEP_RISE,SLEEP_END,sleep_elapsed)
	sleep_caption.text = "Good morning!"
	if sleep_elapsed<SLEEP_END: return
	sleeping_transition = false
	if sleep_room==SleepRoom.HOME: lot.show_bed_canopy(true)
	sleep_overlay.hide()
	recall_button.visible = not jailed and not escape_pod.inside
	stick_base.show()
	stop_player_input()
	apply_home_actions(["","",""])
	if autosave_enabled and save_ready:
		recycle_notice = "Game saved" if save_progress(true) else "Autosave failed"
		recycle_notice_time = 5

var community_lights: Array[MeshInstance3D] = []
var community_events: Array[Node3D] = []
var community_event_day := -1

func community_period() -> String:
	var hour := fposmod(6.0+day_time/150.0*24.0,24.0)
	if hour<6 or hour>=23.5: return "Night"
	if hour<12: return "Morning"
	if hour<21: return "Afternoon"
	return "Evening"

func community_lamp(p: Vector3):
	box(p+Vector3(0,1.5,0),Vector3(.12,3,.12),Color("#46525b"))
	box(p+Vector3(0,3,0),Vector3(.45,.2,.45),Color("#46525b"))
	var glow := box(p+Vector3(0,2.85,0),Vector3(.32,.15,.32),Color("#ffdfa0"))
	glow.material_override.emission_enabled = true
	glow.material_override.emission = Color("#ffdfa0")
	glow.hide()
	community_lights.append(glow)
	var pool := CylinderMesh.new()
	pool.top_radius = 2.8
	pool.bottom_radius = 2.8
	pool.height = .012
	var patch := mesh_at(pool,p+Vector3(0,.24,0),Color("#ffdf9a"))
	var mat := patch.material_override as StandardMaterial3D
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(1,.78,.38,.16)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	patch.hide()
	community_lights.append(patch)

func build_community_update():
	# West of the bridge road, south of the river.
	box(Vector3(-72,.035,-11),Vector3(25,.08,20),Color("#78965e"))
	box(Vector3(-72,.09,-11),Vector3(23,.09,1.5),Color("#c8bca6"))
	box(Vector3(-72,.09,-11),Vector3(1.5,.09,20),Color("#c8bca6"))
	destination_sign("RIVERSIDE PARK",Vector3(-72,2,-1.5),52)
	box(Vector3(-79,.11,-14),Vector3(9,.12,8),Color("#6c8d88"))
	for z in [-17.8,-10.2]:
		box(Vector3(-79,.18,z),Vector3(9,.025,.10),Color.WHITE)
	for x in [-83.4,-74.6]:
		box(Vector3(x,.18,-14),Vector3(.10,.025,8),Color.WHITE)
		box(Vector3(x,1.5,-14),Vector3(.12,3,.12),Color("#68757a"))
		box(Vector3(x,2.8,-14),Vector3(.15,.7,1.2),Color.WHITE)
		var hoop := TorusMesh.new()
		hoop.inner_radius = .22
		hoop.outer_radius = .30
		mesh_at(hoop,Vector3(x+(.4 if x< -79 else -.4),2.45,-14),Color("#d77a43"))
	for x in [-68.0,-65.0]:
		for z in [-17.0,-14.0]:
			box(Vector3(x,1.2,z),Vector3(.13,2.4,.13),Color("#9d7750"))
	box(Vector3(-66.5,2.4,-15.5),Vector3(3.4,.2,3.4),Color("#bf7054"))
	box(Vector3(-66.5,1.2,-12.6),Vector3(.85,.15,3.5),Color("#d9ad45")).rotation_degrees.x = 35
	for x in [-80.0,-65.0]:
		box(Vector3(x,.65,-5),Vector3(2.3,.15,1.2),Color("#a77b50"))
		for z in [-5.9,-4.1]:
			box(Vector3(x,.4,z),Vector3(2.3,.15,.4),Color("#a77b50"))
		community_lamp(Vector3(x,0,-8))
	box(Vector3(-72,.16,-21.5),Vector3(2.5,.3,3),Color("#a77b50"))
	for x in range(-44,50,12):
		community_lamp(Vector3(x,0,1.1))
	for x in [-53.0,60.0]:
		for z in [-43.0,-17.0,17.0,39.0]:
			community_lamp(Vector3(x+4,0,z))
	var yards := [Vector3(-22,0,-3),Vector3(22,0,-3),Vector3(34,0,-3),Vector3(46,0,-3),Vector3(-36,0,12),Vector3(36,0,12)]
	for i in range(5):
		yards.append(Vector3(-35+i*17+2.5,0,-44))
	for x in [-31.0,39.0]:
		yards.append(Vector3(x+2.5,0,60))
	for p in yards:
		box(p+Vector3(0,.06,0),Vector3(2.8,.1,2.2),Color("#b7aa92"))
		var event := Node3D.new()
		add_child(event)
		event.position = p
		room_piece(event,Vector3(0,.65,0),Vector3(2.1,.15,.85),Color("#b18b60"))
		for x in [-.8,.8]:
			room_piece(event,Vector3(x,.3,0),Vector3(.12,.6,.12),Color("#725c48"))
		for j in range(3):
			room_piece(event,Vector3(-.6+j*.6,.85,0),Vector3(.35,.25,.35),Color("#b96d53"))
		var sign := Label3D.new()
		sign.name = "EventSign"
		sign.font_size = 42
		sign.pixel_size = .008
		sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sign.position = Vector3(0,1.7,0)
		event.add_child(sign)
		event.hide()
		community_events.append(event)

func update_community():
	var hour := fposmod(6.0+day_time/150.0*24.0,24.0)
	for lamp in community_lights:
		lamp.visible = hour>=21 or hour<6
	if community_event_day != day:
		community_event_day = day
		for event in community_events:
			event.set_meta("scheduled",randf()<.22)
			var sign := event.get_node("EventSign") as Label3D
			sign.text = ["YARD SALE","YARD SALE","BIRTHDAY PARTY","BBQ","NEIGHBORHOOD GATHERING"].pick_random()
			event.set_meta("sale_item",randi_range(0,2))
			event.set_meta("sale_price",snappedf(crate_costs[int(event.get_meta("sale_item"))]*randf_range(.45,1.1),.05))
			event.set_meta("sale_count",randi_range(1,3))
	for event in community_events:
		event.visible = event.get_meta("scheduled",false) and hour>=9 and hour<19
	update_yard_shop()

func decorate_community_shop(room: Node3D,index: int):
	var colors := [Color("#a8b9aa"),Color("#93b4c2"),Color("#e5e8e4"),Color("#667d89"),Color("#bca68d"),Color("#7188a6"),Color("#75926d")]
	var tint: Color = colors[index]
	for x in ([-3.8] if index==ShopLife.Venue.MOTEL else [-3.8,3.8]):
		room_piece(room,Vector3(x,.45,1.0),Vector3(1.1,.9,1.8),tint)
		room_piece(room,Vector3(x,.95,1.0),Vector3(1.2,.12,1.9),Color("#e4ded2"))
	var worker := Node3D.new()
	room.add_child(worker)
	worker.position = Vector3(0,0,-3.2)
	var staff: String = ["tom","larry","nurse","mechanic","motel","police_desk","worker"][index]
	build_cozy_person(worker,tint,null,staff)
	shop_life.add_clerk(index,worker)
	if index==ShopLife.Venue.MOTEL:
		room_piece(room,Vector3(3.24,.33,1.92),Vector3(1.43,.50,2.28),Color("#8d6d51"))
		room_piece(room,Vector3(3.24,.62,1.91),Vector3(1.38,.13,2.17),Color("#f3e2bd"))
		room_piece(room,MOTEL_PILLOW,Vector3(1.28,.115,.39),Color("#fff0d3"))
		room_piece(room,Vector3(3.24,.709,2.22),Vector3(1.39,.088,1.34),Color("#a28463"))
	var sign := Label3D.new()
	sign.text = business_names[index]
	sign.font_size = 48
	sign.pixel_size = .012
	sign.position = Vector3(0,2,-3.8)
	room.add_child(sign)

var yard_buy: Button
var yard_target: Node3D

func update_yard_shop():
	yard_target = null
	if at_home_mode or emergency_active or jailed or police_escort or active_business>=0:
		yard_buy.hide()
		return
	for event in community_events:
		if not event.visible or event.position.distance_to(alien.position)>2.8: continue
		if event.get_node("EventSign").text != "YARD SALE" or int(event.get_meta("sale_count",0))<=0: continue
		yard_target = event
		var i := int(event.get_meta("sale_item"))
		var price := float(event.get_meta("sale_price"))
		yard_buy.text = "Buy %s\n$%.2f" % [crate_names[i],price]
		yard_buy.disabled = recycling_cash<price
		yard_buy.show()
		break
	if not is_instance_valid(yard_target): yard_buy.hide()

func buy_yard_item():
	if not is_instance_valid(yard_target) or not yard_target.visible or at_home_mode or emergency_active: return
	if yard_target.position.distance_to(alien.position)>2.8 or int(yard_target.get_meta("sale_count",0))<=0: return
	var price := float(yard_target.get_meta("sale_price"))
	if recycling_cash<price: return
	var i := int(yard_target.get_meta("sale_item"))
	recycling_cash -= price
	add_crate_stock(i, 1, price)
	yard_target.set_meta("sale_count",int(yard_target.get_meta("sale_count"))-1)
	recycle_notice = "Bought "+crate_names[i]
	recycle_notice_time = 3
	update_yard_shop()

const FishingCatch := preload("res://FishingCatch.gd")
const FishingRod := preload("res://FishingRod.gd")
const FISHING_SHOP := 8
const BOG_TACKLE_SHOP := 9
const BAIT_COUNTER := Vector3(-2.65,0,-.65)
const SCALE_COUNTER := Vector3(2.65,0,-.65)
const ROD_PRICE := 5.0
const BAIT_PRICE := .5
const PEANUT_PRICE := .85
const WEIGH_DURATION := 1.45

enum CastPhase { IDLE, CASTING, WAITING, BITE, REELING }
enum FishingAction { ENTER_SHOP, BUY_ROD, BUY_BAIT, WEIGH, NEXT_FISH, CAST, BUY_PEANUT, CAST_PEANUT, BUY_REINFORCED_ROD }
enum ScalePhase { IDLE, WEIGHING, REVEALED }

var fishing_shop_pos := Vector3(-76,0,-39)
var fishing_pole := false
var fishing_bait := 0
var peanut_butter_bait := 0
var fish_catch: Array = []
var wet_boots := 0
var wet_tires := 0
var dock_positions := [dock_tip(-76),dock_tip(-26.5),dock_tip(7.5),dock_tip(41.5)] + OuterAreas.LAKE_DOCKS + OuterAreas.BOG_DOCKS
var dock_odds: Array[Array] = []
var dock_day := -1

var fishing_hud: VBoxContainer
var fishing_details: Label
var fishing_bar: ProgressBar
var tug_style: StyleBoxFlat
var fishing_buttons: Array[Button] = []
var rod_visual: FishingRod
var cast_phase := CastPhase.IDLE
var cast_dock := -1
var cast_start := Vector3.ZERO
var cast_duration := 0.0
var cast_left := 0.0
var cast_result := ""
var cast_uses_peanut := false

var scale_phase := ScalePhase.IDLE
var scale_index := 0
var scale_elapsed := 0.0
var scale_tray: Node3D
var scale_needle: Node3D
var scale_parcel: MeshInstance3D
var scale_seller_arm: Node3D
var scale_fish: Node3D
var fishing_scales := {}

func dock_tip(x: float) -> Vector3:
	return Vector3(x,0,-27+sin(x*.065)*2-1.5)

func on_fishing_dock(p: Vector3) -> bool:
	if OuterAreas.is_maple_pier(p): return true
	for tip in dock_positions:
		if absf(p.x-tip.x)<1.35 and p.z>=tip.z-5.5 and p.z<=tip.z+.45: return true
	return false

func fishing_clearance(p: Vector3) -> bool:
	if absf(p.x+76)<5 and p.z>-43 and p.z<-30: return true
	for tip in dock_positions:
		if absf(p.x-tip.x)<2.7 and absf(p.z-tip.z)<7: return true
	return false
func nearest_dock() -> int:
	for i in range(dock_positions.size()):
		var tip: Vector3 = dock_positions[i]
		if absf(alien.position.x-tip.x)<1.1 and absf(alien.position.z-tip.z)<1.35 and on_fishing_dock(alien.position):
			return i
	return -1

func refresh_dock_odds():
	if dock_day==day: return
	dock_odds.clear()
	for i in range(dock_positions.size()):
		dock_odds.append(FishingCatch.daily_odds(day,i))
	dock_day = day

func build_community_center():
	CommunityPlaza.build(self)

func build_fishing_shop():
	var p := fishing_shop_pos
	box(p+Vector3(0,.06,0),Vector3(8,.12,7),Color("#c9c1b0"))
	box(p+Vector3(0,1.3,0),Vector3(5,2.6,3.6),Color("#c3a37c"))
	box(p+Vector3(0,2.75,0),Vector3(5.4,.3,4),Color("#426c73"))
	box(p+Vector3(0,1.0,1.85),Vector3(1.1,2,.12),Color("#765a42"))
	for x in [-1.6,1.6]:
		box(p+Vector3(x,1.45,1.85),Vector3(1.2,.9,.12),Color("#8ab6c5"))
	destination_sign("BAIT & TACKLE",p+Vector3(0,2.35,2),38)
	box(p+Vector3(0,.09,2.8),Vector3(5,.15,2),Color("#a77b50"))
	destination_sign("RODS • BAIT • FISH SCALE",p+Vector3(0,1.0,3.9),28)
	for i in range(FishingCatch.RIVER_DOCKS):
		var p2: Vector3 = dock_positions[i]
		box(p2+Vector3(0,.18,-2.5),Vector3(2.8,.24,6),Color("#a77b50"))
		for side in [-1.0,1.0]:
			for z in [-4.5,-2.5,-.2]:
				box(p2+Vector3(side*1.2,.12,z),Vector3(.18,.8,.18),Color("#73563b"))
		box(p2+Vector3(0,.08,-6.2),Vector3(1.5,.1,2),Color("#c9c1b0"))
		destination_sign("DOCK %d" % (i+1),p2+Vector3(0,1.2,-4),30)

func setup_fishing_controls(root: Control):
	rod_visual = FishingRod.new()
	add_child(rod_visual)
	fishing_hud = VBoxContainer.new()
	root.add_child(fishing_hud)
	fishing_hud.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	fishing_hud.offset_left = -350.0
	fishing_hud.offset_right = -24.0
	fishing_hud.offset_top = -124.0
	fishing_hud.offset_bottom = -124.0
	fishing_hud.grow_vertical = Control.GROW_DIRECTION_BEGIN
	fishing_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fishing_hud.add_theme_constant_override("separation",6)
	var panel := PanelContainer.new()
	fishing_hud.add_child(panel)
	var surface := StyleBoxFlat.new()
	surface.bg_color = Color("#fff0cdf5")
	surface.border_color = Color("#b68656")
	surface.set_border_width_all(2)
	surface.set_corner_radius_all(14)
	surface.set_content_margin_all(10)
	panel.add_theme_stylebox_override("panel",surface)
	fishing_details = Label.new()
	fishing_details.add_theme_font_size_override("font_size",16)
	fishing_details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	panel.add_child(fishing_details)
	fishing_bar = ProgressBar.new()
	fishing_bar.max_value = 1.0
	fishing_bar.show_percentage = false
	fishing_bar.custom_minimum_size.y = 12.0
	fishing_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var timer_fill := StyleBoxFlat.new()
	timer_fill.bg_color = Color("#f3cc7c")
	timer_fill.set_corner_radius_all(5)
	fishing_bar.add_theme_stylebox_override("fill",timer_fill)
	fishing_hud.add_child(fishing_bar)
	tug_style = StyleBoxFlat.new()
	tug_style.bg_color = Color("#ffc580")
	tug_style.border_color = Color("#ffd594")
	tug_style.set_border_width_all(3)
	tug_style.set_corner_radius_all(9)
	for i in range(FishingAction.size()):
		var button := Button.new()
		fishing_hud.add_child(button)
		button.custom_minimum_size.y = 55.0
		button.add_theme_font_size_override("font_size",19)
		button.pressed.connect(fishing_action.bind(i))
		fishing_buttons.append(button)
	fishing_buttons[FishingAction.CAST].add_theme_font_size_override("font_size",23)
	fishing_hud.hide()

func fishing_controls(details: String, actions: Array, show_countdown: bool = false):
	fishing_details.text = details
	fishing_details.get_parent().visible = not details.is_empty()
	fishing_bar.visible = show_countdown
	for i in range(fishing_buttons.size()):
		var button := fishing_buttons[i]
		button.visible = actions.has(i)
	fishing_hud.visible = not actions.is_empty()

func fishing_button(action: FishingAction, text: String, disabled: bool = false):
	fishing_buttons[action].text = text
	fishing_buttons[action].disabled = disabled

func fishing_action(action: FishingAction):
	if shop_life.blocks_shop(): return
	if at_home_mode or emergency_active or jailed or police_escort or bus_state in [BusState.BOARDING,BusState.RIDING] or load_menu.visible: return
	match action:
		FishingAction.ENTER_SHOP:
			if active_business<0:
				var index := nearby_tackle_shop()
				if index>=0: enter_business_room(index)
		FishingAction.BUY_ROD:
			if at_fishing_counter(BAIT_COUNTER) and not fishing_pole and recycling_cash>=ROD_PRICE:
				recycling_cash -= ROD_PRICE
				fishing_pole = true
		FishingAction.BUY_REINFORCED_ROD:
			if at_fishing_counter(BAIT_COUNTER) and fishing_pole and town_economy.buy_gear(TownEconomy.Upgrade.ROD):
				show_fishing_notice("Reinforced rod equipped • Double bite reaction time")
		FishingAction.BUY_BAIT:
			if at_fishing_counter(BAIT_COUNTER) and recycling_cash>=BAIT_PRICE:
				recycling_cash -= BAIT_PRICE
				fishing_bait += 1
		FishingAction.BUY_PEANUT:
			if active_business==BOG_TACKLE_SHOP and at_fishing_counter(BAIT_COUNTER) and recycling_cash>=PEANUT_PRICE:
				recycling_cash -= PEANUT_PRICE
				peanut_butter_bait += 1
		FishingAction.WEIGH:
			if not at_fishing_counter(SCALE_COUNTER) or fish_catch.is_empty(): return
			if scale_phase==ScalePhase.IDLE:
				start_weighing()
			elif scale_phase==ScalePhase.REVEALED:
				var payout := fish_offer_cents(fish_catch[scale_index])/100.0
				recycling_cash += payout
				fish_catch.remove_at(scale_index)
				reset_fish_scale()
				show_fishing_notice("Fish sold • +$%.2f" % payout)
		FishingAction.NEXT_FISH:
			if at_fishing_counter(SCALE_COUNTER) and scale_phase==ScalePhase.REVEALED and fish_catch.size()>1:
				scale_index = (scale_index+1)%fish_catch.size()
				start_weighing()
		FishingAction.CAST:
			if cast_phase==CastPhase.BITE and cast_left>0.0 and at_cast_spot():
				cast_result = land_fishing_catch()
				set_cast_phase(CastPhase.REELING,.67)
				fishing_button(FishingAction.CAST,"Reeling in…",true)
			else:
				start_fishing_cast(false)
		FishingAction.CAST_PEANUT:
			start_fishing_cast(true)

func start_fishing_cast(peanut: bool):
	if cast_phase!=CastPhase.IDLE or not fishing_pole or active_business>=0: return
	if (peanut_butter_bait if peanut else fishing_bait)<=0: return
	var dock := nearest_dock()
	if dock<0: return
	refresh_dock_odds()
	cast_dock = dock
	cast_start = alien.position
	cast_uses_peanut = peanut
	if peanut:
		peanut_butter_bait -= 1
	else:
		fishing_bait -= 1
	stop_player_input()
	set_cast_phase(CastPhase.CASTING,.68)
	draw_fishing_cast(0.0)
	fishing_button(FishingAction.CAST,"Casting…",true)

func at_cast_spot() -> bool:
	return active_business<0 and nearest_dock()==cast_dock and alien.position.distance_to(cast_start)<.65

func set_cast_phase(phase: CastPhase, seconds: float):
	cast_phase = phase
	cast_duration = seconds
	cast_left = seconds

func cancel_fishing_cast():
	if cast_phase!=CastPhase.IDLE: sync_cozy_arms(alien)
	cast_phase = CastPhase.IDLE
	cast_dock = -1
	cast_left = 0.0
	cast_result = ""
	cast_uses_peanut = false
	rod_visual.hide()

func close_fishing():
	cancel_fishing_cast()
	reset_fish_scale()
	fishing_hud.hide()

func update_fishing(delta: float):
	if at_home_mode or emergency_active or jailed or police_escort:
		close_fishing()
		return
	if cast_phase!=CastPhase.IDLE:
		if at_cast_spot():
			update_cast_phase(delta)
		else:
			if not cast_result.is_empty(): show_fishing_notice(cast_result)
			cancel_fishing_cast()
	var dock := nearest_dock()
	if dock>=0:
		refresh_dock_odds()
		update_dock_controls(dock)
	else:
		var index := nearby_tackle_shop()
		if index>=0:
			fishing_controls("",[FishingAction.ENTER_SHOP])
			fishing_button(FishingAction.ENTER_SHOP,"Enter "+business_names[index])
		else:
			fishing_hud.hide()

func update_cast_phase(delta: float):
	cast_left = maxf(0.0,cast_left-delta)
	if cast_left<=0.0:
		match cast_phase:
			CastPhase.CASTING:
				set_cast_phase(CastPhase.WAITING,randf_range(2.1,5.6))
			CastPhase.WAITING:
				if cast_uses_peanut and FishingCatch.peanut_melts(randi_range(0,99)):
					cast_result = "The peanut butter ball melted!"
					set_cast_phase(CastPhase.REELING,.52)
				else:
					var reaction_time := randf_range(1.0,3.0)
					if town_economy.has_gear(TownEconomy.Upgrade.ROD): reaction_time *= 2.0
					set_cast_phase(CastPhase.BITE,reaction_time)
			CastPhase.BITE:
				cast_result = "The fish got away!"
				set_cast_phase(CastPhase.REELING,.52)
			CastPhase.REELING:
				show_fishing_notice(cast_result)
				cancel_fishing_cast()
				return
	draw_fishing_cast(1.0-cast_left/cast_duration)

func draw_fishing_cast(progress: float):
	var dock: Vector3 = dock_positions[cast_dock]
	var offset := Vector3(.19,.105,3.2)
	if cast_dock>=FishingCatch.BOG_FIRST_DOCK:
		offset = Vector3(3.8 if cast_dock==FishingCatch.BOG_FIRST_DOCK else -3.8,.105,.33)
	var water := dock+offset
	var facing := Vector3(offset.x,0,offset.z).normalized()
	var side := Vector3(facing.z,0,-facing.x)
	var hook := water
	var angle := .28
	var ripple := 0.0
	alien.rotation.y = atan2(offset.x,offset.z)
	var arm := alien.get_node("RightArm") as Node3D
	match cast_phase:
		CastPhase.CASTING:
			var swing := smoothstep(.12,.77,progress)
			angle = lerpf(1.98,.28,swing)
			var release := cast_start+Vector3(0,1.42,0)+side*.25+facing*.11
			hook = release.lerp(water,swing)
			hook.y += sin(swing*PI)*.98
		CastPhase.WAITING:
			hook.y += sin(clock*4.0)*.022
			angle += sin(clock*3.0)*.023
			ripple = .7+fposmod(clock*.85,1.0)*.7
		CastPhase.BITE:
			hook.y += sin(clock*29.0)*.07-.055
			hook.x += sin(clock*21.0)*.13
			angle = .12+sin(clock*24.0)*.14
			ripple = .9+fposmod(clock*4.2,1.0)*1.65
		CastPhase.REELING:
			var pull := smoothstep(0.0,1.0,progress)
			hook = water.lerp(cast_start+Vector3(0,1.12,0)+side*.24+facing*.17,pull)
			hook.y += sin(pull*PI)*.75
			angle = lerpf(.18,1.53,sin(progress*PI*.72))
	arm.rotation.x = -1.4-angle*.55
	var hand := arm.to_global(Vector3(.045,-.32,.02))+Vector3(0,.15,0)
	rod_visual.draw_cast(hand,angle,hook,ripple)

func update_dock_controls(dock: int):
	var weights := dock_odds[dock]
	var action := "Cast • %d bait" % fishing_bait
	var name := "Dock %d" % (dock+1)
	if dock>=FishingCatch.BOG_FIRST_DOCK:
		name = "Eastbank Bog %d • Catfish waters" % (dock+1-FishingCatch.BOG_FIRST_DOCK)
	elif dock>=FishingCatch.RIVER_DOCKS:
		name = "Maple Lake Pier %d" % (dock+1-FishingCatch.RIVER_DOCKS)
	var details := "%s • Day %d
Boot %d%%  Can %d%%  Tiny %d%%  Small %d%%
Medium %d%%  Large %d%%  Trophy %d%%" % [
		name,day,weights[0],weights[1],weights[2],weights[3],weights[4],weights[5],weights[6],
	]
	if dock>=FishingCatch.BOG_FIRST_DOCK: details += "\nTire %d%%" % weights[FishingCatch.TIRE]
	var actions := [FishingAction.CAST]
	var disabled := false
	match cast_phase:
		CastPhase.IDLE:
			if not fishing_pole: action = "Get a rod at Bait & Tackle"
			elif fishing_bait==0: action = "Out of bait"
			disabled = not fishing_pole or fishing_bait==0
			if fishing_pole and peanut_butter_bait>0:
				actions.append(FishingAction.CAST_PEANUT)
				fishing_button(FishingAction.CAST_PEANUT,"Cast peanut butter ball (%d)" % peanut_butter_bait)
				details += "\nPeanut butter ball • 10% melt chance"
		CastPhase.CASTING:
			action = "Casting…"
			disabled = true
		CastPhase.WAITING:
			details = "Watch the bobber"
			action = "Waiting for a bite…"
			disabled = true
		CastPhase.BITE:
			details = "Something’s pulling the line!"
			action = "TUG NOW!"
			fishing_bar.value = cast_left/cast_duration
		CastPhase.REELING:
			details = ""
			action = "Reeling in…"
			disabled = true
	var tugging := cast_phase==CastPhase.BITE
	var button := fishing_buttons[FishingAction.CAST]
	if tugging and not button.has_theme_stylebox_override("normal"):
		button.add_theme_stylebox_override("normal",tug_style)
	elif not tugging and button.has_theme_stylebox_override("normal"):
		button.remove_theme_stylebox_override("normal")
	fishing_controls(details,actions,tugging)
	fishing_button(FishingAction.CAST,action,disabled)

func land_fishing_catch() -> String:
	var weights := dock_odds[cast_dock]
	var outcome := FishingCatch.fish_only_outcome(weights,randi_range(0,FishingCatch.fish_weight(weights)-1)) if cast_uses_peanut else FishingCatch.outcome_at(weights,randi_range(0,99))
	if outcome>=FishingCatch.FIRST_FISH and outcome<FishingCatch.TIRE:
		fish_catch.append(FishingCatch.new_fish(outcome,cast_dock))
		return "Fish caught • Take it to the scale"
	var item := "Old boot" if outcome==FishingCatch.BOOT else "Tire" if outcome==FishingCatch.TIRE else "Can"
	if litter_count()>=30: return item+" went back in • Trash bag is full"
	if outcome==FishingCatch.BOOT:
		wet_boots += 1
	elif outcome==FishingCatch.TIRE:
		wet_tires += 1
	else:
		collected_litter[1] += 1
	return item+" caught • Take it to recycling"

func show_fishing_notice(message: String):
	recycle_notice = message
	recycle_notice_time = 5.0

func at_fishing_counter(counter: Vector3) -> bool:
	return fishing_scales.has(active_business) and alien.position.distance_to(business_rooms[active_business].position+counter)<1.65

func nearby_tackle_shop() -> int:
	for index in [FISHING_SHOP,BOG_TACKLE_SHOP]:
		if alien.position.distance_to(business_doors[index])<2.7: return index
	return -1

func fish_offer_cents(fish: int) -> int:
	var value := FishingCatch.value_cents(fish)
	if active_business==BOG_TACKLE_SHOP:
		value = maxi(1,roundi(value*FishingCatch.bog_scale_rate(day)/100.0))
	return value

func fish_scale_grams(fish: int) -> float:
	var grams := float(FishingCatch.weight_of(fish))
	return grams*FishingCatch.bog_scale_rate(day)/100.0 if active_business==BOG_TACKLE_SHOP else grams

func update_fishing_shop(delta: float):
	recycle_notice_time = maxf(0.0,recycle_notice_time-delta)
	refresh_recycling_hud()
	if at_fishing_counter(BAIT_COUNTER):
		reset_fish_scale()
		var rod_action := FishingAction.BUY_REINFORCED_ROD if fishing_pole else FishingAction.BUY_ROD
		var actions := [rod_action,FishingAction.BUY_BAIT]
		if active_business==BOG_TACKLE_SHOP:
			actions.append(FishingAction.BUY_PEANUT)
			fishing_button(FishingAction.BUY_PEANUT,"Peanut butter ball • $%.2f (%d)" % [PEANUT_PRICE,peanut_butter_bait],recycling_cash<PEANUT_PRICE)
		fishing_controls("Mara • Rods & bait" if active_business==FISHING_SHOP else "Tilly • Bait mixed by hand",actions)
		var reinforced := town_economy.has_gear(TownEconomy.Upgrade.ROD)
		var cost: int = TownEconomy.UPGRADE_PRICES[TownEconomy.Upgrade.ROD]
		fishing_button(FishingAction.BUY_ROD,"Buy fishing rod • $5",fishing_pole or recycling_cash<ROD_PRICE)
		fishing_button(FishingAction.BUY_REINFORCED_ROD,"Reinforced rod equipped" if reinforced else "Reinforced rod • $%.2f" % (cost/100.0),
			reinforced or cash_cents()<cost)
		fishing_button(FishingAction.BUY_BAIT,"Buy bait • $0.50 (%d left)" % fishing_bait,recycling_cash<BAIT_PRICE)
	elif at_fishing_counter(SCALE_COUNTER):
		if scale_phase==ScalePhase.WEIGHING: animate_fish_scale(delta)
		if scale_phase==ScalePhase.REVEALED:
			var fish: int = fish_catch[scale_index]
			var title := "%s %s • %.2f kg" % [FishingCatch.size_of(fish),FishingCatch.SPECIES[FishingCatch.species_of(fish)],fish_scale_grams(fish)/1000.0]
			var actions := [FishingAction.WEIGH]
			if fish_catch.size()>1: actions.append(FishingAction.NEXT_FISH)
			fishing_controls(title,actions)
			fishing_button(FishingAction.WEIGH,"Sell this fish • $%.2f" % (fish_offer_cents(fish)/100.0))
			fishing_button(FishingAction.NEXT_FISH,"Weigh another fish")
		else:
			var weighing := scale_phase==ScalePhase.WEIGHING
			var scale_label := "Gus • Fish scale"
			if active_business==BOG_TACKLE_SHOP:
				var rate := FishingCatch.bog_scale_rate(day)
				scale_label = "Pike's scale • %d%% of town price today" % rate
			fishing_controls(scale_label,[FishingAction.WEIGH])
			var text := "Weigh fish (%d)" % fish_catch.size()
			if fish_catch.is_empty(): text = "No fish to weigh"
			if weighing: text = "Weighing…"
			fishing_button(FishingAction.WEIGH,text,weighing or fish_catch.is_empty())
	else:
		reset_fish_scale()
		fishing_hud.hide()

func reset_fish_scale():
	if scale_phase==ScalePhase.IDLE: return
	if is_instance_valid(scale_fish): scale_fish.queue_free()
	scale_fish = null
	scale_parcel.hide()
	scale_needle.rotation.z = .84
	scale_tray.position.y = .48
	scale_seller_arm.rotation.x = 0.0
	scale_phase = ScalePhase.IDLE

func start_weighing():
	reset_fish_scale()
	scale_index = clampi(scale_index,0,fish_catch.size()-1)
	scale_phase = ScalePhase.WEIGHING
	scale_elapsed = 0.0
	scale_parcel.position = Vector3(0,.11,.85)
	scale_parcel.show()

func animate_fish_scale(delta: float):
	scale_elapsed += delta
	var progress := minf(1.0,scale_elapsed/WEIGH_DURATION)
	var travel := smoothstep(0.0,.48,progress)
	scale_parcel.position = Vector3(0,.11+sin(travel*PI)*.62,.85*(1.0-travel))
	var settle := smoothstep(.38,1.0,progress)
	var weight := clampf(fish_scale_grams(fish_catch[scale_index])/3800.0,0.0,1.0)
	scale_tray.position.y = .48-settle*(.035+.035*weight)
	scale_needle.rotation.z = lerpf(.84,-.95*weight,settle)+sin(settle*TAU*2.0)*.33*(1.0-settle)
	scale_seller_arm.rotation.x = -sin(progress*PI)*1.1
	if progress<1.0: return
	scale_parcel.hide()
	scale_fish = Node3D.new()
	scale_tray.add_child(scale_fish)
	var extent := lerpf(.38,.98,sqrt(FishingCatch.weight_of(fish_catch[scale_index])/3800.0))
	if not imported_prop("survival-fish",Vector3(0,.09,0),extent,scale_fish):
		ball(Vector3(0,.13,0),Vector3(extent,.14,.2),Color("#7cabb1"),scale_fish)
		ball(Vector3(-extent*.48,.12,0),Vector3(.18,.09,.21),Color("#527b85"),scale_fish)
	scale_phase = ScalePhase.REVEALED

var object_buttons: Array[Button] = []
var home_computer_open := false

func setup_object_controls(root: Control):
	for i in range(3):
		var b := Button.new()
		root.add_child(b)
		b.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
		b.position += Vector2(-230,-380+i*70)
		b.size = Vector2(206,64)
		b.hide()
		object_buttons.append(b)
		b.pressed.connect(object_action.bind(i))

func object_action(i: int):
	if active_business==QUARRY_MINE:
		if i==0: quarry_mine.collect_vein()
		elif i==2: leave_business_room()
		return
	if inside_mode:
		if home_computer_open or wall_map_open or sleeping_transition: return
		var p := alien.position-interior_origin
		p.y = 0
		if i==0 and escape_pod.near_home_hatch():
			escape_pod.use_home_hatch()
		elif p.distance_to(Vector3(0,0,-1.65))<.85:
			if i==0: open_wall_map()
			elif i==1: change_tent_canvas()
		elif can_reach_shop_computer():
			open_shop_computer()
		elif near_home_bed():
			if i==0: rest_at_home()
			else:
				bed_index = (bed_index+1)%interior_palette.size()
				paint_interior()
		elif i==0 and p.distance_to(MIRROR_STAND)<1.2:
			open_appearance_menu()
func show_object(i: int, words: String):
	object_buttons[i].text = words
	object_buttons[i].show()

func update_walkable_home(delta: float):
	if home_computer_open: return
	inside_button.text = "Leave "+lot.home_name().to_lower()
	inside_button.position = Vector2(get_viewport().get_visible_rect().size.x-230,get_viewport().get_visible_rect().size.y-110)
	inside_button.show()
	enter_home_button.hide()
	var desired: Array[String] = ["","",""]
	stick_base.show()
	var motion := (stick_vector+Input.get_vector("ui_left","ui_right","ui_up","ui_down")).limit_length()
	var right := view_camera.global_transform.basis.x
	right.y = 0
	var forward := -view_camera.global_transform.basis.z
	forward.y = 0
	var direction := right.normalized()*motion.x-forward.normalized()*motion.y
	alien.position += direction*delta*walking_pace(2.2)
	alien.position.x = clampf(alien.position.x,-2.7,2.7)
	alien.position.z = clampf(alien.position.z,interior_origin.z-2.2,interior_origin.z+2.3)
	alien.position.y = 0
	if motion.length()>.08:
		alien.rotation.y = atan2(direction.x,direction.z)
		alien_stride += delta*9
		alien.get_node("LeftLeg").rotation.x = sin(alien_stride)*.65
		alien.get_node("RightLeg").rotation.x = -sin(alien_stride)*.65
	else:
		alien.get_node("LeftLeg").rotation.x = 0
		alien.get_node("RightLeg").rotation.x = 0
	sync_cozy_arms(alien)
	var p := alien.position-interior_origin
	if escape_pod.near_home_hatch():
		desired[0] = "Climb down to the pod"
	elif p.distance_to(Vector3(0,0,-1.65))<.85:
		desired[0] = "Explore town map"
		desired[1] = "Change wall color"
	elif can_reach_shop_computer(): desired[0] = "Use touchscreen"
	elif near_home_bed():
		desired[0] = "Sleep"
		desired[1] = "Change sleeping roll"
	elif p.distance_to(MIRROR_STAND)<1.2:
		desired[0] = "Customize appearance"
	apply_home_actions(desired)
	refresh_outfit_button()
	update_interior_view()
	if p.z>2.1 and absf(p.x)<1: leave_home_mode()

func refresh_outfit_button():
	outfit_button.visible = inside_mode and not home_computer_open and not wall_map_open and social.outfits!=0 and alien.position.distance_to(interior_origin+MIRROR_STAND)<1.2
	if outfit_button.visible:
		var title: String = "Everyday clothes" if social.equipped<0 else TownSocial.AD_NAMES[social.equipped]
		outfit_button.text = "Outfit • "+title

func decorate_community_center(room: Node3D):
	var tint := Color("#50837d")
	room_piece(room,Vector3(0,.025,1.55),Vector3(5.75,.042,4.08),Color("#a7b398"))
	room_piece(room,Vector3(0,.55,-2.52),Vector3(4.7,1.1,.86),tint)
	room_piece(room,Vector3(0,1.11,-2.52),Vector3(4.88,.13,.98),Color("#b68964"))
	for side in [-1.0,1.0]:
		var x: float = side*4.9
		room_piece(room,Vector3(x,.65,-3.95),Vector3(2.42,1.3,.64),Color("#8f8c70"))
		for j in range(5):
			room_piece(room,Vector3(x-.8+j*.39,1.41,-3.95),Vector3(.22,.25,.29),interior_palette[j%3])
		room_piece(room,Vector3(x,.48,1.2),Vector3(2.35,.38,.84),tint.darkened(.18))
		room_piece(room,Vector3(x,.72,1.55),Vector3(2.35,.47,.15),tint)
		room_piece(room,Vector3(side*6.1,1.35,-1.35),Vector3(.21,2.42,.21),Color("#ab9270"))
	fishing_shop_sign(room,"COMMUNITY DESK",Vector3(0,2.70,-4.20))
	fishing_shop_sign(room,"Market board and booths outside",Vector3(0,2.07,-4.14))
	var worker := Node3D.new()
	room.add_child(worker)
	worker.position = Vector3(0,0,-3.3)
	build_cozy_person(worker,tint,null,"community")
	indoor_contacts.append({"person":worker,"title":"Community desk"})

func decorate_fishing_shop(room: Node3D, index: int):
	for i in range(2):
		var x := BAIT_COUNTER.x if i==0 else SCALE_COUNTER.x
		var tint := Color("#477769") if i==0 else Color("#536e88")
		room_piece(room,Vector3(x,.50,-1.91),Vector3(3.2,1.0,.9),tint)
		room_piece(room,Vector3(x,1.02,-1.91),Vector3(3.35,.13,1.0),Color("#c89c66"))
		room_piece(room,Vector3(x,.035,-.65),Vector3(2.2,.09,1.05),tint)
		var keeper := Node3D.new()
		room.add_child(keeper)
		keeper.position = Vector3(x-.58,0,-2.85)
		build_cozy_person(keeper,tint,null,"fishing",i)
		if i==1: scale_seller_arm = keeper.get_node("RightArm")
		var words := "MARA • BAIT & RODS" if i==0 else "GUS • FISH SCALE"
		if index==BOG_TACKLE_SHOP:
			words = "TILLY • PEANUT BUTTER BAIT" if i==0 else "PIKE • THE SCALE FEELS LUCKY"
		indoor_contacts.append({"person":keeper,"title":words.get_slice(" • ",0).capitalize()})
		fishing_shop_sign(room,words,Vector3(x,2.48,-2.85))
	for j in range(3):
		var x := -4.05+float(j)*.53
		room_piece(room,Vector3(x,1.17,-1.88),Vector3(.32,.22,.35),Color("#c89f52").lightened(float(j)*.12))
		room_piece(room,Vector3(-4.38,1.17,-3.05+j*.58),Vector3(.058,2.05,.058),Color("#9d704e"))
	build_fish_scale(room)
	fishing_scales[index] = [scale_seller_arm,scale_needle,scale_tray,scale_parcel]

func fishing_shop_sign(room: Node3D, words: String, pos: Vector3):
	var sign := Label3D.new()
	sign.text = words
	sign.font_size = 48
	sign.pixel_size = .009
	sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sign.position = pos
	room.add_child(sign)

func build_fish_scale(room: Node3D):
	var stand := Node3D.new()
	room.add_child(stand)
	stand.position = Vector3(3.28,1.10,-1.86)
	room_piece(stand,Vector3(0,.08,0),Vector3(1.16,.16,.70),Color("#364b55"))
	room_piece(stand,Vector3(0,.28,0),Vector3(.82,.27,.55),Color("#719ca0"))
	var dial := CylinderMesh.new()
	dial.top_radius = .135
	dial.bottom_radius = .135
	dial.height = .035
	var face := mesh_at(dial,Vector3(0,.27,.29),Color("#f4ddb2"),stand)
	face.rotation.x = PI/2
	var needle := BoxMesh.new()
	needle.size = Vector3(.023,.108,.015)
	scale_needle = Node3D.new()
	stand.add_child(scale_needle)
	scale_needle.position = Vector3(0,.27,.315)
	mesh_at(needle,Vector3(0,.05,0),Color("#c95b48"),scale_needle)
	scale_needle.rotation.z = .84
	scale_tray = Node3D.new()
	stand.add_child(scale_tray)
	scale_tray.position.y = .48
	room_piece(scale_tray,Vector3.ZERO,Vector3(1.12,.08,.73),Color("#a6b6b2"))
	var parcel := BoxMesh.new()
	parcel.size = Vector3(.43,.18,.31)
	scale_parcel = mesh_at(parcel,Vector3(0,.11,0),Color("#ddc9a1"),scale_tray)
	scale_parcel.hide()

func update_main_building_controls(_room: Node3D,delta: float):
	if fishing_scales.has(active_business) and not shop_life.blocks_shop():
		update_fishing_shop(delta)
		return
	fishing_hud.hide()
	recycle_notice_time = maxf(0.0,recycle_notice_time-delta)
	refresh_recycling_hud()
func apply_home_actions(words: Array):
	for i in range(object_buttons.size()):
		var b := object_buttons[i]
		if words[i]=="":
			if b.visible: b.hide()
		else:
			if b.text!=words[i]: b.text = words[i]
			if not b.visible: b.show()

const SOLID_CELL_SIZE := 8.0
var cover_cells: Dictionary = {}
var world_solids: Array[Rect2] = []

func register_cover(at: Vector3, crown: float, collision: float):
	var point := Vector2(at.x,at.z)
	var area := Rect2(point-Vector2.ONE*crown,Vector2.ONE*crown*2.0).grow(.26)
	var start := solid_cell(area.position)
	var finish := solid_cell(area.end)
	var cover := Vector4(at.x,at.z,crown,collision)
	for x in range(start.x,finish.x+1):
		for z in range(start.y,finish.y+1):
			var cell := Vector2i(x,z)
			if not cover_cells.has(cell): cover_cells[cell] = []
			cover_cells[cell].append(cover)

func cover_is_clear(at: Vector3, radius: float) -> bool:
	var point := Vector2(at.x,at.z)
	if at.distance_to(EscapePod.HOLE)<radius+2.1: return false
	for spot: Vector3 in OuterAreas.FIND_CLEARINGS:
		if point.distance_to(Vector2(spot.x,spot.z))<radius+1.85: return false
	for spot: Vector3 in OuterAreas.FOREST_SIGN_SPOTS:
		if point.distance_to(Vector2(spot.x,spot.z))<radius+1.2: return false
	var extent := Vector2.ONE*(radius+.25)
	var start := solid_cell(point-extent)
	var finish := solid_cell(point+extent)
	for x in range(start.x,finish.x+1):
		for z in range(start.y,finish.y+1):
			for cover: Vector4 in cover_cells.get(Vector2i(x,z),[]):
				if point.distance_to(Vector2(cover.x,cover.y))<radius+cover.z+.25: return false
	return true

func clear_item_position(at: Vector3) -> Vector3:
	if item_ground_is_clear(at): return at
	for radius in [.75,1.5,2.4,3.3]:
		for i in range(12):
			var angle := float(i)*TAU/12.0
			var spot := at+Vector3(cos(angle)*radius,0,sin(angle)*radius)
			if item_ground_is_clear(spot): return spot
	return Vector3.INF

func item_ground_is_clear(at: Vector3) -> bool:
	if absf(at.x)>MAP_HALF_WIDTH or absf(at.z)>MAP_HALF_DEPTH: return false
	if at.distance_to(EscapePod.HOLE)<2.0 or OuterAreas.in_district_water(at) or absf(at.z-river_z(at.x))<3.5: return false
	if world_blocked(at,Vector3.INF): return false
	var point := Vector2(at.x,at.z)
	for cover: Vector4 in cover_cells.get(solid_cell(point),[]):
		if point.distance_to(Vector2(cover.x,cover.y))<cover.z+.23: return false
	return true
var solid_cells: Dictionary = {}
var sight_solids: Array[Rect2] = []
var tent_footprint: Rect2

func near_tent_entrance() -> bool:
	if not starter_home: return false
	var footprint := lot.footprint()
	var doorway := footprint.get_center().x
	var front := footprint.end.y
	return absf(alien.position.x-doorway)<.95 and alien.position.z>=front and alien.position.z<front+1.5

func collect_world_solids(node: Node):
	if node==tent: return
	if node==shed or node==shack or node==crate or node==stand: return
	if node is Node3D and node.has_meta("solid_house"):
		var bounds := AABB()
		var first := true
		for child in node.find_children("*","MeshInstance3D",true,false):
			var m := child as MeshInstance3D
			var b := m.global_transform*m.get_aabb()
			bounds = b if first else bounds.merge(b)
			first = false
		if not first:
			register_world_solid(Rect2(Vector2(bounds.position.x,bounds.position.z),Vector2(bounds.size.x,bounds.size.z)).grow(-.15),true)
		return
	if node is MeshInstance3D:
		var m := node as MeshInstance3D
		if m.mesh is BoxMesh:
			var b := m.global_transform*m.get_aabb()
			if b.position.y<.85 and b.end.y>.45 and b.size.y>.45:
				var fence := minf(b.size.x,b.size.z)<.45 and maxf(b.size.x,b.size.z)>.35
				var building := b.size.y>=1.8 and b.size.x>=2.5 and b.size.z>=2.0
				if fence or building:
					register_world_solid(Rect2(Vector2(b.position.x,b.position.z),Vector2(b.size.x,b.size.z)),building or b.end.y>1.4)
	for child in node.get_children():
		collect_world_solids(child)

func solid_cell(point: Vector2) -> Vector2i:
	return Vector2i(floori(point.x/SOLID_CELL_SIZE),floori(point.y/SOLID_CELL_SIZE))

func register_world_solid(rect: Rect2, blocks_sight: bool):
	world_solids.append(rect)
	if blocks_sight: sight_solids.append(rect)
	var expanded := rect.grow(.23)
	var start := solid_cell(expanded.position)
	var finish := solid_cell(expanded.end)
	for x in range(start.x,finish.x+1):
		for z in range(start.y,finish.y+1):
			var key := Vector2i(x,z)
			if not solid_cells.has(key): solid_cells[key] = []
			solid_cells[key].append(expanded)

func world_blocked(p: Vector3, previous: Vector3) -> bool:
	var point := Vector2(p.x,p.z)
	var old := Vector2(previous.x,previous.z)
	if weekly_market.blocks_step(point,old): return true
	if starter_home and is_instance_valid(lot):
		var footprint := lot.footprint().grow(.23)
		if footprint.has_point(point) and not footprint.has_point(old): return true
	var cell := solid_cell(point)
	for rect in solid_cells.get(cell,[]):
		if rect.has_point(point) and not rect.has_point(old): return true
	for cover: Vector4 in cover_cells.get(cell,[]):
		if cover.w<=0.0: continue
		var center := Vector2(cover.x,cover.y)
		var distance := point.distance_to(center)
		if distance<cover.w+.23 and distance<old.distance_to(center): return true
	return false

func police_has_sight(from: Vector3, to: Vector3) -> bool:
	var a := Vector2(from.x,from.z)
	var b := Vector2(to.x,to.z)
	var bounds := Rect2(a,b-a).abs().grow(.01)
	for rect in sight_solids:
		if not bounds.intersects(rect): continue
		if rect.has_point(a) or rect.has_point(b): return false
		var corners := [
			rect.position,Vector2(rect.end.x,rect.position.y),
			rect.end,Vector2(rect.position.x,rect.end.y),
		]
		for i in range(4):
			if Geometry2D.segment_intersects_segment(a,b,corners[i],corners[(i+1)%4])!=null: return false
	return true

func solid_walk(p: Vector3, step: Vector3, allow_water: bool = false) -> Vector3:
	var count := maxi(1,ceili(step.length()/.42))
	var stride := step/float(count)
	for i in range(count):
		var next := p+Vector3(stride.x,0,0)
		if can_step_on_land(p,next,allow_water): p = next
		next = p+Vector3(0,0,stride.z)
		if can_step_on_land(p,next,allow_water): p = next
	return p

func can_step_on_land(from: Vector3, to: Vector3, allow_water: bool = false) -> bool:
	if world_blocked(to,from) or bridge_edge_blocked(from,to) or westwood.gate_blocks(from,to): return false
	if not NorthsideCliffs.walkable(from,to): return false
	if WestDistricts.in_quarry_cut(from) or WestDistricts.in_quarry_cut(to):
		if absf(ground_height(from)-ground_height(to))>Vector2(to.x-from.x,to.z-from.z).length()*.94: return false
	return allow_water or not OuterAreas.in_district_water(to) or OuterAreas.in_district_water(from)

func ground_height(at: Vector3) -> float:
	return WestDistricts.quarry_height(at) if WestDistricts.in_quarry_cut(at) else NorthsideCliffs.height(at)

var road_graph := AStar3D.new()
var road_branches: Array[Curve3D] = []
var civic_spur_roads: Array[Curve3D] = []

func prepare_civic_spurs():
	var anchors := [
		[bike_route.get_closest_point(Vector3(-51,0,-45)),Vector3(-51.8,0,-51.4),Vector3(-53.3,0,-62),
			Vector3(-53.8,0,-73),Vector3(-49.6,0,-84),Vector3(-42,0,-88),Vector3(-18.4,0,-88)],
		[Vector3(-53,0,-35.6),Vector3(-59.6,0,-34.2),Vector3(-64.2,0,-33.4),Vector3(-84,0,-33.4)],
	]
	for points: Array in anchors:
		var spur := WestDistricts.craft_street(points)
		town_strip(spur.get_baked_points(),2.80,.085,Color("#b5aa94"))
		town_strip(spur.get_baked_points(),2.21,.169,Color("#515462"))
		civic_spur_roads.append(spur)

func expansion_roads() -> Array:
	var roads: Dictionary = outer_areas.expansion.streets
	return [
		[roads.old_town,WestDistricts.OLD_BRIDGE_X,outer_areas.access_roads[0]],
		[roads.ruins,outer_areas.access_roads[0],roads.market_link],
		[roads.market_link,outer_areas.market_road,roads.ruins],
		[roads.hill_link,roads.market_link,civic_spur_roads[0]],
		[roads.quarry,outer_areas.access_roads[2],null],
	]

func build_road_network():
	prepare_civic_spurs()
	var main := Curve3D.new()
	main.add_point(Vector3(-ROAD_END,0,4.7))
	main.add_point(Vector3(ROAD_END,0,4.7))
	var main_nodes := add_road(main)
	var outer_nodes := add_road(bike_route)
	road_graph.connect_points(outer_nodes[0],outer_nodes[-1])
	var loop_nodes := add_road(side_route)
	# Connect the existing hospital and detention forecourts to the northern road.
	var forecourts := [[Vector3(-37,0,-50),hospital_spawn],
		[Vector3(49.5,0,-49.9),jail_location],[Vector3(AMBULANCE_BAY.x,0,-50),AMBULANCE_BAY]]
	for driveway in forecourts:
		var entry: Vector3 = driveway[0]
		var dropoff: Vector3 = driveway[1]
		var access := Curve3D.new()
		access.add_point(entry)
		access.add_point(dropoff)
		if dropoff==jail_location:
			access.add_point(Vector3(49.52,0,-56.9),Vector3(0,0,1.2),Vector3(0,0,-.35),1)
		connect_roads(outer_nodes,add_road(access),entry)
	for x in [-53.0,60.0]:
		connect_roads(main_nodes,outer_nodes,Vector3(x,0,4.7))
	for x in [-24.0,24.0]:
		connect_roads(main_nodes,loop_nodes,Vector3(x,0,6.65))
	for branch in road_branches:
		var nodes := add_road(branch)
		connect_roads(outer_nodes,nodes,branch.get_point_position(0))
	var road_nodes := {}
	for i in range(district_spines.size()):
		var spine := add_road(district_spines[i])
		var link := add_road(district_links[i])
		var x := district_spines[i].get_point_position(0).x
		var join := district_links[i].get_point_position(0)
		connect_roads(main_nodes,spine,Vector3(x,0,4.7))
		connect_roads(main_nodes,link,join)
		connect_roads(spine,link,Vector3(x,0,52))
		for k in [i,i+2]:
			var access := outer_areas.access_roads[k]
			var nodes := add_road(access)
			connect_roads(spine,nodes,access.get_point_position(0))
			road_nodes[access] = nodes

	connect_roads(outer_nodes,add_road(outer_areas.park_road),outer_areas.park_road.get_point_position(0))

	var market := outer_areas.market_road
	var market_nodes := add_road(market)
	connect_roads(road_nodes[outer_areas.access_roads[0]],market_nodes,market.get_point_position(0))
	road_nodes[market] = market_nodes
	for spur: Curve3D in civic_spur_roads:
		var nodes := add_road(spur)
		connect_roads(outer_nodes,nodes,spur.get_point_position(0))
		road_nodes[spur] = nodes
	var links := expansion_roads()
	for link: Array in links: road_nodes[link[0]] = add_road(link[0])
	for link: Array in links:
		var road: Curve3D = link[0]
		var from: PackedInt32Array = main_nodes if link[1] is float else road_nodes[link[1]]
		connect_roads(from,road_nodes[road],road.get_point_position(0))
		# The two ruins-approach roads share one terminal junction.
		if link[2]==outer_areas.expansion.streets.ruins or link[2]==null: continue
		connect_roads(road_nodes[road],road_nodes[link[2]],road.get_point_position(road.point_count-1))


func build_bus_routes():
	var main := Curve3D.new()
	main.add_point(Vector3(-ROAD_END,0,4.7))
	main.add_point(Vector3(ROAD_END,0,4.7))
	var highway := bus_lane_pair(main,1.10)
	var circuit := bus_lane_pair(bike_route,1.20,true)
	bus_circuit = circuit[0]
	add_bus_turnaround(main,highway,0)
	add_bus_turnaround(main,highway,1)
	for x in [-53.0,60.0]:
		join_bus_lanes(highway,circuit,Vector3(x,0,4.7))
		bus_circuit_entries.append(closest_bus_node(bus_circuit,Vector3(x,0,4.7)))
		add_bus_intersection_turns(highway,float(x))
	for x in [-24.0,24.0]:
		add_bus_intersection_turns(highway,x)

	var branches: Array[Array] = []
	branches.resize(BusBranch.size())
	var road_lanes := {}
	for side in range(district_spines.size()):
		var spine := district_spines[side]
		var spine_lanes := bus_lane_pair(spine,1.1)
		var link := district_links[side]
		var link_lanes := bus_lane_pair(link,1.1)
		var junction := spine.get_point_position(0)
		join_bus_lanes(highway,spine_lanes,Vector3(junction.x,0,4.7))
		add_bus_intersection_turns(highway,junction.x)
		join_bus_lanes(highway,link_lanes,link.get_point_position(0))
		join_bus_lanes(spine_lanes,link_lanes,junction)
		add_bus_turnaround(spine,spine_lanes,1)
		for i in [side,side+2]:
			var access := outer_areas.access_roads[i]
			var lane := bus_lane_pair(access,1.05)
			join_bus_lanes(spine_lanes,lane,access.get_point_position(0))
			if i>=2: join_bus_lanes(link_lanes,lane,access.get_point_position(0))
			add_bus_turnaround(access,lane,1)
			branches[i] = lane
			road_lanes[access] = lane

	var park := outer_areas.park_road
	var park_lanes := bus_lane_pair(park,.91)
	join_bus_lanes(circuit,park_lanes,park.get_point_position(0))
	add_bus_turnaround(park,park_lanes,1)
	branches[BusBranch.MAPLE_LAKE] = park_lanes

	var market := outer_areas.market_road
	var market_lanes := bus_lane_pair(market,.90)
	join_bus_lanes(branches[BusBranch.WESTWOOD],market_lanes,market.get_point_position(0))
	branches[BusBranch.MARKET] = market_lanes
	road_lanes[market] = market_lanes
	for i in range(civic_spur_roads.size()):
		var road := civic_spur_roads[i]
		var lanes := bus_lane_pair(road,.96)
		join_bus_lanes(circuit,lanes,road.get_point_position(0))
		add_bus_turnaround(road,lanes,1)
		branches[BusBranch.CLIFFS+i] = lanes
		road_lanes[road] = lanes
	var links := expansion_roads()
	for link: Array in links: road_lanes[link[0]] = bus_lane_pair(link[0],1.07)
	for link: Array in links:
		var road: Curve3D = link[0]
		var from: Array = highway if link[1] is float else road_lanes[link[1]]
		join_bus_lanes(from,road_lanes[road],road.get_point_position(0))
		if link[2]==outer_areas.expansion.streets.ruins: continue
		if link[2]==null:
			add_bus_turnaround(road,road_lanes[road],1)
		else:
			join_bus_lanes(road_lanes[road],road_lanes[link[2]],road.get_point_position(road.point_count-1))
	add_bus_intersection_turns(highway,WestDistricts.OLD_BRIDGE_X)
	branches[BusBranch.OLD_TOWN] = road_lanes[outer_areas.expansion.streets.old_town]
	branches[BusBranch.QUARRY] = road_lanes[outer_areas.expansion.streets.quarry]
	for offset in [-1.0,-.5,0.0,.5,1.0]:
		box(Vector3(-77.3+offset,.175,-33.4),Vector3(.28,.013,3.97),Color("#e7dec9"))
	for stop in BUS_STOPS:
		var on_main: bool = is_equal_approx(stop.road_z,4.7)
		var branch: int = stop.get("branch",-1)
		var lanes: Array = branches[branch] if branch>=0 else (highway if on_main else circuit)
		var width := 2.2 if on_main else 2.45
		if branch in [BusBranch.MAPLE_LAKE,BusBranch.MARKET]: width = 1.90
		if branch in [BusBranch.CLIFFS,BusBranch.TACKLE,BusBranch.OLD_TOWN,BusBranch.QUARRY]: width = 2.25
		add_bus_stop_route(stop,lanes,width)

func add_bus_intersection_turns(lanes: Array, x: float):
	# Turn through the paved intersection, with the bus staying within the road.
	for side in [0,1]:
		var direction := 1.0 if side==0 else -1.0
		var start := closest_bus_node(lanes[side],Vector3(x-direction*3.0,0,4.7))
		var finish := closest_bus_node(lanes[1-side],Vector3(x-direction*3.0,0,4.7))
		var first := bus_graph.get_point_position(start)
		var last := bus_graph.get_point_position(finish)
		var prior := start
		for i in range(1,8):
			var angle := float(i)*PI/8.0
			var point := first.lerp(last,(1.0-cos(angle))*.5)+Vector3(direction*sin(angle)*2.7,0,0)
			var id := add_bus_point(point)
			bus_graph.connect_points(prior,id,false)
			prior = id
		bus_graph.connect_points(prior,finish,false)

func bus_lane_pair(curve: Curve3D, offset: float, loop: bool = false) -> Array[PackedInt32Array]:
	return [add_bus_lane(curve,1.0,offset,loop),add_bus_lane(curve,-1.0,offset,loop)]

func join_bus_lanes(first: Array, second: Array, junction: Vector3):
	for entry in [first,second]:
		var exit: Array = second if entry==first else first
		for incoming: PackedInt32Array in entry:
			var approach := incoming.find(closest_bus_node(incoming,junction))
			if approach<2: continue
			for outgoing: PackedInt32Array in exit:
				var departure := outgoing.find(closest_bus_node(outgoing,junction))
				if departure>=outgoing.size()-2: continue
				var start := incoming[approach-2]
				var finish := outgoing[departure+2]
				bus_graph.connect_points(start,finish,false)

func add_bus_stop_route(stop: Dictionary, lanes: Array, half_width: float):
	var bay: Vector3 = stop.bay
	var road_z: float = stop.road_z
	var heading := signf(bay.z-road_z)
	var lane: PackedInt32Array = lanes[0]
	var forward := closest_bus_node(lanes[0],bay)
	var backward := closest_bus_node(lanes[1],bay)
	if bus_graph.get_point_position(forward).distance_squared_to(bay)>bus_graph.get_point_position(backward).distance_squared_to(bay):
		lane = lanes[1]
	var arrival := closest_bus_node(lane,Vector3(bay.x-heading*7.0,0,road_z+heading))
	var departure := closest_bus_node(lane,Vector3(bay.x+heading*7.0,0,road_z+heading))
	var turn_in := add_bus_point(Vector3(bay.x-heading*2.9,.18,bay.z))
	var dock := add_bus_point(Vector3(bay.x,.18,bay.z))
	var turn_out := add_bus_point(Vector3(bay.x+heading*2.9,.18,bay.z))
	bus_graph.connect_points(arrival,turn_in,false)
	bus_graph.connect_points(turn_in,dock,false)
	bus_graph.connect_points(dock,turn_out,false)
	bus_graph.connect_points(turn_out,departure,false)
	bus_docks.append(dock)
	bus_pickup_nodes.append(lane[maxi(lane.find(arrival)-14,0)])
	bus_exit_nodes.append(lane[mini(lane.find(departure)+10,lane.size()-1)])
	build_bus_bay(bay,road_z,half_width)
	bus_stop_markers.append(TransitArt.shelter(self,stop))

func add_bus_turnaround(curve: Curve3D, lanes: Array, end: int):
	var length := curve.get_baked_length()
	var center := curve.sample_baked(length if end==1 else 0.0)
	var near := curve.sample_baked(length-1.0 if end==1 else 1.0)
	var outward := (center-near).normalized()
	var incoming: int = lanes[0][-1] if end==1 else lanes[1][-1]
	var outgoing: int = lanes[1][0] if end==1 else lanes[0][0]
	var first := bus_graph.get_point_position(incoming)
	var last := bus_graph.get_point_position(outgoing)
	var turn := box(center+outward*1.84+Vector3(0,.124,0),Vector3(6.52,.10,7.45),Color("#515462"))
	turn.rotation.y = atan2(outward.x,outward.z)
	turn.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	turn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var prior := incoming
	for i in range(1,10):
		var angle := float(i)*PI/10.0
		var point := first.lerp(last,(1.0-cos(angle))*.5)+outward*sin(angle)*2.8
		var node := add_bus_point(point)
		bus_graph.connect_points(prior,node,false)
		prior = node
	bus_graph.connect_points(prior,outgoing,false)

func add_bus_lane(curve: Curve3D, direction: float, offset: float, loop: bool = false) -> PackedInt32Array:
	var nodes := PackedInt32Array()
	var length := curve.get_baked_length()
	var count := ceili(length)
	for i in range(count+1):
		var d := length*float(i)/float(count)
		if direction<0: d = length-d
		var point := curve.sample_baked(d)
		var tangent := (curve.sample_baked(minf(d+.4,length))-curve.sample_baked(maxf(d-.4,0))).normalized()*direction
		point += Vector3(-tangent.z,0,tangent.x)*offset
		point.y = .18
		var id := add_bus_point(point)
		if not nodes.is_empty(): bus_graph.connect_points(nodes[-1],id,false)
		nodes.append(id)
	if loop: bus_graph.connect_points(nodes[-1],nodes[0],false)
	return nodes

func add_bus_point(position: Vector3) -> int:
	var id := bus_graph.get_available_point_id()
	bus_graph.add_point(id,position)
	return id

func closest_bus_node(nodes: PackedInt32Array, point: Vector3) -> int:
	var closest := nodes[0]
	var distance := INF
	for id in nodes:
		var gap := bus_graph.get_point_position(id).distance_squared_to(point)
		if gap<distance:
			closest = id
			distance = gap
	return closest

func build_bus_bay(bay: Vector3, road_z: float, half_width: float):
	var side := signf(bay.z-road_z)
	var edge := road_z+side*(half_width-.10)
	var curb := bay.z+side*.92
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Widen the pavement at its curb without drawing over the travel lanes.
	var y := .19 if half_width>2.2 else .17
	var a := Vector3(bay.x-7.2,y,edge)
	var b := Vector3(bay.x-5.0,y,curb)
	var c := Vector3(bay.x+5.0,y,curb)
	var d := Vector3(bay.x+7.2,y,edge)
	for p in [a,b,c,a,c,d]: surface.add_vertex(p)
	surface.generate_normals()
	var mesh := mesh_at(surface.commit(),Vector3.ZERO,Color("#515462"))
	mesh.material_override.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for x in [-4.25,4.25]:
		box(Vector3(bay.x+x,y+.014,bay.z),Vector3(.10,.015,1.25),Color("#e6c97d"))

func add_road(curve: Curve3D) -> PackedInt32Array:
	var nodes := PackedInt32Array()
	var length := curve.get_baked_length()
	var count := maxi(1,ceili(length))
	var distances := PackedFloat32Array()
	for i in range(count+1):
		distances.append(length*float(i)/count)
	for distance in distances:
		var point := curve.sample_baked(distance)
		point.y = .20
		var id := road_graph.get_available_point_id()
		road_graph.add_point(id,point)
		if not nodes.is_empty(): road_graph.connect_points(nodes[-1],id)
		nodes.append(id)
	return nodes

func closest_road_node(nodes: PackedInt32Array, point: Vector3) -> int:
	var nearest := nodes[0]
	for id in nodes:
		if road_graph.get_point_position(id).distance_squared_to(point)<road_graph.get_point_position(nearest).distance_squared_to(point):
			nearest = id
	return nearest

func connect_roads(a: PackedInt32Array, b: PackedInt32Array, point: Vector3):
	road_graph.connect_points(closest_road_node(a,point),closest_road_node(b,point))

func road_position(point: Vector3) -> Vector3:
	return road_graph.get_point_position(road_graph.get_closest_point(point))

func drive_road_route(vehicle: Node3D, destination: Vector3, delta: float, speed: float) -> bool:
	if vehicle.get_meta("road_destination",Vector3.INF)!=destination:
		var start := road_graph.get_closest_point(vehicle.position)
		var finish := road_graph.get_closest_point(destination)
		vehicle.set_meta("road_points",road_graph.get_point_path(start,finish))
		vehicle.set_meta("road_destination",destination)
		vehicle.set_meta("road_index",0)
	return advance_vehicle_route(vehicle,delta,speed)

func advance_vehicle_route(vehicle: Node3D, delta: float, speed: float) -> bool:
	var points: PackedVector3Array = vehicle.get_meta("road_points")
	var index: int = vehicle.get_meta("road_index")
	var remaining := speed*delta
	while index<points.size() and remaining>0:
		var target := points[index]
		var direction := target-vehicle.position
		var distance := direction.length()
		if distance>.025:
			var heading := atan2(direction.x,direction.z)
			vehicle.rotation.y = lerp_angle(vehicle.rotation.y,heading,minf(delta*9.0,1.0))
		vehicle.position = vehicle.position.move_toward(target,remaining)
		if distance<=remaining:
			remaining -= distance
			index += 1
		else:
			remaining = 0
	vehicle.set_meta("road_index",index)
	return index>=points.size()

func park_road_clearance(p: Vector3) -> bool:
	return p.x < -55 and p.x > -91 and p.z > -24 and p.z < 10

func river_z(x: float) -> float:
	return -27.0+sin(x*.065)*2.0

func bridge_distance(x: float) -> float:
	var distance := INF
	for bridge in BRIDGES: distance = minf(distance,absf(x-bridge))
	return distance

func bridge_lane(p: Vector3, width: float) -> bool:
	return bridge_distance(p.x)<width

func bridge_edge_blocked(previous: Vector3, next: Vector3) -> bool:
	return previous.z>-33 and previous.z<-21 and bridge_lane(previous,3.1) and not bridge_lane(next,2.65) and bridge_distance(next.x)>bridge_distance(previous.x)+.001

func pedestrian_target(p: Vector3, target: Vector3) -> Vector3:
	var north := target.z < -32
	var south := target.z > -22
	if (north and p.z>-32.65) or (south and p.z<-21.35):
		var chosen: float = BRIDGES[0]
		var best := INF
		for bridge in BRIDGES:
			var score := absf(p.x-bridge)+absf(target.x-bridge)
			if p.z>-33 and p.z<-21 and bridge_lane(p,3.1):
				score = absf(p.x-bridge)
			if score<best:
				best = score
				chosen = bridge
		if north:
			if p.z>=-21.55 and absf(p.x-chosen)>.12: return Vector3(chosen,0,-20)
			return Vector3(chosen,0,-33)
		if p.z<=-32.65 and absf(p.x-chosen)>.12: return Vector3(chosen,0,-34)
		return Vector3(chosen,0,-21)
	return target

var hat_cart: Node3D
var hat_buy: Button
var hat_wear: Button
var hat_sign: Label3D
var hat_display: Node3D
var worn_hat: Node3D
var hat_owned: Array[int] = []
var hat_equipped := -1
var hat_offer := 0
var hat_price := 1.0
var hat_names := ["Red baseball cap","Blue beanie","Straw sunhat","Green bucket hat","Black top hat","Purple cap"]
var hat_colors := [Color("#b84e48"),Color("#386b9b"),Color("#d5b478"),Color("#466e50"),Color("#25252d"),Color("#78518c")]
var hat_sites := [Vector3(-72,0,-7),Vector3(23.6,0,63.9),Vector3(-5.5,0,74.2),Vector3(-78,0,-19),Vector3(-67,0,-5),Vector3(24.7,0,66.85)]
var hat_site := -1

func setup_hat_cart(root: Control):
	hat_cart = Node3D.new()
	add_child(hat_cart)
	room_piece(hat_cart,Vector3(0,.65,0),Vector3(2.1,1.1,1.15),Color("#a67c52"))
	room_piece(hat_cart,Vector3(0,1.25,0),Vector3(2.3,.15,1.35),Color("#e7c99a"))
	for x in [-.95,.95]:
		room_piece(hat_cart,Vector3(x,1.95,-.45),Vector3(.1,1.4,.1),Color("#70543c"))
		for z in [-.55,.55]:
			ball(Vector3(x,.3,z),Vector3(.45,.6,.6),Color("#34343a"),hat_cart)
	for i in range(6):
		room_piece(hat_cart,Vector3(-.95+i*.38,2.65,0),Vector3(.38,.13,1.55),Color("#c65b54") if i%2==0 else Color("#f6e6c6"))
	var vendor := Node3D.new()
	hat_cart.add_child(vendor)
	vendor.position = Vector3(0,0,-1.25)
	build_cozy_person(vendor,Color("#82624e"))
	hat_sign = Label3D.new()
	hat_cart.add_child(hat_sign)
	hat_sign.position = Vector3(0,3.15,0)
	hat_sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	hat_sign.font_size = 48
	hat_sign.pixel_size = .012
	hat_buy = Button.new()
	root.add_child(hat_buy)
	hat_buy.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	hat_buy.position += Vector2(-300,-45)
	hat_buy.size = Vector2(276,64)
	hat_buy.pressed.connect(buy_daily_hat)
	hat_buy.hide()
	hat_wear = Button.new()
	root.add_child(hat_wear)
	hat_wear.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	hat_wear.position += Vector2(-230,-165)
	hat_wear.size = Vector2(206,48)
	hat_wear.pressed.connect(cycle_owned_hat)
	hat_wear.hide()
	roll_hat_cart()

func roll_hat_cart():
	if not is_instance_valid(hat_cart): return
	var sites: Array[int] = []
	for i in range(hat_sites.size()):
		if i==hat_site: continue
		var p: Vector3 = hat_sites[i]
		var clear := true
		for rect in world_solids:
			if rect.grow(2.0).has_point(Vector2(p.x,p.z)): clear = false
		if clear: sites.append(i)
	if not sites.is_empty():
		hat_site = sites.pick_random()
		hat_cart.position = hat_sites[hat_site]
	elif hat_site<0:
		hat_cart.hide()
		return
	hat_cart.show()
	var offers: Array[int] = []
	for i in range(hat_names.size()):
		if i!=hat_offer and not hat_owned.has(i): offers.append(i)
	if offers.is_empty():
		for i in range(hat_names.size()):
			if i!=hat_offer: offers.append(i)
	hat_offer = offers.pick_random()
	hat_price = float(randi_range(2,10))*.25
	hat_sign.text = "HAT CART"
	if is_instance_valid(hat_display): hat_display.queue_free()
	hat_display = Node3D.new()
	hat_cart.add_child(hat_display)
	hat_display.position = Vector3(0,1.35,0)
	make_hat(hat_display,hat_offer)

func make_hat(parent: Node3D, kind: int):
	var tint: Color = hat_colors[kind]
	match kind:
		0,5:
			ball(Vector3(0,.14,0),Vector3(.76,.32,.74),tint,parent)
			ball(Vector3(0,.04,.35),Vector3(.65,.08,.55),tint,parent)
		1:
			ball(Vector3(0,.19,0),Vector3(.75,.46,.72),tint,parent)
			ball(Vector3(0,.02,0),Vector3(.79,.13,.76),tint,parent)
		2,3:
			ball(Vector3(0,.03,0),Vector3(1.05 if kind==2 else .92,.09,1.05 if kind==2 else .92),tint,parent)
			ball(Vector3(0,.19,0),Vector3(.65,.36,.65),tint,parent)
		4:
			ball(Vector3(0,.03,0),Vector3(.95,.09,.95),tint,parent)
			room_piece(parent,Vector3(0,.29,0),Vector3(.56,.52,.56),tint)

func update_hat_controls():
	if not is_instance_valid(hat_buy): return
	var near := not inside_mode and not at_home_mode and active_business<0 and not emergency_active and not jailed and not police_escort and hat_cart.visible and alien.position.distance_to(hat_cart.position)<3.2
	hat_buy.visible = near
	if near:
		hat_buy.text = "Owned • "+hat_names[hat_offer] if hat_owned.has(hat_offer) else "%s • $%.2f" % [hat_names[hat_offer],hat_price]
		hat_buy.disabled = hat_owned.has(hat_offer) or recycling_cash<hat_price
	hat_wear.visible = inside_mode and not sleeping_transition and not home_computer_open and alien.position.distance_to(interior_origin+Vector3(2.05,0,-1.05))<1.2 and not hat_owned.is_empty()
	if hat_wear.visible: hat_wear.text = "Hat: "+("None" if hat_equipped<0 else hat_names[hat_equipped])

func buy_daily_hat():
	if not hat_buy.visible or hat_owned.has(hat_offer) or recycling_cash<hat_price: return
	recycling_cash -= hat_price
	hat_owned.append(hat_offer)
	recycle_notice = "Hat purchased! Equip it at your mirror."
	recycle_notice_time = 8

func cycle_owned_hat():
	if not hat_wear.visible: return
	var index := hat_owned.find(hat_equipped)+1
	equip_hat(hat_owned[index] if index<hat_owned.size() else -1)

func equip_hat(style: int):
	if style< -1 or (style>=0 and not hat_owned.has(style)): return
	hat_equipped = style
	if is_instance_valid(worn_hat): worn_hat.queue_free()
	worn_hat = null
	if hat_equipped>=0:
		attach_worn_hat()
	if appearance_menu.visible: appearance_menu.update_hat(hat_equipped)

func attach_worn_hat():
	worn_hat = Node3D.new()
	if player_character:
		player_character.hat_mount.add_child(worn_hat)
	else:
		player_art.head.add_child(worn_hat)
		worn_hat.position = Vector3(-.006,.257,-.018)
	make_hat(worn_hat,hat_equipped)

var wall_map_open := false
var wall_map_close: Button

func setup_wall_map(root: Control):
	room_piece(interior_room,Vector3(0,1.35,-2.39),Vector3(1.55,.95,.07),Color("#79563c"))
	room_piece(interior_room,Vector3(0,1.35,-2.34),Vector3(1.43,.83,.035),Color("#e5d9b5"))
	room_piece(interior_room,Vector3(0,1.48,-2.31),Vector3(1.4,.12,.025),Color("#73aebc"))
	for x in [-.42,.42]:
		room_piece(interior_room,Vector3(x,1.35,-2.29),Vector3(.065,.8,.025),Color("#a39b8a"))
	for y in [1.12,1.65]:
		room_piece(interior_room,Vector3(0,y,-2.29),Vector3(1.4,.055,.025),Color("#a39b8a"))
	wall_map_close = Button.new()
	root.add_child(wall_map_close)
	wall_map_close.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	wall_map_close.position += Vector2(-230,-110)
	wall_map_close.size = Vector2(206,70)
	wall_map_close.text = "Close map"
	wall_map_close.pressed.connect(close_wall_map)
	wall_map_close.hide()

func open_wall_map():
	if wall_map_open or jailed or emergency_active or police_escort or active_business>=0 or escape_pod.crash_time>=0.0: return
	for control in [enter_home_button,recycle_button,pickup_button,yard_buy,hat_buy]: control.hide()
	social.hide_actions()
	wall_map_open = true
	northside.end_date()
	stop_player_input()
	stick_base.hide()
	inside_button.hide()
	interior_room.hide()
	if escape_pod.inside:
		escape_pod.room.hide()
		view_camera.environment = null
	escape_pod.hide_actions()
	if inside_mode or escape_pod.inside: alien.hide()
	hat_wear.hide()
	home_controls.hide()
	apply_home_actions(["","",""])
	reset_camera()
	fit_town_map()
	outer_areas.show_map_names(true)
	bog_town.hide_actions()
	westwood.reset_controls()
	northside.hide_action()
	southside.hide_action()
	alien_status.text = "Town map • Drag or pinch"
	wall_map_close.show()

func fit_town_map():
	camera_focus = Vector3.ZERO
	view_camera.position = map_offset()
	view_camera.look_at(camera_focus)
	view_camera.size = 168.0
	var corners := PackedVector2Array()
	for x in [-TRAFFIC_EDGE-3.0,TRAFFIC_EDGE+3.0]:
		for z in [-GROUND_HALF_DEPTH-13.0,GROUND_HALF_DEPTH+13.0]:
			corners.append(view_camera.unproject_position(Vector3(x,0,z)))
	var bounds := Rect2(corners[0],Vector2.ZERO)
	for corner in corners: bounds = bounds.expand(corner)
	var screen := get_viewport().get_visible_rect().size
	var scale_to_fit := maxf(bounds.size.x/(screen.x*.89),bounds.size.y/(screen.y*.85))
	view_camera.size *= maxf(1.0,scale_to_fit)

func close_wall_map():
	if not wall_map_open: return
	wall_map_open = false
	fingers.clear()
	outer_areas.show_map_names(false)
	wall_map_close.hide()
	stick_base.show()
	if escape_pod.inside:
		escape_pod.room.show()
		alien.show()
		escape_pod.update_view()
	elif inside_mode:
		interior_room.show()
		alien.show()
		update_interior_view()
	else:
		camera_focus = alien.position
		view_camera.size = 17.0
		follow_player(0.0)

const SaveSlots := preload("res://SaveSlots.gd")
var save_slots := SaveSlots.new()
var autosave_enabled := true
var save_ready := false
var save_defaults := {}
const SAVE_FIELDS := ["day","day_time","recycling_cash","collected_litter","crate_goods","fishing_pole","fishing_bait","fish_catch","wet_boots","hat_owned","hat_equipped","appearance_preset","disguise_indices","eye_color_index","shoe_color_index","bed_index","rug_index","canvas_index","postal_delivered","rain_today","hat_site","hat_offer","hat_price",
	"crate_stock_cost_cents",

	"eastbank_trade_day",
	"westwood_cache_day","westwood_cache_mask","jail_release_day","jail_losses","jail_cellmate","jail_escape_ready",
	"wet_tires","peanut_butter_bait","southside_swap_day","discovered_bus_stops"]

func capture_progress() -> Dictionary:
	pda.observe_balance(cash_cents()+bank_cents)
	var progress := {"town_social":social.snapshot(),"alien_technology":technology.snapshot(),"shop_life":shop_life.snapshot(),"lot_level":lot.level,"lot_fixtures":lot.fixtures,
		"bank_cents":bank_cents,"house_owned":house_owned.keys(),"house_installed":house_installed.duplicate(),
		"weekly_market":weekly_market.snapshot(),"plaza_merchant":plaza_merchant.snapshot(),"pda":pda.snapshot(),
		"town_economy":town_economy.snapshot(),
		"southside_job_day":southside.job_day,"southside_job_stage":southside.job_stage,
		"starter_home":starter_home,"inside_escape_pod":escape_pod.inside or escape_pod.crash_time>=0.0,
		"house_co_intro":house_co_owner.introduction,"pod_storage":escape_pod.snapshot(),
		"quarry_mine":{"mine_day":quarry_mine.mine_day,"ore_mask":quarry_mine.ore_mask}}
	for field in SAVE_FIELDS:
		progress[field] = get(field)
	progress.position = alien_home if inside_mode or at_home_mode or active_business>=0 or emergency_active or police_escort or jailed else alien.position
	if forced_player_motion():
		progress.position.y = ground_height(progress.position)
	if progress.inside_escape_pod: progress.position = EscapePod.EXIT
	if active_business==ShopLife.Venue.MOTEL:
		progress.position = business_doors[active_business]+Vector3(0,0,1.8)
	if active_business in WestwoodMarket.DEPARTMENTS: progress.position = WestwoodMarket.EXIT_AT
	if active_business==QUARRY_MINE: progress.position = WestDistricts.MINE_EXIT
	if water.in_current(): progress.position = water.river_save_position(alien.position)
	progress.land_layout = 6
	if bus_state in [BusState.BOARDING,BusState.RIDING]:
		progress.position = BUS_STOPS[bus_departure].shelter
	return progress.duplicate(true)

func save_progress(autosave: bool = false, slot: int = -1) -> bool:
	if not save_ready or lan_coop.controls_game(): return false
	if not autosave and slot not in range(SaveSlots.FIRST_MANUAL,SaveSlots.COUNT): return false
	return save_slots.write(SaveSlots.AUTOSAVE if autosave else slot,capture_progress(),valid_saved_progress)

func valid_saved_progress(progress: Variant) -> bool:
	if not progress is Dictionary or not progress.get("day") is int or progress.day < 1:
		return false
	var position: Variant = progress.get("position", alien_home)
	if not position is Vector3 or not position.is_finite():
		return false
	for field in SAVE_FIELDS:
		var default_value: Variant = save_defaults[field]
		var value: Variant = progress.get(field, default_value)
		if typeof(value) != typeof(default_value):
			return false
		if value is float and not is_finite(value):
			return false
		if value is Array:
			if field not in ["hat_owned","fish_catch"] and value.size() != default_value.size():
				return false
			for entry in value:
				if not entry is int or entry < 0:
					return false
				if field == "hat_owned" and entry >= hat_names.size():
					return false
				if field == "fish_catch" and not FishingCatch.valid_fish(entry):
					return false
	var stop_mask: int = progress.get("discovered_bus_stops",STARTER_BUS_STOPS)
	if stop_mask<0 or stop_mask>=(1<<BUS_STOPS.size()): return false
	if not progress.get("starter_home",true) is bool or not progress.get("inside_escape_pod",false) is bool: return false
	if not escape_pod.valid_storage(progress.get("pod_storage",{})): return false
	var introduction: Variant = progress.get("house_co_intro",0)
	if not introduction is int or introduction not in HouseCoOwner.Introduction.values(): return false
	if not progress.get("starter_home",true):
		if progress.get("lot_level",0)!=0 or progress.get("lot_fixtures",0)!=0: return false
	if not social.valid_snapshot(progress.get("town_social",{}),progress.day) or not valid_house_account(progress): return false
	if not technology.valid_snapshot(progress.get("alien_technology",{}),progress.day): return false
	var mine_progress: Variant = progress.get("quarry_mine",{})
	if not mine_progress is Dictionary or not quarry_mine.valid_snapshot(mine_progress,progress.day): return false
	if not town_economy.valid_snapshot(progress.get("town_economy",{}),progress.day): return false
	if not weekly_market.valid_snapshot(progress.get("weekly_market",{}),progress.day): return false
	if not plaza_merchant.valid_snapshot(progress.get("plaza_merchant",{}),progress.day): return false
	if not pda.valid_snapshot(progress.get("pda",{})): return false
	if not shop_life.valid_snapshot(progress.get("shop_life",{}),progress.day): return false
	for field in ["lot_level","lot_fixtures"]:
		var value: Variant = progress.get(field,0)
		if not value is int or value<0 or value>3: return false
	if progress.get("appearance_preset",0) not in range(AppearanceMenu.PRESETS.size()): return false
	var old_colors: Array = progress.get("disguise_indices",save_defaults.disguise_indices)
	for i in range(old_colors.size()):
		if old_colors[i]>=AppearanceMenu.COLORS[i].size(): return false
	if progress.get("eye_color_index",0) not in range(AppearanceMenu.COLORS[3].size()): return false
	if progress.get("shoe_color_index",0) not in range(AppearanceMenu.COLORS[4].size()): return false
	if not progress.has("fish_catch") and progress.has("fish_counts"):
		var old_fish: Variant = progress.fish_counts
		if not old_fish is Array or old_fish.size()!=FishingCatch.LEGACY_SPECIES_COUNT: return false
		for quantity in old_fish:
			if not quantity is int or quantity<0: return false
	if progress.get("wet_boots",0)<0 or progress.get("fishing_bait",0)<0: return false
	if progress.get("wet_tires",0)<0 or progress.get("peanut_butter_bait",0)<0: return false
	if progress.get("southside_swap_day",0)<0 or progress.get("southside_swap_day",0)>progress.day: return false
	var job_day: Variant = progress.get("southside_job_day",0)
	var job_stage: Variant = progress.get("southside_job_stage",0)
	if not job_day is int or job_day<0 or job_day>progress.day: return false
	if not job_stage is int or job_stage<0 or job_stage>=Southside.Job.size(): return false
	if progress.get("eastbank_trade_day",0)<0: return false
	if progress.get("westwood_cache_day",0)<0: return false
	if progress.get("westwood_cache_mask",0) not in range(Westwood.CACHE_MASK+1): return false
	var old_sentence: Variant = progress.get("westwood_jail_day",0)
	if not old_sentence is int or old_sentence not in [0,progress.day+1]: return false
	var release_day: int = progress.get("jail_release_day",0)
	if release_day not in [0,progress.day+1]: return false
	var losses: int = progress.get("jail_losses",0)
	if losses<0 or losses>JailRoom.MAX_LOSSES: return false
	var inmate: int = progress.get("jail_cellmate",-1)
	if release_day>0 and (inmate<0 or inmate>=JailRoom.CELL_NAMES.size()): return false
	if losses==JailRoom.MAX_LOSSES and progress.get("jail_escape_ready",false): return false
	for field in ["bed_index", "rug_index", "canvas_index"]:
		if progress.get(field, 0) < 0 or progress.get(field, 0) >= interior_palette.size():
			return false
	var offer_index: int = progress.get("hat_offer", 0)
	return offer_index >= 0 and offer_index < hat_names.size()

var load_menu: Control

func setup_options_menu(root: Control):
	options_file.load(OPTIONS_PATH)
	autosave_enabled = bool(options_file.get_value("options","sleep_autosave",true))
	set_joystick_size(clampi(int(options_file.get_value("options","joystick_size",1)),0,STICK_SIZES.size()-1))
	set_master_volume(clampf(float(options_file.get_value("options","master_volume",1.0)),0.0,1.0))
	options_menu = OptionsMenu.new()
	root.add_child(options_menu)
	options_menu.build()
	options_menu.closed.connect(options_menu.hide)
	options_menu.joystick_size_changed.connect(func(index: int):
		set_joystick_size(index)
		write_option("joystick_size",index))
	options_menu.autosave_changed.connect(func(enabled: bool):
		autosave_enabled = enabled
		write_option("sleep_autosave",enabled))
	options_menu.volume_changed.connect(func(value: float):
		set_master_volume(value)
		write_option("master_volume",value))

func show_options():
	stop_player_input()
	settings_panel.hide()
	bus_picker.hide()
	appearance_menu.hide()
	options_menu.open(stick_size_index,autosave_enabled,db_to_linear(AudioServer.get_bus_volume_db(0)))

func set_joystick_size(index: int):
	stick_size_index = index
	var factor: float = STICK_SIZES[index]
	var diameter := 150.0*factor
	stick_base.offset_left = 24.0
	stick_base.offset_right = 24.0+diameter
	stick_base.offset_top = -30.0-diameter
	stick_base.offset_bottom = -30.0
	stick_knob.size = Vector2(60,60)*factor
	stick_ring.set_corner_radius_all(ceili(diameter/2.0))
	stick_thumb.set_corner_radius_all(ceili(stick_knob.size.x/2.0))
	stop_player_input()

func set_master_volume(value: float):
	AudioServer.set_bus_volume_db(0,linear_to_db(maxf(value,.0001)))

func write_option(key: String, value: Variant):
	options_file.set_value("options",key,value)
	options_file.save(OPTIONS_PATH)

func setup_load_menu(root: Control):
	load_menu = preload("res://SaveMenu.gd").new()
	root.add_child(load_menu)
	load_menu.build()
	load_menu.closed.connect(load_menu.hide)
	load_menu.load_requested.connect(apply_save_menu_choice)
	load_menu.save_requested.connect(apply_manual_save)
	load_menu.new_game_requested.connect(start_new_game)

func show_load_history():
	open_save_menu(false)

func show_manual_save():
	open_save_menu(true)

func open_save_menu(writing: bool):
	stop_player_input()
	bus_picker.hide()
	appearance_menu.hide()
	settings_panel.hide()
	social.hide_actions()
	load_menu.open_saves(save_slots.read(valid_saved_progress),writing)

func apply_manual_save(slot: int):
	if save_progress(false,slot):
		load_menu.hide()
		recycle_notice = "Saved to slot %d" % (slot+1)
		recycle_notice_time = 4.0
		refresh_recycling_hud()
	else:
		load_menu.save_failed()

func apply_save_menu_choice(progress: Dictionary):
	load_menu.hide()
	reset_for_load()
	restore_progress(progress)
	spawn_litter()

func start_new_game():
	apply_save_menu_choice(save_defaults)
	recycle_notice_time = 0.0
	escape_pod.start_crash()

func load_progress() -> bool:
	var latest := save_slots.newest(save_slots.read(valid_saved_progress))
	if latest.is_empty(): return false
	restore_progress(latest.progress)
	return true

# Leave active gameplay modes without replacing the neighborhood scene.
func reset_for_load():
	escape_pod.reset()
	technology.close_panel()
	close_shop_computer()
	social.close_scene()
	cancel_bus_trip()
	if wall_map_open: close_wall_map()
	if active_business >= 0: leave_business_room()
	if inside_mode: close_interior()
	at_home_mode = false
	if sleeping_transition and sleep_room==SleepRoom.HOME: lot.show_bed_canopy(true)
	sleeping_transition = false
	if player_character: player_character.resting = false
	cliff_fall_elapsed = -1.0
	water.reset()
	emergency_active = false
	ambulance_loaded = false
	traffic_impact.reset()
	cemetery.reset()
	police_escort = false
	clear_jail_sentence()
	recovery_time = 0.0
	ranger_recovered = false
	forest.reset()
	bog_town.reset()
	westwood.reset_controls()
	southside.reset()
	mafia_chasing = false
	mafia_loiter = 0.0
	danger_cooldown = 0.0
	close_fishing()
	police_cooldown = 0.0
	end_police_contact()
	park_ambulance()
	if is_instance_valid(escort_vehicle): escort_vehicle.queue_free()
	community_event_day = -1
	dock_day = -1
	for item_node in litter:
		item_node.queue_free()
	litter.clear()
	nearest_litter = null
	for control in [inside_button, home_controls, sleep_overlay, yard_buy, pickup_button]:
		control.hide()
	apply_home_actions(["", "", ""])
	alien.rotation = Vector3.ZERO
	alien.show()
	stick_base.show()
	view_camera.size = 17
	door_delay = 1.0

func restore_progress(progress: Dictionary):
	var values := save_defaults.duplicate(true)
	values.merge(progress.duplicate(true), true)
	for field in SAVE_FIELDS:
		if field == "hat_owned":
			hat_owned.assign(values[field])
		else:
			set(field, values[field])
	discovered_bus_stops |= STARTER_BUS_STOPS
	starter_home = progress.get("starter_home",true)
	escape_pod.restore(progress.get("pod_storage",{}))
	var introduction: int = progress.get("house_co_intro",HouseCoOwner.Introduction.NONE)
	if introduction==HouseCoOwner.Introduction.NONE and not starter_home and progress.get("inside_escape_pod",false):
		introduction = HouseCoOwner.Introduction.WAITING
	house_co_owner.restore(introduction)
	social.restore(progress.get("town_social",{}))
	var mine_progress: Dictionary = progress.get("quarry_mine",{})
	quarry_mine.mine_day = mine_progress.get("mine_day",0)
	quarry_mine.ore_mask = mine_progress.get("ore_mask",0)
	for i in range(4,6):
		add_crate_stock(i-3,collected_litter[i],0.0)
		collected_litter[i] = 0
	town_economy.restore(progress.get("town_economy",{}))
	weekly_market.restore(progress.get("weekly_market",{}))
	plaza_merchant.restore(progress.get("plaza_merchant",{}))
	technology.restore(progress.get("alien_technology",{}))
	shop_life.restore(progress.get("shop_life",{}))
	southside.job_day = progress.get("southside_job_day",0)
	southside.job_stage = progress.get("southside_job_stage",Southside.Job.OFFER)
	southside.refresh_job()
	restore_house_account(progress)
	pda.restore(progress.get("pda",{}),progress.get("weekly_market",{}))
	lot.restore(progress.get("lot_level",0),progress.get("lot_fixtures",0))
	westwood.refresh_cache()
	northside.reset()
	if not progress.has("fish_catch") and progress.has("fish_counts"):
		for kind in range(FishingCatch.LEGACY_SPECIES_COUNT):
			for count in range(progress.fish_counts[kind]):
				fish_catch.append(FishingCatch.from_legacy(kind))
	paint_interior()
	if player_character and player_character.get_meta("preset_index",-1)!=appearance_preset:
		replace_player_character(appearance_preset)
	paint_player_appearance()
	if is_instance_valid(worn_hat): worn_hat.queue_free()
	worn_hat = null
	if hat_equipped>=0 and hat_equipped<hat_names.size() and hat_owned.has(hat_equipped):
		attach_worn_hat()
	if hat_site>=0 and hat_site<hat_sites.size():
		hat_cart.position = hat_sites[hat_site]
		hat_cart.show()
		if is_instance_valid(hat_display): hat_display.queue_free()
		hat_display = Node3D.new()
		hat_cart.add_child(hat_display)
		hat_display.position = Vector3(0,1.35,0)
		make_hat(hat_display,hat_offer)
	else:
		hat_cart.hide()
	var position: Vector3 = values.position
	var land_layout := int(progress.get("land_layout",0))
	if land_layout==0: position = OuterAreas.relocate_old_position(position)
	elif land_layout==1: position = OuterAreas.relocate_previous_layout(position)
	if land_layout<3 and Westwood.PREVIOUS_PROPERTY.has_point(Vector2(position.x,position.z)):
		position = Westwood.FRONT_GATE+Vector3(0,0,6)
	if position.z<=NorthsideCliffs.DROP_LINE and absf(position.x)<55.0:
		position.z = NorthsideCliffs.DROP_LINE+2.0
	if not progress.has("westwood_cache_day") and Westwood.inside(position):
		position = Westwood.FRONT_GATE+Vector3(0,0,3.4)
	var home_bounds := lot.footprint()
	if not starter_home and position.distance_to(EscapePod.HOLE)<1.5: position = EscapePod.EXIT
	if starter_home and home_bounds.grow(.15).has_point(Vector2(position.x,position.z)):
		position = Vector3(home_bounds.get_center().x,0,home_bounds.end.y+1.25)
	if OuterAreas.in_district_water(position):
		position = OuterAreas.PARK_DESK if OuterAreas.ellipse_contains(position,OuterAreas.LAKE) else Vector3(138,0,-90)
	elif water.river_entry(position):
		position = water.river_save_position(position)
	if OuterAreas.area_at(position)==1 and world_blocked(position,Vector3(-1000,0,-1000)):
		position = nearest_clear_bog_position(position)
	if NorthsideCliffs.AREA.has_point(Vector2(position.x,position.z)):
		position = NorthsideCliffs.on_ground(position)
	var expansion_area := WestDistricts.area_index(position)
	if expansion_area>=0 and land_layout<4:
		if world_blocked(position,Vector3.INF) or WestDistricts.in_quarry_cut(position):
			position = [Vector3(-197,0,-60),Vector3(-116,0,-140),WestDistricts.GRAVE_GATE,WestDistricts.QUARRY_GATE][expansion_area]
	if CommunityPlaza.AREA.has_point(Vector2(position.x,position.z)) and world_blocked(position,Vector3.INF):
		var clear_plaza := clear_item_position(position)
		position = clear_plaza if clear_plaza.is_finite() else Vector3(4,0,67.8)
	if land_layout<5 and world_blocked(position,Vector3.INF):
		if WestwoodMarket.AREA.has_point(Vector2(position.x,position.z)):
			position = WestwoodMarket.EXIT_AT
		elif expansion_area==3:
			position = WestDistricts.QUARRY_GATE
		elif expansion_area in [0,1]:
			var clear_district := clear_item_position(position)
			position = clear_district if clear_district.is_finite() else [WestDistricts.HISTORY_DESK,Vector3(-116,0,-138)][expansion_area]
	if land_layout<6 and expansion_area==2 and world_blocked(position,Vector3.INF):
		var clear_graves := clear_item_position(position)
		position = clear_graves if clear_graves.is_finite() else WestDistricts.GRAVE_GATE-Vector3(0,0,2)
	if WestDistricts.in_quarry_cut(position): position.y = ground_height(position)
	if OuterAreas.is_forest(position) and world_blocked(position,Vector3.INF):
		var clearing := clear_item_position(position)
		position = clearing if clearing.is_finite() else OuterAreas.FOREST_RECOVERY
	teleport_player(position)
	reset_civilian_routes()
	social.seed_offers()
	social.place_intro()
	if progress.get("westwood_jail_day",0)>day and not progress.has("jail_release_day"):
		book_into_jail()
	elif jail_release_day>day:
		enter_jail_room()
	elif progress.get("inside_escape_pod",false):
		escape_pod.enter()
	else:
		follow_player(0.0)
	collision_cooldown = 10
	postal_step = 0
	if is_instance_valid(postal_worker):
		postal_worker.position = postal_path[0]
		postal_worker.hide()
	reset_sanitation()
	roll_shop_moods()
	rain_mesh.visible = rain_today
	refresh_day_hud()
	update_daylight()
	recycle_notice = "Saved game loaded"
	recycle_notice_time = 5

func nearest_clear_bog_position(position: Vector3) -> Vector3:
	for distance in [1.0,2.5,4.0,5.5,7.0]:
		for i in range(12):
			var angle := TAU*i/12
			var spot := position+Vector3(cos(angle)*distance,0,sin(angle)*distance)
			if absf(spot.x)>MAP_HALF_WIDTH or absf(spot.z)>MAP_HALF_DEPTH: continue
			if not world_blocked(spot,Vector3(-1000,0,-1000)) and not OuterAreas.in_bog_water(spot):
				return spot
	return Vector3(138,0,-90)

func _exit_tree():
	if not wildlife_loading.is_empty():
		# Release a resource request when the window closes during background loading.
		ResourceLoader.load_threaded_get(wildlife_loading)
		wildlife_loading = ""

func _notification(what: int):
	if what==NOTIFICATION_WM_CLOSE_REQUEST:
		save_ready = false
	elif what==NOTIFICATION_APPLICATION_FOCUS_OUT and is_instance_valid(stick_knob):
		stop_player_input()
