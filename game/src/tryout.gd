extends Node
## Desktop checks. TOUCH=1 plays the whole build with a simulated thumb.
## SHOT=folder saves pictures; STEPS=3,7:2 picks steps (and actions within them), otherwise the first view of each step. HELD=1 shows them half way.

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
	Parts.apply(Parts.samples()[int(OS.get_environment("PART"))]); g.faults.made = {}
	var list := OS.get_environment("STEPS").split(",", false); RenderingServer.render_loop_enabled = false
	if list.is_empty():
		for i in g.build.steps.size(): list.append(str(i))
	await _wait(3)
	if OS.get_environment("STEPS") == "": await _snap(where + "/front.png")
	for q in list:
		if "=" in q: await _scene(q, where); continue
		var i := int(q.split(":")[0]); var n := int(q.split(":")[1]) if ":" in q else 0
		g.start_at(i)
		for k in n:
			var a = g.act; a.finish(); g.act_i += 1; g._begin()
		for k in 70: # lets parts and cables come to rest without drawing
			for id in g.build.c: if g.build.c[id].visible: g.build.c[id]._process(0.0167)
			g.build.follow()
			for h in g.build.hoses: h._process(0.0167)
			if g.act and not g.act is Acts.Show: g.act.tick(0.016)
		if g.act is Acts.Show: g.act.tick(g.act.secs * 0.5)
		if OS.get_environment("HELD") != "": _hold_half()
		await _snap("%s/%02d-%d.png" % [where, i, n])
	print("draws %d, triangles %d" % [RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
	get_tree().quit()


## The moment in the middle of an action: a part over its slot, a screw or a lever half way.
func _hold_half() -> void:
	var a = g.act; g.look = g.want.duplicate(); g.cam.transform = g._pose(g.look); g.cam.v_offset = g.look.dist * g.SHIFT
	if a is Acts.Place:
		a.held = true; a._moved = true; a.grip = Vector3.ZERO if a.lift == 0.0 else a._mid() - a._aim(); a.move(a.on_screen(a.spot()) + Vector2(0, a.lift), Vector2.ZERO)
		for k in 40: a.tick(0.016)
	elif a is Acts.Pull: a.held = true; a.t = 0.5; a.apply()
	elif a is Acts.Screws:
		a.held = true; a.tip = a.on_screen(a._at(0))
		for k in 20: a.tick(0.016)
	if a is Acts.Plug:
		for k in 60: a.cable._process(0.0167)


## Pages and faults: shop=, check=caseS, options=gpu, next=8, report=, hunt=cpu:failed (or :look, :close, :fix, :bios)
func _scene(q: String, where: String) -> void:
	var what := q.split("=")[0]; var how := q.split("=")[1]; g.close_page()
	match what:
		"front":
			Parts.apply(Parts.samples()[int(how)]); g._reset_parts(); g.front_page(); g.look = g.want.duplicate()
			for k in 90:
				for c in g.build.c: if g.build.c[c].visible: g.build.c[c]._process(0.0167)
				g.build.follow()
				for h in g.build.hoses: h._process(0.0167)
		"shop": Screens.shop(g, Parts.pick.duplicate())
		"check": var p := Parts.pick.duplicate(); p["case"] = how; p.cooler = "twin"; p.cpu = "cpuC"; Screens.shop(g, p, true)
		"options": # options=gpu or options=gpu:gpuB, which opens that one
			var part := how.split(":"); Screens.options(g, Parts.pick.duplicate(), part[0])
			if part.size() > 1: (g.page.find_child(part[1], true, false).get_meta("tap") as Callable).call()
		"next": g.practice = true; g.start_at(int(how)); g.look = g.want.duplicate()
		"report": Screens.report(g, ["The headphone jack at the front is dead: its cable isn’t plugged in."], {"Chose “Fit the memory” when “Place the processor” comes first.": 1, "It’s the wrong way round.": 3}, true)
		"which": g.start_hunt(); g.faults.made.clear(); (g.act as Faults.Boot)._press(); g.act.look(); g.act._which_part()
		"use":
			g.faults.made.clear(); g.start_at(g.build.steps.size() - 1); for a in g.build.steps[-1].acts: a.finish()
			g._all_done(); if how == "on": g.use_pc()
			for k in 70: for c in g.build.c: if g.build.c[c].visible: g.build.c[c]._process(0.0167)
		"hunt":
			var id := how.split(":")[0]; var stop := how.split(":")[1]; if id.begins_with("disk") or id.begins_with("roof"): Parts.pick.disk = "diskF" if OS.get_environment("HDD") != "" else "diskB"; Parts.pick.roof = "roofB"; Parts.apply(Parts.pick)
			g.start_hunt(); g.faults.made.clear(); g.faults.broken.clear()
			if id != "ok": g.faults.put(id.replace("-", "="))
			g.start_at(g.step_of("First start")); g.act_i = 2; g._begin(); g._power_now(0.0); var b: Faults.Boot = g.act; b._press(); g._power_now(1.0 if b.s.stage > 1 else 0.0)
			for k in 700:
				if b.state != "waking": break
				b.tick(0.016); g.monitor._process(0.016)
			_monitor_to(b, stop)
			if stop in ["look", "close", "fix"]:
				b.look()
				g._power_now(0.0)
				if stop != "look":
					var at: String = b.f.places(b.s.stage).filter(b.f.wrong_at)[0]; b.place = at; b.state = "close"; g.want = b.f.looks.get(at, b.f.homes[at][2]).duplicate(); b.say(b.f.check_text(at)); g.buttons()
					if at in ["diskpower", "diskdata"]: b.behind = true
					if stop == "fix": b.pressed(0)
			for k in 70:
				for c in g.build.c: if g.build.c[c].visible: g.build.c[c]._process(0.0167)
				if b.state == "fix": b.tick(0.016)
	await _snap("%s/%s.png" % [where, q.replace("=", "-").replace(":", "-")]); g.practice = false


## Goes on from the first picture: bios, load, desk, about, temps, bench@8 (seconds into the run), end.
func _monitor_to(b: Faults.Boot, stop: String) -> void:
	if stop in ["failed", "look", "close", "fix", "bios"]: return
	if b.state == "bios": b._load()
	if stop == "load": return
	b._desk()
	if stop in ["about", "temps"]: b._click(stop)
	if stop.begins_with("bench") or stop == "end":
		b._start_bench(); var until := float(stop.split("@")[1]) if "@" in stop else 99.0; if g.faults.broken.get("ram") == "errors": b.error = int(OS.get_environment("ERROR")); b.result["error"] = b.error
		for k in 4000:
			if b.state != "bench" or g.monitor.display.run >= until: break
			g.monitor._process(0.016); b.tick(0.016)
		for k in 80: g.monitor._process(0.016)
	g._power_now(1.0 if g.faults.bench == null or not g.faults.bench.get("end", "") in ["heat", "power"] else 0.0)


func _snap(file: String) -> void:
	RenderingServer.render_loop_enabled = true # drawn only just before a picture is taken; without a graphics chip drawing is slow
	g.look = g.want.duplicate(); g.moved(); await _wait(5)
	get_viewport().get_texture().get_image().save_png(file); RenderingServer.render_loop_enabled = false


func _touch(at: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new(); e.position = at; e.pressed = down; _last = at; g._unhandled_input(e)

func _move(at: Vector2) -> void:
	var e := InputEventScreenDrag.new(); e.position = at; e.relative = at - _last; _last = at; g._unhandled_input(e)

func _drag(from: Vector2, goal: Vector2) -> void:
	_touch(from, true); await _wait(2)
	for i in range(1, 25): _move(from.lerp(goal, i / 24.0)); await _wait(1)
	await _wait(6)

func _tap(at: Vector2) -> void:
	_touch(at, true); await _wait(3); _touch(at, false)

func _fail(why: String) -> bool:
	print("TOUCH FAILED at step %d action %d (%s): %s" % [g.index + 1, g.act_i + 1, g.hint.text, why]); get_tree().quit(1); return false


## Everything to tap has to be on the screen, above the words and within reach of a thumb.
func _in_reach(a, at: Vector3, what: String) -> Vector2:
	var q: Vector2 = a.on_screen(at); var size: Vector2 = g.view_size
	if not Rect2(Vector2(40, 190), size - Vector2(80, 190 + size.y * 0.24)).has_point(q): print("  note: step %d action %d: %s is at %s of %s" % [g.index + 1, g.act_i + 1, what, q.round(), size])
	return q


## Waits until the camera has arrived and the action is ready.
func _settle() -> void:
	await _wait(1)
	for i in 400:
		if g._wait <= 0.0 and g.look.at.distance_to(g.want.at) < 0.15 and absf(g.look.yaw - g.want.yaw) < 0.006 and absf(g.look.dist - g.want.dist) < 0.3 and absf(g.look.tilt - g.want.tilt) < 0.006: break
		await _wait(1)
	await _wait(20)


func _press(id: String) -> bool:
	var b := g.root_ui.find_child(id, true, false) as Button
	if b == null: return _fail("there is no button %s" % id)
	b.pressed.emit(); return true


## PART=n plays the n-th sample of chosen parts. PRACTICE=1 plays without hints. SKIP=1 leaves out everything that can be left out and then finds it.
## FAULT=1 plays the game of finding a fault, once for every fault.
func _play() -> void:
	Engine.max_fps = 0
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED; get_window().size = Vector2i(1080, 2340)
	await _wait(2); var began := Time.get_ticks_msec()
	if not _rules() or not await _shopping(): return
	Parts.apply(Parts.samples()[int(OS.get_environment("PART"))]); g.faults.made = {}; g.practice = OS.get_environment("PRACTICE") != ""; g._reset_parts()
	if OS.get_environment("FAULT") != "": await _hunt(); return
	g.missed = {}; g.start_at(int(OS.get_environment("FROM"))); var skipping := OS.get_environment("SKIP") != ""; var asked := 0; var skipped := 0
	while not g.finished:
		await _settle()
		if g.finished: break
		if g.practice and g.act == null:
			var i: int = g.index; asked += 1
			if g.choices.get_child_count() != 3: _fail("no three steps to choose from"); return
			for q in g.choices.get_children(): if q.name != "Step%d" % i and asked == 2: (q as Button).pressed.emit(); break
			if g.act != null: _fail("a wrong step was taken"); return
			(g.choices.get_node("Step%d" % i) as Button).pressed.emit(); continue
		var a = g.act
		if a == null: break
		if OS.get_environment("LOUD") != "": print("%d.%d %s" % [g.index + 1, g.act_i + 1, a.hint])
		if a is Faults.Boot:
			if not await _boot(a): return
		elif skipping and a.has_meta("slip") and not (a is Acts.Place and a.either_way):
			if a is Acts.Press: await _tap(a.on_screen(a.parent.global_transform * a.spots[0])); await _wait(30)
			if not g.again.visible: _fail("can't be left out"); return
			g._pressed_again(); skipped += 1
		elif skipping and a is Acts.Place and a.either_way:
			await _drag(a.on_screen(a.node.global_transform * a.box.get_center()), a.on_screen(a.spot())); _touch(_last, false)
		elif not await _do(a): return
		for i in 900:
			if a.done: break
			await _wait(1)
		if not a.done: _fail("not finished"); return
		await _wait(2)
	if not await _use(): return
	var top := 0.0; var who := ""
	for id in g.build.c:
		if g.build.c[id].bend() > top: top = g.build.c[id].bend(); who = id
	print("sharpest bend %d degrees (%s)" % [rad_to_deg(top), who])
	if skipping: print("left out %d, still wrong at the end: %s" % [skipped, g.faults.leftovers()])
	elif not g.faults.made.is_empty(): _fail("mistakes nobody made: %s" % g.faults.made); return
	if g.practice: print("missed: %s" % g.missed)
	print("TOUCH OK, %d steps, %d s" % [g.build.steps.size(), (Time.get_ticks_msec() - began) / 1000]); Models.forget(); get_tree().quit()


## The fit rules: every sample has to fit, and each kind of misfit has to be noticed.
func _rules() -> bool:
	for q in Parts.samples():
		if not Parts.fits(q): return _fail("a sample does not fit: %s %s" % [q, Parts.check(q)])
	for t in [["cpu", "cpuC", "cpu"], ["ram", "ramD4", "ram"], ["case", "caseS", "board"], ["psu", "psuS", "psu"]]:
		var q := Parts.READY.duplicate(); q[t[0]] = t[1]
		if not Parts.check(q).any(func(w): return w[0] == t[2] and w[1]): return _fail("%s should not fit" % t[1])
	var tight: Dictionary = Parts.samples()[5]; tight.cooler = "twin"; tight.gpu = "gpuD"
	if Parts.check(tight).filter(func(w): return w[1]).size() != 2: return _fail("the small case took a cooler or a card that is too big")
	return true


## Real taps on the page where you choose parts.
func _shopping() -> bool:
	Screens.shop(g, Parts.READY.duplicate())
	for id in ["case", "caseS"]:
		await _wait(3); var row := g.page.find_child(id, true, false) as Control
		if row == null: return _fail("no row for %s" % id)
		(row.get_parent().get_parent() as ScrollContainer).ensure_control_visible(row); await _wait(3)
		for down in [true, false]:
			var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.pressed = down; e.position = row.get_global_rect().get_center(); e.global_position = e.position; get_viewport().push_input(e, true); await _wait(2)
	await _wait(3)
	if g.page.find_child("Details", true, false) == null: return _fail("a tap shows no details")
	if not _press("Choose"): return false
	await _wait(3)
	if g.page.find_child("caseM", true, false) != null: return _fail("the choice was not taken")
	_press("Go"); await _wait(3); var go := g.page.find_child("Go", true, false) as Button
	if go.text != "Check that it fits": return _fail("a board that is too big for the case got through")
	for r in Parts.ROLES: # every kind of part, every part, with too little money for the dear ones
		Catalog.open(g, r, Parts.READY[r], func(_id): pass, {"budget": 100, "fits": true, "pick": Parts.READY}); await _wait(1)
		for id in Parts.LIST[r]:
			(g.page.find_child(id, true, false).get_meta("tap") as Callable).call(); await _wait(1); var b := g.page.find_child("Choose", true, false) as Button
			if b == null or b.disabled != (Parts.price(r, id) > 100 or not Parts.fits(Parts.READY.merged({r: id}, true))): return _fail("%s: the button is wrong" % id)
	g.close_page(); return true


func _hunt() -> void:
	var n := 0
	var list := ["mains", "main", "panel", "cpu", "ram0", "ram1", "gpu", "screen", "film", "cpufan", "rear", "fan0", "dir_rear", "dir0", "psu=dead", "psu=weak", "board=dead", "cpu=dead", "ram=dead", "ram=errors", "gpu=dead", "gpu=artifacts", "gpu=crash", "gpu=worn", "cooler=dry", "cooler=worn", "drive=dead", "drive=slow", "fan=worn", "panel:0", "panel:1", "panel:2", "panel:3", "screen:0", "cpufan:0", "disk=dead", "diskpower", "diskdata", "disksata", "roof=worn", "disk=dead@hdd", "diskpower@hdd", "diskdata@hdd"]; var plain := Parts.pick.duplicate(); var part := OS.get_environment("FAULT").split("/") # 2/4 plays the second quarter of them
	for id: String in list.filter(func(q): return part.size() < 2 or list.find(q) % int(part[1]) == int(part[0]) - 1):
		var extra := id.begins_with("disk") or id.begins_with("roof"); var pick := plain.duplicate(); if extra: pick.disk = "diskF" if "@" in id else "diskB"; if not Parts.liquid(): pick.roof = "roofB"
		Parts.apply(pick); g.start_hunt(); g.faults.made.clear(); g.faults.broken.clear(); var name: String = id.split(":")[0].split("@")[0]
		if ":" in id and g.faults.acts[name].others.is_empty(): continue # a liquid cooler has its pump on those pins
		g.faults.put(name); if ":" in id: g.faults.made[name] = int(id.split(":")[1])
		elif name in ["panel", "screen", "cpufan"]: g.faults.made[name] = "out"
		g.start_at(g.step_of("First start")); g.act_i = 2; g._begin()
		if g.act == null or not await _boot(g.act): return
		await _wait(60)
		if not g.finished or not g.faults.made.is_empty() or not g.faults.broken.is_empty(): _fail("%s was not put right: %s" % [id, g.faults.made]); return
		n += 1; print("  found and fixed: %s" % id)
	print("TOUCH OK, %d faults" % n); Models.forget(); get_tree().quit()


## The finished PC at its monitor: once in order, once with the film still on, so it has to be opened again.
func _use() -> bool:
	if g.practice: return true
	for wrong in [{}, {"film": "on"}]:
		g.close_page(); g.faults.made = wrong.duplicate(); g.faults.bench = null; (g.choices.get_node("Use") as Button).pressed.emit()
		if not await _boot(g.act): return false
		await _wait(60)
		if g.faults.bench == null or not g.faults.bench.ok: return _fail("the finished PC did not pass its test")
		if wrong.is_empty() and not g.finished: return _fail("did not come back from the monitor")
	if g.index != g.step_of("First start") and g.index != g.step_of("First start") + 1: return _fail("the opened PC went to step %d" % g.index)
	g.monitor.visible = false; return true


## Starts the PC, reads what it does, looks, fixes, and tries again until nothing is wrong.
func _boot(b: Faults.Boot) -> bool:
	var f: Faults = g.faults; var fine := false
	for round in 150:
		await _settle()
		if b.done or g.finished: return true
		if b != g.act: b = g.act # the closed PC was opened again
		match b.state:
			"ready":
				await _tap(_in_reach(b, g.pc.global_transform * b.button, "the power button"))
				for i in 1500:
					if b.state in ["failed", "bios", "desk"]: break
					await _wait(1)
				if not b.state in ["failed", "bios", "desk"]: return _fail("nothing came of pressing the button")
				if b.state == "failed" and f.symptom().stage == 3 and not f.broken.has("drive"): return _fail("a fault without a fault")
			"failed":
				if b.s.get("means", "") == "": return _fail("nothing to say about this fault")
				b.pressed(1); b.pressed(0)
			"bios": # both by a real tap on the monitor
				if not b.fast: await _tap(_on_monitor("profile")); await _wait(2)
				if not b.fast: return _fail("the memory's switch did nothing")
				await _tap(_on_monitor("exit")); await _wait(2)
				if b.state == "bios": return _fail("could not leave the BIOS")
				for i in 900:
					if b.state in ["failed", "desk"]: break
					await _wait(1)
			"desk":
				for id in ["about", "temps"]:
					await _tap(_on_monitor(id)); await _wait(4)
					if g.monitor.display.open != id: return _fail("the window %s did not open" % id)
					await _tap(_on_monitor("shut")); await _wait(24)
				await _tap(_on_monitor("bench")); await _wait(2)
				if b.state != "bench": return _fail("the benchmark did not start")
				for i in 2400:
					if b.state != "bench": break
					await _wait(1)
				if b.state == "bench": return _fail("the benchmark never ends")
				if OS.get_environment("LOUD") != "": print("    benchmark: %s" % [f.bench])
				if b.state == "score" and not f.broken.is_empty() and not f.broken.has("fan") or b.state == "score" and (f.no_disk() or f.rattles()): return _fail("the benchmark did not notice %s" % f.broken)
				if b.state == "failed" and f.made.is_empty() and f.broken.is_empty(): return _fail("a healthy PC failed: %s" % b.s.see)
			"score": b.pressed(0); return true
			"look":
				var all := f.places(b.s.stage); var bad := all.filter(f.wrong_at)
				if bad.is_empty():
					if f.broken.is_empty(): return _fail("nothing to find here: %s" % f.made)
					for r in ["psu" if not f.broken.has("psu") else "cpu", f.broken.keys()[0]]: # first a part that is fine
						var had := b.looks; b.pressed(1); await _wait(3); var row := g.page.find_child(r, true, false) as Control
						if row == null: return _fail("no row for %s" % r)
						(row.get_meta("tap") as Callable).call(); await _wait(4)
						if not g.queue.is_empty() and not await _changing(): return false
						f = g.faults; b = g.act
						if f.broken.has(r) or (r != f.broken.keys()[0] if not f.broken.is_empty() else false) and b.looks != had + 1: return _fail("the spare %s told nothing" % r)
					continue
				var id: String = bad[0]
				if not fine: # a place that is all right, once
					fine = true; var good := all.filter(func(q): return not f.wrong_at(q)); if not good.is_empty(): id = good[0]
				if not id in b._in_sight():
					if not _press("Behind"): return false
					await _settle()
				await _tap(_in_reach(b, b._spot(id), id))
				if b.place != id: return _fail("tapped %s and got %s" % [id, b.place])
			"close":
				if not f.wrong_at(b.place): b.pressed(0); b.pressed(1); continue
				b.pressed(0)
				if b.state != "fix": return _fail("could not fix %s" % b.place)
			"fix":
				var a = b.todo[0][0]
				if OS.get_environment("LOUD") != "": print("    fix: %s" % a.hint)
				if not await _do(a): return false
				for i in 300:
					if b.todo.is_empty() or b.todo[0][0] != a: break
					await _wait(1)
	return _fail("never got it running: %s" % f.made)


func _on_monitor(id: String) -> Vector2:
	var q: Vector2 = g.monitor.place_of(id)
	if q == Vector2.INF or not Rect2(Vector2(20, 190), g.view_size - Vector2(40, 190 + g.view_size.y * 0.24)).has_point(q): print("  note: %s on the monitor is at %s" % [id, q])
	return q


## Takes a part out and puts another one in, until the PC waits for its power button again.
func _changing() -> bool:
	for n in 60:
		await _settle()
		if g.act is Faults.Boot: return true
		var a = g.act
		if a == null: continue
		if not await _do(a): return false
		for i in 900:
			if a.done: break
			await _wait(1)
		if not a.done: return _fail("not finished")
		await _wait(2)
	return _fail("changing the part never ends")


## Does one action with the thumb.
func _do(a) -> bool:
	if a is Acts.Place:
		var mid := func() -> Vector2: return a.on_screen(a.node.global_transform * a.box.get_center())
		var up := func() -> Vector2: # from the end that has to meet the slot to where the thumb holds the part
			if a.lift > 0.0: return Vector2(0, a.lift)
			var m: Vector3 = a.path(0.0); return a.on_screen(m) - a.on_screen(m + a._parent().basis * (a._aim() - a._mid()))
		var gap: float = mid.call().distance_to(a.on_screen(a.spot()))
		if gap < 170: print("  note: step %d action %d waits only %d from its slot" % [g.index + 1, g.act_i + 1, gap])
		for k in a.others.size(): # every wrong place must be refused, also when it is right next to the right one
			await _drag(_in_reach(a, a.node.global_transform * a.box.get_center(), "the part"), a.on_screen(a.wrong_spot(a.others[k])) + up.call())
			var o: int = a.over
			if (a.others[k] as Array).size() > 2: a.cancel() # this one would go in, as it does for real
			_touch(_last, false); await _wait(40)
			if o != k or a.going or a.done: return _fail("wrong place %d was taken as %d" % [k, o])
		if a.refuse != "":
			if not a.either_way:
				await _drag(mid.call(), a.on_screen(a.spot()) + up.call()); _touch(_last, false); await _wait(40)
				if a.going or a.done: return _fail("went in the wrong way round")
			for i in 4:
				if a.turns % a.full_turn == 0: break
				await _tap(mid.call()); await _wait(30)
			if a.turns % a.full_turn != 0: return _fail("could not turn it")
		var away := Vector2(540, 420); var near: Array = a.others.map(func(o): return a.wrong_spot(o)) + [a.spot()]
		if near.all(func(q): return a.on_screen(q).distance_to(away) > 400):
			await _drag(mid.call(), away); _touch(_last, false); await _wait(40)
			if a.going or a.done: return _fail("went in from far away")
		if not a.done:
			await _drag(mid.call(), _in_reach(a, a.spot(), "the slot") + up.call())
			if a.over != -1: return _fail("did not line up over the slot")
			_touch(_last, false)
			if not a.going: return _fail("letting go over the slot did nothing")
	elif a is Acts.Pull:
		_touch(_in_reach(a, a.path(a.t), "the grip"), true)
		if not a.held: return _fail("could not grab it")
		for n in 260:
			if a.done or not a.held: break
			var u: Vector2 = a.on_screen(a.path(minf(a.t + 0.04, 1.0))) - a.on_screen(a.path(minf(a.t, 0.96)))
			_move(_last + (u.normalized() if u.length() > 1.6 else Vector2.DOWN) * 14); await _wait(1)
		if a.held and not a.done: return _fail("stuck at %.2f" % a.t)
		_touch(_last, false)
	elif a is Acts.Screws:
		for i in a.list.size(): _in_reach(a, a._at(i), "screw %d" % i)
		if not a.fingers:
			_touch(_in_reach(a, g.driver.global_transform * Vector3(0, 0, 11), "the screwdriver"), true)
			if not a.held: return _fail("could not pick up the screwdriver")
		var order := range(a.list.size())
		if a.first >= 0: order.erase(a.first); order.push_front(a.first)
		for i in order:
			var to: Vector2 = a.on_screen(a._at(i))
			if a.fingers: _touch(to, true)
			else: _move(to - a.grip)
			for n in 200:
				await _wait(1)
				if a.done or a.turn[i] >= 1.0: break
			if a.turn[i] < 1.0: return _fail("screw %d stopped at %.2f" % [i, a.turn[i]])
			var others := 0
			for k in a.turn: others += 1 if k > 0.0 and k < 1.0 else 0
			await _wait(12)
			for k in a.turn: others += 1 if k > 0.0 and k < 1.0 else 0
			if others > 0: return _fail("another screw was left half done after screw %d" % i)
			if a.fingers: _touch(to, false)
		_touch(_last, false)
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
	return true
