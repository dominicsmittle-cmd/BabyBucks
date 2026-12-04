extends RefCounted

enum FirstSale { WAITING, ACTIVE, COMPLETE }

const CASH_TARGET := 10000
var world: Node3D
var best_balance := 0
var market_orders := 0
var booth_sales := 0
var first_sale := FirstSale.WAITING

func setup(game: Node3D):
	world = game

func observe_balance(cents: int):
	best_balance = maxi(best_balance,clampi(cents,0,CASH_TARGET))

func record_trade(order: bool):
	if order: market_orders += 1
	else: booth_sales += 1

func start_first_sale():
	if first_sale!=FirstSale.WAITING: return
	if booth_sales>0:
		first_sale = FirstSale.COMPLETE
		return
	first_sale = FirstSale.ACTIVE
	world.add_crate_stock(0,1,0.0)
	if world.technology.tracked_quest.is_empty(): world.technology.tracked_quest = "first_sale"

func first_sale_objective() -> String:
	if first_sale!=FirstSale.ACTIVE: return ""
	if world.weekly_market.booth_open(): return "Your First Sale • Visit the Community Plaza booth"
	return "Your First Sale • The booth opens 9 AM–6 PM"

func complete_first_sale() -> bool:
	if first_sale!=FirstSale.ACTIVE: return false
	first_sale = FirstSale.COMPLETE
	if world.technology.tracked_quest=="first_sale": world.technology.tracked_quest = ""
	return true

func show_first_sale():
	var notes = world.technology
	var subtitle := "Community Plaza booth • 9 AM–6 PM"
	var words := "Ellis gave you a Mystery DVD. Head south from your lot to Community Plaza, behind the Community Center bus stop. Your booth is outside the Community Center. When a shopper walks up, choose an item to sell."
	if first_sale==FirstSale.COMPLETE:
		subtitle = "Completed"
		words = "You made your first sale. Ask the Post Office counter for a paid delivery route, or check Work and trade for more jobs."
	notes.open_panel("Your First Sale",subtitle,words)
	if first_sale==FirstSale.ACTIVE: notes.add_tracking("first_sale",show_first_sale)
	if first_sale==FirstSale.COMPLETE: notes.add_choice("Work and trade",world.town_economy.show_ledger)
	notes.add_choice("Back to active quests",show_active)

func reputation() -> int:
	var regard := 0
	for id in world.social.opinions:
		regard += world.social.opinion(id)
	return clampi(50+clampi(regard,-50,50)+mini(25,market_orders*2+booth_sales),0,100)

func reputation_title(score: int) -> String:
	if score>=85: return "Pillar of the community"
	if score>=65: return "Welcome neighbor"
	if score>=45: return "Getting known"
	if score>=25: return "On thin ice"
	return "Under suspicion"

func show_home():
	var notes = world.technology
	if not notes.field_safe(): return
	var objective: String = notes.quest_objective()
	var line := "I’m your ship’s assistant, patched into your head. I’ll keep track of your leads while you explore."
	if not objective.is_empty(): line = "I’m tracking this for you.\n"+objective
	notes.open_panel("PDA","Personal Digital Assistant",line)
	notes.add_choice("Active quests",show_active)
	notes.add_choice("Goals",show_goals)
	notes.add_choice("Work and trade",world.town_economy.show_ledger)
	notes.add_choice("Community reputation",show_reputation)
	notes.add_choice("Alien field notes",notes.show_notes if notes.found else notes.show_crash_lead)
	notes.add_choice("Traveling merchant",world.plaza_merchant.show_calendar)

func show_active():
	var notes = world.technology
	var world_jobs: Array[Dictionary] = []
	if first_sale==FirstSale.ACTIVE:
		world_jobs.append({"name":"Your First Sale","open":show_first_sale})
	if notes.west.quarry_step>0:
		world_jobs.append({"name":"Quarry survey","open":notes.show_west_quest.bind(true)})
	if notes.west.ruins_started and not notes.west.ruins_paid:
		world_jobs.append({"name":"Ruins investigation","open":notes.show_west_quest.bind(false)})
	var south = world.southside
	if south.job_day==world.day and south.job_stage in [south.Job.ACTIVE,south.Job.PICKUP]:
		world_jobs.append({"name":"Southside night work","open":notes.show_night_work})
	if not world.social.job.is_empty():
		world_jobs.append({"name":"Neighbor job","open":notes.show_neighbor_jobs})
	if world.weekly_market.is_open() or notes.tracked_quest=="market":
		world_jobs.append({"name":"Community Market","open":world.weekly_market.show_orders.bind(true)})
	var ledger = world.town_economy
	for job in range(ledger.JOB_NAMES.size()):
		if ledger.step(job) in range(1,ledger.offer_end(job)+1):
			world_jobs.append({"name":ledger.JOB_NAMES[job],"open":ledger.show_routes})
	var leads := 0
	for i in range(notes.FINISH.size()):
		if notes.stage[i]>0 and notes.stage[i]<notes.FINISH[i]: leads += 1
	var subtitle := "%d town activities • %d ship leads" % [world_jobs.size(),leads]
	var line := notes.quest_objective() as String
	if line.is_empty():
		line = "Choose an activity to check the next step." if world_jobs.size()+leads>0 else "I have no active quests to report. Browse the town leads to pick one up."
	notes.open_panel("Active quests",subtitle,line)
	for entry in world_jobs:
		notes.add_choice(entry.name,entry.open)
	if leads>0: notes.add_choice("Active ship leads",show_active_ship_leads)
	notes.add_choice("Browse quests",notes.show_journal)
	notes.add_choice("PDA home",show_home)

func show_active_ship_leads():
	var notes = world.technology
	notes.open_panel("PDA","Active ship leads","Select a ship component to check the next step.")
	for i in range(notes.FINISH.size()):
		if notes.stage[i]>0 and notes.stage[i]<notes.FINISH[i]:
			notes.add_choice(notes.COMPONENTS[i],notes.show_lead.bind(i))
	notes.add_choice("Back to active quests",show_active)

func show_goals():
	var notes = world.technology
	observe_balance(world.cash_cents()+world.bank_cents)
	var recovered: int = notes.recovered_components()
	var progress := "\n".join([
		goal("Build a $100 balance",best_balance,CASH_TARGET,"$%.2f / $100" % (best_balance/100.0)),
		goal("Make a vendor booth sale",booth_sales,1,"%d / 1" % mini(booth_sales,1)),
		goal("Fill three weekly market orders",market_orders,3,"%d / 3" % mini(market_orders,3)),
		goal("Recover the ship’s components",recovered,6,"%d / 6" % recovered),
	])
	notes.open_panel("PDA","Goals",progress)
	if first_sale!=FirstSale.WAITING: notes.add_choice("Your First Sale",show_first_sale)
	notes.add_choice("PDA home",show_home)

func goal(label: String, current: int, target: int, count: String) -> String:
	return "%s%s  •  %s" % ["✓ " if current>=target else "",label,count]

func show_reputation():
	var notes = world.technology
	var score := reputation()
	var trusted := 0
	for id in world.social.relationships.contacts:
		if world.social.is_trusted(id): trusted += 1
	notes.open_panel("PDA","Community reputation • %d / 100" % score,
		"%s\nTrusted contacts: %d\n\nHow neighbors feel about you and the trades you complete at the plaza shape this score." %
		[reputation_title(score),trusted])
	notes.add_choice("PDA home",show_home)

func snapshot() -> Dictionary:
	return {"balance":best_balance,"orders":market_orders,"sales":booth_sales,"first_sale":first_sale}

func valid_snapshot(data: Variant) -> bool:
	if not data is Dictionary: return false
	for field in ["balance","orders","sales"]:
		var number: Variant = data.get(field,0)
		if not number is int or number<0: return false
	var sale: Variant = data.get("first_sale",FirstSale.WAITING)
	return sale is int and sale in FirstSale.values() and data.get("balance",0)<=CASH_TARGET

func restore(data: Dictionary, legacy_market: Dictionary):
	var legacy_orders := 0
	var mask: int = legacy_market.get("orders",0)
	for i in range(3):
		if mask&(1<<i): legacy_orders += 1
	best_balance = data.get("balance",0)
	market_orders = data.get("orders",legacy_orders)
	booth_sales = data.get("sales",legacy_market.get("sales",0))
	first_sale = data.get("first_sale",FirstSale.WAITING)
	if world.starter_home and not data.has("first_sale"): start_first_sale()
	observe_balance(world.cash_cents()+world.bank_cents)
