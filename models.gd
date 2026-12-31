extends Node3D

var mats = {}
var cube = BoxMesh.new()
var ink = "181830"
var ice = "#53fffa"
var rose = "#ff386b"

func paint(c):
	if not mats.has(c):
		var m = StandardMaterial3D.new()
		m.albedo_color = Color(c)
		if c.begins_with("#"):
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mats[c] = m
	return mats[c]

func part(parent,p,s,c,mesh=cube):
	var n = MeshInstance3D.new()
	n.mesh = mesh
	n.material_override = paint(c)
	parent.add_child(n)
	n.position = p
	n.scale = s
	return n

func solid(parent,p,s):
	var n = CollisionShape3D.new()
	n.shape = BoxShape3D.new()
	n.shape.size = s
	parent.add_child(n)
	n.position = p
	return n

func person(parent,c):
	var model = Node3D.new()
	parent.add_child(model)
	for side in [-1,1]:
		var leg = Node3D.new()
		model.add_child(leg)
		leg.position = Vector3(.145*side,.86,0)
		part(leg,Vector3(0,-.38,0),Vector3(.24,.8,.26),ink)
		part(leg,Vector3(0,-.77,-.05),Vector3(.25,.17,.4),"eee5fb")
	for side in [-1,1]:
		var arm = Node3D.new()
		model.add_child(arm)
		arm.position = Vector3(side*.36,1.43,0)
		part(arm,Vector3(0,-.23,0),Vector3(.18,.56,.25),c)
		part(arm,Vector3(0,-.58,0),Vector3(.145,.19,.18),"ba6852")
	part(model,Vector3(0,1.17,0),Vector3(.57,.68,.37),c)
	part(model,Vector3(0,1.68,0),Vector3(.37,.41,.36),"be7155")
	part(model,Vector3(0,1.85,.035),Vector3(.42,.22,.42),ink)
	part(model,Vector3(0,1.45,.14),Vector3(.49,.21,.28),"302044")
	for i in 3:
		part(model,Vector3(0,1.28-i*.075,.19),Vector3(.31-i*.08,.038,.02),ice)
	for i in 4: combine(model.get_child(i),"leg" if i<2 else "sleeve"+c)
	combine(model,"body"+c)
	return model

func stride(model,t):
	for i in 4:
		model.get_child(i).rotation.x = t * [1,-1,-.8,.8][i]

func coupe(parent,c,patrol=false):
	var body = CharacterBody3D.new()
	body.motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	parent.add_child(body)
	solid(body,Vector3(0,.76,0),Vector3(2,1.35,4.36))
	part(body,Vector3(0,.43,0),Vector3(2.02,.24,4.35),ink)
	part(body,Vector3(0,.71,0),Vector3(2.04,.43,4.42),c)
	part(body,Vector3(0,1.12,.23),Vector3(1.76,.59,1.88),"192746")
	part(body,Vector3(0,1.14,-.83),Vector3(1.74,.10,.89),"284468").rotation.x = -.69
	part(body,Vector3(0,1.13,1.27),Vector3(1.74,.12,.88),"233560").rotation.x = .69
	part(body,Vector3(0,1.44,.22),Vector3(1.83,.1,1.65),c)
	part(body,Vector3(0,.7,2.22),Vector3(1.92,.29,.05),ink)
	part(body,Vector3(0,.42,2.185),Vector3(.42,.15,.04),"#ffdc80")
	var tire = CylinderMesh.new()
	tire.radial_segments = 16
	tire.rings = 0
	tire.height = 1
	for a in [-1,1]:
		for b in [-1,1]:
			part(body,Vector3(a*.96,.38,b*1.4),Vector3(.75,.24,.75),"100f22",tire).rotation.z = PI/2
			part(body,Vector3(a*1.09,.38,b*1.4),Vector3(.44,.03,.44),"92a6bb",tire).rotation.z = PI/2
		part(body,Vector3(a*.61,.76,-2.22),Vector3(.69,.13,.04),"#fffac1")
		part(body,Vector3(a*.65,.72,2.25),Vector3(.59,.115,.03),rose)
		part(body,Vector3(a*.69,.98,1.92),Vector3(.09,.2,.11),ink)
		part(body,Vector3(a*1.05,1,-.63),Vector3(.26,.14,.24),c)
	part(body,Vector3(0,1.08,1.92),Vector3(2.13,.075,.28),ink)
	if patrol:
		# Navy doors and hood, with a luminous wave stripe on each side.
		part(body,Vector3(0,.943,-1.64),Vector3(1.91,.038,1.04),"172442")
		part(body,Vector3(0,1.482,.17),Vector3(1.88,.065,1.69),"172442")
		for a in [-1,1]:
			part(body,Vector3(a*1.027,.712,0),Vector3(.042,.43,2.11),"172442")
			part(body,Vector3(a*1.052,.6,0),Vector3(.023,.049,1.99),"#59dafa")
			for k in 3:
				part(body,Vector3(a*1.062,.758,.17*k-.17),Vector3(.025,.18,.077),"#fcebb6").rotation.x = .46
	combine(body,"coupe"+c+("patrol" if patrol else ""))
	if patrol:
		for a in [-1,1]:
			part(body,Vector3(a*.34,1.58,0),Vector3(.66,.19,.36),rose if a<0 else "#407aff")
	return body

# Bake rigid model parts into indexed surfaces once per paint scheme.
# The animated joints, collision bodies and police flashers stay independent.
var combined = {}
func combine(parent,style):
	var pieces = []
	for child in parent.get_children():
		if child is MeshInstance3D: pieces.append(child)
	if not combined.has(style):
		var mesh = ArrayMesh.new()
		for glow in [false,true]:
			var points = PackedVector3Array()
			var normals = PackedVector3Array()
			var colors = PackedColorArray()
			var ids = PackedInt32Array()
			for part_node in pieces:
				var mat = part_node.material_override
				if (mat.shading_mode==BaseMaterial3D.SHADING_MODE_UNSHADED)!=glow: continue
				var data = part_node.mesh.surface_get_arrays(0)
				var start = points.size()
				var transform = part_node.transform
				var rot = transform.basis.inverse().transposed()
				for v in data[Mesh.ARRAY_VERTEX]:
					points.push_back(transform*v)
					colors.push_back(mat.albedo_color)
				for n in data[Mesh.ARRAY_NORMAL]:
					normals.push_back((rot*n).normalized())
				for j in data[Mesh.ARRAY_INDEX]: ids.push_back(start+j)
			if ids.is_empty(): continue
			var buffers = []
			buffers.resize(Mesh.ARRAY_MAX)
			buffers[Mesh.ARRAY_VERTEX] = points
			buffers[Mesh.ARRAY_NORMAL] = normals
			buffers[Mesh.ARRAY_COLOR] = colors
			buffers[Mesh.ARRAY_INDEX] = ids
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,buffers)
			var mat = StandardMaterial3D.new()
			mat.vertex_color_use_as_albedo = true
			mat.vertex_color_is_srgb = true
			if glow: mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mesh.surface_set_material(mesh.get_surface_count()-1,mat)
		combined[style] = mesh
	for node in pieces: node.free()
	var visual = MeshInstance3D.new()
	visual.mesh = combined[style]
	parent.add_child(visual)
const Vehicle = preload("res://chassis.gd")

func player_car(parent,c,kind):
	var car = Vehicle.new()
	car.kind = kind
	car.motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	parent.add_child(car)
	var length = Vehicle.LENGTH[kind]
	var width = Vehicle.WIDTH[kind]
	var h = [1.43,1.63,1.84][kind]
	solid(car,Vector3(0,(h+.13)*.5,0),Vector3(width,h-.13,length))
	car.add_child(car.shell)
	var shell = car.shell
	var nose = length*.5
	var waist = [.72,.78,.94][kind]
	part(shell,Vector3(0,waist-.26,0),Vector3(width-.018,.26,length-.018),ink)
	part(shell,Vector3(0,waist,0),Vector3(width,.44,length),c)
	var glass = "192842"
	if kind==0:
		# Vela — wedge nose, raked glass and a raised rear wing.
		for s in [-1,1]:
			part(shell,Vector3(.77*s,.35,2.22),Vector3(.34,.129,.13),"72778b")
			part(shell,Vector3(.77*s,.35,2.291),Vector3(.25,.074,.024),"0e1325")
			for j in 3:
				part(shell,Vector3(s*(.32+j*.107),.34,2.214),Vector3(.033,.13,.12),"25344b")
			part(shell,Vector3(s*.096,.79,2.25),Vector3(.205,.041,.02),"#c7ebe5").rotation.z = .38*s
		part(shell,Vector3(0,1.14,.14),Vector3(1.76,.48,1.67),glass)
		part(shell,Vector3(0,1.145,-.93),Vector3(1.75,.09,.88),"335473").rotation.x = -.59
		part(shell,Vector3(0,1.16,1.22),Vector3(1.75,.11,1.01),glass).rotation.x = .52
		part(shell,Vector3(0,1.414,.14),Vector3(1.82,.095,1.59),c)
		for i in 4:
			part(shell,Vector3(0,1.32-i*.083,.98+i*.15),Vector3(1.68,.05,.1),ink)
		for s in [-1,1]:
			part(shell,Vector3(s*.74,1.04,1.96),Vector3(.09,.27,.14),ink)
			part(shell,Vector3(s*.86,1.17,1.23),Vector3(.13,.13,1.05),c).rotation.x = .52
		part(shell,Vector3(0,1.18,1.96),Vector3(2.15,.085,.33),ink)
	elif kind==1:
		# Pico — short wheelbase, contrasting roof, rally lamps and twin stripes.
		part(shell,Vector3(0,1.25,.45),Vector3(1.69,.67,2.35),glass)
		part(shell,Vector3(0,1.25,-.91),Vector3(1.7,.12,.92),"314765").rotation.x = -.78
		part(shell,Vector3(0,1.625,.5),Vector3(1.77,.13,2.32),"fff1ca")
		part(shell,Vector3(0,1.6,1.72),Vector3(1.83,.14,.37),ink)
		for s in [-1,1]:
			part(shell,Vector3(s*.82,1.27,1.55),Vector3(.14,.64,.2),c)
			part(shell,Vector3(s*.84,1.24,.44),Vector3(.08,.75,.15),c)
			part(shell,Vector3(s*.21,1.7,.5),Vector3(.21,.04,2.32),c)
			part(shell,Vector3(s*.21,1.011,-1.52),Vector3(.21,.036,.56),"fff1ca")
			part(shell,Vector3(s*.24,.76,-1.86),Vector3(.29,.29,.19),"#ffde61")
			part(shell,Vector3(s*.94,.67,0),Vector3(.04,.18,3.18),"fff1ca")
	else:
		# Roca — square cab, open bed, roll hoop, rails and off-road lights.
		part(shell,Vector3(0,1.45,-.68),Vector3(1.91,.76,1.87),glass)
		part(shell,Vector3(0,1.85,-.68),Vector3(2,.13,2),c)
		part(shell,Vector3(0,1.17,1.36),Vector3(1.79,.1,1.91),ink)
		part(shell,Vector3(0,1.26,2.38),Vector3(width,.31,.19),c)
		part(shell,Vector3(0,1.86,.46),Vector3(2,.15,.16),ink)
		for s in [-1,1]:
			part(shell,Vector3(s*.985,1.26,1.33),Vector3(.19,.36,2.26),c)
			part(shell,Vector3(s*.92,1.47,.18),Vector3(.17,.77,.23),c)
			part(shell,Vector3(s*.925,1.57,.46),Vector3(.15,.63,.16),ink)
			part(shell,Vector3(s*.91,1.5,-1.54),Vector3(.16,.75,.16),c)
			for j in [1,2]:
				part(shell,Vector3(s*(j*.39-.19),2.,.46),Vector3(.29,.19,.12),"#ffca73")
	part(shell,Vector3(0,waist,nose+.02),Vector3(width*.96,.33,.062),ink)
	part(shell,Vector3(0,waist-.17,nose+.055),Vector3(.43,.146,.04),"#ffd078")
	for s in [-1,1]:
		part(shell,Vector3(s*width*.32,waist+.05,-nose-.02),Vector3(.53,.12,.058),"#fffbca")
		part(shell,Vector3(s*width*.34,waist+.04,nose+.06),Vector3(.45,.12,.052),rose)
		part(shell,Vector3(s*width*.51,waist+.35,-.67),Vector3(.23,.14,.21),c)
		for b in [-1,1]:
			part(shell,Vector3(s*width*.48,waist-.18,b*Vehicle.AXLE[kind]),Vector3(.21,.42,1.02),ink)
	combine(shell,"player"+str(kind)+c)
	car.brake_bar = part(shell,Vector3(0,waist+.04,nose+.09),Vector3(width*.9,.066,.018),"#ff1f28")
	var cylinder = CylinderMesh.new()
	cylinder.rings = 0
	cylinder.radial_segments = 16
	cylinder.height = 1.
	var d = Vehicle.DIAMETER[kind]
	for s in [-1,1]:
		for b in [-1,1]:
			var pivot = Node3D.new()
			car.add_child(pivot)
			car.wheels.append(pivot)
			pivot.position = Vector3(s*Vehicle.TRACK[kind],d*.5,b*Vehicle.AXLE[kind])
			part(pivot,Vector3.ZERO,Vector3(d,.31,d),"111125",cylinder).rotation.z = PI/2
			part(pivot,Vector3(s*.16,0,0),Vector3(d*.62,.025,d*.62),"9baac5",cylinder).rotation.z = PI/2
			for i in 5:
				var a = i*TAU/5
				part(pivot,Vector3(s*.18,sin(a)*d*.18,cos(a)*d*.18),Vector3(.016,d*.087,d*.21),ink).rotation.x = -a
			combine(pivot,"wheel"+str(s)+str(kind))
	car.park()
	return car
