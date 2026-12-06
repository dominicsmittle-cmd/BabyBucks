extends RefCounted

const Motion := preload("res://ResidentMotion.gd")
const Menu := preload("res://MenuCard.gd")
const Owner := preload("res://HouseCoOwner.gd")

enum Venue {
	GAS, LAUNDRY, HOSPITAL, WORKSHOP, MOTEL, POLICE, RECYCLER, COMMUNITY,
	TACKLE, BOG, SHOE_STORE, OUTFITTER, RETIRED_BANK, HOUSE_CO, CONVENIENCE, POST, FLEA, FIRE,
	BACKLOT, NO_REFUNDS, LOST_PROPERTY, RETURN_DEPOT
}
const SHOE_TIERS := 4
const GOODS := [
	[["Travel coffee",120,"snack"]],
	[],
	[["First-aid pouch",350,"pouch"],["Recovery information",0,"recovery"]],
	[["Bundle of 3 scrap metal",130,"scrap"]],
	[["Rent a room until morning",650,"room"],["Lobby snack",140,"snack"]],
	[["Read patrol board",0,"patrol"]],
	[["Sell bag of recycling",0,"recycle"],["Bundle of 3 cardboard",45,"cardboard"]],
	[],
	[["Tin of 5 bait",210,"bait"]],
	[["Bog kit · 2 peanut butter balls + 1 bait",185,"bog_bait"]],
	[["Canvas Walkers · +10%",10000,"shoe_1"],["Street Comets · +20%",25000,"shoe_2"],
		["Cloudliners · +30%",50000,"shoe_3"],["Pace Pros · +40%",90000,"shoe_4"]],
	[["Trail boots",625,"boots"],["Straw sunhat",250,"hat_2"],["Green bucket hat",275,"hat_3"]],
	[],
	[["Browse House Co catalog",0,"catalog"]],
	[["Trail mix",100,"snack"]],
	[],[],
	[["Read rescue board",0,"rescue"]],
	[["Salvaged metal · 3 pieces",110,"scrap"],["Flattened boxes · 3 pieces",40,"cardboard"]],
	[],
	[["Replacement first-aid pouch",275,"pouch"]],
	[["Dispatch coffee",95,"snack"]],
]

var world: Node3D
var clerks := {}
var kit := false
var trail_boots := false
var speed_shoe_tier := 0
var snack_expiry := 0.0
var active := -1
var counter_button: Button
var panel: Menu
var description: Label
var choices: VBoxContainer

func setup(game: Node3D, root: Control):
	world = game
	counter_button = Button.new()
	root.add_child(counter_button)
	counter_button.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	counter_button.offset_left = -145
	counter_button.offset_right = 145
	counter_button.offset_top = -77
	counter_button.offset_bottom = -23
	counter_button.pressed.connect(open_counter)
	counter_button.hide()
	panel = Menu.new()
	root.add_child(panel)
	var body := panel.build_card("Counter",Vector2(525,0))
	panel.z_index = 32
	panel.closed.connect(close_menu)
	description = Label.new()
	description.custom_minimum_size.x = 480
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.add_theme_font_size_override("font_size",19)
	body.add_child(description)
	choices = VBoxContainer.new()
	choices.add_theme_constant_override("separation",7)
	body.add_child(choices)
	panel.hide()

func add_clerk(index: int, who: Node3D):
	clerks[index] = who

func decorate_new_room(index: int, room: Node3D):
	var tint: Color = [Color("#ad8157"),Color("#6c895d"),Color("#7194a9"),Color("#a98058"),Color("#a65e4e"),
		Color("#78666b"),Color("#7e6f90"),Color("#79806a"),Color("#a08465")][index-Venue.HOUSE_CO]
	world.room_piece(room,Vector3(0,.53,-2.06),Vector3(4.25,1.05,1.02),tint)
	world.room_piece(room,Vector3(0,1.08,-2.06),Vector3(4.38,.11,1.16),tint.lightened(.26))
	world.room_piece(room,Vector3(0,1.28,-2.1),Vector3(.52,.30,.21),Color("#52615d"))
	for x in [-3.56,3.56]:
		for level in range(2):
			var z := -2.72+level*1.88
			world.room_piece(room,Vector3(x,.50,z),Vector3(1.18,.90,.71),tint.darkened(.23))
			world.room_piece(room,Vector3(x,.965,z),Vector3(1.24,.12,.76),tint.lightened(.16))
			for j in [-1,0,1]:
				var y := .18+absf(j)*.11
				world.room_piece(room,Vector3(x+j*.3,1.02+y*.5,z),Vector3(.25,y,.41),[Color("#d5bd90"),Color("#b68862"),Color("#71948b")][j+1])
	var who := Node3D.new()
	room.add_child(who)
	who.position = Vector3(.75,0,-3.23)
	var rng := RandomNumberGenerator.new()
	rng.seed = 6718+index*391
	var staff: String = {Venue.HOUSE_CO:"ellis",Venue.FIRE:"fire",Venue.FLEA:"market",Venue.POST:"postal"}.get(index,"worker")
	world.build_cozy_person(who,tint,rng,staff,0 if index==Venue.FIRE else -1)
	if index==Venue.FIRE:
		var firefighter := Node3D.new()
		room.add_child(firefighter)
		firefighter.position = Vector3(-2.65,0,-2.35)
		world.build_cozy_person(firefighter,tint,rng,"fire",1)
	if index==Venue.HOUSE_CO and not who.has_meta("gobkit_model"):
		world.ball(Vector3(0,1.59,0),Vector3(.75,.12,.71),Color("#504545"),who)
		world.ball(Vector3(0,1.68,-.03),Vector3(.59,.25,.58),Color("#74625c"),who)
		world.room_piece(who,Vector3(.22,1.01,.30),Vector3(.16,.13,.04),Color("#e1c48b"))
	add_clerk(index,who)
	world.fishing_shop_sign(room,world.business_names[index].to_upper(),Vector3(0,2.2,-3.79))

func enter(index: int):
	leave()
	active = index

func leave():
	var clerk: Node3D = clerks.get(active)
	if is_instance_valid(clerk):
		Motion.set_pose(clerk,Motion.Pose.IDLE)
		world.sync_cozy_arms(clerk)
		Motion.animate_mesh(clerk,world.clock,0.0)
	active = -1
	if is_instance_valid(panel):
		close_menu()
		counter_button.hide()

func near_counter() -> bool:
	if active<0 or active!=world.active_business: return false
	var point: Vector3 = world.business_rooms[active].global_position+Vector3(0,0,-.52)
	return world.alien.position.distance_to(point)<2.4

func indoors_update():
	var clerk: Node3D = clerks.get(active)
	if is_instance_valid(clerk):
		var pose := Motion.Pose.TALK if panel.visible else (Motion.Pose.LISTEN if near_counter() else Motion.Pose.WORK)
		Motion.set_pose(clerk,pose)
		world.sync_cozy_arms(clerk)
		Motion.animate_mesh(clerk,world.clock,1.0)
	counter_button.visible = near_counter() and (world.Southside.venue_site(active)>=0 or not GOODS[active].is_empty()) \
		and not panel.visible and not world.home_computer_open
	counter_button.text = "Browse House Co catalog" if active==Venue.HOUSE_CO else "Use counter"

func activate_menu(message: String):
	var clerk: Node3D = clerks.get(active)
	if is_instance_valid(clerk):
		Motion.set_pose(clerk,Motion.Pose.TALK)
		world.sync_cozy_arms(clerk)
		Motion.animate_mesh(clerk,world.clock,1.0)
	for button in choices.get_children():
		choices.remove_child(button)
		button.queue_free()
	panel.heading.text = world.business_names[active]
	description.text = message
	world.stop_player_input()
	world.stick_base.hide()
	world.settings_panel.hide()
	world.fishing_hud.hide()
	counter_button.hide()
	panel.show()

func add_choice(words: String, callback: Callable, disabled: bool = false):
	var button := panel.button(choices,words)
	button.add_theme_font_size_override("font_size",18)
	button.pressed.connect(callback)
	button.disabled = disabled

func open_counter():
	if not counter_button.visible or not near_counter(): return
	if active==Venue.HOUSE_CO:
		world.open_business_catalog()
	else:
		show_catalog()

func close_menu():
	if not panel.visible: return
	panel.hide()
	world.stop_player_input()
	if not world.home_computer_open: world.stick_base.show()

func counter_open() -> bool:
	return panel.visible and near_counter()

func show_catalog(message: String = ""):
	if not near_counter(): return
	var funds := "Cash $%.2f" % (world.cash_cents()/100.0)
	activate_menu(funds if message.is_empty() else message+"\n"+funds)
	for row in (GOODS[active] if active<GOODS.size() else []):
		var title: String = row[0]
		var effect: String = row[2]
		var cost := price_at_counter(effect,row[1])
		var label := title if cost==0 else "%s · $%.2f" % [title,cost/100.0]
		if effect.begins_with("hat_") and cost==0: label = "Equip "+title
		add_choice(label,buy.bind(effect,row[1]),not available(effect) or world.cash_cents()<cost)
	if active==Venue.OUTFITTER: add_choice("Outfits",show_outfits)
	if world.Southside.venue_site(active)>=0: world.southside.counters(active,self)

func show_outfits():
	if not counter_open() or active!=Venue.OUTFITTER: return
	var ledger = world.town_economy
	activate_menu("Cash $%.2f\nPurchased outfits are also available in your PDA wardrobe." % (world.cash_cents()/100.0))
	for index in range(ledger.RETAIL_OUTFITS):
		var item: Array = ledger.OUTFITS[index]
		var owned: bool = ledger.outfits&(1<<index)!=0
		var label := "Equip "+str(item[0]) if owned else "%s • $%.2f" % [item[0],item[1]/100.0]
		add_choice(label,buy_outfit.bind(index),ledger.outfit==index or (not owned and world.cash_cents()<item[1]))
	add_choice("Back",show_catalog)

func buy_outfit(index: int):
	if not counter_open() or active!=Venue.OUTFITTER: return
	var ledger = world.town_economy
	if index not in range(ledger.RETAIL_OUTFITS): return
	if ledger.outfits&(1<<index)==0:
		if not ledger.spend(ledger.OUTFITS[index][1]): return
		ledger.outfits |= 1<<index
	ledger.equip(index)
	show_outfits()

func available(effect: String) -> bool:
	if effect.begins_with("shoe_"): return int(effect.right(1))>speed_shoe_tier
	match effect:
		"pouch": return not kit
		"boots": return not trail_boots
		"scrap","cardboard": return world.litter_count()<=27
		"recycle": return world.litter_count()>0
	return true

func price_at_counter(effect: String, price: int) -> int:
	if effect.begins_with("hat_") and world.hat_owned.has(int(effect.right(1))): return 0
	return price

func buy(effect: String, price: int):
	if not counter_open() or not available(effect): return
	if not GOODS[active].any(func(row): return row[2]==effect and row[1]==price): return
	price = price_at_counter(effect,price)
	if not world.town_economy.spend(price): return
	var message := ""
	match effect:
		"snack":
			snack_expiry = float(world.day)*150.0+world.day_time+24.0
			message = "Sprint speed temporarily boosted."
		"pouch":
			kit = true
			message = "First-aid pouch packed."
		"recovery": message = "First-aid pouches are used automatically after a traffic scrape."
		"boots":
			trail_boots = true
			message = "Trail boots fitted. Wade faster in shallows."
		"scrap","cardboard":
			world.collected_litter[3 if effect=="scrap" else 2] += 3
			message = "Three building materials added to your bag."
		"room":
			close_menu()
			world.rest_at_motel()
			return
		"patrol": message = "Night patrol starts at midnight."
		"recycle":
			world.cash_out_recycling()
			message = world.recycle_notice
		"bait":
			world.fishing_bait += 5
			message = "Five pieces of bait added."
		"bog_bait":
			world.fishing_bait += 1
			world.peanut_butter_bait += 2
			message = "Two peanut butter balls and one piece of bait added."
		"rescue": message = "Emergency crews cover the river. The ranger handles calls deeper in Pinewatch."
		_:
			if effect.begins_with("shoe_"):
				speed_shoe_tier = int(effect.right(1))
				message = "Equipped. Walk %d%% faster on dry ground." % (speed_shoe_tier*10)
			elif effect.begins_with("hat_"):
				var hat := int(effect.right(1))
				if not world.hat_owned.has(hat): world.hat_owned.append(hat)
				world.equip_hat(hat)
				message = "%s equipped." % world.hat_names[hat]
	world.refresh_recycling_hud()
	show_catalog(message)

func has_energy() -> bool:
	return snack_expiry>float(world.day)*150.0+world.day_time

func use_first_aid() -> bool:
	if not kit: return false
	kit = false
	world.show_notice("Used your first-aid pouch after the traffic scrape.")
	return true

func snapshot() -> Dictionary:
	return {"kit":kit,"boots":trail_boots,"speed_shoes":speed_shoe_tier,"energy":snack_expiry}

func valid_snapshot(data: Variant, day: int) -> bool:
	if not data is Dictionary: return false
	var shoes: Variant = data.get("speed_shoes",0)
	var energy: Variant = data.get("energy",0.0)
	return data.get("kit",false) is bool and data.get("boots",false) is bool \
		and shoes is int and shoes in range(SHOE_TIERS+1) \
		and energy is float and is_finite(energy) and energy>=0.0 and energy<=(float(day)+1.0)*150.0+24.0

func restore(data: Dictionary):
	leave()
	kit = data.get("kit",false)
	trail_boots = data.get("boots",false)
	speed_shoe_tier = data.get("speed_shoes",0)
	snack_expiry = data.get("energy",0.0)
