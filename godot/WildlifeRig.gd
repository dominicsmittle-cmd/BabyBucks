extends Node3D

# All native wildlife shares this mesh and palette style. Pivots are independent of
# the root so animation never changes terrain contact or the attack heading.
const QUADRUPEDS := {
	"bear": [Color("#73523d"), Color("#bc9470"), Vector3(.99,.86,1.69), .64, .58, .54],
	"lion": [Color("#b98250"), Color("#e4bc89"), Vector3(.62,.58,1.53), .77, .45, .71],
	"deer": [Color("#9d6948"), Color("#e3bf98"), Vector3(.52,.57,1.17), .94, .35, .84],
	"fox": [Color("#b85e37"), Color("#efd3af"), Vector3(.37,.39,.78), .39, .31, .37],
	"corgi": [Color("#c28650"), Color("#fff0d2"), Vector3(.43,.42,.79), .33, .40, .23],
	"rabbit": [Color("#89725e"), Color("#d5ba9f"), Vector3(.32,.35,.52), .24, .24, .21],
}
const DARK := Color("#292522")
static var shape: SphereMesh
static var materials: Dictionary = {}

var species: String
var torso: Node3D
var head: Node3D
var tail: Node3D
var jaw: Node3D
var legs: Array[Node3D] = []
var links: Array[Node3D] = []
var stride := 0.0

static func part(parent: Node3D, at: Vector3, size: Vector3, tint: Color) -> MeshInstance3D:
	if shape == null:
		shape = SphereMesh.new()
		shape.radial_segments = 9
		shape.rings = 5
	if not materials.has(tint):
		var material := StandardMaterial3D.new()
		material.albedo_color = tint
		material.roughness = 1.0
		materials[tint] = material
	var mesh := MeshInstance3D.new()
	mesh.mesh = shape
	mesh.material_override = materials[tint]
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mesh)
	mesh.position = at
	mesh.scale = size
	return mesh

func pivot(parent: Node3D, at: Vector3) -> Node3D:
	var node := Node3D.new()
	parent.add_child(node)
	node.position = at
	return node

func build(kind: String, variation: float):
	species = kind
	torso = pivot(self,Vector3.ZERO)
	match species:
		"duck": build_duck(variation)
		"snake": build_snake(variation)
		_: build_quadruped(variation)

func build_quadruped(variation: float):
	var profile: Array = QUADRUPEDS[species]
	var fur: Color = profile[0].lerp(Color("#4f4140"),variation*.28)
	var cream: Color = profile[1]
	var body: Vector3 = profile[2]
	var height: float = profile[3]
	var face: float = profile[4]
	var leg_height: float = profile[5]
	part(torso,Vector3(0,height,0),body,fur)
	part(torso,Vector3(0,height-.12,body.z*.22),Vector3(body.x*.75,body.y*.74,body.z*.57),cream.darkened(.23))
	var neck_height := height+(.34 if species=="deer" else .11)
	var neck_z := body.z*.39
	if species=="corgi":
		part(torso,Vector3(0,height+.07,neck_z+.03),Vector3(.40,.34,.11),Color("#7a4745"))
	part(torso,Vector3(0,neck_height,neck_z),Vector3(face*.91,face*1.28,face*.88),fur)
	head = pivot(torso,Vector3(0,neck_height+face*.43,neck_z+face*.29))
	part(head,Vector3.ZERO,Vector3(face,face*.85,face*.94),fur)
	var snout := .75 if species in ["fox","deer","corgi"] else .53
	part(head,Vector3(0,-face*.15,face*.44),Vector3(face*.67,face*.48,face*snout),cream)
	part(head,Vector3(0,-face*.07,face*(.42+snout*.47)),Vector3(face*.31,face*.21,face*.19),DARK)
	for side in [-1.0,1.0]:
		var ear_height := .94 if species=="rabbit" else .58 if species in ["fox","deer","corgi"] else .39
		var ear := part(head,Vector3(side*face*.36,face*(.31+ear_height*.26),-face*.10),
			Vector3(face*.30,face*ear_height,face*.23),fur.darkened(.14))
		ear.rotation.z = -side*.32
		part(head,Vector3(side*face*.37,face*.03,face*.34),Vector3.ONE*face*.13,DARK)
	for end in [1.0,-1.0]:
		for side in [-1.0,1.0]:
			var leg := pivot(torso,Vector3(side*body.x*.32,leg_height,body.z*.31*end))
			var width := body.x*(.27 if species=="bear" else .23)
			legs.append(leg)
			part(leg,Vector3(0,-leg_height*.45,0),Vector3(width,leg_height*1.12,width*1.22),fur.darkened(.12))
			part(leg,Vector3(0,-leg_height+width*.3,width*.20),Vector3(width*1.1,width*.75,width*1.59),
				cream if species=="corgi" else fur.darkened(.27))
	tail = pivot(torso,Vector3(0,height+body.y*.13,-body.z*.42))
	var length := body.z*(.79 if species in ["lion","fox","corgi"] else .25)
	var width := body.x*(.48 if species=="fox" else .19)
	for i in range(3):
		var offset := float(i)/3.0
		part(tail,Vector3(width*offset,-length*.12*sin(offset*PI),-length*(.18+offset*.75)),
			Vector3(width*(1.0-offset*.40),width*(1.0-offset*.40),length*.6),
			cream if i==2 and species=="fox" else fur.darkened(offset*.19))

func build_duck(variation: float):
	var feathers := Color("#826c55").lerp(Color("#a39173"),variation)
	part(torso,Vector3(0,.22,0),Vector3(.37,.31,.65),feathers)
	for side in [-1.0,1.0]:
		part(torso,Vector3(side*.16,.25,-.055),Vector3(.14,.22,.43),feathers.darkened(.20))
		var foot := pivot(torso,Vector3(side*.09,.14,0))
		legs.append(foot)
		part(foot,Vector3(0,-.09,.04),Vector3(.10,.082,.18),Color("#bd843c"))
	head = pivot(torso,Vector3(0,.42,.22))
	part(head,Vector3.ZERO,Vector3(.24,.27,.25),Color("#486c58").lerp(feathers,variation))
	part(head,Vector3(0,-.052,.145),Vector3(.15,.075,.17),Color("#d9aa52"))
	for side in [-1.0,1.0]:
		part(head,Vector3(side*.095,.02,.055),Vector3.ONE*.034,DARK)

func build_snake(variation: float):
	var green := Color("#69794a").lerp(Color("#8a664a"),variation)
	for i in range(9):
		var joint := pivot(torso,Vector3(0,.061,-i*.135))
		var width := .185-i*.012
		part(joint,Vector3.ZERO,Vector3(width,.104,.245),green.darkened(.2*float(i%2)))
		links.append(joint)
	head = pivot(torso,Vector3(0,.08,.10))
	part(head,Vector3.ZERO,Vector3(.21,.128,.27),green.lightened(.12))
	jaw = pivot(head,Vector3(0,-.015,-.05))
	part(jaw,Vector3(0,-.035,.07),Vector3(.178,.059,.23),Color("#b8ac69"))
	for side in [-1.0,1.0]:
		part(head,Vector3(side*.08,.026,.073),Vector3.ONE*.035,DARK)

func pose(delta: float, speed: float, activity: float, alert: float, strike: float, swimming: bool):
	stride = fposmod(stride+delta*(1.9+speed*5.6),TAU)
	if species=="snake":
		pose_snake(speed,activity,alert,strike)
		return
	var gait := smoothstep(.02,1.7,speed)
	var power := sin(strike*PI)
	var hop := species=="rabbit"
	var bounce := absf(sin(stride))*gait*(.16 if hop else .055)
	torso.position.y = bounce+power*(.34 if species=="lion" else .19)
	torso.rotation.x = activity*.09-alert*.10-power*(.39 if species=="bear" else .19)
	torso.rotation.z = -.16*power if species=="bear" else 0.0
	for i in range(legs.size()):
		var opposite := i>=2 if hop else i==1 or i==2
		var swing := sin(stride+PI*float(opposite))*gait*.49
		legs[i].rotation.x = swing*(.25 if swimming else 1.0)
		if i<2: legs[i].rotation.x -= power*(1.28 if i==0 or species=="lion" else .50)
	head.rotation.x = activity*.46-alert*.12-power*.20
	head.rotation.y = sin(stride*.71)*(.14 if gait<.1 else .045)
	if tail: tail.rotation.y = sin(stride*.57)*(.13+gait*.22)

func pose_snake(speed: float, activity: float, alert: float, strike: float):
	var slither := smoothstep(.03,1.3,speed)
	var coil := maxf(activity*.58,alert*.64)
	var reach := sin(strike*PI)
	for i in range(links.size()):
		var joint := links[i]
		var fraction := float(i)/8.0
		var curve := fraction*PI*1.78
		var wave := sin(stride-fraction*6.7)*.18*slither
		joint.position.x = wave+coil*(1.0-cos(curve))*.25
		joint.position.z = -i*.135*(1.0-coil)-sin(curve)*coil*.26
		joint.rotation.y = cos(stride-fraction*6.7)*slither*.65+curve*coil
	head.position.y = .08+alert*.12+reach*.20
	head.position.z = .10+reach*.30
	head.rotation.x = -alert*.29+reach*.37
	jaw.rotation.x = reach*.58
