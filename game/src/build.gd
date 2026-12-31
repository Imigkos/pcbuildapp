class_name Build
extends RefCounted
## One complete PC, in the order people build them for real. Steps 1 to 6 happen on the table.
## Parts live in the case's own coordinates; the board group is laid flat for the table steps.

const M := preload("res://src/models.gd")
static var LIE := Transform3D(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0), Vector3(6.3, 3.4, 20.0)) ## the board flat on the bench

var g: Node3D
var p := {} ## every loose part by name
var c := {} ## cables by name
var steps: Array = []
var kept := {} ## screws that may be needed again


func on(q: Vector3) -> Vector3: return LIE * q
func z(up: float) -> float: return M.B.z + up
func sock(x: float, y: float, up: float) -> Vector3: return Vector3(M.SOCKET.x + x, M.SOCKET.y + y, z(up))


func loose(id: String, node: Node3D, parent: Node3D) -> Node3D:
	p[id] = node; node.visible = false; parent.add_child(node); return node


func screws(id: String, places: Array, out: Vector3, parent: Node3D, r := 0.4, thumb := false) -> Array:
	var list := []
	for i in places.size(): list.append([loose("%s%d" % [id, i], M.thumbscrew() if thumb else M.screw(r), parent), places[i], out])
	return list


func cable(id: String, kind: String, parent: Node3D, src: Vector3, dir: Vector3, spec: Array) -> void:
	var q := Cable.new(); parent.add_child(q); q.visible = false
	q.setup(spec[0], spec[1], spec[2], spec[3], spec[4] if spec.size() > 4 else Color(Parts.of("cables").tint * 256 + 255), spec[5] if spec.size() > 5 else Color(Parts.of("cables").tint2 * 256 + 255), spec.size() < 7)
	q.src = src; q.src_dir = dir; c[id] = q
	loose("plug_" + id, M.plug() if kind == "gpu" else M.plug_of(kind), parent)


# ---------- short ways to write an action ----------
func place(id: String, hint: String, to: Transform3D, out: Vector3, more := {}) -> Acts.Place:
	return _fill(Acts.Place.new(), {"node": p[id], "hint": hint, "to": to, "out": out}, more)

func plug(id: String, hint: String, to: Transform3D, more := {}) -> Acts.Plug:
	return _fill(Acts.Plug.new(), {"node": p["plug_" + id], "cable": c[id], "hint": hint, "to": to, "out": to.basis.z * 3.4, "clip": "click"}, more)

func turn(list: Array, hint: String, more := {}) -> Acts.Screws:
	return _fill(Acts.Screws.new(), {"list": list, "hint": hint}, more)

func swing(id: String, hint: String, from: float, to: float, tip: Vector3, more := {}) -> Acts.Swing:
	return _fill(Acts.Swing.new(), {"node": p[id], "hint": hint, "from": from, "to": to, "tip": tip}, more)

func take(id: String, hint: String, out: Vector3, more := {}) -> Acts.Take:
	return _fill(Acts.Take.new(), {"node": p[id], "hint": hint, "out": out}, more)

func show(hint: String, secs: float, play: Callable) -> Acts.Show:
	return _fill(Acts.Show.new(), {"hint": hint, "secs": secs, "play": play}, {})

func _fill(a, base: Dictionary, more: Dictionary):
	a.g = g
	for k in base: a.set(k, base[k])
	for k in more: a.set(k, more[k])
	return a

func view(at: Vector3, yaw: float, tilt: float, dist: float) -> Dictionary: return {"at": at, "yaw": yaw, "tilt": tilt, "dist": dist}
func move(x: float, y: float, zz: float, b := Basis.IDENTITY) -> Transform3D: return Transform3D(b, Vector3(x, y, zz))


func setup(game: Node3D) -> void:
	g = game
	var rig: Node3D = g.rig; var pc: Node3D = g.pc
	var S := M.SOCKET; var N := M.names
	# table parts
	loose("lever", M.lever(), rig).position = sock(3.15, 2.5, 0.5); p.lever.visible = true
	loose("cover", M.cover(), rig).position = sock(0, 2.75, 0.84); p.cover.visible = true
	loose("cap", M.cap(), p.cover).visible = true
	var framed := Parts.framed(); var dy := M.Y0 + 5.2; p.cover.visible = framed; var headers := M.heads()
	loose("cpu", M.cpu(), rig)
	loose("ssd", M.ssd(), rig)
	loose("ssdcover", M.ssd_cover(), rig).position = Vector3(-9.8, M.SSD.y, z(0.62)); p.ssdcover.visible = true
	loose("padfilm", M.film(7.8, 2.0), p.ssdcover).transform = Kit.at(-0.2, 0, -0.03, 0, PI, 0)
	var cs := screws("cs", [Vector3(-5.0, M.SSD.y, z(1.24))], Vector3(0, 0, 1), rig, 0.26); p.cs0.visible = true; p.cs0.position = cs[0][1]
	var ds := screws("ds", [Vector3(M.SSD.x - 8.0, M.SSD.y, z(0.62))], Vector3(0, 0, 1), rig, 0.26)
	for i in 4: loose("latch%d" % i, M.latch(), rig).position = Vector3(M.SLOTS[1 if i < 2 else 3], M.SLOT_Y + (7.2 if i % 2 == 0 else -7.2), M.B.z); p["latch%d" % i].visible = true
	loose("ram0", M.ram(), rig); loose("ram1", M.ram(), rig)
	for i in 2:
		loose("clip%d" % i, M.clip(), rig).position = sock(0, 7.1 - i * 14.2, 0.3); p["clip%d" % i].visible = Parts.own_plate()
		loose("bar%d" % i, M.bar() if Parts.own_plate() else M.bar_wide(), rig)
	loose("backplate", M.back_plate(), rig)
	var holes := []; var holes2 := []
	for q in M.mounts(): holes.append(sock(q.x, q.y, 1.3)); holes2.append(sock(q.x, q.y, 0.55 if Parts.own_plate() else 1.25))
	var ks := screws("ks", holes, Vector3(0, 0, 1), rig, 0.34)
	for i in 4: p["ks%d" % i].visible = Parts.own_plate(); p["ks%d" % i].position = holes[i]
	var bs := screws("bs", holes2, Vector3(0, 0, 1), rig, 0.34)
	loose("cooler", M.cooler(), rig); g.spins.append_array(p.cooler.find_children("Spin", "", true, false)); var wet := Parts.liquid(); var rad := M.rad_at()
	if wet: _hoses(rig); loose("rad", M.radiator(), pc); g.spins.append_array(p.rad.find_children("Spin", "", true, false))
	loose("film", M.film(4.5, 4.5), p.cooler).transform = Kit.at(0, 0, -0.03, 0, PI, 0)
	var posts := []
	for q in M.COOLER_POSTS: posts.append(sock(q.x, q.y, 2.4))
	var os := screws("os", posts, Vector3(0, 0, 1), rig, 0.55); kept["os"] = os
	var paste := Kit.new(); paste.add(Kit.mat(0xa9b1b3, 0.3), Kit.lathe([Vector2(1, 0), Vector2(0.96, 0.35), Vector2(0.75, 0.7), Vector2(0.4, 0.92), Vector2(0, 1)], 28)); loose("paste", paste.done(), rig).position = sock(0, 0, 1.0)
	loose("tube", M.syringe(), rig).transform = Transform3D(Basis.from_euler(Vector3(-0.45, 0.4, 0)), sock(0.1, -0.2, 1.25))
	var tall: String = Parts.shape()
	cable("cpufan", "fan", rig, {"tower": sock(5.0, 6.1, 6.0), "twin": sock(0.3, 6.1, 6.2), "low": sock(2.0, 4.8, 5.0), "liquid": Vector3(-9.6, 37.3, -3.9)}[tall], Vector3(0, 1, 0) if not wet else Vector3(0, -1, 0).normalized(), [4, 1, 0.075, 0.17, Color("15181a"), Color("3a4247"), false]); c.cpufan.down = Vector3(0, 0, -1); c.cpufan.slack = 10.0; c.cpufan.straight = 0.6; c.cpufan.tail = 1.0
	if wet: # the pump has a cable of its own
		c.cpufan.down = Vector3(0, -1, 0); c.cpufan.slack = 5.0
		cable("pump", "fan", rig, sock(-2.2, 2.6, 4.0), Vector3(-1, 0, 0).normalized(), [4, 1, 0.075, 0.17, Color("15181a"), Color("3a4247"), false]); c.pump.slack = 5.0; c.pump.straight = 0.5; c.pump.tail = 1.1
	c.cpufan.solids = [AABB(Vector3(-40, -20, -20), Vector3(80, 80, 20 + z(0.3))), {"tower": AABB(sock(-3.5, -6.2, 3.8), Vector3(9.8, 12.4, 12)), "twin": AABB(sock(-8.2, -6.2, 4.4), Vector3(16.4, 12.4, 12)), "low": AABB(sock(-5.0, -4.6, 1.5), Vector3(10, 9.2, 5.2)), "liquid": AABB(sock(-3.8, -3.8, 1.5), Vector3(7.6, 7.6, 4.2))}[tall]] as Array[AABB]
	# case parts
	var th := screws("th", [Vector3(M.X0 - 0.05, M.Y1 - 3, M.Z1 - 1.5), Vector3(M.X0 - 0.05, M.Y0 + 3, M.Z1 - 1.5)], Vector3(-1, 0, 0), pc, 0.4, true)
	var tb := screws("tb", [Vector3(M.X0 - 0.05, M.Y1 - 3, M.Z0 + 1.1), Vector3(M.X0 - 0.05, M.Y0 + 3, M.Z0 + 1.1)], Vector3(-1, 0, 0), pc, 0.4, true)
	loose("glass", M.glass(), pc); loose("back", M.back_panel(), pc)
	loose("standoff", M.standoff(), pc)
	loose("front", M.front(), pc).visible = true
	var spots_f := M.front_fans(); var ff := []; var rest := Kit.new(); var one := M.screw() as MeshInstance3D
	for i in spots_f.size():
		loose("ff%d" % i, M.fan(), pc); g.spins.append(p["ff%d" % i].get_node("Spin"))
		for a in [[1, -1], [-1, 1], [1, 1], [-1, -1]]:
			var q := Vector3(M.X1 - 0.55, spots_f[i].y + a[0] * M.fan_hole(), a[1] * M.fan_hole())
			if i == 0: ff.append(q)
			else: rest.add_mesh(one.mesh, Transform3D(Basis.looking_at(Vector3(-1, 0, 0)), q))
	one.free()
	var fr := screws("fr", ff, Vector3(1, 0, 0), pc); loose("frest", rest.done(), pc)
	var nine := []
	for q in M.board_screws(): nine.append(Vector3(q.x, q.y, z(0.05)))
	var ms := screws("ms", nine, Vector3(0, 0, 1), rig)
	loose("psu", M.psu(), pc)
	var pscrew := screws("ps", [Vector3(-21.05, M.PSU_AT.y + 3.6, -8.2), Vector3(-21.05, M.PSU_AT.y - 3.6, 5.2), Vector3(-21.05, M.PSU_AT.y + 3.6, 5.2), Vector3(-21.05, M.PSU_AT.y - 3.6, -8.2)], Vector3(-1, 0, 0), pc)
	var disk := Parts.disk(); var leads := 3 if disk == "none" else 4
	for i in leads:
		var k := Kit.new(); k.box(Mat.DARK, 1.0, 1.05, 2.5, 0.5, 0, 0, 0.08).box(Mat.CORAL, 0.1, 1.08, 2.52, 0.7, 0, 0)
		for w in 4: k.add(Mat.RUBBER, Kit.tube([Vector3(1.0, 0, -0.9 + w * 0.6), Vector3(2.0, -0.1, -0.9 + w * 0.55), Vector3(2.9, -0.4, -1.4 + w * 0.4), Vector3(3.6, -0.6, -2.2 + w * 0.3)], 0.24, 8))
		loose("mod%d" % i, k.done(), pc)
	loose("backcables", M.back_cables(), pc)
	loose("rearfan", M.rear_fan(), pc); g.spins.append(p.rearfan.get_node("Spin"))
	var fs := screws("fs", [Vector3(-21.2, 34.65, -3.45), Vector3(-21.2, 24.15, 7.05), Vector3(-21.2, 34.65, 7.05), Vector3(-21.2, 24.15, -3.45)], Vector3(-1, 0, 0), pc)
	var flat := [4, 1, 0.075, 0.17, Color("15181a"), Color("3a4247"), false]
	cable("main", "main", pc, Vector3(9.2, 26, -9.9), Vector3(0, 0, 1), [12, 2, 0.15, 0.4]); c.main.side0 = Vector3.UP; c.main.slack = 11.0; c.main.straight = 1.4; c.main.tail = 1.9
	cable("cpu", "cpu", pc, Vector3(-12.7, 37.4, -9.9), Vector3(0, 0, 1), [4, 2, 0.17, 0.42]); c.cpu.slack = 9.0; c.cpu.straight = 1.2; c.cpu.tail = 1.9
	loose("decoy", M.plug_of("pcie"), pc)
	# each front fan has its own cable. A board with fewer plugs than fans gets a splitter for the last two
	var heads_f := ["SYS_FAN1", "SYS_FAN3", "SYS_FAN4"].filter(func(q): return headers.has(q)); var lines := mini(spots_f.size(), heads_f.size()); var shared := lines < spots_f.size()
	var rise := Vector3(0, 0.75, 0.66).normalized()
	for i in lines: cable("fan%d" % i, "fan", pc, Vector3(-1.0, 37.4, -9.9) if i == 0 else Vector3(-5.6 + i * 1.4, M.SHROUD - 0.1, -8.25), Vector3(0, 0, 1) if i == 0 else rise, flat)
	cable("rear", "fan", pc, Vector3(-18.4, 23.4, 1.6), Vector3(0.6, -0.8, 0).normalized(), flat)
	cable("panel", "panel", pc, Vector3(3.7, M.SHROUD - 0.1, -8.25), rise, [2, 1, 0.075, 0.2, Color("15181a"), Color("c9402a"), false])
	cable("usb", "usb", pc, Vector3(9.2, 15.5, -9.9), Vector3(0, 0, 1), [1, 1, 0.33, 0.1, Color("1a2a44"), Color("1a2a44"), false]); c.usb.side0 = Vector3.UP
	cable("audio", "audio", pc, Vector3(-14.6, M.SHROUD - 0.1, -8.25), rise, [4, 1, 0.075, 0.17, Color("15181a"), Color("3a4247"), false])
	for i in lines: c["fan%d" % i].slack = 9.0 if i == 0 else 6.0; c["fan%d" % i].straight = 0.5; c["fan%d" % i].tail = 1.3
	for q in ["rear", "panel", "usb", "audio"]: c[q].slack = {"rear": 3.4, "panel": 6.0, "usb": 9.0, "audio": 6.0}[q]; c[q].straight = 0.5; c[q].tail = 1.3
	if disk != "none": _disk(pc, flat)
	if Parts.of("roof").n > 0: _roof_parts(pc, flat)
	loose("covers", Node3D.new(), pc); p.covers.visible = true; var cvs := []; var wide: int = Parts.of("gpu").slots; var words := ["", "", "two", "three"][wide] as String
	for i in wide:
		var y := 17.6 - i * 2.03; var q := M.slot_cover_shape().done(); q.position = Vector3(M.X0, y, 0); p.covers.add_child(q); cvs.append(Vector3(M.X0 + 0.5, y, 5.1))
	var vs := screws("vs", cvs, Vector3(0, 0, 1), pc, 0.36)
	for i in wide: p["vs%d" % i].visible = true; p["vs%d" % i].position = cvs[i]
	loose("gpu", M.gpu(), pc); g.spins.append_array(p.gpu.find_children("Spin", "", true, false))
	var gs := screws("gs", [Vector3(-20.2, 16.95, 4.8), Vector3(-20.2, 14.9, 4.8)], Vector3(0, 0, 1), pc, 0.36)
	var new_plug: bool = Parts.of("gpu").plug == "16"
	cable("gpu", "gpu" if new_plug else "pcie", pc, Vector3(9.4, M.SHROUD - 0.1, 6.55), Vector3(0, 1, 0), [6, 2, 0.17, 0.33] if new_plug else [4, 2, 0.17, 0.42])
	var twice: bool = Parts.of("gpu").plug == "8x2"
	if twice: cable("gpu2", "pcie", pc, Vector3(8.4, M.SHROUD - 0.1, 6.55), Vector3(0, 1, 0), [4, 2, 0.17, 0.42]); c.gpu.src.x = 10.3
	var rear := Basis(Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(-1, 0, 0))
	cable("screen", "screen", pc, Vector3(-58, -5.4 + dy, -14), Vector3(1, 0, 0), [1, 1, 0.42, 0.1, Color("15181a"), Color("15181a"), false]); cable("mains", "mains", pc, Vector3(-58, -5.4 + dy, -3), Vector3(1, 0, 0), [1, 1, 0.55, 0.1, Color("15181a"), Color("15181a"), false])
	for q in ["screen", "mains"]: c[q].side0 = Vector3(0, 0, 1); c[q].front = 99.0; c[q].tail = 4.0; c[q].straight = 1.0; c[q].solids = [AABB(Vector3(-99, -40 + dy, -60), Vector3(160, 34.2, 140))] as Array[AABB]
	for i in 3: loose("tie%d" % i, M.tie(), pc)

	# ---------- the steps ----------
	var late := []
	var st := func(title: String, tip: String, v: Dictionary, acts: Array, start := Callable()): steps.append({"title": title, "tip": tip, "view": v, "acts": acts, "start": start})
	var top := 1.02
	var lever_up := swing("lever", "Pull the small metal lever up.", 0.0, -2.0, Vector3(0, -5.2, 0.2), {"heavy": 0.2})
	var turn_it := "It’s the wrong way round. Both gold triangles must be in the same corner. Tap the processor to turn it."
	if framed:
		st.call("Open the processor socket", "Never touch the pins. They bend easily.", view(on(S), 0.25, 0.92, 48), [lever_up,
			swing("cover", "Lift the metal frame. Leave the black cap on.", 0.0, -1.95, Vector3(0.9, -5.7, 0.1), {"heavy": 0.1, "clip": "tick"})])
	else: st.call("Open the processor socket", "This socket has no frame. The lever alone holds the processor.", view(on(S), 0.25, 0.92, 48), [lever_up])
	st.call("Place the processor", "It needs no force at all. If it won’t sit flat, lift it and check the triangle." if framed else "On this one the pins are on the processor. Hold it by its edges. It drops in by itself, or not at all.", view(on(S), 0.0, 1.12, 44), [
		place("cpu", "Tap the processor to turn it until its gold triangle matches the socket’s. Then drag it onto the socket.", move(S.x, S.y, z(0.55)), Vector3(0, 0, 6), {"turns": 2, "heavy": 0.0, "clip": "tick", "refuse": turn_it})])
	if framed: st.call("Close the socket", "The lever does need force, and that’s normal.", view(on(S), 0.25, 0.92, 48), [
		swing("cover", "Close the metal frame.", -1.95, 0.0, Vector3(0.9, -5.7, 0.1), {"heavy": 0.1, "clip": "tick"}),
		swing("lever", "Push the lever all the way down. Firm pressure is right.", -2.0, 0.0, Vector3(0, -5.2, 0.2), {"heavy": 0.55, "clip": "snap", "each": func(t): var up := maxf(t - 0.55, 0.0) / 0.45; p.cap.position.z = up * 0.5; p.cap.rotation.x = up * 0.12}),
		show("Pop! The cap comes off by itself. Keep it in case the board ever goes back to the shop.", 1.5, func(t): p.cap.position = Vector3(t * 7, -t * 9, 0.5 + sin(t * PI) * 9 + t * 2); p.cap.rotation = Vector3(0.12 + t * 7, t * 3, 0); p.cap.visible = t < 1.0)])
	else: st.call("Close the socket", "Keep a finger on the processor so it stays flat.", view(on(S), 0.25, 0.92, 48), [
		swing("lever", "Push the lever down until it hooks in at the side.", -2.0, 0.0, Vector3(0, -5.2, 0.2), {"heavy": 0.3, "clip": "snap"})])
	var tilt := 0.5
	st.call("Fit the SSD", "The screw is tiny. Put it somewhere safe before you do anything else.", view(on(Vector3(-9.5, 14.0, z(0))), 0.12, 0.95, 46), [
		turn(cs, "Drag the screwdriver onto the screw and keep it there.", {"loosen": true}),
		take("ssdcover", "Lift the heatsink off.", Vector3(0, 0, 8)),
		place("ssd", "Drag the drive to its slot. It goes in at an angle.", Transform3D(Basis(Vector3(0, 1, 0), tilt), M.SSD), Vector3(-cos(tilt), 0, sin(tilt)) * 5.0, {"heavy": 0.3, "clip": "tick"}),
		swing("ssd", "Press the raised end down flat.", tilt, 0.0, Vector3(-7.6, 0, 0), {"axis": Vector3(0, 1, 0), "heavy": 0.4, "clip": "tick"}),
		turn(ds, "Fasten it with its tiny screw.", {"depth": 0.4}),
		_fill(Acts.Peel.new(), {"node": p.padfilm, "size": Vector2(7.8, 2.0), "hint": "Drag the red tab to peel the blue film off the heatsink’s pad.", "view": view(on(Vector3(-9.8, 1.5, z(1))), 0.0, 1.1, 40)}, {}),
		place("ssdcover", "Put the heatsink back over the drive.", move(-9.8, M.SSD.y, z(0.62)), Vector3(0, 0, 7), {"heavy": 0.1, "clip": "tick"}),
		turn(cs, "Fasten the heatsink.", {})], func(): p.ssd.position = M.SSD)
	steps[-1].acts[5].set_meta("before", func(): p.ssdcover.visible = true; p.ssdcover.transform = Transform3D(Basis(Vector3(1, 0, 0), PI), Vector3(-9.8, 1.5, z(1.4))))
	# memory
	var ram_view := view(on(Vector3(-0.2, 25.0, z(1))), 0.5, 0.82, 50)
	var latch := func(i: int, open: float): p["latch%d" % i].rotation.x = open * (-0.55 if i % 2 == 0 else 0.55)
	var opened := {}
	var spots := []
	for i in 4: spots.append([p["latch%d" % i].position + Vector3(0, 0, 0.8), func(): opened[i] = true; latch.call(i, 1.0); g.sfx.play("click", 15, 0.5); return opened.size() == 4])
	var ram_acts := [_fill(Acts.Tap.new(), {"parent": rig, "spots": spots, "hint": "Open the four white latches. They belong to the 2nd and 4th slots.", "at_end": func(): for i in 4: latch.call(i, 1.0)}, {})]
	for n in 2:
		var x := M.SLOTS[1 + n * 2]; var bad := []
		for i in 4:
			if i != 1 + n * 2 and not (n == 1 and i == 1): bad.append([Vector3(M.SLOTS[i] - x, 0, 0), "That slot works, but two sticks run slower there. Use the 2nd and 4th slots from the processor." if i % 2 == 0 else "Good slot, but start with the marked one."])
		var node: Node3D = p["ram%d" % n]
		ram_acts.append(place("ram%d" % n, ["Put the first stick in the 2nd slot from the processor.", "The second stick goes in the 4th slot."][n], move(x, M.SLOT_Y, z(1.0)), Vector3(0, 0, 7), {"heavy": 0.2, "clip": "tick", "others": bad}))
		ram_acts.append(_fill(Acts.Press.new(), {"parent": rig, "spots": [Vector3(x, M.SLOT_Y + 5.6, z(4.8)), Vector3(x, M.SLOT_Y - 5.6, z(4.8))] as Array[Vector3], "hint": "Tap each end to press it in.", "each": func(i: int, t: float):
			node.set_meta("e%d" % i, t); var a := 0.5 * (1.0 - float(node.get_meta("e0", 0.0))); var b := 0.5 * (1.0 - float(node.get_meta("e1", 0.0)))
			node.transform = Transform3D(Basis(Vector3(1, 0, 0), atan((a - b) / 11.2)), Vector3(x, M.SLOT_Y, z(0.5) + (a + b) / 2)); latch.call(n * 2 + i, 1.0 - t)}, {})); ram_acts[-1].set_meta("stick", n)
	st.call("Fit the memory", "With two sticks, use the 2nd and 4th slots. The board’s manual confirms it.", ram_view, ram_acts)
	var far := 7.1 if Parts.own_plate() else 3.9; var bar_z := 0.3 if Parts.own_plate() else 1.0
	var bars := [place("bar0", "Lay the first metal bar over the holes." if Parts.own_plate() else "Lay the first metal bar on the upper two posts.", move(S.x, S.y + far, z(bar_z)), Vector3(0, 0, 6), {"heavy": 0.0, "clip": "tick"}),
		place("bar1", "Now the second bar.", move(S.x, S.y - far, z(bar_z), Basis.IDENTITY if Parts.own_plate() else Basis(Vector3(0, 0, 1), PI)), Vector3(0, 0, 6), {"heavy": 0.0, "clip": "tick"}),
		turn(bs, "Fasten both bars.", {})]
	if Parts.own_plate(): st.call("Fit the cooler’s bracket", "Do this before the board goes in the case. The back is hard to reach later.", view(on(sock(0, -0.5, 1)), 0.0, 1.0, 56), [
		turn(ks, "This cooler doesn’t use the plastic clips. Take out their four screws.", {"loosen": true}),
		take("clip0", "Lift off the first clip.", Vector3(0, 0, 7)), take("clip1", "And the second one.", Vector3(0, 0, 7))] + bars)
	else:
		var stood := Transform3D(Basis(Vector3.UP, PI), Vector3(-6.3, -5.0 + dy - M.BOARD_LOW, -8.7)); var from_back := view(stood * S, 0.0, 0.1, 66)
		var flip := func(t: float): rig.transform = LIE.interpolate_with(stood, t); rig.position.y += sin(t * PI) * 9.0
		st.call("Fit the cooler’s bracket", "This board has four bare holes, so the cooler brings its own plate for the back. Forget it and the board has to come out again.", view(on(sock(0, -0.5, 1)), 0.0, 1.0, 56), [
			_fill(show("Stand the board up to reach its back.", 1.3, flip), {"view": from_back}, {}),
			_fill(place("backplate", "Push the plate’s four posts through the four holes.", move(S.x, S.y, z(0)), Vector3(0, 0, -6), {"heavy": 0.2, "clip": "tick", "by_middle": true}), {"view": from_back}, {}),
			show("Lay it down again, and keep a hand on the plate.", 1.3, func(t): flip.call(1.0 - t))] + bars)
	# a liquid cooler goes on once everything else is in the case, because its hoses tie it to the radiator
	if wet: _roof(st, rad)
	var see := func(in_case: Dictionary, on_table: Dictionary) -> Dictionary: return in_case if wet else on_table
	var bench := Transform3D(Basis(Vector3(1, 0, 0), PI), Vector3(-6, -14, z(15.4)) if not wet else Vector3(-5, 22, 24))
	var peel: Acts.Peel = _fill(Acts.Peel.new(), {"node": p.film, "size": Vector2(4.5, 4.5), "hint": "Drag the red tab to peel the film off the cooler’s base.", "view": see.call(view(Vector3(-5, 22, 24), 0.1, 0.1, 54), view(on(Vector3(-6, -14, z(13.5))), 0.15, 0.85, 54))}, {})
	peel.set_meta("before", func(): p.cooler.visible = true; p.cooler.transform = bench)
	st.call("Peel and paste", "Forgetting this film is a classic mistake, and the processor overheats.", see.call(view(sock(0, 0, 1), 0.35, 0.25, 40), view(on(S), 0.1, 0.95, 40)), [peel,
		_fill(Acts.Paste.new(), {"blob": p.paste, "tube": p.tube, "hint": "Hold your thumb down to squeeze out paste. Let go at the size of a pea."}, {})])
	steps[-1].acts[1].set_meta("before", func(): p.cooler.visible = false)
	st.call("Mount the cooler", "For real, turn each screw a few times, then switch to the opposite one until all are tight. That spreads the paste evenly.", see.call(view(sock(1.5, 1.0, 4), 0.42, 0.16, 86), view(on(sock(0, -1.0, 4)), 0.28, 0.85, 82)), [
		place("cooler", "Press the pump straight onto the paste, with its hoses towards the memory." if wet else "Lower the cooler straight down onto the paste.", move(S.x, S.y, z(top)), Vector3(0, 0, 9), {"heavy": 0.2, "clip": "thunk", "aside": Vector2(0.5, 0.6), "on_done": func(): p.paste.visible = false}),
		turn(os, "Tighten the four screws, one after the other.", {"speed": 1.3, "depth": 0.9})])
	if not wet: st.call("Plug in the cooler’s fan", "Without this plug the fan never spins, and the processor gets hot.", view(on(Vector3(-7.0, 35.0, z(2))), PI - 0.35, 0.72, 44), [
		plug("cpufan", "You’re looking from the other side now. The small plug goes onto CPU_FAN, at the board’s top edge.", _to(M.heads()["CPU_FAN"], 0.25), {"aside": Vector2(0.45, 0.60), "others": [[M.heads()["AIO_PUMP"] - M.heads()["CPU_FAN"], "That one is for a liquid cooler’s pump. An air cooler’s fan goes on CPU_FAN, right next to it.", true]], "heavy": 0.2})])
	else:
		var pins := view(Vector3(-9.6, 33.0, -6), 0.16, -0.32, 44)
		st.call("Plug in the pump and its fans", "Without these plugs no water moves and no fan turns, and the processor gets hot.", pins, [
			plug("pump", "The pump’s small plug goes onto AIO_PUMP.", _to(M.heads()["AIO_PUMP"], 0.25), {"aside": Vector2(0.24, 0.55), "heavy": 0.2}),
			plug("cpufan", "The radiator’s fans share one plug. It goes onto CPU_FAN, right next to it.", _to(M.heads()["CPU_FAN"], 0.25), {"aside": Vector2(0.72, 0.55), "heavy": 0.2})])
		steps[-1].acts[0].set_meta("firm", true); g.build = self
		late = steps.slice(-4); steps.resize(steps.size() - 4)
	# case
	st.call("Open the case", "Lay glass flat on something soft, never on a hard floor.", view(Vector3(-4, 19, 4), -0.95, 0.14, 128), [
		show("The board is ready. Now the case.", 1.8, func(t): g.to_case(t)),
		turn(th, "Undo the two thumbscrews. Hold a finger on each.", {"loosen": true, "fingers": true}),
		_fill(take("glass", "Slide the glass panel off. The panel on the other side comes off the same way.", Vector3(0, 0, 12)), {"view": view(Vector3(2, 18, 0), 0.35, 0.16, 130)}, {})], func(): g.show_case())
	st.call("Check the standoffs", "One behind every hole in the board, and none anywhere else. Otherwise the board can short.", view(Vector3(0, 19, -9), 0.18, 0.12, 84), [
		place("standoff", "%s are in. The one in the middle is missing, so put it in." % ("Eight" if Parts.atx() else "Seven"), move(M.MISSING.x, M.MISSING.y, z(-0.15)), Vector3(0, 0, 6), {"heavy": 0.0, "clip": "tick", "aside": Vector2(0.64, 0.52)}),
		turn([[p.standoff, Vector3(M.MISSING.x, M.MISSING.y, z(-0.75)), Vector3(0, 0, 1)]], "Hold a finger on it to screw it in.", {"fingers": true, "depth": 0.6})])
	var turned := Basis(Vector3(0, 1, 0), -PI / 2); var fan_more := {"by_middle": true, "turn_by": PI, "turn_axis": Vector3(0, 1, 0), "full_turn": 2, "either_way": true, "refuse": "-", "heavy": 0.0, "clip": "tick"}
	var fan_acts := [take("front", "Pull off the front panel. It’s only held by clips.", Vector3(13, 0, 0))]; fan_acts[0].view = view(Vector3(6, 19, 0), 0.95, 0.14, 132)
	for i in spots_f.size():
		var more := fan_more.duplicate(); more["turns"] = [1, 0, 1][i]; more["aside"] = Vector2(0.36, 0.5)
		fan_acts.append(place("ff%d" % i, ["Fresh air has to come in here. The arrow on the frame shows which way a fan blows. Tap the fan to turn it, then drag it to %s." % ("the top place" if spots_f.size() > 1 else "its place"), "The next one. Check its arrow too.", "And the last one."][i], move(spots_f[i].x, spots_f[i].y, 0, turned), Vector3(-1.0, 0, 17), more))
	fan_acts.append(_fill(turn(fr, "Fasten the %sfan with its four screws. They go in from the front." % ("top " if spots_f.size() > 1 else ""), {"speed": 1.8}), {"view": view(Vector3(M.X1, spots_f[0].y, 0), 1.45, 0.08, 72)}, {}))
	if spots_f.size() > 1: fan_acts.append(_fill(show("The other fan%s in the same way." % (" gets its four screws" if spots_f.size() == 2 else "s get their four screws"), 1.6, func(t): p.frest.visible = t > 0.4), {"view": view(Vector3(M.X1, spots_f[1].y, 0), 1.2, 0.08, 96)}, {}))
	fan_acts.append(_fill(place("front", "Press the front panel back on.", Transform3D.IDENTITY, Vector3(13, 0, 0), {"by_middle": true, "heavy": 0.1, "clip": "thunk", "aside": Vector2(0.72, 0.5)}), {"view": view(Vector3(6, 19, 0), 0.95, 0.14, 132)}, {}))
	st.call("Fit the front fans" if spots_f.size() > 1 else "Fit the front fan", "Cool air comes in at the front, warm air leaves at the back.", view(Vector3(8, 22, 0), 0.42, 0.10, 118), fan_acts)
	st.call("Mount the board", "Start with the centre screw, and stop when each one is snug.", view(Vector3(1, 17.5, 0), 0.12, 0.22, 122), [
		_fill(Acts.Place.new(), {"node": rig, "to": Transform3D.IDENTITY, "out": Vector3(0, 0, 24), "side": Vector3(1.4, 0, 0), "box": AABB(Vector3(-18.5, M.BOARD_LOW, -9), Vector3(24.4, 35.4 - M.BOARD_LOW, 9)), "heavy": 0.2, "clip": "thunk", "aside": Vector2(0.52, 0.56), "hint": "Lower the board onto the standoffs, with its ports towards the back of the case."}, {}),
		_fill(turn(ms, ("Nine" if Parts.atx() else "Eight") + " screws, one after the other. Begin in the middle.", {"first": 4, "why_first": "Start with the centre screw. It holds the board in line for all the others.", "speed": 2.0}), {"view": view(Vector3(-5, 19, -8), 0.10, 0.26, 92)}, {})])
	var psu_view := view(Vector3(-4.5, M.PSU_AT.y + 1.6, -6), PI - 0.95, 0.24, 46); var my := M.PSU_AT.y + 1.7; var loose_ones: bool = Parts.of("psu").modular
	var psu_acts := [place("psu", "You’re looking from behind now. The power supply goes in the bottom, with its fan facing down.", move(M.PSU_AT.x, M.PSU_AT.y, M.PSU_AT.z), Vector3(0, 0, -20), {"by_middle": true, "apart": 0.75, "heavy": 0.1, "clip": "thunk", "aside": Vector2(0.10, 0.47)})]
	if loose_ones:
		for i in leads: psu_acts.append(_fill(place("mod%d" % i, ["This one is modular. Plug in the main power cable.", "Then the processor’s cable.", "And the graphics card’s cable.", "The last one is for the second drive."][i], move(-5.75, my, -6.1 + i * 3.0), Vector3(5, 0, 0), {"aside": Vector2(0.36, 0.55)}), {"view": psu_view}, {}))
	else: psu_acts[0].on_done = func():
		for i in leads: p["mod%d" % i].visible = true; p["mod%d" % i].transform = move(-5.75, my, -6.1 + i * 3.0)
	psu_acts.append(_fill(turn(pscrew, "Fasten it with four screws from the back.", {}), {"view": view(Vector3(-21, M.PSU_AT.y + 2.6, -1), -1.35, 0.1, 62)}, {}))
	var after_psu: Callable = psu_acts[-2].on_done
	psu_acts[-2].on_done = func():
		if after_psu.is_valid(): after_psu.call()
		p.backcables.visible = true
	var plugs := M.disk_plugs(); var d_at := M.disk_at(); var from_behind := view(d_at + Vector3(2, 0, -2), PI - 0.3, 0.14, 74)
	if disk == "ssd": st.call("Fit the second drive", "This kind hangs flat behind the board, out of the way.", from_behind, [
		place("disk", "You’re looking from behind. Hang the drive on the tray, with its plugs towards the front of the case.", move(d_at.x, d_at.y, d_at.z), Vector3(0, 0, -14), {"by_middle": true, "heavy": 0.0, "clip": "tick", "aside": Vector2(0.4, 0.6)}),
		turn(p.disk.get_meta("screws"), "Fasten its sled. Hold a finger on the thumbscrew.", {"fingers": true})])
	elif disk == "hdd": st.call("Fit the second drive", "Its discs spin inside, so never drop it, and don’t move the PC while it runs.", from_behind, [
		place("disk", "You’re looking from behind. Slide the drive into the cage until it clicks, with its plugs towards the power supply.", move(d_at.x, d_at.y, d_at.z), Vector3(0, 0, -17), {"by_middle": true, "heavy": 0.2, "clip": "thunk", "aside": Vector2(0.5, 0.40)})])
	st.call("Mount the power supply", "Only use the cables that came with this power supply. Others may fit and still destroy parts." if loose_ones else "On this one all cables are fixed on. Any you don’t need stay tucked away in the bottom.", view(Vector3(-2, M.PSU_AT.y + 7.6, -10), PI - 0.35, 0.16, 92), psu_acts)
	if disk != "none":
		var close_by := view(plugs[1].origin + plugs[1].basis.z * 2.0, PI - (0.25 if disk == "ssd" else -0.55), 0.2, 50 if disk == "ssd" else 32)
		var low_hand := Vector2(0.3, 0.62) if disk == "ssd" else Vector2(0.60, 0.42)
		st.call("Connect the second drive", "The SSD on the board needs no cables. Drives like this one need two.", close_by, [
			plug("diskpower", "The wide plug brings the power. Its end has an L shape, so it only goes in one way.", plugs[1], {"aside": low_hand, "heavy": 0.2}),
			plug("diskdata", "The narrow one carries the data.", plugs[0], {"aside": low_hand, "heavy": 0.2}),
			])
		st.call("Connect the drive to the board", "Some boards switch a SATA port off while an M.2 slot is in use. The manual says which one.", view(Vector3(6.0, 16.6, -7), 0.2, 0.3, 36), [
			plug("disksata", "The data cable’s other end goes into a SATA port, at the board’s edge.", Transform3D(M.EDGE, M.SATA), {"aside": Vector2(0.70, 0.62), "heavy": 0.2})])
	st.call("Fit the back fan", "Look for the small arrow on the fan’s frame. It shows which way the air goes.", view(Vector3(-6, 25, 2), 0.42, 0.10, 92), [
		place("rearfan", "This one goes at the back and has to blow the warm air out. Tap the fan to turn it, then drag it to the opening.", move(M.X0 + 0.6 + M.fan_deep() / 2, 29.4, 1.8, turned), Vector3(1.0, 0, 17), _with(fan_more, {"turns": 1})),
		_fill(turn(fs, "Fasten it with its four screws.", {"speed": 1.8}), {"view": view(Vector3(-21, 28, 1), -1.3, 0.1, 66)}, {})])
	st.call("Give the processor power", "It’s the cable people forget, and the PC won’t start without it.", view(Vector3(-12, 33, -6), 0.16, 0.24, 48), [
		_fill(Acts.Tap.new(), {"parent": pc, "hint": "These two plugs look alike. Tap the one for the processor. It splits into 4 + 4.", "spots": [[Vector3(-14.6, 30.0, 9.5), func(): g.refuse("That’s the graphics plug. It splits into 6 + 2, and its corners are shaped so it won’t go in here."); return false], [Vector3(-9.0, 30.0, 9.5), func(): p.decoy.visible = false; g.sfx.play("click", 15, 0.5); return true]], "at_end": func(): p.decoy.visible = false}, {}),
		plug("cpu", "Plug it in at the top left corner until the latch clicks.", _to(M.PLUGCPU, 0.78), {"clip": "snap", "aside": Vector2(0.70, 0.29)})])
	steps[-1].acts[0].set_meta("before", func():
		var b := Basis.from_euler(Vector3(0.9, 0, 0))
		p.decoy.visible = true; p.decoy.transform = Transform3D(b * Basis.from_scale(Vector3.ONE * 1.5), Vector3(-14.6, 29.4, 9.5)); p.plug_cpu.visible = true; p.plug_cpu.transform = Transform3D(b * Basis.from_scale(Vector3.ONE * 1.5), Vector3(-9.0, 29.4, 9.5)))
	st.call("Give the board power", "This is the thickest and stiffest cable. Hold the board’s edge while you push.", view(Vector3(6, 24, -6), 0.62 if M.Y0 < 0 else 0.16, 0.20, 56), [
		plug("main", "The wide 24-pin plug goes on the right edge.", _to(M.PLUG24, 0.78), {"clip": "snap", "heavy": 0.8, "aside": Vector2(0.70, 0.58)})])
	var H := M.heads()
	var low_fans := []
	for i in range(1, lines): low_fans.append(_fill(plug("fan%d" % i, "This board has fewer fan plugs than you have fans, so the two lower fans share one with a splitter. It goes on %s." % heads_f[i] if shared and i == lines - 1 else ["", "The %s front fan goes on SYS_FAN3, at the board’s bottom edge." % ("middle" if spots_f.size() > 2 else "lower"), "And the lowest one on SYS_FAN4, next to it."][i], _to(H[heads_f[i]], 0.25), {"aside": Vector2(0.72, 0.36), "heavy": 0.2}), {"view": view(Vector3(-3.0, M.BOARD_LOW + 2.4, -7), 0.0, 0.42, 36)}, {}))
	st.call("Plug in the case fans", "A fan that isn’t plugged in never spins.", view(Vector3(0, 33.5, -7), 0.1, 0.3, 42), [
		plug("fan0", "The top front fan goes on SYS_FAN1.", _to(H["SYS_FAN1"], 0.25), {"aside": Vector2(0.74, 0.24), "heavy": 0.2}),
		_fill(plug("rear", "The back fan goes on SYS_FAN2, below the processor.", _to(H["SYS_FAN2"], 0.25), {"aside": Vector2(0.62, 0.55) if M.Y0 < 0 else Vector2(0.60, 0.22), "heavy": 0.2}), {"view": view(Vector3(-13, 18.5, -6), 0.22, -0.24, 48) if M.Y0 < 0 else view(Vector3(-13, 19.5, -6), 0.30, 0.16, 48)}, {})] + low_fans)
	var pw := Vector3(0.135, 0.135, 0)
	st.call("Connect the front of the case", "The power button’s plug is tiny. The board’s manual shows which two pins it needs.", view(Vector3(3.7, M.BOARD_LOW + 1.0, -7.5), 0.0, 0.5, 8), [
		plug("panel", "The power button. The manual says pins 6 and 8: top row, the third and fourth pin from the left.", _to(H["F_PANEL"] + pw, 0.3), {"aside": Vector2(0.80, 0.36), "lift": 170.0, "heavy": 0.1, "others": [
			[Vector3(0, -0.27, 0), "Those pins are the reset button. The power button sits just above.", true], [Vector3(-0.54, 0, 0), "Those pins are the power light. Go two pins to the right.", true], [Vector3(-0.54, -0.27, 0), "Those pins are the drive light. The power button is in the top row, further right.", true], [Vector3(0.27, 0, 0), "One pin too far. A pin is missing at that end, which shows which way round the header is."]]}),
		_fill(plug("audio", "The headphone jack’s cable goes to AUDIO, bottom left.", _to(H["AUDIO"], 0.3), {"aside": Vector2(0.62, 0.38), "heavy": 0.2}), {"view": view(Vector3(-14.5, M.BOARD_LOW + 2.6, -7), 0.0, 0.42, 38)}, {}),
		_fill(plug("usb", "The front USB plug is wide and blue. It goes on the right edge.", _to(H["USB3"], 0.36), {"aside": Vector2(0.78, 0.60), "heavy": 0.5}), {"view": view(Vector3(5.5, 19.5, -6), 0.28, 0.2, 44)}, {})])
	var close := func(cam_at: Vector3, d: float): return view(cam_at, 0.34, 0.2, d)
	steps.append_array(late)
	if Parts.of("roof").n > 0: _roof_fans(st)
	st.call("Clear the card’s slots", "Take off only the covers you need. The others keep dust out.", view(Vector3(-15, 16, 0), 0.62, 0.16, 62), [
		turn(vs, "The card is %s slots thick. Undo the top %s screws." % [words, words], {"loosen": true}),
		take("covers", "Pull the %s covers out." % words, Vector3(0, 0, 12))])
	st.call("Fit the graphics card", "Push until the slot’s latch clicks. The ports face the back.", view(Vector3(2, 16, 0), 0.34, 0.26, 132), [
		place("gpu", "Drag the card onto the long steel slot, then let go.", move(M.GPU_AT.x, M.GPU_AT.y, M.GPU_AT.z), Vector3(0, 0, 15.5), {"pose": Basis.from_euler(Vector3(0.45, 0.25, -0.04)), "aside": Vector2(0.50, 0.53 - (M.SHROUD - 4.0) * 0.007)}),
		_fill(turn(gs, "Fasten its bracket with two screws.", {}), {"view": view(Vector3(-16, 15, 3), 0.55, 0.2, 60)}, {})])
	var power_two := []
	if twice: power_two = [plug("gpu2", "This card needs a second one, next to it. Use a separate cable from the power supply, not two plugs on one.", move(M.GPU_AT.x + M.gpu_socket().x - 2.8, M.GPU_AT.y + M.gpu_socket().y, M.GPU_AT.z + M.gpu_socket().z), {"clip": "snap", "aside": Vector2(0.44, 0.46)})]; power_two[0].set_meta("firm", true)
	st.call("Give the card power", "Leave no gap at the plug, and keep the first 35 mm of the cable straight." if new_plug else "Eight pins. Push until the latch clicks over the edge.", view(Vector3(3, 13, 8), 0.52, 0.24, 78), [
		plug("gpu", "Drag the plug to the socket on the card’s long side.", move(M.GPU_AT.x + M.gpu_socket().x, M.GPU_AT.y + M.gpu_socket().y, M.GPU_AT.z + M.gpu_socket().z), {"clip": "snap", "aside": Vector2(0.64, 0.46)})] + power_two, func(): g.lay_solids(true))
	st.call("Connect the outside", "The monitor goes into the graphics card. The board’s own port may stay black or run games slowly.", view(Vector3(-23, 14, 0), -1.12, 0.16, 104), [
		plug("screen", "Plug in the monitor. Pick the right one of the two places.", Transform3D(rear, Vector3(-21.3, 16.95, -5.4)), {"aside": Vector2(0.25, 0.42), "others": [[Vector3(-0.1, 15.65, -1.7), "That’s the board’s own video port. The monitor belongs in the graphics card, further down.", true]]}),
		plug("mains", "Now the wall cable, into the power supply.", Transform3D(rear, Vector3(-21.2, M.PSU_AT.y - 1.6, 2.9)), {"clip": "thunk", "aside": Vector2(0.25, 0.42)})])
	var button := Vector3(M.X1 - 2.4, 43.3, 8.2)
	st.call("First start", "Test the PC before you close it. A loose cable is easier to fix with the panels off.", view(Vector3(6, 24, 0), 0.40, 0.34, 124), [
		_fill(Acts.Tap.new(), {"parent": pc, "hint": "Press the power button on top of the case.", "spots": [[button, func(): g.sfx.play("click", 20, 0.6); g.sfx.play("no", 60, 0.6); g.say("Nothing at all: no lights, no fans, no sound. So no power is reaching the board. What did we forget?"); g._say_for = 6.0; return true]]}, {}),
		_fill(Acts.Tap.new(), {"parent": p.psu, "hint": "The power supply has its own switch at the back. Flip it.", "view": view(Vector3(-21, M.PSU_AT.y + 2.6, 0), -1.25, 0.12, 62), "spots": [[Vector3(-0.3, 1.6, 4.4), func(): p.psu.get_node("Switch").rotation.z = -0.14; g.sfx.play("snap", 25, 0.7); return true]], "at_end": func(): p.psu.get_node("Switch").rotation.z = -0.14}, {}),
		_fill(Faults.Boot.new(), {"hint": "Now press the power button again.", "button": button}, {})], func(): g.lay_solids(true))
	st.call("Tidy the cables", "Nothing may touch a fan, so everything goes behind the board.", view(Vector3(3, 18, -10), PI - 0.2, 0.08, 116), [
		show("Switch off first.", 1.4, func(t): if t >= 1.0: g.power_to(0.0, 0.3)),
		_fill(Acts.Press.new(), {"parent": pc, "clip": "click", "spots": [Vector3(9.2, 20, -12.6), Vector3(4, 14, -12.6), Vector3(7.6, M.low(5.5), -12.6)] as Array[Vector3], "hint": "Tap each strap to pull it tight.", "each": func(i: int, t: float): var q: Node3D = p["tie%d" % i]; q.visible = true; q.transform = Transform3D(Basis(Vector3(0, 0, 1), [0.0, -0.1, -0.5][i]) * Basis.from_scale(Vector3(1.35 - 0.35 * t, 1, 1.2 - 0.2 * t)), Vector3([9.1, 3.9, 7.6][i], [20, 14, M.low(5.5)][i], -11.2))}, {})])
	var mx := (M.X0 + M.X1) / 2; var mh := (M.Y0 + M.Y1) / 2
	st.call("Close the case", "Check once more that the graphics plug has no gap.", view(Vector3(2, 18, -8), PI - 0.35, 0.12, 128), [
		place("back", "First the solid panel on the cable side.", move(mx, mh, M.Z0 - 0.15), Vector3(0, 0, -14), {"heavy": 0.1, "clip": "thunk", "aside": Vector2(0.5, 0.52)}),
		_fill(turn(tb, "Fasten its two thumbscrews. Hold a finger on each.", {"fingers": true}), {"view": view(Vector3(-10, 19, -6), -1.42, 0.1, 128)}, {}),
		_fill(place("glass", "Then the glass.", move(mx, mh, M.Z1 + 0.25), Vector3(0, 0, 14), {"heavy": 0.1, "clip": "thunk", "aside": Vector2(0.5, 0.52)}), {"view": view(Vector3(2, 18, 0), 0.35, 0.14, 132)}, {}),
		_fill(turn(th, "Fasten its two thumbscrews. Hold a finger on each.", {"fingers": true}), {"view": view(Vector3(-4, 19, 4), -0.95, 0.14, 128)}, {}),
		_fill(Acts.Tap.new(), {"parent": pc, "hint": "Everything is in. Switch it on.", "view": view(Vector3(4, 22, 0), 0.40, 0.3, 130), "spots": [[button, func(): g.sfx.play("click", 20, 0.6); g.sfx.play("start"); g.power_to(1.0, 2.6); return true]]}, {})])


## Hoses of a liquid cooler, which follow the pump wherever it goes.
var hoses: Array[Cable] = []
var _pump_was := Transform3D()
func _hoses(parent: Node3D) -> void:
	for q in M.hose_ends():
		var h := Cable.new(); parent.add_child(h); h.setup(1, 1, 0.56, 0.1, Color("1a1e20"), Color("1a1e20"), false); h.visible = false
		h.src = q[0]; h.src_dir = Vector3(0, -1, 0); h.side0 = Vector3(0, 0, 1); h.tail = 0.6; h.straight = 1.2; h.slack = 5.0; h.thick = 0.56; h.set_meta("end", q[1]); hoses.append(h)
		h.solids = [AABB(Vector3(-40, -40, -40), Vector3(100, 100, 40 + z(0.3))), AABB(Vector3(-1.1, 19.4, -9), Vector3(3.5, 14.4, 5.0)), AABB(M.rad_at() + Vector3(-M.rad_len() / 2, -3.9, -6), Vector3(M.rad_len() - 2.2, 5.2, 12))] as Array[AABB]

## Fans under the roof. The pair shares one cable.
func _roof_parts(pc: Node3D, flat: Array) -> void:
	var n: int = Parts.of("roof").n; var tops := []; var rest := Kit.new(); var one := M.screw() as MeshInstance3D
	for i in n:
		loose("rf%d" % i, M.roof_fan(), pc); g.spins.append(p["rf%d" % i].get_node("Spin")); var at := M.roof_at(i)
		for a in [[-1, 1], [1, -1], [1, 1], [-1, -1]]:
			var q := Vector3(at.x + a[0] * 5.25, M.Y1 + 0.02, at.z + a[1] * 5.25)
			if i == 0: tops.append(q)
			else: rest.add_mesh(one.mesh, Transform3D(Basis.looking_at(Vector3(0, -1, 0), Vector3(0, 0, 1)), q))
	one.free()
	kept["rs"] = screws("rs", tops, Vector3(0, 1, 0), pc, 0.4); loose("rrest", rest.done() if n > 1 else Node3D.new(), pc)
	cable("roof", "fan", pc, M.roof_at(0) + Vector3(3.6, -0.6, -6.0), Vector3(0, -0.5, -0.9).normalized(), flat); c.roof.slack = 4.0; c.roof.straight = 0.5; c.roof.tail = 1.3

func _roof_fans(st: Callable) -> void:
	var up := Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0)); var n: int = Parts.of("roof").n; var acts := []; var at := M.roof_at(0)
	for i in n:
		var q := M.roof_at(i)
		acts.append(place("rf%d" % i, "Warm air rises, so a roof fan blows up and out. Tap it to turn it, then drag it under the roof." if i == 0 else "And the one next to it.", move(q.x, q.y, q.z, up), Vector3(0, -2.5, 17), {"by_middle": true, "turn_by": PI, "turn_axis": Vector3(0, 1, 0), "full_turn": 2, "turns": 1 - i, "refuse": "Look at the arrow: like this it would blow the warm air back down. Tap the fan to turn it over." if i == 0 else "", "heavy": 0.0, "clip": "tick", "aside": Vector2(0.5, 0.52)}))
	acts.append(_fill(turn(kept["rs"], "Fasten it from above with four screws.", {"speed": 1.8}), {"view": view(Vector3(at.x, 42, at.z), 0.25, 0.85, 80)}, {}))
	if n > 1: acts.append(_fill(show("The other one gets its four screws in the same way.", 1.4, func(t): p.rrest.visible = t > 0.4), {"view": view(Vector3(-6, 42, at.z), 0.25, 0.85, 92)}, {}))
	st.call("Fit the roof fans", "Plug in everything along the board’s top edge first. It’s hard to reach once they hang there.", view(Vector3(1, 30, 2), 0.40, 0.04, 112), acts)
	var one_plug := plug("roof", ("The two share one plug. " if n > 1 else "") + "AIO_PUMP is free with an air cooler, and a fan runs there too, usually at full speed.", _to(M.heads()["AIO_PUMP"], 0.25), {"aside": Vector2(0.24, 0.36), "heavy": 0.2}); one_plug.set_meta("firm", true)
	st.call("Plug in the roof fans", "The manual says what each header is for and how fast it runs.", view(Vector3(-9.6, 34.6, -6), 0.06, 0.05, 44), [one_plug])

## The second drive with its power cable and the two ends of its data cable.
func _disk(pc: Node3D, flat: Array) -> void:
	var at := M.disk_at(); var ends := M.disk_plugs(); var ssd := Parts.disk() == "ssd"; var red := [1, 1, 0.2, 0.1, Color("a52a22"), Color("a52a22"), false]
	loose("disk", M.disk(), pc)
	if ssd: p.disk.set_meta("screws", screws("dk", [at + Vector3(-6.3, 0, 0.3)], Vector3(0, 0, -1), pc, 0.4, true))
	cable("diskpower", "satapower", pc, Vector3(-3.0, M.PSU_AT.y + 1.4, -10.9), Vector3(0, 1, 0) if ssd else Vector3(0, 0, 1), [5, 1, 0.08, 0.2] + flat.slice(4))
	cable("diskdata", "sata", pc, Vector3(9.4, 13.4, -11.1), Vector3(-1, 0, 0) if ssd else Vector3(0, -1, 0), red)
	cable("disksata", "sata", pc, Vector3(9.2, 13.4, -9.9), Vector3(0, 0, 1), red)
	var body := AABB(at - Vector3(5, 3.5, 0.35), Vector3(10, 7, 0.7)) if ssd else AABB(at - Vector3(7.35, 1.35, 5.4), Vector3(14.7, 2.7, 10.8))
	for q in ["diskpower", "diskdata"]:
		c[q].side0 = ends[0].basis.x; c[q].slack = 4.0; c[q].straight = 0.5; c[q].tail = 1.4
		c[q].solids = [body, AABB(Vector3(-40, M.SHROUD, -10.3), Vector3(100, 60, 40)), AABB(Vector3(-40, -40, -30), Vector3(100, 100, 17.6)), AABB(Vector3(-40, -40, -20), Vector3(100, 40 + M.Y0 + 0.6, 60))] as Array[AABB]
	c.disksata.side0 = Vector3(0, 1, 0); c.disksata.slack = 5.0; c.disksata.straight = 0.5; c.disksata.tail = 1.5

## What lies behind the tray is only drawn when you can see behind it.
func behind(seen: bool) -> void:
	if p.disk.get_meta("seen", true) == seen: return
	p.disk.set_meta("seen", seen)
	for o: Node3D in [p.disk, p.plug_diskpower, p.plug_diskdata, c.diskpower, c.diskdata]:
		for q in o.find_children("*", "GeometryInstance3D", true, false) + ([o] if o is GeometryInstance3D else []):
			if not q.has_meta("layers"): q.set_meta("layers", q.layers)
			q.layers = q.get_meta("layers") if seen else 0

func follow() -> void:
	if hoses.is_empty(): return
	var c: Node3D = p.cooler; var new: bool = c.visible and not hoses[0].visible; var at := c.transform
	for h in hoses: h.visible = c.visible
	if not c.visible or (not new and at.is_equal_approx(_pump_was)): return
	_pump_was = at
	for h in hoses:
		h.plug_at = at * (h.get_meta("end") as Vector3); h.plug_out = at.basis * Vector3(1, 0, 0); h.length = maxf(h.src.distance_to(h.plug_at) + 6.0, 24.0); h.awake = 90
		if new: h.reset()


func _roof(st: Callable, rad: Vector3) -> void:
	var L := M.rad_len(); var tops := []
	for a in [[-1, 1], [1, -1], [1, 1], [-1, -1]]: tops.append(Vector3(rad.x + a[0] * (L / 2 - 2.6), M.Y1 + 0.02, rad.z + a[1] * 5.25))
	var rs := screws("rs", tops, Vector3(0, 1, 0), g.pc, 0.4)
	st.call("Fit the radiator", "Plug in everything along the board’s top edge first. It’s hard to reach once the radiator hangs there.", view(Vector3(1, 30, 2), 0.40, 0.04, 112), [
		place("rad", "Lift the radiator up under the roof. Its fans are already on, and they blow the warm air out.", move(rad.x, rad.y, rad.z), Vector3(0, -2.5, 17), {"by_middle": true, "heavy": 0.1, "clip": "thunk", "aside": Vector2(0.5, 0.52)}),
		_fill(turn(rs, "Fasten it from above with four screws.", {"speed": 1.8}), {"view": view(Vector3(rad.x, 42, rad.z), 0.25, 0.85, 92)}, {})])


static func _with(a: Dictionary, b: Dictionary) -> Dictionary: var o := a.duplicate(); o.merge(b, true); return o
func _to(q: Vector3, up: float) -> Transform3D: return move(q.x, q.y, z(up))
