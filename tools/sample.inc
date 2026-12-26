
# The test driver asks the renderer to draw selected frames only. No reshoot,
# camera move, lighting adjustment or removal of the interface.
var _photos := {}
var _last_book := -1

func _record() -> void:
	if not is_instance_valid(main) or main.get_viewport().disable_3d and main.at==2 and not main.story.reading():
		return
	var label := ""
	if main.at==0 and main.cover!=null and main.cover._seconds>0.94:
		label = "cover"
	elif main.at == 1 and _steps in [1424,2076,3175]:
		label = "opening-"+str(_steps)
	elif main.at==2 and is_instance_valid(main.story):
		var s: Node = main.story
		if s.reading() and s._ending.open_pages._fade>0.58 and not s._ending.open_pages._leaving:
			label = "letter-"+str(s._ending.open_pages.page)
		elif s.beat=="passage" and s.passage.live:
			var trip: RefCounted = s.journey.road
			if s.journey.by_rail():
				for t in [25,48,75,97,123]:
					if absf(trip.time-float(t))<0.018:
						label = "ride-"+str(t)
			else:
				for mark in [35,79,129,166,210,227,269,350,387]:
					if absf(at().x-mark)<0.04:
						label = "walking-"+str(mark)
		elif s.beat=="crossing":
			if main.hud.spoken!="" and main.hud._spoken_for-main.hud._spoken_left>0.23 and s.journey.step in ["arrive","entrust","pass","home","book","leave"]:
				label = "east-"+s.journey.step
			if s.reply!=null and s.reply.is_inside_tree() and s.reply._age>=0.27:
				label = "reply-"+s.journey.step
		elif s.beat=="train" and s.morning!=null and not s.morning.how.is_empty():
			label = "leaving"
		elif main.hud!=null and main.hud.lids.closure<0.01 and main.hud.spoken!="" and main.hud._spoken_for-main.hud._spoken_left>0.23:
			label = s.beat
	if label.is_empty() or _photos.has(label):
		return
	_photos[label]=true
	var begin := Time.get_ticks_msec()
	RenderingServer.force_draw(false)
	RenderingServer.force_draw(false)
	var image := tree.root.get_texture().get_image()
	var result := image.save_png(OS.get_environment("CROSSING_VIEWS").path_join(label+".png"))
	var calls := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	var primitives := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
	print("  Sampled ",label,"   step ",_steps,"   draw calls ",calls,"   primitives ",primitives,"   ms for two draws and PNG ",Time.get_ticks_msec()-begin,"   result ",result)
