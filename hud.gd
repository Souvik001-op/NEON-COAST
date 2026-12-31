extends Control

var game
var panel = Color("101128ed")
var mint = Color("57ffe5")
var pink = Color("ff477d")
var gold = Color("ffe46d")
var muted = Color("b8bdd9")
var origin = Vector2.ZERO
var font = ThemeDB.fallback_font

func label(p,t,n=16,c=Color.WHITE):
	draw_string(font,p,t,HORIZONTAL_ALIGNMENT_LEFT,-1,n,c)

func rect(p,w,h,c):
	draw_rect(Rect2(p,Vector2(w,h)),c)

const MAP_SCALE = .37

func point(p):
	return origin+Vector2(p.x-game.WEST,p.z-game.TOP)*MAP_SCALE

func diamond(p,s,c):
	draw_colored_polygon([p+Vector2.UP*s,p+Vector2.LEFT*s,p+Vector2.DOWN*s,p+Vector2.RIGHT*s],c)

func place(p):
	if p.z < -239: return "NORTH BEND"
	if p.z < -165: return "AURA SKYPORT"
	if p.z > game.BAY_S: return "BEACON CAY"
	if p.z > game.BAY_N: return "CORAL SPAN" if p.x<90 else "TIDAL ARCH"
	if p.z > 168: return "SOUTH QUAY"
	if p.x < -13: return "PIER  6" if abs(p.z-62)<17 else "SOL BEACH"
	if p.x < 75: return "LIDO STRIP"
	if p.x > 227: return "COAST  07"
	if p.x > 165: return "HALO ARENA" if abs(p.z-40)<40 else "EAST BANK"
	if abs(p.z-40)<40: return "PRISM PARK"
	return "SOLARIS"

func map_at(p):
	var g = game
	origin = p+Vector2(13,8)
	var w = (g.EAST-g.WEST)*MAP_SCALE
	var h = (g.BOTTOM-g.TOP)*MAP_SCALE
	rect(p,148,h+44,panel)
	rect(origin-Vector2(6,0),w+12,h,Color("135674"))
	for edge in [[g.TOP,g.BAY_N],[g.BAY_S,g.BOTTOM]]:
		var at = point(Vector3(g.WEST,0,edge[0]))
		var length = (edge[1]-edge[0])*MAP_SCALE
		rect(at,w,length,Color("2e3152"))
		rect(at,14,length,Color("c59078"))
	var road = Color("747c9b")
	for x in [0,80,160,240]:
		var outer = x==0 or x==240
		draw_line(point(Vector3(x,0,g.NORTH if outer else -200)),point(Vector3(x,0,g.SOUTH if outer else 160)),road,8 if x==240 else 5.5)
	for s in [-1,1]:
		draw_line(point(g.curve_point(-1,s,PI/2)),point(g.curve_point(1,s,PI/2)),road,6)
		for side in [-1,1]:
			var line = PackedVector2Array()
			for i in 13: line.append(point(g.curve_point(side,s,i*PI/24)))
			draw_polyline(line,road,6,true)
	for z in range(-160,161,80):
		draw_line(point(Vector3(0,0,z)),point(Vector3(240,0,z)),road,5.5)
	rect(point(Vector3(-40,0,-220)),116,4,muted)
	label(origin+Vector2(-3,16),"N",12)
	draw_arc(point(Vector3(-39,0,62)),5,0,TAU,16,pink,2,true)
	draw_arc(point(Vector3(198,0,40)),6,0,TAU,16,pink,2,true)
	diamond(point(Vector3(120,0,325)),4,Color.WHITE)
	diamond(point(Vector3(120,0,-40)),4,Color.WHITE)
	var pos = g.focus().position
	var nameplate = place(pos)
	var size_px = font.get_string_size(nameplate,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x
	label(p+Vector2((148-size_px)/2,h+32),nameplate,14,mint)
	for car in g.cars:
		if car!=g.ride: draw_circle(point(car.position),1.9,mint)
	if g.last_flight and not g.flight.cruising: path_line()
	if g.beacon.visible:
		var b = point(g.beacon.position)
		diamond(b,9,gold)
		diamond(b,5,panel)
	for u in g.dispatch.fleet:
		var m = point(u.body.position)
		if u.responding:
			draw_circle(m,6,panel)
			draw_circle(m,4.6,gold if g.dispatch.searching else pink)
		else: draw_circle(m,3.,Color("79aeff"))
	if g.dispatch.searching:
		draw_arc(point(g.dispatch.last_seen),10,0,TAU,20,gold,1.6,true)
	var center = point(pos)
	var d = Vector2.UP.rotated(-g.yaw)
	draw_circle(center,9,panel)
	draw_colored_polygon([center+d*11,center-d*6+d.orthogonal()*6,center-d*3,center-d*6-d.orthogonal()*6],Color.WHITE)

var retry_box = Rect2()
var free_box = Rect2()

func centered(at,s,n,col=Color.WHITE):
	var w = font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,n).x
	label(at-Vector2(w*.5,0),s,n,col)

func path_line():
	var g = game
	var f = g.flight
	var pos = g.focus().position
	var path = PackedVector2Array([point(pos)])
	if f.on_route():
		var corner = f.bend()
		if corner!=null: path.append(point(corner))
	path.append(point(f.target()))
	draw_polyline(path,gold,2.6,true)
	if f.on_route():
		for i in range(f.cleared+1,3):
			draw_circle(point(f.GATES[i]),3.5,Color("a09669"))

func waypoint(v):
	var g = game
	var f = g.flight
	if not f.on_route(): return
	var turn = f.bend()
	var mark = f.target() if turn==null else turn
	var behind = g.cam.is_position_behind(mark)
	var d = (mark-g.focus().position).rotated(Vector3.UP,-g.yaw)
	var tag = "SKYPORT" if f.cleared==3 else "%02d"%(f.cleared+1)
	var col = gold
	if turn!=null:
		tag = "RIGHT" if f.cleared==1 else "LEFT"
		col = mint
	if d.length()<9.: return
	var anchor = g.cam.unproject_position(mark+Vector3.UP*5.) if not behind else Vector2.ZERO
	if behind or anchor.x<62. or anchor.x>v.x-62.:
		anchor = Vector2(88 if d.x<0 else v.x-88,v.y*.47)
		tag = ("<  " if d.x<0 else "")+("TURN BACK" if behind else tag)+("  >" if d.x>=0 else "")
	else:
		anchor.y = clampf(anchor.y-21,193.,v.y*.54)
	var w = font.get_string_size(tag,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x+29
	rect(anchor-Vector2(w*.5,15),w,30,panel)
	centered(anchor+Vector2(0,6),tag,16,col)
	draw_colored_polygon([anchor+Vector2(-7,15),anchor+Vector2(7,15),anchor+Vector2(0,23)],col)

func objectives(v):
	var g = game
	var f = g.flight
	var pos = g.focus().position
	var a = Vector2(v.x-417,28)
	var accent = pink if g.heat else gold
	var clock = pink if f.remaining<=10. else gold
	rect(a,389,139,panel)
	rect(a,4,139,accent)
	label(a+Vector2(20,28),"LAST FLIGHT",17,mint)
	for i in 3:
		var c = mint if f.cleared>i else (gold if f.cleared==i and f.collected else Color("404566"))
		rect(a+Vector2(21+73*i,44),67,5,c)
	centered(a+Vector2(319,44),f.clock_text(),33,clock)
	var title = ""
	var hint = ""
	var distance = roundi(pos.distance_to(f.target()))
	if not f.on_route():
		title = "Return to the Vela GT" if f.collected else "Collect the Vela GT"
		if g.closest()==g.cars[0]:
			hint = ("Tap ENTER" if g.touch_mode else "Press E")+(" to get back in" if f.collected else " to start the 90 s clock")
		else: hint = "Find the turquoise car   /   %d m"%distance
	elif f.cleared<3:
		title = "%02d   /   %s"%[f.cleared+1,f.NAMES[f.cleared]]
		hint = f.instruction()+"    ·    %d m to gate"%distance
	else:
		title = "Aura Skyport"
		hint = f.instruction()+"    ·    %d m"%distance
	if g.heat:
		title = "Lose the patrol"
		hint = "Break sight   /   Keep driving north"
		if g.caught>0.:
			title = "Break away!"
			hint = "Capture in %.1f s"%(g.dispatch.CAPTURE-g.caught)
			rect(a+Vector2(4,135),385*g.caught/g.dispatch.CAPTURE,4,pink)
		elif g.dispatch.searching:
			title = "Patrol searching"
			hint = "Stay unseen   /   %.1f s left"%(g.dispatch.ESCAPE[g.heat]-g.clear_time)
			rect(a+Vector2(4,135),385*g.clear_time/g.dispatch.ESCAPE[g.heat],4,mint)
	label(a+Vector2(20,87),title,25)
	label(a+Vector2(20,118),hint,16,muted)
	waypoint(v)
	if not f.collected:
		var intro = Vector2(v.x*.5,v.y*.8)
		rect(intro-Vector2(271,29),542,50,panel)
		centered(intro+Vector2(0,2),"3 CHECKPOINTS     ›     ESCAPE PATROLS     ›     SKYPORT",17,gold)
	elif f.flash_age>0:
		var at = Vector2(v.x*.5,v.y*.76 if g.touch_mode else 161)
		rect(at-Vector2(139,25),278,37,panel)
		centered(at,f.flash,17,pink if g.heat else mint)
	if f.collected and f.remaining<10:
		rect(Vector2(0,v.y-5),v.x*f.remaining*.1,5,pink)

func finish_screen(v):
	var f = game.flight
	var success = f.result=="success"
	var late = f.result=="timeout"
	var color = mint if success else pink
	var box = Vector2(622,382)
	var a = (v-box)*.5
	rect(Vector2.ZERO,v.x,v.y,Color("05071c9c"))
	rect(a,box.x,box.y,Color("101329fa"))
	rect(a,box.x,5,color)
	label(a+Vector2(38,49),"NEON COAST    /    LAST FLIGHT",17,color)
	for i in 5:
		rect(a+Vector2(527+i*11,31),7,20,Color("474961") if i>2 else color)
	var headline = "Free drive ended" if f.cruising else ("Mission complete" if success else "Mission failed")
	label(a+Vector2(36,118),headline,48)
	var detail = "Cleared for takeoff at Aura Skyport." if success else ("Time ran out before departure." if late else "The patrol intercepted you.")
	label(a+Vector2(39,157),detail,20,muted)
	rect(a+Vector2(39,186),544,1,Color("393c5a"))
	for i in 3:
		var x = 40+i*186
		label(a+Vector2(x,219),["CHECKPOINTS","DRIVE TIME","TIME LEFT"][i],14,muted)
		label(a+Vector2(x,257),["%d / 3"%f.cleared,"%.2f s"%(f.LIMIT-f.remaining),"%.2f s"%f.remaining][i],26,color if i==2 else Color.WHITE)
	retry_box = Rect2(a+Vector2(38,294),Vector2(263 if success else 546,55))
	draw_rect(retry_box,color)
	centered(retry_box.get_center()+Vector2(0,7),("Restart" if game.touch_mode else "R    /    Restart"),20,panel)
	if success:
		free_box = Rect2(a+Vector2(321,294),Vector2(263,55))
		draw_rect(free_box,Color("343957"))
		centered(free_box.get_center()+Vector2(0,7),"Free drive" if game.touch_mode else "Enter    /    Free drive",19)

func standard_objective(v):
	var g = game
	var p = g.focus().position
	var a = Vector2(v.x-373,28)
	rect(a,345,106,panel)
	rect(a,4,106,mint if not g.heat else pink)
	label(a+Vector2(20,26),"LAST FLIGHT   /   FREE DRIVE" if g.last_flight else "01    /    MIDNIGHT RELAY",14,mint)
	var title = ["Take a vehicle","Collect the signal case","Lose the patrol","Deliver to Aura Skyport","Delivery complete"][maxi(0,g.stage)]
	var hint = ["Press E beside a parked vehicle" if g.closest() else "Approach a parked car","Drive through the gold ring","Break sight or outrun the patrol","Stop inside the terminal ring","Free drive    /    R  Replay"][maxi(0,g.stage)]
	if g.touch_mode:
		if g.stage==0: hint = "Tap ENTER by a parked car"
		if g.stage<0 or g.stage==4: hint = "Pause to restart" if g.last_flight else "Tap RESTART to play again"
	if g.last_flight: title = "Aura City"
	if g.heat:
		title = "Lose the patrol"
		hint = "Break sight or outrun the patrol"
		if g.caught>0:
			title = "Break away!"
			hint = "Capture in %.1f s" % (g.dispatch.CAPTURE-g.caught)
			rect(a+Vector2(4,102),341*g.caught/g.dispatch.CAPTURE,4,pink)
		elif g.dispatch.searching:
			title = "Patrol searching"
			rect(a+Vector2(4,102),341*g.clear_time/g.dispatch.ESCAPE[g.heat],4,mint)
			hint = "Stay unseen   /   Escape in %.1f s" % (g.dispatch.ESCAPE[g.heat]-g.clear_time)
	elif g.stage<0:
		title = "Intercepted"
		hint = "R    Restart mission"
	elif g.beacon.visible:
		hint += "   /   %d m" % p.distance_to(g.beacon.position)
	label(a+Vector2(19,58),title,23)
	label(a+Vector2(20,86),hint,15,muted)

func _draw():
	var g = game
	var v = get_viewport_rect().size
	if g.flight.result!="":
		finish_screen(v)
		return
	if g.last_flight and not g.flight.cruising: objectives(v)
	else: standard_objective(v)
	var r = Vector2(28,28)
	rect(r,234,58,panel)
	for i in 6:
		rect(r+Vector2(16,12+i*6),32-i*3,4,pink.lerp(gold,i*.19))
	label(r+Vector2(61,37),"NEON",23,mint)
	label(r+Vector2(133,37),"COAST",23)
	if g.heat:
		rect(r+Vector2(0,63),234,39,panel)
		label(r+Vector2(16,89),"ALERT  %d"%g.heat,16,pink)
		for i in 3: rect(r+Vector2(100+i*42,78),33,10,pink if i<g.heat else muted)
	if g.settings_toast>0:
		var settings = g.quality.capitalize()+"    /    "+g.period+"    /    "+("Rain" if g.raining else "Clear")
		var origin_settings = Vector2(v.x*.5-141,94)
		rect(origin_settings,282,38,panel)
		label(origin_settings+Vector2(15,25),settings,16,mint)
	if g.touch_mode:
		draw_set_transform(Vector2(28,139),0,Vector2(.74,.74))
		map_at(Vector2.ZERO)
		draw_set_transform(Vector2.ZERO)
	else:
		map_at(Vector2(28,v.y-338))
	var text = "WASD   Move      SHIFT   Run      SPACE   Jump"
	if g.ride:
		text = "WASD   Drive     SPACE   Drift / brake     F   Recover"
		if abs(g.speed)<=2: text+="      E   Exit"
		if g.touch_mode: draw_set_transform(Vector2(-v.x*.5+120,-v.y+219),0,Vector2.ONE)
		rect(v-Vector2(212,142),184,114,panel)
		label(v-Vector2(195,115),g.ride.NAMES[g.ride.kind]+"   "+("R" if g.ride.gear<0 else "D%d"%g.ride.gear),17,mint)
		rect(v-Vector2(196,102),150,4,muted)
		rect(v-Vector2(196,102),150*g.ride.rpm/7300.,4,pink if g.ride.rpm>6150 else mint)
		if g.ride.drifting: label(v-Vector2(103,115),"SLIDE",15,gold)
		label(v-Vector2(195,51),"%03d"%abs(g.speed*3.6),43)
		label(v-Vector2(92,52),"KM/H",18,mint)
	elif g.closest() and g.stage>=0:
		var prompt = Vector2(v.x*.5-99,v.y*.68)
		rect(prompt,198,46,panel)
		rect(prompt+Vector2(8,8),31,30,mint)
		label(prompt+Vector2(18,30),">" if g.touch_mode else "E",18,panel)
		label(prompt+Vector2(53,30),"Enter "+g.closest().NAMES[g.closest().kind],17)
	if g.touch_mode: return
	var w = font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x
	var pos = Vector2((v.x-w)*.5,v.y-42)
	rect(pos-Vector2(17,25),w+34,38,panel)
	label(pos,text,15)
