extends RefCounted

const FLIGHT_TIME := .58
const DAZE_TIME := 1.8

var world: Node3D
var stars: Array[Label3D] = []
var elapsed := -1.0
var direction := Vector3.ZERO
var ambulance := false
var end_time := 0.0

func setup(game: Node3D):
	world = game
	for i in range(3):
		var star := Label3D.new()
		world.add_child(star)
		star.text = "✦"
		star.font_size = 56
		star.pixel_size = .008
		star.outline_size = 10
		star.modulate = Color("#ffe185")
		star.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		star.no_depth_test = true
		star.hide()
		stars.append(star)

func active() -> bool:
	return elapsed>=0.0

func begin(car_at: Vector3, call_ambulance: bool):
	if active(): return
	elapsed = 0.0
	end_time = FLIGHT_TIME+DAZE_TIME
	ambulance = call_ambulance
	var player: Node3D = world.alien
	direction = player.position-car_at
	direction.y = 0.0
	direction = direction.normalized() if direction.length_squared()>.01 else Vector3.RIGHT
	player.rotation.y = atan2(-direction.x,-direction.z)
	world.lock_player_controls()
	if not ambulance and world.shop_life.use_first_aid():
		end_time -= .75
	notice("Hit by a car • Dizzy")

func step(delta: float):
	var player: Node3D = world.alien
	var before := elapsed
	elapsed += delta
	if before<FLIGHT_TIME:
		var launch := minf(elapsed/FLIGHT_TIME,1.0)
		var previous := before/FLIGHT_TIME
		var push := (ease(launch,.43)-ease(previous,.43))*3.1
		var at: Vector3 = world.solid_walk(player.position,direction*push)
		at.x = clampf(at.x,-world.MAP_HALF_WIDTH,world.MAP_HALF_WIDTH)
		at.z = clampf(at.z,-world.MAP_HALF_DEPTH,world.MAP_HALF_DEPTH)
		if not world.water.river_entry(at):
			player.position = at
		player.position.y = world.ground_height(player.position)+sin(launch*PI)*.95
		player.rotation.x = -.54*sin(launch*PI*.8)
		player.rotation.z = 1.12*smoothstep(.05,.77,launch)
		world.animate_walking_pose(player,sin(launch*TAU)*.64)
	else:
		var rise := smoothstep(FLIGHT_TIME,FLIGHT_TIME+.57,elapsed) if not ambulance else 0.0
		player.rotation.x = -.30*(1.0-rise)
		player.rotation.z = lerpf(1.12,sin(elapsed*11)*.13,rise)
		world.animate_walking_pose(player,0.0)
		for i in range(stars.size()):
			var orbit := elapsed*6.2+float(i)*TAU/3.0
			stars[i].position = player.position+Vector3(cos(orbit)*.62,1.21+rise*.86+sin(orbit*.8)*.12,sin(orbit)*.52)
			stars[i].show()
	world.follow_player(delta)
	if elapsed<end_time: return
	reset()
	player.rotation.x = 0.0
	player.rotation.z = 0.0
	player.position.y = world.ground_height(player.position)
	world.animate_walking_pose(player,0.0)
	world.stop_player_input()
	if ambulance:
		world.begin_emergency(true)
		notice("Ambulance responding")
	else:
		world.collision_cooldown = 4.0
		world.stick_base.show()
		notice("Shaken up • You can walk it off")

func reset():
	elapsed = -1.0
	for star in stars: star.hide()

func notice(words: String):
	world.recycle_notice = words
	world.recycle_notice_time = 4.2
	world.refresh_recycling_hud()
