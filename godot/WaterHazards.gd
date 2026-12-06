extends RefCounted

const WorldExpansion := preload("res://WorldExpansion.gd")

const Areas := preload("res://OuterAreas.gd")
const Alligator := preload("res://BogAlligator.gd")
const RIVER_WIDTH := 3.4
const CURRENT_SPEED := 2.8
const PADDLE_SPEED := 1.85
const SWIM_TIME := 8.0
const LAKE_DROP := 2.45
const RECOVERY_FADE := 1.50
const GATOR_ROUTES := [
	[(Vector3(108,0,-121)+WorldExpansion.EASTBANK_SHIFT),(Vector3(103,0,-119)+WorldExpansion.EASTBANK_SHIFT),(Vector3(96,0,-120)+WorldExpansion.EASTBANK_SHIFT),(Vector3(103,0,-123)+WorldExpansion.EASTBANK_SHIFT)],
	[(Vector3(157,0,-124)+WorldExpansion.EASTBANK_SHIFT),(Vector3(164,0,-127)+WorldExpansion.EASTBANK_SHIFT),(Vector3(163,0,-135)+WorldExpansion.EASTBANK_SHIFT),(Vector3(154,0,-130)+WorldExpansion.EASTBANK_SHIFT)],
	[(Vector3(187,0,-168)+WorldExpansion.EASTBANK_SHIFT),(Vector3(193,0,-175)+WorldExpansion.EASTBANK_SHIFT),(Vector3(193,0,-183.4)+WorldExpansion.EASTBANK_SHIFT),(Vector3(185,0,-173)+WorldExpansion.EASTBANK_SHIFT)],
	[(Vector3(219,0,-163)+WorldExpansion.EASTBANK_SHIFT),(Vector3(224,0,-162)+WorldExpansion.EASTBANK_SHIFT),(Vector3(232,0,-160)+WorldExpansion.EASTBANK_SHIFT),(Vector3(224,0,-167)+WorldExpansion.EASTBANK_SHIFT)],
	[(Vector3(96,0,-164)+WorldExpansion.EASTBANK_SHIFT),(Vector3(92,0,-163)+WorldExpansion.EASTBANK_SHIFT),(Vector3(86,0,-166)+WorldExpansion.EASTBANK_SHIFT),(Vector3(93,0,-167)+WorldExpansion.EASTBANK_SHIFT)],
]
# Swim pace, crawl pace, basking time, and the distance each will investigate.
const GATOR_TEMPERAMENTS := [
	Vector4(1.32,.59,5.8,10.5), Vector4(1.16,.49,9.4,8.5),
	Vector4(1.44,.66,3.8,11.5), Vector4(1.04,.52,12.4,7.5), Vector4(1.22,.56,7.1,9.1),
]

enum Phase { DRY, BOG, LAKE_SHALLOWS, RIVER_SLIP, CURRENT, SINKING, RESPAWNING }
enum Cause { CURRENT, LAKE, ALLIGATOR, ALLIGATOR_BANK }
const RECOVERY_MESSAGES := [
	"You ran out of strength in the river.",
	"You lost your footing past Maple Lake's shallows.",
	"You were pulled under by an alligator in the bog.",
	"An alligator caught you on the bank.",
]

var world: Node3D
var current_channel := WorldExpansion.MAIN_RIVER
var phase := Phase.DRY
var cause := Cause.CURRENT
var phase_time := 0.0
var swim_left := SWIM_TIME
var alligators: Array[Alligator] = []
var attacker: Alligator
var gator_near := false
var warning: Label
var stamina: ProgressBar
var overlay_caption: Label
var ripple: MeshInstance3D
var ripple_material: StandardMaterial3D
var droplets: Array[MeshInstance3D] = []
var splash_origin := Vector3.ZERO
var splash_power := 1.0
var splash_time := 1.0
var step_timer := 0.0
var sink_origin := Vector3.ZERO

func setup(game: Node3D, hud: Control):
	world = game
	for i in range(GATOR_ROUTES.size()):
		var gator := Alligator.new()
		world.add_child(gator)
		gator.setup(world,GATOR_ROUTES[i],GATOR_TEMPERAMENTS[i],float(i)*.20)
		alligators.append(gator)

	var ring := TorusMesh.new()
	ring.inner_radius = .28
	ring.outer_radius = .31
	ring.rings = 20
	ring.ring_segments = 5
	ripple = world.mesh_at(ring,Vector3.ZERO,Color("#caf4ee"))
	ripple_material = ripple.material_override
	ripple_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ripple_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ripple.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in range(9):
		var drop: MeshInstance3D = world.ball(Vector3.ZERO,Vector3(.075,.125,.075),Color("#c8eee7"))
		drop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		droplets.append(drop)

	var prompt := VBoxContainer.new()
	hud.add_child(prompt)
	prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	prompt.offset_left = -130
	prompt.offset_right = 130
	prompt.offset_top = -108
	prompt.offset_bottom = -34
	prompt.grow_horizontal = Control.GROW_DIRECTION_BOTH
	prompt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	warning = Label.new()
	prompt.add_child(warning)
	warning.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	warning.add_theme_font_size_override("font_size",18)
	warning.add_theme_color_override("font_shadow_color",Color("#17222f"))
	warning.add_theme_constant_override("shadow_offset_x",1)
	warning.add_theme_constant_override("shadow_offset_y",2)
	stamina = ProgressBar.new()
	prompt.add_child(stamina)
	stamina.max_value = SWIM_TIME
	stamina.show_percentage = false
	stamina.custom_minimum_size.y = 10.0
	stamina.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay_caption = world.sleep_caption
	reset()

func reset():
	finish_water()
	attacker = null
	splash_time = 1.0
	for gator in alligators: gator.reset()
	fade_splash(0.0)

func finish_water():
	phase = Phase.DRY
	phase_time = 0.0
	warning.hide()
	stamina.hide()

func wet() -> bool:
	return phase!=Phase.DRY

func in_current() -> bool:
	return phase in [Phase.RIVER_SLIP,Phase.CURRENT]

func in_recovery() -> bool:
	return phase in [Phase.SINKING,Phase.RESPAWNING]

func location_label() -> String:
	if in_current() or (phase==Phase.SINKING and cause==Cause.CURRENT): return "River current"
	if phase==Phase.BOG or (phase==Phase.SINKING and cause in [Cause.ALLIGATOR,Cause.ALLIGATOR_BANK]): return "Eastbank Bog"
	return "Maple Lake"

func walk_speed(base: float) -> float:
	if phase==Phase.BOG: return 1.32
	if phase==Phase.LAKE_SHALLOWS: return 1.60
	return base

func channel_at(p: Vector3, margin: float = 0.0) -> int:
	for channel in range(WorldExpansion.CHANNEL_STARTS.size()):
		var flow := WorldExpansion.channel_axes(channel,p)
		if flow.x<WorldExpansion.CHANNEL_STARTS[channel] or flow.x>WorldExpansion.CHANNEL_ENDS[channel]: continue
		if absf(flow.y-WorldExpansion.channel_center(channel,flow.x))<WorldExpansion.CHANNEL_WIDTHS[channel]+margin:
			return channel
	return -1

func river_channel(p: Vector3) -> bool:
	return channel_at(p)>=0

func river_entry(p: Vector3) -> bool:
	var channel := channel_at(p)
	return channel>=0 and not world.bridge_lane(p,3.1,channel) and not world.on_fishing_dock(p) \
		and not preload("res://OldTownArt.gd").FERRY_PIER.has_point(Vector2(p.x,p.z))

func dry_river_bank(p: Vector3, side: float, channel: int = WorldExpansion.MAIN_RIVER) -> Vector3:
	var width: float = WorldExpansion.CHANNEL_WIDTHS[channel]+.43
	var along := WorldExpansion.channel_axes(channel,p).x
	var exit := WorldExpansion.walkable_shore(WorldExpansion.channel_point(channel,along,side*width))
	# At a confluence the first bank can still be in the joining stream.
	for bank_side in [side,-side]:
		for shift in [0.0,1.0,-1.0,2.5,-2.5,4.5,-4.5,7.0,-7.0]:
			for setback in [0.0,2.1,4.3]:
				var bank := WorldExpansion.walkable_shore(WorldExpansion.channel_point(channel,along+shift,bank_side*(width+setback)))
				if not river_channel(bank) and not world.world_blocked(bank,p): return bank
	return exit

func river_save_position(p: Vector3) -> Vector3:
	var channel: int = current_channel if in_current() else maxi(0,channel_at(p))
	var flow := WorldExpansion.channel_axes(channel,p)
	var side := -1.0 if flow.y<WorldExpansion.channel_center(channel,flow.x) else 1.0
	return dry_river_bank(p,side,channel)

func stage(next: Phase, text: String):
	phase = next
	phase_time = 0.0
	step_timer = 0.0
	warning.text = text
	warning.show()
	stamina.visible = next==Phase.CURRENT

func update_alligators(delta: float, focus: Vector3, sight_range: float, players_exposed: bool):
	var player: Vector3 = world.alien.position
	gator_near = false
	var vulnerable := players_exposed and not in_recovery() and not in_current() and not Areas.on_bog_boardwalk(player)
	for gator in alligators:
		if gator.gap(gator.position,focus)>sight_range: continue
		if gator.step(delta,player,vulnerable):
			attacker = gator
			var reason := Cause.ALLIGATOR_BANK if gator.grab_on_land else Cause.ALLIGATOR
			start_sinking(reason,"An alligator grabbed you on the bank!" if gator.grab_on_land else "An alligator grabbed you!")
			return
		if gator.marked_player:
			gator_near = true
			if not Areas.in_bog_water(player): world.wildlife_notice("An alligator is watching you. Back away.")

func update_footing(delta: float, walking: bool) -> bool:
	var player: Node3D = world.alien
	var p := player.position
	if river_entry(p):
		current_channel = channel_at(p)
		stage(Phase.RIVER_SLIP,"You slipped into the river!")
		swim_left = SWIM_TIME
		splash_at(p,1.20)
		return true
	var depth := Areas.maple_depth(p)
	if depth>=LAKE_DROP:
		if phase==Phase.LAKE_SHALLOWS: player.position.y = -.40
		start_sinking(Cause.LAKE,"The lake drops away under your feet!")
		return true
	var bog := Areas.in_bog_water(p)
	if not bog and depth<=.16:
		if wet():
			splash_at(p,.49)
			finish_water()
		return false
	var next := Phase.BOG if bog else Phase.LAKE_SHALLOWS
	if phase!=next:
		stage(next,"Bog • Shallow water" if bog else "Maple Lake • Shallows")
		splash_at(p,.56)
	phase_time += delta
	player.position.y = -(.36 if bog else lerpf(.12,.40,depth/LAKE_DROP))*smoothstep(0.0,.27,phase_time)
	if bog:
		warning.text = "Alligator! Get to the boardwalk!" if gator_near else "Bog • Wade to the boardwalk"
	else:
		warning.text = "Maple Lake • Deep water ahead"
	step_timer -= delta
	if walking and step_timer<=0.0 and splash_time>=.47:
		splash_at(p,.42)
		step_timer = .52
	return true

func step_current(delta: float, direction: Vector3):
	var player: Node3D = world.alien
	var p := player.position
	phase_time += delta
	var flow := WorldExpansion.channel_axes(current_channel,p)
	var stroke_direction := WorldExpansion.channel_axes(current_channel,direction)
	var offset := flow.y-WorldExpansion.channel_center(current_channel,flow.x)
	var forward := CURRENT_SPEED+stroke_direction.x*.64
	var limit: float = world.MAP_HALF_DEPTH if current_channel==WorldExpansion.WEST_FORK else world.MAP_HALF_WIDTH
	var along := clampf(flow.x+forward*delta,-limit,limit)
	var sideways := stroke_direction.y*PADDLE_SPEED-offset*.14
	var new_offset := offset+sideways*delta
	var next_position := WorldExpansion.channel_point(current_channel,along,new_offset)
	var steer := absf(stroke_direction.y)
	if phase==Phase.RIVER_SLIP:
		var fall := smoothstep(0.0,.48,phase_time)
		player.position = next_position+Vector3.DOWN*.81*fall
		player.rotation.x = .92*sin(fall*PI)
		player.rotation.z = -.42*sin(fall*PI)
		pose_arms(-1.65*fall,-1.25*fall)
		pose_legs(.57*sin(fall*PI),-.72*sin(fall*PI))
		if phase_time>=.48:
			stage(Phase.CURRENT,"Swept downstream • Steer to either bank")
			stamina.value = swim_left
	else:
		swim_left = maxf(0.0,swim_left-delta)
		player.position = next_position+Vector3.UP*(-.81+sin(phase_time*8.0)*.10)
		var tangent := next_position-p
		player.rotation.y = lerp_angle(player.rotation.y,atan2(tangent.x,tangent.z),minf(delta*5.0,1.0))
		player.rotation.x = .72+sin(phase_time*7.0)*.12
		player.rotation.z = direction.z*.19+sin(phase_time*9.0)*.13
		var stroke := sin(phase_time*11.0)
		pose_arms(-1.34+stroke*(.55+steer*.24),-1.34-stroke*(.55+steer*.24))
		pose_legs(stroke*.27,-stroke*.27)
		stamina.value = swim_left
		if splash_time>=.43: splash_at(player.position,.71+steer*.16)
	if absf(new_offset)>=WorldExpansion.CHANNEL_WIDTHS[current_channel]+.10 or along>=WorldExpansion.CHANNEL_ENDS[current_channel]:
		var bank := dry_river_bank(player.position,1.0 if new_offset>=0 else -1.0,current_channel)
		player.position = bank
		player.rotation.x = 0.0
		player.rotation.z = 0.0
		pose_arms(0.0,0.0)
		pose_legs(0.0,0.0)
		splash_at(bank,.72)
		finish_water()
		world.recycle_notice = "You climbed out of the river."
		world.recycle_notice_time = 4.0
	elif phase==Phase.CURRENT and swim_left<=0.0:
		start_sinking(Cause.CURRENT,"You're too tired to stay afloat.")

func start_sinking(reason: Cause, message: String):
	if in_recovery(): return
	cause = reason
	sink_origin = world.alien.position
	stage(Phase.SINKING,message)
	world.stop_player_input()
	overlay_caption.text = ""
	world.sleep_overlay.color.a = 0.0
	world.sleep_overlay.show()
	if cause!=Cause.ALLIGATOR_BANK: splash_at(sink_origin,1.48 if cause==Cause.ALLIGATOR else 1.25)

func step_recovery(delta: float):
	if not in_recovery(): return
	phase_time += delta
	if phase==Phase.RESPAWNING:
		world.sleep_overlay.color.a = 1.0-smoothstep(.62,1.42,phase_time)
		if phase_time>=1.42:
			world.sleep_overlay.hide()
			finish_water()
			world.stop_player_input()
		return
	var player: Node3D = world.alien
	var t := clampf(phase_time/RECOVERY_FADE,0.0,1.0)
	var under := smoothstep(.31,1.0,t)
	match cause:
		Cause.LAKE:
			var stumble := smoothstep(0.0,.34,t)
			var facing := Vector3(sin(player.rotation.y),0,cos(player.rotation.y))
			player.position = sink_origin+facing*stumble*.78+Vector3(0,-.54*stumble-1.78*under,0)
			player.rotation.x = .94*sin(stumble*PI)+.34*under
			player.rotation.z = -.36*sin(t*TAU)
			pose_arms(-2.0+.59*sin(t*TAU*2.5),-2.0-.59*sin(t*TAU*2.5))
			pose_legs(.73*sin(stumble*PI),-.52*sin(stumble*PI))
		Cause.ALLIGATOR, Cause.ALLIGATOR_BANK:
			var on_bank := cause==Cause.ALLIGATOR_BANK
			var pull := smoothstep(.12,.72,t)
			var roll := smoothstep(.12,.79,t)*TAU
			var drop := -.08+sin(roll*.5)*.24 if on_bank else -.30*pull-1.74*under
			player.position = sink_origin-attacker.heading*pull*(.49 if on_bank else .92)+Vector3(0,drop,0)
			player.rotation.x = lerpf(0.0,PI*.5,smoothstep(0.0,.27,t)) if on_bank else .43*sin(t*TAU*1.3)
			player.rotation.z = roll
			pose_arms(-1.38-.82*sin(t*TAU*2.0),-1.38+.82*sin(t*TAU*2.0))
			pose_legs(.48*sin(t*TAU*2.6),-.38*sin(t*TAU*2.6))
			attacker.animate_grab(t)
		Cause.CURRENT:
			var flow := WorldExpansion.channel_axes(current_channel,sink_origin)
			var along: float = minf(flow.x+phase_time*CURRENT_SPEED,WorldExpansion.CHANNEL_ENDS[current_channel])
			var offset := flow.y-WorldExpansion.channel_center(current_channel,flow.x)
			player.position = WorldExpansion.channel_point(current_channel,along,offset,sink_origin.y-1.55*under)
			player.rotation.x = .72+under*.76
			player.rotation.z = .18*sin(t*TAU)+under*.32
			var fade_stroke := sin(t*TAU*1.7)*(1.0-t)*.55
			pose_arms(-1.34+fade_stroke,-1.34-fade_stroke)
			pose_legs(fade_stroke*.3,-fade_stroke*.3)
	if cause!=Cause.ALLIGATOR_BANK and phase_time>=.64 and splash_time>=.54: splash_at(player.position,.65)
	fade_splash(delta)
	world.follow_player(delta)
	world.sleep_overlay.color.a = smoothstep(.82 if cause==Cause.ALLIGATOR_BANK else .64,1.0,t)
	if t>=1.0:
		world.sleep_overlay.color.a = 1.0
		reset()
		phase = Phase.RESPAWNING
		phase_time = 0.0
		world.wake_in_respawn_tube(RECOVERY_MESSAGES[cause])

func pose_arms(left: float, right: float):
	world.alien.get_node("LeftArm").rotation.x = left
	world.alien.get_node("RightArm").rotation.x = right

func pose_legs(left: float, right: float):
	world.alien.get_node("LeftLeg").rotation.x = left
	world.alien.get_node("RightLeg").rotation.x = right

func splash_at(p: Vector3, strength: float):
	splash_origin = Vector3(p.x,.14,p.z)
	splash_power = strength
	splash_time = 0.0

func fade_splash(delta: float):
	splash_time = minf(splash_time+delta,.80)
	var t := splash_time/.80
	ripple.visible = t<1.0
	if ripple.visible:
		ripple.position = splash_origin
		var spread := splash_power*lerpf(.85,4.4,t)
		ripple.scale = Vector3(spread,.36,spread)
		ripple_material.albedo_color.a = (1.0-t)*.78
	for i in range(droplets.size()):
		var drop := droplets[i]
		drop.visible = t<.69 and splash_power>.60
		if drop.visible:
			var angle := i*TAU/droplets.size()+phase_time*.14
			var distance := (.1+t*.99)*splash_power
			drop.position = splash_origin+Vector3(cos(angle)*distance,sin(t*PI/.69)*(.29+float(i%3)*.12)*splash_power,sin(angle)*distance)
