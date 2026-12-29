extends RefCounted
## Parts that must travel together, even if we arrive late to see them.
const Train := preload("res://scripts/world/rail/train.gd")
const Station := preload("res://scripts/world/rail/station.gd")
const Motion := Train.Motion
const Road := preload("res://scripts/story/passage_time.gd")
const Rail := Train.StationShapes


static func linkage(t: SceneTree) -> void:
	t.near(Rail.CENTRE*2.-Rail.HEAD,1.6764,.00001,"clear broad gauge")
	t.near(Rail.TOP+Station.STREET+.004,Train.RAIL,.00001,"the running surface meets the wheels")
	t.near(Motion.DRIVER*2.,74.*.0254,.00001,"coupled wheel diameter")
	t.near(Motion.BOGIE.front()-Motion.AXLES.back(),8.3058,.00001,"engine wheelbase")
	t.near(Motion.BOGIE.front()-Motion.TENDER.back(),15.7226,.00001,"wheelbase with tender")
	t.near(Train.door(Train.OURS,1).x+Road.STOP,Road.HALT_X,.0001,"family door at the halt")
	t.near(Train.middle(1),-17.575,.0001,"same place at the platform")
	var a := Motion.new(1.)
	var b := Motion.new(-1.)
	var low := INF
	var high := -INF
	var errors := PackedFloat32Array()
	errors.resize(11)
	for n in range(-720,721):
		var d := Motion.DRIVER*TAU*n/360.
		a.solve(d)
		b.solve(d)
		for m: Motion in [a,b]:
			low = minf(low,m.crosshead.x)
			high = maxf(high,m.crosshead.x)
			var diff := [m.crosshead.y-Motion.DRIVER,m.crosshead.distance_to(m.pin)-Motion.MAIN,
				m.eccentric.distance_to(m.rocker)-Motion.RETURN,m.rocker.distance_to(Motion.PIVOT)-Motion.REACH,
				m.top.distance_to(m.die)-Motion.RADIUS,m.drop.distance_to(m.toe)-Motion.UNION,
				m.top.distance_to(m.toe)-Motion.LEVER,m.valve.y-Motion.VALVE,m.top.distance_to(m.valve)-Motion.LAP,
				m.offset.length()-Motion.CRANK,a.offset.dot(b.offset)]
			for i in diff.size():
				errors[i] = maxf(errors[i],absf(diff[i]))
	t.note("maximum errors in m (dot product in m²) "+str(errors))
	for i in errors.size():
		t.near(errors[i],.0,.000012,["piston height","connecting rod","eccentric rod","link pivot",
			"radius rod","union","combination lever","valve travel","lap","throw","quartering"][i])
	t.near(high-low,26.*.0254,.00001,"piston stroke from dead centre to dead centre")
	var train := Train.new()
	t.root.add_child(train)
	train.build()
	train.stand_at(Train.COMES)
	t.check(train.standing and train.sides.size()==2,"both sides are built on a stationary first frame")
	t.check(train.wheels.size()==4,"bogie, coupled set, tender and coaches")
	for i in 4:
		t.same(train.wheels[i].centres.size(),[2,3,3,16][i],"axle count")
	var near_side := train.sides[0]
	var initial := near_side.rod.transform
	for d: float in [-53.029,-1.8992,-.449,.0,.649,3.459,9.751,214.365,447.21]:
		train.travel(Vector2(d,3.),.0)
		t.check(not train.standing and not train.oil.visible,"the moving engine")
		# travel accepts a Godot Vector2. Measure slip against the actual
		# single-precision displacement received by every wheelset.
		t.near(train.position.x,d,.00002,"absolute travel in the scene")
		for w in train.wheels:
			var expected := Vector3(cos(-train.position.x/w.radius),sin(-train.position.x/w.radius),0)
			var contact := .0
			var slip := .0
			var upload := true
			for i in w.centres.size():
				var position := w.positions[i]
				contact = maxf(contact,position.origin.distance_to(Vector3(w.centres[i],w.radius,.0)))
				slip = maxf(slip,position.basis.x.distance_to(expected))
				# Godot's dummy RenderingServer always returns identity.
				if DisplayServer.get_name()!="headless":
					for m in w.meshes:
						upload = upload and m.get_instance_transform(i).is_equal_approx(position)
			t.near(contact,.0,.00001,"the tread rests on the rail")
			t.check(slip<.000001,"tyre slip at "+str(d)+" m was "+str(slip))
			if DisplayServer.get_name()!="headless":
				t.check(upload,"all wheel transforms reached the rendering server")
		for gear in train.sides:
			var hub: Vector3 = gear.rod.transform*Vector3(Motion.MAIN,.0,.0)
			t.near(hub.distance_to(gear.slide.position),.0,.00002,"big end to crosshead")
			t.near(gear.tie.position.distance_to(gear.rod.position),absf(gear.PISTON-gear.TIE),.00002,"tie and crank share one pin")
			t.near(gear.stem.position.y,Motion.VALVE,.00002,"slide in valve chest")
	train.stand_at(Train.LEAVES-4.3)
	t.check(near_side.rod.transform.is_equal_approx(initial),"a saved halt restores the same angle")
	train.stand_at(Train.COMES+Train.DRIP-.846-.41)
	var oil := train.oil.position
	train.stand_at(Train.COMES+Train.DRIP-.846-.07)
	t.check(train.oil.visible and train.oil.position.y<oil.y-.354,"the bead breaks free from the nut")
	train.queue_free()
	await t.process_frame
	await t.process_frame


static func watch(c: RefCounted) -> void:
	var m: Node = await c._train_start()
	if m==null:
		return
	var t: SceneTree = c.t
	var r: RefCounted = c.robot
	var s: Node = c.main.story
	m.clock.set_to(494.12)
	s.player.place(Vector3(14.911,Station.FLOOR+.04,50.201),-174.)
	await r.rest(.86)
	t.check(m.station.driver_here() and not Train.Crowd.is_here(m.train.crew,0),"the driver is here once")
	if not await r.use("engine"):
		return
	if not await r.until(func() -> bool: return m.watching and s.hud.prompt_text.contains("look away"),15.,"the middle wheel"):
		return
	t.check("engine" in m._said_once and not "engine_quiet" in m._said_once,"the driver explains the link")
	t.check(c.main.touch.is_lit("use"),"Use lights up to look away while the camera is locked")
	var start: float = m.clock.minute
	await r.rest(1.2)
	await r.tap(KEY_E)
	await r.rest(.364)
	t.check(not m.watching and s.player.can_move and s.player.can_look and not s.absorbed,"a glance can be cut short")
	t.check(m.lost>1. and m.lost<2. and m.clock.minute>start+1.,"only the minutes that passed")
	t.near(m.clock.rush,1.,.00001,"the clock continues from here")
	t.check(not str(r.heard).contains("counted the spokes"),"the rest of that thought is still to come")
	m.clock.set_to(515.722)
	r.face(Vector3(2.,1.696,49.))
	await r.rest(.98)
	t.check(not m.station.driver_here() and Train.Crowd.is_here(m.train.crew,0),"he has gone back to the cab")
	if not await r.use("engine"):
		return
	if not await r.until(func() -> bool: return m.watching,15.,"Kiran is still looking"):
		return
	t.check("engine_quiet" in m._said_once,"nobody speaks from an empty platform")
	await r.rest(.58)
	await r.tap(KEY_E)
	await r.rest(.28)
	t.check(m.train.standing and m.clock.minute<Train.LEAVES,"time to reach the coach")


## Compare the people at the destination and on a new start with
## every slot, not just the four relatives Kiran can talk to.
static func manifest(t: SceneTree, train: Train) -> Array:
	var crowd := train.get_node("Aboard")
	var people: Array = crowd.get_meta("each")
	t.same(people.size(),Station.BOARDING.size()+Station.TRAVELLERS.size(),"everyone who took this train")
	var result := []
	for i in people.size():
		var ticket: Array = Station.BOARDING[i] if i<Station.BOARDING.size() else []
		var one: Dictionary = people[i]
		t.check(one.here and (not one.has("post") or one.post.collision_layer==0),"a passenger at rest in the carriage")
		if not ticket.is_empty():
			var place := Station._in_train(ticket[2],ticket[3],ticket[4])
			t.near(one.at.distance_to(place),.0,.00002,"aboard in the same place")
		result.append(one.at)
	t.check(Train.Crowd.is_here(train.crew,0) and Train.Crowd.is_here(train.crew,1),"crew in the cab")
	return result


static func platform(t: SceneTree) -> void:
	var st := Station.new()
	t.root.add_child(st)
	st._build_people()
	var train := Train.new()
	st.add_child(train)
	st.train = train
	train.build()
	st._fill_train()
	st.boarding.fit(st)
	var b := st.boarding
	var driver := Vector3(14.4,1.91,51.75)
	var down := b.down
	for n in [down.first-.5,down.first+.13,down.last+.3,b.back.first+.1,b.back.last+.2]:
		train.stand_at(n)
		st.move_people(n,driver)
		var visible := int(st.driver_here())+int(Train.Crowd.is_here(train.crew,0))
		visible += int(down.actor!=null)+int(b.back.actor!=null)
		t.same(visible,1,"the same driver is on the steps, in the cab or on the platform")
	t.same(b.passengers.size(),18,"everyone due to board has a route")
	var nearest := INF
	var baggage := INF
	var post := INF
	var threshold := .0
	var cases := [
		Vector2(-17.2,50.),Vector2(-17.,49.2),Vector2(-16.4,50.6),
		Vector2(-3.,50.8),Vector2(-2.1,50.9),Vector2(-3.4,50.),
		Vector2(6.4,50.6),Vector2(6.9,49.6),Vector2(-26.2,50.7),
		Vector2(-25.405,50.9),Vector2(-26.6,49.9)]
	for w in b.passengers:
		t.check(w.first>Train.COMES and w.last<Train.LEAVES,"time to board")
		var slot: Array = Station.BOARDING[w.slot]
		var near := Train.door(slot[2],0)
		var far := Train.door(slot[2],1)
		for n in [w.first-.01,w.first+.01,w.door,w.last-.053,w.last+.03]:
			train.stand_at(n)
			st.move_people(n,driver)
			var people := int(Train.Crowd.is_here(st.waiting,w.who))+int(Train.Crowd.is_here(st.aboard,w.slot))+int(w.actor!=null)
			t.same(people,1,"never in two places or missing")
			t.same(st.has_boarded(w.who),n>=w.last,"a person on the steps has not yet reached their place")
			if n==w.door:
				threshold = maxf(threshold,minf(near.distance_to(w.here),far.distance_to(w.here)))
				t.check(w.here.x>Station.PLATFORM_WEST and w.here.x<Station.PLATFORM_EAST,"at a door beside the platform")
				t.check(w.actor!=null and w.actor.visible,"crossing in plain sight")
		# Sample every 50ms, checking stationary travellers as well as
		# other people heading for their own doors.
		for tick in ceili(w.total*20./w.speed)+1:
			var time := w.first*Train.SECONDS+tick*.05
			var p := w.sample(tick*.05*w.speed)
			var flat := Vector2(p.x,p.z)
			for other in b.passengers:
				if other!=w:
					var q := other.sample((time-other.first*Train.SECONDS)*other.speed)
					nearest = minf(nearest,p.distance_to(q))
			for case_at: Vector2 in cases:
				baggage = minf(baggage,flat.distance_to(case_at))
			for i in 9:
				post = minf(post,flat.distance_to(Vector2(-36.6+i*6.1,50.55)))
	t.note("closest centres in metres, passenger, baggage and post "+str([nearest,baggage,post]))
	t.check(nearest>.48 and baggage>.45 and post>.34,"room past people, luggage and pillars")
	t.near(threshold,.0,.00002,"every route uses an actual door")
	var spot := b._woman
	var when := (spot.first+spot.door)*.5
	st.move_people(when,driver)
	var then := spot.actor.transform
	var here := b.woman_position(train)
	st.move_people(spot.last+.41,driver)
	st.move_people(when,driver)
	t.check(spot.actor.transform.is_equal_approx(then) and here==b.woman_position(train),"return to the same step beside the trunk")
	st.let_go()
	var places := manifest(t,train)
	var arrival := Train.new()
	t.root.add_child(arrival)
	arrival.build()
	Station.passengers(arrival)
	t.same(manifest(t,arrival),places,"same people at Amritsar after a closed game")
	st.queue_free()
	arrival.queue_free()
	await t.process_frame
	await t.process_frame


## Distant buildings have no physics bodies. Check the rendered triangles
## all the way along both lines and the road, including the west approach
## where those buildings can share ground with the journey.
static func clearance(t: SceneTree) -> void:
	const East := preload("res://scripts/world/east.gd")
	const Fields := preload("res://scripts/world/detail/fields.gd")
	var city := East.new()
	t.root.add_child(city)
	city.build(false)
	var lines: Array = []
	t.near(East.ORIGIN.z+Road.PLATFORM,Train.TRACK,.00001,"primary track aligned into Amritsar")
	t.near(East.ORIGIN.z+Road.SIDING,Train.SECOND_TRACK,.00001,"westbound track aligned into Amritsar")
	for z: float in Train.BOTH_TRACKS:
		for offset: float in [-1.47,0.,1.47]:
			for high: float in [.46,1.45,3.61]:
				var a := Vector3(214.,high,z+offset)
				for x in [252.,274.,293.,314.,334.,420.,600.]:
					var b := Vector3(x,Road.grade(x)+high,z+offset)
					lines.append([a,b,"rail"])
					a = b
	for offset: float in [-2.28,.0,2.28]:
		var a := Fields.path(232.,offset)+Vector3.UP*1.4
		for x in [254.,287.,320.,357.,390.,404.]:
			var b := Fields.path(x,offset)+Vector3.UP*1.4
			lines.append([a,b,"road"])
			a = b
	var n := 0
	for place: Node in [city.outer.get_node("BeyondTheSidings"),city.get_node("OtherStreets")]:
		for item: MeshInstance3D in place.find_children("*","MeshInstance3D",true,false):
			var surface := item.mesh.generate_triangle_mesh()
			var local := item.global_transform.affine_inverse()
			for pair: Array in lines:
				var hit := surface.intersect_segment(local*pair[0],local*pair[1])
				if not hit.is_empty():
					t.check(false,"%s obstructs %s at %s" % [item.name,pair[2],item.to_global(hit.position)])
					break
			n += 1
	t.check(n>8,"sampled the actual skyline over both roads")
	city.queue_free()
	await t.process_frame
