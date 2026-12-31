extends Node
## Desktop checks. TOUCH=1 plays the whole build with a simulated thumb: only taps and still holds.
## SHOT=folder saves pictures; STEPS=3,7:2 picks steps (and actions within them), otherwise the first view of each step.

var g: Node3D
var _last := Vector2.ZERO


func _ready() -> void:
	if OS.get_environment("TOUCH") == "bends": _bends(); return
	if OS.get_environment("SHOT") != "": _pictures(OS.get_environment("SHOT"))
	else: _play()


## How sharply each cable bends once it has come to rest, for a few lengths.
func _bends() -> void:
	for id in g.build.c:
		var q: Cable = g.build.c[id]; var out := []
		for extra in [0.0, 2.0, 4.0, 7.0]:
			q.slack += extra; q.fit_length(q.plug_at); q.reset(); q.slack -= extra
			for i in 160: q.step()
			out.append("%d" % rad_to_deg(q.bend()))
		print("%s slack %.1f: %s" % [id, q.slack, ", ".join(out)])
	get_tree().quit()


func _wait(n: int) -> void:
	for i in n: await get_tree().process_frame


func _pictures(where: String) -> void:
	var list := OS.get_environment("STEPS").split(",", false)
	if list.is_empty():
		for i in g.build.steps.size(): list.append(str(i))
	await _wait(3)
	if OS.get_environment("STEPS") == "": await _snap(where + "/front.png")
	for q in list:
		var i := int(q.split(":")[0]); var n := int(q.split(":")[1]) if ":" in q else 0
		g.start_at(i)
		for k in n:
			var a = g.act; a.finish(); g.act_i += 1; g._begin()
		RenderingServer.render_loop_enabled = false
		for k in 70: # lets parts and cables come to rest without drawing
			for id in g.build.c: if g.build.c[id].visible: g.build.c[id]._process(0.0167)
			if g.act and not g.act is Acts.Show: g.act.tick(0.016)
		if g.act is Acts.Show: g.act.tick(g.act.secs * 0.5)
		RenderingServer.render_loop_enabled = true
		await _snap("%s/%02d-%d.png" % [where, i, n])
	print("draws %d, triangles %d" % [RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
	get_tree().quit()


func _snap(file: String) -> void:
	g.look = g.want.duplicate(); g.moved(); await _wait(6)
	get_viewport().get_texture().get_image().save_png(file)


func _touch(at: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new(); e.position = at; e.pressed = down; g._unhandled_input(e)

func _tap(at: Vector2) -> void:
	_touch(at, true); await _wait(3); _touch(at, false)

func _fail(why: String) -> void:
	print("TOUCH FAILED at step %d action %d (%s): %s" % [g.index + 1, g.act_i + 1, g.hint.text, why]); get_tree().quit(1)


## Everything to tap has to be on the screen, above the words and within reach of a thumb.
func _in_reach(a, at: Vector3, what: String) -> Vector2:
	var q: Vector2 = a.on_screen(at); var size: Vector2 = g.view_size
	if not Rect2(Vector2(40, 190), size - Vector2(80, 190 + size.y * 0.24)).has_point(q): print("  note: step %d action %d: %s is at %s of %s" % [g.index + 1, g.act_i + 1, what, q.round(), size])
	return q


func _play() -> void:
	Engine.max_fps = 0
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED; get_window().size = Vector2i(1080, 2340)
	await _wait(2); g.start_at(int(OS.get_environment("FROM"))); var began := Time.get_ticks_msec(); var shown := 0
	while not g.finished:
		await _wait(1)
		for i in 400: # wait for the camera and for the action to be ready
			if g._wait <= 0.0 and g.look.at.distance_to(g.want.at) < 0.15 and absf(g.look.yaw - g.want.yaw) < 0.006 and absf(g.look.dist - g.want.dist) < 0.3 and absf(g.look.tilt - g.want.tilt) < 0.006: break
			await _wait(1)
		var a = g.act
		if a == null: break
		if OS.get_environment("LOUD") != "": print("%d.%d %s" % [g.index + 1, g.act_i + 1, a.hint])
		await _wait(20)
		if a is Acts.Place:
			if not a.others.is_empty(): # a wrong place must be refused and must not swallow the right one
				await _tap(a.on_screen(a.wrong_spot(a.others[0]))); await _wait(3)
				if a.going: return _fail("went into the wrong place")
				if a.close_up: print("  the closest wrong place is %d points away" % a.others.map(func(o): return a.on_screen(a.wrong_spot(o)).distance_to(a.on_screen(a.spot()))).min())
			if a.refuse != "":
				for i in 4:
					if a.turns % a.full_turn == 0: break
					await _tap(a.on_screen(a.node.global_transform * a.box.get_center())); await _wait(25)
				if a.turns % a.full_turn != 0: return _fail("could not turn it")
			await _tap(_in_reach(a, a.spot(), "the slot"))
			if not a.going and not a.done: return _fail("a tap on the slot did nothing")
		elif a is Acts.Glide: await _tap(_in_reach(a, a.spot(), "the spot"))
		elif a is Acts.Screws:
			for i in a.list.size(): _in_reach(a, a._at(i), "screw %d" % i)
			var mid: Vector2 = Vector2(g.view_size.x * 0.7, g.view_size.y * 0.8) # nowhere near a screw
			await _tap(mid); await _wait(60)
			if a.at < 1: return _fail("a tap did not drive a screw")
			if not a.done:
				_touch(mid, true)
				for i in 1500:
					if a.done: break
					await _wait(1)
				_touch(mid, false)
		elif a is Acts.Press:
			for i in a.spots.size(): await _tap(_in_reach(a, a.parent.global_transform * a.spots[i], "spot %d" % i)); await _wait(20)
		elif a is Acts.Paste:
			_touch(Vector2(500, 1200), true)
			while a.amount < 0.5: await _wait(1)
			_touch(Vector2(500, 1200), false)
		elif a is Acts.Tap:
			var n: int = a.spots.size()
			for i in n:
				if a.done: break
				await _tap(_in_reach(a, a.parent.global_transform * a.spots[i][0], "spot %d" % i)); await _wait(8)
		elif a is Acts.Page:
			for i in 2:
				(g.page.find_child("Go", true, false) as Button).pressed.emit(); await _wait(4)
		for i in 900:
			if a.done: break
			await _wait(1)
		if not a.done: return _fail("not finished")
		await _wait(2)
	var top := 0.0; var who := ""
	for id in g.build.c:
		if g.build.c[id].bend() > top: top = g.build.c[id].bend(); who = id
	print("sharpest bend %d degrees (%s)" % [rad_to_deg(top), who])
	print("TOUCH OK, %d steps, %d s" % [g.build.steps.size(), (Time.get_ticks_msec() - began) / 1000]); Models.forget(); get_tree().quit()
