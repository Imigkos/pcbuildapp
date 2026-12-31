class_name Faults
extends RefCounted
## Mistakes the player is allowed to make, what a real PC does because of them, and how to find and fix them.
## A mistake is kept in `made`: which thing, and in what way. "out" = left out, a number = went into that wrong place,
## "on" = the film stayed on, "back" = a fan blows the wrong way, "loose0"/"loose1" = only that end of a memory stick clicked in.

const M := preload("res://src/models.gd")
const LIGHTS := ["CPU", "DRAM", "VGA", "BOOT"]
const LIGHT_COLOURS := [Color(1.0, 0.16, 0.1), Color(1.0, 0.72, 0.1), Color(0.95, 0.97, 1.0), Color(0.25, 1.0, 0.4)]

var g: Node3D
var made := {}
var broken := {} ## parts that are worn out or dead: role -> kind, see docs/next.md
var acts := {} ## the action that does each thing right
var looks := {} ## where the closer look differs from the place to work
var edge: Node3D ## what sticks out when the film was left on
var homes := {} ## where a fault finder looks: [parent, point, view]
var leds: Array[MeshInstance3D] = []
var standby: MeshInstance3D


func setup(game: Node3D) -> void:
	g = game; var b: Build = g.build
	for s in b.steps:
		for a in s.acts:
			var id := _id_of(a, b)
			if id == "" or acts.has(id) or a.has_meta("firm"): continue
			acts[id] = a; a.set_meta("slip", id)
			var v: Dictionary = a.view if not a.view.is_empty() else s.view
			if a is Acts.Place: homes[id] = [a.node.get_parent(), a.to.origin, v]
	var S := M.SOCKET; var rig: Node3D = g.rig
	homes["cpufan"][2] = b.view(Vector3(-6.5, 34.0, -5), 0.25, 0.42, 46)
	homes["ram"] = [rig, Vector3(0.65, M.SLOT_Y + 3.0, b.z(4)), b.view(Vector3(0.8, 25.5, -6), 0.62, 0.34, 40)]
	homes["cooler"] = [rig, Vector3(S.x, S.y - 1.0, b.z(2)), b.view(Vector3(-7, 25, 0), 0.75, 0.10, 64)]
	edge = Kit.new().box(Kit.mat(0x2f7fd0, 0.25), 5.4, 5.6, 0.05, S.x, S.y + 0.3, b.z(1.02)).box(Mat.CORAL, 1.2, 0.9, 0.06, S.x + 1.6, S.y + 3.4, b.z(1.02)).done(); edge.visible = false; rig.add_child(edge)
	looks["cooler"] = b.view(Vector3(S.x + 0.4, S.y + 1.4, b.z(1.0)), 0.30, 0.95, 17)
	looks["cpufan"] = b.view(Vector3(-9.4, 34.2, -7.6), 0.16, 0.33, 24)
	homes["rear"][2] = b.view(Vector3(-14.6, 20.4, -7.5), -0.02, 0.42, 40)
	for i in [1, 2]:
		if homes.has("fan%d" % i): homes["fan%d" % i][2] = b.view(Vector3(-3.0, M.BOARD_LOW + 2.0, -7), 0.0, 0.16, 36)
	homes["panel"][2] = b.view(Vector3(3.7, M.BOARD_LOW + 0.2, -7.5), 0.0, 0.5, 9)
	for id in acts:
		if (id as String).begins_with("dir"): homes[id][2] = b.view(Vector3(homes[id][1].x * 0.9, homes[id][1].y - 2.0, 6), 0.12 if id != "dir_rear" else 0.3, 0.08, 52)
	_lights()


func _id_of(a, b: Build) -> String:
	if a is Acts.Plug: return b.c.find_key(a.cable)
	if a is Acts.Peel and a.node == b.p.film: return "film"
	if a is Acts.Press and a.has_meta("stick"): return "ram%d" % a.get_meta("stick")
	if a is Acts.Place and a.either_way: return "dir_rear" if a.node == b.p.rearfan else "dir%d" % [0, 1, 2].filter(func(i): return b.p.get("ff%d" % i) == a.node)[0]
	return ""


## The four small lights a board uses to say what it is stuck on, and one that shows it has power at all.
func _lights() -> void:
	leds.clear(); var k := Vector3(4.35, 32.5, M.B.z); var feet := Kit.new()
	for i in 4:
		var y := k.y - i * 0.56
		feet.box(Mat.TIN, 0.42, 0.26, 0.14, k.x, y, k.z + 0.07)
		leds.append(_lamp(Vector3(k.x, y, k.z + 0.17), LIGHT_COLOURS[i]))
		g.rig.add_child(M.text(LIGHTS[i], 0.34, Color(0.86, 0.9, 0.9), M.at(k.x + 0.36, y, k.z + 0.02), HORIZONTAL_ALIGNMENT_LEFT))
	g.rig.add_child(feet.done())
	standby = _lamp(Vector3(3.6, 20.4 if Parts.atx() else 18.0, k.z + 0.12), Color(1.0, 0.5, 0.15))


func _lamp(at: Vector3, tint: Color) -> MeshInstance3D:
	var n := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(1.9, 1.9)
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; m.albedo_color = tint
	var gt := GradientTexture2D.new(); var gr := Gradient.new(); gr.offsets = PackedFloat32Array([0.0, 0.13, 0.2, 1.0]); gr.colors = PackedColorArray([Color.WHITE, Color.WHITE, Color(1, 1, 1, 0.45), Color(1, 1, 1, 0)])
	gt.gradient = gr; gt.fill = GradientTexture2D.FILL_RADIAL; gt.fill_from = Vector2(0.5, 0.5); gt.fill_to = Vector2(1.0, 0.5); gt.width = 64; gt.height = 64; m.albedo_texture = gt
	q.material = m; n.mesh = q; n.position = at; n.visible = false; n.layers = 1; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; g.rig.add_child(n); return n


# ---------- making mistakes ----------
## What the player may leave as it is right now, or "" when there is nothing to skip.
func may_skip(a) -> String:
	if a == null or a.done or not a.has_meta("slip") or g.faults != self: return ""
	var id: String = a.get_meta("slip")
	if a is Acts.Press: return "It’s in, go on" if a.hit.size() == 2 and a.hit.max() >= 1.0 and a.on.size() == 1 else ""
	if a is Acts.Place and (a.going or a.either_way): return ""
	if g.practice: return "Go on"
	return "Leave the film on" if id == "film" else "Leave this cable for later"


func skip(a) -> void:
	var id: String = a.get_meta("slip")
	made[id] = "loose%d" % a.on.keys()[0] if a is Acts.Press else "on" if id == "film" else "out"
	a.done = true; show_state(id)


## Called when an action is over. A part that went in wrong is remembered.
func note(a) -> void:
	if not a.has_meta("slip") or not a is Acts.Place: return
	var id: String = a.get_meta("slip")
	if a.wrong >= 0: made[id] = a.wrong
	elif a.either_way and a.turns % a.full_turn != 0: made[id] = "back"
	elif not made.get(id) is String or a.node.visible: made.erase(id)  # left out is not the same as in the wrong place


## Puts the parts the way the mistakes left them.
func show_all() -> void:
	for id in made: show_state(id)
	still()

func show_state(id: String) -> void:
	var how = made.get(id); var a = acts[id]
	if how == null: return
	if id == "film": a.node.visible = true; (a.node.material_override as ShaderMaterial).set_shader_parameter("p", 0.0)
	elif id.begins_with("ram"): var k := int(String(how).right(1)); a.each.call(1 - k, 0.0); a.each.call(k, 1.0)
	elif id.begins_with("dir"): a.node.transform = Transform3D(a.to.basis * Basis(a.turn_axis, a.turn_by), a.to.origin)
	elif how is String: a.node.visible = false; a.cable.visible = false
	else: a.node.transform = a.to.translated(a.others[int(how)][0]); a._follow(); a.cable.reset()


## Fans without power stand still.
func still() -> void:
	edge.visible = made.has("film") and g.build.p.cooler.visible
	var b: Build = g.build; var off := []
	for q in b.p.get("rad", b.p.cooler).find_children("Spin", "", true, false): q.set_meta("off", made.get("cpufan") is String)
	b.p.rearfan.get_node("Spin").set_meta("off", made.has("rear"))
	for i in 3:
		if b.p.has("ff%d" % i): b.p["ff%d" % i].get_node("Spin").set_meta("off", made.has("fan%d" % i) or (i == 2 and not acts.has("fan2") and made.has("fan1")))
	for q in b.p.gpu.find_children("Spin", "", true, false): q.set_meta("off", made.has("gpu"))


func loose_ram() -> bool: return made.has("ram0") or made.has("ram1")
func backwards() -> int: return made.keys().filter(func(q): return (q as String).begins_with("dir")).size()
func dead_fans() -> int: return made.keys().filter(func(q): return q == "rear" or (q as String).begins_with("fan")).size()


# ---------- what the PC does ----------
## stage: 0 nothing at all, 1 has power but the button does nothing, 2 runs without a picture, 3 starts.
func symptom() -> Dictionary:
	if made.has("mains") or made.has("main"): return {"stage": 0, "see": "Nothing at all: no lights, no fans, no sound.", "means": "No power reaches the board. Follow it from the wall: the wall cable, the switch, then the big plug on the board."}
	if made.has("panel"): return {"stage": 1, "see": "The button does nothing, but one small light on the board is on.", "means": "The board has power, so the supply is fine. The board never hears the button: look at the button’s own tiny plug."}
	if made.has("cpu"): return {"stage": 2, "light": 0, "see": "The fans spin, but the screen stays black. On the board, the light called CPU stays on.", "means": "CPU is the processor. The board can’t start it. A processor needs its own power cable, next to the big one."}
	if loose_ram(): return {"stage": 2, "light": 1, "see": "The fans spin, but the screen stays black. On the board, the light called DRAM stays on.", "means": "DRAM is the memory. The most common cause is a stick that isn’t pushed in all the way."}
	if made.has("gpu"): return {"stage": 2, "light": 2, "see": "Most fans spin, but the screen stays black. On the board, the light called VGA stays on.", "means": "VGA is the old word for graphics. The card isn’t working. It needs its own power cable."}
	if made.has("screen"): return {"stage": 2, "light": -1, "see": "The fans spin and the board’s lights all go out, as they should. Only the screen says: no signal.", "means": "The PC itself has started. So the fault is on the way to the screen."}
	return {"stage": 3}


## What the first page on the monitor shows about heat and fans: [name, value, is it bad].
func readings() -> Array:
	var hot := made.has("film"); var no_fan = made.get("cpufan"); var out := []
	var peak: int = Parts.of("cpu").peak; var base := 39 + peak / 40
	out.append(["Processor heat", "96 °C and rising" if hot else "88 °C and rising" if no_fan is String else "%d °C" % base, hot or no_fan is String])
	out.append(["Cooler fan", "0 rpm" if made.has("cpufan") else "720 rpm", made.has("cpufan")])
	var n: int = M.front_fans().size() + 1; var dead := dead_fans()
	if made.has("fan1") and not acts.has("fan2") and n == 4: dead += 1
	out.append(["Case fans", "%d of %d turning" % [n - dead, n], dead > 0])
	if backwards() > 0 or dead > 1: out.append(["Inside the case", "%d °C" % (39 + 4 * (backwards() + dead)), true])
	else: out.append(["Inside the case", "29 °C", false])
	return out


## What is still wrong when the case is closed, in the words of somebody who uses the PC.
func leftovers() -> Array:
	var o := []
	if made.has("film"): o.append("The film is still on the cooler, so the processor overheats and slows down.")
	if made.has("cpufan"): o.append("The cooler’s fan plug is %s." % ("missing, so the processor gets far too hot" if made.cpufan is String else "on the pump’s pins, so the board can’t control the fan"))
	if dead_fans() > 0: o.append("%s without a cable and never spin%s." % ["A case fan is" if dead_fans() == 1 else "%d case fans are" % dead_fans(), "s" if dead_fans() == 1 else ""])
	for id in made:
		if id == "dir_rear": o.append("The back fan blows into the case instead of out.")
		elif (id as String).begins_with("dir"): o.append("The %s front fan blows out instead of in." % _which(int((id as String).right(1))))
	if made.has("audio"): o.append("The headphone jack at the front is dead: its cable isn’t plugged in.")
	if made.has("usb"): o.append("The USB ports at the front are dead: their cable isn’t plugged in.")
	return o

func _which(i: int) -> String: return "top" if i == 0 else ("lower" if M.front_fans().size() == 2 else ["", "middle", "lowest"][i])


# ---------- finding it ----------
## The places worth a look. After a start without a picture these are other places than after a warning on the screen.
func places(stage: int) -> Array:
	if stage < 3: return ["mains", "main", "panel", "cpu", "ram", "gpu", "screen"]
	var o := ["cooler", "cpufan", "rear", "dir_rear"]
	for i in 3:
		if acts.has("fan%d" % i): o.append("fan%d" % i)
		if acts.has("dir%d" % i): o.append("dir%d" % i)
	return o

func wrong_at(place: String) -> bool:
	match place:
		"ram": return loose_ram()
		"cooler": return made.has("film")
	return made.has(place)

## What it should look like. The player compares.
func check_text(place: String) -> String:
	if place.begins_with("fan"): return "Is a case fan’s plug sitting on this header?"
	if place.begins_with("dir"): return "The small arrow shows where the air goes. " + ("At the back it should point out of the case." if place == "dir_rear" else "At the front it should point into the case.")
	return {"mains": "The wall cable. It should sit deep in the power supply’s socket.", "main": "The wide 24-pin plug. It should sit flat in its socket, with no gap.", "panel": "The power button’s plug. It belongs in the top row, on the third and fourth pin from the left.",
		"cpu": "The processor’s power plug belongs here, in the top corner.", "ram": "Both sticks should sit level, with the white latches closed at both ends.", "gpu": "The card’s own power plug belongs here.", "screen": "The monitor’s cable should be in the graphics card, not in the board further up.",
		"cooler": "You’re looking in from above, under the cooler. Only a little grey paste belongs between it and the processor.", "cpufan": "The cooler’s fan belongs on the header called CPU_FAN, not on AIO_PUMP next to it.", "rear": "Is the back fan’s plug sitting on this header?"}[place]


## The actions that put it right, ready to play.
func cure(place: String) -> Array:
	var b: Build = g.build; var out := []; var home: Dictionary = homes[place][2]
	if place == "ram":
		for i in 2:
			var id := "ram%d" % i
			if made.has(id): var k := int(String(made[id]).right(1)); out.append([acts[id], home, "Press the end that stands up until its latch clicks.", func(): var a = acts[id]; a.on = {k: true}; a.begin(); a.hit[k] = 1.0; a.each.call(k, 1.0)])
		return out
	if place == "cooler":
		var p: Dictionary = b.p; var near: Dictionary = homes["cooler"][2]; var S := M.SOCKET; var os: Array = b.kept["os"]; var held := Transform3D(Basis(Vector3(1, 0, 0), PI), Vector3(-5, 22, 24.0))
		var spot := b.view(b.sock(0, 0, 1), 0.35, 0.25, 40)
		out.append([b.turn(os, "The cooler has to come off again. Undo its four screws.", {"loosen": true, "speed": 1.8, "on_done": func(): p.plug_cpufan.visible = false; b.c.cpufan.visible = false}), near, "", Callable()])
		edge.visible = false
		out.append([b.take("cooler", "Pull the cooler off.", Vector3(0, 0, 14)), near, "", Callable()])
		out.append([acts["film"], b.view(Vector3(-5, 22, 24), 0.1, 0.1, 54), "There it is: the film was still on. Drag the red tab to peel it off.", func(): p.cooler.visible = true; p.cooler.transform = held; p.film.visible = true])
		var paste: Acts.Paste = b._fill(Acts.Paste.new(), {"blob": p.paste, "tube": p.tube, "hint": "Old paste always gets wiped off first. Then squeeze out a fresh pea."}, {})
		out.append([paste, spot, "", func(): p.cooler.visible = false])
		out.append([b.place("cooler", "Push the cooler straight onto the paste.", b.move(S.x, S.y, b.z(1.02)), Vector3(0, 0, 14), {"heavy": 0.2, "clip": "thunk", "aside": Vector2(0.6, 0.6), "on_done": func(): p.paste.visible = false}), near, "", Callable()])
		out.append([b.turn(os, "Fasten the four screws again.", {"speed": 1.8, "depth": 0.9}), near, "", Callable()])
		if not made.has("cpufan"): out.append([acts["cpufan"], homes["cpufan"][2], "And its fan goes back on CPU_FAN.", Callable()])
		return out
	var a = acts[place]
	if place.begins_with("dir"): return [[a, home, "Tap the fan to turn it round, then drag it back to its place. For real you undo its four screws first.", func(): a.turns = 1; a.begin()]]
	return [[a, home, "", Callable()]]


## One hidden mistake for the game of finding it. Common ones come more often.
func plant(last: String) -> String:
	var bag := ["cpu", "cpu", "ram0", "ram1", "ram1", "gpu", "gpu", "panel", "panel", "screen", "main", "film", "film", "cpufan", "rear", "dir_rear", "dir0", "fan0"].filter(func(q): return q != last and not (q.begins_with("ram") and last.begins_with("ram")))
	var id: String = bag.pick_random(); put(id); return id

func put(id: String) -> void:
	made[id] = "loose%d" % (randi() % 2) if id.begins_with("ram") else "on" if id == "film" else "back" if id.begins_with("dir") else "out"
	if id in ["panel", "screen", "cpufan"] and not acts[id].others.is_empty() and randf() < 0.7: made[id] = randi() % (acts[id].others.size() if id != "panel" else 3)


# ---------- first start ----------
## Press the button and see what happens. If it isn't right: switch off, look for the cause, put it right, try again.
class Boot:
	extends Acts.Act
	var button := Vector3.ZERO
	var state := "ready"
	var f: Faults
	var s := {}
	var clock := 0.0
	var place := ""
	var todo: Array = []
	var tries := 0
	var looks := 0 ## places that turned out to be fine
	var helped := false

	func begin() -> void: f = g.faults; tries = 0; looks = 0; _ready_to_start(hint)
	func finish() -> void: done = true; g.buttons()

	func _view(v: Dictionary) -> void: g.want = v.duplicate()
	func _whole() -> Dictionary: return g.build.view(Vector3(6, 24, 0), 0.40, 0.34, 124)

	func _ready_to_start(text: String) -> void:
		state = "ready"; g.power_to(0.0, 0.3); f.still(); _dark(); _view(_whole()); say(text); g.buttons()
		f.standby.visible = not (f.made.has("mains") or f.made.has("main"))

	func _dark() -> void:
		for q in f.leds: q.visible = false

	func _press() -> void:
		g.sfx.play("click", 20, 0.6); s = f.symptom(); clock = 0.0; tries += 1; helped = false; state = "waking"; g.buttons()
		if s.stage >= 2: g.sfx.play("start"); g.power_to(1.0, 2.4)
		say("")

	func say(t: String) -> void: g.tip.visible = g.hunting and state == "ready"; hint = t; g.hint.text = t; g._say_for = 0.0

	func tick(dt: float) -> void:
		clock += dt
		if state == "fix": _fixing(dt); return
		if state != "waking": return
		if s.stage >= 2: # the board checks one thing after the other
			var k := int((clock - 1.2) / 0.55); var stop: int = s.get("light", -1)
			for i in 4: f.leds[i].visible = clock > 1.2 and (i == k if stop < 0 or k < stop else i == stop)
		if s.stage < 2 and clock > 1.0: _failed()
		elif s.stage == 2:
			if clock > 2.2 and s.light >= 0 and g.want.dist > 60: _view(g.build.view(Vector3(2.5, 31, -8), 0.35, 0.2, 46))
			if clock > 4.4: _failed()
		elif s.stage == 3:
			if clock > 3.6 and hint == "": say("The fans spin, but the screen stays black. Don’t switch it off! New memory is setting itself up. For real this can take up to about 15 minutes." if tries == 1 else "It starts. Here comes the picture.")
			if clock > (9.6 if tries == 1 else 5.6): state = "bios"; say("Read the numbers before you go on."); g.bios(self)

	func _failed() -> void:
		state = "failed"; say(s.see); g.sfx.play("no", 40, 0.5)
		if s.stage == 1: _view(g.build.view(Vector3(3.6, 20, -8), 0.3, 0.2, 52))
		g.buttons()

	func names() -> Array:
		match state:
			"failed": return ["Switch off and look inside", "" if helped else "What does that mean?"]
			"look": return ["Try to start it again", ""]
			"close": return ["Fix this", "This looks right"]
		return ["", ""]

	func pressed(which: int) -> void:
		match state:
			"failed":
				if which == 1: helped = true; say(s.means); g.helped("First start: asked what the fault means."); g.buttons()
				else: look()
			"look": _ready_to_start("Press the power button on top of the case.")
			"close":
				if (which == 0) == f.wrong_at(place):
					if which == 0: todo = f.cure(place); state = "fix"; g.buttons(); _next_fix()
					else: looks += 1; look("That one is fine. What else could it be?")
				elif which == 0: looks += 1; g.refuse("Nothing to fix here, it’s how it should be. Go back and look somewhere else."); g.miss("First start: tried to fix something that was fine.")
				else: g.refuse("Look again. " + f.check_text(place))

	func look(text := "It’s switched off, at the power supply too. Tap a place to have a closer look.") -> void:
		state = "look"; s = s if not s.is_empty() else f.symptom(); g.power_to(0.0, 0.4); _dark(); f.standby.visible = false; _view(g.build.view(Vector3(3, 20, 0), 0.30, 0.16, 122)); say(text); g.buttons()

	func from_bios() -> void: g.close_page(); s = {"stage": 3}; look()

	func _spot(id: String) -> Vector3: return (f.homes[id][0] as Node3D).global_transform * (f.homes[id][1] as Vector3)

	func _next_fix() -> void:
		var q: Array = todo[0]; var a = q[0]; a.g = g; a.done = false; _view(q[1])
		if q[2] != "" and a.hint != q[2]: a.set_meta("said", a.hint); a.hint = q[2]
		if a is Acts.Place: a.wrong = -1
		if place == "rear": a.aside = Vector2(0.60, 0.24) # the graphics card is in the way of the usual spot
		if (q[3] as Callable).is_valid() and (a is Acts.Peel): (q[3] as Callable).call()
		a.begin()
		if (q[3] as Callable).is_valid() and not a is Acts.Peel: (q[3] as Callable).call()
		say(a.hint); g.moved()

	func _fixing(dt: float) -> void:
		var a = todo[0][0]; a.tick(dt)
		if not a.done: clock = 0.0; return
		if clock < 0.35: return
		if a.has_meta("said"): a.hint = a.get_meta("said"); a.remove_meta("said")
		if a is Acts.Place and a.has_meta("slip"): f.note(a)
		todo.pop_front()
		if not todo.is_empty(): _next_fix(); return
		if place == "ram": f.made.erase("ram0"); f.made.erase("ram1")
		elif place == "cooler": f.made.erase("film")
		g._save(); f.still()
		if f.made.has(place): state = "close"; say("Still not right. " + f.check_text(place)); g.buttons(); return
		_ready_to_start("That’s in place now. Press the power button and see what the PC says.")

	# touches go to the action that is being repeated, if there is one
	func press(at: Vector2) -> bool: return state == "fix" and not todo[0][0].done and todo[0][0].press(at)
	func move(at: Vector2, rel: Vector2) -> void:
		if state == "fix": todo[0][0].move(at, rel)
	func release() -> void:
		if state == "fix": todo[0][0].release()
	func cancel() -> void:
		if state == "fix": todo[0][0].cancel()
	func hold(at: Vector2) -> bool: return state == "fix" and todo[0][0].hold(at)

	func tap(at: Vector2) -> void:
		if state == "fix": todo[0][0].tap(at)
		elif state == "ready":
			if at.distance_to(on_screen(g.pc.global_transform * button)) < 200: _press()
			else: g.nudge()
		elif state == "look":
			var best := 150.0; var id := ""
			for q in f.places(s.stage):
				var d := at.distance_to(on_screen(_spot(q)))
				if d < best: best = d; id = q
			if id == "": g.nudge(); return
			place = id; state = "close"; g.sfx.play("pick", 8, 0.3); _view(f.looks.get(id, f.homes[id][2])); say(f.check_text(id)); g.buttons()

	func marks(h: Hints) -> void:
		if state == "fix":
			if not todo[0][0].done: todo[0][0].marks(h)
		elif state == "ready": h.dots.append(on_screen(g.pc.global_transform * button))
		elif state == "close" and place != "cooler": h.dots.append(on_screen(_spot(place)))
		elif state == "look":
			for q in f.places(s.stage): h.dots.append(on_screen(_spot(q)))
