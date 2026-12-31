class_name Acts
## The things a hand can do. Each step of the build is a short list of these.
## Everything works with a tap, or by holding a thumb still. Dragging always turns the view.

class Act:
	extends RefCounted
	var g: Node3D ## the game
	var hint := ""
	var view := {} ## camera for this action only
	var done := false

	func begin() -> void: pass
	## Jump straight to the end state, used when continuing a saved build.
	func finish() -> void: done = true
	func tap(_at: Vector2) -> void: pass
	func hold(_at: Vector2) -> bool: return false ## a thumb that stays down; true when this action uses it
	func release() -> void: pass
	func tick(_dt: float) -> void: pass
	func marks(_h: Hints) -> void: pass

	func on_screen(p: Vector3) -> Vector2: return g.cam.unproject_position(p)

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


## Something that runs by itself once it is tapped. t goes from 0 to 1.
class Glide:
	extends Act
	var t := 0.0
	var going := false
	var secs := 0.4
	const REACH := 190.0

	func spot() -> Vector3: return Vector3.ZERO ## where to tap
	func apply() -> void: pass
	func ended() -> void: pass
	func hit(at: Vector2) -> bool: return at.distance_to(on_screen(spot())) < REACH

	func tap(at: Vector2) -> void:
		if done or going: return
		if hit(at): going = true; g.sfx.play("pick", 8, 0.25)
		else: g.nudge()

	func tick(dt: float) -> void:
		if not going or done: return
		t = minf(t + dt / secs, 1.0); apply(); g.moved()
		if t >= 1.0: done = true; ended(); g.burst(spot())

	func marks(h: Hints) -> void:
		if not going: h.goal = on_screen(spot())


## A part waits right by its slot. Tap the slot and it lines up and goes in.
class Place:
	extends Glide
	var node: Node3D
	var to: Transform3D ## where it ends up, inside its parent
	var out := Vector3(0, 0, 12) ## it is pushed in from here
	var side := Vector3.ZERO ## extra sideways shift that closes at the end
	var pose := Basis.IDENTITY ## how it is held before it is lined up
	var aside := Vector2(0.5, 0.63) ## the part of the screen it waits towards
	var apart := 0.3 ## 0 waits straight in front of the slot, 1 waits at that part of the screen
	var clip := "snap"
	var heavy := 0.6 ## how hard the last part pushes back, 0 to 1
	var turns := 0 ## quarter or half turns still needed; tapping the part turns it once
	var turn_by := PI / 2
	var turn_axis := Vector3(0, 0, 1)
	var full_turn := 4
	var refuse := ""
	var others: Array = [] ## wrong places: [offset, why]
	var on_done := Callable()
	var close_up := false ## the right and wrong places are tiny, so the nearest one counts

	var box: AABB
	var rest: Transform3D
	var from: Transform3D
	var _clock := 0.0
	var _ticked := false

	func begin() -> void:
		node.visible = true
		if box.size == Vector3.ZERO: box = shape_of(node)
		rest.basis = pose * _turned(); rest.origin = _rest_origin()
		node.transform = Transform3D(rest.basis, rest.origin + _local_dir(g.cam_basis_wanted().y) * -9.0)

	func _parent() -> Transform3D: return (node.get_parent() as Node3D).global_transform
	func _local_dir(v: Vector3) -> Vector3: return _parent().basis.inverse() * v
	func _turned() -> Basis: return to.basis * Basis(turn_axis, turns * turn_by)
	func _home(k: float) -> Vector3: return to.origin + out * (1.0 - k) + side * (1.0 - smoothstep(0.72, 1.0, k))
	func _mid() -> Vector3: return to.basis * box.get_center()
	func path(k: float) -> Vector3: return _parent() * (_home(k) + _mid())
	func spot() -> Vector3: return path(1.0)
	func wrong_spot(o: Array) -> Vector3: return _parent() * (_home(1.0) + _mid() + (o[0] as Vector3))

	func _rest_origin() -> Vector3:
		var n := (_parent().basis * out).normalized(); var f: Vector3 = g.cam_basis_wanted().z
		if absf(n.dot(f)) < 0.3: n = f
		var near := path(0.0); var far: Vector3 = g.through_screen(aside, Plane(n, near))
		return _parent().affine_inverse() * near.lerp(far, apart) - rest.basis * box.get_center()

	func tap(at: Vector2) -> void:
		if going or done: return
		var right := at.distance_to(on_screen(spot())); var on_part := touches(node, box, at, 40.0)
		var d_part := at.distance_to(on_screen(node.global_transform * box.get_center()))
		if refuse != "" and on_part and d_part < right:
			turns = (turns + 1) % full_turn; rest.basis = pose * _turned(); rest.origin = _rest_origin(); g.sfx.play("tick", 10, 0.4); return
		var near := REACH if not close_up else 260.0; var why := ""
		for o in others:
			var d := at.distance_to(on_screen(wrong_spot(o)))
			if d < right and d < near: near = d; why = o[1]
		if why != "": g.refuse(why); return
		if right < (260.0 if close_up else REACH) or (others.is_empty() and on_part):
			if turns % full_turn != 0: g.refuse(refuse); return
			going = true; from = node.transform; _clock = 0.0; g.sfx.play("pick", 8, 0.3)
		elif on_part: g.say("Now tap the place where it goes.")
		else: g.nudge()

	func tick(dt: float) -> void:
		if done: return
		if not going:
			if not node.transform.is_equal_approx(rest):
				node.transform = node.transform.interpolate_with(rest, 1.0 - exp(-dt * 14.0)); g.moved()
				if node.position.distance_squared_to(rest.origin) < 1e-5 and node.basis.x.distance_squared_to(rest.basis.x) < 1e-6: node.transform = rest
			return
		# line up, slide in, meet some resistance, then snap home
		_clock += dt; g.moved()
		var line := 0.2; var push := 0.2; var stall := 0.16 * heavy
		if _clock < line: node.transform = from.interpolate_with(Transform3D(to.basis, _home(0.0)), smoothstep(0.0, 1.0, _clock / line)); return
		var k := _clock - line; var stop := 1.0 - 0.16 * heavy - 0.001
		if k < push: t = pow(k / push, 1.5) * stop
		elif k < push + stall:
			t = stop
			if not _ticked: _ticked = true; g.sfx.play("tick", 12, 0.35)
		else: t = lerpf(stop, 1.0, (k - push - stall) / 0.05)
		if t >= 1.0: _seat()
		else: node.transform = Transform3D(to.basis, _home(t))

	func _seat() -> void:
		t = 1.0; done = true; node.transform = to; g.sfx.play(clip, 45, 0.85); g.burst(spot()); g.bump(_parent().basis * -out.normalized())
		if on_done.is_valid(): on_done.call()

	func marks(h: Hints) -> void:
		if going: return
		h.goal = on_screen(spot())
		if refuse != "" and turns % full_turn != 0: h.turn = on_screen(node.global_transform * box.get_center())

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
	extends Glide
	var node: Node3D
	var out := Vector3(0, 0, 10)
	var after := Callable()
	var clip := "pick"
	var box: AABB
	var home: Vector3

	func begin() -> void: node.visible = true; box = shape_of(node); home = node.position; secs = 0.45
	func spot() -> Vector3: return (node.get_parent() as Node3D).global_transform * (home + node.basis * box.get_center())
	func hit(at: Vector2) -> bool: return super.hit(at) or touches(node, box, at, 40)
	func apply() -> void: node.position = home + out * (t * t * 2.2)
	func ended() -> void: g.sfx.play(clip, 25, 0.5); finish(); node.position = home
	func finish() -> void:
		done = true; node.visible = false
		if after.is_valid(): after.call()


## Turn something on a hinge: levers, covers, a drive that is pressed flat.
class Swing:
	extends Glide
	var node: Node3D
	var axis := Vector3(1, 0, 0)
	var from := 0.0
	var to := 0.0
	var tip := Vector3.ZERO ## the point the finger pushes
	var clip := "click"
	var heavy := 0.3
	var on_done := Callable()

	func _pose(k: float) -> Transform3D: return Transform3D(Basis(axis, lerpf(from, to, k)), node.position)
	func spot() -> Vector3: return (node.get_parent() as Node3D).global_transform * (_pose(t) * tip)
	func begin() -> void: node.visible = true; node.transform = _pose(0.0); secs = 0.34 + 0.3 * heavy
	func apply() -> void: node.transform = _pose(1.0 - pow(1.0 - t, 1.0 + heavy * 2.5) if t < 1.0 else 1.0)
	func ended() -> void: finish(); g.sfx.play(clip, 30, 0.7)
	func finish() -> void:
		done = true; node.visible = true; node.transform = _pose(1.0)
		if on_done.is_valid(): on_done.call()


## Drive screws in or out. Hold a thumb anywhere: the screwdriver goes from screw to screw by itself, in the right order.
## A short tap does one screw.
class Screws:
	extends Act
	var list: Array = [] ## [node, seat position, outward direction]
	var loosen := false
	var fingers := false ## thumbscrews need no tool
	var cross := false ## snug each one first, then tighten, always swapping to the opposite one
	var first := -1 ## this one has to come first
	var depth := 0.7
	var speed := 1.5
	var on_done := Callable()
	var turn: Array[float] = []
	var plan: Array = [] ## [screw, how far]
	var at := 0
	var held := false
	var owed := 0 ## screws asked for with short taps
	var _gap := 0.0
	var _tick := 0.0

	func begin() -> void:
		turn.clear(); plan.clear(); at = 0; owed = 0; _gap = 0.0
		for i in list.size(): turn.append(0.0); list[i][0].visible = true; _apply(i)
		if first >= 0: plan.append([first, 1.0])
		if cross:
			for i in list.size(): plan.append([i, 0.6])
		for i in list.size():
			if i != first: plan.append([i, 1.0])
		if not fingers: g.driver.visible = true; g.driver.global_transform = _seat_of(plan[0][0], 5.0)

	func _at(i: int) -> Vector3: return (list[i][0].get_parent() as Node3D).global_transform * (list[i][1] as Vector3)

	func _apply(i: int) -> void:
		var k: float = 1.0 - turn[i] if loosen else turn[i]; var o: Vector3 = list[i][2]
		var up := Vector3.UP if absf(o.y) < 0.9 else Vector3.RIGHT
		list[i][0].transform = Transform3D(Basis.looking_at(-o, up) * Basis(Vector3(0, 0, 1), -k * 14.0), (list[i][1] as Vector3) + o * depth * (1.0 - k))

	## Where the screwdriver stands on a screw, or some way above it.
	func _seat_of(i: int, up: float) -> Transform3D:
		var n := list[i][0] as Node3D; var x := n.global_transform.orthonormalized(); return Transform3D(x.basis, x.origin + x.basis.z * (0.25 + up))

	func tap(_p: Vector2) -> void: owed = mini(owed + 1, plan.size() - at)
	func hold(_p: Vector2) -> bool: held = true; return true
	func release() -> void: held = false

	func tick(dt: float) -> void:
		if done: return
		var i: int = plan[at][0]; var upto: float = plan[at][1]; var work := held or owed > 0
		if _gap > 0.0 or not work:
			if work: _gap -= dt
			if not fingers:
				var w := _seat_of(i, 0.0 if _gap < 0.09 and work else 1.4)
				if not g.driver.global_transform.is_equal_approx(w): g.driver.global_transform = g.driver.global_transform.interpolate_with(w, 1.0 - exp(-dt * 26.0)); g.moved()
			return
		turn[i] = minf(turn[i] + dt * speed * 1.7, upto); _apply(i); _tick += dt; g.moved()
		if not fingers: g.driver.global_transform = _seat_of(i, 0.0)
		if _tick > 0.06: _tick = 0; g.sfx.play("tick", 5, 0.15 + 0.3 * turn[i])
		if turn[i] < upto: return
		if turn[i] >= 1.0:
			g.sfx.play("click", 28, 0.7); g.burst(_at(i), 0.6)
			if loosen: list[i][0].visible = false
		else: g.sfx.play("tick", 14, 0.4)
		owed = maxi(owed - 1, 0); at += 1; _gap = 0.17
		if at >= plan.size():
			done = true; g.driver.visible = false
			if on_done.is_valid(): on_done.call()

	func marks(h: Hints) -> void:
		for i in list.size():
			if turn[i] < 1.0 and i != plan[at][0]: h.dots.append(on_screen(_at(i)))
		h.dial = on_screen(_at(plan[at][0])); h.dial_t = turn[plan[at][0]]

	func finish() -> void:
		done = true; turn.clear(); g.driver.visible = false
		for i in list.size(): turn.append(1.0); list[i][0].visible = not loosen; _apply(i)
		if on_done.is_valid(): on_done.call()


## Peel protective film off.
class Peel:
	extends Glide
	var node: MeshInstance3D
	var size := Vector2(4.4, 4.4)
	var on_done := Callable()
	var _n := 0.0

	func spot() -> Vector3: return node.global_transform * Vector3(size.x * 0.5 - 0.2, 0, 0.3)
	func apply() -> void:
		(node.material_override as ShaderMaterial).set_shader_parameter("p", t * t * (3.0 - 2.0 * t)); _n += 1.0
		if _n > 6.0 and going: _n = 0; g.sfx.play("peel", 5, 0.25)
	func begin() -> void: node.visible = true; t = 0.0; secs = 0.75; apply()
	func hit(at: Vector2) -> bool: return super.hit(at) or at.distance_to(on_screen(node.global_position)) < REACH
	func ended() -> void: g.sfx.play("pick", 20, 0.4); finish()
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
