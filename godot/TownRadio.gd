extends RefCounted

const TOWER := Vector3(22.6,0,63.8)
const TUNER := TOWER + Vector3(0,0,1.8)
const STATIONS := ["Off","88.3 Town FM","94.7 Easy FM","103.1 Night Signal"]
const PLAYLISTS := [
	[],
	["town","plaza","westwood","lake"],
	["home","forest","night"],
	["bog","southside","pod"],
]

static func strength(at: Vector3) -> float:
	var distance := Vector2(at.x - TOWER.x,at.z - TOWER.z).length()
	return lerpf(1.0,.38,smoothstep(72.0,300.0,distance))

static func reception(strength_value: float) -> String:
	if strength_value >= .8: return "Strong reception"
	if strength_value >= .55: return "Fair reception"
	return "Weak reception"

static func build_tower(world: Node3D):
	var tower := Node3D.new()
	tower.name = "CommunityRadioTower"
	world.add_child(tower)
	tower.position = TOWER
	var steel := Color("#56666b")
	var amber := Color("#d5a45f")
	world.room_piece(tower,Vector3(0,.25,0),Vector3(1.9,.4,1.9),Color("#a9a398"))
	for x in [-.62,.62]:
		for z in [-.62,.62]:
			world.room_piece(tower,Vector3(x,3.8,z),Vector3(.14,7.2,.14),steel)
	for height in [1.4,3.2,5.0,6.8]:
		for side in [-.62,.62]:
			world.room_piece(tower,Vector3(0,height,side),Vector3(1.36,.12,.12),amber)
			world.room_piece(tower,Vector3(side,height,0),Vector3(.12,.12,1.36),amber)
		var brace: MeshInstance3D = world.room_piece(tower,Vector3(0,height-.65,.62),Vector3(.11,1.72,.11),steel)
		brace.rotation.z = .75
	world.room_piece(tower,Vector3(0,7.52,0),Vector3(1.55,.26,1.55),steel)
	world.room_piece(tower,Vector3(0,8.5,0),Vector3(.19,1.9,.19),steel)
	world.room_piece(tower,Vector3(0,9.48,0),Vector3(.32,.25,.32),Color("#ed6c4e"))
	world.room_piece(tower,Vector3(0,1.2,.61),Vector3(1.24,.72,.27),Color("#487970"))
	world.room_piece(tower,Vector3(.40,1.34,.76),Vector3(.12,.14,.07),Color("#abefd4"))
	world.destination_sign("COMMUNITY RADIO",TOWER+Vector3(0,2.26,.76),36)
	world.register_world_solid(Rect2(TOWER.x-.82,TOWER.z-.82,1.64,1.64),true)

	var map_pin := Label3D.new()
	map_pin.text = "RADIO TOWER"
	map_pin.position = TOWER + Vector3(0,12,0)
	map_pin.font_size = 40
	map_pin.outline_size = 8
	map_pin.pixel_size = .048
	map_pin.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	map_pin.no_depth_test = true
	world.add_child(map_pin)
	map_pin.hide()
	world.outer_areas.map_detail_markers.append(map_pin)
