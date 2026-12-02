extends RefCounted

const AREA := Rect2(-151,-117,77,33)
const KIOSKS := [Vector3(-126,0,-104.4),Vector3(-107,0,-104.4)]
const STOPS := [
	["Pippin’s Bakery",Vector3(-144,0,-110),Color("#cf9877"),Color("#866850")],
	["Bank",Vector3(-126,0,-110),Color("#bbc4a2"),Color("#587066")],
	["House Co",Vector3(-107,0,-110),Color("#e3c178"),Color("#aa7850")],
	["Trail Outfitters",Vector3(-88,0,-110),Color("#aec1ae"),Color("#667d86")],
]

static func build(world: Node3D):
	var plaza := world.box(Vector3(-115,.029,-101.2),Vector3(76,.13,12.8),Color("#b3ad91")) as MeshInstance3D
	plaza.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.town_strip(PackedVector3Array([Vector3(-145,0,-91),Vector3(-147,0,-99),Vector3(-133,0,-99),Vector3(-109,0,-99),Vector3(-91,0,-99),Vector3(-84,0,-94)]),2.3,.172,Color("#646a67"))
	world.destination_sign("WESTWOOD MARKET",Vector3(-141,2.5,-95),47)
	var bays := PackedVector3Array()
	for i in range(22):
		bays.append(Vector3(-145+i*2.65,.13,-94.4))
	world.repeated_road_boxes(bays,Vector3(.068,.023,2.62),Color("#f5e8cf"))
	for shop in STOPS: storefront(world,shop)
	for x in [-134.3,-116.5,-97.4]:
		world.community_lamp(Vector3(x,0,-104.5))
		world.box(Vector3(x,.26,-102.3),Vector3(1.33,.52,1.24),Color("#a77f5e"))
		for u in [-.4,0.0,.4]:
			world.ball(Vector3(x+u,.65,-102.3),Vector3(.52,.40,.65),Color("#729368"))
		world.box(Vector3(x,.33,-96.7),Vector3(1.50,.11,.41),Color("#9c704c"))
		for u in [-.60,.60]: world.box(Vector3(x+u,.20,-96.7),Vector3(.086,.38,.39),Color("#667366"))

static func storefront(world: Node3D, shop: Array):
	var p: Vector3 = shop[1]
	var wall: Color = shop[2]
	var trim: Color = shop[3]
	world.box(p+Vector3(0,1.75,0),Vector3(12,3.5,7.5),wall)
	var roof: MeshInstance3D = world.mesh_at(PrismMesh.new(),p+Vector3(0,3.77,0),trim)
	roof.scale = Vector3(12.6,1.27,8.17)
	world.box(p+Vector3(0,.12,4.22),Vector3(12,.23,.94),Color("#d9c8a5"))
	world.box(p+Vector3(0,1.15,3.79),Vector3(1.65,2.25,.15),trim)
	for side in [-1.0,1.0]:
		world.box(p+Vector3(side*3.55,1.56,3.80),Vector3(2.83,1.56,.12),trim)
		world.box(p+Vector3(side*3.55,1.56,3.88),Vector3(2.65,1.39,.06),Color("#7faaa3"))
		world.box(p+Vector3(side*3.55,1.56,3.92),Vector3(.092,1.39,.05),wall)
		for i in range(5):
			var strip: MeshInstance3D = world.box(p+Vector3(side*3.55+(i-2)*.55,2.52,4.16),Vector3(.53,.11,1.27),trim if i%2==0 else wall.lightened(.29))
			strip.rotation.x = .17
	world.box(p+Vector3(0,3.15,3.81),Vector3(4.5,.60,.16),trim)
	world.destination_sign(shop[0].to_upper(),p+Vector3(0,3.19,4.11),43)
