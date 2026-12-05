extends RefCounted

enum Beat { RELAY, LANTERN, ARCHIVE, SALVAGE, SEARCH }

const RANGE := 9.5
const SLEEP_SYNC_WAIT := 3.0
const LINES := [
	"Relay technician: Kit, listen. That pulse came back twice!",
	"Ferry keeper: Lamp’s up. There’s a waybill on that post.",
	"Archivist: We have the index. Post the notice for the missing survey.",
	"Salvage worker: Steady. That crate keeps turning itself upright.",
	"Ranger: It’s blinking again. Mark this trail before we lose the signal.",
]
const COLORS := [Color("#b1e4d4"),Color("#f9cb82"),Color("#e5cb9d"),Color("#d4a55c"),Color("#a7e8b8")]

var world: Node3D
var seen := 0
var pending_day := -1
var pending_left := 0.0
var after_sleep: Callable
var stage_root: Node3D
var performer: Node3D
var item: Node3D
var glow: MeshInstance3D
var beat: int

func setup(game: Node3D):
	world = game

func restore(watched: int):
	seen = watched
	pending_day = -1
	after_sleep = Callable()

func sleep_finished(slept_on_day: int, finished: Callable):
	if world.lan_coop.is_guest() and world.day<=slept_on_day:
		pending_day = slept_on_day
		pending_left = SLEEP_SYNC_WAIT
		after_sleep = finished
		return
	if not try_play(true,finished): finished.call()

func update(delta: float) -> bool:
	if world.world_cutscenes.active(): return true
	if pending_day>=0:
		pending_left -= delta
		if world.day<=pending_day and pending_left>0.0: return false
		pending_day = -1
		var finished := after_sleep
		after_sleep = Callable()
		if try_play(true,finished): return true
		finished.call()
	return try_play(false)

func event_position(part: int, location: bool) -> Vector3:
	var story = world.adventure
	if story.FIELD_ROUTES.has(part):
		var route: Array = story.FIELD_ROUTES[part]
		return story.sites[route[1] if location else route[0]].global_position
	return story.casebook.encounters.anchors[part].global_position

func try_play(from_sleep: bool, finished: Callable = Callable()) -> bool:
	if not world.alien.visible or world.escape_pod.crash_time>=0.0 or world.technology.panel.visible \
		or world.shop_life.panel.visible or world.house_co_owner.panel.visible or world.settings_panel.visible:
		return false
	if not (world.technology.field_safe() if from_sleep else world.technology.outdoor_safe()): return false
	var story = world.adventure
	for part: int in story.LEAD_EVENTS:
		if seen&(1<<part) or not story.lead_event_happened(part): continue
		var place := event_position(part,true)
		if not from_sleep:
			var player: Vector3 = world.alien.position
			if minf(player.distance_squared_to(place),player.distance_squared_to(event_position(part,false)))>RANGE*RANGE:
				continue
		var event: Dictionary = story.LEAD_EVENTS[part]
		seen |= 1<<part
		build_stage(place,event.beat)
		world.world_cutscenes.town_event(
			place+Vector3(0,.94,0),
			"Town bulletin • "+event.name if from_sleep else event.name,
			LINES[beat],event.time,animate,clear_stage,finished)
		return true
	return false

func build_stage(at: Vector3, scene_beat: int):
	beat = scene_beat
	stage_root = Node3D.new()
	world.add_child(stage_root)
	stage_root.position = at
	performer = Node3D.new()
	stage_root.add_child(performer)
	performer.position = Vector3(-1.65,0,1.00)
	var rng := RandomNumberGenerator.new()
	rng.seed = 8247+beat*43
	world.build_cozy_person(performer,[Color("#806e97"),Color("#626879"),Color("#70504c"),
		Color("#3d796d"),Color("#618a67")][beat],rng,"ranger" if beat==Beat.SEARCH else "")
	item = Node3D.new()
	stage_root.add_child(item)
	var color: Color = COLORS[beat]
	match beat:
		Beat.RELAY, Beat.SEARCH:
			world.room_piece(item,Vector3.ZERO,Vector3(.47,.29,.23),Color("#415462"))
			world.room_piece(item,Vector3(-.17,.22,0),Vector3(.04,.27,.054),Color("#8493a4"))
		Beat.LANTERN:
			world.room_piece(item,Vector3(0,.12,0),Vector3(.27,.08,.23),Color("#48464a"))
			world.room_piece(item,Vector3(0,-.15,0),Vector3(.31,.10,.28),Color("#6c5b48"))
		Beat.ARCHIVE:
			world.room_piece(item,Vector3.ZERO,Vector3(.68,.51,.045),color)
			for y in [-.12,-.025,.09]:
				world.room_piece(item,Vector3(0,y,.031),Vector3(.43,.025,.015),Color("#816750"))
		Beat.SALVAGE:
			world.room_piece(item,Vector3.ZERO,Vector3(.90,.52,.62),Color("#795c48"))
			for x in [-.32,.32]:
				world.room_piece(item,Vector3(x,.16,.319),Vector3(.07,.25,.034),color)
	if beat in [Beat.RELAY,Beat.LANTERN,Beat.SEARCH]:
		var lamp_size := Vector3(.20,.26,.21) if beat==Beat.LANTERN else Vector3(.20,.091,.042)
		glow = world.ball(Vector3(0,-.015,.105),lamp_size,color,item)
		glow.material_override.emission_enabled = true
		glow.material_override.emission = color
		glow.hide()
	animate(0.0)

func animate(seconds: float):
	var motion: float = smoothstep(.25,1.55,seconds)
	var start := Vector3(-1.65,0,1.0)
	var end := Vector3(-.79,0,.53)
	performer.position = start.lerp(end,smoothstep(.1,.61,seconds))
	var low := Vector3(-.33,.24,.43)
	var high := Vector3(.18,1.0,.12)
	match beat:
		Beat.LANTERN: high = Vector3(.32,1.61,.10)
		Beat.ARCHIVE: high = Vector3(.16,1.29,-.18)
		Beat.SALVAGE:
			low = Vector3(1.13,-.08,.42)
			high = Vector3(.2,.41,.32)
	item.position = low.lerp(high,motion)+Vector3.UP*sin(motion*PI)*.18
	item.rotation.z = sin(seconds*4.5)*.18*(1.0-motion)
	if beat==Beat.SALVAGE: item.rotation.y = motion*PI*.7
	if is_instance_valid(glow):
		glow.visible = seconds>=1.05 and (beat==Beat.LANTERN or fposmod(seconds,.68)<.31)
	var scenes = world.world_cutscenes
	scenes.face(performer,item.global_position)
	if seconds<.61:
		world.animate_walking_pose(performer,sin(seconds*17.0)*.46)
	else:
		var pose: int = scenes.Motion.Pose.WORK if seconds<1.72 else scenes.Motion.Pose.TALK
		scenes.pose(performer,pose)

func clear_stage():
	stage_root.hide()
	stage_root.queue_free()
	stage_root = null
	performer = null
	item = null
	glow = null
