extends RefCounted

const WorldExpansion := preload("res://WorldExpansion.gd")

const Pod := preload("res://EscapePod.gd")
const Market := preload("res://NeithMarket.gd")
const Hall := preload("res://HistoryHall.gd")
const SHARD_LIMIT := 999
const BUY_CENTS := 200
const SELL_CENTS := 100
const DAILY_TRADES := 4
const RECALL_COIL := 1
const HOLO_VEIL := 2
const RELAY_ALCOVE := 4
const BASE_FIRMWARE := 0
const SIGNAL_BUFFER := 1
const TRAIL_GUIDE := 2
const FIRMWARE := [
	{"name":"v1.0 Field OS","price":0,"effect":"Quest guidance and live field messages."},
	{"name":"v1.1 Signal Buffer","price":4,"effect":"Messages stay up 50% longer. Replay the last message from Firmware."},
	{"name":"v1.2 Trail Guide","price":8,"effect":"Keep Signal Buffer and spot tracked waypoints from 38 m. The robot calls out when you get close."},
]
const EQUIPMENT := [
	{"id":RECALL_COIL,"name":"Recall coil","shards":8,"cash":300,"effect":"Charge your recall in 3.2 seconds. A witness can still interrupt it."},
	{"id":HOLO_VEIL,"name":"Holo veil","shards":6,"cash":0,"effect":"Use once per day from the robot’s Firmware screen to steady your nighttime disguise for 34 seconds."},
	{"id":RELAY_ALCOVE,"name":"Relay alcove","shards":12,"cash":600,"effect":"Open a new room in your pod with a Lost & Found terminal and the Neith convoy archive."},
]
const JOBS := [
	{"name":"Borrowed compressor","kind":"Emergency repair","sender":"Drift / signed",
		"brief":"My air sampler failed. Retrieve the spare from the Old Foundry Yard, then fit it to my relay near the West Woods trail.",
		"pay":5,"steps":[[Vector3(-155.1,0,101.9),"Take spare compressor","Old Foundry Yard"],[Vector3(-225.0,0,72.5),"Fit spare to relay","West Woods trail"]]},
	{"name":"The brass lens","kind":"Evidence recovery","sender":"Moth / signed",
		"brief":"Area 51 swept the east bank. A brass lens from our convoy is still on the north boardwalk. Pick it up and bring it back to a relay.",
		"pay":5,"steps":[[(Vector3(114.0,0,-146.8)+WorldExpansion.EASTBANK_SHIFT),"Recover brass lens","Eastbank north boardwalk"]]},
	{"name":"A parcel for Iven","kind":"Secret delivery","sender":"Sera / signed",
		"brief":"The hill receiver left a sealed parcel at the cliffs trailhead. Bring it to Iven at the Undermarket relay.",
		"pay":4,"steps":[[Vector3(-25.1,0,-85.2),"Pick up sealed parcel","Northside Cliffs trailhead"]]},
	{"name":"An open door","kind":"Rescue","sender":"Kite / signed",
		"brief":"An evacuee named Venn is waiting by the edge of the Old Town road. Escort them to the end of the wall, where a resident offered shelter.",
		"pay":6,"steps":[[(Vector3(-242.0,0,-58.0)+WorldExpansion.OLD_TOWN_SHIFT),"Meet Venn","Old Town road"],[(Vector3(-242.0,0,-50.0)+WorldExpansion.OLD_TOWN_SHIFT),"Escort Venn to shelter","Old Town road"]]},
	{"name":"Objects that sing","kind":"Human research","sender":"Iven / signed",
		"brief":"Record a human bell and a ferry striker. Some of us are trying to rebuild the sound of the departure bells on Neith.",
		"pay":4,"steps":[[Vector3(14.5,0,60.6),"Record plaza bell","Community plaza"],[(Vector3(204.7,0,-90.6)+WorldExpansion.EASTBANK_SHIFT),"Record ferry striker","Eastbank tackle shop"]]},
	{"name":"Unclaimed pod core","kind":"Evidence recovery","sender":"Emergency broadcast / unsigned",
		"brief":"A stranger promises a large payout for collecting a pod core near the Cemetery gate. The packet has no convoy signature.",
		"pay":11,"steps":[[Vector3(-205.2,0,18.3),"Check unclaimed pod core","Cemetery gate"]]},
]
const DELIVERY := 2
const RESCUE := 3
const DECOY := 5
const ORIGIN_LOG := "We came from Neith, a small moon of Venus. When Venus pulled Neith in, the departure bells sounded across the whole moon. Every ship that could fly launched. The last pods watched our home disappear.\n\nOur fleet broke apart on the crossing. Survivors fell to Earth in different years and took human names. Lost & Found is how we find each other again."
const CONVOY_LOG := "The last lift from Neith carried families, instruments, seeds, and the names of people still on the ground. Survivors set Pyrite Shards aside so a newcomer could trade before they knew Earth's money. Ossa still weighs every shard by hand."

var world: Node3D
var market := Market.new()
var prompt: Button
var cache: Node3D
var follower: Node3D
var site_positions: Array[Array] = []
var connected := false
var shards := 0
var gear := 0
var firmware := BASE_FIRMWARE
var job := -1
var step := 0
var settled_day := 0
var trade_day := 0
var trade_count := 0
var veil_day := 0

func setup(game: Node3D, root: Control):
	world = game
	prompt = world.escape_pod.make_button(root,Control.PRESET_CENTER_BOTTOM,Vector2(-141,-78))
	prompt.size.x = 282
	prompt.pressed.connect(use_surface)
	for entry: Dictionary in JOBS:
		var stops := []
		for station: Array in entry.steps:
			var at: Vector3 = world.clear_item_position(station[0])
			stops.append(Vector3(at.x,world.ground_height(at),at.z) if at.is_finite() else station[0])
		site_positions.append(stops)
	cache = Node3D.new()
	world.add_child(cache)
	world.room_piece(cache,Vector3(0,.24,0),Vector3(.55,.48,.43),Color("#44585f"))
	market.glow(cache,Vector3(0,.44,.214),Vector3(.19,.061,.025),Market.GOLD)
	cache.hide()
	follower = Node3D.new()
	world.add_child(follower)
	world.build_cozy_person(follower,Color("#8a7969"))
	market.label(follower,Vector3(0,1.98,0),"Venn",Market.MINT,32,.009)
	follower.hide()

func has_gear(flag: int) -> bool:
	return gear&flag!=0

func recall_seconds() -> float:
	return 3.2 if has_gear(RECALL_COIL) else 4.6

func at_market() -> bool:
	return world.active_business==world.NEITH_MARKET

func at_stall(stall: int) -> bool:
	return at_market() and market.nearest_stall(world.alien.position-Market.ROOM)==stall and world.technology.field_safe()

func at_relay() -> bool:
	if at_stall(2): return true
	if not world.escape_pod.inside or not world.technology.field_safe(): return false
	var local: Vector3 = world.alien.position-Pod.ORIGIN
	return world.escape_pod.near_radio(local) or world.escape_pod.near_alcove(local)

func wallet() -> String:
	return "Pyrite Shards %d  •  Cash $%.2f" % [shards,world.cash_cents()/100.0]

func show_origin():
	if not connected and not at_relay(): return
	var ui = world.technology
	ui.open_panel("Neith evacuation log","Lost & Found • Convoy archive",ORIGIN_LOG)
	ui.widen_note()
	if connected:
		ui.add_choice("Back to Lost & Found",show_board)
	else:
		ui.add_choice("Send convoy greeting",join)
	ui.add_choice("Close",ui.close_panel)

func show_alcove():
	if not at_relay() or not has_gear(RELAY_ALCOVE): return
	var ui = world.technology
	ui.open_panel("Relay alcove","Neith convoy archive",CONVOY_LOG)
	ui.add_choice("Lost & Found",show_board)
	ui.add_choice("Close",ui.close_panel)

func join():
	if connected or not at_relay(): return
	connected = true
	show_board()

func show_board():
	if not connected:
		show_origin()
		return
	var ui = world.technology
	ui.open_panel("Alien Lost & Found",wallet(),"")
	if job>=0:
		ui.add_choice("Active • "+JOBS[job].name,show_job.bind(job))
	elif settled_day!=world.day and at_relay():
		for index in offers():
			ui.add_choice(JOBS[index].name,show_job.bind(index))
	else:
		ui.description.text = "Check back tomorrow for more jobs." if settled_day==world.day else "Pick up a job at your pod or from Iven at the market."
		ui.description.show()
	var row = ui.add_row()
	if world.active_business<0:
		ui.add_choice("Map History Hall",map_hatch,false,row)
	ui.add_choice("Neith evacuation log",show_origin,false,row)
	ui.add_choice("Back to quests",ui.show_quests)

func offers() -> Array[int]:
	var first := posmod(world.day-1,DECOY)
	return [first, DECOY if world.day%3==0 else (first+2)%DECOY]

func show_job(index: int):
	if not connected or index not in range(JOBS.size()): return
	var assignment: Dictionary = JOBS[index]
	var ui = world.technology
	var words: String = assignment.brief
	var caption: String = "%d Pyrite Shards • %s" % [assignment.pay,assignment.sender]
	if job==index and finished():
		words = "Bring the parcel to Iven below History Hall. The hatch is at the back." if index==DELIVERY else "Pick up your reward at the pod or from Iven."
	elif job==index:
		caption = assignment.steps[step][1]
		words = assignment.steps[step][2]
	ui.open_panel(assignment.name,caption,words)
	if job==index:
		if finished():
			ui.add_choice("Collect %d Pyrite Shards" % assignment.pay,claim,not can_claim())
			if job==DELIVERY and world.active_business<0:
				ui.add_choice("Map History Hall",ui.goals.map_objective.bind(ui.goals.LOST_FOUND))
			elif not can_claim() and world.active_business<0:
				ui.add_choice("Show on map",ui.goals.map_objective.bind(ui.goals.LOST_FOUND))
		elif world.active_business<0:
			ui.add_choice("Show on map",ui.goals.map_objective.bind(ui.goals.LOST_FOUND))
	elif job<0 and settled_day!=world.day and at_relay() and index in offers():
		ui.add_choice("Accept assignment",accept.bind(index))
	var row = ui.add_row()
	if job==index and at_relay(): ui.add_choice("Drop assignment",drop_job,false,row)
	ui.add_choice("Back to Lost & Found",show_board,false,row)

func accept(index: int):
	if not connected or not at_relay() or job>=0 or settled_day==world.day or index not in offers(): return
	job = index
	step = 0
	var goals = world.technology.goals
	if goals.discover(goals.LOST_FOUND,true): goals.track_quest(goals.LOST_FOUND)
	update_sites()
	show_job(index)

func finished() -> bool:
	return job>=0 and step>=JOBS[job].steps.size()

func claim():
	if not can_claim(): return
	var assignment: Dictionary = JOBS[job]
	if shards+assignment.pay>SHARD_LIMIT:
		world.disguise.note("Spend some Pyrite Shards before collecting this reward.")
		return
	if not world.lan_coop.is_guest(): shards += assignment.pay
	clear_job()
	var ui = world.technology
	ui.open_panel("Payment received",wallet(),"Iven’s relay confirms the handoff.")
	ui.add_choice("Back to Lost & Found",show_board)

func can_claim() -> bool:
	return finished() and (at_stall(2) if job==DELIVERY else at_relay())

func drop_job():
	if not at_relay() or job<0: return
	if not finished(): world.adventure.casebook.clear_location(target())
	clear_job(false)
	show_board()

func clear_job(settle: bool = true):
	job = -1
	step = 0
	if settle: settled_day = world.day
	update_sites()

func map_hatch():
	world.adventure.casebook.pin_location(Hall.DOOR,"History Hall • Rear hatch")

func target() -> Vector3:
	return site_positions[job][step]

func can_reach() -> bool:
	return world.technology.outdoor_safe() and not world.technology.panel.visible \
		and not world.shop_life.panel.visible and not world.house_co_owner.panel.visible

func surface_action() -> String:
	if not connected or not can_reach(): return ""
	if job<0 or finished() or world.alien.position.distance_to(target())>=1.19: return ""
	if job==RESCUE and step==1 and follower.position.distance_to(world.alien.position)>2.7:
		return ""
	return JOBS[job].steps[step][1]

func use_surface():
	var action := surface_action()
	if action.is_empty(): return
	prompt.hide()
	var arrived := target()
	world.adventure.casebook.clear_location(arrived)
	if job==DECOY:
		clear_job()
		world.area51.task_force.grace = 0.0
		world.disguise.report(arrived,"Men in Black decoy • Agents are closing in",5)
		return
	step += 1
	update_sites()
	if finished():
		var handoff := "Deliver the parcel to Iven below History Hall." if job==DELIVERY else "Collect your payment at a relay."
		world.disguise.note("Lost & Found • "+handoff,7.0)
	else:
		world.disguise.note("Lost & Found • "+str(JOBS[job].steps[step][1]),7.0)

func update_sites():
	if not is_instance_valid(cache): return
	var active := job>=0 and not finished()
	cache.visible = active and not (job==RESCUE and step==0)
	if cache.visible: cache.position = target()
	follower.visible = active and job==RESCUE
	if follower.visible: follower.position = site_positions[RESCUE][0]

func tick(delta: float):
	var action := surface_action()
	prompt.visible = not action.is_empty()
	if prompt.visible: world.adventure.hide_action()
	prompt.text = action
	if not follower.visible or step==0 or not can_reach(): return
	var offset: Vector3 = world.alien.position-follower.position
	if offset.length()<1.45 or offset.length()>14.0:
		world.animate_walking_pose(follower,0.0)
		return
	follower.position = world.solid_walk(follower.position,offset.limit_length(3.4*delta))
	follower.rotation.y = atan2(offset.x,offset.z)
	world.animate_walking_pose(follower,sin(world.clock*10.0)*.49)

func market_actions() -> Array:
	var local: Vector3 = world.alien.position-Market.ROOM
	var stall := market.nearest_stall(local)
	var trade: String = Market.ACTIONS[stall] if stall>=0 else ""
	return [trade,"","Return to History Hall" if local.z>2.65 and absf(local.x)<1.25 else ""]

func market_action(index: int):
	var label: String = market_actions()[index]
	if label.is_empty() or world.technology.panel.visible or not world.technology.field_safe(): return
	if index==2:
		world.return_to_history_hall()
		return
	match market.nearest_stall(world.alien.position-Market.ROOM):
		0: show_trade()
		1: show_gear()
		2: show_board()

func trade_left() -> int:
	return DAILY_TRADES-(trade_count if trade_day==world.day else 0)

func show_trade():
	if not at_stall(0): return
	var ui = world.technology
	ui.open_panel("Ossa • Currency trader",wallet(),"%d trades left today." % trade_left())
	ui.add_choice("Buy 1 shard for $2.00",exchange.bind(true),trade_left()==0 or world.cash_cents()<BUY_CENTS or shards==SHARD_LIMIT)
	ui.add_choice("Sell 1 shard for $1.00",exchange.bind(false),trade_left()==0 or shards==0)
	ui.add_choice("Close",ui.close_panel)

func exchange(buy: bool):
	if not at_stall(0) or trade_left()==0: return
	if buy:
		if shards==SHARD_LIMIT or not world.town_economy.spend(BUY_CENTS): return
		shards += 1
	else:
		if shards==0: return
		shards -= 1
		world.recycling_cash = (world.cash_cents()+SELL_CENTS)/100.0
		world.refresh_recycling_hud()
	trade_count = DAILY_TRADES-trade_left()+1
	trade_day = world.day
	show_trade()

func show_gear():
	if not at_stall(1): return
	var ui = world.technology
	ui.open_panel("Sera • Relay outfitter",wallet(),"")
	for index in range(EQUIPMENT.size()):
		var item: Dictionary = EQUIPMENT[index]
		ui.add_choice(item.name+(" ✓" if has_gear(item.id) else ""),show_item.bind(index))
	var footer: HBoxContainer = ui.add_row()
	ui.add_choice("Robot firmware",show_firmware_shop,false,footer)
	ui.add_choice("Close",ui.close_panel,false,footer)

func show_item(index: int):
	if not at_stall(1) or index not in range(EQUIPMENT.size()): return
	var item: Dictionary = EQUIPMENT[index]
	var ui = world.technology
	var price := "%d Pyrite Shards" % item.shards
	if item.cash>0: price += " + $%.2f" % (item.cash/100.0)
	ui.open_panel(item.name,"Installed" if has_gear(item.id) else price,item.effect)
	if not has_gear(item.id):
		ui.add_choice("Buy and install",buy_gear.bind(index),shards<item.shards or world.cash_cents()<item.cash)
	ui.add_choice("Back to outfitter",show_gear)

func buy_gear(index: int):
	if not at_stall(1) or index not in range(EQUIPMENT.size()): return
	var item: Dictionary = EQUIPMENT[index]
	if has_gear(item.id) or shards<item.shards or not world.town_economy.spend(item.cash): return
	shards -= item.shards
	gear |= item.id
	world.escape_pod.sync_alcove()
	show_item(index)

func show_firmware_shop():
	if not at_stall(1): return
	var ui = world.technology
	ui.open_panel("Sera’s firmware counter",wallet(),"Installed  •  "+str(FIRMWARE[firmware].name),true)
	for version in range(SIGNAL_BUFFER,FIRMWARE.size()):
		var name: String = FIRMWARE[version].name
		if version<=firmware: name += "  ✓"
		ui.add_choice(name,show_firmware_version.bind(version))
	ui.add_choice("Back to outfitter",show_gear)

func show_firmware_version(version: int):
	if not at_stall(1) or version not in range(SIGNAL_BUFFER,FIRMWARE.size()): return
	var ui = world.technology
	var cost := upgrade_cost(version)
	var subtitle := "%d Pyrite Shards" % cost
	if version<=firmware:
		subtitle = "Installed" if version==firmware else "Included in "+str(FIRMWARE[firmware].name)
	ui.open_panel(FIRMWARE[version].name,subtitle,FIRMWARE[version].effect,true)
	if version>firmware:
		ui.add_choice("Buy firmware",buy_firmware.bind(version),shards<cost)
	ui.add_choice("Back to firmware",show_firmware_shop)

func upgrade_cost(version: int) -> int:
	return maxi(0,int(FIRMWARE[version].price)-int(FIRMWARE[firmware].price))

func buy_firmware(version: int):
	if not at_stall(1) or version not in range(firmware+1,FIRMWARE.size()): return
	var cost := upgrade_cost(version)
	if shards<cost: return
	shards -= cost
	firmware = version
	show_firmware_version(version)

func activate_veil():
	if not has_gear(HOLO_VEIL) or veil_day==world.day or not world.technology.outdoor_safe(): return
	veil_day = world.day
	world.disguise.calibrate()
	world.disguise.note("Holo veil active • Your disguise is steadier for 34 seconds.",7.0)
	world.technology.close_panel()

func snapshot() -> Dictionary:
	return {"connected":connected,"shards":shards,"gear":gear,"firmware":firmware,"job":job,"step":step,
		"settled_day":settled_day,"trade_day":trade_day,"trade_count":trade_count,"veil_day":veil_day}

func valid_snapshot(data: Variant, day: int) -> bool:
	if not data is Dictionary: return false
	if not data.get("connected",false) is bool: return false
	var version: Variant = data.get("firmware",BASE_FIRMWARE)
	if not version is int or version not in range(FIRMWARE.size()): return false
	for field: String in ["settled_day","trade_day","veil_day"]:
		var date: Variant = data.get(field,0)
		if not date is int or date<0 or date>day: return false
	var limits := {"shards":Vector2i(0,SHARD_LIMIT),"gear":Vector2i(0,7),"job":Vector2i(-1,JOBS.size()-1),
		"step":Vector2i(0,2),"trade_count":Vector2i(0,DAILY_TRADES)}
	for field: String in limits:
		var value: Variant = data.get(field,-1 if field=="job" else 0)
		if not value is int or value<limits[field].x or value>limits[field].y: return false
	var saved_job: int = data.get("job",-1)
	var saved_step: int = data.get("step",0)
	if saved_job<0: return saved_step==0
	return data.get("connected",false) and saved_step<=JOBS[saved_job].steps.size() and (saved_job!=DECOY or saved_step==0)

func restore(data: Dictionary):
	connected = data.get("connected",false)
	shards = data.get("shards",0)
	gear = data.get("gear",0)
	firmware = data.get("firmware",BASE_FIRMWARE)
	job = data.get("job",-1)
	step = data.get("step",0)
	settled_day = data.get("settled_day",0)
	trade_day = data.get("trade_day",0)
	trade_count = data.get("trade_count",0)
	veil_day = data.get("veil_day",0)
	world.escape_pod.sync_alcove()
	update_sites()
