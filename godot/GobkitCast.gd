extends RefCounted

const Character := preload("res://GobkitCharacter.gd")
const YOUNG := ["Schoolkid", "Schoolboy", "Schoolgirl", "BallKid", "BugNetGirl", "DinoHoodKid", "PinwheelGirl", "TeddyGirl"]
const FRAMES := [Vector2(1.75, .93), Vector2(1.87, .95), Vector2(1.64, 1.05), Vector2(1.76, 1.12)]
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
	if not scene_cache.has(model):
		var path := "res://characters/%s.glb" % model
		scene_cache[model] = load(path) as PackedScene if ResourceLoader.exists(path) else null
	var scene: PackedScene = scene_cache[model]
	if not scene:
		return null

	var character := Character.new()
	var frame: Vector2 = FRAMES[posmod(index, FRAMES.size())] if group != "player" else Vector2(1.78, .93)
	if model in YOUNG:
		frame.x *= .87
	if not character.build(actor, scene, frame.x, frame.y, group == "player"):
		character.free()
		return null
	character.set_temperament(index if group != "player" else 0)
	actor.set_meta("gobkit_character", character)
	actor.set_meta("gobkit_model", model)
	assigned[model] = entry.pack
	return character
