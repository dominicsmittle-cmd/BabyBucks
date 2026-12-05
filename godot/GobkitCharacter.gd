extends Node3D

const Motion := preload("res://ResidentMotion.gd")
const WARDROBE := preload("res://GobkitWardrobe.gdshader")
const LIMBS := ["LeftLeg", "RightLeg", "LeftArm", "RightArm"]
const LEGS := ["LeftThigh", "RightThigh"]
const SHINS := ["LeftShin", "RightShin"]
const ARMS := ["LeftUpperArm", "RightUpperArm"]
const FOREARMS := ["LeftForearm", "RightForearm"]

var actor: Node3D
var model: Node3D
var mesh: MeshInstance3D
var rig: Skeleton3D
var hat_mount: Node3D
var wardrobe: ShaderMaterial
var last_position := Vector3.ZERO
var walking_speed := 0.0
var resting := false
var personality := 0
var gesture_pose := Motion.Pose.IDLE
var previous_gesture := Motion.Pose.IDLE
var gesture_blend := 1.0
var gesture_time := 0.0
var stride_phase := 0.0
var idle_phase := 0.0
var pose_joints: Array[Node3D] = []
var bone_indices: Dictionary = {}
var rest_axes: Array[Basis] = []
var rest_rotations: Array[Quaternion] = []
var hips_origin := Vector3.ZERO
var hat_binding := Transform3D.IDENTITY

func build(person: Node3D, scene: PackedScene, height: float, width: float, player: bool) -> bool:
	model = scene.instantiate()
	add_child(model)
	var meshes := model.find_children("*", "MeshInstance3D", true, false)
	var rigs := model.find_children("*", "Skeleton3D", true, false)
	if meshes.is_empty() or rigs.is_empty():
		return false
	mesh = meshes[0] as MeshInstance3D
	rig = rigs[0] as Skeleton3D
	for bone in LEGS + SHINS + ARMS + FOREARMS + ["Hips", "Chest", "Head"]:
		var index := rig.find_bone(bone)
		if index < 0:
			return false
		bone_indices[bone] = index

	actor = person
	var bounds := mesh.get_aabb()
	var unit_scale := height / clampf(bounds.size.y, .123, .158)
	model.scale = Vector3(width, 1.0, width) * unit_scale
	model.position.y = -bounds.position.y * unit_scale
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The publisher's inverse bind matrices expand the source mesh inside the scaled rig.
	mesh.custom_aabb = AABB(Vector3(-18, -18, -22), Vector3(36, 36, 38))
	for limb in LIMBS:
		var joint := actor.get_node_or_null(limb) as Node3D
		if not joint:
			joint = Node3D.new()
			joint.name = limb
			actor.add_child(joint)
		pose_joints.append(joint)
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
	cache_rest_pose()
	last_position = actor.global_position
	apply_pose(0)
	return true

func cache_rest_pose():
	var rig_basis := actor.global_basis.inverse() * rig.global_basis
	for index in range(rig.get_bone_count()):
		var parent := rig.get_bone_parent(index)
		var parent_basis := rig.get_bone_global_rest(parent).basis if parent >= 0 else Basis.IDENTITY
		var axes := (rig_basis * parent_basis).inverse()
		rest_axes.append(Basis(axes.x.normalized(), axes.y.normalized(), axes.z.normalized()))
		rest_rotations.append(rig.get_bone_rest(index).basis.get_rotation_quaternion())
	hips_origin = rig.get_bone_rest(bone_indices["Hips"]).origin

func _process(delta: float):
	var current := actor.global_position
	var movement := Vector2(current.x - last_position.x, current.z - last_position.z).length()
	last_position = current
	var camera := get_viewport().get_camera_3d()
	if not actor.is_visible_in_tree() or (not wardrobe and camera and not camera.is_position_in_frustum(current + Vector3.UP * .8)):
		walking_speed = 0.0
		return
	var speed := movement / maxf(delta, .0001)
	animate_at_speed(delta, speed if speed <= 12.0 else 0.0)

func animate_at_speed(delta: float, speed: float):
	walking_speed = 0.0 if resting else move_toward(walking_speed, speed, delta * 30.0)
	apply_pose(delta)

func apply_pose(delta: float):
	var effort := smoothstep(.12, 2.35, walking_speed)
	var sprint := smoothstep(3.8, 6.0, walking_speed)
	var pose: int = actor.get_meta("resident_pose",Motion.Pose.IDLE)
	if pose!=gesture_pose:
		previous_gesture = gesture_pose
		gesture_pose = pose
		gesture_blend = 0.0
	gesture_blend = minf(1.0,gesture_blend+delta*5.5)
	gesture_time = fposmod(gesture_time+delta,600.0)
	var gesture_weight := 1.0-effort
	var gait: float = [1.0,.90,1.10,1.02][personality]
	var seated := pose_joints[0].rotation.x < -1.35 and pose_joints[1].rotation.x < -1.35
	if seated:
		effort = 0.0
	stride_phase = fposmod(stride_phase + delta * walking_speed * lerpf(3.8, 2.8, sprint)*gait, TAU)
	idle_phase = fposmod(idle_phase + delta * 2.8, TAU)
	var cycle := sin(stride_phase)
	var breath := sin(idle_phase)
	var hips: int = bone_indices["Hips"]
	var bob := lerpf(.035 * breath, .31 * absf(cycle), effort)
	rig.set_bone_pose_position(hips, hips_origin + rest_axes[hips].y * (bob - (.37 if seated else 0.0)))
	rotate_bone("Hips", Vector3(0, cycle * .12 * effort, 0))
	rotate_bone("Chest", Vector3(-.18 * sprint * effort, -cycle * .22 * effort, breath * .025))
	var look := Vector3(.04*breath,-cycle*.07*effort,breath*.02)
	if not wardrobe:
		look.y += .14*sin(gesture_time*1.21+personality*1.6)*gesture_weight
		if gesture_pose!=Motion.Pose.IDLE or gesture_blend<1.0:
			look += Motion.head(previous_gesture,gesture_time).lerp(Motion.head(gesture_pose,gesture_time),gesture_blend)*gesture_weight
	rotate_bone("Head",look)
	for side in range(2):
		var direction := -1.0 if side == 0 else 1.0
		var step := cycle * direction
		var thigh := step * effort * lerpf(.66, .94, sprint)
		var knee := maxf(0, -step) * effort * lerpf(.78, 1.18, sprint)
		var gesture := pose_joints[side + 2].rotation
		var expression := Vector3.ZERO
		var elbow := 0.0
		if gesture_pose!=Motion.Pose.IDLE or gesture_blend<1.0:
			expression = Motion.arm(previous_gesture,gesture_time,side).lerp(Motion.arm(gesture_pose,gesture_time,side),gesture_blend)*gesture_weight
			elbow = lerpf(Motion.forearm(previous_gesture,gesture_time,side),Motion.forearm(gesture_pose,gesture_time,side),gesture_blend)*gesture_weight
		var arm_swing := -step * effort * lerpf(.43, .63, sprint)*gait
		rotate_bone(LEGS[side], Vector3(-1.35 if seated else thigh, 0, 0))
		rotate_bone(SHINS[side], Vector3(1.25 if seated else knee, 0, 0))
		rotate_bone(ARMS[side], Vector3(arm_swing+gesture.x*(1.0-effort)+expression.x,
			0,-direction*(1.18+breath*.026+expression.z)+gesture.z*(1.0-effort)))
		rotate_bone(FOREARMS[side],Vector3(-(.19+maxf(0,step)*.42*effort+elbow),0,0))
	update_hat()

func rotate_bone(name: String, angles: Vector3):
	var index: int = bone_indices[name]
	var axes := rest_axes[index]
	var rotation := Quaternion(axes.y, angles.y) * Quaternion(axes.x, angles.x) * Quaternion(axes.z, angles.z)
	rig.set_bone_pose_rotation(index, rotation * rest_rotations[index])

func fit_hat(seat: Vector3, scale_fit: Vector3):
	var head_rest := rig.global_transform * rig.get_bone_global_rest(bone_indices["Head"])
	var world_seat := actor.global_transform * Transform3D(Basis.from_scale(scale_fit), seat)
	hat_binding = head_rest.affine_inverse() * world_seat
	update_hat()

func update_hat():
	if not hat_mount:
		return
	var head_pose := rig.global_transform * rig.get_bone_global_pose(bone_indices["Head"])
	hat_mount.global_transform = head_pose * hat_binding

func set_temperament(index: int):
	personality = posmod(index,4)
	model.rotation.z = [-.035,-.075,.028,.060][personality]

func set_wardrobe(colors: Array[Color]):
	for i in range(colors.size()):
		wardrobe.set_shader_parameter("color_%d" % (i + 1), colors[i])
