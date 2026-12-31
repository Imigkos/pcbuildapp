class_name Acts
## The things a hand can do. Each step of the build is a short list of these.

class Act:
	extends RefCounted
	var g: Node3D ## the game
	var hint := ""
	var view := {} ## camera for this action only
	var tool := "Hand"
	var done := false

	func begin() -> void: pass
	## Jump straight to the end state, used when continuing a saved build.
	func finish() -> void: done = true
	func press(_at: Vector2) -> bool: return false
	func move(_at: Vector2, _rel: Vector2) -> void: pass
	func release() -> void: pass
	func tick(_dt: float) -> void: pass
	func marks(_h: Hints) -> void: pass

	func on_screen(p: Vector3) -> Vector2: return g.cam.unproject_position(p)

	## Turns finger movement into movement along a path. path gives a point in space for t from 0 to 1.
	func along(path: Callable, t: float, rel: Vector2) -> float:
		var e := 0.04 if t < 0.95 else -0.04
		var d := (on_screen(path.call(t + e)) - on_screen(path.call(t))) / e
		var dir := d.normalized() if d.length() > 40 else Vector2.DOWN
		return rel.dot(dir) / maxf(d.length(), 170.0)

	func meter(h: Hints, path: Callable, t: float) -> void:
		var a := on_screen(path.call(t)); var b := on_screen(path.call(minf(t + 0.2, 1.05)))
		h.pushed = t; h.push_from = a; h.push_to = b if a.distance_to(b) > 12 else a + Vector2(0, 40)

	static func shape_of(n: Node3D) -> AABB:
		var out := AABB(); var first := true
		var todo := [[n, Transform3D.IDENTITY]]
		while not todo.is_empty():
			var q: Array = todo.pop_back()
			if q[0] is MeshInstance3D and (q[0] as MeshInstance3D).custom_aabb.size == Vector3.ZERO:
				var b: AABB = q[1] * (q[0] as MeshInstance3D).mesh.get_aabb()
				out = b if first else out.merge(b); first = false
			for c in q[0].get_children():
				if c is Node3D and not c is Label3D: todo.append([c, q[1] * c.transform])
		return out

	func touches(n: Node3D, box: AABB, at: Vector2, margin := 60.0) -> bool:
		var r := Rect2(on_screen(n.global_transform * box.get_endpoint(0)), Vector2.ZERO)
		for i in 8: r = r.expand(on_screen(n.global_transform * box.get_endpoint(i)))
		return r.grow(margin).has_point(at)


## Carry a part to its place, then push it home.
class Place:
	extends Act
	var node: Node3D
	var to: Transform3D ## where it ends up, inside its parent
	var out := Vector3(0, 0, 12) ## it is pushed in from here
	var side := Vector3.ZERO ## extra sideways shift that closes at the end
	var pose := Basis.IDENTITY ## how it is held before it is lined up
	var spot := Vector2(0.5, 0.63) ## where it waits on the screen
	var clip := "snap"
	var heavy := 0.6 ## how hard the last part pushes back, 0 to 1
	var turns := 0 ## quarter or half turns still needed; tapping turns it once
	var turn_by := PI / 2
	var turn_axis := Vector3(0, 0, 1)
	var full_turn := 4
	var refuse := ""
	var others: Array = [] ## wrong places: [offset, why]
	var keep_hold := "Not all the way in yet. Keep pushing until it clicks."
	var on_done := Callable()

	var box: AABB
	var t := 0.0
	var railed := false
	var held := false
	var rest: Transform3D
	var want: Transform3D
	var grip := Vector3.ZERO
	var _down := Vector2.ZERO
	var _moved := false
	var _here := Vector2.INF

	func begin() -> void:
		node.visible = true
		if box.size == Vector3.ZERO: box = shape_of(node)
		rest = Transform3D(pose * _turned(), Vector3.ZERO)
		rest.origin = _rest_origin()
		want = rest
		node.transform = Transform3D(rest.basis, rest.origin + _local_dir(g.cam_basis_wanted().y) * -14.0)

	func _parent() -> Transform3D: return (node.get_parent() as Node3D).global_transform
	func _local_dir(v: Vector3) -> Vector3: return _parent().basis.inverse() * v
	func _turned() -> Basis: return to.basis * Basis(turn_axis, turns * turn_by)
	func _home(k: float) -> Vector3: return to.origin + out * (1.0 - k) + side * (1.0 - smoothstep(0.72, 1.0, k))
	func _mid() -> Vector3: return to.basis * box.get_center()
	func path(k: float) -> Vector3: return _parent() * (_home(k) + _mid())

	func _plane() -> Plane:
		var n := (_parent().basis * out).normalized(); var f: Vector3 = g.cam_basis_wanted().z
		if absf(n.dot(f)) < 0.3: n = f
		return Plane(n, _parent() * (_home(0.0) + _mid()))

	func _rest_origin() -> Vector3:
		var p: Vector3 = g.through_screen(spot, _plane())
		return _parent().affine_inverse() * p - rest.basis * box.get_center()

	func _hit(at: Vector2) -> Vector3:
		var o: Vector3 = g.cam.project_ray_origin(at); var d: Vector3 = g.cam.project_ray_normal(at)
		var q = _plane().intersects_ray(o, d)
		return _parent().affine_inverse() * ((q as Vector3) if q != null else o + d * 60.0)

	func press(at: Vector2) -> bool:
		if not touches(node, box, at): return false
		held = true; _down = at; _moved = false
		grip = want.origin + want.basis * box.get_center() - _hit(at)
		g.sfx.play("pick", 8, 0.25)
		return true

	func move(at: Vector2, rel: Vector2) -> void:
		if not held or done: return
		if at.distance_to(_down) > 24: _moved = true
		if not railed:
			if not _moved: return
			var mid := _hit(at) + grip # middle of the part
			_here = on_screen(_parent() * mid)
			if _here.distance_to(on_screen(path(0.0))) < _reach() * 0.5:
				if turns % full_turn != 0:
					g.refuse(refuse); held = false; want = rest; return
				railed = true; t = 0.0; g.sfx.play("tick", 12, 0.35)
				want = Transform3D(to.basis, _home(0.0)); return
			want = Transform3D(_turned(), mid - _turned() * box.get_center())
			return
		var m := along(path, t, rel)
		if m > 0 and t > 0.8: m *= 1.0 - heavy * 0.8
		if m < 0 and t <= 0.001 and rel.length() > 16:
			railed = false; grip = Vector3.ZERO; return
		var was := t; t = clampf(t + m, 0.0, 1.0)
		if t > 0.75 and int(was * 16) != int(t * 16) and heavy > 0.3: g.sfx.play("tick", 6, 0.2)
		want.origin = _home(t)
		if t >= 1.0: _seat()

	## How close is close enough: less when wrong places sit right next to the right one.
	func _reach() -> float:
		var r := 190.0
		for o in others: r = minf(r, _spot_of(o).distance_to(on_screen(path(0.0))))
		return r

	func _spot_of(o: Array) -> Vector2: return on_screen(_parent() * (_home(0.0) + _mid() + (o[0] as Vector3)))

	func _seat() -> void:
		done = true; held = false; node.transform = to
		g.sfx.play(clip, 40, 0.8)
		if on_done.is_valid(): on_done.call()

	func release() -> void:
		if done: return
		if held and not _moved and not railed and full_turn > 0 and refuse != "":
			turns = (turns + 1) % full_turn; rest.basis = pose * _turned(); rest.origin = _rest_origin(); g.sfx.play("tick", 10, 0.3)
		if held and _moved and not railed and not others.is_empty():
			var right := _here.distance_to(on_screen(path(0.0))); var r := _reach()
			for o in others:
				var d := _here.distance_to(_spot_of(o))
				if d < right and d < r: g.refuse(o[1]); held = false; want = rest; return
			if right < r: railed = true; t = 0.0; g.sfx.play("tick", 12, 0.35); want = Transform3D(to.basis, _home(0.0))
		held = false
		if not railed: want = rest
		elif t > 0.3 and keep_hold != "": g.say(keep_hold)

	func tick(dt: float) -> void:
		if not done: node.transform = node.transform.interpolate_with(want, 1.0 - exp(-dt * 18.0))

	func marks(h: Hints) -> void:
		h.goal = on_screen(path(1.0) if railed else path(0.0).lerp(path(1.0), 0.6))
		if railed: meter(h, path, t)
		elif not held: h.grab = on_screen(node.global_transform * box.get_center())

	func finish() -> void:
		done = true; node.visible = true; node.transform = to; turns = 0
		if on_done.is_valid(): on_done.call()


## A plug on a cable.
class Plug:
	extends Place
	var cable: Cable

	func begin() -> void:
		super.begin(); cable.visible = true; node.transform = rest; _follow(); cable.fit_length(cable.plug_at); cable.reset(); cable.awake = 60

	func _follow() -> void:
		cable.plug_at = node.position; cable.plug_out = to.basis.z

	func tick(dt: float) -> void:
		var was := node.position; super.tick(dt)
		if was.distance_squared_to(node.position) > 1e-7:
			_follow(); cable.fit_length(cable.plug_at); cable.awake = 80

	func _seat() -> void:
		super._seat(); _follow(); cable.fit_length(cable.plug_at); cable.awake = 200

	func finish() -> void:
		super.finish(); cable.visible = true; _follow(); cable.fit_length(cable.plug_at); cable.reset(); cable.awake = 60


## Pull something off and put it aside.
class Take:
	extends Act
	var node: Node3D
	var out := Vector3(0, 0, 10)
	var after := Callable()
	var clip := "pick"
	var box: AABB
	var t := 0.0
	var home: Vector3
	var held := false

	func begin() -> void:
		node.visible = true; box = shape_of(node); home = node.position

	func path(k: float) -> Vector3:
		return (node.get_parent() as Node3D).global_transform * (home + out * k + node.basis * box.get_center())

	func press(at: Vector2) -> bool:
		held = touches(node, box, at, 50); return held

	func move(_at: Vector2, rel: Vector2) -> void:
		if done or not held: return
		t = clampf(t + along(path, t, rel), 0.0, 1.0); node.position = home + out * t
		if t > 0.8:
			done = true; g.sfx.play(clip, 25, 0.5)
			var tw: Tween = g.create_tween(); tw.tween_property(node, "position", home + out * 2.4, 0.35).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
			tw.tween_callback(func(): node.visible = false; node.position = home)
			if after.is_valid(): after.call()

	func release() -> void: held = false
	func marks(h: Hints) -> void:
		if held: meter(h, path, t)
		else: h.grab = on_screen(path(t)); h.goal = on_screen(path(1.0))
	func finish() -> void:
		done = true; node.visible = false
		if after.is_valid(): after.call()


## Turn something on a hinge: levers, covers, a drive that is pressed flat.
class Swing:
	extends Act
	var node: Node3D
	var axis := Vector3(1, 0, 0)
	var from := 0.0
	var to := 0.0
	var tip := Vector3.ZERO ## the point the finger pushes
	var clip := "click"
	var heavy := 0.3
	var on_done := Callable()
	var t := 0.0
	var held := false

	func _pose(k: float) -> Transform3D: return Transform3D(Basis(axis, lerpf(from, to, k)), node.position)
	func path(k: float) -> Vector3: return (node.get_parent() as Node3D).global_transform * (_pose(k) * tip)
	func begin() -> void: node.visible = true; node.transform = _pose(0.0)
	func press(at: Vector2) -> bool:
		held = at.distance_to(on_screen(path(t))) < 170; return held
	func move(_at: Vector2, rel: Vector2) -> void:
		if done or not held: return
		var m := along(path, t, rel); if t > 0.6 and m > 0: m *= 1.0 - heavy
		t = clampf(t + m, 0.0, 1.0); node.transform = _pose(t)
		if t >= 0.995:
			done = true; node.transform = _pose(1.0); g.sfx.play(clip, 30, 0.7)
			if on_done.is_valid(): on_done.call()
	func release() -> void: held = false
	func tick(dt: float) -> void:
		if not held and not done and t > 0.0: t = maxf(t - dt * 2.0, 0.0); node.transform = _pose(t) # springs back
	func marks(h: Hints) -> void:
		h.goal = on_screen(path(1.0))
		if held: meter(h, path, t)
		else: h.grab = on_screen(path(t))
	func finish() -> void:
		done = true; node.visible = true; node.transform = _pose(1.0)
		if on_done.is_valid(): on_done.call()


## Drive screws in or out. The screwdriver goes where you drag it and turns while it sits on a screw.
class Screws:
	extends Act
	var list: Array = [] ## [node, seat position, outward direction]
	var loosen := false
	var fingers := false ## thumbscrews need no tool
	var cross := false ## tighten a little, then the opposite one
	var first := -1 ## this one has to come first
	var why_first := ""
	var depth := 0.7
	var speed := 1.5
	var on_done := Callable()
	var turn: Array[float] = []
	var held := false
	var on := -1
	var tip := Vector2.ZERO
	var grip := Vector2.ZERO
	var _tick := 0.0
	var _told := 0.0

	func begin() -> void:
		tool = "Fingers" if fingers else "Screwdriver"
		turn.clear()
		for i in list.size(): turn.append(0.0); list[i][0].visible = true; _apply(i)
		tip = Vector2(g.view_size.x * 0.74, g.view_size.y * 0.66)
		if not fingers: g.driver.visible = true; _driver(false)

	func _at(i: int) -> Vector3: return (list[i][0].get_parent() as Node3D).global_transform * (list[i][1] as Vector3)
	func _out(i: int) -> Vector3: return ((list[i][0].get_parent() as Node3D).global_transform.basis * (list[i][2] as Vector3)).normalized()

	func _apply(i: int) -> void:
		var k: float = 1.0 - turn[i] if loosen else turn[i]; var o: Vector3 = list[i][2]
		var up := Vector3.UP if absf(o.y) < 0.9 else Vector3.RIGHT
		list[i][0].transform = Transform3D(Basis.looking_at(-o, up) * Basis(Vector3(0, 0, 1), -k * 14.0), (list[i][1] as Vector3) + o * depth * (1.0 - k))

	func _driver(snap: bool) -> void:
		var i := on if on >= 0 else 0; var o := _out(i)
		var up := Vector3.UP if absf(o.y) < 0.9 else Vector3.RIGHT
		var b := Basis.looking_at(-o, up)
		var p: Vector3
		if on >= 0: p = list[i][0].global_position + o * 0.25; b = b * Basis(Vector3(0, 0, 1), -turn[i] * 14.0 * (-1.0 if loosen else 1.0))
		else:
			var ro: Vector3 = g.cam.project_ray_origin(tip); var rd: Vector3 = g.cam.project_ray_normal(tip)
			var n: Vector3 = o if absf(o.dot(g.cam.global_basis.z)) > 0.25 else g.cam.global_basis.z
			var q = Plane(n, _at(0) + o * 1.6).intersects_ray(ro, rd); var far: float = ro.distance_to(q) if q != null else 60.0; p = ro + rd * minf(far, g.look.dist * 0.72)
		var w := Transform3D(b, p)
		g.driver.global_transform = w if snap else g.driver.global_transform.interpolate_with(w, 0.35)

	func press(at: Vector2) -> bool:
		for i in list.size():
			if turn[i] < 1.0 and at.distance_to(on_screen(_at(i))) < 90:
				held = true; tip = at; grip = Vector2.ZERO; return true
		if fingers: return false
		var a := on_screen(g.driver.global_position); var b := on_screen(g.driver.global_transform * Vector3(0, 0, 14))
		if Geometry2D.get_closest_point_to_segment(at, a, b).distance_to(at) < 130:
			held = true; grip = a - at; tip = a; return true
		return false

	func move(at: Vector2, _rel: Vector2) -> void:
		if held: tip = at + grip

	func release() -> void: held = false; on = -1

	func tick(dt: float) -> void:
		if done: return
		_told -= dt; on = -1
		if held:
			var best := 85.0
			for i in list.size():
				var d := tip.distance_to(on_screen(_at(i)))
				if turn[i] < 1.0 and d < best: best = d; on = i
		if on >= 0:
			var limit := 1.0
			if first >= 0 and on != first and turn[first] < 1.0:
				limit = 0.0
				if _told <= 0: g.refuse(why_first); _told = 2.5
			if cross:
				limit = minf(1.0, turn.min() + 0.34)
				if turn[on] >= limit and limit < 1.0 and _told <= 0: g.say("Enough on this one for now. Swap to the opposite screw."); g.sfx.play("tick", 15, 0.4); _told = 2.0
			if turn[on] < limit:
				turn[on] = minf(turn[on] + dt * speed * (1.0 if turn[on] < 0.8 else 0.55), limit); _apply(on); _tick += dt
				if _tick > 0.075: _tick = 0; g.sfx.play("tick", 5, 0.15 + 0.3 * turn[on])
				if turn[on] >= 1.0:
					g.sfx.play("click", 28, 0.7)
					if loosen: list[on][0].visible = false
		if not fingers: _driver(false)
		if turn.min() >= 1.0:
			done = true; g.driver.visible = false
			if on_done.is_valid(): on_done.call()

	func marks(h: Hints) -> void:
		for i in list.size():
			if turn[i] < 1.0 and i != on and (first < 0 or turn[first] >= 1.0 or i == first): h.dots.append(on_screen(_at(i)))
		if on >= 0: h.dial = on_screen(_at(on)); h.dial_t = turn[on]
		elif not held and not fingers: h.grab = on_screen(g.driver.global_transform * Vector3(0, 0, 11))

	func finish() -> void:
		done = true; turn.clear(); g.driver.visible = false
		for i in list.size(): turn.append(1.0); list[i][0].visible = not loosen; _apply(i)
		if on_done.is_valid(): on_done.call()


## Peel protective film off.
class Peel:
	extends Act
	var node: MeshInstance3D
	var size := Vector2(4.4, 4.4)
	var on_done := Callable()
	var t := 0.0
	var held := false
	var _n := 0.0

	func path(k: float) -> Vector3: return node.global_transform * Vector3(size.x * 0.5 - 0.2 - k * size.x * 1.5, 0, 0.3 + sin(k * PI) * 1.2)
	func _apply() -> void: (node.material_override as ShaderMaterial).set_shader_parameter("p", t)
	func begin() -> void: node.visible = true; t = 0.0; _apply()
	func press(at: Vector2) -> bool: held = at.distance_to(on_screen(path(t))) < 170; return held
	func move(_at: Vector2, rel: Vector2) -> void:
		if done or not held: return
		var was := t; t = clampf(t + along(path, t, rel) * 0.8, 0.0, 1.0); _apply(); _n += absf(t - was)
		if _n > 0.06: _n = 0; g.sfx.play("peel", 5, 0.2)
		if t >= 0.97:
			done = true; g.sfx.play("pick", 20, 0.4); node.visible = false
			if on_done.is_valid(): on_done.call()
	func release() -> void: held = false
	func marks(h: Hints) -> void:
		h.goal = on_screen(path(1.0))
		if held: meter(h, path, t)
		else: h.grab = on_screen(path(t))
	func finish() -> void:
		done = true; node.visible = false
		if on_done.is_valid(): on_done.call()


## Hold to squeeze out paste. A pea is right.
class Paste:
	extends Act
	var blob: Node3D
	var tube: Node3D
	var amount := 0.0
	var held := false

	func begin() -> void: tool = "Thermal paste"; blob.visible = true; tube.visible = true; _apply()
	func _apply() -> void:
		var r := 0.12 + pow(amount, 0.5) * 0.62; blob.scale = Vector3(r, r, r * 0.42)
		(tube.get_node("Plunger") as Node3D).position.z = -amount * 1.6
	func press(at: Vector2) -> bool:
		held = at.distance_to(on_screen(blob.global_position)) < 260 or touches(tube, shape_of(tube), at); return held
	func tick(dt: float) -> void:
		if held and not done: amount = minf(amount + dt * 0.42, 1.4); _apply()
	func release() -> void:
		if not held: return
		held = false
		if amount < 0.32: g.say("A little more. Aim for the size of a pea.")
		elif amount > 0.85: g.refuse("That’s too much. It would squeeze out over the edges, so you wipe it off and try again."); amount = 0.0; _apply()
		else: done = true; tube.visible = false; g.sfx.play("click", 15, 0.4); g.say("Just right. The cooler will spread it.")
	func marks(h: Hints) -> void:
		h.level = amount / 1.2; h.level_ok = Vector2(0.32, 0.85) / 1.2
		if not held: h.grab = on_screen(blob.global_position)
	func finish() -> void: done = true; amount = 0.5; blob.visible = true; _apply(); tube.visible = false


## Press down on spots, one after another, each with its click.
class Press:
	extends Act
	var parent: Node3D
	var spots: Array[Vector3] = []
	var each := Callable() ## called with the number of the spot and how far it is pressed
	var hit: Array[float] = []
	var on := -1
	var clip := "snap"
	func begin() -> void:
		hit.clear()
		for i in spots.size(): hit.append(0.0); each.call(i, 0.0)
	func press(at: Vector2) -> bool:
		for i in spots.size():
			if hit[i] < 1.0 and at.distance_to(on_screen(parent.global_transform * spots[i])) < 130: on = i; return true
		return false
	func release() -> void:
		if on >= 0 and hit[on] < 1.0: g.say("Press a little longer, until it clicks.")
		on = -1
	func tick(dt: float) -> void:
		for i in hit.size():
			if i == on:
				hit[i] = minf(hit[i] + dt * 2.4, 1.0); each.call(i, hit[i])
				if hit[i] >= 1.0: g.sfx.play(clip, 40, 0.8); on = -1
			elif hit[i] < 1.0 and hit[i] > 0.0: hit[i] = maxf(hit[i] - dt * 4.0, 0.0); each.call(i, hit[i])
		if hit.min() >= 1.0: done = true
	func marks(h: Hints) -> void:
		for i in spots.size():
			if hit[i] < 1.0: h.dots.append(on_screen(parent.global_transform * spots[i]))
		if on >= 0: h.dial = on_screen(parent.global_transform * spots[on]); h.dial_t = hit[on]
	func finish() -> void:
		done = true
		for i in spots.size(): each.call(i, 1.0)


## Tap things. Each tap answers true when that was the last thing needed.
class Tap:
	extends Act
	var parent: Node3D
	var spots: Array = [] ## [position, what happens]
	var at_end := Callable()
	func press(at: Vector2) -> bool:
		for s in spots:
			if at.distance_to(on_screen(parent.global_transform * (s[0] as Vector3))) < 120:
				if (s[1] as Callable).call(): done = true
				return true
		return false
	func marks(h: Hints) -> void:
		for s in spots: h.dots.append(on_screen(parent.global_transform * (s[0] as Vector3)))
	func finish() -> void:
		done = true
		if at_end.is_valid(): at_end.call()


## Something the game does by itself, such as carrying the board to the case.
class Show:
	extends Act
	var play := Callable() ## called with the time passed, 0 to 1
	var secs := 1.0
	var t := 0.0
	func tick(dt: float) -> void:
		t = minf(t + dt / secs, 1.0); play.call(smoothstep(0.0, 1.0, t))
		if t >= 1.0: done = true
	func finish() -> void: done = true; play.call(1.0)


## A page on the monitor with buttons.
class Page:
	extends Act
	var open := Callable()
	var end := Callable()
	func begin() -> void: tool = "Monitor"; open.call(self)
	func finish() -> void:
		done = true
		if end.is_valid(): end.call()
