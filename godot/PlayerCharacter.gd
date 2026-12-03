extends RefCounted

const INK := Color("#312935")
const CREAM := Color("#fff2d8")
const SUN := Color("#f1bf79")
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
	editable[0].append(oval(person,Vector3(0,1.010,-.104),Vector3(.428,.250,.352),jacket,true))
	oval(person,Vector3(0,1.063,-.153),Vector3(.322,.122,.291),DENIM)
	oval(person,Vector3(0,.842,.150),Vector3(.327,.160,.087),DENIM)
	editable[0].append(oval(person,Vector3(0,.819,.188),Vector3(.319,.114,.049),jacket,true))
	oval(person,Vector3(-.047,.967,.138),Vector3(.020,.129,.023),CREAM).rotation.z = .15
	oval(person,Vector3(.054,.956,.151),Vector3(.019,.152,.027),CREAM).rotation.z = -.09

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
		var sleeve := oval(arm,Vector3(side*.041,-.092,.005),Vector3(.222,.363,.222),jacket,true)
		sleeve.rotation.z = side*.21
		editable[0].append(sleeve)
		oval(arm,Vector3(side*.062,-.228,.014),Vector3(.168,.083,.174),DENIM)
		editable[2].append(oval(arm,Vector3(side*.073,-.303,.026),Vector3(.155,.170,.145),skin,true))
		editable[2].append(oval(arm,Vector3(side*.020,-.281,.072),Vector3(.069,.082,.074),skin,true))
	return {"parts":editable,"collars":collars}

func build_face(person: Node3D, editable: Array, skin: Color, hair: Color):
	head = Node3D.new()
	head.name = "TravelerHead"
	head.position = Vector3(0,1.385,.024)
	person.add_child(head)
	var face: Mesh = art.profile("traveler face",[
		Vector4(-.279,.040,.057,.080),Vector4(-.250,.153,.159,.073),
		Vector4(-.175,.247,.215,.035),Vector4(-.071,.292,.248,.010),
		Vector4(.043,.296,.247,-.013),Vector4(.151,.267,.222,-.024),
		Vector4(.237,.197,.166,-.030),Vector4(.281,.088,.082,-.028),Vector4(.290,.029,.026,-.025),
	])
	var face_mesh: MeshInstance3D = art.part(head,face,Vector3.ZERO,Vector3.ONE,skin,true)
	person.set_meta("head",face_mesh)
	editable[2].append(face_mesh)
	for side in [-1.0,1.0]:
		var x: float = side*.125
		editable[2].append(oval(head,Vector3(side*.286,-.073,-.015),Vector3(.149,.169,.127),skin,true))
		oval(head,Vector3(side*.322,-.079,.035),Vector3(.058,.081,.021),Color("#ad685d"))
		oval(head,Vector3(side*.179,-.103,.220),Vector3(.105,.056,.041),Color("#d88d77")).rotation.y = side*.23
		var eye := Node3D.new()
		head.add_child(eye)
		eye.position = Vector3(x,.022,.230)
		eye.rotation.y = side*.17
		eyes.append(eye)
		oval(eye,Vector3.ZERO,Vector3(.148,.181,.049),INK)
		oval(eye,Vector3(0,-.004,.014),Vector3(.125,.152,.044),CREAM)
		editable[3].append(oval(eye,Vector3(.007,-.002,.036),Vector3(.089,.120,.033),Color("#50352d"),true))
		oval(eye,Vector3(.009,-.006,.050),Vector3(.042,.068,.018),INK)
		oval(eye,Vector3(-.007,.026,.058),Vector3(.024,.026,.019),Color.WHITE)
		var brow := oval(head,Vector3(x,.137,.207),Vector3(.143,.039,.047),hair,true)
		brow.rotation.z = side*.16
		editable[1].append(brow)
	editable[2].append(oval(head,Vector3(0,-.085,.247),Vector3(.112,.102,.100),skin,true))
	var smile := PackedVector3Array([Vector3(-.067,-.160,.240),Vector3(-.038,-.182,.251),Vector3(0,-.186,.255),Vector3(.046,-.169,.246),Vector3(.067,-.146,.236)])
	for i in range(smile.size()-1):
		var segment := smile[i+1]-smile[i]
		var ink := oval(head,(smile[i]+smile[i+1])*.5,Vector3(.022,segment.length()+.020,.020),INK)
		ink.quaternion = Quaternion(Vector3.UP,segment.normalized())

	var crown: Mesh = art.profile("traveler crown",[
		Vector4(-.123,.174,.107,-.111),Vector4(-.092,.240,.157,-.101),Vector4(.028,.299,.201,-.074),
		Vector4(.146,.293,.236,-.034),Vector4(.263,.239,.202,-.010),Vector4(.320,.158,.150,-.016),
		Vector4(.346,.026,.029,-.021),Vector4(.349,0,0,-.021),
	])
	editable[1].append(art.part(head,crown,Vector3.ZERO,Vector3.ONE,hair,true))
	var quiff := oval(head,Vector3(-.078,.212,.164),Vector3(.395,.247,.286),hair,true)
	quiff.rotation.z = -.53
	editable[1].append(quiff)
	var curl := oval(head,Vector3(.104,.251,.130),Vector3(.225,.244,.215),hair,true)
	curl.rotation.z = .57
	editable[1].append(curl)
	editable[1].append(oval(head,Vector3(-.240,.078,.101),Vector3(.123,.238,.184),hair,true))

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
