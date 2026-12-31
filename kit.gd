extends "res://models.gd"

# Tiles keep instance bounds local for frustum and range culling. One draw
# per tile/mesh/shading tier, regardless of palette or number of repetitions.
const DISTANCES = [[0,94,58],[0,146,78],[0,214,112]]
const TILE = 88.0
var city = StaticBody3D.new()
var batches = {}
var shapes = {}
var surfaces = []
var prop_count = 0
var labels = []
var lamps = []
var fixtures = []
var ocean_mat = ShaderMaterial.new()

var pavement_mat = ShaderMaterial.new()
var fast_mat = ShaderMaterial.new()
var glass_mat = ShaderMaterial.new()
var shadow_mat = ShaderMaterial.new()
var geometry = []
var level = 1
var light_limit = 2
var crowns = []
var field
var dune_mat = ShaderMaterial.new()

# A single repeatable two-channel noise field feeds the water, sky and road.
func make_field():
	var rng = RandomNumberGenerator.new()
	rng.seed = 17501
	var data = PackedByteArray()
	data.resize(256*256*2)
	for i in data.size(): data[i] = rng.randi()&255
	var image = Image.create_from_data(256,256,false,Image.FORMAT_RG8,data)
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)

func prepare():
	field = make_field()
	pavement_mat.shader = preload("res://pavement.gdshader")
	pavement_mat.set_shader_parameter("field",field)
	dune_mat.shader = preload("res://dune.gdshader")
	dune_mat.set_shader_parameter("field",field)
	fast_mat.shader = preload("res://cheap.gdshader")
	glass_mat.shader = preload("res://buildings.gdshader")
	shadow_mat.shader = preload("res://contact.gdshader")
	var plane = PlaneMesh.new()
	plane.size = Vector2.ONE
	shapes["plane"] = plane
	shapes["pane"] = plane
	shapes["box"] = cube
	for key in ["column","cone","drum","cap"]:
		var m = CylinderMesh.new()
		m.radial_segments = 24 if key in ["drum","cap"] else 8
		m.rings = 0
		m.height = 1
		m.top_radius = .015 if key=="cone" else (.31 if key=="cap" else .5)
		m.bottom_radius = .5
		shapes[key] = m
	for glow in [false,true]:
		var mat = StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.vertex_color_is_srgb = true
		mat.roughness = .82
		if glow: mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		surfaces.append(mat)
	surfaces.append_array([pavement_mat,glass_mat,dune_mat])

func stamp(mesh,p,s,c,basis=Basis.IDENTITY,tier=0):
	var luminous = int(c.begins_with("#"))
	if c=="38384b": luminous = 2
	if c in ["d29e78","ae8070"]: luminous = 4
	if c in ["#fbc285","#7da4ce","#dda698","#598fb2","#ffc48b","#7197ba"]: luminous = 3
	# Painted strips, road surfaces and paving never expose their undersides.
	if mesh=="box" and s.y<=.095 and p.y<.095 and basis.y.y>.999:
		mesh = "plane"
		p.y += s.y*.5
	# Repeated glazing on towers only exposes the two exterior faces.
	if luminous==3 and (s.x>18. or s.z>18.):
		var along = s.x>s.z
		for side in [-1,1]:
			var offset = Vector3(side*s.x*.5,0,0) if along else Vector3(0,0,side*s.z*.5)
			var extent = Vector3(s.y,1,s.z) if along else Vector3(s.x,1,s.y)
			var rot = Basis(Vector3.BACK,-side*PI*.5) if along else Basis(Vector3.RIGHT,side*PI*.5)
			stamp("pane",p+offset,extent,c,rot,tier)
		return
	var key = [mesh, luminous, tier, floori(p.x/TILE), floori(p.z/TILE)]
	if not batches.has(key): batches[key] = []
	batches[key].append([Transform3D(basis * Basis.from_scale(s),p),Color(c)])

func box(p,s,c,r=Vector3.ZERO,tier=0):
	stamp("box",p,s,c,Basis.from_euler(r),tier)

func post(p,d,h,c,kind="column",tier=0):
	stamp(kind,p,Vector3(d,h,d),c,Basis.IDENTITY,tier)

func beam(a,b,w,c,tier=0,depth=0.):
	var axis = (b-a).normalized()
	var side = axis.cross(Vector3.UP)
	if side.length_squared()<.0001: side = Vector3.RIGHT
	side = side.normalized()
	var basis = Basis(side,side.cross(axis),-axis)
	stamp("box",(a+b)*.5,Vector3(w,depth if depth>0 else w,a.distance_to(b)),c,basis,tier)

func obstacle(p,s,c,rot=0.):
	box(p,s,c,Vector3(0,rot,0))
	solid(city,p,s).rotation.y = rot

func signboard(p,title,c,angle=0,scale_px=.028):
	var l = Label3D.new()
	l.text = title
	l.modulate = Color(c)
	l.font_size = 80
	l.pixel_size = scale_px
	l.outline_size = 8
	l.outline_modulate = Color(ink)
	l.position = p
	l.rotation.y = angle
	l.double_sided = false
	l.visibility_range_end = 165 if scale_px>.02 else 95
	l.visibility_range_end_margin = 7
	add_child(l)
	labels.append(l)

func bake():
	lamp_glow()
	crowns = [shapes["frond_low"],shapes["frond_mid"],shapes["leaf"]]
	for key in batches:
		var group = MultiMeshInstance3D.new()
		var mm = MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = shapes[key[0]]
		var data = batches[key]
		mm.instance_count = data.size()
		for i in data.size():
			mm.set_instance_transform(i,data[i][0])
			mm.set_instance_color(i,data[i][1])
		prop_count += data.size()
		group.multimesh = mm
		group.material_override = surfaces[key[1]]
		if key[0]=="leaf":
			group.material_override = surfaces[0].duplicate()
			group.material_override.cull_mode = BaseMaterial3D.CULL_DISABLED
		var cast = not key[1] and key[2]!=2 and key[0]!="plane"
		group.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		group.visibility_range_end_margin = 6
		geometry.append([group,key[1],key[2],group.material_override,cast])
		add_child(group)
	batches.clear()
	for i in 4:
		var light = OmniLight3D.new()
		light.omni_range = 12
		light.omni_attenuation = 1.6
		light.light_color = Color("ffdaac")
		light.light_energy = 2.9
		add_child(light)
		fixtures.append(light)

func set_detail(tier):
	level = tier
	light_limit = [0,2,4][tier]
	for item in geometry:
		var group = item[0]
		group.material_override = fast_mat if tier==0 and item[1]==0 and group.multimesh.mesh not in crowns else item[3]
		if group.multimesh.mesh in crowns: group.multimesh.mesh = crowns[tier]
		group.visibility_range_end = DISTANCES[tier][item[2]] if item[1]!=3 else [158.,202.,270.][tier]
		var cast = item[4] and (tier==2 or item[2]==0)
		group.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for sign in labels: sign.visibility_range_end = [72.,115.,165.][tier] if sign.pixel_size>.02 else [48.,70.,95.][tier]
	for mat in [ocean_mat,pavement_mat]: mat.set_shader_parameter("simple",tier==0)

func contact(body,w,d):
	var disk = MeshInstance3D.new()
	var plane = PlaneMesh.new()
	plane.size = Vector2(w,d)
	disk.mesh = plane
	disk.material_override = shadow_mat
	disk.position.y = .066
	disk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	disk.visibility_range_end = 64
	body.add_child(disk)
	return disk

# Reuse the closest unshadowed fixtures. Low uses only batched pools.
func street_lighting(p,night):
	var near = []
	if not light_limit or night<.01:
		for light in fixtures: light.visible = false
		return
	for lamp in lamps:
		if p.distance_squared_to(lamp)<900: near.append(lamp)
	near.sort_custom(func(a,b): return p.distance_squared_to(a)<p.distance_squared_to(b))
	for i in fixtures.size():
		var light = fixtures[i]
		light.visible = i<light_limit and i<near.size() and night>.01
		if light.visible:
			light.position = near[i]
			light.light_energy = night*3.3*(1.-smoothstep(14.,29.,p.distance_to(near[i])))

var halos = []
var glow_nodes = []
func lamp_glow():
	for face in [true,false]:
		var group = MultiMeshInstance3D.new()
		var mm = MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		var quad = QuadMesh.new()
		quad.size = Vector2.ONE*(5.3 if face else 17.)
		mm.mesh = quad
		mm.instance_count = lamps.size()
		var mat = ShaderMaterial.new()
		mat.shader = preload("res://gleam.gdshader")
		mat.set_shader_parameter("billboard",face)
		for i in lamps.size():
			var center = lamps[i] if face else Vector3(lamps[i].x,.054,lamps[i].z)
			mm.set_instance_transform(i,Transform3D(Basis.IDENTITY if face else Basis(Vector3.RIGHT,-PI*.5),center))
		group.multimesh = mm
		group.material_override = mat
		group.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(group)
		halos.append(mat)
		glow_nodes.append(group)
