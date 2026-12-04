extends RefCounted

const Menu := preload("res://MenuCard.gd")
const Owner := preload("res://HouseCoOwner.gd")

enum Venue {
	GAS, LAUNDRY, HOSPITAL, WORKSHOP, MOTEL, POLICE, RECYCLER, COMMUNITY,
	TACKLE, BOG, SHOE_STORE, OUTFITTER, BANK, HOUSE_CO, CONVENIENCE, POST, FLEA, FIRE,
	BACKLOT, NO_REFUNDS, LOST_PROPERTY, RETURN_DEPOT
}
enum Visit { ORDINARY, SAD, LAZY, GIFT, ARGUMENT, ROBBERY }
enum Scene { QUIET, WALK_IN, AT_COUNTER, WAITING_FOR_POLICE, OFFICER_IN, WRAP_UP }

const FLOWER_SITES := [Vector3(68,0,142), Vector3(-23,0,138), Vector3(147,0,175), Vector3(-126,0,-98)]
const BAG_LIMIT := 8
const SHOE_TIERS := 4
const RETAIL := [Venue.GAS,Venue.LAUNDRY,Venue.WORKSHOP,Venue.MOTEL,Venue.TACKLE,Venue.BOG,Venue.SHOE_STORE,Venue.OUTFITTER,Venue.BANK,Venue.HOUSE_CO,Venue.CONVENIENCE,Venue.FLEA,Venue.BACKLOT,Venue.NO_REFUNDS,Venue.RETURN_DEPOT]
const NAMES := ["Tom","Larry","Reception","Casey","Jo","Desk officer","Mina","Community desk",
	"Mara","Tilly","Pippin","Outfitter","Bank teller",Owner.TITLE,"Quinn","Parcel clerk","Booth keeper","Duty crew",
	"Zed","June","Francis","Vera"]
const COUNTER_TEXT := ["Coffee and roadside supplies","Laundry service and small gifts","First-aid supplies",
	"Salvaged parts for home and lab projects","Rooms and lobby snacks","Patrol information and shop reports",
	"Cash in your recycling or buy sorted cardboard","Community notices and flowers","Bait in bulk. Rods and fish sales are at the side counters.",
	"Bog bait in bulk. Ask at the side counters about fishing rods and the scale.","Permanent upgrades for dry-ground walking. Your fastest pair is equipped.",
	"Trail boots improve wading. Hats can be equipped here.","Cash and savings account service","Order upgrades for your lot",
	"Quick snacks and small gifts","Mail a thank-you parcel or collect a reply","Browse secondhand items to resell at Community Plaza","Information about local rescues",
	"Warehouse salvage for home and lab builds","Used gear and resale stock",
	"Get a replacement first-aid pouch or directions to the Community Plaza booth",
	"Send thank-you gifts with the evening dispatch or pick up a reply"]
const GOODS := [
	[["Travel coffee",120,"snack"],["Gift box",240,"gift"]],
	[["Wash and press",200,"wash"],["Ribbon-wrapped gift",185,"gift"]],
	[["First-aid pouch",350,"pouch"],["Recovery desk",0,"recovery"]],
	[["Bundle of 3 scrap metal",130,"scrap"],["Toolbox gift",245,"gift"]],
	[["Rent a room until morning",650,"room"],["Lobby snack",140,"snack"]],
	[["Read patrol board",0,"patrol"],["Read shop incident log",0,"incident_log"]],
	[["Sell bag of recycling",0,"recycle"],["Bundle of 3 cardboard",45,"cardboard"]],
	[["Read community board",0,"bulletin"],["Single wrapped flower",125,"flower"]],
	[["Tin of 5 bait",210,"bait"]],
	[["Bog kit · 2 peanut butter balls + 1 bait",185,"bog_bait"]],
	[["Canvas Walkers · +10%",10000,"shoe_1"],["Street Comets · +20%",25000,"shoe_2"],
		["Cloudliners · +30%",50000,"shoe_3"],["Pace Pros · +40%",90000,"shoe_4"]],
	[["Trail boots",625,"boots"],["Straw sunhat",250,"hat_2"],["Green bucket hat",275,"hat_3"]],
	[["Open bank account screen",0,"bank"]],
	[["Browse House Co catalog",0,"catalog"]],
	[["Trail mix",100,"snack"],["Small wrapped gift",180,"gift"]],
	[["Mail a thank-you parcel",125,"mail"],["Check for reply",0,"reply"]],
	[["Today’s sealed bargain box",160,"bargain"]],
	[["Read rescue board",0,"rescue"]],
	[["Salvaged metal · 3 pieces",100,"scrap"],["Flattened boxes · 3 pieces",40,"cardboard"]],
	[["Secondhand gift",135,"gift"],["Refurbished watch",280,"used_watch"]],
	[["Replacement first-aid pouch",275,"pouch"]],
	[["Dispatch a thank-you parcel",100,"mail"],["Collect dispatch reply",0,"reply"],["Leftover dispatch coffee",95,"snack"]],
]

var world: Node3D
var clerks := {}
var appearance_rng := RandomNumberGenerator.new()
var daily := {}
var reports: Array[String] = []
var day_seen := 0
var flowers := 0
var gifts := 0
var picked := 0
var kit := false
var trail_boots := false
var speed_shoe_tier := 0
var snack_expiry := 0.0
var parcel_due := 0
var bargain_day := 0

var active := -1
var visit := Visit.ORDINARY
var stage := Scene.QUIET
var remaining := 0.0
var officer: Node3D
var customer: Node3D
var fleeing := false
var flower_models: Array[Node3D] = []
var counter_button: Button
var flower_button: Button
var panel: Menu
var description: Label
var choices: VBoxContainer

func setup(game: Node3D, root: Control):
	world = game
	appearance_rng.seed = 348122
	counter_button = action(root,"Use counter",Vector2(290,54))
	counter_button.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	counter_button.position += Vector2(-145,-77)
	counter_button.pressed.connect(open_counter)
	flower_button = action(root,"Pick wildflower",Vector2(235,48))
	flower_button.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	flower_button.position += Vector2(-117,-70)
	flower_button.pressed.connect(pick_flower)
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
	for i in range(FLOWER_SITES.size()): build_wildflower(i)
	refresh_day()

func action(parent: Control, title: String, dimensions: Vector2) -> Button:
	var button := Button.new()
	button.text = title
	button.custom_minimum_size = dimensions
	parent.add_child(button)
	button.hide()
	return button

func build_wildflower(index: int):
	var node := Node3D.new()
	world.add_child(node)
	var clear: Vector3 = world.clear_item_position(FLOWER_SITES[index])
	node.position = clear if clear.is_finite() else FLOWER_SITES[index]
	flower_models.append(node)
	for i in range(3):
		var x := (i-1)*.24
		var h := .42+i*.11
		world.room_piece(node,Vector3(x,h*.5,0),Vector3(.038,h,.041),Color("#548156"))
		world.ball(Vector3(x+.065,h*.45,.02),Vector3(.16,.064,.10),Color("#789c65"),node)
		for petal in range(5):
			var angle := petal*TAU/5.0
			world.ball(Vector3(x+sin(angle)*.077,h+cos(angle)*.077,.025),Vector3(.085,.085,.068),[Color("#f2c465"),Color("#dc968a"),Color("#c6a8e4"),Color("#f8e4c4")][index],node)
		world.ball(Vector3(x,h,.045),Vector3(.095,.098,.063),Color("#b58b58"),node)

func add_clerk(index: int, who: Node3D):
	clerks[index] = who

func decorate_new_room(index: int, room: Node3D):
	var tint: Color = [Color("#769681"),Color("#ad8157"),Color("#6c895d"),Color("#7194a9"),Color("#a98058"),Color("#a65e4e"),
		Color("#78666b"),Color("#7e6f90"),Color("#79806a"),Color("#a08465")][index-Venue.BANK]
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

func refresh_day():
	if day_seen!=world.day:
		daily.clear()
		picked = 0
		day_seen = world.day
	for i in range(flower_models.size()): flower_models[i].visible = not (picked & (1<<i))

static func roll_visit(shop: int, day: int) -> Visit:
	if shop in [Venue.HOSPITAL,Venue.POLICE,Venue.FIRE]: return Visit.ORDINARY
	var random := RandomNumberGenerator.new()
	random.seed = 83349+shop*55029+day*91493
	var roll := random.randi_range(0,99)
	if shop in RETAIL:
		if roll<4: return Visit.ROBBERY
		if roll<15: return Visit.ARGUMENT
	if roll in range(15,25): return Visit.SAD
	if roll in range(25,36): return Visit.LAZY
	if roll in range(36,48): return Visit.GIFT
	return Visit.ORDINARY

func enter(index: int):
	leave()
	refresh_day()
	active = index
	if index==Venue.HOUSE_CO and not world.starter_home:
		daily[index] = Visit.ORDINARY
	if not daily.has(index): daily[index] = roll_visit(index,world.day)
	visit = daily[index]
	if visit in [Visit.ARGUMENT,Visit.ROBBERY]:
		customer = Node3D.new()
		world.add_child(customer)
		customer.position = room_at(Vector3(.58,0,3.55))
		world.build_cozy_person(customer,Color("#9a5c53") if visit==Visit.ARGUMENT else Color("#555e79"),appearance_rng)
		stage = Scene.WALK_IN
	elif clerks.has(index):
		var person: Node3D = clerks[index]
		person.rotation.z = -.17 if visit==Visit.SAD else .15 if visit==Visit.LAZY else 0.0
	if visit in [Visit.SAD,Visit.LAZY,Visit.GIFT]:
		notify("%s has paused counter service." % NAMES[index])

func leave():
	if active>=0 and clerks.has(active):
		clerks[active].rotation.z = 0.0
	if is_instance_valid(customer):
		customer.hide()
		customer.queue_free()
	if is_instance_valid(officer):
		officer.hide()
		officer.queue_free()
	customer = null
	officer = null
	active = -1
	visit = Visit.ORDINARY
	stage = Scene.QUIET
	remaining = 0.0
	fleeing = false
	if is_instance_valid(panel):
		close_menu()
		counter_button.hide()
		flower_button.hide()

func room_at(offset: Vector3) -> Vector3:
	return world.business_rooms[active].global_position+offset

func outdoor_update():
	refresh_day()
	flower_button.visible = flowers<BAG_LIMIT and nearest_flower()>=0 and not world.at_home_mode and not world.water.wet() \
		and not world.emergency_active and not world.police_escort and not world.jailed and not world.wall_map_open \
		and not is_instance_valid(world.active_officer)
	if flower_button.visible: flower_button.text = "Pick wildflower · %d" % flowers

func nearest_flower() -> int:
	for i in range(flower_models.size()):
		if not picked&(1<<i) and world.alien.position.distance_to(flower_models[i].position)<1.7:
			return i
	return -1

func pick_flower():
	if not flower_button.visible or world.active_business>=0 or flowers>=BAG_LIMIT: return
	var i := nearest_flower()
	if i<0: return
	picked |= 1<<i
	flowers += 1
	flower_models[i].hide()
	flower_button.hide()
	notify("Wildflower picked. You can give it to a clerk.")

func blocks_shop() -> bool:
	return active>=0 and (visit in [Visit.SAD,Visit.LAZY,Visit.GIFT] or stage in [Scene.WALK_IN,Scene.AT_COUNTER,Scene.WAITING_FOR_POLICE,Scene.OFFICER_IN])

func indoors_update(delta: float):
	if active<0 or active!=world.active_business: return
	flower_button.hide()
	step_scene(delta)
	var near_counter: bool = world.alien.position.distance_to(room_at(Vector3(0,0,-.52)))<2.4
	var can_speak: bool = stage==Scene.AT_COUNTER or stage==Scene.WRAP_UP or visit in [Visit.SAD,Visit.LAZY,Visit.GIFT] or near_counter
	counter_button.visible = can_speak and not panel.visible and not world.home_computer_open
	if not counter_button.visible: return
	if stage==Scene.AT_COUNTER and visit==Visit.ARGUMENT:
		counter_button.text = "Help settle the dispute"
	elif stage==Scene.WRAP_UP:
		counter_button.text = "Speak to the officer"
	elif visit in [Visit.SAD,Visit.GIFT,Visit.LAZY]:
		counter_button.text = "Talk to "+NAMES[active]
	elif stage in [Scene.WALK_IN,Scene.WAITING_FOR_POLICE,Scene.OFFICER_IN]:
		counter_button.hide()
	else:
		counter_button.text = "Talk to Ellis" if active==Venue.HOUSE_CO else "Use counter"

func step_scene(delta: float):
	if fleeing and is_instance_valid(customer):
		if world.walk_crate_customer(customer,room_at(Vector3(.87,0,3.82)),delta,4.8):
			customer.hide()
			customer.queue_free()
			customer = null
			fleeing = false
	match stage:
		Scene.WALK_IN:
			if world.walk_crate_customer(customer,room_at(Vector3(1.65,0,-.45)),delta,3.0):
				if visit==Visit.ROBBERY:
					call_police("Robbery at the counter. The clerk hits the alarm and the suspect runs.")
				else:
					stage = Scene.AT_COUNTER
					remaining = 11.0
					notify("A customer is shouting about a charge. The clerk asks for some space.")
		Scene.AT_COUNTER:
			remaining -= delta
			if remaining<=0.0: call_police("The dispute escalated. The clerk called the police.")
		Scene.WAITING_FOR_POLICE:
			remaining -= delta
			if remaining<=0.0:
				officer = world.make_patrol_officer(room_at(Vector3(-.68,0,3.46)),appearance_rng)
				stage = Scene.OFFICER_IN
		Scene.OFFICER_IN:
			if world.walk_crate_customer(officer,room_at(Vector3(-1.62,0,-.56)),delta,3.3):
				fleeing = is_instance_valid(customer)
				stage = Scene.WRAP_UP
				daily[active] = Visit.ORDINARY
				remaining = 17.0
				notify("An officer arrived. You can give a statement or leave.")
		Scene.WRAP_UP:
			remaining -= delta
			if remaining<=0.0: complete_incident(false)
	if visit in [Visit.LAZY,Visit.GIFT] and remaining>0.0:
		remaining = maxf(0.0,remaining-delta)
		if remaining==0.0: settle_mood("%s opens the register." % NAMES[active])

func call_police(notice: String):
	if stage not in [Scene.WALK_IN,Scene.AT_COUNTER]: return
	stage = Scene.WAITING_FOR_POLICE
	daily[active] = Visit.ORDINARY
	fleeing = visit==Visit.ROBBERY
	remaining = 3.0
	keep_report("Day %d · %s · %s" % [world.day,world.business_names[active],"Robbery reported" if visit==Visit.ROBBERY else "Customer dispute"])
	notify(notice)

func keep_report(line: String):
	reports.push_front(line)
	if reports.size()>5: reports.pop_back()

func complete_incident(statement: bool):
	if stage!=Scene.WRAP_UP: return
	stage = Scene.QUIET
	daily[active] = Visit.ORDINARY
	visit = Visit.ORDINARY
	if is_instance_valid(officer):
		officer.hide()
		officer.queue_free()
		officer = null
	if statement:
		world.recycling_cash = (world.cash_cents()+150)/100.0
		notify("The clerk thanks you for helping. $1.50 added.")
	else:
		notify("The counter has reopened.")
	close_menu()

func activate_menu(message: String):
	for button in choices.get_children():
		choices.remove_child(button)
		button.queue_free()
	panel.heading.text = world.business_names[active]
	description.text = message
	world.stop_player_input()
	world.stick_base.hide()
	world.social.hide_actions()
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
	if active<0 or not counter_button.visible: return
	if stage==Scene.AT_COUNTER and visit==Visit.ARGUMENT:
		activate_menu("The customer says the receipt lists the same item twice.")
		add_choice("Ask the clerk to check the receipt",resolve_dispute)
		add_choice("Let the clerk call the police",trigger_argument_call)
		return
	if stage==Scene.WRAP_UP:
		activate_menu("The officer asks what happened. The clerk is ready to reopen.")
		add_choice("Give your account",complete_incident.bind(true))
		add_choice("Continue shopping",complete_incident.bind(false))
		return
	match visit:
		Visit.SAD:
			activate_menu("%s is having a rough day and asks to keep the register closed for a bit." % NAMES[active])
			add_choice("Listen for a minute",settle_mood.bind("%s thanks you and opens the register." % NAMES[active]))
			add_choice("Give them some space",close_menu)
		Visit.LAZY:
			activate_menu("%s says they’re on a break. You can wait inside or try again tomorrow." % NAMES[active])
			add_choice("Wait for the break to end",start_wait)
		Visit.GIFT:
			activate_menu("%s is in a slump. A small gift or a wildflower would cheer them up." % NAMES[active])
			add_choice("Give wildflower · %d in bag" % flowers,give_item.bind(true),flowers==0)
			add_choice("Give wrapped gift · %d in bag" % gifts,give_item.bind(false),gifts==0)
			add_choice("Chat for a bit",start_wait)
		_:
			show_catalog()

func start_wait():
	if remaining==0.0: remaining = 8.0
	notify("You keep the clerk company for a little while." if visit==Visit.GIFT else "Counter break · Give them a moment.")
	close_menu()

func resolve_dispute():
	if stage!=Scene.AT_COUNTER: return
	fleeing = true
	stage = Scene.QUIET
	daily[active] = Visit.ORDINARY
	visit = Visit.ORDINARY
	notify("The clerk corrects the receipt and the customer heads out.")
	close_menu()

func trigger_argument_call():
	call_police("The clerk calls the police about the dispute.")
	close_menu()

func settle_mood(result: String):
	if active<0: return
	daily[active] = Visit.ORDINARY
	visit = Visit.ORDINARY
	if clerks.has(active): clerks[active].rotation.z = 0.0
	notify(result)
	close_menu()

func give_item(flower: bool):
	if visit!=Visit.GIFT or (flowers if flower else gifts)<=0: return
	if flower: flowers -= 1
	else: gifts -= 1
	if active in [Venue.GAS,Venue.LAUNDRY]:
		var resident := "shop_0" if active==Venue.GAS else "shop_1"
		if world.social.relationships.gift_available(resident,world.day):
			world.social.relationships.meet(resident,world.day)
			world.social.relationships.gave_gift(resident,world.day)
			world.social.remember(resident,"gift",1 if flower else 2)
	world.recycling_cash = (world.cash_cents()+ (0 if flower else 100))/100.0
	settle_mood("%s smiles and opens the register.%s" % [NAMES[active],"" if flower else " The clerk tips you $1.00."])

func close_menu():
	if not panel.visible: return
	panel.hide()
	world.stop_player_input()
	if not world.home_computer_open: world.stick_base.show()

func show_catalog(message: String = ""):
	if active<0 or blocks_shop(): return
	var details: String = COUNTER_TEXT[active]
	if active==Venue.HOUSE_CO and not world.starter_home:
		details = "Ellis: You made it. The starter catalog has your free tent and computer. Come back when you’re ready to make the place your own."
	var wallet := "Cash $%.2f" % (world.cash_cents()/100.0)
	if active==Venue.GAS and world.social.is_trusted("shop_0"): wallet += " · Tom’s regulars discount"
	activate_menu(details+"\n"+wallet if message.is_empty() else message+"\n"+wallet)
	for row in GOODS[active]:
		var title: String = row[0]
		var price: int = row[1]
		var effect: String = row[2]
		var cost := price_at_counter(effect,price)
		var button := title if cost==0 else "%s · $%.2f" % [title,cost/100.0]
		if effect.begins_with("hat_") and cost==0: button = "Equip "+title
		if effect=="wash" and not available(effect): button = "Wash and press · No active rumors"
		if effect=="boots" and trail_boots: button = "Trail boots · Fitted"
		if effect.begins_with("shoe_") and not available(effect): button = title+(" · Equipped" if int(effect.right(1))==speed_shoe_tier else " · Faster pair equipped")
		if effect=="pouch" and kit: button = "First-aid pouch · In your bag"
		if effect=="mail" and gifts==0: button = "Mail a thank-you parcel · Needs a gift"
		if effect=="reply" and parcel_due>world.day: button = "Reply expected tomorrow"
		if effect=="bargain" and bargain_day==world.day: button = "Bargain box · Sold today"
		add_choice(button,buy.bind(effect,price),not available(effect) or world.cash_cents()<cost)
	var services := economy_services(active)
	if not services.is_empty(): add_choice(services,show_economy_counter)
	if active==Venue.HOUSE_CO and world.house_co_owner.introduction==Owner.Introduction.INVITED:
		add_choice("Speak privately with Ellis",talk_to_ellis_privately)

func economy_services(venue: int) -> String:
	return {
		Venue.POST:"Postal route",Venue.WORKSHOP:"Tow calls and tools",Venue.OUTFITTER:"Outfits and field supplies",
		Venue.FLEA:"Antiques for resale",Venue.LOST_PROPERTY:"Community Plaza sales",Venue.BANK:"Rental property desk",
	}.get(venue,"")

func economy_counter_open() -> bool:
	return active>=0 and world.active_business==active and panel.visible and not blocks_shop() and not economy_services(active).is_empty()

func show_economy_counter():
	if not economy_counter_open(): return
	var ledger = world.town_economy
	var heading := "Cash $%.2f" % (world.cash_cents()/100.0)
	match active:
		Venue.POST,Venue.WORKSHOP:
			var job: int = ledger.Job.POST if active==Venue.POST else ledger.Job.TOW
			activate_menu(ledger.job_words(job)+"\n"+heading)
			add_choice(ledger.job_action(job),counter_job.bind(job),not ledger.job_available(job))
			if active==Venue.WORKSHOP: offer_gear(ledger.Upgrade.PICKAXE)
		Venue.OUTFITTER:
			activate_menu(heading+"\nPack supplies for the cemetery or your garden.")
			offer_gear(ledger.Upgrade.GHOST_KIT)
			add_choice("Garden seeds ×3 • $1.50",buy_seeds,ledger.seeds>9 or world.cash_cents()<150)
			add_choice("Outfits",show_outfits)
		Venue.BANK:
			activate_menu(heading+"\nBuy one of the town’s guest suites. The bank credits collected rent to your savings.")
			for property in range(ledger.PROPERTIES.size()):
				var listing: Array = ledger.PROPERTIES[property]
				add_choice(listing[0],show_property.bind(property))
		Venue.FLEA:
			activate_menu(heading+"\nBring this locally restored piece to your booth at Community Plaza.")
			add_choice("Antique • $2.90",buy_antique,ledger.antique_day==world.day or world.cash_cents()<ledger.RARE_ANTIQUE_PRICE or ledger.stock[ledger.Goods.ANTIQUE]>=ledger.MAX_STOCK)
		Venue.LOST_PROPERTY:
			activate_menu("Take watches, collectibles and antiques to your booth outside the Community Center. It opens daily from 9 AM to 6 PM.")
	add_choice("Back to counter",show_catalog)

func show_property(property: int):
	if not economy_counter_open() or active!=Venue.BANK: return
	var ledger = world.town_economy
	var listing: Array = ledger.PROPERTIES[property]
	var owned: bool = ledger.rent_dates[property]>0
	activate_menu("%s\nEarn $%.2f per day to deposit in savings.\nCash $%.2f" % [listing[0],listing[2]/100.0,world.cash_cents()/100.0])
	if owned:
		var income: int = ledger.rent_due(property)
		add_choice("Collect rent • $%.2f" % (income/100.0),property_action.bind(property,true),income==0)
	else:
		add_choice("Buy • $%.2f" % (listing[1]/100.0),property_action.bind(property,false),world.cash_cents()<listing[1])
	add_choice("Back to property desk",show_economy_counter)

func property_action(property: int, collecting: bool):
	if not economy_counter_open() or active!=Venue.BANK: return
	var ledger = world.town_economy
	if property not in range(ledger.PROPERTIES.size()): return
	if collecting:
		if ledger.collect_rent(property): notify("Rent deposited into Westwood Bank savings.")
	elif ledger.buy_property(property):
		notify("Property purchased. The first rent accrues tomorrow.")
	show_property(property)

func counter_job(job: int):
	if not economy_counter_open(): return
	var ledger = world.town_economy
	if (job==ledger.Job.POST and active!=Venue.POST) or (job==ledger.Job.TOW and active!=Venue.WORKSHOP): return
	ledger.start_or_finish(job)
	show_economy_counter()

func offer_gear(index: int):
	var ledger = world.town_economy
	var cost: int = ledger.UPGRADE_PRICES[index]
	var installed: bool = ledger.has_gear(index)
	var label: String = ledger.UPGRADES[index]
	add_choice(label+" • Owned" if installed else "%s • $%.2f" % [label,cost/100.0],show_gear.bind(index))

func show_gear(index: int):
	if not economy_counter_open(): return
	var ledger = world.town_economy
	var cost: int = ledger.UPGRADE_PRICES[index]
	var installed: bool = ledger.has_gear(index)
	activate_menu(ledger.UPGRADES[index]+"\n"+ledger.UPGRADE_DETAILS[index]+"\nCash $%.2f" % (world.cash_cents()/100.0))
	add_choice("Owned" if installed else "Buy • $%.2f" % (cost/100.0),buy_gear.bind(index),installed or world.cash_cents()<cost)
	add_choice("Back",show_economy_counter)

func buy_gear(index: int):
	if not economy_counter_open(): return
	var ledger = world.town_economy
	var at_right_counter: bool = (index==ledger.Upgrade.PICKAXE and active==Venue.WORKSHOP
		or index==ledger.Upgrade.GHOST_KIT and active==Venue.OUTFITTER)
	if not at_right_counter: return
	ledger.buy_gear(index)
	show_gear(index)

func buy_seeds():
	if not economy_counter_open() or active!=Venue.OUTFITTER: return
	var ledger = world.town_economy
	if ledger.seeds<=9 and ledger.spend(150):
		ledger.seeds += 3
		notify("Three seeds packed. Plant them in the garden beside your home.")
	show_economy_counter()

func buy_antique():
	if not economy_counter_open() or active!=Venue.FLEA: return
	var ledger = world.town_economy
	if ledger.antique_day!=world.day and ledger.stock[ledger.Goods.ANTIQUE]<ledger.MAX_STOCK and ledger.spend(ledger.RARE_ANTIQUE_PRICE):
		ledger.add_stock(ledger.Goods.ANTIQUE)
		ledger.antique_day = world.day
		notify("Antique added to resale stock.")
	show_economy_counter()

func show_outfits():
	if not economy_counter_open() or active!=Venue.OUTFITTER: return
	var ledger = world.town_economy
	activate_menu("Cash $%.2f\nPurchased outfits are also available in your PDA wardrobe." % (world.cash_cents()/100.0))
	for index in range(ledger.OUTFITS.size()):
		var item: Array = ledger.OUTFITS[index]
		var owned: bool = ledger.outfits&(1<<index)!=0
		var label := "Equip "+str(item[0]) if owned else "%s • $%.2f" % [item[0],item[1]/100.0]
		add_choice(label,buy_outfit.bind(index),ledger.outfit==index or (not owned and world.cash_cents()<item[1]))
	add_choice("Back",show_economy_counter)

func buy_outfit(index: int):
	if not economy_counter_open() or active!=Venue.OUTFITTER: return
	var ledger = world.town_economy
	if index not in range(ledger.OUTFITS.size()): return
	if ledger.outfits&(1<<index)==0:
		if not ledger.spend(ledger.OUTFITS[index][1]): return
		ledger.outfits |= 1<<index
	ledger.equip(index)
	show_outfits()

func talk_to_ellis_privately():
	if active!=Venue.HOUSE_CO or blocks_shop(): return
	activate_menu("Ellis lowers his voice. “Your secret is safe. I’m hoping that free tent turns into a house one day. When it does, remember who got you started.”")
	add_choice("Back to the counter",show_catalog)

func available(effect: String) -> bool:
	if effect.begins_with("shoe_"): return int(effect.right(1))>speed_shoe_tier
	match effect:
		"gift": return gifts<BAG_LIMIT
		"flower": return flowers<BAG_LIMIT
		"pouch": return not kit
		"wash": return world.technology.suspicion>0
		"boots": return not trail_boots
		"scrap","cardboard": return world.litter_count()<=27
		"recycle": return world.litter_count()>0
		"mail": return gifts>0 and parcel_due==0
		"reply": return parcel_due!=0 and world.day>=parcel_due
		"bargain": return bargain_day!=world.day
	return true

func price_at_counter(effect: String, price: int) -> int:
	if effect.begins_with("hat_") and world.hat_owned.has(int(effect.right(1))): return 0
	if active==Venue.GAS and effect in ["gift","snack"] and world.social.is_trusted("shop_0"):
		return roundi(price*.8)
	return price

func buy(effect: String, price: int):
	if active<0 or active!=world.active_business or not panel.visible or blocks_shop() or not available(effect): return
	if not GOODS[active].any(func(row): return row[2]==effect and row[1]==price): return
	price = price_at_counter(effect,price)
	var cash: int = world.cash_cents()
	if cash<price: return
	world.recycling_cash = (cash-price)/100.0
	var message := ""
	match effect:
		"snack":
			snack_expiry = float(world.day)*150.0+world.day_time+24.0
			message = "You eat it now. Sprint speed is boosted for a short while."
		"used_watch":
			world.add_crate_stock(1,1,price/100.0)
			message = "A refurbished watch has been added to your resale stock."
		"gift":
			gifts += 1
			message = "Wrapped gifts in your bag: %d." % gifts
		"flower":
			flowers += 1
			message = "Flowers in your bag: %d." % flowers
		"wash":
			world.technology.suspicion = maxi(0,world.technology.suspicion-12)
			message = "Your clothes are clean. Town rumors cooled a little."
		"pouch":
			kit = true
			message = "Packed. It’s used automatically to prevent one traffic knockout."
		"recovery":
			message = "The ward treats river and lake rescues. First-aid pouches help with traffic scrapes."
		"boots":
			trail_boots = true
			message = "Trail boots fitted. Wade faster through the bog and lake shallows."
		"scrap","cardboard":
			world.collected_litter[3 if effect=="scrap" else 2] += 3
			message = "Three building materials added to your recycling bag."
		"room":
			close_menu()
			world.rest_at_motel()
			return
		"patrol": message = "Night patrol starts at midnight. If an officer approaches, stand still to cooperate."
		"incident_log": message = "No shop calls recorded yet." if reports.is_empty() else "\n".join(reports)
		"recycle":
			world.cash_out_recycling()
			message = "The recycler bought everything in your recycling bag."
		"bulletin":
			message = "Wildflowers grow beside Maple Lake, in Fern Glade and by the Westwood shops. Vendors restock each morning."
		"bait":
			world.fishing_bait += 5
			message = "Five pieces of bait added."
		"bog_bait":
			world.fishing_bait += 1
			world.peanut_butter_bait += 2
			message = "Two peanut butter balls and one piece of bait added."
		"bank","catalog":
			close_menu()
			world.open_business_catalog(0 if effect=="bank" else 1)
			return
		"mail":
			gifts -= 1
			parcel_due = world.day+1
			message = "Parcel posted. Check back tomorrow for a reply."
		"reply":
			parcel_due = 0
			world.recycling_cash = (world.cash_cents()+300)/100.0
			world.fishing_bait += 3
			message = "The reply contains $3.00 and three pieces of bait."
		"bargain":
			bargain_day = world.day
			world.add_crate_stock(2 if world.day%4==0 else 1,1,price/100.0)
			message = "You found a collectible inside." if world.day%4==0 else "There was a watch in the box."
		"rescue": message = "Rescue teams cover the river. The Pinewatch ranger handles calls deeper in the forest."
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

func notify(message: String):
	world.recycle_notice = message
	world.recycle_notice_time = 6.0
	world.refresh_recycling_hud()

func has_energy() -> bool:
	return snack_expiry>float(world.day)*150.0+world.day_time

func use_first_aid() -> bool:
	if not kit: return false
	kit = false
	notify("Used your first-aid pouch after the traffic scrape.")
	return true

func snapshot() -> Dictionary:
	return {"day":day_seen,"daily":daily.duplicate(),"picked":picked,"flowers":flowers,"gifts":gifts,
		"kit":kit,"boots":trail_boots,"speed_shoes":speed_shoe_tier,"energy":snack_expiry,"parcel":parcel_due,"bargain":bargain_day,"reports":reports.duplicate()}

func valid_snapshot(data: Variant, day: int) -> bool:
	if not data is Dictionary: return false
	if data.is_empty(): return true
	for key in ["day","picked","flowers","gifts","parcel","bargain"]:
		if not data.get(key) is int or data[key]<0: return false
	if data.day>day or data.picked>=(1<<FLOWER_SITES.size()) or data.flowers>BAG_LIMIT or data.gifts>BAG_LIMIT or data.parcel>day+1 or data.bargain>day: return false
	if not data.get("kit") is bool or not data.get("boots") is bool: return false
	var shoes: Variant = data.get("speed_shoes",0)
	if not shoes is int or shoes<0 or shoes>SHOE_TIERS: return false
	if not data.get("energy") is float or not is_finite(data.energy) or data.energy<0.0 or data.energy>(float(day)+1.0)*150.0+24.0: return false
	if not data.get("daily") is Dictionary or data.daily.size()>Venue.size(): return false
	for shop in data.daily:
		if not shop is int or shop<0 or shop>=Venue.size() or not data.daily[shop] is int or data.daily[shop]<0 or data.daily[shop]>=Visit.size(): return false
	if not data.get("reports") is Array or data.reports.size()>5: return false
	for report in data.reports:
		if not report is String or report.length()>180: return false
	return true

func restore(data: Dictionary):
	leave()
	day_seen = data.get("day",0)
	daily = data.get("daily",{}).duplicate()
	picked = data.get("picked",0)
	flowers = data.get("flowers",0)
	gifts = data.get("gifts",0)
	kit = data.get("kit",false)
	trail_boots = data.get("boots",false)
	speed_shoe_tier = data.get("speed_shoes",0)
	snack_expiry = data.get("energy",0.0)
	parcel_due = data.get("parcel",0)
	bargain_day = data.get("bargain",0)
	reports.assign(data.get("reports",[]))
	refresh_day()
