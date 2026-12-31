class_name Acts
## The things a hand can do. Each step of the build is a short list of these.
## Drag a thing to move it: parts, plugs, levers, films and the screwdriver. Dragging anywhere else turns the view.

class Act:
	extends RefCounted
	var g: Node3D ## the game
	var hint := ""
	var view := {} ## camera for this action only
	var done := false

	func begin() -> void: pass
	## Jump straight to the end state, used when continuing a saved build.
	func finish() -> void: done = true
	func press(_at: Vector2) -> bool: return false ## a thumb comes down; true when it grabbed something
	func move(_at: Vector2, _rel: Vector2) -> void: pass ## the thumb drags what it grabbed
	func cancel() -> void: release() ## a second finger came down
	func tap(_at: Vector2) -> void: pass
	func hold(_at: Vector2) -> bool: return false ## a thumb that stays down; true when this action uses it
	func release() -> void: pass
	func tick(_dt: float) -> void: pass
	func marks(_h: Hints) -> void: pass

	func on_screen(p: Vector3) -> Vector2: return g.cam.unproject_position(p)

	## Turns thumb movement into movement along a path. path gives a point in space for t from 0 to 1.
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
			if q[0] is MeshInstance3D and not (q[0] as Node).is_in_group("halo") and (q[0] as MeshInstance3D).custom_aabb.size == Vector3.ZERO:
				var b: AABB = q[1] * (q[0] as MeshInstance3D).mesh.get_aabb()
				out = b if first else out.merge(b); first = false
			for c in q[0].get_children():
				if c is Node3D and not c is Label3D: todo.append([c, q[1] * c.transform])
		return out

	func touches(n: Node3D, box: AABB, at: Vector2, margin := 70.0) -> bool:
		var r := Rect2(on_screen(n.global_transform * box.get_endpoint(0)), Vector2.ZERO)
		for i in 8: r = r.expand(on_screen(n.global_transform * box.get_endpoint(i)))
		return r.grow(margin).has_point(at)


## Something the thumb pulls along a path. t goes from 0 to 1.
class Pull:
	extends Act
	var t := 0.0
	var held := false
	var reach := 170.0

	func path(_k: float) -> Vector3: return Vector3.ZERO
	func apply() -> void: pass
	func push_back(_m: float) -> float: return _m ## how it resists
	func hit(at: Vector2) -> bool: return at.distance_to(on_screen(path(t))) < reach
	func press(at: Vector2) -> bool:
		held = not done and hit(at)
		if held: g.sfx.play("pick", 8, 0.25)
		return held
	func move(_at: Vector2, rel: Vector2) -> void:
		if done or not held: return
		t = clampf(t + push_back(along(path, t, rel)), 0.0, 1.0); apply(); g.moved()
	func release() -> void: held = false
	func tap(_at: Vector2) -> void: g.nudge()
	func marks(h: Hints) -> void:
		h.goal = on_screen(path(1.0))
		if held: meter(h, path, t)
		else: h.grab = on_screen(path(t))


## Drag a part onto the place where it goes. Over the right place it lines up; let go and it slides in and clicks.
class Place:
	extends Act
	var node: Node3D
	var to: Transform3D ## where it ends up, inside its parent
	var out := Vector3(0, 0, 12) ## it is pushed in from here
	var side := Vector3.ZERO ## extra sideways shift that closes at the end
	var pose := Basis.IDENTITY ## how it is held before it is lined up
	var aside := Vector2(0.5, 0.63) ## where on the screen it waits
	var apart := 1.0 ## 0 waits straight in front of the slot, 1 waits at that part of the screen
	var clip := "snap"
	var heavy := 0.6 ## how hard the last part pushes back, 0 to 1
	var turns := 0 ## quarter or half turns still needed; tapping the part turns it once
	var turn_by := PI / 2
	var turn_axis := Vector3(0, 0, 1)
	var full_turn := 4
	var refuse := ""
	var others: Array = [] ## wrong places: [offset, why, true when the part does go in there, as it would for real]
	var either_way := false ## it also goes in the wrong way round
	var wrong := -1 ## the wrong place it went into
	var on_done := Callable()
	var by_middle := false ## for parts that slide in sideways
	var lift := 0.0 ## tiny plugs float this far above the thumb, so it doesn't hide them

	const REACH := 150.0
	const HOVER := 0.45 ## how far in it already is while it waits above its place
	var box: AABB
	var t := 0.0
	var going := false
	var held := false
	var over := -2 ## what it hovers over: -2 nothing, -1 the right place, otherwise a wrong one
	var rest: Transform3D
	var want: Transform3D
	var grip := Vector3.ZERO
	var _down := Vector2.ZERO
	var _moved := false
	var _clock := 0.0
	var _ticked := false

	func begin() -> void:
		node.visible = true; wrong = -1; going = false; t = 0.0; _ticked = false
		if box.size == Vector3.ZERO: box = shape_of(node)
		rest.basis = pose * _turned(); rest.origin = _rest_origin(); want = rest
		node.transform = Transform3D(rest.basis, rest.origin + _local_dir(g.cam_basis_wanted().y) * -9.0)

	func _parent() -> Transform3D: return (node.get_parent() as Node3D).global_transform
	func _local_dir(v: Vector3) -> Vector3: return _parent().basis.inverse() * v
	func _turned() -> Basis: return to.basis * Basis(turn_axis, turns * turn_by)
	func _home(k: float) -> Vector3: return to.origin + out * (1.0 - k) + side * (1.0 - smoothstep(0.72, 1.0, k))
	func _mid() -> Vector3: return to.basis * box.get_center()
	func path(k: float) -> Vector3: return _parent() * (_home(k) + _mid())
	## The end of the part that touches first. It is what has to meet the slot, so the ring sits on the slot itself.
	func _aim() -> Vector3:
		if by_middle: return _mid()
		var n := out.normalized(); var far := 0.0
		for i in 3: far += absf((to.basis * Vector3(box.size[i] * 0.5 if i == 0 else 0.0, box.size[i] * 0.5 if i == 1 else 0.0, box.size[i] * 0.5 if i == 2 else 0.0)).dot(n))
		return _mid() - n * far
	func spot() -> Vector3: return _parent() * (to.origin + _aim())
	func wrong_spot(o: Array) -> Vector3: return _parent() * (to.origin + _aim() + (o[0] as Vector3))

	func _plane() -> Plane:
		var n := (_parent().basis * out).normalized(); var f: Vector3 = g.cam_basis_wanted().z
		if absf(n.dot(f)) < 0.3: n = f
		return Plane(n, path(0.0))

	func _rest_origin() -> Vector3:
		return _parent().affine_inverse() * path(0.0).lerp(g.through_screen(aside, _plane()), apart) - rest.basis * box.get_center()

	func _hit(at: Vector2) -> Vector3:
		var o: Vector3 = g.cam.project_ray_origin(at); var d: Vector3 = g.cam.project_ray_normal(at)
		var q = _plane().intersects_ray(o, d)
		return _parent().affine_inverse() * ((q as Vector3) if q != null else o + d * 60.0)

	func press(at: Vector2) -> bool:
		if going or done or not touches(node, box, at): return false
		held = true; _moved = false; _down = at; over = -2
		grip = want.origin + want.basis * box.get_center() - _hit(at); g.sfx.play("pick", 8, 0.25)
		return true

	func move(at: Vector2, _rel: Vector2) -> void:
		if not held: return
		if not _moved:
			if at.distance_to(_down) < 24: return
			_moved = true
			if lift > 0.0: grip = _mid() - _aim()
		var mid := _hit(at - Vector2(0, lift)) + grip
		var here := on_screen(_parent() * (mid + _aim() - _mid())); var was := over
		# the place itself counts, not some point in front of it: either the end of the part or the thumb is on it
		var near := here.distance_to(on_screen(spot()))
		if lift == 0.0: near = minf(near, at.distance_to(on_screen(spot())))
		var best := REACH * (1.3 if was != -2 else 1.0); over = -2
		if near < best: best = near; over = -1
		for i in others.size():
			var d := here.distance_to(on_screen(wrong_spot(others[i])))
			if d < best: best = d; over = i
		if over == -2: want = Transform3D(_turned(), mid - _turned() * box.get_center())
		else:
			var b := _turned(); want = Transform3D(b, _home(HOVER) + _mid() - b * box.get_center())
			if over >= 0: want.origin += others[over][0] as Vector3
			if was != over: g.sfx.play("tick", 12, 0.35)

	func release() -> void:
		if not held: return
		held = false; var at := over; over = -2; want = rest
		if not _moved:
			if refuse != "": turns = (turns + 1) % full_turn; rest.basis = pose * _turned(); rest.origin = _rest_origin(); want = rest; g.sfx.play("tick", 10, 0.4)
			else: g.nudge()
		elif at >= 0 and (others[at] as Array).size() < 3: g.refuse(others[at][1])
		elif at == -1 and turns % full_turn != 0 and not either_way: g.refuse(refuse)
		elif at != -2: wrong = at; going = true; _clock = 0.0; want = _end(HOVER)

	## Where it is on its way in. Only different from the right place after a mistake.
	func _end(k: float) -> Transform3D: return Transform3D(_turned() if either_way else to.basis, _home(k) + (others[wrong][0] as Vector3 if wrong >= 0 else Vector3.ZERO))

	func cancel() -> void: held = false; over = -2; want = rest
	func tap(_at: Vector2) -> void: g.nudge()

	func tick(dt: float) -> void:
		if done: return
		if not going or _clock < 0.0:
			if not node.transform.is_equal_approx(want):
				node.transform = node.transform.interpolate_with(want, 1.0 - exp(-dt * 22.0)); g.moved()
				if node.position.distance_squared_to(want.origin) < 1e-5 and node.basis.x.distance_squared_to(want.basis.x) < 1e-6: node.transform = want
			return
		# slide in, meet some resistance, then snap home
		_clock += dt; g.moved()
		var push := 0.16; var stall := 0.16 * heavy; var stop := 1.0 - 0.16 * heavy - 0.001
		if _clock < push: t = lerpf(HOVER, stop, pow(_clock / push, 1.5))
		elif _clock < push + stall:
			t = stop
			if not _ticked: _ticked = true; g.sfx.play("tick", 12, 0.35)
		else: t = lerpf(stop, 1.0, (_clock - push - stall) / 0.05)
		if t >= 1.0: _seat()
		else: node.transform = node.transform.interpolate_with(_end(t), minf(0.4 + _clock * 6.0, 1.0))

	func _seat() -> void:
		t = 1.0; done = true; node.transform = _end(1.0); g.sfx.play(clip, 45, 0.85); g.burst(spot() if wrong < 0 else wrong_spot(others[wrong])); g.bump(_parent().basis * -out.normalized())
		if on_done.is_valid(): on_done.call()

	func marks(h: Hints) -> void:
		if going: return
		h.goal = on_screen(spot()); h.locked = over == -1
		if held: return
		var c := on_screen(node.global_transform * box.get_center())
		if refuse != "" and turns % full_turn != 0: h.turn = c
		else: h.grab = c

	func finish() -> void:
		done = true; node.visible = true; node.transform = to; turns = 0
		if on_done.is_valid(): on_done.call()


## A plug on a cable.
class Plug:
	extends Place
	var cable: Cable

	func begin() -> void:
		super.begin(); cable.visible = true; node.transform = rest; _follow(); cable.reset(); cable.awake = 60

	func _follow() -> void:
		cable.plug_at = node.position; cable.plug_out = to.basis.z; cable.fit_length(cable.plug_at)

	func tick(dt: float) -> void:
		var was := node.position; super.tick(dt)
		if was.distance_squared_to(node.position) > 1e-7: _follow(); cable.awake = 90

	func _seat() -> void: super._seat(); _follow(); cable.awake = 200
	func finish() -> void: super.finish(); cable.visible = true; _follow(); cable.reset(); cable.awake = 60


## Pull something off and put it aside.
class Take:
	extends Pull
	var node: Node3D
	var out := Vector3(0, 0, 10)
	var after := Callable()
	var clip := "pick"
	var box: AABB
	var home: Vector3
	var gone := false

	func begin() -> void: node.visible = true; box = shape_of(node); home = node.position
	func path(k: float) -> Vector3: return (node.get_parent() as Node3D).global_transform * (home + out * k + node.basis * box.get_center())
	func hit(at: Vector2) -> bool: return not gone and (super.hit(at) or touches(node, box, at, 50))
	func apply() -> void:
		if gone: return
		node.position = home + out * t
		if t > 0.8: gone = true; held = false; g.sfx.play(clip, 25, 0.5)
	func tick(dt: float) -> void: # once it is free it floats off by itself
		if not gone or done: return
		t += dt * 5.0; node.position = home + out * t; g.moved()
		if t > 2.3: finish(); node.position = home
	func marks(h: Hints) -> void:
		if not gone: super.marks(h)
	func finish() -> void:
		done = true; node.visible = false
		if after.is_valid(): after.call()


## Turn something on a hinge: levers, covers, a drive that is pressed flat.
class Swing:
	extends Pull
	var node: Node3D
	var axis := Vector3(1, 0, 0)
	var from := 0.0
	var to := 0.0
	var tip := Vector3.ZERO ## the point the thumb pushes
	var clip := "click"
	var heavy := 0.3
	var each := Callable() ## called with how far it has turned
	var on_done := Callable()

	func _pose(k: float) -> Transform3D: return Transform3D(Basis(axis, lerpf(from, to, k)), node.position)
	func path(k: float) -> Vector3: return (node.get_parent() as Node3D).global_transform * (_pose(k) * tip)
	func begin() -> void: node.visible = true; node.transform = _pose(0.0)
	func push_back(m: float) -> float: return m * (1.0 - heavy) if t > 0.6 and m > 0.0 else m
	func apply() -> void:
		node.transform = _pose(t)
		if each.is_valid(): each.call(t)
		if t >= 0.985 and not done: finish(); g.sfx.play(clip, 40, 0.8); g.burst(path(1.0)); held = false
	func tick(dt: float) -> void:
		if not held and not done and t > 0.0: t = maxf(t - dt * 2.0, 0.0); apply(); g.moved() # springs back
	func finish() -> void:
		done = true; node.visible = true; node.transform = _pose(1.0)
		if on_done.is_valid(): on_done.call()


## Drive screws in or out. The screwdriver goes where you drag it and turns while it sits on a screw, until that screw is done.
class Screws:
	extends Act
	var list: Array = [] ## [node, seat position, outward direction]
	var loosen := false
	var fingers := false ## thumbscrews need no tool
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
		turn.clear()
		for i in list.size(): turn.append(0.0); list[i][0].visible = true; _apply(i)
		tip = Vector2(g.view_size.x * 0.74, g.view_size.y * 0.62); on = -1; held = false
		if not fingers: g.driver.visible = true

	func _at(i: int) -> Vector3: return (list[i][0].get_parent() as Node3D).global_transform * (list[i][1] as Vector3)
	func _out(i: int) -> Vector3: return ((list[i][0].get_parent() as Node3D).global_transform.basis * (list[i][2] as Vector3)).normalized()

	func _apply(i: int) -> void:
		var k: float = 1.0 - turn[i] if loosen else turn[i]; var o: Vector3 = list[i][2]
		var up := Vector3.UP if absf(o.y) < 0.9 else Vector3.RIGHT
		list[i][0].transform = Transform3D(Basis.looking_at(-o, up) * Basis(Vector3(0, 0, 1), -k * 14.0), (list[i][1] as Vector3) + o * depth * (1.0 - k))

	func _driver(dt: float) -> void:
		var i := maxi(on, 0); var o := _out(i); var p: Vector3
		var b := Basis.looking_at(-o, Vector3.UP if absf(o.y) < 0.9 else Vector3.RIGHT)
		if on >= 0: p = list[i][0].global_position + o * 0.25; b = b * Basis(Vector3(0, 0, 1), -turn[i] * 14.0 * (-1.0 if loosen else 1.0))
		else:
			var ro: Vector3 = g.cam.project_ray_origin(tip); var rd: Vector3 = g.cam.project_ray_normal(tip)
			var n: Vector3 = o if absf(o.dot(g.cam.global_basis.z)) > 0.25 else g.cam.global_basis.z
			var q = Plane(n, _at(0) + o * 1.6).intersects_ray(ro, rd); var far: float = ro.distance_to(q) if q != null else 60.0; p = ro + rd * minf(far, g.look.dist * 0.72)
		var w := Transform3D(b, p)
		if not g.driver.global_transform.is_equal_approx(w): g.driver.global_transform = g.driver.global_transform.interpolate_with(w, 1.0 - exp(-dt * 26.0)); g.moved()

	func press(at: Vector2) -> bool:
		if done: return false
		if not fingers:
			var a := on_screen(g.driver.global_position); var b := on_screen(g.driver.global_transform * Vector3(0, 0, 14))
			if Geometry2D.get_closest_point_to_segment(at, a, b).distance_to(at) < 120: held = true; grip = a - at; tip = a; return true
		for i in list.size():
			if turn[i] < 1.0 and at.distance_to(on_screen(_at(i))) < 95: held = true; tip = at; grip = Vector2.ZERO; return true
		return false

	func move(at: Vector2, _rel: Vector2) -> void: tip = at + grip
	func release() -> void: held = false; on = -1
	func tap(_at: Vector2) -> void: g.nudge()

	func tick(dt: float) -> void:
		if done: return
		_told -= dt; var was := on; on = -1
		if held: # the nearest screw counts, and a started one holds on; a finished one under the tip never hands over to its neighbour
			var best := 90.0
			for i in list.size():
				var d := tip.distance_to(on_screen(_at(i))) - (50.0 if i == was else 0.0)
				if d < best: best = d; on = i
			if on >= 0 and turn[on] >= 1.0: on = -1
		if on >= 0 and first >= 0 and on != first and turn[first] < 1.0:
			if _told <= 0.0: g.refuse(why_first); _told = 2.5
		elif on >= 0:
			turn[on] = minf(turn[on] + dt * speed * (1.0 if turn[on] < 0.8 else 0.6), 1.0); _apply(on); _tick += dt; g.moved()
			if _tick > 0.07: _tick = 0.0; g.sfx.play("tick", 5, 0.15 + 0.3 * turn[on])
			if turn[on] >= 1.0:
				g.sfx.play("click", 30, 0.75); g.burst(_at(on), 0.6)
				if loosen: list[on][0].visible = false
		if not fingers: _driver(dt)
		if turn.min() >= 1.0:
			done = true; held = false; g.driver.visible = false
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


## Peel protective film off by its tab.
class Peel:
	extends Pull
	var node: MeshInstance3D
	var size := Vector2(4.4, 4.4)
	var on_done := Callable()
	var _n := 0.0

	func path(k: float) -> Vector3: return node.global_transform * Vector3(size.x * 0.5 - 0.2 - k * size.x * 1.5, 0, 0.3 + sin(k * PI) * 1.2)
	func push_back(m: float) -> float: _n += absf(m); return m * 0.8
	func begin() -> void: node.visible = true; t = 0.0; apply()
	func apply() -> void:
		(node.material_override as ShaderMaterial).set_shader_parameter("p", t)
		if _n > 0.06: _n = 0.0; g.sfx.play("peel", 5, 0.25)
		if t >= 0.97 and not done: g.sfx.play("pick", 25, 0.5); held = false; finish()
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

	func begin() -> void: blob.visible = true; tube.visible = true; _apply()
	func _apply() -> void:
		var r := 0.12 + pow(amount, 0.5) * 0.62; blob.scale = Vector3(r, r, r * 0.42)
		(tube.get_node("Plunger") as Node3D).position.z = -amount * 1.6
	func hold(_at: Vector2) -> bool: held = true; return true
	func tap(_at: Vector2) -> void: g.say("Hold your thumb down to squeeze. Let go at the green mark.")
	func tick(dt: float) -> void:
		if held and not done: amount = minf(amount + dt * 0.42, 1.4); _apply(); g.moved()
	func release() -> void:
		if not held: return
		held = false
		if amount < 0.32: g.say("A little more. Aim for the size of a pea.")
		elif amount > 0.85: g.refuse("That’s too much. It would squeeze out over the edges, so you wipe it off and try again."); amount = 0.0; _apply()
		else: done = true; tube.visible = false; g.sfx.play("click", 15, 0.4); g.burst(blob.global_position); g.say("Just right. The cooler will spread it.")
	func marks(h: Hints) -> void:
		h.level = amount / 1.2; h.level_ok = Vector2(0.32, 0.85) / 1.2
		if not held: h.goal = on_screen(blob.global_position)
	func finish() -> void: done = true; amount = 0.5; blob.visible = true; _apply(); tube.visible = false


## Press down on spots, one tap each, each with its click.
class Press:
	extends Act
	var parent: Node3D
	var spots: Array[Vector3] = []
	var each := Callable() ## called with the number of the spot and how far it is pressed
	var hit: Array[float] = []
	var on := {}
	var clip := "snap"
	func begin() -> void:
		hit.clear()
		for i in spots.size(): hit.append(0.0); each.call(i, 0.0)
	func tap(at: Vector2) -> void:
		var best := 230.0; var k := -1
		for i in spots.size():
			var d := at.distance_to(on_screen(parent.global_transform * spots[i]))
			if not on.has(i) and d < best: best = d; k = i
		if k >= 0: on[k] = true; g.sfx.play("tick", 8, 0.3)
		else: g.nudge()
	func tick(dt: float) -> void:
		for i in on:
			if hit[i] < 1.0:
				hit[i] = minf(hit[i] + dt * 5.0, 1.0); each.call(i, hit[i]); g.moved()
				if hit[i] >= 1.0: g.sfx.play(clip, 40, 0.8); g.burst(parent.global_transform * spots[i])
		if hit.min() >= 1.0: done = true
	func marks(h: Hints) -> void:
		for i in spots.size():
			if not on.has(i): h.dots.append(on_screen(parent.global_transform * spots[i]))
	func finish() -> void:
		done = true
		for i in spots.size(): each.call(i, 1.0)


## Tap things. Each tap answers true when that was the last thing needed.
class Tap:
	extends Act
	var parent: Node3D
	var spots: Array = [] ## [position, what happens]
	var at_end := Callable()
	func tap(at: Vector2) -> void:
		var best := 200.0; var it: Array = []
		for s in spots:
			var d := at.distance_to(on_screen(parent.global_transform * (s[0] as Vector3)))
			if d < best: best = d; it = s
		if it.is_empty(): g.nudge(); return
		g.moved(); g.burst(parent.global_transform * (it[0] as Vector3), 0.6)
		if (it[1] as Callable).call(): done = true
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
		t = minf(t + dt / secs, 1.0); play.call(smoothstep(0.0, 1.0, t)); g.moved()
		if t >= 1.0: done = true
	func finish() -> void: done = true; play.call(1.0)


## A page on the monitor with buttons.
class Page:
	extends Act
	var open := Callable()
	var end := Callable()
	func begin() -> void: open.call(self)
	func finish() -> void:
		done = true
		if end.is_valid(): end.call()
