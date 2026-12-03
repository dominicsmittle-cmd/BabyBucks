extends RefCounted

const SKIN := [Color("#efbc91"),Color("#bc805b"),Color("#805139"),Color("#d89d79")]
const HAIR := [Color("#49352c"),Color("#a26139"),Color("#292628"),Color("#8e8d84")]
const FABRIC := [Color("#445360"),Color("#6c5144"),Color("#515b48"),Color("#41424e")]
const INK := Color("#352a30")
const IVORY := Color("#e5d5b8")

var shapes := {}
var paints := {}
var box := BoxMesh.new()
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

func build(person: Node3D, tint: Color, skin_roll: int, hair_roll: int, flavor: String, player: bool) -> Dictionary:
	var variant := posmod(hair_roll/4,12)
	var skin: Color = SKIN[skin_roll%SKIN.size()]
	var hair: Color = HAIR[hair_roll%HAIR.size()]
	var trousers: Color = FABRIC[posmod(skin_roll/4,FABRIC.size())]
	if flavor=="police": trousers = Color("#303c50")
	if flavor=="ranger": trousers = Color("#605742")
	var accent: Color = [Color("#e4b96e"),Color("#9ec7bb"),Color("#d7a58b"),Color("#e0d4b9")][variant%4]
	var wardrobe := variant%6
	if player: wardrobe = 0
	if flavor=="larry": wardrobe = 4
	if flavor=="police": wardrobe = 0
	if flavor=="ranger": wardrobe = 2
	if flavor=="tom" or flavor=="worker": wardrobe = 1
	var coat := tint.darkened(.12)
	var broad: float = 1.0 if player else [.93,1.01,1.12,1.04][variant%4]
	var editable := [[],[],[],[],[]]
	var collars: Array[MeshInstance3D] = []
	person.set_meta("no_character_shadow",true)
	person.set_meta("skin",skin)
	person.set_meta("wardrobe_style",flavor if not flavor.is_empty() else "resident_%d" % variant)

	var length := -.391 if wardrobe==3 else (-.337 if wardrobe==4 else -.28)
	var hem := .263 if wardrobe==3 else (.229 if wardrobe==4 else .204)
	var chest := profile("jacket%d" % wardrobe,[Vector4(length-.02,.04,.06,0),Vector4(length,hem,.13,0),Vector4(-.12,.183,.142,0),
		Vector4(.13,.248,.137,0),Vector4(.242,.217,.115,0),Vector4(.291,.091,.083,0),Vector4(.297,.015,.021,0)])
	var shirt := part(person,chest,Vector3(0,.865,0),Vector3(broad,1,1),tint,player)
	editable[0].append(shirt)
	trim(person,Vector3(0,.865+length+.027,.137),Vector3(hem*2.0*broad,.033,.038),coat)
	if wardrobe==5:
		for y in [.75,.84,.93]:
			trim(person,Vector3(0,y,.143),Vector3(.333*broad,.049,.032),accent.darkened(.25))
	elif wardrobe==3:
		var hood := profile("rolled hood",[Vector4(-.071,.077,.06,0),Vector4(-.052,.15,.09,0),Vector4(.072,.161,.072,-.012),Vector4(.10,.091,.045,-.025)])
		part(person,hood,Vector3(0,1.144,-.12),Vector3.ONE,coat)
		for x in [-.041,.041]:
			trim(person,Vector3(x,.95,.156),Vector3(.017,.22,.023),accent)
	else:
		trim(person,Vector3(0,.868,.148),Vector3(.025,.36,.027),coat)
		for side in [-1.0,1.0]:
			var lapel := trim(person,Vector3(side*.062,1.06,.137),Vector3(.068,.135,.034),accent.darkened(.10 if wardrobe==4 else .32))
			lapel.rotation.z = side*.39
			trim(person,Vector3(side*.103,.80,.144),Vector3(.087,.032,.026),coat.lightened(.08))
	if flavor in ["tom","worker"]:
		trim(person,Vector3(0,.863,.167),Vector3(.31,.29,.035),Color("#876653"))
		trim(person,Vector3(0,.83,.190),Vector3(.165,.064,.029),Color("#ac8867"))
	elif flavor in ["police","ranger","ellis"]:
		trim(person,Vector3(.135,.98,.139),Vector3(.086,.09,.046),accent)
	elif flavor=="larry":
		trim(person,Vector3(0,.96,.154),Vector3(.045,.215,.03),Color("#b74c49"))
	elif variant%5==3 and wardrobe!=3:
		var tie := trim(person,Vector3(0,1.01,.151),Vector3(.100,.042,.035),accent)
		tie.rotation.z = -.11
	elif variant%5==1:
		trim(person,Vector3(.147,.96,.146),Vector3(.105,.023,.034),accent)
		trim(person,Vector3(.147,.88,.146),Vector3(.096,.023,.034),accent)
	elif variant%5==2:
		var strap := trim(person,Vector3(.123,.88,.163),Vector3(.056,.46,.022),accent.darkened(.40))
		strap.rotation.z = -.32
		trim(person,Vector3(.229,.67,.121),Vector3(.141,.20,.14),accent.darkened(.26))

	var jaw := profile("head",[Vector4(-.24,.018,.031,.022),Vector4(-.209,.132,.128,.024),Vector4(-.105,.212,.181,.012),
		Vector4(.031,.235,.199,0),Vector4(.135,.218,.178,-.013),Vector4(.206,.155,.137,-.018),Vector4(.232,.025,.028,-.021)])
	var head_width: float = [.94,1.05,1.12,1.0][variant%4] if not player else 1.0
	var face := part(person,jaw,Vector3(0,1.385,0),Vector3(head_width,1,1),skin,true)
	person.set_meta("head",face)
	editable[2].append(face)
	var ear_shape := profile("ear",[Vector4(-.058,.013,.017,0),Vector4(-.035,.037,.040,0),
		Vector4(.034,.039,.038,0),Vector4(.060,.011,.014,0)])
	for side in [-1.0,1.0]:
		var ear := part(person,ear_shape,Vector3(side*.217*head_width,1.367,-.002),Vector3.ONE,skin,player)
		editable[2].append(ear)
		var eye_x: float = side*.079*head_width
		trim(person,Vector3(eye_x,1.431,.182),Vector3(.069,.054,.022),Color("#f6e9dc"))
		var iris := part(person,box,Vector3(eye_x+side*.003,1.429,.196),Vector3(.037,.046,.022),Color("#493534"),player)
		editable[3].append(iris)
		trim(person,Vector3(eye_x-.010,1.441,.210),Vector3(.012,.012,.013),Color("#fbf1dd"))
		var brow := trim(person,Vector3(eye_x,1.488,.178),Vector3(.078,.025,.021),hair.darkened(.27))
		brow.rotation.z = side*(.09 if variant%3==0 else -.16)
	var nose := profile("nose",[Vector4(-.040,.018,.028,0),Vector4(-.023,.035,.043,.003),Vector4(.029,.024,.019,0),Vector4(.056,.008,.009,0)])
	editable[2].append(part(person,nose,Vector3(0,1.370,.183),Vector3.ONE,skin,player))
	var mouth := trim(person,Vector3(0,1.300,.183),Vector3(.072 if variant%3==0 else .091,.016,.019),Color("#804c4b"))
	mouth.rotation.z = .12 if variant%3==0 else -.08
	if flavor=="larry" or not player and variant==3:
		trim(person,Vector3(0,1.330,.211),Vector3(.123,.020,.025),hair)
	if flavor=="ellis" or not player and variant in [2,8]:
		glasses(person,head_width)

	var cut := variant%5
	if player: cut = 2
	if flavor in ["police","ranger"]: cut = 0
	if flavor=="larry": cut = 1
	if flavor=="ellis": cut = 2
	if flavor=="tom": cut = 4
	var hairline := -.175 if cut==3 else (-.116 if cut==1 else -.015)
	var crown := profile("hair%d" % cut,[Vector4(hairline,.193,.171,-.055),Vector4(.049,.226,.193,-.040),
		Vector4(.145,.186 if cut==1 else .21,.174,-.025),Vector4(.165 if cut==0 else .266,.098 if cut!=1 else .141,.122,-.017),Vector4(.191 if cut==0 else .276,.013,.018,-.009)])
	editable[1].append(part(person,crown,Vector3(0,1.425,0),Vector3(head_width,1,1),hair,player))
	if cut in [2,4]:
		var fringe := profile("fringe",[Vector4(-.065,.014,.015,.003),Vector4(-.034,.061,.040,.012),
			Vector4(.025,.101,.056,0),Vector4(.075,.083,.047,-.016),Vector4(.107,.014,.009,-.04)])
		var lock: MeshInstance3D = part(person,fringe,Vector3(-.053,1.55,.116),Vector3(1.27,1,.92),hair.lightened(.15),player)
		lock.rotation.z = -.53 if cut==2 else .41
		editable[1].append(lock)
	elif cut==3:
		var bundle := profile("bun",[Vector4(-.085,.012,.023,0),Vector4(-.065,.095,.076,0),
			Vector4(.051,.087,.084,0),Vector4(.088,.019,.020,0)])
		part(person,bundle,Vector3(0,1.507,-.231),Vector3.ONE,hair)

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
		editable[4].append(part(leg,shoe_mesh,Vector3(0,-.484,.059),Vector3(.25,.19,.34),Color("#453d40"),player))
		trim(leg,Vector3(0,-.550,.079),Vector3(.206,.037,.280),Color("#817064"))
		if player:
			collars.append(trim(leg,Vector3(0,-.417,.018),Vector3(.21,.085,.19),Color("#ac5350")))
		var arm := joint(person,"LeftArm" if side<0 else "RightArm",Vector3(side*.235*broad,1.025,0))
		var sleeve := part(arm,sleeve_mesh,Vector3(side*.057,-.05,0),Vector3.ONE,tint,player)
		sleeve.rotation.z = side*.217
		editable[0].append(sleeve)
		trim(arm,Vector3(side*.102,-.289,.005),Vector3(.151,.056,.146),coat)
		editable[2].append(part(arm,palm,Vector3(side*.105,-.372,.016),Vector3.ONE,skin,player))
	if flavor=="tom":
		var cap := profile("work cap",[Vector4(-.006,.223,.17,0),Vector4(.069,.222,.172,0),Vector4(.128,.125,.10,-.024),Vector4(.141,.010,.014,0)])
		part(person,cap,Vector3(0,1.611,-.013),Vector3.ONE,Color("#356069"))
		var visor := trim(person,Vector3(0,1.622,.178),Vector3(.47,.042,.29),Color("#356069"))
		visor.rotation.x = .17
	elif flavor=="ranger":
		trim(person,Vector3(0,.94,-.173),Vector3(.325,.355,.202),Color("#8b7655"))
		for x in [-.119,.119]:
			trim(person,Vector3(x,.94,.151),Vector3(.047,.34,.027),Color("#af9068"))
	if not player:
		bake_costume(person,face)
		for limb in ["LeftLeg","RightLeg","LeftArm","RightArm"]:
			bake_costume(person.get_node(limb))
		return {}
	return {"parts":editable,"collars":collars}

func glasses(person: Node3D,width: float):
	for side in [-1.0,1.0]:
		var x: float = side*.08*width
		for y in [1.399,1.469]:
			trim(person,Vector3(x,y,.221),Vector3(.127,.017,.019),INK)
		for wing in [-.054,.054]:
			trim(person,Vector3(x+wing,1.435,.221),Vector3(.019,.065,.019),INK)
	trim(person,Vector3(0,1.441,.222),Vector3(.041,.018,.02),INK)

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
