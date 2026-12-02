extends RefCounted

const OFFSET := Vector3(-202,0,12)
const OLD_AREA := Rect2(-44,73,121,105)
const AREA := Rect2(OLD_AREA.position+Vector2(OFFSET.x,OFFSET.z),OLD_AREA.size)
const ENTER := Vector3(-145,0,52)
const POLICE_START := Vector3(-145,0,24)
const PREVIOUS_AREA := Rect2(OLD_AREA.position+Vector2(-166,0),OLD_AREA.size)
const PREVIOUS_SHIFT := Vector3(-36,0,12)
const BAY := Vector3(42,0,94)+OFFSET
const WALKWAY := Vector3(36,0,95.8)+OFFSET
const MEMBER_SPOTS := [Vector3(22,0,102)+OFFSET,Vector3(29,0,99.2)+OFFSET,Vector3(20,0,94.5)+OFFSET,Vector3(13,0,101)+OFFSET]
const NAMES := ["Mona Two-Coats","Sal the Receipt","No-Shoes Nico","Vinny Velvet"]
const SWAP_STALL := Vector3(39,0,150)+OFFSET
const SWAP_PRICE := 1.0
const BACKLOT_DOOR := Vector3(13,0,113.68)+OFFSET
const NO_REFUNDS_DOOR := Vector3(49,0,103.02)+OFFSET
const LOST_PROPERTY_DOOR := Vector3(-18,0,99.62)+OFFSET
const RETURN_DOOR := Vector3(8,0,143.59)+OFFSET
const SHOP_DOORS := [BACKLOT_DOOR,NO_REFUNDS_DOOR,LOST_PROPERTY_DOOR,RETURN_DOOR]
const NIGHT_BOARD := Vector3(-167.65,0,99.8)
const JOB_SITES := [
	BACKLOT_DOOR+Vector3(3.6,0,-2.3), NO_REFUNDS_DOOR+Vector3(-3.45,0,-2.2),
	LOST_PROPERTY_DOOR+Vector3(3.25,0,-2.0), RETURN_DOOR+Vector3(3.7,0,-2.3),
]
const JOB_VENUES := ["Backlot Storage","No Refunds","Lost Property","Return to Sender"]
const JOB_NAMES := ["Mara Bell","Sal Reed","Inez Vale","Kit Moss"]
const NIGHT_JOBS := [
	{"title":"Last pickup","item":"misrouted parcel","from":0,"to":3,"pay":450},
	{"title":"Lost and found","item":"unclaimed watch","from":1,"to":2,"pay":400},
	{"title":"Backlot handoff","item":"warehouse key","from":2,"to":0,"pay":425},
]
enum Job { OFFER, ACTIVE, DONE, CANCELED }
enum Visit { WAITING, ARRIVING, APPROACHING, WALKING_BACK, LEAVING }

var world: Node3D
var crew: Array[Node3D] = []
var action: Button
var vendor: Node3D
var swap_nearby := false
var job_day := 0
var job_stage := Job.OFFER
var job_contacts: Array[Node3D] = []
var job_markers: Array[Label3D] = []
var job_action := -1
var shop_entrance := -1
var officer: Node3D
var car: Node3D
var beacon: StandardMaterial3D
var phase := Visit.WAITING
var visit_time := 0.0
var detention_time := 0.0
var selected := 0
var rng := RandomNumberGenerator.new()

static func build(world: Node3D) -> Curve3D:
	var route := Curve3D.new()
	route.add_point(ENTER,Vector3.ZERO,Vector3(0,0,11))
	route.add_point(Vector3(-156,0,79),Vector3(1,0,-8),Vector3(-1,0,7))
	route.add_point(Vector3(-142,0,95),Vector3(0,0,-5),Vector3(0,0,5))
	route.add_point(Vector3(-150,0,BAY.z),Vector3(8,0,0),Vector3(-4,0,0))
	route.add_point(Vector3(-183,0,BAY.z))
	world.town_strip(route.get_baked_points(),3.5,.116,Color("#8d8480"))
	world.town_strip(route.get_baked_points(),2.65,.183,Color("#51505b"))
	world.town_strip(PackedVector3Array([Vector3(45,0,94)+OFFSET,Vector3(25,0,101)+OFFSET,Vector3(6,0,109)+OFFSET,Vector3(-13,0,109)+OFFSET]),6.8,.085,Color("#8d8070"))
	world.town_strip(PackedVector3Array([Vector3(34,0,98)+OFFSET,Vector3(32,0,117)+OFFSET,Vector3(35,0,131)+OFFSET,Vector3(38,0,154)+OFFSET,Vector3(49,0,167)+OFFSET]),3.0,.07,Color("#968673"))
	world.box(Vector3(42,.10,94.6)+OFFSET,Vector3(9,.13,6),Color("#5e5960"))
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
	for post in [Vector3(-156,0,70),Vector3(-145,0,82)]:
		world.box(post+Vector3(0,.85,0),Vector3(.14,1.7,.14),Color("#6c6a5c"))
	world.destination_sign("SOUTHSIDE • WAREHOUSE ROAD",Vector3(-156,1.88,70),35)
	world.destination_sign("AFTER-HOURS SWAP MEET",SWAP_STALL+Vector3(0,2.82,-3.8),45)
	for i in range(JOB_SITES.size()):
		var p: Vector3 = JOB_SITES[i]
		world.box(p+Vector3(0,.036,0),Vector3(2.65,.07,2.25),Color("#9d8b73"))
		world.community_lamp(p+Vector3(1.4,0,.8))
	world.box(NIGHT_BOARD+Vector3(0,.73,0),Vector3(.14,1.46,.14),Color("#705b4b"))
	world.box(NIGHT_BOARD+Vector3(0,1.61,0),Vector3(2.5,.62,.15),Color("#473e42"))
	world.destination_sign("NIGHT WORK",NIGHT_BOARD+Vector3(0,1.63,.10),32)
	return route

static func warehouse(world: Node3D, center: Vector3, size: Vector3, tint: Color, title: String):
	world.box(center+Vector3(0,size.y*.5,0),size,tint)
	world.box(center+Vector3(0,size.y+.09,0),size*Vector3(1.04,0,1.07)+Vector3(0,.19,0),Color("#464c50"))
	var front := center+Vector3(0,0,-size.z*.5)
	var threshold := front+Vector3(0,0,-1.04)
	world.box(threshold+Vector3(0,.068,0),Vector3(3.15,.13,2.05),Color("#a3937d"))
	world.box(front+Vector3(0,1.24,-.095),Vector3(1.70,2.48,.19),Color("#443c41"))
	world.box(front+Vector3(0,1.24,-.205),Vector3(1.42,2.25,.10),Color("#78847d"))
	world.box(front+Vector3(0,1.65,-.27),Vector3(.95,.73,.055),Color("#c5ae75"))
	world.box(front+Vector3(.49,.89,-.29),Vector3(.094,.12,.045),Color("#443c41"))
	world.box(front+Vector3(0,2.62,-.57),Vector3(3.16,.16,1.23),tint.lightened(.22))
	if size.x>10:
		for x in [-.35,.35]:
			world.box(front+Vector3(x*size.x,size.y*.66,-.08),Vector3(1.6,.77,.12),Color("#c9a66e"))
	var label := Label3D.new()
	world.add_child(label)
	label.text = title
	label.font_size = 48
	label.pixel_size = .012
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position = front+Vector3(0,size.y+.65,-.12)

func setup(game: Node3D, root: Control):
	world = game
	rng.randomize()
	vendor = Node3D.new()
	world.add_child(vendor)
	vendor.position = SWAP_STALL+Vector3(0,0,2.05)
	world.build_cozy_person(vendor,Color("#6c667e"))
	vendor.rotation.y = PI
	for i in range(MEMBER_SPOTS.size()):
		var person := Node3D.new()
		world.add_child(person)
		person.position = MEMBER_SPOTS[i]
		world.build_cozy_person(person,[Color("#55475e"),Color("#494b60"),Color("#695568"),Color("#4a4049")][i])
		world.ball(Vector3(0,1.64,0),Vector3(.77,.14,.75),Color("#29252f"),person)
		world.ball(Vector3(0,1.73,0),Vector3(.55,.31,.56),Color("#35313c"),person)
		var label := Label3D.new()
		person.add_child(label)
		label.text = NAMES[i]
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.pixel_size = .008
		label.position.y = 2.0
		person.rotation.y = .7+float(i)*.71
		crew.append(person)
	for i in range(JOB_SITES.size()):
		var contact := Node3D.new()
		world.add_child(contact)
		contact.position = JOB_SITES[i]
		world.build_cozy_person(contact,Color("#91765e") if i%2==0 else Color("#77799a"))
		job_contacts.append(contact)
		var marker := Label3D.new()
		contact.add_child(marker)
		marker.position.y = 2.15
		marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		marker.pixel_size = .010
		marker.font_size = 42
		marker.modulate = Color("#ffe3ab")
		job_markers.append(marker)
	action = Button.new()
	root.add_child(action)
	action.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	action.position += Vector2(-299,-194)
	action.size = Vector2(278,57)
	action.add_theme_font_size_override("font_size",18)
	action.pressed.connect(interact)
	reset()

func update(delta: float):
	var at: Vector3 = world.alien.position
	var near := AREA.grow(15.0).has_point(Vector2(at.x,at.z))
	if detention_time>0.0:
		detention_time = maxf(0.0,detention_time-delta)
		if detention_time==0.0:
			crew[selected].position = MEMBER_SPOTS[selected]
			crew[selected].show()
	match phase:
		Visit.WAITING:
			if near and detention_time==0.0:
				visit_time -= delta
				if visit_time<=0.0: start_visit()
		Visit.ARRIVING:
			if world.drive_road_route(car,BAY,delta,10.0):
				officer = world.make_patrol_officer(WALKWAY)
				beacon = officer.get_meta("hat_beacon")
				beacon.emission_enabled = true
				beacon.emission_energy_multiplier = 1.4
				phase = Visit.APPROACHING
		Visit.APPROACHING:
			flash()
			var person := crew[selected]
			if world.walk_crate_customer(officer,person.position+Vector3(1.2,0,.25),delta,3.5):
				if at.distance_to(person.position)<24:
					notice("Police are detaining %s for questioning." % NAMES[selected])
				phase = Visit.WALKING_BACK
		Visit.WALKING_BACK:
			flash()
			var person := crew[selected]
			var point := WALKWAY+Vector3(1.5,0,-.9)
			var arrived: bool = world.walk_crate_customer(officer,point,delta,2.75)
			var walked: bool = world.walk_crate_customer(person,WALKWAY,delta,2.75)
			if arrived and walked:
				officer.queue_free()
				officer = null
				person.hide()
				phase = Visit.LEAVING
		Visit.LEAVING:
			if world.drive_road_route(car,POLICE_START,delta,12.0):
				car.queue_free()
				car = null
				phase = Visit.WAITING
				detention_time = rng.randf_range(17.0,26.0)
				visit_time = rng.randf_range(45.0,85.0)
	refresh_action()

func start_visit():
	selected = rng.randi_range(1,2)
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

func night_job() -> Dictionary:
	return NIGHT_JOBS[posmod(world.day-1,NIGHT_JOBS.size())]

func refresh_job():
	if job_day!=world.day:
		job_day = world.day
		job_stage = Job.OFFER
	var job := night_job()
	for i in range(job_contacts.size()):
		var offering: bool = job_stage==Job.OFFER and i==job.from
		var receiving: bool = job_stage==Job.ACTIVE and i==job.to
		job_contacts[i].visible = swap_open() and (offering or receiving)
		job_markers[i].text = JOB_NAMES[i]+"\n"+("Night job available" if offering else "Night job drop-off")

func refresh_action():
	var p: Vector3 = world.alien.position
	swap_nearby = false
	job_action = -1
	shop_entrance = -1
	hide_action()
	vendor.visible = swap_open()
	refresh_job()
	if world.at_home_mode or world.emergency_active or world.police_escort or world.jailed or world.active_business>=0: return
	var job := night_job()
	var contact := int(job.to) if job_stage==Job.ACTIVE else int(job.from)
	if job_contacts[contact].visible and p.distance_to(JOB_SITES[contact])<2.4:
		job_action = contact
		action.text = "Deliver "+job.item if job_stage==Job.ACTIVE else "Take night job • "+job.title
		action.show()
		return
	if p.distance_to(NIGHT_BOARD)<2.8:
		job_action = job_contacts.size()
		action.text = "Read night work board"
		action.show()
		return
	if p.distance_to(SWAP_STALL)<3.4:
		swap_nearby = true
		if not swap_open():
			action.text = "Check swap meet hours"
		elif world.southside_swap_day==world.day:
			action.text = "Talk to Wick"
		else:
			action.text = "Buy a mystery bag • $1.00"
		action.show()
		return
	if world.door_delay>0.0: return
	for i in range(SHOP_DOORS.size()):
		var entry: Vector3 = SHOP_DOORS[i]
		if p.z>entry.z or entry.z-p.z>=.9 or absf(p.x-entry.x)>=.91: continue
		shop_entrance = i
		action.text = "Enter "+JOB_VENUES[i]
		action.show()
		return

func interact():
	refresh_action()
	if not action.visible: return
	if swap_nearby:
		try_swap()
		return
	if shop_entrance>=0:
		world.check_business_door(0.0,Vector3.BACK)
		return
	var job := night_job()
	if job_action==job_contacts.size():
		if not swap_open():
			notice("Night jobs start at dusk. Tonight: %s outside %s." % [JOB_NAMES[job.from],JOB_VENUES[job.from]])
		elif job_stage==Job.OFFER:
			notice("%s • Find %s outside %s. Pays $%.2f." % [job.title,JOB_NAMES[job.from],JOB_VENUES[job.from],job.pay/100.0])
		elif job_stage==Job.ACTIVE:
			night_directions(job)
		else:
			notice("The night shift is finished. Check back tomorrow.")
	elif job_action==job.from and job_stage==Job.OFFER:
		job_stage = Job.ACTIVE
		night_directions(job)
	elif job_action==job.to and job_stage==Job.ACTIVE:
		job_stage = Job.DONE
		world.recycling_cash = (world.cash_cents()+int(job.pay))/100.0
		notice("%s delivered • Paid $%.2f." % [str(job.item).capitalize(),job.pay/100.0])
	refresh_action()

func night_directions(job: Dictionary):
	notice("Take the %s to %s outside %s before dawn." % [job.item,JOB_NAMES[job.to],JOB_VENUES[job.to]])

func cancel_job():
	if job_day==world.day and job_stage==Job.ACTIVE:
		job_stage = Job.CANCELED
		notice("Southside night job canceled after detention.")

func swap_open() -> bool:
	return world.day_time>=world.CIVILIAN_EVENING

func try_swap():
	if not swap_open():
		notice("The swap meet opens at dusk. Exact change appreciated, explanations optional.")
	elif world.southside_swap_day==world.day:
		notice("Wick: One bag per night. Every other bag contains my lunch.")
	elif world.recycling_cash<SWAP_PRICE:
		notice("Wick: One dollar. No, a photo of a dollar doesn't count.")
	else:
		var slot := rng.rand_weighted(PackedFloat32Array([.50,.33,.17]))
		world.recycling_cash -= SWAP_PRICE
		world.southside_swap_day = world.day
		world.add_crate_stock(slot,1,SWAP_PRICE)
		notice(["Wick: A DVD with the first scene missing. Goes in your resale stock.",
			"Wick: A watch set to next Thursday. Goes in your resale stock.",
			"Wick: A fancy collectible in perfect condition! Goes in your resale stock."][slot])

func notice(message: String):
	world.recycle_notice = message
	world.recycle_notice_time = 7.5

func hide_action():
	action.hide()

func reset():
	job_day = 0
	job_stage = Job.OFFER
	refresh_job()
	for node in [car,officer]:
		if is_instance_valid(node):
			node.hide()
			node.queue_free()
	car = null
	officer = null
	phase = Visit.WAITING
	detention_time = 0.0
	visit_time = rng.randf_range(12.0,23.0)
	for i in range(crew.size()):
		crew[i].position = MEMBER_SPOTS[i]
		crew[i].show()
	vendor.visible = swap_open()
	hide_action()
