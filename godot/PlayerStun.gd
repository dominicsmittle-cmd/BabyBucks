extends RefCounted

var world: Node3D
var stars: Array[Label3D] = []
var stun_left := 0.0
var stun_push := Vector3.ZERO
var stun_cooldown := 0.0

func setup(game: Node3D):
	world = game
	for i in range(3):
		var star := Label3D.new()
		world.add_child(star)
		star.text = "★"
		star.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		star.font_size = 58
		star.pixel_size = .008
		star.modulate = Color("#ffde75")
		star.hide()
		stars.append(star)

func reset():
	stun_left = 0.0
	stun_cooldown = 0.0
	for star in stars: star.hide()

func knock_down(origin: Vector3, line: String) -> bool:
	if stun_left>0 or stun_cooldown>0 or world.at_home_mode or world.emergency_active or world.jailed or world.police_escort: return false
	var direction: Vector3 = world.alien.position-origin
	direction.y = 0
	stun_push = direction.normalized() if direction.length_squared()>.01 else Vector3.FORWARD
	stun_left = 2.55
	stun_cooldown = 6.0
	world.stop_player_input()
	world.close_fishing()
	world.stick_base.hide()
	world.collision_cooldown = maxf(world.collision_cooldown,4.0)
	world.show_notice(line)
	return true

func step_stun(delta: float):
	var before := stun_left
	stun_left = maxf(0.0,stun_left-delta)
	var elapsed := 2.55-stun_left
	var lean := smoothstep(0.0,.32,elapsed)*(1.0-smoothstep(1.73,2.55,elapsed))
	world.alien.rotation.z = lean*1.42
	world.alien.rotation.x = lean*-.19
	if elapsed<.36:
		world.alien.position = world.solid_walk(world.alien.position,stun_push*delta*5.3)
	for i in range(stars.size()):
		var angle := elapsed*5.6+i*TAU/3.0
		stars[i].visible = stun_left>0.0
		stars[i].position = world.alien.position+Vector3(cos(angle)*.49,1.0+sin(angle*2.0)*.15,sin(angle)*.49)
	world.follow_player(delta)
	world.recycle_notice_time = maxf(0.0,world.recycle_notice_time-(before-stun_left))
	world.refresh_recycling_hud()
	if stun_left==0.0:
		world.alien.rotation.x = 0
		world.alien.rotation.z = 0
		world.stick_base.show()
		world.stop_player_input()
