extends RefCounted

const AREA := Rect2(-21,58.9,50,21.0)
const HALL := Vector3(4,0,73.6)
const HALL_SIZE := Vector3(15.0,3.55,7.65)
const DOOR := HALL+Vector3(0,0,HALL_SIZE.z*.5+.35)
const INSIDE_WIDTH := 14.0
const INSIDE_DEPTH := 9.6
const ROOM_EXIT := 4.5
const BOARD := Vector3(-2.8,0,64.0)
const BOOTH := Vector3(13.5,0,65.9)
const ORDER_STALL := Vector3(-7.75,0,65.65)
const MERCHANT := Vector3(-15.4,0,66.75)
const GREEN := Color("#4b7973")
const STONE := Color("#b3a48e")
const TRIM := Color("#fff0d0")

static func build(world: Node3D):
	var court: MeshInstance3D = world.box(Vector3(4,.052,68.9),Vector3(49,.106,20.3),STONE)
	court.material_override = world.district_art.surface("concrete",STONE)
	for z in [60.4,67.85,77.9]:
		world.box(Vector3(4,.111,z),Vector3(48,.016,.29),Color("#a89e88"))
	for x in [-18.1,-10.55,4,10.8,19.8,25.9]:
		world.box(Vector3(x,.112,64.1),Vector3(.27,.018,7.2),Color("#958e7d"))
	for x in [-14.8,15.2]:
		var paving: MeshInstance3D = world.box(Vector3(x,.116,64.94),Vector3(6.6,.018,5.45),Color("#9aa392"))
		paving.material_override = world.district_art.surface("concrete",Color("#9aa392"))
	build_fountain(world,Vector3(3.7,0,64.7))
	var hall := Node3D.new()
	world.add_child(hall)
	hall.position = HALL
	var front := HALL_SIZE.z*.5
	var plaster := Color("#cfb68f")
	world.room_piece(hall,Vector3(0,HALL_SIZE.y*.5,0),HALL_SIZE,plaster)
	var art: RefCounted = world.district_art
	art.gable(world,hall,Vector3(0,4.08,0),Vector3(15.6,1.48,8.12),Color("#557f90"))
	art.piece(world,hall,Vector3(0,4.53,-.6),Vector3(3.65,2.3,3.25),plaster,"brick")
	art.piece(world,hall,Vector3(0,5.72,-.6),Vector3(3.92,.23,3.49),TRIM)
	art.gable(world,hall,Vector3(0,6.37,-.6),Vector3(4.17,1.28,3.73),GREEN)
	for side in [-1,1]:
		art.piece(world,hall,Vector3(side*5.24,4.08,1.08),Vector3(2.8,1.05,1.64),plaster,"brick")
		art.gable(world,hall,Vector3(side*5.24,4.75,1.14),Vector3(3.1,.77,1.98),GREEN)
		art.window(world,hall,Vector3(side*5.24,4.34,1.93),Vector2(1.0,.74),TRIM)
	art.window(world,hall,Vector3(0,4.96,1.06),Vector2(1.15,1.26),TRIM)
	for x in [-5.25,-2.8,2.8,5.25]:
		for side in [-1.0,1.0]:
			var wall: float = front*side
			world.room_piece(hall,Vector3(x,1.89,wall+side*.045),Vector3(1.72,1.38,.17),TRIM)
			world.room_piece(hall,Vector3(x,1.91,wall+side*.144),Vector3(1.49,1.16,.065),Color("#5b858b"))
			world.room_piece(hall,Vector3(x,1.91,wall+side*.194),Vector3(.09,1.18,.065),TRIM)
	for x in [-1.32,1.32]:
		world.room_piece(hall,Vector3(x,1.3,front+.43),Vector3(.185,2.6,.20),TRIM)
		world.room_piece(hall,Vector3(x*.34,1.04,front+.105),Vector3(.89,2.07,.12),GREEN.darkened(.24))
	world.room_piece(hall,Vector3(0,2.62,front+.50),Vector3(3.03,.23,1.23),GREEN)
	world.room_piece(hall,Vector3(0,.13,front+.58),Vector3(3.58,.16,1.58),TRIM)
	world.district_art.paint_sign(hall,"COMMUNITY CENTER",Vector3(0,3.43,front+.18),41,TRIM)
	world.TownPurchases.mark_sign(hall.get_child(-1),2)
	world.district_art.paint_sign(hall,"COMMUNITY CENTER",Vector3(0,3.43,-front-.18),40,TRIM,-1.0)
	world.TownPurchases.mark_sign(hall.get_child(-1),2)
	world.town_strip(PackedVector3Array([Vector3(13.35,0,68.2),Vector3(13.35,0,79.7),
		Vector3(4,0,79.7),DOOR]),1.02,.127,Color("#d4c4a8"))
	world.destination_sign("COMMUNITY PLAZA",Vector3(9.4,1.80,60.0),41)

	for x in [-19.4,-11.3,18.65,25.2]:
		var z := 71.55 if x<0.0 else 73.0
		var site := Vector3(x,0,z)
		world.box(site+Vector3(0,.29,0),Vector3(4.5,.55,2.8),Color("#b39e81"))
		world.box(site+Vector3(0,.58,0),Vector3(4.18,.10,2.49),Color("#6f825f"))
		world.imported_prop("tree-oak",site+Vector3(0,.57,0),3.75,world)
		for side in [-1.0,1.0]:
			world.ball(site+Vector3(side*1.31,.73,-.39),Vector3(.64,.37,.58),Color("#617d57"))
		bench(world,site+Vector3(0,0,-2.25))
	for lamp in [Vector3(-18,0,59.8),Vector3(-8.85,0,61.25),Vector3(10.8,0,61.2),Vector3(24.6,0,60.3),Vector3(24.2,0,76.8)]:
		world.community_lamp(lamp)
	var sign := BOARD+Vector3(0,0,1.0)
	world.box(sign+Vector3(0,1.14,0),Vector3(2.8,1.53,.22),Color("#8a7157"))
	world.box(sign+Vector3(0,1.60,-.137),Vector3(2.64,.52,.05),GREEN)
	for x in [-.83,0.0,.83]:
		world.box(sign+Vector3(x,1.00,-.142),Vector3(.57,.54,.055),TRIM)
	world.destination_sign("NOTICE BOARD",sign+Vector3(0,2.03,0),32)
	world.box(BOOTH+Vector3(0,.103,0),Vector3(3.8,.047,2.40),Color("#b5aa8e"))
	world.box(MERCHANT+Vector3(0,.103,0),Vector3(4.45,.047,3.20),Color("#b5aa8e"))
	world.destination_sign("PAVILION →",Vector3(10.3,1.50,63.3),30)
	world.destination_sign("← WEST PLAZA",Vector3(-10.3,1.57,62.6),30)

static func build_fountain(world: Node3D, at: Vector3):
	var base := CylinderMesh.new()
	base.top_radius = 1.94
	base.bottom_radius = 2.04
	base.height = .58
	base.radial_segments = 16
	world.mesh_at(base,at+Vector3.UP*.33,Color("#b7a88c"))
	var basin := CylinderMesh.new()
	basin.top_radius = 1.65
	basin.bottom_radius = 1.65
	basin.height = .06
	basin.radial_segments = 16
	world.mesh_at(basin,at+Vector3.UP*.638,Color("#518e9d"))
	var stem := CylinderMesh.new()
	stem.top_radius = .24
	stem.bottom_radius = .36
	stem.height = 1.35
	stem.radial_segments = 12
	world.mesh_at(stem,at+Vector3.UP*1.1,Color("#c5b59b"))
	var bowl := CylinderMesh.new()
	bowl.top_radius = .83
	bowl.bottom_radius = .44
	bowl.height = .22
	bowl.radial_segments = 16
	world.mesh_at(bowl,at+Vector3.UP*1.68,Color("#c6b69d"))
	world.ball(at+Vector3.UP*1.89,Vector3(.48,.58,.48),Color("#a0d4d4"))
	world.register_world_solid(Rect2(at.x-1.65,at.z-1.65,3.3,3.3),false)

static func bench(world: Node3D, at: Vector3):
	world.box(at+Vector3(0,.42,0),Vector3(2.65,.18,.73),Color("#9d7b5a"))
	world.box(at+Vector3(0,.78,.28),Vector3(2.65,.43,.12),Color("#a38665"))
	for side in [-1.0,1.0]:
		world.box(at+Vector3(side*.98,.21,0),Vector3(.16,.40,.46),GREEN)
