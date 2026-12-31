extends SceneTree
# Drive the production controller through the static road network. Traffic
# is tested separately in route.gd, with the mission and pursuit enabled.
var g
var failures = 0
const DT = 1.0/60
func _initialize():
	call_deferred("run")

func check(ok,what):
	if not ok:
		failures += 1
		printerr("FAILED ",what," at ",g.focus().position)

func line(a,b):
	g.ride.park()
	g.ride.position = a
	g.ride.look_at(b)
	g.speed = 39.
	for i in ceili(a.distance_to(b)/(39.*DT)):
		g.drive(DT,0,1,false)
		if g.speed<38.99: break
	check(g.ride.position.distance_to(b)<1.,str("lane ",a," to ",b))

func circuit(reverse):
	var path = []
	for leg in [[-1,-1],[1,-1],[1,1],[-1,1]]:
		for i in 33:
			var index = i if leg[0]==leg[1] else 32-i
			path.append(g.curve_point(leg[0],leg[1],index*PI/64.))
	if reverse: path.reverse()
	path.append(path[0])
	g.ride.park()
	g.ride.position = path[0]
	g.ride.look_at(path[1])
	g.speed = 39.
	var ticks = 0
	var dense = []
	for i in path.size()-1:
		var n = ceili(path[i].distance_to(path[i+1])/2.5)
		for j in n: dense.append(path[i].lerp(path[i+1],float(j)/n))
	for dest in dense+dense.slice(0,9):
		while g.ride.position.distance_to(dest)>10.5 and ticks<3100:
			var delta = dest-g.ride.position
			var angle = atan2(-delta.x,-delta.z)
			var steer = clampf(wrapf(g.ride.rotation.y-angle,-PI,PI)*3.9,-1,1)
			g.drive(DT,steer,1,false)
			ticks += 1
			if g.speed<38.99:
				check(false,"blocked on loop")
				return
	check(ticks>2460 and ticks<2780 and g.ride.position.distance_to(path[0])<3,"circuit")
	print("Loop ",ticks," ticks at 39 m/s, reversed = ",reverse)

func access():
	for p in g.entrances:
		line(p+Vector3.FORWARD*40,p+Vector3.BACK*40)
		line(p+Vector3.BACK*40,p+Vector3.FORWARD*40)
	for x in [0,240]:
		var edge = 10.5 if x==0 else 14.5
		for side in [-1,1]:
			g.ride.position = Vector3(x+side*(edge-1.35),0,244)
			g.ride.rotation.y = 0 if side<0 else PI
			g.speed = 0
			g.interact()
			check(not g.ride and abs(g.hero.position.x-x)<edge,"safe bridge exit")
			g.interact()
			check(g.ride!=null,"bridge reentry")

func on_foot():
	for car in g.cars:
		g.hero.position = car.position+car.basis.x*2+Vector3.UP*.08
		g.interact()
		check(g.ride==car,"enter parked coupe")
		g.interact()
		check(not g.ride,"exit parked coupe")
	# Sweep the hero along both footways and probe the ground at each seam.
	var space = g.get_world_3d().direct_space_state
	for x in [-10.5,-9,9,227,253]:
		var start = -180 if x==-10.5 else 183
		var end = 180 if x==-10.5 else 308
		var t = Transform3D(Basis.IDENTITY,Vector3(x,.03,start))
		check(not g.hero.test_move(t,Vector3.BACK*(end-start)),"walkway "+str(x))
		for z in range(start,end,2):
			var p = Vector3(x,0,z)
			var ray = PhysicsRayQueryParameters3D.create(p+Vector3.UP*.2,p-Vector3.UP*.2)
			check(not space.intersect_ray(ray).is_empty(),"walkway ground "+str(p))
	g.hero.position = Vector3(-9.6,.05,119)

func intersections():
	var count = 0
	for x in [0,80,160,240]:
		for z in range(-160,161,80):
			for dx in [-1,1]:
				if x+dx*80 not in [0,80,160,240]: continue
				for dz in [-1,1]:
					if z==160 and dz==1 and x in [80,160]: continue
					var center = Vector3(x,0,z)
					g.ride.park()
					g.ride.position = center+Vector3(dx*2,0,dz*12)
					g.ride.rotation.y = 0 if dz>0 else PI
					for tick in 58:
						g.speed = 14.52
						g.drive(DT,dx*dz,1,false)
					var target = center+Vector3(dx*10,0,dz*2)
					check(g.ride.position.distance_to(target)<.45,"turn "+str(center))
					count += 1
	print("Tested ",count," turns across 20 intersections")

func run():
	g = load("res://Coast.tscn").instantiate()
	root.add_child(g)
	await physics_frame
	# Remove NPC cars before spawning the probe. A stationary vehicle
	# otherwise overlaps the approach lane of the north car park.
	for entry in g.traffic+g.dispatch.fleet: entry.body.collision_layer = 0
	on_foot()
	g.interact()
	access()
	for car in g.cars:
		if car!=g.ride: car.collision_layer = 0
	for x in [0,80,160,240]:
		var low = -240 if x in [0,240] else -173
		var high = 304 if x in [0,240] else 160
		for lane in [-6,-2,2,6]:
			line(Vector3(x+lane,0,low),Vector3(x+lane,0,high))
	for z in range(-160,161,80):
		for lane in [-6,-2,2,6]:
			line(Vector3(0,0,z+lane),Vector3(240,0,z+lane))
	for x in [230,250]: line(Vector3(x,0,300),Vector3(x,0,-240))
	intersections()
	circuit(false)
	circuit(true)
	print("District failures ",failures," | instances ",g.prop_count," | collision primitives ",g.city.get_child_count())
	quit(1 if failures else 0)
