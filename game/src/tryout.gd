extends Node
## Desktop checks. TOUCH=1 plays the whole build with a simulated finger.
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
			for id in g.build.c: if g.build.c[id].visible: g.build.c[id]._physics_process(0.016)
			if g.act and not g.act is Acts.Show: g.act.tick(0.016)
		if g.act is Acts.Show: g.act.tick(g.act.secs * 0.5)
		RenderingServer.render_loop_enabled = true
		await _snap("%s/%02d-%d.png" % [where, i, n])
	print("draws %d, triangles %d" % [RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
	get_tree().quit()


func _snap(file: String) -> void:
	g.look = g.want.duplicate(); await _wait(3)
	get_viewport().get_texture().get_image().save_png(file)


func _touch(at: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new(); e.position = at; e.pressed = down; _last = at; g._unhandled_input(e)

func _move(at: Vector2) -> void:
	var e := InputEventScreenDrag.new(); e.position = at; e.relative = at - _last; _last = at; g._unhandled_input(e)

func _fail(why: String) -> void:
	print("TOUCH FAILED at step %d action %d (%s): %s" % [g.index + 1, g.act_i + 1, g.hint.text, why]); get_tree().quit(1)


## Pushes along the path of an action until it is done, the way a finger follows the arrow.
func _push(a, path: Callable, most := 260) -> bool:
	for n in most:
		if a.done: return true
		var u: Vector2 = a.on_screen(path.call(minf(a.t + 0.04, 1.0))) - a.on_screen(path.call(minf(a.t, 0.96)))
		_move(_last + (u.normalized() if u.length() > 1.6 else Vector2.DOWN) * 9); await _wait(1)
	return a.done


func _play() -> void:
	Engine.max_fps = 0
	g.start_at(int(OS.get_environment("FROM")))
	var started := Time.get_ticks_msec(); var size: Vector2 = g.view_size
	while not g.finished:
		await _wait(1)
		for i in 400: # wait for the camera and for the action to be ready
			if g._wait <= 0.0 and g.look.at.distance_to(g.want.at) < 0.15 and absf(g.look.yaw - g.want.yaw) < 0.006 and absf(g.look.dist - g.want.dist) < 0.3 and absf(g.look.tilt - g.want.tilt) < 0.006: break
			await _wait(1)
		var a = g.act
		if a == null: break
		if OS.get_environment("LOUD") != "": print("%d.%d %s" % [g.index + 1, g.act_i + 1, a.hint])
		await _wait(25)
		if a is Acts.Place:
			var was: int = a.turns; var need: int = (a.full_turn - a.turns) % a.full_turn if a.refuse != "" else 0
			for i in need:
				var m: Vector2 = a.on_screen(a.node.global_transform * a.box.get_center()); _touch(m, true); await _wait(2); _touch(m, false); await _wait(25)
			if a.turns % a.full_turn != 0: return _fail("could not turn it, %d to %d" % [was, a.turns])
			var from: Vector2 = a.on_screen(a.node.global_transform * a.box.get_center())
			if not Rect2(Vector2(40, 200), size - Vector2(80, 700)).has_point(from): print("  note: step %d action %d waits at %s, under the text or off the screen" % [g.index + 1, g.act_i + 1, from])
			var goal: Vector2 = a.on_screen(a.path(0.0))
			_touch(from, true)
			if not a.held: return _fail("could not pick it up")
			for i in range(1, 41):
				if a.railed: break
				_move(from.lerp(goal, i / 38.0)); await _wait(1)
			if not a.railed: return _fail("never lined up")
			if not await _push(a, a.path): return _fail("stuck at %.2f" % a.t)
			_touch(_last, false)
		elif a is Acts.Take or a is Acts.Swing or a is Acts.Peel:
			_touch(a.on_screen(a.path(a.t)), true)
			if not a.held: return _fail("could not grab it")
			if not await _push(a, a.path): return _fail("stuck at %.2f" % a.t)
			_touch(_last, false)
		elif a is Acts.Screws:
			var tries := 0; var s: Vector2 = a.on_screen(g.driver.global_transform * Vector3(0, 0, 11)) if not a.fingers else a.on_screen(a._at(0))
			for i in a.list.size():
				if not Rect2(Vector2(20, 180), size - Vector2(40, 640)).has_point(a.on_screen(a._at(i))): print("  note: step %d action %d screw %d is at %s" % [g.index + 1, g.act_i + 1, i, a.on_screen(a._at(i))])
			if not a.fingers:
				_touch(s, true)
				if not a.held: return _fail("could not pick up the screwdriver")
			while not a.done and tries < 40:
				tries += 1; var i: int = a.turn.find(a.turn.min())
				if a.first >= 0 and a.turn[a.first] < 1.0: i = a.first
				var to: Vector2 = a.on_screen(a._at(i))
				if a.fingers: _touch(to, true)
				else: _move(to - a.grip)
				var before: float = a.turn[i]
				for n in 120:
					await _wait(1)
					if a.done or a.turn[i] >= 1.0 or (n > 4 and a.turn[i] == before): break
					before = a.turn[i]
				if a.fingers: _touch(to, false)
			if not a.done: return _fail("screws %s" % [a.turn])
			_touch(_last, false)
		elif a is Acts.Paste:
			_touch(a.on_screen(a.blob.global_position), true)
			while a.amount < 0.5: await _wait(1)
			_touch(_last, false)
		elif a is Acts.Press:
			for i in a.spots.size():
				_touch(a.on_screen(a.parent.global_transform * a.spots[i]), true)
				for n in 80:
					if a.hit[i] >= 1.0: break
					await _wait(1)
				_touch(_last, false); await _wait(2)
		elif a is Acts.Tap:
			for s in a.spots:
				if a.done: break
				_touch(a.on_screen(a.parent.global_transform * (s[0] as Vector3)), true); _touch(_last, false); await _wait(4)
		elif a is Acts.Page:
			for k in 2: (g.page.find_child("Go", true, false) as Button).pressed.emit()
		for i in 700:
			if g.act != a: break
			await _wait(1)
		if g.act == a: return _fail("did not finish")
	var bend := 0.0; var worst := ""
	for id in g.build.c:
		var d: float = g.build.c[id].bend()
		if d > bend: bend = d; worst = id
	print("sharpest bend %d degrees (%s)" % [rad_to_deg(bend), worst])
	print("TOUCH OK, %d steps" % g.build.steps.size() if g.finished else "TOUCH FAILED"); get_tree().quit()
