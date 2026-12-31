class_name Swap
extends RefCounted
## Changing a part in a finished PC by hand. First everything that is in the way comes out, then the scene is made anew
## with the new part, and it goes in with the same movements as in the build. Each entry is [action, camera, what to do before].

const M := preload("res://src/models.gd")


## Pull a plug out. The cable comes along and then hangs out of the way.
class Unplug:
	extends Acts.Take
	var cable: Cable
	func _follow() -> void: cable.plug_at = node.position; cable.fit_length(cable.plug_at); cable.awake = 60
	func apply() -> void: super.apply(); _follow()
	func tick(dt: float) -> void:
		super.tick(dt)
		if gone and not done: _follow()
	func finish() -> void: super.finish(); cable.visible = false


var g: Node3D
var b: Build
var f: Faults


var wet := Parts.liquid() ## a pump on the processor, with hoses to a radiator under the roof


func _init(game: Node3D) -> void: g = game; b = g.build; f = g.faults


## Some cards take two plugs.
func _second_out() -> Array: return [_unplug("gpu2", "And its second plug.")] if b.c.has("gpu2") else []
func _second_in() -> Array: return [_plug("gpu2")] if b.c.has("gpu2") else []


# ---------- finding what the build already knows ----------
func _step(a) -> Dictionary:
	for s in b.steps: if a in s.acts: return s
	return {}

func _home(a) -> Dictionary: return a.view if not a.view.is_empty() else _step(a).view

## The action that puts this part in.
func _place(id: String):
	for s in b.steps: for a in s.acts: if a is Acts.Place and a.node == b.p.get(id): return a
	return null

func _screws(id: String):
	for s in b.steps: for a in s.acts: if a is Acts.Screws and not a.loosen and a.list[0][0] == b.p.get(id + "0"): return a
	return null

func _cam(id: String) -> Dictionary: return f.homes[id][2] if f.homes.has(id) else _home(_place("plug_" + id))


# ---------- short ways to write it ----------
func _in(id: String, v := {}, hint := "") -> Array:
	var a = _place(id); return [a, v if not v.is_empty() else _home(a), func(): if hint != "": a.hint = hint]

func _plug(id: String, hint := "") -> Array: return _in("plug_" + id, _cam(id), hint)

func _unplug(id: String, hint: String) -> Array:
	var node: Node3D = b.p["plug_" + id]
	return [b._fill(Unplug.new(), {"node": node, "cable": b.c[id], "hint": hint, "out": node.basis.z * 5.0, "clip": "click", "reach": 230.0}, {}), _cam(id), Callable()]

func _loosen(id: String, hint: String, v := {}) -> Array:
	var a = _screws(id); return [b.turn(a.list, hint, {"loosen": true, "fingers": a.fingers, "speed": 1.8}), v if not v.is_empty() else _home(a), Callable()]

func _fasten(id: String, hint: String, v := {}) -> Array:
	var a = _screws(id); return [a, v if not v.is_empty() else _home(a), func(): a.hint = hint]

func _off(id: String, hint: String, out: Vector3, v: Dictionary, more := {}) -> Array: return [b.take(id, hint, out, more), v, Callable()]

## Parts that aren't there yet: nothing of them may be seen until it is their turn.
func _hide(ids: Array) -> void:
	for id in ids:
		if (id as String).begins_with("plug_") and not b.p.has(id): continue
		if b.p.has(id): b.p[id].visible = false
		if (id as String).begins_with("plug_"): b.c[(id as String).trim_prefix("plug_")].visible = false
		if b.p.has(id + "0") and not b.p.has(id): for i in 9: if b.p.has("%s%d" % [id, i]): b.p["%s%d" % [id, i]].visible = false


## Groups of screws that must stay loose pieces, because they may have to come out.
static func keeps(q: Build) -> Array: return ["gs", "os", "ps", "cs", "ds", "fs", "ms", "rs", "dk"].map(func(id): return q.p.get(id + "0")).filter(func(n): return n != null)


# ---------- the camera inside the case ----------
func _socket_view() -> Dictionary: return b.view(b.sock(0, -0.5, 1), 0.30, 0.34, 46)
func _drive_view() -> Dictionary: return b.view(Vector3(-9.5, 14.0, b.z(1)), 0.12, 0.42, 50)


# ---------- taking out ----------
func out(role: String) -> Array:
	match role:
		"gpu": return _card_out(true) 
		"ram":
			var v := _cam("ram") if f.homes.has("ram") else _socket_view(); var tap = b.steps[b.steps.map(func(s): return s.title).find("Fit the memory")].acts[0]
			return [[tap, v, func(): tap.hint = "Open the four white latches."], _off("ram0", "Pull the first stick straight out.", Vector3(0, 0, 8), v), _off("ram1", "And the second one. They were sold as a pair, so both get replaced.", Vector3(0, 0, 8), v)]
		"cooler": return _cooler_out(true)
		"paste": return _cooler_out()
		"cpu":
			var v := _socket_view(); var l := _cooler_out()
			l.append([b.swing("lever", "Pull the metal lever up.", 0.0, -2.0, Vector3(0, -5.2, 0.2), {"heavy": 0.2}), v, func(): b.p.paste.visible = false])
			if Parts.framed(): l.append([b.swing("cover", "Lift the metal frame.", 0.0, -1.95, Vector3(0.9, -5.7, 0.1), {"heavy": 0.1, "clip": "tick"}), v, Callable()])
			l.append(_off("cpu", "Lift the processor out by its edges.", Vector3(0, 0, 8), v)); return l
		"psu":
			var l := [_unplug("mains", "Always pull the wall cable first."), _unplug("main", "All cables of the old supply come out too. Never mix cables from two supplies. First the wide one."), _unplug("cpu", "The processor’s cable."), _unplug("gpu", "And the graphics card’s cable.")] + _second_out()
			if b.c.has("diskpower"): l.append(_unplug("diskpower", "The second drive’s power cable too. Its data cable can stay."))
			l.append(_loosen("ps", "Undo the four screws at the back.")); var a = _place("psu")
			l.append(_off("psu", "Now pull the old power supply out on the cable side.", Vector3(0, 0, -20), _home(a), {"after": func(): _hide(["mod0", "mod1", "mod2", "mod3", "backcables"])})); return l
		"drive":
			var v := _drive_view(); var l := _card_out(false)
			l.append_array([_loosen("cs", "Undo the heatsink’s screw.", v), _off("ssdcover", "Lift the heatsink off.", Vector3(0, 0, 8), v), _loosen("ds", "Undo the drive’s own tiny screw.", v),
				[b.swing("ssd", "Lift the loose end. It wants to spring up by itself.", 0.0, 0.5, Vector3(-7.6, 0, 0), {"axis": Vector3(0, 1, 0), "heavy": 0.1, "clip": "tick"}), v, func(): b.p.ssd.position = M.SSD],
				_off("ssd", "Pull the drive out of its slot.", Vector3(-cos(0.5), 0, sin(0.5)) * 6.0, v)]); return l
		"fan": return [_unplug("rear", "Pull the back fan’s plug off the board."), _loosen("fs", "Undo its four screws."), _off("rearfan", "Take the fan out.", Vector3(1, 0, 14), _home(_place("rearfan")))]
		"disk":
			if Parts.disk() == "none": return []
			var l := [_unplug("diskpower", "You’re looking from behind. Pull the wide power plug off the drive."), _unplug("diskdata", "And the narrow data plug.")]
			if Parts.disk() == "ssd": l.append(_loosen("dk", "Undo the sled’s thumbscrew."))
			l.append(_off("disk", "Take the old drive out.", Vector3(0, 0, -14), _home(_place("disk")))); return l
		"roof":
			var n: int = Parts.of("roof").n
			if n == 0: return []
			var l := [_unplug("roof", "Pull the roof fans’ plug off the board."), _loosen("rs", "Undo the four screws on top." if n == 1 else "Undo the four screws on top. The other fan’s four come out as well.")]
			for i in n: l.append(_off("rf%d" % i, "Take the fan out from under the roof." if i == 0 else "And the other one.", Vector3(0, -2.5, 17), _home(_place("rf%d" % i))))
			l[2][2] = func(): b.p.rrest.visible = false
			return l
		"board":
			var l := _card_out(true)
			if wet: l.append_array(_cooler_out(true))
			l.append_array([_unplug("main", "Now everything that ties the board to the case. First the big plug."), _unplug("cpu", "The processor’s plug, top left."), _loosen("ms", "The small plugs come off as well. Then undo the board’s screws.")])
			l[-1][2] = func():
				for id in b.c: if not id in ["cpufan", "screen", "mains", "gpu", "gpu2", "diskpower", "diskdata"]: _hide(["plug_" + id])
			l.append([b.show("Lift the board out with everything still on it, and move the parts to the new one.", 1.8, func(t): g.rig.position = Vector3(0, t * 6.0, t * t * 90.0); g.rig.visible = t < 1.0), b.view(Vector3(1, 17.5, 0), 0.12, 0.22, 122), Callable()]); return l
	return []


func _card_out(for_good: bool) -> Array:
	return [_unplug("screen", "Pull the monitor’s cable out." if for_good else "The graphics card sits over the drive, so it has to come out first. Pull the monitor’s cable."), _unplug("gpu", "Press the latch and pull the card’s power plug straight out.")] + _second_out() + [_loosen("gs", "Undo the card’s two screws."),
		_off("gpu", "Press the latch at the end of the slot, then pull the card straight out.", Vector3(0, 0, 15), _home(_place("gpu")), {"clip": "snap"})]

func _card_in(hint: String) -> Array:
	return [_in("gpu", {}, hint), _fasten("gs", "Fasten its bracket with two screws."), _plug("gpu", "Give the card its power. Leave no gap.")] + _second_in() + [_plug("screen", "And the monitor back into the graphics card.")]

## A radiator only has to come down when the whole cooler goes.
func _cooler_out(all := false) -> Array:
	var v: Dictionary = f.homes["cooler"][2]
	if wet:
		var l := [_unplug("pump", "Pull the pump’s small plug off AIO_PUMP.")]
		if all: l.append(_unplug("cpufan", "And the plug of the radiator’s fans, next to it."))
		l.append_array([_loosen("os", "Undo the pump’s four screws, a little at a time for real.", v), _off("cooler", "Twist the pump a little and pull it off. Old paste sticks.", Vector3(0, 0, 14), v)])
		if all: l.append_array([_loosen("rs", "Undo the radiator’s four screws on top."), _off("rad", "Take the radiator out from under the roof.", Vector3(0, -2.5, 17), _home(_place("rad")))])
		return l
	return [_unplug("cpufan", "Pull the cooler’s fan plug off CPU_FAN."), _loosen("os", "Undo the cooler’s four screws, a little at a time for real.", v), _off("cooler", "Twist it a little and pull it off. Old paste sticks.", Vector3(0, 0, 14), v)]


## What a cooler consists of, for hiding it.
func _cooler_bits(all: bool) -> Array: return ["cooler", "os", "plug_pump" if wet else "plug_cpufan"] + (["rad", "rs", "plug_cpufan"] if wet and all else [])

## Paste and cooler. A new cooler still has its film on, and so has one where somebody forgot it.
func _cooler_in(film: bool, all := false) -> Array:
	var p := b.p; var v: Dictionary = f.homes["cooler"][2]; var held := Transform3D(Basis(Vector3(1, 0, 0), PI), Vector3(-5, 22, 24.0)); var l := []; var S := M.SOCKET
	if wet and all: l.append_array([_in("rad"), _fasten("rs", "Fasten it from above with four screws.")])
	if film: l.append([f.acts["film"], b.view(Vector3(-5, 22, 24), 0.1, 0.1, 54), func(): p.cooler.visible = true; p.cooler.transform = held; p.film.visible = true])
	l.append([b._fill(Acts.Paste.new(), {"blob": p.paste, "tube": p.tube, "hint": "The old paste is wiped off. Hold your thumb down to squeeze out a fresh pea."}, {}), _socket_view(), func(): p.cooler.visible = false])
	l.append([b.place("cooler", "Press the pump straight onto the paste, with its hoses towards the memory." if wet else "Push the cooler straight onto the paste.", b.move(S.x, S.y, b.z(1.02)), Vector3(0, 0, 14), {"heavy": 0.2, "clip": "thunk", "aside": Vector2(0.6, 0.6), "on_done": func(): p.paste.visible = false}), v, Callable()])
	l.append(_fasten("os", "Fasten the four screws.", v))
	if wet: l.append(_plug("pump"))
	if not wet or all: l.append(_plug("cpufan", "The radiator’s fans go onto CPU_FAN." if wet else "Its fan goes back on CPU_FAN."))
	return l


# ---------- putting in ----------
## Called on the fresh scene, where everything already sits in its place.
## old is the part that was there before, which may have been none at all.
func into(role: String, old := "") -> Array:
	match role:
		"disk":
			if Parts.disk() == "none": return []
			var first: bool = old == "" or Parts.LIST.disk[old].kind == "none"; _hide(["disk", "dk", "plug_diskpower", "plug_diskdata"] + (["plug_disksata", "mod3"] if first else []))
			var l := [_in("disk")]
			if Parts.disk() == "ssd": l.append(_fasten("dk", "Fasten its sled. Hold a finger on the thumbscrew."))
			if first and _place("mod3") != null: l.append(_in("mod3"))
			l.append_array([_plug("diskpower"), _plug("diskdata")])
			if first: l.append(_plug("disksata"))
			elif not f.made.has("disksata"): l[-1][2] = func(): _place("plug_diskdata").hint = "The narrow one carries the data. Its other end is still in the board."
			return l
		"roof":
			if Parts.of("roof").n == 0: return []
			_hide(["rf0", "rf1", "rs", "rrest", "plug_roof"]); _place("rf0").turns = 1
			return _step(_place("rf0")).acts.map(func(a): return [a, _home(a), Callable()]) + [_plug("roof")]
		"gpu": _hide(["gpu", "gs", "plug_gpu", "plug_gpu2", "plug_screen"]); return _card_in("Drag the new card onto the long steel slot, then let go.")
		"ram":
			_hide(["ram0", "ram1"]); var v := _cam("ram"); var l := []; var acts: Array = _step(_place("ram0")).acts
			for i in range(1, 5): l.append([acts[i], v, Callable()])
			l[0][2] = func(): for i in 4: b.p["latch%d" % i].rotation.x = -0.55 if i % 2 == 0 else 0.55
			return l
		"cooler": _hide(_cooler_bits(true)); return _cooler_in(true, true)
		"paste": _hide(_cooler_bits(false)); return _cooler_in(f.made.has("film"))
		"cpu":
			_hide(_cooler_bits(false) + ["cpu"]); var v := _socket_view(); var l := [_in("cpu", v)]; l[0][2] = func():
				b.p.lever.rotation.x = -2.0
				if Parts.framed(): b.p.cover.rotation.x = -1.95
			_place("cpu").turns = 2
			for a in b.steps[2].acts: if a is Acts.Swing: l.append([a, v, Callable()])
			return l + _cooler_in(f.made.has("film"))
		"psu":
			var l := [_in("psu")]; var mods := ["mod0", "mod1", "mod2"] + (["mod3"] if b.p.has("mod3") else []); _hide(["psu", "ps", "backcables", "plug_diskpower", "plug_mains", "plug_main", "plug_cpu", "plug_gpu", "plug_gpu2"] + mods)
			for id in mods: if _place(id) != null: l.append(_in(id))
			l.append_array([_fasten("ps", "Fasten it with four screws from the back."), _plug("cpu", "The new supply’s own cables. First the processor, top left."), _plug("main", "The wide 24-pin plug goes on the right edge."), _plug("gpu", "Then the graphics card.")] + _second_in() + ([_plug("diskpower", "The second drive’s power cable.")] if b.c.has("diskpower") else []) + [_plug("mains", "And last the wall cable.")]); return l
		"drive":
			_hide(["ssd", "ssdcover", "cs", "ds", "gpu", "gs", "plug_gpu", "plug_gpu2", "plug_screen"]); var v := _drive_view(); var acts: Array = _step(_place("ssd")).acts; var l := []
			for a in acts.slice(2, 8):
				if not a is Acts.Peel: l.append([a, v, Callable()])
			return l + _card_in("Now the graphics card goes back in.")
		"fan": _hide(["rearfan", "fs", "plug_rear"]); _place("rearfan").turns = 1; return [_in("rearfan"), _fasten("fs", "Fasten it with its four screws."), _plug("rear")]
	return []


## A new board means building half the PC again. These steps are done by hand; the rest is still in the case.
const BOARD_ROUTE := ["Open the processor socket", "Place the processor", "Close the socket", "Fit the SSD", "Fit the memory", "Fit the cooler’s bracket", "Fit the radiator", "Plug in the pump and its fans", "Peel and paste", "Mount the cooler", "Plug in the cooler’s fan", "Mount the board",
	"Give the processor power", "Give the board power", "Plug in the case fans", "Connect the front of the case", "Connect the drive to the board", "Plug in the roof fans", "Fit the graphics card", "Give the card power", "Connect the outside", "First start"]

func route() -> Array:
	return range(g.build.steps.size()).filter(func(i): return g.build.steps[i].title in BOARD_ROUTE) # the order depends on the parts
