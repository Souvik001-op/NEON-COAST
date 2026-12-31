extends RefCounted
# Fixed population. A route consists of lane centres at each junction, with
# a quadratic curve cut into the corners. The shared token is held until the
# rear of the car clears the crossing.
const UP = Vector3.UP
const STOP = 15.0
const HOLD = .95
const RADIUS = 6.0
var claims = {}
var drivers = []
var people = []
var g

class Driver:
	var body
	var route
	var next = 0
	var speed = 0.
	var cruise = 11.
	var hold = 0.
	var token = null
	var turning = false
	var turn_t = 0.
	var stops = 0
	var brakes = []

class Walker:
	var body
	var route
	var next = 0
	var speed = 1.5
	var pause = 0.
	var moves = 0
	var crossing = false
	var stride_weight = 0.

func junction(p):
	return Vector3(roundf(p.x/80)*80,0,roundf(p.z/80)*80)

func loop_route(col):
	var line = []
	for i in 5: line.append(Vector3(col*80+2,0,clampf(160.-80*i,-158,158)))
	for i in 5: line.append(Vector3(col*80+78,0,clampf(-160.+80*i,-158,158)))
	return line

func side_route(row):
	var line = []
	for i in 4: line.append(Vector3(clampf(i*80.,2,238),0,row+2))
	for i in 4: line.append(Vector3(clampf(240.-i*80,2,238),0,row+78))
	return line

func safe_start(p):
	# Camera is already in place when the initial fleet is laid out. Include
	# the car's corners and a buffer near the camera, even on ultra-wide screens.
	if p.distance_squared_to(g.focus().position)<32.*32.: return false
	for x in [-3.,3.]:
		for z in [-3.,3.]:
			if g.cam.is_position_in_frustum(p+Vector3(x,1,z)): return false
	for entry in drivers:
		if entry.body.position.distance_squared_to(p)<19.*19.: return false
	for car in g.cars:
		if car.position.distance_squared_to(p)<8.*8.: return false
	return true

func populate(game):
	g = game
	# Start at different offsets, dry-run the placement before adding a body.
	for i in 16:
		var route = loop_route(i%3) if i<12 else side_route((i-14)*80)
		for attempt in range(route.size()*3):
			var j = (i*3+attempt)%route.size()
			var p = route[j-1].lerp(route[j],[.48,.27,.73][floori(float(attempt)/route.size())])
			if not safe_start(p): continue
			var d = Driver.new()
			d.body = g.coupe(g,["fa6738","ffffe0","515ac2","ffc059","69acb8"][i%5])
			d.route = route
			d.next = j
			d.body.position = p
			d.body.look_at(route[j])
			d.cruise = 10.5+(i%4)*.85
			for s in [-1,1]:
				var light = g.part(d.body,Vector3(.65*s,.79,2.28),Vector3(.6,.12,.035),"#ff342a")
				light.visible = false
				d.brakes.append(light)
			drivers.append(d)
			break
	# Short circuits hug the pavement. Some pairs of blocks share a zebra
	# crossing. The promenade has its own unobstructed pedestrian route.
	for i in 26:
		var w = Walker.new()
		var x = (i%3)*80.
		var z = -160.+80.*(floori(i/3.)%4)
		var a = x+10.4
		var b = x+(65.6 if x==160 else 69.6)
		var n = z+10.4
		var s = z+69.6
		var path = [Vector3(a,0,n),Vector3(b,0,n),Vector3(b,0,s),Vector3(a,0,s)]
		if i in [1,4,7,10]:
			path = [Vector3(a,0,n),Vector3(b,0,n),Vector3(b,0,s),Vector3(a,0,s),
				Vector3(a-20.8,0,s),Vector3(a-20.8,0,n)]
		if i>=20:
			var start = -150.+50.*(i-20)
			path = [Vector3(-10.65,0,start),Vector3(-10.65,0,start+46),
				Vector3(-9.55,0,start+46),Vector3(-9.55,0,start)]
		if i%2: path.reverse()
		w.route = path
		w.next = (1 if i%2 else 2) if path.size()==6 else ((i*3)%path.size() if i<20 else 1)
		w.body = g.person(g,["ffd461","5aaaa1","676bd2","fc896e","4eaac8"][i%5])
		w.body.position = path[w.next-1].lerp(path[w.next],.2+(i%5)*.13)
		w.body.look_at(path[w.next])
		w.speed = 1.15+(i%6)*.117
		people.append(w)

func in_crosswalk(p):
	for w in people:
		if w.crossing and p.distance_squared_to(w.body.position)<16.*16.: return true
	return false

func drive(d,dt):
	var c = d.body
	var dest = d.route[d.next]
	var p = c.position
	var dist = p.distance_to(dest)
	var cross = junction(dest)
	var outgoing = (d.route[(d.next+1)%d.route.size()]-dest).normalized()
	var incoming = (dest-d.route[d.next-1]).normalized()
	var corner = incoming.dot(outgoing)<.95
	var target = d.cruise
	if d.token!=null and d.token!=cross and p.distance_squared_to(d.token)>14.*14.:
		claims.erase(d.token)
		d.token = null
	if d.token!=cross:
		target = minf(target,sqrt(12.*maxf(0,dist-STOP)))
		if dist<=STOP+.08:
			target = 0.
			if d.speed<.08: d.hold += dt
			if d.hold>=HOLD and not claims.has(cross) and not in_crosswalk(cross):
				claims[cross] = d
				d.token = cross
				d.stops += 1
				d.hold = 0.
	elif corner:
		target = minf(target,7.)
	# Look ahead for another car or the player. The final swept hull below
	# still prevents penetration when a fast object enters between probes.
	var heading = -c.basis.z
	if d.speed>1 and c.test_move(c.transform,heading*(1.8+d.speed*.48)):
		target = 0.
	d.speed = move_toward(d.speed,target,(8. if target<d.speed else 4.8)*dt)
	var braking = target<d.speed or target<.1
	if braking!=d.brakes[0].visible:
		for lamp in d.brakes: lamp.visible = braking
	if d.speed<.001: return
	var advance = d.speed*dt
	if corner and dist<=RADIUS+.05: d.turning = true
	var goal = p.move_toward(dest,advance)
	var t = d.turn_t
	if d.turning:
		var start = dest-incoming*RADIUS
		var end = dest+outgoing*RADIUS
		t = minf(1.,t+advance/(RADIUS*1.62))
		goal = start.lerp(dest,t).lerp(dest.lerp(end,t),t)
	var delta = goal-p
	if delta.length_squared()>.000001:
		var tr = Transform3D(Basis.looking_at(delta),p)
		if c.test_move(tr,delta):
			d.speed = 0.
			return
		c.transform = Transform3D(tr.basis,goal)
	d.turn_t = t
	if t>=1. or (not corner and dist<=advance+.001):
		d.next = (d.next+1)%d.route.size()
		d.turning = false
		d.turn_t = 0.

func safe_to_cross(a,b):
	var middle = (a+b)*.5
	for car in g.cars:
		if car.position.distance_squared_to(middle)<(28.*28. if car==g.ride else 11.*11.): return false
	for unit in g.dispatch.fleet:
		if unit.body.position.distance_squared_to(middle)<30.*30.: return false
	for d in drivers:
		if d.body.position.distance_squared_to(middle)<21.*21. and (d.token!=null or d.speed>1.): return false
	return true

func walk(w,dt,index,ref):
	var body = w.body
	var p = body.position
	var dist = p.distance_squared_to(ref)
	body.visible = dist<126.*126.
	var dest = w.route[w.next]
	var waiting = w.pause>0.
	if waiting: w.pause -= dt
	elif not w.crossing and is_equal_approx(absf(dest.x-w.route[w.next-1].x),20.8):
		if not safe_to_cross(p,dest):
			w.pause = .6
			waiting = true
		else: w.crossing = true
	if not waiting and dist<3.5*3.5:
		var space = g.focus().to_local(p)
		if absf(space.x)<(1.6 if g.ride else .8) and absf(space.z)<(2.9 if g.ride else .8):
			waiting = true
			if g.ride and absf(g.speed)<1.:
				w.route.reverse()
				w.next = (w.route.size()-w.next)%w.route.size()
				w.pause = .45
	if not waiting:
		body.position = p.move_toward(dest,dt*(2.3 if w.crossing else w.speed))
		if body.position.distance_squared_to(dest)<.0001:
			w.next = (w.next+1)%w.route.size()
			w.moves += 1
			w.crossing = false
			w.pause = .24
		else:
			body.rotation.y = lerp_angle(body.rotation.y,atan2(p.x-dest.x,p.z-dest.z),minf(1.,dt*9))
	if dist<72.*72.:
		w.stride_weight = move_toward(w.stride_weight,0. if waiting else .48,dt*4)
		g.stride(body,sin(g.time*6+index)*w.stride_weight)

var frame = 0
func update(dt):
	frame += 1
	var p = g.focus().position
	for d in drivers:
		drive(d,dt)
	for i in people.size():
		var w = people[i]
		var interval = 1 if p.distance_squared_to(w.body.position)<72.*72. else 6
		if (frame+i)%interval==0: walk(w,dt*interval,i,p)
