extends RefCounted
## Only a small strip of the post fits. Its height is set when she
## brings the side of the pencil down. No trip to the market stops time.
const Street := preload("res://scripts/world/landmarks/footbridge.gd")
const Post := Street.Door
const Settings := preload("res://scripts/core/settings.gd")
const WHILE := ["notice","pump","cup","entrust","pass","door"]
const REACH := 1.38
const READ := .889
const SLIDE := .206
const TIME := 2.51
const FINISH := TIME+1.426
var phase := ""
var age := .0
var level := .955
var taken := -1.
var before := Vector3.ZERO
var turn := Vector2.ZERO
var named := false
var lifted := false
var _last := -1


func keep() -> Dictionary:
	var save := {"taken":taken,"named":named,"lifted":lifted}
	if phase!="":
		save["hand"] = [phase,age,level,before.x,before.y,before.z,turn.x,turn.y]
	return save


static func _number(n: Variant) -> bool:
	return (n is float or n is int) and is_finite(n)


func restore(value: Variant, spot: Array, step: String) -> void:
	if value is not Dictionary or step=="arrive":
		return
	var got: Variant = value.get("taken")
	if _number(got) and got>=Post.LOWER and got<=Post.UPPER:
		taken = got
		named = value.get("named") is bool and value.named
		lifted = step in ["tap","book","leave","done"] and value.get("lifted") is bool and value.lifted
	if step not in WHILE or step=="cup" or spot.size()!=4:
		return
	var v: Variant = value.get("hand")
	if v is not Array or v.size()!=8 or v[0] not in ["raise","place","rub"]:
		return
	for i in range(1,8):
		if not _number(v[i]):
			return
	if v[1]<0. or v[1]>FINISH or v[2]<Post.LOWER or v[2]>Post.UPPER or absf(v[6])>2099. or absf(v[7])>1.58:
		return
	var saved := Vector3(v[3],v[4],v[5])
	var feet := Vector3(spot[0],.0,spot[1])
	if saved.distance_to(Street.POST)>REACH+.14 or feet.distance_to(Street.POST)>REACH+.14:
		return
	if saved.x>Street.MARKET.x-.13 or saved.x<Street.POST.x-REACH-.12 or absf(saved.y)>.073:
		return
	if v[0]=="rub":
		if taken<.0 or not is_equal_approx(v[2],taken):
			return
	elif taken>=.0:
		return
	phase = v[0]
	age = v[1]
	level = v[2]
	before = saved
	turn = Vector2(v[6],v[7])
	_last = floori(age*5.) if phase=="rub" else -1


func register(c: Node) -> void:
	if c.j.step not in WHILE or taken>=.0:
		return
	var target: Vector3 = c.east.to_global(Street.POST+Vector3.UP*1.051)
	var prompt := "look at the cuts in the doorpost" if c.j.step!="cup" else "look at the bird"
	c.story.add_spot("salma",prompt,target,_start.bind(c)).reaching(REACH).only(func() -> bool: return taken<.0 and phase=="")


func _start(c: Node) -> void:
	var s: Node = c.story
	if c.j.step=="cup":
		s.think("I need both hands. I'll take Sakina her water first.")
		return
	if phase!="" or taken>=.0:
		return
	before = c.east.to_local(s.player.global_position)
	turn = Vector2(s.player.yaw,s.player.pitch)
	phase = "raise"
	age = .0
	_last = -1
	_enter(c)
	s.sounds.play("paper")
	var known := knows(s)
	var line := "Salma's door. The pencil went right into the wood." if known else "Somebody grew up here. Six cuts, all on one side."
	s.hud.hint(line,5.6)
	c.checkpoint()


static func knows(s: Node) -> bool:
	return s.doings.measure in ["spool","mark","declined"] or s.doings.impressions.y>=.0 or s.doings.farida or "salma" in s.journey.talked


func resume(c: Node) -> void:
	c.east.south.door.empty(taken>=.0)
	if phase!="":
		_enter(c)


func _enter(c: Node) -> void:
	var s: Node = c.story
	s.speaking = true
	s.hud.hands_busy = true
	s.player.velocity = Vector3.ZERO
	s.player.can_move = false
	s.player.can_look = false
	_pose(c)


func _pose(c: Node) -> void:
	var post: Post = c.east.south.door
	var reach := smoothstep(.0,READ,age) if phase=="raise" else 1.
	var put := smoothstep(.48,1.297,age) if phase=="raise" else 1.
	var rub := -.1
	var take := .0
	if phase=="rub":
		rub = clampf((age-.176)/TIME,-.1,1.08)
		take = smoothstep(TIME+.185,TIME+.51,age)
		put -= smoothstep(TIME+.74,FINISH,age)
	var player: Node = c.story.player
	var there := post.to_global(Post.HERE+Post.NEAR)
	player.global_position = c.east.to_global(before).lerp(there,reach)
	player.yaw = lerp_angle(turn.x,-PI*.5,reach)
	var lift := -.39 if Settings.steady_view else -.39+(level-.967)*1.32
	player.pitch = lerpf(turn.y,lift,reach)
	player.seat_eye = lerpf(1.4,1.157,reach)
	post.hold(level,put,rub,take,c.j.cuff=="down")


func _finish(c: Node) -> void:
	var s: Node = c.story
	c.east.south.door.release(taken>=.0)
	phase = ""
	s.player.seat_eye = 0.
	s.player.can_move = true
	s.player.can_look = true
	s.speaking = false
	s.hud.hands_busy = false
	s.hud.prompt("")
	s.hud.drop_hint()
	c.checkpoint()
	if taken>=.0:
		s.sounds.play("paper")
		var first: int = Post.caught(taken)[0]
		if not named:
			s.think("I folded the paper along the grain. That was how the wood went.")
		elif first>=4 and s.doings.measure in ["mark","spool"]:
			s.think("She's taller now. Even if I take a bit off for her plait.")
		elif first==0:
			s.think("I can just reach the first one with my knee.")
		else:
			s.think("I'll keep it flat till I find a book to put it in.")


func tick(c: Node, dt: float) -> void:
	if phase=="":
		return
	age += dt
	match phase:
		"raise":
			if age>1.32:
				age = .0
				phase = "place"
		"place":
			age = minf(1.,age)
		"rub":
			var beat := floori(age*5.)
			if beat!=_last and beat%2==1 and age<TIME+.23:
				c.story.sounds.play("pencil",null,-5.)
			_last = beat
			if age>FINISH:
				_finish(c)
				return
	_pose(c)


func offer(c: Node, dt: float) -> void:
	var s: Node = c.story
	if phase!="place":
		s.hud.prompt("")
		return
	var dy := Input.get_axis("move_back","move_forward")
	var dx := Input.get_axis("move_left","move_right")
	if absf(dy)>.16:
		level = clampf(level+dy*dt*SLIDE,Post.LOWER,Post.UPPER)
	var n := Post.caught(level).size()
	var marks: String = ["","one line","two lines","three lines"][n]
	s.hud.prompt("E: rub "+marks+"  ·  Up or down to slide  ·  Sideways to leave")
	if age<.15:
		return
	if absf(dx)>.71 and absf(dy)<.22:
		_finish(c)
	elif s._use_now:
		phase = "rub"
		age = .0
		taken = level
		named = knows(s)
		c.checkpoint()
