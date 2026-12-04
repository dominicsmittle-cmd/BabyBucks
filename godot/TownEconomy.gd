extends RefCounted

const District := preload("res://WestDistricts.gd")
const Areas := preload("res://OuterAreas.gd")
const Westwood := preload("res://Westwood.gd")

enum Goods { PRODUCE, FORAGE, SALVAGE, ANTIQUE, ECTOPLASM, BOG_ARTIFACT }
enum Job { POST, TOW, LARRY, ESTATE }
enum Upgrade { ROD, PICKAXE, GHOST_KIT, PROCESSOR, SHIELD }
const GOODS := ["Garden produce","Wild harvest","Restored salvage","Town antique","Bottled ectoplasm","Forgotten Town relic"]
const PRICES := [175,155,320,475,575,510]
const UPGRADES := ["Reinforced rod","Steel pickaxe","Spirit lantern","Pulse regulator","Signal shield"]
const UPGRADE_PRICES := [725,850,400,1250,1500]
const UPGRADE_DETAILS := [
	"Doubles the time you have to react to a bite.",
	"Recover an extra collectible when you chip out a vein.",
	"Collect one ectoplasm sample per night from an approaching cemetery ghost.",
	"Halves the recharge time for ship gadgets.",
	"Halves the suspicion you gain when someone sees a gadget in use.",
]
const OUTFITS := [
	["Dockworker blues",425,6,3],["Orchard workwear",525,2,7],["Old Town evening wear",700,4,4],
]
const JOB_NAMES := ["Postal route","Tow call","Larry’s evening errand","Westwood garden shift"]
const JOB_WAGES := [450,575,650,425]
const POST_NAMES := ["Gas Station","Community Center","Maple Park desk"]
const POST_STOPS := [Vector3(-5,0,15.6),Vector3(2.0,0,67.5),Areas.PARK_DESK+Vector3(1.8,0,-1.0)]
const FORAGE_STOPS := [Vector3(75,0,143),Vector3(103.0,0,128),Vector3(153,0,172)]
const FORAGE_NAMES := ["wild berries","wild herbs","trail mushrooms"]
const SALVAGE_STOPS := [Vector3(29,0,-53.6),Vector3(-49,0,88),Vector3(-80,0,97)]
const BOG_FINDS := [Vector3(145,0,-112.8),Vector3(212.8,0,-142.8)]
const ESTATE_DESK := Westwood.FRONT_GATE+Vector3(8.6,0,4.1)
const ESTATE_POTS := [Westwood.FRONT_GATE+Vector3(-7.1,0,2.8),Westwood.FRONT_GATE+Vector3(-1.9,0,3.8),Westwood.FRONT_GATE+Vector3(4.0,0,5.1)]
const ANTIQUE_STALL := Vector3(-231.8,0,-71.1)
const PROPERTIES := [["Riverbend Motel suite",18500,450],["Old Town guest suite",28000,625]]
const LARRY_STOPS := [Vector3(-63,0,7.75),Vector3(-146,0,94)]
const TOW_FROM := Vector3(34,0,-54.7)
const TOW_YARD := Vector3(14.8,0,-55.3)
const TOW_MAX_DISTANCE := 4.5
const POST_OPEN := 6.25
const POST_CLOSE := 75.0
const LARRY_OPEN := 80.0
const LARRY_CLOSE := 112.5
const MAX_STOCK := 999
const GARDEN_OFFSET := Vector3(5.1,0,.8)
const RARE_ANTIQUE_PRICE := 290

var world: Node3D
var sites := {}
var stock := [0,0,0,0,0,0]
var work_days := [0,0,0,0]
var work_steps := [0,0,0,0]
var gear := 0
var outfits := 0
var outfit := -1
var field_day := 0
var picked := 0
var antique_day := 0
var restoration_day := 0
var rent_dates := [0,0]
var ghost_day := 0
var seeds := 0
var planted := 0
var watered := 0
var tow_hooked := false
var tow_origin := TOW_FROM
var cart: Node3D
var tether: MeshInstance3D
var crop: Node3D

func setup(game: Node3D):
	world = game
	add_site("larry",Vector3(10.0,0,14.9),"Ask about evening work","Larry’s side door")
	add_site("estate",ESTATE_DESK,"Ask about gardening work","Estate garden jobs")
	for i in range(ESTATE_POTS.size()):
		var pot := add_site("estate_%d" % i,ESTATE_POTS[i],"Tend the flowers","Estate planter")
		world.room_piece(pot,Vector3(0,.19,0),Vector3(.83,.38,.62),Color("#b18366"))
		for j in range(3):
			var petal := Vector3((j-1)*.23,.48,.08*cos(float(j)*2.1))
			world.ball(petal-Vector3.UP*.09,Vector3(.27,.24,.26),Color("#6e8d54"),pot)
			world.ball(petal,Vector3(.16,.12,.15),Color("#d7a15e"),pot)
	var antiques := add_site("antiques",ANTIQUE_STALL,"Inspect the restoration bench","Antique restoration",false)
	for at in [Vector3(-.29,.90,-1.31),Vector3(.43,.93,-1.44)]:
		world.ball(at,Vector3(.26,.32,.22),Color("#61817c"),antiques)
	for i in range(BOG_FINDS.size()):
		var find := add_site("bog_%d" % i,BOG_FINDS[i],"Recover the relic","Forgotten Town relic",false)
		world.room_piece(find,Vector3(0,.16,0),Vector3(.37,.16,.24),Color("#99835b")).rotation.y = .35
		world.ball(Vector3(.07,.24,0),Vector3(.14,.10,.13),Color("#79b2ab"),find)
	for i in range(POST_STOPS.size()):
		var mailbox := add_site("post_%d" % i,POST_STOPS[i],"Deliver parcel",POST_NAMES[i])
		world.room_piece(mailbox,Vector3(0,.31,0),Vector3(.08,.62,.10),Color("#776454"))
		world.room_piece(mailbox,Vector3(0,.69,0),Vector3(.36,.23,.26),Color("#6d929e"))
	for i in range(FORAGE_STOPS.size()):
		var patch := add_site("forage_%d" % i,FORAGE_STOPS[i],"Gather "+FORAGE_NAMES[i],FORAGE_NAMES[i].capitalize())
		for j in range(3):
			var at := Vector3((j-1)*.29,.20,.12*sin(float(j)*2.2))
			world.ball(at,Vector3(.38,.33,.36),Color("#638755"),patch)
			world.ball(at+Vector3(.07,.16,-.08),Vector3(.11,.11,.11),Color("#9d5369"),patch)
	for i in range(SALVAGE_STOPS.size()):
		var pile := add_site("salvage_%d" % i,SALVAGE_STOPS[i],"Recover salvage","Salvage")
		world.room_piece(pile,Vector3(0,.13,0),Vector3(.46,.25,.38),Color("#87746b")).rotation.y = .4
		world.room_piece(pile,Vector3(-.18,.30,0),Vector3(.40,.13,.20),Color("#6f8588")).rotation.y = -.42
	for i in range(LARRY_STOPS.size()):
		var parcel := add_site("larry_%d" % i,LARRY_STOPS[i],"Pick up Larry’s parcel","Larry’s parcel")
		world.room_piece(parcel,Vector3(0,.18,0),Vector3(.42,.36,.4),Color("#896854"))
		world.room_piece(parcel,Vector3(0,.365,0),Vector3(.09,.012,.4),Color("#cead75"))
	cart = add_site("tow",TOW_FROM,"Attach tow line","Stalled delivery cart")
	world.room_piece(cart,Vector3(0,.4,0),Vector3(1.12,.20,.85),Color("#567a79"))
	world.room_piece(cart,Vector3(0,.67,.08),Vector3(.86,.45,.63),Color("#a98963"))
	world.room_piece(cart,Vector3(0,.45,-.56),Vector3(.10,.10,.39),Color("#59716f"))
	for x in [-.57,.57]:
		world.ball(Vector3(x,.26,.07),Vector3(.14,.51,.51),Color("#424d4c"),cart)
	tow_origin = cart.position
	tether = world.room_piece(cart,Vector3.ZERO,Vector3.ONE,Color("#b98b5c"))
	tether.hide()
	add_site("ghost",District.GHOST_MONUMENT,"Raise the spirit lantern","")
	var bed := add_site("garden",world.alien_home+GARDEN_OFFSET,"Tend the garden","Kitchen garden",false)
	world.room_piece(bed,Vector3(0,.13,0),Vector3(1.49,.25,.83),Color("#927453"))
	world.room_piece(bed,Vector3(0,.27,0),Vector3(1.32,.05,.68),Color("#675044"))
	crop = Node3D.new()
	bed.add_child(crop)
	for x in [-.40,0.0,.40]:
		world.ball(Vector3(x,.43,0),Vector3(.28,.30,.30),Color("#789653"),crop)
		world.ball(Vector3(x+.08,.46,-.10),Vector3(.14,.14,.14),Color("#d18058"),crop)
	refresh()

func add_site(key: String, at: Vector3, prompt: String, label: String, adjust: bool = true) -> Node3D:
	if adjust:
		var clear: Vector3 = world.clear_item_position(at)
		if clear.is_finite(): at = clear
	var id := "economy_"+key
	var node: Node3D = world.technology.add_site(id,at,prompt)
	sites[id] = node
	if not label.is_empty(): world.technology.set_site_marker(id,label,.79)
	return node

func owns(id: String) -> bool:
	return sites.has(id)

func has_gear(index: int) -> bool:
	return (gear & (1<<index))!=0

func step(job: int) -> int:
	return work_steps[job] if work_days[job]==world.day else 0

func job_open(job: int) -> bool:
	match job:
		Job.POST,Job.ESTATE: return world.day_time>=POST_OPEN and world.day_time<POST_CLOSE
		Job.LARRY: return world.day_time>=LARRY_OPEN and world.day_time<LARRY_CLOSE
	return true

func larry_work_safe() -> bool:
	return job_open(Job.LARRY) and world.technology.field_distance("economy_larry")<3.4

func larry_stop() -> int:
	return world.day%LARRY_STOPS.size()

func garden_ready() -> bool:
	return planted>0 and (watered>0 and world.day>watered)

func ready(id: String) -> bool:
	var key := id.trim_prefix("economy_")
	if key=="larry": return job_open(Job.LARRY)
	if key=="estate": return job_open(Job.ESTATE)
	if key=="antiques": return job_open(Job.ESTATE)
	if key=="tow": return step(Job.TOW)==1 and not tow_hooked
	if key=="garden": return world.starter_home
	if key=="ghost":
		return has_gear(Upgrade.GHOST_KIT) and ghost_day!=world.day and world.day_time>=world.CIVILIAN_EVENING and world.cemetery.ghost.visible
	var index := int(key.right(1))
	if key.begins_with("post_"): return job_open(Job.POST) and step(Job.POST)==index+1
	if key.begins_with("larry_"): return job_open(Job.LARRY) and step(Job.LARRY)==1 and index==larry_stop()
	if key.begins_with("estate_"): return job_open(Job.ESTATE) and step(Job.ESTATE)==index+1
	var bit := field_bit(key,index)
	return field_day!=world.day or (picked & (1<<bit))==0

func field_bit(key: String, index: int) -> int:
	if key.begins_with("forage_"): return index
	if key.begins_with("salvage_"): return FORAGE_STOPS.size()+index
	return FORAGE_STOPS.size()+SALVAGE_STOPS.size()+index

func refresh():
	for id in sites:
		sites[id].visible = ready(id)
	for i in range(ESTATE_POTS.size()):
		sites["economy_estate_%d" % i].visible = true
	cart.visible = step(Job.TOW)==1
	tether.visible = cart.visible and tow_hooked
	crop.visible = planted!=0
	crop.scale = Vector3.ONE if garden_ready() else Vector3(.75,.55,.75)
	if world.cemetery.ghost.visible:
		sites.economy_ghost.position = world.cemetery.ghost.position-Vector3.UP*.3

func update_tow(delta: float):
	if step(Job.TOW)!=1 or not tow_hooked: return
	var target: Vector3 = world.alien.position
	if not world.technology.outdoor_safe() or target.distance_to(cart.position)>TOW_MAX_DISTANCE:
		release_tow()
		return
	var difference := target-cart.position
	difference.y = 0.0
	var distance := difference.length()
	if distance>1.4:
		var movement := difference.normalized()*minf((distance-1.4),delta*4.55)
		var target_rotation := atan2(-movement.x,-movement.z)
		cart.rotation.y = lerp_angle(cart.rotation.y,target_rotation,minf(1.0,delta*9.0))
		cart.position = world.solid_walk(cart.position,movement)
		cart.position.y = world.ground_height(cart.position)
	var hook := cart.to_global(Vector3(0,.46,-.70))
	var hand := target+Vector3(0,.72,0)
	var span := hook.distance_to(hand)
	tether.visible = span>.08
	if tether.visible:
		tether.global_position = (hook+hand)*.5
		tether.look_at(hand,Vector3.UP if absf((hand-hook).normalized().dot(Vector3.UP))<.98 else Vector3.RIGHT)
		tether.scale = Vector3(.028,.028,span)
	if cart.position.distance_to(TOW_YARD)<2.25:
		work_steps[Job.TOW] = 2
		release_tow()
		cart.hide()
		notice("Cart recovered. Check in at the Auto Shop counter.")

func release_tow():
	tow_hooked = false
	tether.hide()

func end_day():
	if planted>0 and watered==0 and world.rain_today: watered = world.day

func prepare_day():
	release_tow()
	cart.position = tow_origin
	cart.rotation.y = 0.0

func notice(message: String):
	world.recycle_notice = message
	world.recycle_notice_time = 5.0
	world.refresh_recycling_hud()

func add_stock(item: int, amount: int = 1) -> bool:
	if stock[item]+amount>MAX_STOCK:
		notice("Your resale stock is full. Visit the Community Plaza booth.")
		return false
	stock[item] += amount
	return true

func examine(id: String):
	if not ready(id): return
	var key := id.trim_prefix("economy_")
	var index := int(key.right(1))
	match key:
		"garden": show_garden()
		"tow":
			tow_hooked = true
			notice("Tow line attached. Walk the cart to the Auto Shop’s forecourt.")
		"ghost":
			if not add_stock(Goods.ECTOPLASM): return
			ghost_day = world.day
			world.cemetery.banish_ghost()
			notice("Bottled ectoplasm added to resale stock. Get back to the gate!")
		"larry": show_field_job(Job.LARRY)
		"estate": show_field_job(Job.ESTATE)
		"antiques": show_restoration()
		_:
			if key.begins_with("post_"):
				work_steps[Job.POST] += 1
				notice("Parcel delivered. "+objective(Job.POST))
			elif key.begins_with("larry_"):
				work_steps[Job.LARRY] = 2
				notice("Sealed parcel collected. Return to Larry’s side door.")
			elif key.begins_with("estate_"):
				work_steps[Job.ESTATE] += 1
				notice("Planter tended. "+objective(Job.ESTATE))
			else:
				var item := Goods.FORAGE if key.begins_with("forage_") else (Goods.SALVAGE if key.begins_with("salvage_") else Goods.BOG_ARTIFACT)
				if not add_stock(item): return
				if field_day!=world.day:
					field_day = world.day
					picked = 0
				picked |= 1<<field_bit(key,index)
				notice(GOODS[item]+" added to resale stock.")
	refresh()

func objective(job: int) -> String:
	var current := step(job)
	match job:
		Job.POST:
			if current in [1,2,3]: return "Deliver the next parcel to "+POST_NAMES[current-1]+"."
			if current==4: return "Return to the Post Office counter for your pay."
			return "Ask the Post Office counter about a route. Shifts run 7 AM–6 PM."
		Job.TOW:
			if current==1:
				return "Walk the delivery cart to the Auto Shop’s forecourt." if tow_hooked else "Attach the tow line to the stalled cart near the Used Cars lot."
			if current==2: return "Return to the Auto Shop counter for your pay."
			return "Ask the Auto Shop counter about a stalled delivery cart."
		Job.LARRY:
			if current==1: return "Pick up Larry’s parcel "+["outside the Flea Market.","near the warehouse-road bus stop."][larry_stop()]
			if current==2: return "Take the sealed parcel back to Larry’s side door."
			return "Check the side door beside the Laundromat from dusk until midnight."
		Job.ESTATE:
			if current in [1,2,3]: return "Tend planter %d of 3 along the walkway outside the estate gate." % current
			if current==4: return "Check in at the Westwood Estates garden desk for your pay."
			return "Ask about a garden shift outside the Westwood Estates gate, 7 AM–6 PM."
	return ""

func offer_end(job: int) -> int:
	return 4 if job in [Job.POST,Job.ESTATE] else 2

func start_or_finish(job: int):
	if not job_open(job): return
	var current := step(job)
	if current==offer_end(job):
		work_steps[job] += 1
		world.recycling_cash = (world.cash_cents()+JOB_WAGES[job])/100.0
		notice("%s paid $%.2f." % [JOB_NAMES[job],JOB_WAGES[job]/100.0])
	elif current==0:
		work_days[job] = world.day
		work_steps[job] = 1
		if job==Job.TOW: prepare_day()
		notice(objective(job))
	refresh()

func job_action(job: int) -> String:
	if not job_open(job): return "Off shift"
	var current := step(job)
	if current==0: return "Accept • $%.2f" % (JOB_WAGES[job]/100.0)
	if current==offer_end(job): return "Collect $%.2f" % (JOB_WAGES[job]/100.0)
	if current>offer_end(job): return "Paid today"
	return "In progress"

func job_available(job: int) -> bool:
	return job_open(job) and step(job) in [0,offer_end(job)]

func job_words(job: int) -> String:
	return "This shift is complete. Check back tomorrow." if step(job)>offer_end(job) else objective(job)

func show_field_job(job: int):
	var journal = world.technology
	var heading := "Larry’s side door" if job==Job.LARRY else "Westwood Estates"
	journal.open_panel(heading,JOB_NAMES[job],job_words(job))
	journal.add_choice(job_action(job),field_job_action.bind(job),not job_available(job))
	journal.add_choice("Close",journal.close_panel)

func field_job_action(job: int):
	var id := "economy_larry" if job==Job.LARRY else "economy_estate"
	if not world.technology.outdoor_safe() or world.technology.field_distance(id)>=2.2: return
	start_or_finish(job)
	show_field_job(job)

func show_restoration():
	var journal = world.technology
	journal.open_panel("Old Town restoration bench","","The Historical Society sets out one damaged antique each day. Use one piece of scrap metal to fix it, then take it to your booth.")
	journal.add_choice("Restored today" if restoration_day==world.day else "Restore with one scrap metal",restore_antique,
		restoration_day==world.day or world.collected_litter[3]<1 or stock[Goods.ANTIQUE]>=MAX_STOCK)
	journal.add_choice("Close",journal.close_panel)

func restore_antique():
	if not world.technology.outdoor_safe() or world.technology.field_distance("economy_antiques")>=2.2 or not job_open(Job.ESTATE): return
	if restoration_day!=world.day and world.collected_litter[3]>0 and add_stock(Goods.ANTIQUE):
		world.collected_litter[3] -= 1
		restoration_day = world.day
		notice("Restored antique added to resale stock.")
	show_restoration()

func rent_due(property: int) -> int:
	var paid: int = rent_dates[property]
	return (world.day-paid)*PROPERTIES[property][2] if paid>0 else 0

func buy_property(property: int) -> bool:
	if rent_dates[property]>0 or not spend(PROPERTIES[property][1]): return false
	rent_dates[property] = world.day
	return true

func collect_rent(property: int) -> bool:
	var income := rent_due(property)
	if income<=0: return false
	rent_dates[property] = world.day
	world.bank_cents += income
	return true

func show_garden():
	var journal = world.technology
	var words := "Plant seeds from Trail Outfitters. Water them and come back the next day, or let rain water them for you."
	var label := "Plant seeds (%d)" % seeds
	var unavailable := seeds==0
	if planted>0:
		words = "The garden is growing. Bring the harvest to your Community Plaza booth."
		label = "Harvest three produce" if garden_ready() else "Water the garden"
		unavailable = not garden_ready() and watered>0
	journal.open_panel("Kitchen garden","At your home lot",words)
	journal.add_choice(label,garden_action,unavailable)
	journal.add_choice("Close",journal.close_panel)

func garden_action():
	if not world.technology.outdoor_safe() or not world.starter_home or world.technology.field_distance("economy_garden")>=2.2: return
	if planted==0 and seeds>0:
		seeds -= 1
		planted = world.day
		if world.rain_today: watered = world.day
	elif garden_ready():
		if add_stock(Goods.PRODUCE,3):
			planted = 0
			watered = 0
			notice("Harvested three produce for the Community Plaza booth.")
	elif planted>0 and watered==0:
		watered = world.day
	refresh()
	show_garden()

func show_ledger():
	var journal = world.technology
	var words := "Cash $%.2f. Carry resale stock to the booth outside the Community Center." % (world.cash_cents()/100.0)
	journal.open_panel("Work and trade","Town economy",words)
	journal.add_choice("Work routes",show_routes)
	journal.add_choice("Resale stock",show_stock)
	journal.add_choice("Where to find stock",show_stock_sources)
	journal.add_choice("Owned outfits",show_wardrobe)
	journal.add_choice("PDA home",world.pda.show_home)

func show_routes():
	var journal = world.technology
	journal.open_panel("Work routes","","\n".join([job_words(Job.POST),job_words(Job.TOW),job_words(Job.LARRY),job_words(Job.ESTATE)]))
	journal.add_choice("Back",show_ledger)

func show_stock_sources():
	var journal = world.technology
	journal.open_panel("Resale stock","Where to look","Forage along Pinewatch’s trails. Look for salvage near the Auto Shop and Quarry, relics along the Forgotten Town boardwalks, and antiques at the Old Town restoration bench or the Flea Market. Trail Outfitters sells seeds and the Spirit Lantern.")
	journal.add_choice("Back",show_ledger)

func show_stock():
	var rows := PackedStringArray()
	for i in range(world.crate_goods.size()):
		rows.append("%s  ×%d" % [world.crate_names[i],world.crate_goods[i]])
	for i in range(stock.size()):
		rows.append("%s  ×%d" % [GOODS[i],stock[i]])
	var journal = world.technology
	journal.open_panel("Resale stock","Community Plaza booth • 9 AM–6 PM","\n".join(rows))
	journal.add_choice("Back",show_ledger)

func outfit_colors(colors: Array) -> Array:
	if outfit>=0:
		colors[0] = OUTFITS[outfit][2]
		colors[4] = OUTFITS[outfit][3]
	return colors

func show_wardrobe():
	var journal = world.technology
	journal.open_panel("Owned outfits","","Outfits from Trail Outfitters have no effect on movement.")
	journal.add_choice("Custom clothes",equip_from_pda.bind(-1),outfit<0)
	for i in range(OUTFITS.size()):
		if outfits&(1<<i): journal.add_choice(OUTFITS[i][0],equip_from_pda.bind(i),outfit==i)
	journal.add_choice("Back",show_ledger)

func equip_from_pda(index: int):
	if not world.technology.field_safe(): return
	equip(index)
	show_wardrobe()

func equip(index: int):
	if index>=0 and (index>=OUTFITS.size() or outfits&(1<<index)==0): return
	outfit = index
	world.paint_player_appearance()

func show_addons():
	var journal = world.technology
	journal.open_panel("Workstation upgrades","Cash $%.2f" % (world.cash_cents()/100.0),"Parts from the workshop can improve your assembled gadgets.")
	for index in [Upgrade.PROCESSOR,Upgrade.SHIELD]:
		var label: String = UPGRADES[index]+" • $%.2f" % (UPGRADE_PRICES[index]/100.0)
		journal.add_choice(label,show_addon.bind(index))
	journal.add_choice("Back",journal.show_workbench)

func show_addon(index: int):
	var journal = world.technology
	journal.open_panel("Workstation upgrades",UPGRADES[index],UPGRADE_DETAILS[index])
	journal.add_choice("Installed" if has_gear(index) else "Install • $%.2f" % (UPGRADE_PRICES[index]/100.0),
		install_addon.bind(index),has_gear(index) or journal.unlocked==0 or world.cash_cents()<UPGRADE_PRICES[index])
	if journal.unlocked==0: journal.description.text += "\nAssemble a gadget before installing upgrades."
	journal.add_choice("Back",show_addons)

func install_addon(index: int):
	if not world.escape_pod.inside or world.technology.unlocked==0: return
	buy_gear(index)
	show_addon(index)

func buy_gear(index: int) -> bool:
	if has_gear(index) or not spend(UPGRADE_PRICES[index]): return false
	gear |= 1<<index
	return true

func spend(price: int) -> bool:
	var cash: int = world.cash_cents()
	if cash<price: return false
	world.recycling_cash = (cash-price)/100.0
	world.refresh_recycling_hud()
	return true

func snapshot() -> Dictionary:
	return {"stock":stock.duplicate(),"dates":work_days.duplicate(),"steps":work_steps.duplicate(),
		"cart_at":cart.position,"gear":gear,"outfits":outfits,"outfit":outfit,"field_day":field_day,"picked":picked,
		"antique_day":antique_day,"restoration_day":restoration_day,"rent_dates":rent_dates.duplicate(),"ghost_day":ghost_day,"seeds":seeds,"planted":planted,"watered":watered}

func valid_snapshot(data: Variant, day: int) -> bool:
	if not data is Dictionary: return false
	if data.is_empty(): return true
	for key in ["stock","dates","steps"]:
		var list: Variant = data.get(key)
		var expected := GOODS.size() if key=="stock" else JOB_NAMES.size()
		if not list is Array or list.size()!=expected: return false
		for i in range(list.size()):
			var limit := MAX_STOCK if key=="stock" else (day if key=="dates" else offer_end(i)+1)
			if not list[i] is int or list[i]<0 or list[i]>limit: return false
	for i in range(JOB_NAMES.size()):
		if (data.dates[i]==0)!=(data.steps[i]==0): return false
	for key in ["field_day","antique_day","restoration_day","ghost_day","planted","watered"]:
		if not data.get(key) is int or data[key]<0 or data[key]>day: return false
	var cart_at: Variant = data.get("cart_at",tow_origin)
	if not cart_at is Vector3 or not cart_at.is_finite() or absf(cart_at.x)>world.MAP_HALF_WIDTH or absf(cart_at.z)>world.MAP_HALF_DEPTH: return false
	var dates: Variant = data.get("rent_dates")
	if not dates is Array or dates.size()!=PROPERTIES.size(): return false
	for date in dates:
		if not date is int or date<0 or date>day: return false
	if data.watered>0 and (data.planted==0 or data.watered<data.planted): return false
	for key in ["gear","outfits","outfit","picked","seeds"]:
		if not data.get(key) is int: return false
	if data.gear not in range(1<<UPGRADES.size()) or data.outfits not in range(1<<OUTFITS.size()): return false
	if data.outfit not in range(-1,OUTFITS.size()) or (data.outfit>=0 and data.outfits&(1<<data.outfit)==0): return false
	if data.picked not in range(1<<(FORAGE_STOPS.size()+SALVAGE_STOPS.size()+BOG_FINDS.size())) or (data.field_day==0 and data.picked!=0): return false
	return data.seeds in range(13)

func restore(data: Dictionary):
	stock = data.get("stock",[0,0,0,0,0,0]).duplicate()
	work_days = data.get("dates",[0,0,0,0]).duplicate()
	work_steps = data.get("steps",[0,0,0,0]).duplicate()
	gear = data.get("gear",0)
	outfits = data.get("outfits",0)
	outfit = data.get("outfit",-1)
	field_day = data.get("field_day",0)
	picked = data.get("picked",0)
	antique_day = data.get("antique_day",0)
	restoration_day = data.get("restoration_day",0)
	rent_dates = data.get("rent_dates",[0,0]).duplicate()
	ghost_day = data.get("ghost_day",0)
	seeds = data.get("seeds",0)
	planted = data.get("planted",0)
	watered = data.get("watered",0)
	prepare_day()
	if step(Job.TOW)==1: cart.position = data.get("cart_at",tow_origin)
	refresh()
