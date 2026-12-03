extends RefCounted

const Menu := preload("res://MenuCard.gd")
const Market := preload("res://WestwoodMarket.gd")
const TITLE := "Ellis"
const ARRIVAL := [Vector3(-4.6,0,-5.8),Vector3(-4.45,0,-11.25),Vector3(-4.08,0,-13.52)]
const DIRECTIONS := "House Co is next to the bank in Westwood Market. Take the town bus to Westwood Estates, then follow the road east."
enum Introduction { NONE, WAITING, INVITED }

var world: Node3D
var person: Node3D
var shop_room: Node3D
var counter_position: Vector3
var callout: Label3D
var panel: Menu
var greeting: Label
var introduction := Introduction.NONE
var arrival_index := 0
var leaving := false

func setup(game: Node3D, root: Control, clerk: Node3D):
	world = game
	person = clerk
	shop_room = person.get_parent()
	counter_position = person.position
	callout = Label3D.new()
	person.add_child(callout)
	callout.position.y = 2.2
	callout.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	callout.pixel_size = .012
	callout.font_size = 38
	callout.text = "Anyone down there?"
	callout.hide()
	panel = Menu.new()
	root.add_child(panel)
	var body := panel.build_card("Ellis · House Co",Vector2(520,0))
	panel.z_index = 33
	panel.closed.connect(close_greeting)
	greeting = Label.new()
	greeting.custom_minimum_size.x = 490
	greeting.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	greeting.add_theme_font_size_override("font_size",19)
	body.add_child(greeting)
	panel.button(body,"I’ll come by").pressed.connect(close_greeting)
	panel.button(body,"Show House Co on the map").pressed.connect(show_market_map)
	panel.hide()

func prepare_crash():
	return_to_shop()
	introduction = Introduction.WAITING
	arrival_index = 0
	leaving = false

func run_to_crater(delta: float) -> bool:
	if person.get_parent()!=world:
		person.reparent(world,false)
		person.position = ARRIVAL[0]
		person.rotation.z = 0
		arrival_index = 1
	world.clock += delta
	if world.walk_crate_customer(person,ARRIVAL[arrival_index],delta,5.8):
		person.position = ARRIVAL[arrival_index]
		arrival_index += 1
		if arrival_index==ARRIVAL.size():
			return true
	return false

func wait_at_crater():
	if person.get_parent()!=world: person.reparent(world,false)
	person.position = ARRIVAL[-1]
	person.rotation.y = PI/2
	callout.show()

func greet_at_crater():
	if introduction!=Introduction.WAITING or person.get_parent()!=world: return
	var direction: Vector3 = world.alien.position-person.position
	person.rotation.y = atan2(direction.x,direction.z)
	callout.hide()
	greeting.text = "I’m Ellis. I own House Co. Saw that ship go down, and I just saw you climb out. Your secret stays with me. A customer who sticks around is worth more than a story.\n\nCome by for a free tent and computer. " + DIRECTIONS
	world.stop_player_input()
	world.stick_base.hide()
	world.settings_panel.hide()
	world.social.hide_actions()
	world.escape_pod.hide_actions()
	panel.show()

func update_outside(delta: float):
	if person.get_parent()!=world or panel.visible: return
	if introduction==Introduction.WAITING and world.alien.position.distance_to(person.position)<3.0 and world.technology.outdoor_safe():
		greet_at_crater()
	elif leaving and world.walk_crate_customer(person,ARRIVAL[arrival_index],delta,3.65):
		arrival_index -= 1
		if arrival_index<0: return_to_shop()

func close_greeting():
	if not panel.visible: return
	panel.hide()
	introduction = Introduction.INVITED
	world.stick_base.show()
	world.stop_player_input()
	world.recycle_notice = "Starter tent and computer • House Co at Westwood Market"
	world.recycle_notice_time = 9.0
	world.refresh_recycling_hud()
	if person.get_parent()==world:
		leaving = true
		arrival_index = ARRIVAL.size()-2

func show_market_map():
	close_greeting()
	world.open_wall_map()
	if not world.wall_map_open: return
	world.camera_focus = Market.KIOSKS[1]
	world.view_camera.position = world.camera_focus+world.map_offset()
	world.view_camera.look_at(world.camera_focus)
	world.view_camera.size = 86.0

func return_to_shop():
	leaving = false
	callout.hide()
	if person.get_parent()!=shop_room:
		person.reparent(shop_room,false)
	person.position = counter_position
	person.rotation = Vector3.ZERO
	person.get_node("LeftLeg").rotation.x = 0
	person.get_node("RightLeg").rotation.x = 0
	world.sync_cozy_arms(person)

func restore(saved: int):
	panel.hide()
	introduction = saved
	return_to_shop()
	if introduction==Introduction.WAITING: wait_at_crater()
