extends "res://kit.gd"

const ASPHALT = "38384b"
const PAINT = "e6e6dc"
const LINE = "#ffbf58"
const PAVING = "b3a4a4"
const RADIUS = 52.
const NORTH = -242.
const SOUTH = 308.
const BAY_N = 190.
const BAY_S = 302.
const WEST = -55.
const EAST = 275.
const TOP = -325.
const BOTTOM = 393.
const MESH_Y = -.012

func straight(x,z,width,length,c,y=MESH_Y,tier=0):
	box(Vector3(x,y-.04,z),Vector3(width,.08,length),c,Vector3.ZERO,tier)

func stripe(a,b,c,width=.14,y=.008,tier=0):
	beam(a+Vector3.UP*y,b+Vector3.UP*y,width,c,tier,.008)

func rail(a,b,c=ice):
	var p = (a+b)*.5
	var length = a.distance_to(b)
	var yaw = atan2(a.x-b.x,a.z-b.z)
	obstacle(p+Vector3.UP*.36,Vector3(.38,.72,length),"736981",yaw)
	beam(a+Vector3.UP*.87,b+Vector3.UP*.87,.115,c)
	var count = ceili(length/4)
	for i in count:
		box(a.lerp(b,float(i)/count)+Vector3.UP*.55,Vector3(.16,1.1,.16),ink,Vector3.ZERO,1)

func lamp(p,inward):
	var top = p+Vector3.UP*6.85
	box(p+Vector3.UP*3.4,Vector3(.14,6.8,.14),"333452")
	box(p+Vector3.UP*.4,Vector3(.32,.8,.32),ink,Vector3.ZERO,1)
	beam(top-Vector3.UP*.6,top+inward*.77,.16,"333452",1)
	beam(top,top+inward*2.65,.28,ink,0,.17)
	beam(top+inward*1.35-Vector3.UP*.12,top+inward*2.61-Vector3.UP*.12,.23,"#ffecb2",0,.1)
	lamps.append(top+inward*2.22-Vector3.UP*.3)
	solid(city,p+Vector3.UP*2,Vector3(.22,4,.22))

func ground():
	# Two land masses and two independent decks. Ground collision is flat
	# and flush to keep wheels and walkers clear of seams and road markings.
	for bounds in [[TOP,BAY_N],[BAY_S,BOTTOM]]:
		var z = (bounds[0]+bounds[1])*.5
		var size = Vector3(EAST-WEST,4,bounds[1]-bounds[0])
		solid(city,Vector3(110,-2,z),size)
		box(Vector3(110,-2.09,z),size,"728874")
		straight(-34,z,42,size.z,"d29e78",-.052)
		straight(-49,z,12,size.z,"ae8070",-.042)
		for x in [WEST,EAST]:
			solid(city,Vector3(x,4,z),Vector3(.5,10,size.z))
		rail(Vector3(EAST-1,0,bounds[0]),Vector3(EAST-1,0,bounds[1]))
	for z in [TOP,BOTTOM]:
		rail(Vector3(WEST,0,z),Vector3(EAST,0,z))
		solid(city,Vector3(110,4,z),Vector3(330,10,.6))
	for z in [BAY_N,BAY_S]:
		for span in [[WEST,-10.5],[10.5,225.5],[254.5,EAST]]:
			rail(Vector3(span[0],0,z),Vector3(span[1],0,z))
			solid(city,Vector3((span[0]+span[1])*.5,3,z),Vector3(span[1]-span[0],8,.4))

func roads():
	ground()
	for x in [0,80,160,240]:
		var outer = x==0 or x==240
		var start = NORTH if outer else -200
		var end = SOUTH if outer else 160.
		var w = 12 if x==240 else 8
		straight(x,(start+end)*.5,w*2,end-start,ASPHALT)
		for z in range(-160,161,80):
			crossing(x,z,w)
			if x<240 and z<160: pavement(x,z,60 if x==160 else 64)
		for z in range(int(start)+2,int(end)-2,6):
			if abs(z)<=171 and abs(wrapi(z+40,0,80)-40)<13: continue
			if z>-228 and z<-200: continue
			for s in [-1,1]:
				straight(x+s*.19,z,.115,6,LINE,.004)
				straight(x+s*(w-.38),z,.14,6,PAINT,.004)
				for offset in range(4,w,4): straight(x+s*offset,z,.13,2.7,PAINT,.004)
		if outer:
			for z in [-240,-195,180,305]: lamp(Vector3(x+w+1.88,0,z),Vector3.LEFT)
	for z in range(-160,161,80):
		straight(120,z,240,16,ASPHALT,-.019)
		for x in [0,80,160]:
			for s in [-1,1]:
				straight(x+39,z+s*.18,54,.12,LINE,.005)
				straight(x+39,z+s*7.62,54,.14,PAINT,.005)
				for i in range(15,67,6): straight(x+i,z+s*4,3,.14,PAINT,.005)
	# Boardwalk and expressway shoulders
	straight(-11,0,6,380,PAVING,-.03)
	straight(254,0,4,380,PAVING,-.03)
	for z in range(-189,190,3):
		straight(-11,z,6,.04,"817480",-.019,2)
		straight(-13.65,z,.18,2.96,"f8efce",-.018,1)
	for z in range(-140,160,40):
		for x in [-8.68,8.63,71.37,88.63,151.37,168.63,226.86,253]:
			lamp(Vector3(x,0,z),Vector3.LEFT if x in [8.63,88.63,168.63,253] else Vector3.RIGHT)
	for z in [-110,110]:
		for x in [226.6,253.4]:
			obstacle(Vector3(x,3.75,z),Vector3(.38,7.5,.38),ink)
		box(Vector3(240,7.5,z),Vector3(27.2,.37,.35),ink)
		box(Vector3(240,7.45,z),Vector3(18.7,3.2,.55),"12616a")
		signboard(Vector3(240,7.4,z+.31),"↑   SKYPORT    07",ice)
		signboard(Vector3(240,7.4,z-.31),"CAY    07    ↑",ice,PI)
	for s in [-1,1]: hairpins(s)

func pavement(x,z,w):
	var a = x+8
	var b = a+w
	var mid = (a+b)*.5
	straight(mid,z+40,w,64,PAVING,-.006)
	for side in [-1,1]:
		var curb = a+.16 if side<0 else b-.16
		straight(curb,z+40,.31,64,"efe2cf",.032)
		straight(mid,z+40+side*31.84,w-.66,.32,"efe2cf",.032)
		for i in range(2,64,3):
			straight(curb-side*2.04,z+8+i,3.8,.037,"8b8088",.001,2)
			if i<w: straight(a+i,z+40+side*29.8,.037,3.8,"8b8088",.001,2)
	lamp(Vector3(mid,0,z+8.8),Vector3.FORWARD)
	lamp(Vector3(mid,0,z+71.2),Vector3.BACK)

func crossing(x,z,w):
	for s in [-1,1]:
		for i in range(-w+1,w,2):
			straight(x+i,z+s*10,.95,2.45,PAINT,.023,1)
		if (x==0 and s==-1) or (x==240 and s==1): continue
		for i in range(-7,8,2):
			straight(x+s*(w+2),z+i,2.45,.95,PAINT,.023,1)
		if z==-160 and s==-1: continue
		var p = Vector3(x+s*(w+.78),0,z+s*8.65)
		box(p+Vector3.UP*2.25,Vector3(.13,4.5,.13),ink,Vector3.ZERO,1)
		box(p+Vector3.UP*4.4,Vector3(.54,1.36,.42),ink,Vector3.ZERO,1)
		for i in 3:
			box(p+Vector3.UP*(4.82-.42*i),Vector3(.28,.27,.45),["642340","7c5332",ice][i],Vector3.ZERO,1)
		solid(city,p+Vector3.UP*2,Vector3(.19,4,.19))

# A sampled quarter-circle shared by the minimap and both end turns.
func curve_point(side,sign_z,t,r=RADIUS):
	var center = Vector3(120+side*68,0,NORTH if sign_z<0 else SOUTH)
	return center+Vector3(side*cos(t),0,sign_z*sin(t))*r

func hairpins(s):
	var z = (NORTH if s<0 else SOUTH)+s*RADIUS
	straight(120,z,136,20,ASPHALT)
	for side in [-1,1]:
		straight(120,z+.2*side,136,.13,LINE,.005)
		straight(120,z+9.55*side,136,.16,PAINT,.005)
		for i in range(55,188,6): straight(i,z+side*4.8,3,.15,PAINT,.005)
		for i in 32:
			var t = i*PI/64.
			var u = (i+1)*PI/64.
			var width = lerpf(8. if side<0 else 12.,10.,float(i)/31.)
			var a = curve_point(side,s,t)
			var b = curve_point(side,s,u)
			var dir = (b-a).normalized()
			beam(a-dir*.31-Vector3.UP*.07,b+dir*.31-Vector3.UP*.07,width*2,ASPHALT,0,.1)
			for k in [-1,1]:
				for edge in [.2,width-.5,4.75]:
					if edge==4.75 and i%2: continue
					var r = RADIUS+edge*k
					stripe(curve_point(side,s,t,r),curve_point(side,s,u,r),LINE if edge==.2 else PAINT,.165)
			if i%4==0:
				var p = curve_point(side,s,t,RADIUS+width+1.9)
				lamp(p,(a-p).normalized())
				for h in [-1,1]:
					var right = (a-p).normalized()
					beam(p+Vector3.UP*(1.7+h*.49),p+Vector3.UP*1.7+right*.55,.18,"#ffd681",1)

func spans():
	for x in [0,240]:
		var w = 10.5 if x==0 else 14.5
		var accent = "#ff7151" if x==0 else ice
		var length = BAY_S-BAY_N
		var mid = (BAY_S+BAY_N)*.5
		var slab = Vector3(x,-.6,mid)
		solid(city,slab,Vector3(w*2,1.2,length))
		box(slab-Vector3.UP*.63,Vector3(w*2,2.33,length),"858598")
		for s in [-1,1]:
			var u = x+s*w
			rail(Vector3(u,0,BAY_N),Vector3(u,0,BAY_S),accent)
			straight(u-s,mid,2,length,"aba6ae",-.026)
			solid(city,Vector3(u,2,mid),Vector3(.32,6,length))
			box(Vector3(u,-1,mid),Vector3(.3,.21,length),accent)
			for z in [196,222,270,296]:
				box(Vector3(u-s,-2,z),Vector3(2,4,3),"555771")
			if x==0:
				for z in [218,274]:
					var base = Vector3(u,0,z)
					var top = base+Vector3(-s*5,35,0)
					beam(base,top,1.75,"cc4854",0,2.6)
					beam(base+Vector3(0,0,1.34),top+Vector3(0,0,1.34),.24,accent)
					beam(base-Vector3(0,0,1.34),top-Vector3(0,0,1.34),.24,accent)
					box(top,Vector3(.58,1.16,.58),rose)
					for k in [-1,1]:
						for i in range(1,8):
							beam(base+Vector3(0,1,k*i*3.85),top.lerp(base,.04+(7-i)*.048),.122,"#ffd7ad")
					if s==1:
						for h in [20,33]:
							box(Vector3(0,h,z),Vector3(21-h*.285,1.7,2),"cc4854")
							box(Vector3(0,h-.9,z),Vector3(21-h*.285,.18,2.04),accent)
			else:
				for i in 32:
					var a = Vector3(u,1+21*sin(PI*i/32),BAY_N+i*3.5)
					var b = Vector3(u,1+21*sin(PI*(i+1)/32),BAY_N+(i+1)*3.5)
					beam(a,b,1.2,"425785")
					beam(a+Vector3.UP*.62,b+Vector3.UP*.62,.29,ice)
					if i%2==1: beam(a,Vector3(u,.5,a.z),.14,"#9bbcdf")
					if s==1 and i in [8,12,16,20,24]:
						box(Vector3(x,a.y,a.z),Vector3(29,.7,.75),"425785")
			for z in range(198,300,24):
				lamp(Vector3(u-s*.45,0,z),Vector3(-s,0,0))
