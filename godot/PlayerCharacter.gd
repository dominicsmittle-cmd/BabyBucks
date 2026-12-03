extends RefCounted

const TownCharacters := preload("res://TownCharacters.gd")
const INK := Color("#312a31")
const THREAD := Color("#ddc6a0")
const TWILL := Color("#49444a")
const LEATHER := Color("#713e36")
const BRASS := Color("#d29c63")
const FACE := [
	Vector4(-.203,0,0,.033),Vector4(-.181,.097,.085,.044),Vector4(-.137,.151,.134,.033),
	Vector4(-.072,.177,.151,.018),Vector4(.010,.188,.161,0),Vector4(.085,.181,.153,-.017),
	Vector4(.145,.144,.126,-.025),Vector4(.201,.076,.064,-.026),Vector4(.211,0,0,-.026),
]
var ink_profile := PackedVector2Array([
	Vector2(-.95,0),Vector2(-.47,.61),Vector2(.14,.77),Vector2(.83,.41),Vector2(1.02,-.03),
	Vector2(.40,-.55),Vector2(-.22,-.62),Vector2(-.74,-.35),
])

var art: TownCharacters
var head: Node3D
var eyes: Array[Node3D] = []
var expression_time := 0.0
var canvas: ImageTexture
var shading: ImageTexture

func build(person: Node3D, materials: TownCharacters) -> Dictionary:
	art = materials
	canvas = paper_grain(false)
	shading = paper_grain(true)
	var edit := [[],[],[],[],[]]
	var collars: Array[MeshInstance3D] = []
	var skin := Color("#dbac8c")
	var hair := Color("#49352e")
	var jacket := Color("#596e8a")
	person.set_meta("no_character_shadow",true)
	person.set_meta("wardrobe_style","field courier")
	jacket_mesh(person,edit,jacket)
	face(person,edit,skin,hair)

	var trousers: Mesh = art.profile("courier trouser",[
		Vector4(-.529,.066,.073,.005),Vector4(-.492,.078,.087,.007),Vector4(-.315,.076,.082,.004),
		Vector4(-.242,.089,.099,.012),Vector4(-.06,.104,.105,0),Vector4(.07,.105,.105,0),Vector4(.113,0,0,-.01),
	])
	var sneaker: Mesh = art.profile("courier canvas shoe",[
		Vector4(-.35,0,0,.123),Vector4(-.30,.432,.638,.173),Vector4(-.019,.473,.651,.173),
		Vector4(.17,.452,.574,.101),Vector4(.335,.330,.375,-.087),Vector4(.490,.036,.054,-.111),
		Vector4(.504,0,0,-.109),
	])
	var sleeve: Mesh = art.profile("courier sleeve",[
		Vector4(-.429,.054,.058,.031),Vector4(-.381,.062,.065,.022),Vector4(-.258,.080,.086,.012),
		Vector4(-.114,.089,.095,0),Vector4(.004,.117,.105,0),Vector4(.087,.086,.079,.001),Vector4(.119,0,0,.002),
	])
	var glove: Mesh = art.profile("courier hand",[
		Vector4(-.094,0,0,.011),Vector4(-.069,.042,.037,.011),Vector4(-.015,.050,.042,.008),
		Vector4(.053,.047,.037,0),Vector4(.082,.029,.030,0),Vector4(.097,0,0,0),
	])
	for side in [-1.0,1.0]:
		var leg: Node3D = art.joint(person,"LeftLeg" if side<0 else "RightLeg",Vector3(side*.105,.690,0))
		fabric(leg,trousers,Vector3.ZERO,Vector3.ONE,TWILL)
		art.oval(leg,Vector3(side*.062,-.165,.071),Vector3(.084,.157,.040),TWILL.lightened(.09))
		art.oval(leg,Vector3(side*.065,-.118,.088),Vector3(.073,.027,.031),TWILL.lightened(.18))
		art.oval(leg,Vector3(0,-.519,.004),Vector3(.158,.094,.159),TWILL.lightened(.25))
		var sole: Mesh = art.profile("courier flat sole",[
			Vector4(-.49,.386,.588,.14),Vector4(-.40,.479,.651,.15),Vector4(.32,.475,.648,.155),
			Vector4(.46,.381,.579,.16),Vector4(.48,0,0,.16),
		])
		art.part(leg,sole,Vector3(0,-.662,.054),Vector3(.232,.054,.318),Color("#ad9677"))
		edit[4].append(fabric(leg,sneaker,Vector3(0,-.598,.042),Vector3(.232,.22,.318),INK))
		for z in [.069,.116]:
			art.oval(leg,Vector3(0,-.544,z),Vector3(.112,.017,.044),THREAD)
		collars.append(art.oval(leg,Vector3(0,-.501,.006),Vector3(.183,.111,.184),Color("#91665b")))
		var arm: Node3D = art.joint(person,"LeftArm" if side<0 else "RightArm",Vector3(side*.193,1.155,.008))
		var shape := fabric(arm,sleeve,Vector3(side*.035,-.072,0),Vector3.ONE,jacket)
		shape.rotation.z = .134*side
		edit[0].append(shape)
		art.oval(arm,Vector3(side*.087,-.474,.022),Vector3(.124,.076,.124),Color("#4c4951"))
		edit[2].append(art.part(arm,glove,Vector3(side*.090,-.537,.049),Vector3(1.02,1,1),skin,true))
		edit[2].append(art.part(arm,art.sphere,Vector3(side*.061,-.523,.083),Vector3(.066,.091,.069),skin,true))
	return {"parts":edit,"collars":collars}

func jacket_mesh(person: Node3D, edit: Array,jacket: Color):
	var bomber: Mesh = art.profile("courier jacket",[
		Vector4(-.324,0,0,0),Vector4(-.305,.177,.112,0),Vector4(-.220,.191,.127,.006),
		Vector4(-.051,.195,.134,.006),Vector4(.132,.227,.142,.002),Vector4(.235,.192,.119,0),
		Vector4(.301,.095,.081,.003),Vector4(.316,0,0,.004),
	])
	edit[0].append(fabric(person,bomber,Vector3(0,.956,0),Vector3.ONE,jacket))
	var neckline := art.oval(person,Vector3(0,1.242,.014),Vector3(.244,.139,.208),Color("#4b515b"))
	var tee := art.oval(person,Vector3(0,1.241,.080),Vector3(.169,.091,.102),THREAD)
	neckline.rotation.x = .21
	tee.rotation.x = .23
	var zip := art.oval(person,Vector3(.043,.947,.143),Vector3(.018,.527,.019),Color("#454654"))
	zip.rotation.z = .12
	art.oval(person,Vector3(.057,1.096,.152),Vector3(.037,.067,.021),BRASS).rotation.z = .13
	art.oval(person,Vector3(-.111,1.064,.132),Vector3(.089,.041,.024),Color("#a6a277")).rotation.z = -.08
	art.oval(person,Vector3(-.113,1.066,.144),Vector3(.049,.009,.008),THREAD).rotation.z = -.08
	for side in [-1.0,1.0]:
		var pocket := art.oval(person,Vector3(side*.120,.824,.120),Vector3(.023,.147,.024),Color("#353e4c"))
		pocket.rotation.z = side*.57
	var strap := art.oval(person,Vector3(-.013,.966,.143),Vector3(.044,.615,.055),LEATHER)
	strap.rotation.z = .58
	art.oval(person,Vector3(.128,1.174,.081),Vector3(.081,.151,.116),LEATHER).rotation.z = .36
	art.oval(person,Vector3(-.138,.763,-.079),Vector3(.414,.416,.279),Color("#815846")).rotation.z = -.10
	art.oval(person,Vector3(-.169,.844,-.189),Vector3(.352,.219,.095),Color("#a26d50")).rotation.z = -.15
	art.oval(person,Vector3(-.172,.771,-.228),Vector3(.092,.065,.028),BRASS)

func face(person: Node3D, edit: Array,skin: Color,hair: Color):
	head = art.joint(person,"TravelerHead",Vector3(0,1.521,.012))
	edit[2].append(art.part(person,art.profile("courier neck",[Vector4(-.089,.078,.071,0),Vector4(.018,.077,.070,0),Vector4(.093,.082,.072,0)]),
		Vector3(0,1.325,0),Vector3.ONE,skin,true))
	var skull: MeshInstance3D = art.part(head,art.profile("courier face",FACE),Vector3.ZERO,Vector3.ONE,skin,true)
	skull.material_override.albedo_texture = shading
	skull.material_override.uv1_triplanar = true
	skull.material_override.uv1_scale = Vector3.ONE*1.9
	edit[2].append(skull)
	person.set_meta("head",skull)
	for side in [-1.0,1.0]:
		var ear: Mesh = art.profile("courier ear",[
			Vector4(-.064,0,0,0),Vector4(-.039,.025,.031,.002),Vector4(.030,.032,.033,.005),
			Vector4(.059,.018,.020,.003),Vector4(.067,0,0,0),
		])
		edit[2].append(art.part(head,ear,Vector3(side*.173,-.037,-.008),Vector3.ONE,skin,true))
		var center: float = side*.51
		var y: float = .026+side*.007
		var eye: Node3D = art.joint(head,"PaintedEyeL" if side<0 else "PaintedEyeR",Vector3(0,y,0))
		eyes.append(eye)
		paint(eye,center,y,.295,.042,ink_profile,Color("#55433d"),.002,y)
		paint(eye,center+side*.013,y-.003,.272,.033,ink_profile,Color("#e9ddc8"),.004,y)
		edit[3].append(paint(eye,center+.061,y-.001,.119,.032,ink_profile,Color("#50352d"),.006,y))
		paint(eye,center+.074,y-.002,.057,.024,ink_profile,INK,.008,y)
		paint(eye,center+.036,y+.010,.026,.009,ink_profile,Color("#efe3d0"),.010,y)
		var brow := PackedVector2Array([Vector2(-1,-.38),Vector2(-.56,.49),Vector2(.24,.64),Vector2(.93,.21),Vector2(1,-.14),Vector2(.31,.03),Vector2(-.59,-.05)])
		edit[1].append(paint(head,center,.081+side*.012,.328,.029,brow,hair,.004))
		var freckle: float = center*1.47
		paint(head,freckle,-.048,.038,.008,ink_profile,Color("#a97962"),.004)
		paint(head,freckle+side*.11,-.061,.034,.007,ink_profile,Color("#a97962"),.004)

	var nose: Mesh = art.profile("courier nose bridge",[
		Vector4(-.063,0,0,0),Vector4(-.051,.035,.028,.012),Vector4(-.029,.042,.044,.019),
		Vector4(-.004,.027,.038,.004),Vector4(.045,.017,.014,-.008),Vector4(.076,0,0,-.016),
	])
	edit[2].append(art.part(head,nose,Vector3(.009,-.025,.151),Vector3.ONE,skin,true))
	var smirk := PackedVector2Array([Vector2(-1,.38),Vector2(-.38,.08),Vector2(.28,.08),Vector2(1,.52),Vector2(.64,-.27),Vector2(.13,-.55),Vector2(-.46,-.45)])
	paint(head,.11,-.111,.422,.020,smirk,Color("#704b42"),.006)
	paint(head,.14,-.133,.268,.010,ink_profile,Color("#c9977c"),.004)

	var hair_mesh: Mesh = art.profile("courier swept hair",[
		Vector4(-.070,.117,.116,-.059),Vector4(-.029,.169,.142,-.044),Vector4(.060,.201,.167,-.034),
		Vector4(.137,.207,.179,-.029),Vector4(.207,.175,.154,-.022),
		Vector4(.249,.123,.111,-.018),Vector4(.280,0,0,.011),
	])
	edit[1].append(fabric(head,hair_mesh,Vector3(-.010,0,0),Vector3.ONE,hair))
	var fall: Mesh = art.profile("courier fringe",[
		Vector4(-.129,0,0,.037),Vector4(-.081,.055,.049,.026),Vector4(-.030,.105,.061,.022),
		Vector4(.027,.141,.082,.008),Vector4(.102,.126,.082,-.011),
		Vector4(.156,.074,.051,-.035),Vector4(.173,0,0,-.054),
	])
	var fringe := fabric(head,fall,Vector3(-.045,.145,.106),Vector3.ONE,hair)
	fringe.rotation.z = -.58
	edit[1].append(fringe)
	var swept_side := fabric(head,fall,Vector3(.117,.146,.092),Vector3(.58,.92,.76),hair)
	swept_side.rotation.z = .63
	edit[1].append(swept_side)

func paint(parent: Node3D, angle: float,y: float,width: float,height: float,outline: PackedVector2Array,
		tint: Color,lift: float,anchor_y: float = 0.0) -> MeshInstance3D:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var center := Vector2(angle,y)
	for i in range(outline.size()):
		for coord in [Vector2.ZERO,outline[i],outline[(i+1)%outline.size()]]:
			var uv: Vector2 = center+coord*Vector2(width,height)
			var profile := face_row(uv.y)
			var sine := sin(uv.x)
			var cosine := cos(uv.x)
			surface.set_normal(Vector3(sine,0,cosine))
			var px := signf(sine)*pow(absf(sine),.72)*(profile.y+lift)
			var pz := signf(cosine)*pow(absf(cosine),.72)*(profile.z+lift)+profile.w
			# Offset the decals slightly for the flat face between adjacent mesh rings.
			surface.add_vertex(Vector3(px,uv.y-anchor_y,pz+.004))
	var piece: MeshInstance3D = art.part(parent,surface.commit(),Vector3.ZERO,Vector3.ONE,tint,true)
	var material := piece.material_override as StandardMaterial3D
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return piece

func face_row(y: float) -> Vector4:
	for i in range(1,FACE.size()):
		var upper: Vector4 = FACE[i]
		if y>upper.x: continue
		var lower: Vector4 = FACE[i-1]
		return lower.lerp(upper,clampf(inverse_lerp(lower.x,upper.x,y),0.0,1.0))
	return FACE.back()

func fabric(parent: Node3D,mesh: Mesh,at: Vector3,size: Vector3,tint: Color) -> MeshInstance3D:
	var piece: MeshInstance3D = art.part(parent,mesh,at,size,tint,true)
	var material := piece.material_override as StandardMaterial3D
	material.albedo_texture = canvas
	material.uv1_triplanar = true
	material.uv1_scale = Vector3.ONE*2.1
	return piece

func paper_grain(skin: bool) -> ImageTexture:
	var image := Image.create(64,64,false,Image.FORMAT_RGB8)
	var noise := FastNoiseLite.new()
	noise.seed = 5422 if skin else 26117
	noise.frequency = .092 if skin else .26
	for y in range(64):
		for x in range(64):
			var grain := .946+noise.get_noise_2d(x,y)*.044
			if not skin: grain -= .028*float((posmod(x+y,3)==0))
			image.set_pixel(x,y,Color(grain,grain*.993,grain*.984))
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)

func animate(delta: float, stride: float, moving: bool):
	expression_time += delta
	var interval := absf(fposmod(expression_time+1.5,4.6)-2.3)
	for eye in eyes:
		eye.scale.y = lerpf(.14,1.0,smoothstep(.019,.112,interval))
	var sway := .047*sin(stride) if moving else .016*sin(expression_time*1.7)
	head.rotation.z = lerpf(head.rotation.z,sway,minf(delta*9.0,1.0))
	head.rotation.x = lerpf(head.rotation.x,.026*sin(stride*2.0) if moving else 0.0,minf(delta*9.0,1.0))
