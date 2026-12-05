extends RefCounted

const NIGHTFALL := 93.75

var world: Node3D
var overlay: Control
var bar: ProgressBar
var ring_effect: Node3D
var rings: Array[MeshInstance3D] = []
var elapsed := -1.0
var cooldown := 0.0
var calibration := 0.0
var exposure := 0.0
var report_cooldown := 0.0
var report_alert := 0.0
var private_warning := 0.0
var seen_recall := 0.0
var witness: Node3D
var warned := false

func setup(game: Node3D, root: Control):
	world = game
	ring_effect = Node3D.new()
	world.add_child(ring_effect)
	for i in range(3):
		var mesh := TorusMesh.new()
		mesh.inner_radius = .88
		mesh.outer_radius = 1.01
		mesh.rings = 24
		mesh.ring_segments = 8
		var ring: MeshInstance3D = world.mesh_at(mesh,Vector3.ZERO,Color("#89f9df"),ring_effect)
		var material := ring.material_override as StandardMaterial3D
		material.emission_enabled = true
		material.emission = Color("#53d7ce")
		rings.append(ring)
	ring_effect.hide()

	overlay = Control.new()
	root.add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	overlay.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	center.offset_top = 82.0
	center.offset_bottom = 216.0
	var card := PanelContainer.new()
	center.add_child(card)
	var box := VBoxContainer.new()
	card.add_child(box)
	var title := Label.new()
	box.add_child(title)
	title.text = "Recalling to Escape Pod"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var hint := Label.new()
	box.add_child(hint)
	hint.text = "Stay out of sight while the signal locks."
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bar = ProgressBar.new()
	bar.custom_minimum_size = Vector2(340,24)
	bar.max_value = world.neith.recall_seconds()
	bar.show_percentage = false
	box.add_child(bar)
	var button: Button = world.management_button("Cancel recall",box)
	button.pressed.connect(func(): interrupt("Recall cancelled"))
	overlay.hide()

func note(message: String, duration: float = 5.0):
	world.recycle_notice = message
	world.recycle_notice_time = duration

func calibrate():
	calibration = 34.0
	exposure = 0.0
	witness = null
	note("Skin morpher calibrated")

func charging() -> bool:
	return elapsed>=0.0

func at_night() -> bool:
	return world.day_time>=NIGHTFALL

func outdoors() -> bool:
	return not (world.inside_mode or world.escape_pod.inside or world.active_business>=0 or world.jailed)

func distracted() -> bool:
	return world.wall_map_open or world.load_menu.visible or world.options_menu.visible or world.technology.panel.visible or world.shop_life.panel.visible or world.house_co_owner.panel.visible

func playable() -> bool:
	return world.alien.visible and world.escape_pod.crash_time<0.0 and not world.adventure.launch.visible and not world.sleeping_transition and not distracted()

func nearby_observer(radius: float, prefer_reporter: bool = false) -> Node3D:
	var best: Node3D
	var trusted: Node3D
	var trusted_distance := radius
	var people: Array = []
	if outdoors():
		people = world.adventure.civilian_witnesses()
		if is_instance_valid(world.active_officer): people.append(world.active_officer)
	elif world.active_business>=0 and world.active_business!=world.AREA_51:
		var clerk: Node3D = world.shop_life.clerks.get(world.active_business)
		if is_instance_valid(clerk): people.append(clerk)
	var here: Vector3 = world.alien.position
	for person in people:
		if not is_instance_valid(person) or not person.is_visible_in_tree(): continue
		var distance: float = person.position.distance_to(here)
		if distance>=radius or absf(person.position.y-here.y)>2.1: continue
		if not world.police_has_sight(person.position,here): continue
		if prefer_reporter and world.resident_life.will_keep_quiet(person):
			if distance<trusted_distance:
				trusted = person
				trusted_distance = distance
			continue
		best = person
		radius = distance
	return best if best else trusted

func report(at: Vector3, message: String, weight: int = 1):
	world.adventure.attention = mini(3,world.adventure.attention+1)
	report_cooldown = 20.0
	report_alert = 25.0
	world.area51.record_sighting(at,weight)
	note(message)

func start():
	if charging(): return
	if cooldown>0.0:
		note("Recall is recharging")
		return
	elapsed = 0.0
	seen_recall = 0.0
	world.lock_player_controls()
	world.recall_button.hide()
	bar.value = 0.0
	bar.max_value = world.neith.recall_seconds()
	overlay.show()
	ring_effect.position = world.alien.position
	ring_effect.show()

func clear_recall():
	elapsed = -1.0
	seen_recall = 0.0
	ring_effect.hide()
	overlay.hide()

func interrupt(message: String, restore_input: bool = true):
	if not charging(): return
	clear_recall()
	cooldown = 5.0
	if restore_input and world.can_control_after_recall():
		world.stick_base.show()
		world.recall_button.show()
	note(message)

func reset():
	clear_recall()
	calibration = 0.0
	exposure = 0.0
	report_alert = 0.0
	report_cooldown = 0.0
	private_warning = 0.0
	cooldown = 0.0
	witness = null
	warned = false
	paint(0.0)

func paint(value: float):
	if world.player_character and world.player_character.wardrobe:
		world.player_character.wardrobe.set_shader_parameter("morph_fault",value)

func tick(delta: float):
	if not playable():
		if charging(): interrupt("Recall interrupted")
		paint(0.0)
		return
	cooldown = maxf(0.0,cooldown-delta)
	calibration = maxf(0.0,calibration-delta)
	report_cooldown = maxf(0.0,report_cooldown-delta)
	private_warning = maxf(0.0,private_warning-delta)
	report_alert = maxf(0.0,report_alert-delta)
	var exposed: bool = outdoors() and at_night() and world.can_control_after_recall()
	var pulse: float = pow(.5+.5*sin(world.clock*3.7),4.0)
	paint((.12+.82*pulse)*(0.52 if calibration>0.0 else 1.0) if exposed else 0.0)
	if exposed and not warned:
		warned = true
		note("Nightfall • Your skin disguise is flickering. Keep clear of witnesses.")
	elif not at_night():
		warned = false
	if exposed and report_cooldown<=0.0 and not charging() and not world.area51.pursuing():
		var range_now := 4.5 if calibration>0.0 else 8.5
		if world.westwood.is_sneaking(): range_now *= .62
		var observer := nearby_observer(range_now,true)
		if observer!=witness: exposure = 0.0
		witness = observer
		if is_instance_valid(observer):
			exposure += delta
			if exposure>=world.resident_life.report_delay(observer):
				var quiet: bool = world.resident_life.will_keep_quiet(observer)
				if not quiet:
					world.resident_life.witness(observer)
					report(world.alien.position,"A witness reported your flickering disguise")
				elif private_warning<=0.0:
					private_warning = 10.0
					world.resident_life.witness(observer,true)
					world.technology.robot.remind("Your disguise slipped. They’re keeping quiet this time.",
						str(observer.get_meta("resident_name","Neighbor")))
				exposure = 0.0
	else:
		witness = null
		exposure = 0.0
	if not charging(): return
	if not world.can_control_after_recall() or is_instance_valid(world.active_officer):
		var officer: Node3D = world.active_officer
		if is_instance_valid(officer) and officer.position.distance_to(world.alien.position)<13.0 and world.police_has_sight(officer.position,world.alien.position):
			world.area51.record_sighting(world.alien.position,2)
		interrupt("The officer stopped your recall" if is_instance_valid(officer) else "Recall interrupted")
		return
	elapsed += delta
	bar.value = elapsed
	ring_effect.position = world.alien.position
	for i in range(rings.size()):
		var phase := fposmod(elapsed*.92+float(i)/3.0,1.0)
		rings[i].position.y = .18+phase*1.82
		rings[i].scale = Vector3.ONE*(.67+.48*sin(phase*PI))
	paint(maxf(.30,pulse))
	var observer := nearby_observer(13.0 if exposed else 9.0)
	seen_recall = seen_recall+delta if observer else maxf(0.0,seen_recall-delta*2.0)
	if seen_recall>=.72 and is_instance_valid(observer):
		world.resident_life.witness(observer)
		interrupt("A witness stopped your recall")
		report(world.alien.position,"A witness stopped and reported your recall",2)
	elif elapsed>=world.neith.recall_seconds():
		clear_recall()
		paint(0.0)
		world.finish_pod_recall()
