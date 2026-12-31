extends "res://roads.gd"

const PORCELAIN = "f4dabe"
const GLASS = "233857"
const AQUA = "4a9bab"
const MELON = "eb7364"
const LEMON = "#ffdd80"
var bays = []
var entrances = []

func districts():
	# The western hotels are low enough for sea views from the towers inland.
	for i in 4:
		var z = -120+80*i
		hotel(Vector3(25,0,z),[6,3,5,4][i],[MELON,"3dafa8","ffab54","f96385"][i],["AZUL","TIDE","CORAL","LIDO"][i])
		if i in [0,3]:
			parking(54,z)
		else:
			for side in [-1,1]:
				shop(Vector3(55,0,z+side*15),side,["SURF","SODA","VINYL","POOL"][2*(i-1)+int(side>0)])
	# Civic core
	parking(105,-120)
	tower(Vector3(135,0,-120),10,ice,1)
	spire(Vector3(120,0,-40))
	plaza(Vector3(120,0,40))
	tower(Vector3(106,0,120),14,rose,0)
	tower(Vector3(135,0,120),9,LEMON,1)
	# Eastern strip
	parking(211,-120)
	tower(Vector3(183,0,-120),6,LEMON,0)
	tower(Vector3(183,0,-40),11,ice,1)
	tower(Vector3(211,0,-40),16,"#b085fc",0)
	arena(Vector3(198,0,40))
	parking(211,120)
	for side in [-1,1]:
		shop(Vector3(183,0,120+side*15),side,"GARAGE" if side==1 else "OCTANE")
	for x in [14,65,95,145,175,219]:
		for z in [-143,-96,-64,-16,16,64,96,144]:
			if x in [14,65] or (z in [16,64] and x<160):
				if x==65 and abs(z)>80: continue
				palm(x,z,randf_range(6.,10.))
	airport()

func hotel(p,n,color,title):
	var h = 5+n*3.32
	obstacle(p+Vector3.UP*2,Vector3(21,4,37),GLASS)
	obstacle(p+Vector3.UP*(h+4)*.5,Vector3(17,h-4,34),color)
	box(p+Vector3.UP*4.24,Vector3(25,.56,39),PORCELAIN)
	box(p+Vector3.UP*4.58,Vector3(25,.14,39),rose)
	for k in n:
		var y = 6.4+3.32*k
		box(p+Vector3.UP*y,Vector3(17.2,2.14,34.12),GLASS)
		box(p+Vector3.UP*(y-1.07),Vector3(20,.32,36),PORCELAIN)
		for side in [-1,1]:
			box(p+Vector3(side*9.8,y-.32,0),Vector3(.14,.73,36),AQUA,Vector3.ZERO,1)
			box(p+Vector3(side*9.8,y+.06,0),Vector3(.19,.12,36),PORCELAIN,Vector3.ZERO,1)
			for z in range(-15,17,4):
				box(p+Vector3(side*8.67,y,z),Vector3(.25,2.25,.17),PORCELAIN,Vector3.ZERO,1)
				if randi()%4==0:
					box(p+Vector3(side*8.64,y,z+.94),Vector3(.14,1.82,1.53),"#fbc285",Vector3.ZERO,1)
	for z in [-16,-12,-8,8,12,16]:
		box(p+Vector3(-10.44,2,z),Vector3(.42,4,.42),PORCELAIN,Vector3.ZERO,1)
	box(p+Vector3(-9,h*.5+2,0),Vector3(3,h-4,6),PORCELAIN)
	box(p+Vector3(-10.6,h*.5+2,0),Vector3(.4,h-2,3.75),color)
	for z in [-1.8,1.8]:
		box(p+Vector3(-10.84,h*.5+2,z),Vector3(.1,h-2,.16),LEMON)
	for i in title.length():
		signboard(p+Vector3(-11,5.5+(title.length()-1-i)*2.65,0),title[i],"#fff2d0",-PI/2,.037)
	box(p+Vector3.UP*h,Vector3(20,.55,36),PORCELAIN)
	box(p+Vector3.UP*(h+.4),Vector3(20,.25,36),LEMON)
	box(p+Vector3(1,h+1.6,-7),Vector3(11,3,12),color)
	for side in [-1,1]:
		box(p+Vector3(0,3.1,side*19),Vector3(14,.22,3.4),color,Vector3(.26*side,0,0))
		signboard(p+Vector3(0,5.75,side*18.2),title+"   /   HOTEL",LEMON,0 if side>0 else PI,.021)

func shop(p,side,title):
	var col = [MELON,AQUA,"dc8663","a68abe"].pick_random()
	obstacle(p+Vector3.UP*3,Vector3(19,6,19),col)
	box(p+Vector3.UP*2,Vector3(19.15,3.2,19.08),GLASS)
	box(p+Vector3.UP*6,Vector3(21,.6,21),PORCELAIN)
	box(p+Vector3.UP*6.43,Vector3(21,.23,21),ice)
	for i in range(-8,9):
		box(p+Vector3(i,3.65,10.6*side),Vector3(.995,.21,2.38),PORCELAIN if i%2 else col,Vector3(side*.3,0,0),1)
	for x in [-8,-4,0,4,8]:
		box(p+Vector3(x,2,side*9.58),Vector3(.19,4,.22),ink,Vector3.ZERO,1)
	signboard(p+Vector3(0,4.97,side*9.64),title,LEMON,0 if side>0 else PI,.021)
	signboard(p+Vector3(-9.64,4.97,0),title,ice,-PI/2,.02)

func tower(p,n,accent,variant):
	var h = 5+3.6*n
	var width = 20 if variant else 22
	var shell = "365175" if variant else "293458"
	obstacle(p+Vector3.UP*2.38,Vector3(23,4.76,49),GLASS)
	box(p+Vector3.UP*4.65,Vector3(25,.65,51),"837896")
	box(p+Vector3.UP*5,Vector3(25,.11,51),accent)
	obstacle(p+Vector3.UP*(h+5)*.5,Vector3(width,h-5,36),shell)
	for i in n:
		var y = 5.3+3.6*i
		box(p+Vector3.UP*y,Vector3(width+.3,.51,36.25),"6e81a1" if variant else ink)
		if variant and i%3==0:
			box(p+Vector3.UP*(y+.38),Vector3(width+.55,.18,36.5),accent)
		for z in range(-16,17,4):
			if randf()<.47:
				box(p+Vector3(0,y+1.83,z),Vector3(width+.09,2.16,3.73),["#7da4ce","#dda698","#598fb2","6586a6"].pick_random(),Vector3.ZERO,1)
		for x in range(-8,9,4):
			if randf()<.58: box(p+Vector3(x,y+1.84,0),Vector3(3.48,2.25,36.14),["#ffc48b","#7197ba","51658b"].pick_random(),Vector3.ZERO,1)
	for side in [-1,1]:
		for z in range(-18,19,4):
			box(p+Vector3(side*width*.5,(h+5)*.5,z),Vector3(.44,h-5,.38),ink,Vector3.ZERO,1)
		for x in [-8,8]:
			box(p+Vector3(x,(h+6)*.5,side*18.23),Vector3(.55,h-4,.55),accent if not variant else PORCELAIN)
	box(p+Vector3.UP*h,Vector3(width+.7,.42,36.8),accent)
	for i in 3:
		box(p+Vector3.UP*(h+.7+i*1.4),Vector3(width-3-3*i,1.4,29-4*i),shell)
	if n>10:
		post(p+Vector3.UP*(h+8),.33,12,ink)
		post(p+Vector3.UP*(h+14),.52,.65,rose)

func spire(p):
	obstacle(p+Vector3.UP*3,Vector3(45,6,46),GLASS)
	box(p+Vector3.UP*6,Vector3(47,.75,48),ice)
	signboard(p+Vector3(0,3,23.12),"S    O    L    A    R    I    S",ice,0,.039)
	for i in 5:
		var y = 6+14*i
		var d = 41-i*5
		post(p+Vector3.UP*(y+7),d,14,"284366","drum")
		for k in 4:
			post(p+Vector3.UP*(y+3.5*k),d+.65,.38,ice if not k else "7695ac","drum")
		for j in 12:
			var dir = Vector3(sin(j*PI/6),0,cos(j*PI/6))
			box(p+dir*d*.5+Vector3.UP*(y+7),Vector3(.38,14,.38),"#e3d1a9")
	post(p+Vector3.UP*81,15,11,"509bb8","cap")
	post(p+Vector3.UP*91,5,23,ice,"cone")
	post(p+Vector3.UP*103,.63,1,rose)

func arena(p):
	var shape = CollisionShape3D.new()
	shape.shape = CylinderShape3D.new()
	shape.shape.radius = 23
	shape.shape.height = 14
	shape.position = p+Vector3.UP*7
	city.add_child(shape)
	post(p+Vector3.UP*5,46,10,GLASS,"drum")
	for i in 4:
		post(p+Vector3.UP*(6+i*1.48),49+i*1.8,1.22,PORCELAIN,"drum")
		post(p+Vector3.UP*(6.67+i*1.48),49+i*1.8,.22,rose,"drum")
	post(p+Vector3.UP*13,53,5,"4e6690","cap")
	post(p+Vector3.UP*15.6,34,.52,LEMON,"drum")
	for i in 24:
		var d = Vector3(sin(TAU*i/24),0,cos(TAU*i/24))
		beam(p+d*22,p+d*26+Vector3.UP*10,.75,"af7781")
	for s in [-1,1]:
		box(p+Vector3(0,7,s*25.7),Vector3(21,3.7,.6),ink)
		signboard(p+Vector3(0,7,s*26.1),"HALO   /   ARENA",rose,0 if s>0 else PI,.03)

func plaza(p):
	straight(p.x,p.z,50,50,"509578",.006)
	for s in [-1,1]:
		straight(p.x+s*13,p.z,19,6,"c6afa4",.012)
		straight(p.x,p.z+s*13,6,19,"c6afa4",.012)
		for k in [-1,1]:
			for t in [9,17]:
				palm(p.x+s*18,p.z+k*t,randf_range(6,10))
			obstacle(p+Vector3(s*10,.28,k*14),Vector3(6,.56,1.35),"aa6858")
	obstacle(p+Vector3.UP*.45,Vector3(17,.9,17),PORCELAIN)
	straight(p.x,p.z,16,16,"#419aaa",.92)
	for i in 36:
		var a = i*TAU/36.
		var d = Vector3(sin(a),0,cos(a))
		box(p+d*5+Vector3.UP*(1+i*.56),Vector3(4,.44,2.45),[rose,LEMON,ice][i/12],Vector3(0,a,0))
	post(p+Vector3.UP*10.6,.73,21,"faf0da")

func parking(x,z):
	var p = Vector3(x,0,z)
	for spot in [Vector3(7.9,0,1.7),Vector3(-7.9,0,-15.3),Vector3(7.9,0,18.7)]:
		bays.append(p+spot)
	entrances.append(p)
	straight(x,z,27,64,"535366",.002)
	for edge in [-1,1]: straight(x,z+edge*32,11,.8,"535366",.036)
	for s in [-1,1]:
		for i in range(-7,8):
			straight(x+s*8,z+i*3.4,7,.12,PAINT,.02,1)
		for i in range(-7,7):
			box(p+Vector3(s*11.15,.055,(i+.5)*3.4),Vector3(.17,.11,1.85),LEMON,Vector3.ZERO,1)
		box(p+Vector3(s*11.5,1.72,s*27),Vector3(.14,3.45,.14),ink)
		box(p+Vector3(s*11.5,3,s*27),Vector3(1.85,2,.22),"2362ac")
		signboard(p+Vector3(s*11.5,3,s*27+s*.13),"P","#ffffff",0 if s>0 else PI,.021)
		for i in [7,18]:
			var a = p+Vector3(s*1.8,0,s*i)
			stripe(a,a+Vector3(0,0,s*3),PAINT,.23,.026,1)
			for j in [-1,1]: stripe(a+Vector3(0,0,s*3),a+Vector3(j*.9,0,s*2),PAINT,.22,.026,1)

func airport():
	straight(120,-174,224,12,ASPHALT,-.022)
	for x in [36,180]:
		for j in range(6):
			straight(x+j*4,-170,2.1,.14,PAINT,.017)
	straight(120,-238,290,22,"717780",-.033)
	box(Vector3(110,.009,-214),Vector3(319,.04,26),"292941")
	for x in range(-40,270,8):
		box(Vector3(x,.04,-214),Vector3(4,.01,.4),"#ffffff")
		if abs(x)>9 and abs(x-240)>13:
			for z in [-226,-202]: box(Vector3(x,.21,z),Vector3(.4,.35,.4),ice)
	for x in [-23,260]:
		for i in range(-9,10,2): straight(x,-214+i,7,1.1,PAINT,.035)
	obstacle(Vector3(120,5,-189),Vector3(63,10,18),GLASS)
	for i in range(90,152,4):
		box(Vector3(i,4.42,-189),Vector3(.29,8.84,18.46),"7aadc0")
		box(Vector3(i+1.75,3,-179.89),Vector3(3.37,5,.14),"356585" if i%8 else "428498",Vector3.ZERO,1)
		beam(Vector3(i,9,-200),Vector3(i,12,-176),.57,PORCELAIN,0,.52)
	box(Vector3(120,10.44,-188),Vector3(67,.55,24),"68829c",Vector3(-.124,0,0))
	box(Vector3(120,11.99,-176),Vector3(67,.32,.48),ice)
	box(Vector3(120,5,-177.88),Vector3(63,.31,5.2),PORCELAIN)
	box(Vector3(120,4.74,-175.3),Vector3(63,.16,.22),LEMON)
	signboard(Vector3(120,7.45,-179.51),"A U R A    /    SKYPORT",ice,0,.044)
	obstacle(Vector3(57,12,-188),Vector3(7,24,7),"9e9496")
	post(Vector3(57,23,-188),14,5,GLASS,"cap")
	post(Vector3(57,26,-188),14,4,"32668a","drum")
	post(Vector3(57,28,-188),15,.57,ice,"drum")
	for i in 10:
		var a = i*TAU/10
		box(Vector3(57+7*sin(a),26,-188+7*cos(a)),Vector3(.26,4,.26),ink)
	post(Vector3(57,31,-188),.32,7,ink)
	post(Vector3(57,34.5,-188),.62,.5,rose)
	for x in [20,194]:
		stamp("drum",Vector3(x,2,-210),Vector3(3,23,3),PORCELAIN,Basis(Vector3.BACK,PI/2))
		for i in range(-6,8,2):
			box(Vector3(x+i,2.42,-210),Vector3(.74,.53,2.99),GLASS,Vector3.ZERO,1)
		for s in [-1,1]:
			box(Vector3(x-1,2,-210+s*6),Vector3(4,.34,12),PORCELAIN,Vector3(0,-s*.34,0))
			box(Vector3(x-9,2,-210+s*2),Vector3(2.4,.29,5.7),MELON)
			stamp("column",Vector3(x+1,1.24,-210+s*5.78),Vector3(1.6,3.9,1.6),GLASS,Basis(Vector3.BACK,PI/2))
		box(Vector3(x-10,4.5,-210),Vector3(3,5,.6),rose,Vector3(0,0,.32))
		box(Vector3(x+9,2.6,-210),Vector3(4,1,3.1),ink)
		solid(city,Vector3(x,2,-210),Vector3(24,4,3))
		solid(city,Vector3(x-1,1.5,-210),Vector3(5,3,22))

# Folded, notched leaf strips are built once and reused for every crown.
func leaf_mesh(resolution=8):
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in [-1,1]:
		for i in resolution:
			var t = float(i)/resolution
			var end = float(i+1)/resolution
			var a = Vector3(0,1.12*t-1.43*t*t,t)
			var b = Vector3(0,1.12*end-1.43*end*end,end)
			var edge = Vector3(side*(.025+.118*sin(PI*t)), -.066,.083)
			var next = Vector3(side*(.005+.115*sin(PI*end)), -.062,.083)
			for v in [a,b,a+edge,b,b+next,a+edge*.7]:
				st.set_normal(Vector3(.34*side,1,2.86*t-1.12).normalized())
				st.add_vertex(v)
	return st.commit()

func palm(x,z,h):
	if not shapes.has("leaf"):
		shapes["leaf"] = leaf_mesh()
		shapes["frond_mid"] = leaf_mesh(5)
		shapes["frond_low"] = leaf_mesh(2)
	var p = Vector3(x,0,z)
	var sway = Vector3(randf_range(-1.4,1.4),0,randf_range(-1.,1.))
	var crown = p+Vector3.UP*h+sway
	var elbow = p+Vector3.UP*h*.55+sway*.25
	beam(p,elbow,.37,"805547")
	beam(elbow,crown,.285,"784c45")
	for i in range(1,9):
		box(p.lerp(elbow,i*.11),Vector3(.399,.093,.399),"503841",Vector3.ZERO,2)
	solid(city,p+Vector3.UP*1.8,Vector3(.42,3.6,.42))
	var spin = randf()*TAU
	for k in 12:
		var a = spin+k*2.4
		var tilt = [-.57,-.1,.18][k%3]
		var scale_len = h*.48*randf_range(.84,1.12)
		stamp("leaf",crown,Vector3.ONE*scale_len,["399965","14735b","155758"][k%3],Basis.from_euler(Vector3(tilt,a,0)))
	for i in 3:
		box(crown+Vector3(.24*cos(i*2.1),-.29,.24*sin(i*2.1)),Vector3(.29,.39,.29),"895032",Vector3(.25,i,.15),2)
