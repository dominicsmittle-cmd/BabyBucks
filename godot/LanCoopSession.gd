extends RefCounted

enum State { IDLE, HOSTING, JOINING, PLAYING }

const PORT := 27866
const DISCOVERY_PORT := 27867
const VERSION := 14
const HELLO := 1
const WELCOME := 2
const WRONG_CODE := 3
const POSE := 4
const HOST_SYNC := 5
const GUEST_UPDATE := 6
const CLOSE := 7
const INCOMPATIBLE := 8
const STATE_LIMIT := 32768
const POSE_ZONE_OFFSET := 37
const POSE_SEQUENCE_OFFSET := 25
const POSE_VELOCITY_OFFSET := 29
const POSE_SIZE := 38
const DISCOVERY_QUERY := "BabyBucksLAN4?"
const CONNECT_TIMEOUT := 6500
const PLAY_TIMEOUT := 5000

var state := State.IDLE
var hosting := false
var address := ""
var code := ""
var notice := ""
var rooms: Dictionary = {}
var remote_pose := PackedByteArray()
var remote_sequence := -1
var pose_arrived_at := 0
var messages: Array[Dictionary] = []
var find_room := DISCOVERY_QUERY.to_ascii_buffer()
var found_room := "BabyBucksLAN4!".to_ascii_buffer()

var peer: ENetMultiplayerPeer
var discovery: PacketPeerUDP
var guest_id := 0
var rejected_id := 0
var server_disconnected := false
var deadline := 0
var next_query := 0

static func is_lan_address(ip: String) -> bool:
	ip = ip.trim_prefix("::ffff:")
	if ip == "127.0.0.1" and not OS.has_feature("android"):
		return true
	if not ip.is_valid_ip_address() or ":" in ip:
		return false
	var parts := ip.split(".")
	if parts.size() != 4:
		return false
	var first := int(parts[0])
	var second := int(parts[1])
	return first == 10 or (first == 172 and second in range(16,32)) or (first == 192 and second == 168) or (first == 169 and second == 254)

static func local_address() -> String:
	var fallback := ""
	for adapter: Dictionary in IP.get_local_interfaces():
		for ip: String in adapter.addresses:
			if ip == "127.0.0.1" or not is_lan_address(ip): continue
			var interface := String(adapter.name)
			if interface.begins_with("wlan"): return ip
			if not OS.has_feature("android") or interface.begins_with("swlan") or interface.begins_with("ap"):
				fallback = ip
	return fallback

func host(bind_address: String) -> bool:
	stop("")
	if not is_lan_address(bind_address):
		notice = "Connect this phone to Wi-Fi to host."
		return false
	var server := ENetMultiplayerPeer.new()
	server.set_bind_ip(bind_address)
	if server.create_server(PORT, 1) != OK:
		notice = "Couldn't open a room. Check Wi-Fi and try again."
		return false
	address = bind_address
	code = "%06d" % (Crypto.new().generate_random_bytes(4).decode_u32(0) % 1000000)
	peer = server
	peer.peer_connected.connect(_guest_connected)
	peer.peer_disconnected.connect(_guest_disconnected)
	hosting = true
	state = State.HOSTING
	discovery = PacketPeerUDP.new()
	if discovery.bind(DISCOVERY_PORT, "0.0.0.0") != OK:
		discovery = null
	return true

func scan():
	if state != State.IDLE or discovery:
		return
	discovery = PacketPeerUDP.new()
	if discovery.bind(0, "0.0.0.0") != OK:
		discovery = null
		return
	discovery.set_broadcast_enabled(true)
	discovery.set_dest_address("255.255.255.255", DISCOVERY_PORT)
	next_query = 0

func join(host_address: String, room_code: String):
	if not is_lan_address(host_address):
		notice = "Choose a room or enter the host's Wi-Fi address."
		return
	if room_code.length() != 6 or not room_code.is_valid_int() or room_code.begins_with("+") or room_code.begins_with("-"):
		notice = "Enter the six-digit code shown on the host's phone."
		return
	stop("")
	var client := ENetMultiplayerPeer.new()
	if client.create_client(host_address, PORT) != OK:
		notice = "Couldn't connect. Check the host's Wi-Fi address."
		scan()
		return
	peer = client
	address = host_address
	code = room_code
	state = State.JOINING
	deadline = Time.get_ticks_msec() + CONNECT_TIMEOUT
	peer.peer_connected.connect(_send_code)
	peer.peer_disconnected.connect(func(_id: int): server_disconnected = true)

func stop(message: String = ""):
	if peer:
		peer.close()
		peer = null
	if discovery:
		discovery.close()
		discovery = null
	rooms.clear()
	remote_pose.clear()
	remote_sequence = -1
	pose_arrived_at = 0
	messages.clear()
	state = State.IDLE
	hosting = false
	guest_id = 0
	rejected_id = 0
	server_disconnected = false
	address = ""
	code = ""
	notice = message

func tick():
	var now := Time.get_ticks_msec()
	_poll_discovery(now)
	if not peer:
		return
	peer.poll()
	if rejected_id:
		peer.disconnect_peer(rejected_id,true)
		rejected_id = 0
	for i in range(32):
		if not peer or not peer.get_available_packet_count():
			break
		var sender := peer.get_packet_peer()
		_read_packet(sender, peer.get_packet(), now)
	# ENet dispatches connection signals inside poll. Close the peer after it returns.
	if server_disconnected:
		var received := messages.duplicate()
		stop("The host left the room." if state == State.PLAYING else "Couldn't join. Check Wi-Fi and try again.")
		messages.assign(received)
		return
	if not peer or now < deadline:
		return
	if hosting and guest_id:
		peer.disconnect_peer(guest_id, true)
		_guest_disconnected(guest_id)
	elif state == State.JOINING:
		stop("Couldn't find the host. Check Wi-Fi, the address and the game build.")
	elif state == State.PLAYING:
		stop("Connection to the host was lost.")

func send_pose(pose: PackedByteArray):
	if state == State.PLAYING:
		# Keep pose traffic independent from reliable room messages.
		_send(guest_id if hosting else 1, pose, MultiplayerPeer.TRANSFER_MODE_UNRELIABLE)

func send_state(kind: int, state_data: Dictionary):
	if state != State.PLAYING: return
	var packet := PackedByteArray([VERSION,kind])
	packet.append_array(var_to_bytes(state_data))
	if packet.size() <= STATE_LIMIT:
		_send(guest_id if hosting else 1,packet)

func _send(target: int, data: PackedByteArray, mode: int = MultiplayerPeer.TRANSFER_MODE_RELIABLE):
	peer.set_target_peer(target)
	peer.transfer_mode = mode
	peer.put_packet(data)
	peer.host.flush()

func _guest_connected(id: int):
	var connection := peer.get_peer(id)
	if not connection or not is_lan_address(connection.get_remote_address()):
		rejected_id = id
		return
	guest_id = id
	deadline = Time.get_ticks_msec() + CONNECT_TIMEOUT
	notice = ""

func _guest_disconnected(id: int):
	if id != guest_id:
		return
	var was_playing := state == State.PLAYING
	guest_id = 0
	remote_pose.clear()
	remote_sequence = -1
	pose_arrived_at = 0
	state = State.HOSTING
	if was_playing:
		notice = "Player 2 left. The room is open again."

func _send_code(id: int):
	var packet := PackedByteArray([VERSION, HELLO])
	packet.append_array(code.to_ascii_buffer())
	_send(id, packet)

func _read_packet(sender: int, packet: PackedByteArray, now: int):
	if sender != (guest_id if hosting else 1) or packet.size() < 2:
		return
	if packet[0] != VERSION:
		if hosting and packet[1] == HELLO:
			_send(sender,PackedByteArray([packet[0],INCOMPATIBLE]))
			deadline = now + 750
		return
	match packet[1]:
		HELLO:
			if state != State.HOSTING or packet.size() != 8:
				return
			if packet.slice(2) != code.to_ascii_buffer():
				_send(sender, PackedByteArray([VERSION, WRONG_CODE]))
				deadline = now + 750
				return
			_send(sender,PackedByteArray([VERSION,WELCOME]))
			state = State.PLAYING
			deadline = now + PLAY_TIMEOUT
		WELCOME:
			if state == State.JOINING and packet.size() == 2:
				state = State.PLAYING
				deadline = now + PLAY_TIMEOUT
		INCOMPATIBLE:
			if state == State.JOINING and packet.size() == 2:
				stop("Both phones need the same Baby Bucks build.")
		HOST_SYNC,GUEST_UPDATE,CLOSE:
			if state != State.PLAYING or packet.size() > STATE_LIMIT: return
			if packet[1] != (GUEST_UPDATE if hosting else HOST_SYNC) and not (packet[1] == CLOSE and not hosting):
				return
			var data: Variant = bytes_to_var(packet.slice(2))
			if data is Dictionary:
				messages.append({"kind":packet[1],"data":data})
				deadline = now + PLAY_TIMEOUT
		WRONG_CODE:
			if state == State.JOINING and packet.size() == 2:
				stop("That code doesn't match. Check the host's phone.")
		POSE:
			if state != State.PLAYING or packet.size() != POSE_SIZE:
				return
			var sequence := packet.decode_u32(POSE_SEQUENCE_OFFSET)
			if sequence <= remote_sequence:
				return
			remote_sequence = sequence
			remote_pose = packet
			pose_arrived_at = now
			deadline = now + PLAY_TIMEOUT

func _poll_discovery(now: int):
	if not discovery:
		return
	for i in range(16):
		if not discovery.get_available_packet_count():
			break
		var packet := discovery.get_packet()
		var ip := discovery.get_packet_ip().trim_prefix("::ffff:")
		if not is_lan_address(ip):
			continue
		if state == State.HOSTING and not guest_id and packet == find_room:
			if discovery.set_dest_address(ip, discovery.get_packet_port()) == OK:
				discovery.put_packet(found_room)
		elif state == State.IDLE and packet == found_room and (rooms.has(ip) or rooms.size() < 12):
			rooms[ip] = now + 4000
	if state != State.IDLE or now < next_query:
		return
	next_query = now + 1200
	for ip: String in rooms.keys():
		if rooms[ip] < now:
			rooms.erase(ip)
	discovery.put_packet(find_room)
