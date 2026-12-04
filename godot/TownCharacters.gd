extends RefCounted

const SKIN := [Color("#efbc91"),Color("#bc805b"),Color("#805139"),Color("#d89d79")]
const HAIR := [Color("#49352c"),Color("#a26139"),Color("#292628"),Color("#8e8d84")]
const FABRIC := [Color("#445360"),Color("#6c5144"),Color("#515b48"),Color("#41424e")]
const INK := Color("#352a30")
const IVORY := Color("#eee0c5")
enum Temperament { FRIENDLY, RESTLESS, QUIET, GRUMPY }
# Width/depth of the coat, length of the torso, and length of the legs.
const POSTURES := [
	Vector4(1.19,1.11,1.05,.92),
	Vector4(.77,.87,.94,1.25),
	Vector4(.97,1.03,.98,1.02),
	Vector4(1.39,1.19,1.15,.83),
]
const FACE_SCALES := [Vector3(1.10,.96,1.01),Vector3(.84,1.24,1.0),Vector3(.94,1.07,1.02),Vector3(1.13,.97,1.15)]
const ARM_SWING := [.78,1.02,.49,.57]
const ROLE_TEMPERAMENTS := {"tom":Temperament.QUIET,"larry":Temperament.GRUMPY,"ellis":Temperament.FRIENDLY,
	"ranger":Temperament.RESTLESS,"police":Temperament.QUIET,"nurse":Temperament.FRIENDLY}

var shapes := {}
var paints := {}
var box := BoxMesh.new()
var sphere := SphereMesh.new()
var costume_material: StandardMaterial3D

func profile(key: String, rows: Array) -> Mesh:
	if shapes.has(key): return shapes[key]
	var faces := SurfaceTool.new()
	faces.begin(Mesh.PRIMITIVE_TRIANGLES)
	faces.set_smooth_group(0)
	for j in range(rows.size()-1):
		var low: Vector4 = rows[j]
		var high: Vector4 = rows[j+1]
		for i in range(12):
			var a := edge(low,i)
			var b := edge(low,i+1)
			var c := edge(high,i)
			var d := edge(high,i+1)
			for vertex in [a,c,d,a,d,b]: faces.add_vertex(vertex)
	faces.index()
	faces.generate_normals()
	var result := faces.commit()
	shapes[key] = result
	return result

func edge(row: Vector4, step: int) -> Vector3:
	var angle := TAU*float(step%12)/12.0
	var x := sin(angle)
	var z := cos(angle)
	return Vector3(signf(x)*pow(absf(x),.72)*row.y,row.x,signf(z)*pow(absf(z),.72)*row.z+row.w)

func part(parent: Node3D, shape: Mesh, at: Vector3, scale: Vector3, color: Color, editable: bool = false) -> MeshInstance3D:
	var model := MeshInstance3D.new()
	model.mesh = shape
	model.position = at
	model.scale = scale
	model.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var key := color.to_html()
	if not paints.has(key):
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		material.roughness = .92
		material.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
		paints[key] = material
	model.material_override = paints[key].duplicate() if editable else paints[key]
	parent.add_child(model)
	return model

func trim(parent: Node3D, at: Vector3, scale: Vector3, color: Color) -> MeshInstance3D:
	return part(parent,box,at,scale,color)

func _init():
	sphere.radial_segments = 12
	sphere.rings = 5

func oval(parent: Node3D, at: Vector3, dimensions: Vector3, tint: Color) -> MeshInstance3D:
	return part(parent,sphere,at,dimensions,tint)

func line(parent: Node3D, points: PackedVector3Array, tint: Color, thickness: float):
	for i in range(1,points.size()):
		var segment := points[i]-points[i-1]
		var mark := oval(parent,(points[i]+points[i-1])*.5,Vector3(thickness,segment.length()+thickness,thickness),tint)
		mark.quaternion = Quaternion(Vector3.UP,segment.normalized())

func build(person: Node3D, tint: Color, skin_roll: int, hair_roll: int, flavor: String):
	var variant := posmod(hair_roll/4,12)
	var skin: Color = SKIN[skin_roll%SKIN.size()]
	var hair: Color = HAIR[hair_roll%HAIR.size()]
	var trousers: Color = FABRIC[posmod(skin_roll/4,FABRIC.size())]
	if flavor=="agent": trousers = Color("#20252d")
	if flavor=="police": trousers = Color("#303c50")
	if flavor=="ranger": trousers = Color("#605742")
	var accent: Color = [Color("#e4b96e"),Color("#9ec7bb"),Color("#d7a58b"),Color("#e0d4b9")][variant%4]
	var wardrobe := variant%6
	if flavor=="larry": wardrobe = 4
	if flavor in ["police","agent"]: wardrobe = 0
	if flavor=="agent": accent = Color("#b5bdc4")
	if flavor=="ranger": wardrobe = 2
	if flavor=="tom" or flavor=="worker": wardrobe = 1
	var coat := tint.darkened(.12)
	var broad: float = [.93,1.01,1.12,1.04][variant%4]
	person.set_meta("no_character_shadow",true)
	person.set_meta("costume_width",broad)
	person.set_meta("costume_role",flavor)
	var body := joint(person,"StoryCoat",Vector3.ZERO)
	var skull := joint(person,"StoryHead",Vector3(0,1.385,0))
	person.set_meta("skin",skin)
	person.set_meta("wardrobe_style",flavor if not flavor.is_empty() else "resident_%d" % variant)

	var length := -.391 if wardrobe==3 else (-.337 if wardrobe==4 else -.28)
	var hem := .263 if wardrobe==3 else (.229 if wardrobe==4 else .204)
	var chest := profile("jacket%d" % wardrobe,[Vector4(length-.02,.04,.06,0),Vector4(length,hem,.13,0),Vector4(-.12,.183,.142,0),
		Vector4(.13,.248,.137,0),Vector4(.242,.217,.115,0),Vector4(.291,.091,.083,0),Vector4(.297,.015,.021,0)])
	part(body,chest,Vector3(0,.865,0),Vector3(broad,1,1),tint)
	trim(body,Vector3(0,.865+length+.027,.137),Vector3(hem*2.0*broad,.033,.038),coat)
	if wardrobe==5:
		for y in [.75,.84,.93]:
			trim(body,Vector3(0,y,.143),Vector3(.333*broad,.049,.032),accent.darkened(.25))
	elif wardrobe==3:
		var hood := profile("rolled hood",[Vector4(-.071,.077,.06,0),Vector4(-.052,.15,.09,0),Vector4(.072,.161,.072,-.012),Vector4(.10,.091,.045,-.025)])
		part(body,hood,Vector3(0,1.144,-.12),Vector3.ONE,coat)
		for x in [-.041,.041]:
			trim(body,Vector3(x,.95,.156),Vector3(.017,.22,.023),accent)
	else:
		trim(body,Vector3(0,.868,.148),Vector3(.025,.36,.027),coat)
		for side in [-1.0,1.0]:
			var lapel := oval(body,Vector3(side*.062,1.06,.137),Vector3(.068,.135,.034),accent.darkened(.10 if wardrobe==4 else .32))
			lapel.rotation.z = side*.39
			trim(body,Vector3(side*.103,.80,.144),Vector3(.087,.032,.026),coat.lightened(.08))
	if flavor in ["tom","worker"]:
		trim(body,Vector3(0,.863,.167),Vector3(.31,.29,.035),Color("#876653"))
		trim(body,Vector3(0,.83,.190),Vector3(.165,.064,.029),Color("#ac8867"))
	elif flavor in ["police","ranger","ellis"]:
		trim(body,Vector3(.135,.98,.139),Vector3(.086,.09,.046),accent)
	elif flavor=="agent":
		trim(body,Vector3(0,1.009,.172),Vector3(.077,.195,.027),Color("#d2dbd8"))
		trim(body,Vector3(0,1.013,.192),Vector3(.027,.136,.018),Color("#171c24"))
	elif flavor=="larry":
		trim(body,Vector3(0,.96,.154),Vector3(.045,.215,.03),Color("#b74c49"))
	elif variant%5==3 and wardrobe!=3:
		var tie := oval(body,Vector3(0,1.01,.151),Vector3(.100,.042,.035),accent)
		tie.rotation.z = -.11
	elif variant%5==1:
		trim(body,Vector3(.147,.96,.146),Vector3(.105,.023,.034),accent)
		trim(body,Vector3(.147,.88,.146),Vector3(.096,.023,.034),accent)
	elif variant%5==2:
		var strap := trim(body,Vector3(.123,.88,.163),Vector3(.056,.46,.022),accent.darkened(.40))
		strap.rotation.z = -.32
		trim(body,Vector3(.229,.67,.121),Vector3(.141,.20,.14),accent.darkened(.26))

	var chin: float = [.126,.097,.132,.174][variant%4]
	var jaw := profile("storybook jaw %d" % (variant%4),[
		Vector4(-.254,0,0,.057),Vector4(-.229,chin,.130,.053),
		Vector4(-.126,.201,.183,.030),Vector4(-.042,.239,.199,.005),
		Vector4(.088,.218,.193,-.014),Vector4(.185,.175,.141,-.026),
		Vector4(.237,.081,.078,-.021),Vector4(.253,0,0,-.020),
	])
	var face := part(skull,jaw,Vector3.ZERO,Vector3.ONE,skin,true)
	person.set_meta("head",face)
	var eye_gap := .084 if variant%4==1 else .095
	for side in [-1.0,1.0]:
		var x: float = side*eye_gap
		oval(skull,Vector3(side*.218,-.095,-.011),Vector3(.100,.144,.106),skin)
		oval(skull,Vector3(side*.252,-.097,.031),Vector3(.036,.064,.026),skin.darkened(.22))
		var lid := oval(skull,Vector3(x,.027,.172),Vector3(.087,.062,.025),IVORY)
		lid.rotation.z = .095*side
		oval(skull,Vector3(x+.005,.023,.188),Vector3(.038,.049,.023),INK)
		oval(skull,Vector3(x-.003,.032,.199),Vector3(.009,.009,.010),IVORY)
		var brow := oval(skull,Vector3(x,.090-side*.007,.174),Vector3(.099,.027,.032),hair.darkened(.22))
		brow.rotation.z = side*(-.26 if flavor=="larry" else (.16 if variant%3==0 else -.06))
	if flavor=="agent":
		for side in [-1.0,1.0]:
			trim(skull,Vector3(side*eye_gap,.035,.211),Vector3(.129,.075,.035),Color("#171b22"))
		trim(skull,Vector3(0,.043,.207),Vector3(.078,.018,.024),Color("#242a31"))
	var nose_width: float = [.100,.077,.121,.136][variant%4]
	if flavor=="tom": nose_width = .151
	var nose := oval(skull,Vector3(.009,-.049,.194),Vector3(nose_width,.112,.136),skin.lightened(.035))
	nose.rotation.z = -.17 if variant%2==0 else .16
	var rise := .025 if flavor!="larry" else -.016
	line(skull,PackedVector3Array([Vector3(-.059,-.131,.205),Vector3(-.019,-.141,.211),Vector3(.031,-.138,.210),Vector3(.068,-.139+rise,.197)]),skin.darkened(.50),.014)
	if flavor=="larry" or variant in [3,9]:
		for side in [-1.0,1.0]:
			var whisker := oval(skull,Vector3(side*.042,-.110,.224),Vector3(.106,.033,.029),hair.darkened(.13))
			whisker.rotation.z = -.26*side
	if flavor=="ellis" or variant in [2,8]:
		glasses(skull,eye_gap)

	var cut := variant%5
	if flavor in ["police","ranger"]: cut = 0
	if flavor=="larry": cut = 1
	if flavor=="ellis": cut = 2
	if flavor=="tom": cut = 4
	var hairline := -.157 if cut==3 else (-.105 if cut==1 else .010)
	var crown := profile("story hair %d" % cut,[
		Vector4(hairline,.182,.162,-.069),Vector4(.076,.228,.191,-.033),
		Vector4(.151,.217,.187,-.019),Vector4(.245 if cut!=0 else .199,.177,.147,-.026),
		Vector4(.284 if cut!=0 else .220,.100,.088,-.030),Vector4(.300 if cut!=0 else .224,0,0,-.029),
	])
	part(skull,crown,Vector3.ZERO,Vector3.ONE,hair)
	if cut in [2,4]:
		var sweep := oval(skull,Vector3(-.072,.168,.143),Vector3(.297,.112,.152),hair.lightened(.035))
		sweep.rotation.z = -.47 if cut==2 else .42
	elif cut==3:
		oval(skull,Vector3(.040,.137,-.216),Vector3(.188,.180,.159),hair)

	var leg_mesh := profile("trousers",[Vector4(-.414,.047,.056,0),Vector4(-.385,.076,.083,0),
		Vector4(-.19,.082,.097,0),Vector4(.01,.107,.103,0),Vector4(.058,.09,.087,0),Vector4(.069,.012,.012,0)])
	var shoe_mesh := profile("boot",[Vector4(-.46,.38,.4,.022),Vector4(-.39,.50,.49,.015),
		Vector4(-.07,.50,.50,.013),Vector4(.24,.373,.41,-.061),Vector4(.46,.269,.288,-.116),Vector4(.50,.05,.04,-.116)])
	var sleeve_mesh := profile("sleeve",[Vector4(-.262,.068,.068,.008),Vector4(-.194,.084,.084,.004),
		Vector4(-.063,.109,.105,0),Vector4(.065,.092,.089,0),Vector4(.119,.025,.029,0)])
	var palm := profile("hand",[Vector4(-.076,.022,.024,0),Vector4(-.056,.047,.044,.006),
		Vector4(.039,.057,.047,0),Vector4(.076,.043,.046,0),Vector4(.098,.014,.020,0)])
	for side in [-1.0,1.0]:
		var leg := joint(person,"LeftLeg" if side<0 else "RightLeg",Vector3(side*.125,.583,0))
		part(leg,leg_mesh,Vector3.ZERO,Vector3.ONE,trousers)
		trim(leg,Vector3(0,-.408,.021),Vector3(.164,.061,.167),trousers.lightened(.16))
		part(leg,shoe_mesh,Vector3(0,-.484,.059),Vector3(.25,.19,.34),Color("#453d40"))
		trim(leg,Vector3(0,-.550,.079),Vector3(.206,.037,.280),Color("#817064"))
		var arm := joint(person,"LeftArm" if side<0 else "RightArm",Vector3(side*.235*broad,1.025,0))
		var sleeve := part(arm,sleeve_mesh,Vector3(side*.057,-.05,0),Vector3.ONE,tint)
		sleeve.rotation.z = side*.217
		trim(arm,Vector3(side*.102,-.289,.005),Vector3(.151,.056,.146),coat)
		part(arm,palm,Vector3(side*.105,-.372,.016),Vector3.ONE,skin)
	if flavor in ["tom","ranger","police"]:
		var cap_tint: Color = {"tom":Color("#356069"),"ranger":Color("#687347"),"police":Color("#344766")}[flavor]
		oval(skull,Vector3(0,.244,-.007),Vector3(.468,.218,.411),cap_tint)
		oval(skull,Vector3(.015,.218,.153),Vector3(.488,.044,.325),cap_tint)
	elif flavor=="larry":
		oval(skull,Vector3(-.047,.268,-.012),Vector3(.503,.150,.400),Color("#593c3a")).rotation.z = -.14
	elif flavor=="ellis":
		oval(body,Vector3(.145,.999,.147),Vector3(.096,.087,.055),Color("#e4ae69"))
	if flavor=="ranger":
		oval(body,Vector3(0,.94,-.173),Vector3(.345,.375,.231),Color("#8b7655"))
		for x in [-.119,.119]:
			oval(body,Vector3(x,.94,.151),Vector3(.047,.34,.042),Color("#af9068"))
	bake_costume(body)
	bake_costume(skull,face)
	for limb in ["LeftLeg","RightLeg","LeftArm","RightArm"]:
		bake_costume(person.get_node(limb))
	set_personality(person,variant%POSTURES.size())

func set_personality(person: Node3D, temperament: int):
	var body := person.get_node_or_null("StoryCoat") as Node3D
	if body==null: return
	var role: String = person.get_meta("costume_role","")
	var style: int = ROLE_TEMPERAMENTS.get(role,temperament)
	var frame: Vector4 = POSTURES[style]
	person.set_meta("story_temperament",style)
	person.set_meta("arm_swing",ARM_SWING[style])
	body.scale = Vector3(frame.x,frame.z,frame.y)
	body.position.y = .583*(frame.w-frame.z)
	var skull := person.get_node("StoryHead") as Node3D
	skull.position.y = body.position.y+1.373*frame.z
	skull.position.z = [.014,.039,-.007,.026][style]
	skull.scale = FACE_SCALES[style]
	skull.rotation = Vector3([-.04,-.09,.07,.11][style],0,[.055,-.105,.072,-.038][style])
	var broad: float = person.get_meta("costume_width")
	for side in [-1.0,1.0]:
		var leg := person.get_node("LeftLeg" if side<0 else "RightLeg") as Node3D
		var arm := person.get_node("LeftArm" if side<0 else "RightArm") as Node3D
		leg.position.x = side*.125*frame.x
		leg.position.y = .583*frame.w
		leg.scale = Vector3(.69+frame.x*.31,frame.w,.82+frame.y*.18)
		arm.position.x = side*.235*broad*frame.x
		arm.position.y = body.position.y+1.025*frame.z
		arm.scale = Vector3(.72+frame.x*.28,frame.z,.82+frame.y*.18)
	var label_height := skull.position.y+.50*skull.scale.y
	for child in person.get_children():
		if child is Label3D and child.billboard==BaseMaterial3D.BILLBOARD_ENABLED:
			child.position.y = maxf(child.position.y,label_height)

func glasses(head: Node3D, gap: float):
	for side in [-1.0,1.0]:
		var x: float = side*gap
		var lens := PackedVector3Array([Vector3(x-.065,-.008,.199),Vector3(x-.060,.057,.199),
			Vector3(x+.056,.058,.199),Vector3(x+.061,-.009,.199),Vector3(x-.065,-.008,.199)])
		line(head,lens,INK,.013)
	oval(head,Vector3(0,.022,.211),Vector3(.058,.015,.018),INK)

func joint(parent: Node3D,node_name: String,at: Vector3) -> Node3D:
	var limb := Node3D.new()
	limb.name = node_name
	limb.position = at
	parent.add_child(limb)
	return limb

func bake_costume(parent: Node3D, keep: MeshInstance3D = null):
	if costume_material==null:
		costume_material = StandardMaterial3D.new()
		costume_material.vertex_color_use_as_albedo = true
		costume_material.roughness = .92
		costume_material.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	var model := SurfaceTool.new()
	model.begin(Mesh.PRIMITIVE_TRIANGLES)
	model.set_material(costume_material)
	for child in parent.get_children():
		if child==keep or not child is MeshInstance3D: continue
		var shape: Mesh = child.mesh
		var arrays := shape.surface_get_arrays(0)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var transform: Transform3D = child.transform
		var normal_matrix := transform.basis.inverse().transposed()
		model.set_color(child.material_override.albedo_color)
		for index in indices:
			model.set_normal((normal_matrix*normals[index]).normalized())
			model.add_vertex(transform*points[index])
		child.free()
	model.index()
	var result := MeshInstance3D.new()
	result.mesh = model.commit()
	result.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(result)
