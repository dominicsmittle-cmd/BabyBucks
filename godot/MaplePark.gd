extends RefCounted

const Areas := preload("res://OuterAreas.gd")
const ALL_PICKED_UP := 15
var world: Node3D
var action: Button
var photo_action: Button
var pieces: Array[Node3D] = []
var photo_posts: Array[Node3D] = []
var ducks: Array[Node3D] = []
var active_piece := -1
var photo_target := -1

func setup(game: Node3D, root: Control):
	world = game
	var keeper := Node3D.new()
	world.add_child(keeper)
	keeper.position = Areas.PARK_DESK+Vector3(0,0,-1.37)
	world.build_cozy_person(keeper,Color("#438379"))
	var nameboard := Label3D.new()
	keeper.add_child(nameboard)
	nameboard.text = "Park Keeper June"
	nameboard.font_size = 32
	nameboard.pixel_size = .01
	nameboard.position.y = 2.1
	nameboard.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	for pos in Areas.PARK_LITTER:
		var trash := Node3D.new()
		world.add_child(trash)
		trash.position = pos
		world.room_piece(trash,Vector3(0,.14,0),Vector3(.44,.21,.36),Color("#c99469"))
		var flag := Label3D.new()
		trash.add_child(flag)
		flag.text = "◆"
		flag.font_size = 40
		flag.pixel_size = .012
		flag.position.y = .72
		flag.modulate = Color("#efd08b")
		flag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		pieces.append(trash)
	for i in range(4):
		var duck := Node3D.new()
		world.add_child(duck)
		world.ball(Vector3(0,.15,0),Vector3(.60,.27,.74),Color("#dbd2b3"),duck)
		world.ball(Vector3(0,.38,.27),Vector3(.29,.3,.29),Color("#567c68"),duck)
		world.ball(Vector3(0,.35,.45),Vector3(.22,.11,.25),Color("#ddb26d"),duck)
		ducks.append(duck)
	move_ducks()
	action = Button.new()
	root.add_child(action)
	action.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	action.position += Vector2(-299,-194)
	action.size = Vector2(278,57)
	action.add_theme_font_size_override("font_size",18)
	action.pressed.connect(interact)
	action.hide()
	photo_action = Button.new()
	root.add_child(photo_action)
	photo_action.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	photo_action.position += Vector2(-299,-258)
	photo_action.size = Vector2(278,57)
	photo_action.add_theme_font_size_override("font_size",18)
	photo_action.pressed.connect(take_photo)
	photo_action.hide()
	for pos in Areas.PARK_PHOTOS:
		var post := Node3D.new()
		world.add_child(post)
		post.position = pos
		world.room_piece(post,Vector3(0,.50,0),Vector3(.13,1.0,.13),Color("#77634e"))
		world.room_piece(post,Vector3(0,1.0,0),Vector3(.74,.42,.12),Color("#779499"))
		var sign := Label3D.new()
		post.add_child(sign)
		sign.text = "PHOTO"
		sign.position.y = 1.36
		sign.pixel_size = .01
		sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		photo_posts.append(post)
	refresh_markers()

func refresh_markers():
	for i in range(pieces.size()):
		pieces[i].visible = world.maple_cleanup_active and (int(world.maple_cleanup_mask)&(1<<i))==0

func move_ducks():
	for i in range(ducks.size()):
		var angle: float = world.clock*.115+i*.38
		ducks[i].position = Vector3(Areas.LAKE.x+cos(angle)*15.2,.095,Areas.LAKE.y+sin(angle)*10.9)
		ducks[i].rotation.y = atan2(-sin(angle)*15.2,cos(angle)*10.9)

func updates():
	var p: Vector3 = world.alien.position
	if Areas.PARK_AREA.grow(12.0).has_point(Vector2(p.x,p.z)): move_ducks()
	update_action()
	update_photo_action()

func update_photo_action():
	photo_target = -1
	photo_action.hide()
	if world.maple_photo_paid or world.at_home_mode or world.emergency_active or world.jailed or world.police_escort or world.active_business>=0: return
	if world.alien.position.distance_to(Areas.PARK_DESK)<2.85:
		photo_action.text = "Claim photo trail reward • $4.50" if world.maple_photo_mask==7 else "Ask June about the photo trail"
		photo_action.show()
		return
	for i in range(photo_posts.size()):
		if (world.maple_photo_mask&(1<<i))==0 and photo_posts[i].position.distance_to(world.alien.position)<2.4:
			photo_target = i
			photo_action.text = "Take a park photo"
			photo_action.show()
			return

func take_photo():
	update_photo_action()
	if not photo_action.visible: return
	if photo_target>=0:
		world.maple_photo_mask |= 1<<photo_target
		var subject: String = ["Heron Hide","Maple Grove","Wildflower Hill"][photo_target]
		notice("Photo taken • "+subject if world.maple_photo_mask!=7 else "Photo trail complete • Return to June")
	elif world.maple_photo_mask==7:
		world.maple_photo_paid = true
		world.recycling_cash += 4.50
		notice("June bought your park photos • +$4.50")
	else:
		notice("June: Follow the back trail and take a photo at each of the three lookout posts.")
	update_photo_action()

func hide_actions():
	action.hide()
	photo_action.hide()

func update_action():
	active_piece = -1
	if world.at_home_mode or world.emergency_active or world.jailed or world.police_escort or world.active_business>=0:
		action.hide()
		return
	if world.alien.position.distance_to(Areas.PARK_DESK)<2.85 and world.maple_cleanup_mask!=ALL_PICKED_UP:
		action.text = "Start shore cleanup • $4" if not world.maple_cleanup_active else "Talk to Keeper June"
		action.show()
		return
	if world.alien.position.distance_to(Areas.PARK_DESK)<2.85 and world.maple_cleanup_active:
		action.text = "Finish shore cleanup • $4"
		action.show()
		return
	for i in range(pieces.size()):
		if pieces[i].visible and pieces[i].position.distance_to(world.alien.position)<1.9:
			active_piece = i
			action.text = "Pick up park litter"
			action.show()
			return
	action.hide()

func interact():
	update_action()
	if not action.visible: return
	if active_piece>=0:
		world.maple_cleanup_mask |= 1<<active_piece
		notice("Shore is clear • Return to Keeper June" if world.maple_cleanup_mask==ALL_PICKED_UP else "Park litter picked up")
	elif not world.maple_cleanup_active:
		world.maple_cleanup_active = true
		notice("Keeper June: Find four bits of litter around the lake trail.")
	elif world.maple_cleanup_mask==ALL_PICKED_UP:
		world.maple_cleanup_active = false
		world.recycling_cash += 4.0
		notice("Shore cleanup paid • +$4.00")
	else:
		notice("Keeper June: Check the picnic spots and the west shore.")
	refresh_markers()
	update_action()

func notice(words: String):
	world.recycle_notice = words
	world.recycle_notice_time = 6.0
