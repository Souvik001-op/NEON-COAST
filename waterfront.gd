extends "res://places.gd"

func waterfront():
	var sea = MeshInstance3D.new()
	var plane = PlaneMesh.new()
	plane.size = Vector2(2600,2600)
	plane.subdivide_width = 320
	ocean_mat.shader = preload("res://bay.gdshader")
	ocean_mat.set_shader_parameter("field",field)
	sea.mesh = plane
	sea.position.y = -.18
	sea.material_override = ocean_mat
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sea)
	for z in range(-180,190,16):
		if z in [60,124]: continue
		palm(-12.4,z,randf_range(6.8,10.1))
		if z%3==0:
			palm(-20,z+3,randf_range(4.5,7.4))
			obstacle(Vector3(-15,.33,z),Vector3(.94,.66,3.35),"c47a56")
			box(Vector3(-14.62,.84,z),Vector3(.14,.42,3.35),"c47a56")
	for z in [-149,-101,-71,-21,8,36,89,106,142,175]:
		var color = [MELON,"e870ab","ffc65b","38aba0"].pick_random()
		for j in 3:
			umbrella(Vector3(-31-randf()*13,0,z+j*5.7),color)
	for z in [-125,-46,126]: lookout(Vector3(-27,0,z))
	pier()
	for x in [22,53,168,218]:
		palm(x,179,8.3)
		palm(x,315,9.)
	for i in range(6):
		var x = 42+i*32
		yacht(Vector3(x,-3.08,200 if i%2 else 291),.27 if i%2 else 2.76)
	for i in 15: yacht(Vector3(-randf_range(86,210),-.22,randf_range(-280,380)),randf_range(-PI,PI))
	island()
	for i in 60:
		var a = i*TAU/60
		var p = Vector3(110+cos(a)*randf_range(390,580),-10,34+sin(a)*randf_range(500,640))
		var h = randf_range(13,84)
		stamp("cap",p,Vector3(randf_range(42,154),h,randf_range(54,180)),"525778")
		stamp("cone",p+Vector3.UP*h*.5,Vector3(73,h*.65,92),"4a6377")
	for z in range(-276,367,16):
		if z>188 and z<302: continue
		if z<-193 or z>309: palm(-19,z,randf_range(6.,11.))
		if z%3==0: palm(264,z,randf_range(6.,12.))
	for x in range(55,190,16):
		palm(x,-311,8.+randf()*3)
		palm(x,378,7.+randf()*3)
	for z in [-255,-272]:
		for x in range(53,194,14):
			stamp("cap",Vector3(x,1.44,z),Vector3(11,3,10),"519770")
			solid(city,Vector3(x,1,z),Vector3(9,2.1,8))
			palm(x,z,randf_range(9,14))

func umbrella(p,c):
	post(p+Vector3.UP*1.17,.106,2.34,PORCELAIN,"column",1)
	for i in 10:
		var a = i*TAU/10
		var d = Vector3(sin(a),0,cos(a))
		box(p+d*.88+Vector3.UP*2.17,Vector3(.64,.11,1.92),c if i%2 else "fff5dd",Vector3(.31,a,0),1)
	for s in [-1,1]:
		box(p+Vector3(-.6,.01,s*.78),Vector3(2,.055,1.1),c,Vector3.ZERO,1)
		box(p+Vector3(-1.36,.044,s*.78),Vector3(.16,.02,1.1),PORCELAIN,Vector3.ZERO,1)

func lookout(p):
	for x in [-1,1]:
		for z in [-1,1]: box(p+Vector3(x*1.7,1,z*1.5),Vector3(.23,2,.23),PORCELAIN)
	solid(city,p+Vector3.UP*2.4,Vector3(4.6,4.8,4.4))
	box(p+Vector3.UP*2,Vector3(6,.28,5),MELON)
	box(p+Vector3.UP*3,Vector3(4.7,2,4),AQUA)
	box(p+Vector3.UP*4.2,Vector3(4.72,1.2,4.03),GLASS)
	box(p+Vector3.UP*5,Vector3(6.3,.33,5.8),MELON,Vector3(0,0,.11))
	post(p+Vector3.UP*6,.11,3,PORCELAIN)
	box(p+Vector3(.65,7.15,0),Vector3(1.28,.65,.08),rose)
	for s in [-1,1]:
		box(p+Vector3(0,3,s*2.1),Vector3(1.23,.4,.11),"ffffff")
		box(p+Vector3(0,3,s*2.1),Vector3(.4,1.23,.11),"ffffff")
		beam(p+Vector3(2.85,2,s*.65),p+Vector3(5,0,s*.65),.16,PORCELAIN,1)
	for i in 7:
		box(p+Vector3(3+i*.31,1.88-i*.29,0),Vector3(.37,.13,1.44),MELON,Vector3.ZERO,1)

func pier():
	# A beachfront observation wheel framed against the sunset.
	var p = Vector3(-46,15.4,62)
	straight(-34,62,41,15,"ad6750",.009)
	for i in range(-54,-13):
		straight(i,62,.052,15,"743e48",.016,1)
	for s in [-1,1]:
		for i in [-1,1]:
			beam(p+Vector3(0,0,s*1.75),Vector3(-46+i*6,0,62+s*4),.78,"f6d5b3")
		for j in range(-51,-17,4):
			box(Vector3(j,2,62+s*6.6),Vector3(.18,4,.18),ink)
			box(Vector3(j,4,62+s*6.6),Vector3(.45,.52,.45),LEMON)
		beam(Vector3(-51,3.96,62+s*6.6),Vector3(-19,3.96,62+s*6.6),.077,ink)
	solid(city,Vector3(-46,4,62),Vector3(12,8,7))
	for i in 48:
		var a = i*TAU/48
		var b = (i+1)*TAU/48
		var u = Vector3(sin(a),cos(a),0)
		var v = Vector3(sin(b),cos(b),0)
		for r in [11.6,12.4]:
			beam(p+u*r,p+v*r,.2,rose if r>12 else LEMON)
		if i%3==0:
			beam(p,p+u*12.4,.105,"#feceb4")
			var cabin = p+u*12.5-Vector3.UP*.7
			box(cabin,Vector3(1.75,1.5,2.15),GLASS)
			box(cabin-Vector3.UP*.49,Vector3(1.8,.57,2.2),ice if i%2 else rose)
			box(cabin+Vector3.UP*.8,Vector3(1.89,.17,2.32),LEMON)
	stamp("drum",p,Vector3(4,4,4),rose,Basis(Vector3.RIGHT,PI*.5))
	signboard(p+Vector3.BACK*2.05,"NC",LEMON,0,.023)
	for z in [53,71]:
		obstacle(Vector3(-20,1.8,z),Vector3(6,3.6,3.9),AQUA)
		box(Vector3(-20,2.16,z),Vector3(6.2,1.7,4),GLASS)
		box(Vector3(-20,3.8,z),Vector3(7,.39,5),LEMON)
	signboard(Vector3(-16.81,2.25,71),"PIER  6",rose,PI/2,.013)

func yacht(p,a):
	var b = Basis(Vector3.UP,a)
	stamp("cap",p+Vector3.UP*.12,Vector3(5,2,13),PORCELAIN,b*Basis(Vector3.RIGHT,PI))
	stamp("box",p+Vector3.UP*1.29,Vector3(3.4,1.18,6.5),GLASS,b)
	stamp("box",p+Vector3.UP*2,Vector3(3.6,.24,6.95),PORCELAIN,b)
	post(p+Vector3.UP*6.7,.13,13.5,PORCELAIN)
	for i in 12:
		var size = (12-i)*.48
		stamp("box",p+Vector3.UP*(2.91+i*.89)+b.z*(size*.5+.22),Vector3(.12,.91,size),MELON if i in [2,3] else PORCELAIN,b)

func island():
	var p = Vector3(120,0,325)
	obstacle(p+Vector3.UP*2,Vector3(18,4,17),PORCELAIN)
	for i in 6:
		post(p+Vector3.UP*(6.5+5*i),13-i,5,MELON if i%2 else PORCELAIN,"drum")
	post(p+Vector3.UP*34,11,1.5,ink,"drum")
	post(p+Vector3.UP*37,7,5,"#ffda74","drum")
	post(p+Vector3.UP*41,10,4,MELON,"cone")
	post(p+Vector3.UP*44,.31,4,ink)
	for i in 8:
		box(p+Vector3(3.49*cos(i*PI/4),37,3.49*sin(i*PI/4)),Vector3(.28,5,.28),ink)
	signboard(p+Vector3(0,2,8.6),"B E A C O N    C A Y",ink,0,.021)
	for x in [69,86,154,171]:
		obstacle(Vector3(x,2.7,326),Vector3(13,5.4,12),[MELON,AQUA,"dfbc69"].pick_random())
		stamp("cap",Vector3(x,6.45,326),Vector3(18,2.2,17),PORCELAIN)
		box(Vector3(x,2.9,332),Vector3(10,2.5,.21),GLASS)
		palm(x+7,337,8.)
	for x in [62,103,137,178]:
		lamp(Vector3(x,0,349),Vector3.BACK)
	for x in range(16,229,16):
		if x>42 and x<200: continue
		for z in [312,382]: palm(x,z,8.4)

# Small non-blocking details occupy the edges of existing paths and props.
# The driving lanes, parking bays and crosswalks keep their collision layout.
func coastal_detail():
	var rng = RandomNumberGenerator.new()
	rng.seed = 51348
	for z in range(-180,190,16):
		if z in [60,124]: continue
		var trunk = Vector3(-12.4,0,z)
		# A square tree well with a low cast-stone border and planted centre.
		box(trunk,Vector3(1.5,.11,1.54),"e4d1aa",Vector3.ZERO,1)
		box(trunk+Vector3.UP*.055,Vector3(1.31,.055,1.35),"5c5140",Vector3.ZERO,1)
		for j in 8:
			var r = TAU*j/8.
			var offset = Vector3(sin(r)*.38,.25,cos(r)*.38)
			box(trunk+offset,Vector3(.26,.45,.18),["448470","669352","92ae65"][j%3],Vector3(.72,r,0),2)
		if z%3==0:
			# Backrest, timber slats and metal supports on the existing bench.
			box(Vector3(-15.42,.91,z),Vector3(.12,.67,3.33),"a95d43",Vector3(-.02,0,.09),1)
			for j in 3: box(Vector3(-15.33,.73+j*.21,z),Vector3(.07,.04,3.34),"e0a26f",Vector3.ZERO,2)
	# Half-buried low clumps and beach flags, grouped with the palm tiles.
	for z in range(-175,180,8):
		if abs(z-62)<12: continue
		for i in 3:
			var p = Vector3(-17.2-rng.randf()*3,-.06,z+rng.randf()*3)
			for j in 3:
				box(p+Vector3.UP*.23,Vector3(.12,rng.randf_range(.44,.77),.17),["b8ae6f","898c54","92ab68"][j],Vector3(.7,j*2.,.12),2)
	for z in [-125,-46,126]:
		for j in 3:
			var v = Vector3(-24.4,1.28,z+1.52-j*.62)
			var color = ["e7c453","5fc9c9","ed7367"][j]
			box(v,Vector3(.14,2.4,.49),color,Vector3(0,.16,-.22),1)
			box(v+Vector3(.09,0,0),Vector3(.04,2.36,.065),PORCELAIN,Vector3(0,.16,-.22),1)
	for x in [0,80,160,240]:
		var w = 12. if x==240 else 8.
		for z in range(-160,160,80):
			for s in [-1,1]:
				# Stop bars ahead of crosswalks, painted curb returns and drains.
				straight(x+s*w*.5,z+40+s*27.2,w-.85,.37,"e2dacb",.021,1)
				straight(x+s*(w-.15),z+40,.23,55,"807977",.018,1)
				for k in [-1,1]:
					var a = z+40+19*k
					var u = x+s*(w-.87)
					straight(u,a,.62,1.36,"222633",.012,2)
					for j in 5: straight(u,a+(j-2)*.23,.54,.065,"85817e",.019,2)
				for j in range(17,65,8):
					straight(x+s*.32,z+j,.13,.23,"#ffc564",.016,2)
			if x==0:
				# Fabric pennants fastened to the existing streetlight poles.
				for k in [-1,1]:
					var u = -9.14
					var at = z+40+20*k
					box(Vector3(u,4.64,at),Vector3(.86,2.06,.07),MELON if k<0 else AQUA,Vector3.ZERO,1)
					for j in 3: box(Vector3(u,4.95-j*.22,at),Vector3(.66-j*.13,.078,.081),PORCELAIN,Vector3.ZERO,1)
	# Amber portholes along the seafront shop and hotel glazing.
	for z in [-120,-40,40,120]:
		for k in [-1,1]:
			for j in 3:
				var t = z+k*(8+j*4)
				box(Vector3(14.44,1.98,t+1.6),Vector3(.19,2.91,2.7),"#fbc285",Vector3.ZERO,1)
				box(Vector3(14.28,2.46,t+1.6),Vector3(.17,.11,2.76),ink,Vector3.ZERO,1)
