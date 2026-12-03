extends Node3D

const WARDROBE := preload("res://GobkitWardrobe.gdshader")
const MOVE_DISTANCE := 78.0
const LIMBS := ["LeftLeg", "RightLeg", "LeftArm", "RightArm"]
const POSE_BONES := ["LeftThigh", "RightThigh", "LeftUpperArm", "RightUpperArm"]

var actor: Node3D
var model: Node3D
var mesh: MeshInstance3D
var rig: Skeleton3D
var clips: AnimationPlayer
var hat_mount: Node3D
var wardrobe: ShaderMaterial
var last_position := Vector3.ZERO
var walking_speed := 0.0
var pose_joints: Array[Node3D] = []
var pose_bones: Array[int] = []
var left_shin := -1
var right_shin := -1
var head := -1
var near_camera := false

func build(person: Node3D, scene: PackedScene, height: float, width: float, player: bool) -> bool:
	model = scene.instantiate()
	add_child(model)
	var meshes := model.find_children("*", "MeshInstance3D", true, false)
	var rigs := model.find_children("*", "Skeleton3D", true, false)
	var animation_players := model.find_children("*", "AnimationPlayer", true, false)
	if meshes.is_empty() or rigs.is_empty() or animation_players.is_empty():
		return false
	mesh = meshes[0] as MeshInstance3D
	rig = rigs[0] as Skeleton3D
	clips = animation_players[0] as AnimationPlayer
	actor = person
	var bounds := mesh.get_aabb()
	var unit_scale := height / clampf(bounds.size.y, .123, .158)
	model.scale = Vector3(width, 1.0, width) * unit_scale
	model.position.y = -bounds.position.y * unit_scale
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The publisher's inverse bind matrices expand the source mesh inside the scaled rig.
	mesh.custom_aabb = AABB(Vector3(-18, -18, -22), Vector3(36, 36, 38))
	clips.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	for animation_name in [&"Idle", &"Walk", &"Run"]:
		var clip := clips.get_animation(animation_name)
		if not clip:
			return false
		clip.loop_mode = Animation.LOOP_LINEAR
	for i in range(LIMBS.size()):
		var joint := Node3D.new()
		joint.name = LIMBS[i]
		actor.add_child(joint)
		pose_joints.append(joint)
		pose_bones.append(rig.find_bone(POSE_BONES[i]))
	head = rig.find_bone("Head")
	left_shin = rig.find_bone("LeftShin")
	right_shin = rig.find_bone("RightShin")
	if player:
		var source := mesh.get_active_material(0) as StandardMaterial3D
		wardrobe = ShaderMaterial.new()
		wardrobe.shader = WARDROBE
		wardrobe.set_shader_parameter("atlas", source.albedo_texture)
		mesh.material_override = wardrobe
		hat_mount = Node3D.new()
		hat_mount.name = "WardrobeHatMount"
		add_child(hat_mount)
	actor.set_meta("no_character_shadow", true)
	actor.add_child(self)
	last_position = actor.global_position
	clips.play(&"Idle")
	clips.advance(0.0)
	update_hat()
	return true

func _process(delta: float):
	var current := actor.global_position
	var movement := Vector2(current.x - last_position.x, current.z - last_position.z).length()
	last_position = current
	var camera := get_viewport().get_camera_3d()
	if not actor.is_visible_in_tree() or (camera and camera.global_position.distance_squared_to(current) > MOVE_DISTANCE * MOVE_DISTANCE):
		walking_speed = 0.0
		near_camera = false
		return
	# Ignore scene transitions and teleports that move farther than a frame of walking.
	var speed := movement / maxf(delta, .0001) if movement < .85 else 0.0
	var seated := pose_joints[0].rotation.x < -1.35 and pose_joints[1].rotation.x < -1.35
	walking_speed = move_toward(walking_speed, speed, delta * 24.0)
	var clip: StringName = &"Idle"
	if not seated and walking_speed > .25:
		clip = &"Run" if walking_speed > 4.6 else &"Walk"
	if not near_camera or clips.current_animation != clip:
		clips.play(clip, .13)
	near_camera = true
	clips.speed_scale = 1.0
	if clip == &"Walk":
		clips.speed_scale = clampf(walking_speed / 2.65, .48, 1.60)
	elif clip == &"Run":
		clips.speed_scale = clampf(walking_speed / 5.5, .82, 1.40)
	clips.advance(delta)
	if seated:
		turn_bone(pose_bones[0], Vector3.RIGHT, -1.24)
		turn_bone(pose_bones[1], Vector3.RIGHT, -1.24)
		turn_bone(left_shin, Vector3.RIGHT, 1.22)
		turn_bone(right_shin, Vector3.RIGHT, 1.22)
	if clip == &"Idle" and not seated:
		for i in [2, 3]:
			var gesture := pose_joints[i].rotation
			if absf(gesture.x) > .18:
				turn_bone(pose_bones[i], Vector3.RIGHT, gesture.x * .65)
			if absf(gesture.z) > .05:
				turn_bone(pose_bones[i], Vector3.FORWARD, gesture.z * .65)
	update_hat()

func turn_bone(index: int, axis: Vector3, angle: float):
	if index < 0:
		return
	var from_rig := (rig.global_basis.inverse() * (actor.global_basis * axis)).normalized()
	var parent := rig.get_bone_parent(index)
	var local_axis := from_rig
	if parent >= 0:
		local_axis = (rig.get_bone_global_pose(parent).basis.inverse() * from_rig).normalized()
	var current := rig.get_bone_pose_rotation(index)
	rig.set_bone_pose_rotation(index, Quaternion(local_axis, angle) * current)

func update_hat():
	if not hat_mount or head < 0:
		return
	var head_pose := rig.global_transform * rig.get_bone_global_pose(head)
	hat_mount.global_basis = actor.global_basis
	hat_mount.global_position = head_pose.origin + hat_mount.global_basis.y * .75

func set_temperament(index: int):
	model.rotation.z = [-.035, -.075, .028, .060][posmod(index, 4)]

func set_wardrobe(colors: Array[Color]):
	for i in range(colors.size()):
		wardrobe.set_shader_parameter("color_%d" % (i + 1), colors[i])
