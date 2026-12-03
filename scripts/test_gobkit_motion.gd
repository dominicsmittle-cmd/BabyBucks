extends SceneTree

const GAME := preload("res://Main.tscn")

func _initialize():
	call_deferred("verify_motion")

func verify_motion():
	var town := GAME.instantiate()
	root.add_child(town)
	town.set_process(false)
	town.save_ready = false
	town.alien.show()
	town.alien.position = Vector3(-6,0,4)
	town.camera_focus = town.alien.position
	town.follow_player(0.0)

	var player = town.player_character
	var resident = town.shop_owners[0].get_meta("gobkit_character")
	if not player or not resident:
		printerr("Missing packed player or resident model")
		quit(1)
		return
	resident.actor.position = town.alien.position + Vector3(2,0,0)
	for character in [player,resident]:
		character.set_process(false)
		character.last_position = character.actor.global_position
		var camera: Camera3D = town.view_camera
		if camera.global_position.distance_to(character.last_position)<120.0 or not camera.is_position_in_frustum(character.last_position+Vector3.UP*.8):
			printerr("Motion test needs the normal visible, distant town camera")
			quit(1)
			return
		var thigh: int = character.rig.find_bone("LeftThigh")
		var idle: Quaternion = character.rig.get_bone_pose_rotation(thigh)
		var largest_step := 0.0
		for frame in range(35):
			character.actor.position.x += 2.7/60.0
			character._process(1.0/60.0)
			var pose: Quaternion = character.rig.get_bone_pose_rotation(thigh)
			largest_step = maxf(largest_step,idle.angle_to(pose))
		if largest_step<.47:
			printerr("Visible Gobkit character never left its idle pose")
			quit(1)
			return
	print("Player and resident change bone poses under the normal town camera.")
	quit()
