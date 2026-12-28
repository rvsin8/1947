extends RefCounted
## The memory is optional and belongs to this playthrough. Use the normal
## input path, including a change of device between the two yards.
const Mill := preload("res://scripts/story/mill.gd")
const Doings := preload("res://scripts/story/doings.gd")
const Save := preload("res://scripts/core/save_game.gd")
const Controls := preload("res://scripts/core/controls.gd")


static func motion(t: SceneTree) -> void:
	var last := 0.
	var fastest := 0.
	for i in 601:
		var now := Mill.travel(Mill.HOLD*i/600.)
		t.check(now>=last and now<=1.,"one direction through the stroke")
		fastest = maxf(fastest,(now-last)*600./Mill.HOLD)
		last = now
	t.near(last,1.,.00001,"one revolution")
	t.near(Mill.travel(Mill.TAKE),.0,.00001,"still while she takes hold")
	t.check(fastest<.79,"a human speed")
	var d := Doings.new()
	for word in ["mouse","home","again","together"]:
		d.mill = word
		d.from_save(JSON.parse_string(JSON.stringify(d.to_save())))
		t.same(d.mill,word,"the mouse's whereabouts")
	for bad: Variant in [null,3,{},"away",["again"]]:
		d.mill = "mouse"
		d.from_save({"mill":bad})
		t.same(d.mill,"","no invented memory")


static func _button(down: bool) -> void:
	var button := InputEventJoypadButton.new()
	button.button_index = JOY_BUTTON_X
	button.pressed = down
	Input.parse_input_event(button)


static func _low(c: RefCounted, east := false) -> bool:
	if not await c.plays.offer("mill",25.):
		return false
	var r: RefCounted = c.robot
	var m: Node3D = c.main.story.crossing.east.mill if east else c.main.story.stage.mill
	await r.rest(.42)
	r.face(m.eyes())
	await r.rest(.14)
	if not c.t.check(c.main.hud.prompt_text.contains("low"),"a standing child cannot reach it"):
		print("   standing ",c.main.hud.prompt_text," from ",r.at()-m.global_position)
		return false
	await r.tap(KEY_C)
	await r.rest(.48)
	r.face(m.eyes())
	await r.rest(.14)
	return c.t.check(c.main.player.crouching and c.main.hud.prompt_text.contains("mill"),"the handle within reach")


static func july(c: RefCounted) -> void:
	var t: SceneTree = c.t
	motion(t)
	await c.start_game()
	await c.jump("radio")
	var s: Node = c.main.story
	var r: RefCounted = c.robot
	var wheel: Node3D = s.stage.mill
	if not await c.plays.offer("shop_game"):
		return
	if not await r.go([Vector2(1.7,2.11),Vector2(3.373,1.859)],.115) or not await _low(c):
		return
	r.press(KEY_E)
	await r.rest(.71)
	r.release(KEY_E)
	var dropped: float = wheel.turns
	await r.rest(.48)
	var first: float = wheel.turns
	t.check(first>dropped and first<Mill.CATCH,"a short push coasts to rest before the squeak")
	t.check(s.doings.mill=="" and not wheel.hand.visible and not s.speaking,"she can let go")
	t.check("mill_push" in s.sounds.played and "mill_squeak" not in s.sounds.played,"the lower stone grinds first")
	# A new push begins where she left the handle, not at the beginning.
	r.press(KEY_E)
	var catch := -1.
	var grab := .0
	for i in 127:
		await r.step()
		if "mill_squeak" in s.sounds.played and catch<.0:
			catch = wheel.turns
		if i in range(20,111):
			var hold: Vector3 = wheel.runner.to_global(wheel.HANDLE)
			grab = maxf(grab,hold.distance_to(wheel.hand.hand.global_position))
	r.release(KEY_E)
	t.near(catch,Mill.CATCH,.015,"the same point on the stone")
	t.near(wheel.turns,first+1.,.0001,"one full turn after letting go")
	t.check(grab<.004,"the palm follows the handle")
	t.check(s.speaking and s.sounds.played.count("mill_squeak")==1,"one squeak per revolution")
	await r.until(func() -> bool: return not s.speaking,31.,"the mouse's bed")
	t.check(s.doings.mill=="mouse" and s.doings.tea.is_empty(),"a family memory costs no tea")
	var saved := Save.read()
	t.check(saved.doings.get("mill")=="mouse","the memory was saved")
	await c._continue(saved)
	t.check(c.main.story.doings.mill=="mouse","she still knows on returning to July")
	if not await c.plays.offer("shop_game"):
		return
	c.main.player.place(Vector3(2.11,.0,1.72),.0)
	await c.robot.use("shop_game")
	await c.robot.rest(.26)
	t.check(c.main.story.speaking and c.main.story.spots.all(func(at: RefCounted) -> bool: return at.id!="mill"),
			"the child does not grind grain with a cup in hand")


static func august(c: RefCounted) -> void:
	var m: Node = await c._train_start()
	var s: Node = c.main.story
	var t: SceneTree = c.t
	s.doings.mill = "mouse"
	c.main.player.place(Vector3(3.39,.0,1.82),.0)
	if not await _low(c):
		return
	var when: float = m.clock.minute
	_button(true)
	await c.robot.rest(Mill.HOLD+.16)
	_button(false)
	await c.robot.rest(.27)
	t.check(m.clock.minute>when,"the train does not wait for the hand mill")
	t.check(c.main.story.doings.mill=="home","she heard it from the other side of the yard")
	await c.robot.until(func() -> bool: return not s.speaking,12.,"mind the house")
	t.same(Save.read().doings.get("mill"),"home","a promise at the door")


static func october(c: RefCounted) -> void:
	var t: SceneTree = c.t
	var saved: Dictionary = c.arrival("five")
	saved.journey.merge({"step":"tap","elapsed":159.0,"copied":"first","claim":"quiet"},true)
	saved.doings["mill"] = "home"
	await c._continue(saved)
	if not await c.plays.offer("mill"):
		return
	if not await c.plays.east_walk([Vector2(4.58,-26.7),Vector2(3.866,-28.063)]) or not await _low(c,true):
		return
	var s: Node = c.main.story
	await c.robot.use("mill")
	await c.robot.until(func() -> bool: return not s.speaking,12.,"once more")
	t.check("mill_squeak" not in s.sounds.played and "little_squeak" not in s.sounds.played,
			"the mill here has no squeak")
	t.check(s.doings.mill=="again" and s.journey.answer=="","the sister asks, the player decides")
	saved = Save.read()
	t.same(saved.doings.get("mill"),"again","remember her question")
	await c._continue(saved)
	if not await _low(c,true):
		return
	s = c.main.story
	var r: RefCounted = c.robot
	var edge: Vector2 = t.root.get_visible_rect().size*Vector2(.1,.72)
	r.finger(2,edge,true)
	await r.rest(.19)
	r.finger(2,edge,false)
	await r.rest(.15)
	t.check(Controls.touching() and c.main.touch.shown() and c.main.touch.is_lit("use"),"find it by touch")
	var where: Vector2 = c._touch_button("use")
	r.finger(1,where,true)
	await r.rest(Mill.HOLD+.11)
	r.finger(1,where,false)
	await r.rest(.21)
	t.check("little_squeak" in s.sounds.played and "mill_squeak" not in s.sounds.played,"the answer comes from the girl")
	t.check("( A squeak from the table. )" in r.heard,"a caption to locate her")
	await r.until(func() -> bool: return not s.speaking,17.,"I saw your mouth move")
	t.check(s.doings.mill=="together" and s.doings.tap=="three","the cup secret is still there")
	# With the July moment missed, the same mill is still usable.
	saved.doings.erase("mill")
	await c._continue(saved)
	if not await _low(c,true):
		return
	s = c.main.story
	await c.robot.use("mill")
	t.check("mill_pull" in s.sounds.played and "little_squeak" not in s.sounds.played and
		s.doings.mill=="" and not s.speaking,"the family cannot remember something they missed")
