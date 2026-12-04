extends RefCounted

const Character := preload("res://GobkitCharacter.gd")
const YOUNG := ["Schoolkid", "Schoolboy", "Schoolgirl", "BallKid", "BugNetGirl", "DinoHoodKid", "PinwheelGirl", "TeddyGirl"]
const FRAMES := [Vector2(1.75,.93), Vector2(1.87,.95), Vector2(1.64,1.05), Vector2(1.76,1.12)]
const PLAYER_FRAMES := [Vector2(1.78,.93), Vector2(1.72,.93), Vector2(1.85,1.0),
	Vector2(1.72,1.0), Vector2(1.81,.95), Vector2(1.77,1.0), Vector2(1.76,.94),
	Vector2(1.78,.98), Vector2(1.81,1.02), Vector2(1.82,.98)]
# Hat seats measured on the player models in their rest pose.
const PLAYER_HAT_SEATS := [
	Vector3(.061,1.674,-.018), Vector3(.056,1.603,-.016), Vector3(.061,1.752,-.020),
	Vector3(.061,1.605,-.008), Vector3(.056,1.585,.085), Vector3(.061,1.657,-.018),
	Vector3(.056,1.554,.074), Vector3(.061,1.674,-.020), Vector3(.060,1.656,-.018), Vector3(.060,1.704,-.018),
]
const PLAYER_HAT_SCALES := [
	Vector3(1.15,1.08,1.16), Vector3(1.08,1.04,1.05), Vector3(1.21,1.08,1.18),
	Vector3(1.17,1.06,1.15), Vector3(1.08,1.04,1.03), Vector3(1.19,1.08,1.18),
	Vector3(1.10,1.05,1.06), Vector3(1.18,1.07,1.14), Vector3(1.18,1.08,1.16), Vector3(1.18,1.08,1.15),
]
var roster: Dictionary = read_roster()
var scene_cache: Dictionary = {}
var assigned: Dictionary = {}
var counters: Dictionary = {}

func read_roster() -> Dictionary:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://gobkit_roster.json"))
	return data if data is Dictionary else {}

func dress(actor: Node3D, group: String, fixed_index: int = -1) -> Character:
	if roster.is_empty():
		return null
	var choices: Array = roster.get(group, roster["resident"])
	var index: int = counters.get(group, 0) if fixed_index < 0 else fixed_index
	if fixed_index < 0:
		counters[group] = index + 1
	var entry: Dictionary = choices[posmod(index, choices.size())]
	var model: String = entry.model
	var asset := "Player" + model if group == "player" else model
	if not scene_cache.has(asset):
		var path := "res://characters/%s.glb" % asset
		scene_cache[asset] = load(path) as PackedScene if ResourceLoader.exists(path) else null
	var scene: PackedScene = scene_cache[asset]
	if not scene:
		return null

	var character := Character.new()
	var frames := PLAYER_FRAMES if group == "player" else FRAMES
	var frame: Vector2 = frames[posmod(index,frames.size())]
	if group != "player" and model in YOUNG:
		frame.x *= .87
	if not character.build(actor, scene, frame.x, frame.y, group == "player"):
		character.free()
		return null
	character.set_temperament(index if group != "player" else 0)
	if group == "player":
		var preset := posmod(index, PLAYER_HAT_SEATS.size())
		character.fit_hat(PLAYER_HAT_SEATS[preset], PLAYER_HAT_SCALES[preset])
		character.set_meta("preset_index", index)
	actor.set_meta("gobkit_character", character)
	actor.set_meta("gobkit_model", model)
	assigned[model] = entry.pack
	return character
