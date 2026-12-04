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
const WICK_STAND := SWAP_STALL+Vector3(0,0,2.05)
const SWAP_PRICE_CENTS := 100
const DELIVERY_BAY := Vector3(-149.5,0,170)
const DELIVERY_CRATE := Vector3(-152.5,0,169.0)
const DELIVERY_TRAVEL := 3.75
const DELIVERY_LEAVES := 122.0
const SERVICE_LANE := [
	Vector3(-160,0,106), Vector3(-167,0,110), Vector3(-170,0,123), Vector3(-167,0,141),
	Vector3(-162,0,157), Vector3(-154.5,0,160.7), Vector3(-148,0,164.5), DELIVERY_BAY,
]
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
enum Job { OFFER, ACTIVE, DONE, CANCELED, PICKUP }
enum Visit { WAITING, ARRIVING, APPROACHING, WALKING_BACK, LEAVING }

var world: Node3D
var crew: Array[Node3D] = []
var action: Button
var vendor: Node3D
var delivery_truck: Node3D
var delivery_route := Curve3D.new()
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
	route.add_point(Vector3(-156,0,79),Vector3(1,0,-8),Vector3(-1,0,7))
	route.add_point(Vector3(-142,0,95),Vector3(0,0,-5),Vector3(0,0,5))
	route.add_point(Vector3(-150,0,BAY.z),Vector3(8,0,0),Vector3(-4,0,0))
	route.add_point(Vector3(-183,0,BAY.z))
	world.town_strip(route.get_baked_points(),3.5,.116,Color("#8d8480"))
	world.town_strip(route.get_baked_points(),2.65,.183,Color("#515462"))
	world.town_strip(PackedVector3Array([Vector3(45,0,94)+OFFSET,Vector3(25,0,101)+OFFSET,Vector3(6,0,109)+OFFSET,Vector3(-13,0,109)+OFFSET]),6.8,.085,Color("#8d8070"))
	world.town_strip(service_lane().get_baked_points(),2.6,.099,Color("#968673"))
	var pad: MeshInstance3D = world.box(DELIVERY_BAY+Vector3(-.5,.063,-.4),Vector3(7.5,.12,6.7),Color("#8d8171"))
	pad.material_override = world.district_art.surface("concrete",Color("#8d8171"))
	world.community_lamp(DELIVERY_BAY+Vector3(3.9,0,-1.1))
	world.box(DELIVERY_CRATE+Vector3(-.1,.21,0),Vector3(.88,.42,.72),Color("#92734f"))
	world.box(DELIVERY_CRATE+Vector3(-.1,.45,0),Vector3(.93,.09,.78),Color("#bf9d69"))
	world.destination_sign("SWAP DELIVERIES",DELIVERY_BAY+Vector3(.5,1.65,3.0),28)
	var yard := world.box(Vector3(42,.089,94.6)+OFFSET,Vector3(9,.14,6),Color("#7c8278")) as MeshInstance3D
	yard.material_override = world.district_art.surface("concrete",Color("#77796f"))
	for i in range(SHOP_DOORS.size()):
		var threshold: Vector3 = SHOP_DOORS[i]
		var plaza: Vector3 = [Vector3(15,0,105)+OFFSET,Vector3(38,0,98)+OFFSET,Vector3(-12,0,106)+OFFSET,Vector3(32,0,142)+OFFSET][i]
		world.landscape.walk(world,PackedVector3Array([threshold,threshold+Vector3(0,0,-2.45),plaza]),1.31,.105)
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
	var building := Node3D.new()
	world.add_child(building)
	building.position = center
	building.rotation.y = PI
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
		if index==0 or index==3:
			art.piece(world,rear,Vector3(x,1.17,front+.09),Vector3(2.23,2.24,.14),roof,"siding")
			art.piece(world,rear,Vector3(x,.17,front+.94),Vector3(2.43,.31,1.77),Color("#999487"),"concrete")
		else:
			art.planter(world,rear,Vector3(x,0,front+.5),shell.darkened(.23))
	art.piece(world,rear,Vector3(0,size.y*.74,front+.08),Vector3(minf(8.4,size.x-.8),.52,.14),roof)
	art.paint_sign(rear,title,Vector3(0,size.y*.74,front+.17),36,Color("#e3d6b1"))

func setup(game: Node3D, root: Control):
	world = game
	setup_delivery()
	rng.randomize()
	vendor = Node3D.new()
	world.add_child(vendor)
	vendor.position = WICK_STAND
	world.build_cozy_person(vendor,Color("#755d88"),null,"market")
	vendor.rotation.y = PI
	var nameplate := Label3D.new()
	vendor.add_child(nameplate)
	nameplate.position.y = 2.12
	nameplate.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	nameplate.text = "Wick • Mystery bags"
	nameplate.pixel_size = .009
	nameplate.font_size = 36
	nameplate.modulate = Color("#ffe3ab")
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

func setup_delivery():
	var approach: Curve3D = world.outer_areas.access_roads[2]
	var lane := service_lane()
	var merge := approach.get_closest_offset(SERVICE_LANE[0])
	delivery_route.bake_interval = .35
	for offset in range(ceili(merge)):
		delivery_route.add_point(approach.sample_baked(float(offset)))
	for point in lane.get_baked_points():
		delivery_route.add_point(point)
	delivery_truck = Node3D.new()
	delivery_truck.name = "SwapDeliveryTruck"
	world.add_child(delivery_truck)
	if not world.imported_prop("delivery",Vector3.ZERO,4.4,delivery_truck):
		world.room_piece(delivery_truck,Vector3(0,.77,-.7),Vector3(1.84,1.15,2.45),Color("#c9a86e"))
		world.room_piece(delivery_truck,Vector3(0,.47,1.12),Vector3(1.66,.85,1.34),Color("#6d8b89"))
		world.room_piece(delivery_truck,Vector3(0,.99,1.10),Vector3(1.46,.45,.77),Color("#3f666e"))
	delivery_truck.hide()

func delivery_arrival() -> float:
	return world.CIVILIAN_EVENING+DELIVERY_TRAVEL

func update_delivery(scheduled: bool):
	var now: float = world.day_time
	var start: float = world.CIVILIAN_EVENING
	delivery_truck.visible = scheduled and now>=start and now<DELIVERY_LEAVES+DELIVERY_TRAVEL
	if not delivery_truck.visible: return
	var arriving := clampf((now-start)/DELIVERY_TRAVEL,0.0,1.0)
	var leaving := clampf((now-DELIVERY_LEAVES)/DELIVERY_TRAVEL,0.0,1.0)
	var length := delivery_route.get_baked_length()
	var distance := length*(arriving-leaving)
	var point := delivery_route.sample_baked(distance)
	var direction := delivery_route.sample_baked(minf(distance+.5,length))-delivery_route.sample_baked(maxf(distance-.5,0.0))
	delivery_truck.position = point+Vector3(0,.18,0)
	delivery_truck.rotation.y = atan2(direction.x,direction.z)+(PI if leaving>0.0 else 0.0)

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
		var offering: bool = job_stage in [Job.OFFER,Job.PICKUP] and i==job.from
		var receiving: bool = job_stage==Job.ACTIVE and i==job.to
		job_contacts[i].visible = swap_open() and (offering or receiving)
		var duty := "Night job available" if job_stage==Job.OFFER else "Parcel pickup"
		job_markers[i].text = JOB_NAMES[i]+"\n"+(duty if offering else "Night job drop-off")

func refresh_action():
	var p: Vector3 = world.alien.position
	swap_nearby = false
	job_action = -1
	shop_entrance = -1
	vendor.visible = swap_open()
	refresh_job()
	if not can_interact():
		hide_action()
		return
	var job := night_job()
	var contact := int(job.to) if job_stage==Job.ACTIVE else int(job.from)
	if job_contacts[contact].visible and p.distance_to(JOB_SITES[contact])<2.4:
		job_action = contact
		match job_stage:
			Job.ACTIVE: action.text = "Deliver "+job.item
			Job.PICKUP: action.text = "Pick up "+job.item
			_: action.text = "Start night job • "+job.title
		action.show()
		return
	if p.distance_to(NIGHT_BOARD)<2.8:
		job_action = job_contacts.size()
		action.text = "Read night work board"
		if swap_open() and job_stage==Job.OFFER:
			action.text = "View night job • "+job.title
		elif job_stage in [Job.ACTIVE,Job.PICKUP]:
			action.text = "Check night job objective"
		action.show()
		return
	if near_wick():
		swap_nearby = true
		if not swap_open():
			action.text = "Check swap meet hours"
		elif world.southside_swap_day==world.day:
			action.text = "Wick • Sold out tonight"
		else:
			action.text = "Buy a mystery bag • $1.00"
		action.show()
		return
	if world.door_delay<=0.0:
		for i in range(SHOP_DOORS.size()):
			var entry: Vector3 = SHOP_DOORS[i]
			if p.z>entry.z or entry.z-p.z>=.9 or absf(p.x-entry.x)>=.91: continue
			shop_entrance = i
			action.text = "Enter "+JOB_VENUES[i]
			action.show()
			return
	hide_action()

func can_interact() -> bool:
	return world.technology.outdoor_safe() and not world.technology.panel.visible

func near_wick() -> bool:
	return world.alien.position.distance_to(WICK_STAND)<4.0

func interact():
	refresh_action()
	if not action.visible: return
	if swap_nearby:
		try_swap()
		refresh_action()
		return
	if shop_entrance>=0:
		world.check_business_door(0.0,Vector3.BACK)
		return
	var job := night_job()
	if job_action==job_contacts.size():
		if not swap_open():
			notice("Night jobs start at dusk. Tonight: %s outside %s." % [JOB_NAMES[job.from],JOB_VENUES[job.from]])
		elif job_stage==Job.OFFER:
			var notes = world.technology
			notes.open_panel("Southside night work",job.title,
				"Pick up the %s from %s outside %s, then take it to %s outside %s. Pays $%.2f." % [
					job.item,JOB_NAMES[job.from],JOB_VENUES[job.from],JOB_NAMES[job.to],JOB_VENUES[job.to],job.pay/100.0])
			notes.add_choice("Accept night job", accept_job)
			notes.add_choice("Back", notes.close_panel)
		elif job_stage in [Job.ACTIVE,Job.PICKUP]:
			night_directions(job)
		else:
			notice("The night shift is finished. Check back tomorrow.")
	elif job_action==job.from and job_stage in [Job.OFFER,Job.PICKUP]:
		var taking_job := job_stage==Job.OFFER
		job_stage = Job.ACTIVE
		if taking_job: world.technology.tracked_quest = "night"
		night_directions(job)
	elif job_action==job.to and job_stage==Job.ACTIVE:
		job_stage = Job.DONE
		world.recycling_cash = (world.cash_cents()+int(job.pay))/100.0
		notice("%s delivered • Paid $%.2f." % [str(job.item).capitalize(),job.pay/100.0])
	refresh_action()

func accept_job():
	if not swap_open() or job_day!=world.day or job_stage!=Job.OFFER: return
	job_stage = Job.PICKUP
	world.technology.tracked_quest = "night"
	world.technology.close_panel()
	night_directions(night_job())
	refresh_action()

func job_objective(job: Dictionary) -> String:
	if job_stage==Job.PICKUP:
		return "Pick up the %s from %s outside %s." % [job.item,JOB_NAMES[job.from],JOB_VENUES[job.from]]
	return "Take the %s to %s outside %s before dawn." % [job.item,JOB_NAMES[job.to],JOB_VENUES[job.to]]

func night_directions(job: Dictionary):
	notice(job_objective(job))

func cancel_job():
	if job_day==world.day and job_stage in [Job.ACTIVE,Job.PICKUP]:
		job_stage = Job.CANCELED
		notice("Southside night job canceled after detention.")

func swap_open() -> bool:
	return world.day_time>=world.CIVILIAN_EVENING

func try_swap():
	if not can_interact() or not near_wick(): return
	var cash: int = world.cash_cents()
	if not swap_open():
		notice("Wick sells mystery bags at dusk.")
	elif world.southside_swap_day==world.day:
		notice("Wick is sold out. A new bag will be available tomorrow night.")
	elif cash<SWAP_PRICE_CENTS:
		notice("You need $1.00 in cash for a mystery bag.")
	else:
		var slot := rng.rand_weighted(PackedFloat32Array([.50,.33,.17]))
		world.recycling_cash = (cash-SWAP_PRICE_CENTS)/100.0
		world.southside_swap_day = world.day
		world.add_crate_stock(slot,1,SWAP_PRICE_CENTS/100.0)
		notice("Wick’s mystery bag • +1 %s in your resale stock." % world.crate_names[slot])
	world.refresh_recycling_hud()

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
