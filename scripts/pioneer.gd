extends RefCounted

# Every moving segment is one indexed surface. Boots have their own joints so
# the soles remain on the ground through the supporting half of each stride.
const CLOTH = ["bc542f","368080","e2ae42","517ba5","909b64","b44242","966ca1","ac966e"]
const SKINS = ["8c543c","cf8b68","774732","d7a27c","af7155","643e33"]
const HAIR = ["251e1b","473226","412d23","ad8250","272427","63534a"]
const THIGH = .411
const SHIN = .393
const SOLE = .097
const HIP = .886
const DARK = Color("222b32")
const RUBBER = Color("161f27")
const STRAP = Color("493c33")
const IVORY = Color("e6e2d4")
const METAL = Color("748591")
const LIGHT = Color("85e4e6")

var skeleton: Node3D
var pelvis: Node3D
var torso: MeshInstance3D
var head: MeshInstance3D
var limbs = []
var phase = 0.0
var earth = false
var suit: Color
var panels: Color
var fabric: StandardMaterial3D
var primitives = {}
var vertices = PackedVector3Array()
var normals = PackedVector3Array()
var colors = PackedColorArray()
var triangles = PackedInt32Array()

func create(_g,parent:Node3D,chapter:int,id:int):
	earth = chapter==1
	var index = absi(id+chapter*5)
	phase = fmod(2.4*index,TAU)
	suit = Color(CLOTH[index%CLOTH.size()])
	panels = suit.darkened(.41) if earth else IVORY.lerp(suit,.20)
	fabric = StandardMaterial3D.new()
	fabric.vertex_color_use_as_albedo = true
	fabric.vertex_color_is_srgb = true
	fabric.roughness = .73
	var capsule = SphereMesh.new()
	capsule.radial_segments = 8
	capsule.rings = 4
	var cylinder = CylinderMesh.new()
	cylinder.height = 1.0
	cylinder.radial_segments = 8
	cylinder.rings = 0
	primitives = {"round":capsule.surface_get_arrays(0),"tube":cylinder.surface_get_arrays(0),"box":BoxMesh.new().surface_get_arrays(0)}
	skeleton = Node3D.new()
	parent.add_child(skeleton)
	skeleton.scale = Vector3.ONE*(.93+.027*(index%6))
	pelvis = Node3D.new()
	skeleton.add_child(pelvis)
	pelvis.position.y = HIP
	build_coat()
	if earth:
		build_face(index)
	else:
		build_helmet()
	for side in [-1,1]:
		build_side(side)
	primitives.clear()
	pose(0.0,false)
	return self

# Primitive positions use metres relative to the segment pivot. Bake non-uniform
# scale into both vertices and inverse-transposed normals before joining.
func part(kind:String,p:Vector3,size:Vector3,col:Color,angles=Vector3.ZERO):
	var data: Array = primitives[kind]
	var base = vertices.size()
	var basis = Basis.from_euler(angles)*Basis.from_scale(size)
	var normal_basis = basis.inverse().transposed()
	var src: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
	var src_normals: PackedVector3Array = data[Mesh.ARRAY_NORMAL]
	vertices.append_array(Transform3D(basis,p)*src)
	for n in src_normals:
		normals.append((normal_basis*n).normalized())
		colors.append(col)
	for k in data[Mesh.ARRAY_INDEX]: triangles.append(base+k)

func segment(parent,p,material=null):
	var arrays = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = triangles
	var mesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var node = MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material if material else fabric
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	node.position = p
	vertices = PackedVector3Array()
	normals = PackedVector3Array()
	colors = PackedColorArray()
	triangles = PackedInt32Array()
	return node

func build_coat():
	part("round",Vector3(0,.026,0),Vector3(.358,.268,.258),DARK)
	part("tube",Vector3(0,.244,0),Vector3(.349,.356,.249),suit)
	part("round",Vector3(0,.395,0),Vector3(.453,.336,.292),suit)
	part("tube",Vector3(0,.096,0),Vector3(.385,.069,.28),STRAP if earth else DARK)
	part("box",Vector3(0,.097,.14),Vector3(.087,.054,.021),METAL)
	part("tube",Vector3(0,.527,0),Vector3(.273,.088,.236),panels)
	# Zip, chest harness, instrument and shoulder straps.
	part("box",Vector3(0,.305,.137),Vector3(.016,.338,.013),DARK)
	for s in [-1,1]:
		part("box",Vector3(s*.121,.337,.11),Vector3(.042,.396,.063),STRAP if earth else DARK,Vector3(.02,0,-s*.145))
		part("box",Vector3(s*.117,.347,.147),Vector3(.051,.031,.011),METAL)
		part("box",Vector3(s*.166,.106,.064),Vector3(.085,.108,.103),panels)
		part("box",Vector3(s*.169,.129,.117),Vector3(.079,.026,.008),DARK)
		part("round",Vector3(s*.184,.45,0),Vector3(.142,.15,.224),panels)
	part("box",Vector3(.042,.423,.153),Vector3(.083,.068,.025),DARK)
	part("box",Vector3(.042,.431,.167),Vector3(.067,.029,.006),LIGHT)
	# Rucksack or redundant independent breathing tanks.
	part("box",Vector3(0,.341,-.166),Vector3(.291,.399,.148),STRAP if earth else METAL)
	if earth:
		part("round",Vector3(0,.488,-.197),Vector3(.345,.144,.158),suit)
		part("box",Vector3(0,.31,-.243),Vector3(.226,.174,.075),panels)
		for s in [-1,1]:
			part("box",Vector3(s*.097,.35,-.282),Vector3(.029,.31,.017),STRAP)
		part("tube",Vector3(0,.548,0),Vector3(.304,.078,.273),suit.lightened(.18))
	else:
		for s in [-1,1]:
			var center = Vector3(s*.082,.353,-.244)
			part("tube",center,Vector3(.139,.32,.139),IVORY)
			for k in [-1,1]:
				part("round",center+Vector3.UP*.157*k,Vector3(.139,.11,.139),METAL)
				part("tube",center+Vector3.UP*.095*k,Vector3(.149,.047,.149),DARK)
			part("tube",center+Vector3.UP*.215,Vector3(.069,.051,.069),suit)
	if earth: torso = segment(pelvis,Vector3.ZERO)

func build_face(index):
	var skin = Color(SKINS[index%SKINS.size()])
	var hair = Color(HAIR[(index*5+1)%HAIR.size()])
	part("tube",Vector3(0,.045,0),Vector3(.105,.12,.11),skin)
	part("round",Vector3(0,.174,.009),Vector3(.183,.247,.202),skin)
	part("round",Vector3(0,.128,.045),Vector3(.148,.141,.129),skin)
	part("round",Vector3(0,.169,.103),Vector3(.034,.052,.044),skin.darkened(.06))
	for s in [-1,1]:
		part("round",Vector3(.087*s,.165,.003),Vector3(.034,.056,.038),skin)
		part("box",Vector3(.036*s,.191,.103),Vector3(.033,.012,.008),RUBBER)
		part("box",Vector3(.037*s,.209,.099),Vector3(.044,.009,.009),hair,Vector3(0,0,.09*s))
	part("box",Vector3(0,.119,.108),Vector3(.054,.008,.006),skin.darkened(.52))
	part("round",Vector3(0,.251,-.008),Vector3(.205,.154,.236),hair)
	part("round",Vector3(0,.192,-.057),Vector3(.192,.184,.131),hair)
	if index%3==0:
		part("round",Vector3(0,.237,-.13),Vector3(.115,.101,.109),hair)
	elif index%3==1:
		part("round",Vector3(0,.11,.053),Vector3(.149,.103,.119),hair)
	else:
		part("round",Vector3(.014,.271,.039),Vector3(.194,.134,.192),hair)
	head = segment(torso,Vector3(0,.529,0))

func build_helmet():
	# Shell, seals and helmet lamps share the coat surface. Only the curved
	# mirrored visor needs a separate glossy material.
	var center = Vector3(0,.713,0)
	part("round",center,Vector3(.338,.359,.326),IVORY)
	part("round",center+Vector3(0,0,.071),Vector3(.328,.264,.253),RUBBER)
	part("tube",Vector3(0,.571,0),Vector3(.31,.059,.303),DARK)
	part("tube",Vector3(0,.58,0),Vector3(.32,.021,.31),METAL)
	for s in [-1,1]:
		part("tube",center+Vector3(s*.163,0,0),Vector3(.143,.056,.139),panels,Vector3(0,0,PI*.5))
		part("box",center+Vector3(s*.12,.099,.083),Vector3(.054,.04,.05),METAL)
		part("box",center+Vector3(s*.12,.10,.111),Vector3(.036,.024,.01),LIGHT)
	part("box",center+Vector3(0,-.116,.114),Vector3(.123,.044,.058),METAL)
	part("box",center+Vector3(0,.124,.091),Vector3(.243,.033,.075),suit)
	torso = segment(pelvis,Vector3.ZERO)
	part("round",Vector3(.0,.713,.082),Vector3(.311,.232,.264),Color.WHITE)
	var glass = StandardMaterial3D.new()
	glass.albedo_color = Color("174964")
	glass.metallic = .72
	glass.roughness = .095
	glass.clearcoat_enabled = true
	glass.clearcoat = .84
	segment(torso,Vector3.ZERO,glass)

func build_side(s):
	var boot_color = STRAP if earth else DARK
	part("round",Vector3(0,-.158,0),Vector3(.169,.422,.191),panels)
	part("tube",Vector3(0,-.27,0),Vector3(.139,.218,.153),panels)
	part("box",Vector3(.068*s,-.183,0),Vector3(.063,.145,.139),suit)
	part("tube",Vector3(0,-.274,0),Vector3(.15,.037,.164),boot_color)
	var thigh = segment(pelvis,Vector3(s*.09,0,0))
	part("round",Vector3(0,0,0),Vector3(.149,.144,.159),DARK)
	part("round",Vector3(0,-.152,-.007),Vector3(.153,.366,.172),panels)
	part("box",Vector3(0,-.016,.079),Vector3(.117,.112,.049),suit)
	part("tube",Vector3(0,-.306,0),Vector3(.141,.20,.153),boot_color)
	part("tube",Vector3(0,-.246,0),Vector3(.149,.032,.162),METAL)
	var shin = segment(thigh,Vector3.DOWN*THIGH)
	part("round",Vector3(0,-.023,.043),Vector3(.16,.143,.286),boot_color)
	part("box",Vector3(0,-.074,.042),Vector3(.149,.046,.273),RUBBER)
	part("box",Vector3(0,-.024,.143),Vector3(.133,.066,.081),DARK)
	for j in range(2):
		part("box",Vector3(0,.033-j*.017,.066+j*.025),Vector3(.102,.013,.024),panels)
	var boot = segment(shin,Vector3.DOWN*SHIN)
	part("round",Vector3(0,-.117,0),Vector3(.151,.344,.169),suit)
	part("tube",Vector3(0,-.186,0),Vector3(.144,.046,.157),panels)
	part("tube",Vector3(0,-.253,0),Vector3(.118,.114,.122),suit)
	var arm = segment(torso,Vector3(s*.222,.456,0))
	part("round",Vector3.ZERO,Vector3(.125,.134,.143),DARK)
	part("round",Vector3(0,-.117,0),Vector3(.123,.266,.143),panels)
	part("tube",Vector3(0,-.212,0),Vector3(.117,.063,.124),DARK)
	part("round",Vector3(0,-.286,.012),Vector3(.105,.154,.128),boot_color)
	part("round",Vector3(-s*.041,-.284,.062),Vector3(.04,.087,.045),RUBBER)
	if s<0: part("box",Vector3(-.059,-.182,0),Vector3(.021,.051,.068),LIGHT)
	var forearm = segment(arm,Vector3.DOWN*.294)
	limbs.append([thigh,shin,boot,arm,forearm,s])

var gesture = 0.0
var last_job = ""

func pose(t:float,moving:bool,job="watch",travel=-1.,dt=.05):
	if not is_instance_valid(pelvis): return
	var time = t+phase
	var stride = (t*6.15 if travel<0. else travel)+phase
	if job!=last_job: gesture=0.
	last_job=job
	gesture=move_toward(gesture,1.,dt*3.2)
	var breathing = sin(time*2.35)
	var sway = sin(stride)
	var y = HIP-(.016+.019*sway*sway if moving else .002*breathing)
	if job=="repair": y-=.24*gesture
	pelvis.position = Vector3(.021*sway if moving else .007*sin(time),y,0)
	torso.rotation = Vector3(.077 if moving else .01*breathing,.11*sway if moving else .04*sin(time*.8),-.028*sway if moving else -.012*sin(time))
	if earth:
		head.rotation = Vector3(.03*breathing,-.086*sway if moving else .38*sin(.91*time),0)
	else:
		if not moving: torso.rotation.y += .085*sin(time)
	for limb in limbs:
		var s: float = limb[5]
		var advance = .226*sway*s if moving else .038*s
		var lift = maxf(0.,cos(stride)*s) if moving else 0.0
		var drop = y-SOLE-.09*lift
		var reach = clampf(Vector2(drop,advance).length(),.07,THIGH+SHIN)
		var knee = acos(clampf((reach*reach-THIGH*THIGH-SHIN*SHIN)/(2*THIGH*SHIN),-1,1))
		var thigh = -atan2(advance,drop)-atan2(SHIN*sin(knee),THIGH+SHIN*cos(knee))
		limb[0].rotation.x = thigh
		limb[1].rotation.x = knee
		limb[2].rotation.x = -knee-thigh+.11*lift
		limb[3].rotation = Vector3(.46*sway*s if moving else .06*breathing,0,s*.105)
		limb[4].rotation.x = -.35-.19*lift if moving else -.22-.04*breathing
		# The hand gestures use the same articulated shoulders and elbows as walking.
		match job:
			"wave":
				if s>0:
					limb[3].rotation.z+=gesture*(2.18+.21*sin(time*8.))
					limb[4].rotation.x-=gesture*(.55+.24*cos(time*8.))
			"talk":
				var beat=sin(time*4.+s)
				limb[3].rotation.x-=gesture*(.42+.2*beat)
				limb[4].rotation.x-=gesture*(.75+.3*beat)
			"repair":
				limb[3].rotation.x-=gesture*(.96+.19*s*sin(time*7.))
				limb[4].rotation.x-=.48*gesture
			"survey":
				if s<0:
					limb[3].rotation.x-=gesture*1.15
					limb[4].rotation.x-=gesture*1.52
			"flee":
				limb[4].rotation.x-=.61*gesture
	if job=="repair": torso.rotation.x+=gesture*.71
	elif job=="flee": torso.rotation.x+=gesture*.21
	elif job=="survey": torso.rotation.y+=gesture*.46*sin(time*1.35)
	elif job=="talk" and earth: head.rotation.x+=.10*sin(time*4.4)
