extends RefCounted

const WorldExpansion := preload("res://WorldExpansion.gd")

const LANDING := (Vector3(177.7,0,-95.1)+WorldExpansion.EASTBANK_SHIFT)
const TAGS := [(Vector3(213.5,0,-115.8)+WorldExpansion.EASTBANK_SHIFT),(Vector3(213.5,0,-131.4)+WorldExpansion.EASTBANK_SHIFT)]
const DOCK := (Vector3(217.9,0,-147.57)+WorldExpansion.EASTBANK_SHIFT)
const VALLEY := Vector3(8.5,0,-143.8)
const WINCH := Vector3(31.4,0,-171.5)
const RELAY := Vector3(42.25,0,-184.15)
const KNOCKS := [(Vector3(175.35,0,-101.6)+WorldExpansion.EASTBANK_SHIFT),(Vector3(175.35,0,-125.2)+WorldExpansion.EASTBANK_SHIFT),(Vector3(175.35,0,-152.15)+WorldExpansion.EASTBANK_SHIFT),
	(Vector3(194.4,0,-153.55)+WorldExpansion.EASTBANK_SHIFT),(Vector3(213.55,0,-151.0)+WorldExpansion.EASTBANK_SHIFT),DOCK]
const BANDS := ["Low band","Middle band","High band"]
const CARRIER := 1
const PULSE_COUNTS := [1,2,3]
const COPPER := Color("#d6a06a")
const WORN := Color("#596768")
const PULSE_COLOR := Color("#acebd3")

var world: Node3D
var hear_knock: AudioStreamPlayer3D
var radio: AudioStreamPlayer
var tones: Array[AudioStreamWAV] = []
var rings: Array[MeshInstance3D] = []
var relay_lamp: MeshInstance3D
var knock_step := -1
var knock_wait := 0.0
var message_read := false
var answer_found := false

func setup(game: Node3D):
	world = game
	hear_knock = AudioStreamPlayer3D.new()
	hear_knock.bus = &"Sound Effects"
	world.add_child(hear_knock)
	hear_knock.stream = sound(3,141.0,true)
	hear_knock.unit_size = 8.0
	hear_knock.max_distance = 31.0
	hear_knock.volume_db = -8.0
	radio = AudioStreamPlayer.new()
	radio.bus = &"Sound Effects"
	world.add_child(radio)
	radio.volume_db = -9.0
	for i in range(BANDS.size()): tones.append(sound(PULSE_COUNTS[i],280.0+154.0*i,false))

	for at: Vector3 in KNOCKS:
		var torus := TorusMesh.new()
		torus.inner_radius = .64
		torus.outer_radius = .72
		var edge: MeshInstance3D = world.mesh_at(torus,at+Vector3(0,.36,0),PULSE_COLOR)
		edge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		edge.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		edge.hide()
		rings.append(edge)

func sound(count: int, hz: float, wooden: bool) -> AudioStreamWAV:
	var wave := AudioStreamWAV.new()
	wave.format = AudioStreamWAV.FORMAT_16_BITS
	wave.mix_rate = 11025
	var samples := PackedByteArray()
	var period := .23 if wooden else .25
	var length := .115 if wooden else .152
	var frames := ceili((period*count+.07)*wave.mix_rate)
	samples.resize(frames*2)
	for i in range(frames):
		var time := float(i)/wave.mix_rate
		var t := fposmod(time,period)
		if int(floor(time/period))>=count or t>=length: continue
		var envelope := minf(1.0,t*435.0)*pow(1.0-t/length,3.0 if wooden else 1.7)
		var resonances := sin(hz*TAU*t)+.28*sin(hz*2.63*TAU*t) if wooden else sin(hz*TAU*t)
		samples.encode_s16(i*2,roundi(12700.0*envelope*resonances))
	wave.data = samples
	return wave

func decorate_landing(marker: Node3D):
	var wood := Color("#806851")
	world.room_piece(marker,Vector3(0,.12,0),Vector3(3.45,.22,2.05),wood)
	for side in [-1.0,1.0]:
		world.room_piece(marker,Vector3(side*1.55,.65,-.7),Vector3(.20,1.3,.20),wood.darkened(.2))
		world.room_piece(marker,Vector3(side*1.55,.42,-.7),Vector3(.255,.13,.255),COPPER)
	world.room_piece(marker,Vector3(0,1.05,-.7),Vector3(2.94,.63,.13),wood.darkened(.13))
	world.room_piece(marker,Vector3(0,1.02,-.61),Vector3(.75,.44,.044),Color("#d7caac"))

func decorate_dock(marker: Node3D):
	for x in [-1.15,1.15]:
		world.room_piece(marker,Vector3(x,.88,-.90),Vector3(.17,1.78,.18),WORN)
	world.room_piece(marker,Vector3(0,1.70,-.77),Vector3(2.68,.14,1.22),WORN.lightened(.1))
	world.room_piece(marker,Vector3(0,.41,-.37),Vector3(1.58,.78,.71),Color("#745c48"))
	for j in range(8):
		world.room_piece(marker,Vector3((j-3.5)*.16,.88,-.39),Vector3(.075,.19,.42),COPPER)
	world.room_piece(marker,Vector3(.52,.91,-.68),Vector3(.32,.11,.33),PULSE_COLOR)

func decorate_relay(marker: Node3D):
	var pole: MeshInstance3D = world.room_piece(marker,Vector3(0,1.04,-.31),Vector3(.14,2.08,.14),WORN)
	pole.rotation.z = -.09
	for upper in [1.64,2.09]:
		var aerial: MeshInstance3D = world.room_piece(marker,Vector3(.06,upper,-.31),Vector3(1.43,.064,.11),COPPER)
		aerial.rotation.z = -.12
	world.room_piece(marker,Vector3(0,.41,-.37),Vector3(.77,.81,.67),WORN.darkened(.16))
	world.room_piece(marker,Vector3(0,.59,-.018),Vector3(.39,.19,.051),PULSE_COLOR.darkened(.43))
	relay_lamp = world.room_piece(marker,Vector3(0,.59,.01),Vector3(.32,.12,.035),PULSE_COLOR)
	relay_lamp.material_override.emission_enabled = true
	relay_lamp.material_override.emission = PULSE_COLOR
	relay_lamp.hide()

func decorate_winch(marker: Node3D):
	world.room_piece(marker,Vector3(0,.16,0),Vector3(1.30,.32,1.0),WORN)
	for x in [-.47,.47]:
		world.room_piece(marker,Vector3(x,.50,0),Vector3(.17,.68,.73),WORN.darkened(.18))
	var drum := CylinderMesh.new()
	drum.top_radius = .28
	drum.bottom_radius = .28
	drum.height = .78
	world.mesh_at(drum,Vector3(0,.51,0),COPPER.darkened(.18),marker).rotation.z = PI/2
	world.room_piece(marker,Vector3(.55,.48,.31),Vector3(.19,.41,.10),COPPER)

func next_knock() -> Vector3:
	if knock_step>=0 and knock_step<KNOCKS.size(): return KNOCKS[knock_step]
	return DOCK

func listening() -> bool:
	return knock_step>=0 and knock_step<KNOCKS.size()

func start_listening():
	if knock_step<0:
		knock_step = 0
		knock_wait = 0.0

func dock_found() -> bool:
	return knock_step==KNOCKS.size()

func tick(delta: float, walking: bool):
	if radio.playing and (not world.technology.panel.visible or not world.technology.panel.heading.text.begins_with("Receiver")):
		radio.stop()
	var can_listen: bool = walking and listening() and world.active_business<0 and not world.escape_pod.inside \
		and not world.inside_mode and not world.at_home_mode
	if can_listen and world.alien.position.distance_squared_to(next_knock())<2.35*2.35:
		knock_step += 1
		knock_wait = 0.0
		if dock_found(): notify("Eastbank • You found the maintenance dock.")
	can_listen = can_listen and listening()
	var close_enough: bool = can_listen and world.alien.position.distance_squared_to(next_knock())<31.0*31.0
	if close_enough:
		# The orthographic camera is far overhead. Keep the cue's direction and range relative to the player.
		hear_knock.global_position = world.view_camera.global_position+next_knock()-world.alien.global_position
		knock_wait -= delta
		if knock_wait<=0.0:
			hear_knock.play()
			knock_wait = 2.7
	elif hear_knock.playing:
		hear_knock.stop()
	for i in range(rings.size()):
		var pulse := close_enough and i==knock_step and knock_wait>=1.99
		rings[i].visible = pulse
		if pulse:
			var grow := 1.0 + fposmod((2.7-knock_wait)*4.35,1.0)*.57
			rings[i].scale = Vector3(grow,1.0,grow)

func play_band(band: int):
	radio.stream = tones[band]
	radio.play()

func notify(words: String):
	world.recycle_notice = words
	world.recycle_notice_time = 7.0
	world.refresh_recycling_hud()

func snapshot() -> Dictionary:
	return {"knock":knock_step,"message_read":message_read,"answer":answer_found}

func valid_snapshot(data: Variant, in_orbit: bool) -> bool:
	if not data is Dictionary: return false
	var step: Variant = data.get("knock",-1)
	var read: Variant = data.get("message_read",false)
	var answer: Variant = data.get("answer",false)
	return step is int and step in range(-1,KNOCKS.size()+1) and read is bool and answer is bool \
		and (not (read or answer) or in_orbit) and (not answer or read)

func restore(data: Dictionary):
	knock_step = data.get("knock",-1)
	knock_wait = 0.0
	message_read = data.get("message_read",false)
	answer_found = data.get("answer",false)
	hear_knock.stop()
	radio.stop()
	for ring in rings: ring.hide()
