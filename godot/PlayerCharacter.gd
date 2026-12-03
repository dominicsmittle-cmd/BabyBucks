extends RefCounted

const INK := Color("#312935")
const CREAM := Color("#fff2d8")
const SUN := Color("#d6a66d")
const SCARF := Color("#a35c4c")
const DENIM := Color("#3a475e")
const BAG := Color("#b47755")

var art: RefCounted
var rounded := SphereMesh.new()
var head: Node3D
var eyes: Array[Node3D] = []
var expression_time := 0.0

func build(person: Node3D, materials: RefCounted) -> Dictionary:
	art = materials
	rounded.radial_segments = 20
	rounded.rings = 10
	var editable := [[],[],[],[],[]]
	var collars: Array[MeshInstance3D] = []
	var skin := Color("#efbc91")
	var hair := Color("#49352c")
	var jacket := Color("#536c91")
	person.set_meta("no_character_shadow",true)
	person.set_meta("wardrobe_style","traveler")

	var coat: Mesh = art.profile("traveler coat",[
		Vector4(-.244,.020,.020,0),Vector4(-.215,.185,.121,0),Vector4(-.169,.224,.155,0),
		Vector4(-.018,.235,.162,0),Vector4(.120,.259,.154,0),Vector4(.209,.199,.130,0),
		Vector4(.235,.106,.102,0),Vector4(.249,.023,.029,0),
	])
	editable[0].append(art.part(person,coat,Vector3(0,.823,0),Vector3.ONE,jacket,true))
	oval(person,Vector3(0,1.112,.013),Vector3(.311,.151,.284),SCARF)
	oval(person,Vector3(.098,1.054,.126),Vector3(.138,.207,.075),SCARF).rotation.z = -.24
	oval(person,Vector3(.101,1.092,.153),Vector3(.119,.093,.067),SCARF.lightened(.10))
	oval(person,Vector3(-.041,.854,.153),Vector3(.031,.288,.032),DENIM).rotation.z = .13
	for y in [.906,.829,.754]:
		oval(person,Vector3(-.042+(y-.82)*.13,y,.173),Vector3(.046,.044,.023),SUN)

	oval(person,Vector3(0,.853,-.207),Vector3(.472,.498,.240),BAG)
	oval(person,Vector3(0,.910,-.293),Vector3(.455,.292,.116),SUN)
	oval(person,Vector3(0,.826,-.339),Vector3(.120,.080,.058),INK)
	oval(person,Vector3(0,.826,-.365),Vector3(.074,.046,.022),CREAM)
	for side in [-1.0,1.0]:
		var strap := oval(person,Vector3(side*.157,.891,.115),Vector3(.062,.335,.070),BAG)
		strap.rotation.z = side*.26
		var stitch := oval(person,Vector3(side*.147,.908,.148),Vector3(.040,.092,.020),SUN)
		stitch.rotation.z = strap.rotation.z
		oval(person,Vector3(side*.243,.769,-.228),Vector3(.101,.169,.128),BAG.darkened(.15))

	build_face(person,editable,skin,hair)
	var sneaker: Mesh = art.profile("traveler shoe",[
		Vector4(-.45,.109,.172,.035),Vector4(-.32,.416,.533,.117),Vector4(-.05,.511,.624,.147),
		Vector4(.257,.468,.535,.108),Vector4(.428,.321,.390,-.067),Vector4(.54,.044,.095,-.147),
	])
	for side in [-1.0,1.0]:
		var leg: Node3D = art.joint(person,"LeftLeg" if side<0 else "RightLeg",Vector3(side*.128,.592,0))
		oval(leg,Vector3(0,-.193,0),Vector3(.220,.517,.221),DENIM)
		oval(leg,Vector3(0,-.385,.011),Vector3(.227,.122,.235),DENIM.lightened(.18))
		oval(leg,Vector3(0,-.538,.080),Vector3(.298,.100,.449),CREAM)
		editable[4].append(art.part(leg,sneaker,Vector3(0,-.469,.064),Vector3(.28,.23,.36),INK,true))
		oval(leg,Vector3(0,-.433,.143),Vector3(.164,.024,.139),CREAM)
		oval(leg,Vector3(0,-.413,.103),Vector3(.159,.028,.111),CREAM)
		collars.append(oval(leg,Vector3(0,-.370,.004),Vector3(.250,.143,.256),Color("#bc5152")))
		var arm: Node3D = art.joint(person,"LeftArm" if side<0 else "RightArm",Vector3(side*.241,.984,0))
		var sleeve := oval(arm,Vector3(side*.041,-.110,.005),Vector3(.192,.390,.189),jacket,true)
		sleeve.rotation.z = side*.21
		editable[0].append(sleeve)
		oval(arm,Vector3(side*.062,-.245,.014),Vector3(.168,.083,.174),DENIM)
		editable[2].append(oval(arm,Vector3(side*.074,-.320,.026),Vector3(.145,.173,.131),skin,true))
		editable[2].append(oval(arm,Vector3(side*.023,-.298,.062),Vector3(.069,.082,.074),skin,true))
	return {"parts":editable,"collars":collars}

func build_face(person: Node3D, editable: Array, skin: Color, hair: Color):
	head = Node3D.new()
	head.name = "TravelerHead"
	head.position = Vector3(0,1.385,.024)
	person.add_child(head)
	var face: Mesh = art.profile("traveler face",[
		Vector4(-.247,0,0,.079),Vector4(-.231,.119,.117,.080),Vector4(-.169,.203,.193,.053),
		Vector4(-.071,.246,.231,.018),Vector4(.049,.247,.232,-.016),
		Vector4(.144,.223,.195,-.026),Vector4(.225,.156,.138,-.030),Vector4(.267,0,0,-.031),
	])
	var face_mesh: MeshInstance3D = art.part(head,face,Vector3.ZERO,Vector3.ONE,skin,true)
	person.set_meta("head",face_mesh)
	editable[2].append(face_mesh)
	for side in [-1.0,1.0]:
		var x: float = side*.104
		editable[2].append(oval(head,Vector3(side*.233,-.075,-.023),Vector3(.107,.151,.112),skin,true))
		var eye := Node3D.new()
		head.add_child(eye)
		eye.position = Vector3(x,.018+side*.008,.202)
		eye.rotation.y = side*.15
		eyes.append(eye)
		var lid := oval(eye,Vector3(0,.004,.006),Vector3(.103,.074,.034),CREAM)
		lid.rotation.z = side*.133
		editable[3].append(oval(eye,Vector3(.008,.003,.022),Vector3(.049,.065,.022),Color("#50352d"),true))
		oval(eye,Vector3(.010,.001,.031),Vector3(.021,.045,.010),INK)
		oval(eye,Vector3(.001,.018,.036),Vector3(.010,.013,.006),CREAM)
		var brow := oval(head,Vector3(x,.100+side*.011,.193),Vector3(.111,.027,.036),hair,true)
		brow.rotation.z = .08-side*.19
		editable[1].append(brow)
	var nose := oval(head,Vector3(.014,-.065,.234),Vector3(.104,.107,.144),skin,true)
	nose.rotation.z = -.23
	editable[2].append(nose)
	for freckle in [Vector3(-.153,-.087,.198),Vector3(-.129,-.104,.211),Vector3(.146,-.087,.205),Vector3(.170,-.100,.188)]:
		oval(head,freckle,Vector3(.013,.011,.010),Color("#9c6c59"))
	art.line(head,PackedVector3Array([Vector3(-.047,-.145,.244),Vector3(-.010,-.155,.249),
		Vector3(.036,-.152,.239),Vector3(.069,-.130,.227)]),INK,.014)
	var crown: Mesh = art.profile("traveler crown",[
		Vector4(-.106,.155,.119,-.116),Vector4(-.055,.230,.154,-.085),Vector4(.057,.260,.182,-.049),
		Vector4(.162,.254,.198,-.027),Vector4(.248,.212,.173,-.015),Vector4(.310,.120,.102,-.016),
		Vector4(.334,0,0,-.023),
	])
	editable[1].append(art.part(head,crown,Vector3.ZERO,Vector3.ONE,hair,true))
	var fringe: Mesh = art.profile("traveler hair sweep",[
		Vector4(-.112,0,0,.020),Vector4(-.094,.066,.073,.013),Vector4(-.003,.132,.082,.003),
		Vector4(.087,.186,.074,-.014),Vector4(.149,.150,.051,-.036),Vector4(.178,0,0,-.068),
	])
	var sweep: MeshInstance3D = art.part(head,fringe,Vector3(-.043,.185,.132),Vector3.ONE,hair,true)
	sweep.rotation.z = -.56
	editable[1].append(sweep)
	var lock := oval(head,Vector3(.191,.119,.121),Vector3(.137,.176,.112),hair,true)
	lock.rotation.z = .31
	editable[1].append(lock)

func oval(parent: Node3D, at: Vector3, size: Vector3, tint: Color, editable: bool = false) -> MeshInstance3D:
	return art.part(parent,rounded,at,size,tint,editable)

func animate(delta: float, stride: float, moving: bool):
	expression_time += delta
	var eyelid := absf(fposmod(expression_time+1.4,4.3)-2.15)
	var blink := lerpf(.09,1.0,smoothstep(.016,.105,eyelid))
	for eye in eyes:
		eye.scale.y = blink
	var tilt := .038*sin(stride) if moving else .025*sin(expression_time*1.9)
	head.rotation.z = lerpf(head.rotation.z,tilt,minf(delta*9.0,1.0))
	head.rotation.x = lerpf(head.rotation.x,sin(stride*2.0)*.026 if moving else 0.0,minf(delta*9.0,1.0))
