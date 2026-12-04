extends SceneTree

const Game := preload("res://Main.tscn")
const Session := preload("res://LanCoopSession.gd")
const Coop := preload("res://LanCoop.gd")
var failures := 0

func _initialize():
	call_deferred("run")

func check(condition: bool, explanation: String):
	if not condition:
		failures += 1
		printerr(explanation)

func make_world(solo_position: Vector3) -> Node3D:
	var game := Game.instantiate()
	root.add_child(game)
	game.set_process(false)
	game.escape_pod.reset()
	game.alien.show()
	game.teleport_player(solo_position)
	game.follow_player(1.0)
	return game

func cycle(host: Node3D, guest: Node3D, frames: int):
	for i in range(frames):
		host.lan_coop.tick(.04)
		guest.lan_coop.tick(.04)
		await create_timer(.016).timeout

func run():
	var host := make_world(Vector3(1,0,-8))
	var guest := make_world(Vector3(9,0,-4))
	var host_lan: Coop = host.lan_coop
	var guest_lan: Coop = guest.lan_coop
	check(host.can_start_coop() and guest.can_start_coop(),"Outdoor co-op must be accessible")
	host_lan.open(host.can_start_coop())
	guest_lan.open(guest.can_start_coop())
	check(host_lan.session.host("127.0.0.1"),"Host did not bind")
	var code := host_lan.session.code
	var local_search := PacketPeerUDP.new()
	check(local_search.bind(0,"127.0.0.1") == OK,"Test could not bind discovery probe")
	local_search.set_dest_address("127.0.0.1",Session.DISCOVERY_PORT)
	local_search.put_packet("BabyBucksLAN1?".to_ascii_buffer())
	await cycle(host,guest,8)
	check(local_search.get_available_packet_count() > 0,"Host discovery did not reply")
	local_search.close()
	var bad := "000000" if code != "000000" else "000001"
	guest_lan.address_field.text = "127.0.0.1"
	guest_lan.code_field.text = bad
	guest_lan.join_button.pressed.emit()
	await cycle(host,guest,16)
	check(guest_lan.session.state == Session.State.IDLE and guest_lan.session.notice.contains("code"),"Wrong room code was not rejected")
	check(host_lan.session.state == Session.State.HOSTING,"Wrong code interrupted the lobby")
	await cycle(host,guest,40)
	var host_solo: Dictionary = host.capture_progress()
	check(guest.replace_player_character(6),"Could not set guest character")
	guest.appearance_preset = 6
	guest.hat_owned.append(3)
	guest.equip_hat(3)
	var guest_solo: Dictionary = guest.capture_progress()
	guest_lan.code_field.text = code
	guest_lan.join_button.pressed.emit()
	await cycle(host,guest,40)
	check(host_lan.session.state == Session.State.PLAYING and guest_lan.session.state == Session.State.PLAYING,"Two game worlds did not connect")
	if not host_lan.remote or not guest_lan.remote:
		quit(1)
		return
	check(host_lan.remote.visible and guest_lan.remote.visible,"The two avatars did not appear")
	check(host_lan.remote_look[0] == 6 and host_lan.remote_look[6] == 4,"The guest look and hat did not replicate")
	check(host.alien.position.distance_to(guest.alien.position) < 3.2,"The avatars did not meet at the plaza")
	check(not host.world_blocked(host.alien.position,Vector3.INF) and not guest.world_blocked(guest.alien.position,Vector3.INF),"A plaza spawn intersects an obstacle")
	check(not host.save_progress() and not guest.save_progress(),"Co-op replaced a single-player save")
	var guest_start: Vector3 = guest.alien.position
	guest.stick_vector = Vector2(-1,0)
	await cycle(host,guest,12)
	guest.stop_player_input()
	await cycle(host,guest,28)
	check(guest_start.distance_to(guest.alien.position) > .8,"The guest could not walk at the plaza")
	check(host_lan.remote.position.distance_to(guest.alien.position) < .08,"The host did not see the guest move")
	var host_start: Vector3 = host.alien.position
	host.stick_vector = Vector2(0,1)
	await cycle(host,guest,12)
	host.stop_player_input()
	await cycle(host,guest,28)
	check(host_start.distance_to(host.alien.position) > .8,"The host could not walk at the plaza")
	check(guest_lan.remote.position.distance_to(host.alien.position) < .08,"The guest did not see the host move")
	var extra := Session.new()
	extra.join("127.0.0.1",code)
	for i in range(25):
		extra.tick()
		await cycle(host,guest,1)
	check(extra.state != Session.State.PLAYING and host_lan.session.state == Session.State.PLAYING,"A third player could join")
	extra.stop()
	guest_lan.game_button.pressed.emit()
	guest_lan.leave_button.pressed.emit()
	await cycle(host,guest,20)
	check(host_lan.session.state == Session.State.HOSTING and guest_lan.session.state == Session.State.IDLE,"The host could not reopen the guest slot")
	check(host.capture_progress() == host_solo and guest.capture_progress() == guest_solo,"Co-op changed single-player progress")
	guest_lan.join_button.pressed.emit()
	await cycle(host,guest,24)
	check(host_lan.session.state == Session.State.PLAYING and guest_lan.session.state == Session.State.PLAYING,"Player 2 could not rejoin")
	host_lan.game_button.pressed.emit()
	host_lan.leave_button.pressed.emit()
	await cycle(host,guest,20)
	check(not guest_lan.remote and not host_lan.remote,"A remote avatar survived after the host closed the room")
	check(host.capture_progress() == host_solo and guest.capture_progress() == guest_solo,"Closing a hosted room changed solo progress")
	check(host.town_hud.visible and guest.town_hud.visible,"Solo controls were not restored")
	host_lan.close_menu()
	guest_lan.close_menu()
	if failures == 0:
		print("Co-op passed discovery reply, join-code rejection, two-world avatar movement, save isolation, capacity, leaving and reconnecting.")
	quit(0 if failures == 0 else 1)
