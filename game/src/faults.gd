class_name Faults
extends RefCounted
## Mistakes the player is allowed to make, what a real PC does because of them, and how to find and fix them.
## A mistake is kept in `made`: which thing, and in what way. "out" = left out, a number = went into that wrong place,
## "on" = the film stayed on, "back" = a fan blows the wrong way, "loose0"/"loose1" = only that end of a memory stick clicked in.

## What can be worn out or broken, as docs/next.md lists it: what it means once the player has seen it, and what is said if it is still there at the end.
const KINDS := {
	"psu": {"dead": ["The power supply is dead.", "Every cable is in and still nothing has power. That leaves the power supply itself."], "weak": ["The power supply gives up under load, so the PC switches off in games.", ""]},
	"board": {"dead": ["The motherboard is dead.", "A healthy board checks its parts one by one and shows it with its lights. This one never begins. If its plugs are all in, the board is broken."]},
	"cpu": {"dead": ["The processor is dead.", "CPU is the processor. Check its power cable first. If that is in, the processor itself may be broken. That’s rare in real life."]},
	"ram": {"dead": ["A memory stick is dead.", "DRAM is the memory. Check that both sticks click in at both ends. If they do, a stick is broken."], "errors": ["A memory stick makes mistakes, so the PC crashes at random.", ""]},
	"gpu": {"dead": ["The graphics card is dead.", "VGA is the old word for graphics. Check the card’s power plug first. If that is in, the card itself is broken."], "artifacts": ["The graphics card is failing and fills the picture with coloured blocks.", ""], "crash": ["The graphics card crashes under load.", ""], "worn": ["One of the graphics card’s fans no longer turns, so it runs hot and loud.", ""]},
	"cooler": {"dry": ["The paste under the cooler has dried out, so the processor runs hot.", ""], "worn": ["The cooler’s own fan barely turns, so the processor overheats.", ""]},
	"drive": {"dead": ["The drive is dead, so there is nothing to start from.", "The board doesn’t see a drive. It sits under the heatsink and rarely comes loose, so the drive itself is broken."], "slow": ["The drive is failing and will lose files.", ""]},
	"fan": {"worn": ["A case fan rattles and moves no air.", ""]},
	"disk": {"dead": ["The second drive is dead, and everything on it is out of reach.", ""]},
	"roof": {"worn": ["A roof fan rattles and moves no air.", ""]},
}

const M := preload("res://src/models.gd")
const ERRORS := ["MEMORY_MANAGEMENT", "PAGE_FAULT_IN_NONPAGED_AREA", "0xc0000005"] ## what bad memory looks like: two stop screens and a program that falls over
const DISK := ["diskpower", "diskdata", "disksata"] ## the plugs of the second drive
const LIGHTS := ["CPU", "DRAM", "VGA", "BOOT"]
const LIGHT_COLOURS := [Color(1.0, 0.16, 0.1), Color(1.0, 0.72, 0.1), Color(0.95, 0.97, 1.0), Color(0.25, 1.0, 0.4)]

var g: Node3D
var made := {}
var broken := {} ## parts that are worn out or dead: role -> kind, see docs/next.md
var bench = null ## the last benchmark, or null when none was run since the last repair
var acts := {} ## the action that does each thing right
var looks := {} ## where the closer look differs from the place to work
var edge: Node3D ## what sticks out when the film was left on
var crumbs: Kit
var dry: Node3D ## dried paste around the processor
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
	homes["cpufan"][2] = b.view(Vector3(-9.6, 33.0, -6), 0.16, -0.32, 44) if Parts.liquid() else b.view(Vector3(-6.5, 34.0, -5), 0.25, 0.42, 46)
	homes["ram"] = [rig, Vector3(0.65, M.SLOT_Y + 3.0, b.z(4)), b.view(Vector3(0.8, 25.5, -6), 0.62, 0.34, 40)]
	homes["cooler"] = [rig, Vector3(S.x, S.y - 1.0, b.z(2)), b.view(Vector3(-7, 25, 0), 0.75, 0.10, 64)]
	edge = Kit.new().box(Kit.mat(0x2f7fd0, 0.25), 5.4, 5.6, 0.05, S.x, S.y + 0.3, b.z(1.02)).box(Mat.CORAL, 1.2, 0.9, 0.06, S.x + 1.6, S.y + 3.4, b.z(1.02)).done(); edge.visible = false; rig.add_child(edge)
	looks["cooler"] = b.view(Vector3(S.x + 0.4, S.y + 1.4, b.z(1.0)), 0.30, 0.95, 17)
	looks["cpufan"] = b.view(Vector3(-9.6, 34.0, -7), 0.16, -0.30, 27) if Parts.liquid() else b.view(Vector3(-9.4, 34.2, -7.6), 0.16, 0.33, 24)
	homes["rear"][2] = b.view(Vector3(-14.6, 20.4, -7.5), -0.02, 0.42, 40)
	for i in [1, 2]:
		if homes.has("fan%d" % i): homes["fan%d" % i][2] = b.view(Vector3(-3.0, M.BOARD_LOW + 2.0, -7), 0.0, 0.16, 36)
	homes["panel"][2] = b.view(Vector3(3.7, M.BOARD_LOW + 0.2, -7.5), 0.0, 0.5, 9)
	for id in acts:
		if (id as String).begins_with("dir"): homes[id][2] = b.view(Vector3(homes[id][1].x * 0.9, homes[id][1].y - 2.0, 6), 0.12 if id != "dir_rear" else 0.3, 0.08, 52)
	crumbs = Kit.new(); var chalk := Kit.mat(0xb9b6a8, 0.95); var rnd := RandomNumberGenerator.new(); rnd.seed = 3 # old paste: dry, cracked and pushed out at the sides
	for i in 34: var a := rnd.randf() * TAU; crumbs.box(chalk, rnd.randf_range(0.12, 0.5), rnd.randf_range(0.1, 0.3), 0.1, S.x + clampf(cos(a) * 3.3, -2.5, 2.5), S.y + clampf(sin(a) * 3.3, -2.5, 2.5), b.z(1.04), 0.03)
	dry = crumbs.done(); dry.visible = false; rig.add_child(dry)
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
	edge.visible = made.has("film") and g.build.p.cooler.visible; dry.visible = broken.get("cooler") == "dry" and g.build.p.cooler.visible
	var b: Build = g.build
	for q in b.p.get("rad", b.p.cooler).find_children("Spin", "", true, false): q.set_meta("off", made.get("cpufan") is String or broken.get("cooler") == "worn")
	b.p.rearfan.get_node("Spin").set_meta("off", made.has("rear") or broken.get("fan") == "worn")
	for i in 3:
		if b.p.has("ff%d" % i): b.p["ff%d" % i].get_node("Spin").set_meta("off", made.has("fan%d" % i) or (i == 2 and not acts.has("fan2") and made.has("fan1")))
	if b.p.has("rf0"): b.p.rf0.get_node("Spin").set_meta("off", broken.get("roof") == "worn")
	var n := 0
	for q in b.p.gpu.find_children("Spin", "", true, false): q.set_meta("off", made.has("gpu") or broken.get("gpu") == "dead" or (n == 0 and broken.get("gpu") == "worn")); n += 1


func loose_ram() -> bool: return made.has("ram0") or made.has("ram1")
func backwards() -> int: return made.keys().filter(func(q): return (q as String).begins_with("dir")).size()
func dead_fans() -> int: return made.keys().filter(func(q): return q == "rear" or (q as String).begins_with("fan")).size()


# ---------- what the PC does ----------
## stage: 0 nothing at all, 1 has power but the button does nothing, 2 runs without a picture, 3 starts.
## light: which of the board's four lights stays on. -1: all go out, as they should. -2: none ever comes on.
func symptom() -> Dictionary:
	var dark := "The fans spin, but the monitor gets no signal. On the board, the light called %s stays on."
	if made.has("mains") or made.has("main"): return {"stage": 0, "see": "Nothing at all: no lights, no fans, no sound.", "means": "No power reaches the board. Follow it from the wall: the wall cable, the switch, then the big plug on the board."}
	if broken.get("psu") == "dead": return _bad("psu", {"stage": 0, "see": "Nothing at all: no lights, no fans, no sound."})
	if made.has("panel"): return {"stage": 1, "see": "The button does nothing, but one small light on the board is on.", "means": "The board has power, so the supply is fine. The board never hears the button: look at the button’s own tiny plug."}
	if made.has("cpu"): return {"stage": 2, "light": 0, "see": dark % "CPU", "means": "CPU is the processor. The board can’t start it. A processor needs its own power cable, next to the big one."}
	if broken.get("board") == "dead": return _bad("board", {"stage": 2, "light": -2, "see": "The fans spin, but the monitor gets no signal. None of the board’s four small lights comes on."})
	if broken.get("cpu") == "dead": return _bad("cpu", {"stage": 2, "light": 0, "see": dark % "CPU"})
	if loose_ram(): return {"stage": 2, "light": 1, "see": dark % "DRAM", "means": "DRAM is the memory. The most common cause is a stick that isn’t pushed in all the way."}
	if broken.get("ram") == "dead": return _bad("ram", {"stage": 2, "light": 1, "see": dark % "DRAM"})
	if made.has("gpu"): return {"stage": 2, "light": 2, "see": dark % "VGA", "means": "VGA is the old word for graphics. The card isn’t working. It needs its own power cable."}
	if broken.get("gpu") == "dead": return _bad("gpu", {"stage": 2, "light": 2, "see": dark % "VGA"})
	if made.has("screen") and not on_board_port(): return {"stage": 2, "light": -1, "see": "The fans spin and the board’s lights all go out, as they should. Only the monitor says: no signal.", "means": "The PC itself has started. So the fault is on the way to the monitor."}
	return {"stage": 3}

func _bad(role: String, s: Dictionary) -> Dictionary: s["means"] = KINDS[role][broken[role]][1]; s["part"] = role; return s
## The monitor hangs on the board, and this processor can draw a picture by itself.
func on_board_port() -> bool: return made.get("screen") is int and Parts.of("cpu").get("igpu", false)
func perf() -> Dictionary: var o := Perf.of(Parts.pick, made, broken); o["healthy_fps"] = Perf.of(Parts.pick).fps; return o


## What the first page on the monitor shows: every part the board can see, heat and fans. What it means is up to the player.
func bios_page(fast: bool) -> Dictionary:
	var ram: Dictionary = Parts.of("ram"); var o := perf(); var hot := made.has("film") or cooler_stopped(); var n: int = M.front_fans().size() + 1; var dead := dead_fans() + (1 if broken.get("fan") == "worn" else 0)
	if made.has("fan1") and not acts.has("fan2") and n == 4: dead += 1
	var roof: int = Parts.of("roof").n; n += roof; dead += 1 if broken.get("roof") == "worn" else 0
	var gone: bool = broken.get("drive") == "dead"; var card := Models.full("gpu")
	return {"rows": [["Processor", Models.full("cpu"), false], ["Memory", Models.full("ram"), false], ["Drive", "Not found" if gone else Models.full("drive") + (", failing" if broken.get("drive") == "slow" else ""), broken.has("drive")]] + ([["2nd drive", "Not found" if no_disk() else Models.full("disk"), no_disk()]] if Parts.disk() != "none" else []) + [["Graphics", card, false], ["Picture", "from the processor" if on_board_port() else "from the graphics card", on_board_port()]],
		"heat": 84.0 if made.has("film") else 74.0 if cooler_stopped() else float(o.idle_c) + (12.0 if broken.get("cooler") == "dry" else 0.0), "hot": hot, "fan": 0 if made.has("cpufan") else 140 if broken.get("cooler") == "worn" else 720, "fan_bad": cooler_stopped() or made.has("cpufan"),
		"fans": "%d of %d turning" % [n - dead, n], "fans_bad": dead > 0, "inside": 29 + 4 * (backwards() + dead), "inside_bad": backwards() > 0 or dead > 1, "fast": fast, "slow": ram.slow, "speed": ram.fast, "profile": profile()}

## The board can't see the second drive: a plug is out, at the drive or at the board, or the drive is dead. It looks the same.
func no_disk() -> bool: return Parts.disk() != "none" and (broken.get("disk") == "dead" or DISK.any(func(q): return made.has(q)))
func rattles() -> bool: return broken.get("fan") == "worn" or broken.get("roof") == "worn"
func cooler_stopped() -> bool: return made.get("cpufan") is String or broken.get("cooler") == "worn"
static func profile() -> String: return "EXPO" if Parts.socket() == "P" else "XMP"

## The board's own warnings before it goes on.
func warnings(after: String) -> Array:
	var w := []
	if after == "heat": w.append("CPU over temperature error!")
	if cooler_stopped() or made.has("cpufan"): w.append("CPU fan error!")
	if broken.get("drive") == "slow": w.append("S.M.A.R.T. status bad: back up and replace")
	return w


## How a benchmark ended: what the player sees, what it points to, and whether all is well.
func verdict(o: Dictionary) -> Dictionary:
	match o.stop:
		"heat": return {"stage": 3, "see": "The screen went black and the whole PC switched off. The last thing it showed was a processor above 110 °C.", "means": "At about 115 °C a processor cuts the power to save itself. Its heat isn’t getting away. Look at the cooler: its fan, its plug, and what’s under it."}
		"power": return {"stage": 3, "see": "Off in a split second, as if somebody pulled the plug. Nothing was too hot.", "means": "It happens when the parts draw the most power, about %d W here. The supply gives %d W on paper. " % [o.watts, o.supply] + ("That’s too little for these parts." if o.watts > o.supply else "So it’s worn out, and needs replacing.")}
		"blue":
			var why := "Bad memory shows a different error each time, at a different moment. Run it again and compare. For real you’d then test one stick at a time."
			match o.get("error", 0):
				0: return {"stage": 3, "see": "A stop screen. Its code is %s." % ERRORS[0], "means": "The code names the memory. " + why}
				1: return {"stage": 3, "see": "A stop screen. Its code is %s." % ERRORS[1], "means": "The PC looked for something in its memory and it wasn’t there. " + why}
			return {"stage": 3, "see": "The benchmark closed itself with an error. The desktop is still there.", "means": "One program fell over: it read something wrong from memory. Heat was fine. " + why}
		"black": return {"stage": 3, "see": "Coloured blocks all over the picture, then no signal. The PC itself is still running." if broken.get("gpu") == "artifacts" else "The picture froze, then no signal. The PC itself is still running.", "means": "The PC runs on without a picture, and heat and power were fine. The graphics card itself is failing."}
	if o.get("igpu", false): return {"stage": 3, "see": "It finished, but at %d frames per second. The graphics card did nothing." % o.fps, "means": "The picture comes from the small graphics built into the processor. The monitor hangs on the board and not on the card."}
	var well := Perf.of(Parts.pick) # what the same parts do with nothing wrong
	if o.slowed and o.gpu_c > maxi(well.gpu_c + 4, 90): return {"stage": 3, "see": "It finished, but the graphics card reached %d °C, slowed down and got loud." % o.gpu_c, "means": "A healthy card stays well below 90 °C. Look at the card’s own fans while it runs." if broken.get("gpu") == "worn" else "The card gets no cool air. Look at the case fans: do they all turn, and which way do they blow?"}
	if o.cpu_c > well.cpu_c + 9 or o.score < well.score * 0.96: return {"stage": 3, "see": "It finished, but the processor got too hot and slowed itself down." if o.slowed else "It finished, but the processor reached %d °C. With this cooler it should stay near %d °C." % [o.cpu_c, well.cpu_c], "means": "Its heat isn’t getting away fast enough. Look under the cooler, at its fan and at the case fans."}
	if broken.get("drive") == "slow": return {"stage": 3, "see": "The speed is fine, but it took very long to start, and there’s a warning about the drive.", "means": "A drive that reports errors is about to die. Copy the files off it, then replace it."}
	if made.has("cpufan"): return {"stage": 3, "see": "The speed is right, but the board warned about the processor’s fan, and that fan roars all the time.", "means": "The fan turns, only the board can’t see or control it. Its plug sits on the wrong header."}
	if no_disk(): return {"stage": 3, "see": "The speed is right, but the second drive is missing on the desktop and in This PC.", "means": "The board can’t see it. Such a drive has two plugs of its own, and its data cable ends at the board. Check all three. If they’re in, the drive itself is dead."}
	if rattles(): return {"stage": 3, "see": "The speed is right, but something in the case rattles.", "means": "A rattle that comes with the fans is a worn bearing. Watch every fan while the PC runs, at the front, the back and the roof. One stands still, though its plug is in."}
	if backwards() + dead_fans() > 0: return {"stage": 3, "see": "The speed is right, but the air in the case reached %d °C. With these parts it should be about %d °C." % [o.case_c, Perf.of(Parts.pick).case_c], "means": "Cool air should come in at the front and leave at the back. Does every fan turn, and which way does its arrow point?"}
	return {}


## What is still wrong when the case is closed, in the words of somebody who uses the PC.
func leftovers() -> Array:
	var o := []
	if made.has("film"): o.append("The film is still on the cooler, so the processor overheats and slows down.")
	if made.has("cpufan"): o.append("The cooler’s fan plug is %s." % ("missing, so the processor gets far too hot" if made.cpufan is String else "on the pump’s pins, so the board can’t control the fan"))
	if dead_fans() > 0: o.append("%s without a cable and never spin%s." % ["A case fan is" if dead_fans() == 1 else "%d case fans are" % dead_fans(), "s" if dead_fans() == 1 else ""])
	for id in made:
		if id == "dir_rear": o.append("The back fan blows into the case instead of out.")
		elif (id as String).begins_with("dir"): o.append("The %s front fan blows out instead of in." % _which(int((id as String).right(1))))
	if made.has("screen") and made.screen is int: o.append("The monitor hangs on the board, so the graphics card does nothing.")
	for r in broken: o.append(KINDS[r][broken[r]][0])
	if DISK.any(func(q): return made.has(q)): o.append("The second drive is missing, because one of its plugs isn’t in.")
	if made.has("audio"): o.append("The headphone jack at the front is dead: its cable isn’t plugged in.")
	if made.has("usb"): o.append("The USB ports at the front are dead: their cable isn’t plugged in.")
	return o

func _which(i: int) -> String: return "top" if i == 0 else ("lower" if M.front_fans().size() == 2 else ["", "middle", "lowest"][i])


# ---------- finding it ----------
## The places worth a look. After a start without a picture these are other places than after a warning on the screen.
func places(stage: int) -> Array:
	if stage < 3: return ["mains", "main", "panel", "cpu", "ram", "gpu", "screen"]
	var o := ["cooler", "cpufan", "rear", "dir_rear"]
	if acts.screen.others.size() > 0 and Parts.of("cpu").get("igpu", false): o.append("screen")
	if Parts.disk() != "none": o.append_array(DISK)
	for i in 3:
		if acts.has("fan%d" % i): o.append("fan%d" % i)
		if acts.has("dir%d" % i): o.append("dir%d" % i)
	return o

func wrong_at(place: String) -> bool:
	match place:
		"ram": return loose_ram()
		"cooler": return made.has("film") or broken.get("cooler") == "dry"
	return made.has(place)

## What it should look like. The player compares.
func check_text(place: String) -> String:
	if place.begins_with("fan"): return "Is a case fan’s plug sitting on this header?"
	if place.begins_with("dir"): return "The small arrow shows where the air goes. " + ("At the back it should point out of the case." if place == "dir_rear" else "At the front it should point into the case.")
	return {"mains": "The wall cable. It should sit deep in the power supply’s socket.", "main": "The wide 24-pin plug. It should sit flat in its socket, with no gap.", "panel": "The power button’s plug. It belongs in the top row, on the third and fourth pin from the left.",
		"cpu": "The processor’s power plug belongs here, in the top corner.", "ram": "Both sticks should sit level, with the white latches closed at both ends.", "gpu": "The card’s own power plug belongs here.", "screen": "The monitor’s cable should be in the graphics card, not in the board further up.",
		"cooler": "You’re looking in from above, under the cooler. A little soft grey paste belongs between it and the processor, and nothing else.", "cpufan": "The cooler’s fan belongs on the header called CPU_FAN, not on AIO_PUMP next to it.", "rear": "Is the back fan’s plug sitting on this header?",
		"diskpower": "The second drive’s wide plug brings its power. It belongs right here.", "diskdata": "The second drive’s narrow plug carries the data. It belongs right here.", "disksata": "The second drive’s data cable ends here, in a SATA port at the board’s edge."}[place]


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
		edge.visible = false; dry.visible = false
		out.append([b.take("cooler", "Pull the cooler off.", Vector3(0, 0, 14)), near, "", Callable()])
		if made.has("film"): out.append([acts["film"], b.view(Vector3(-5, 22, 24), 0.1, 0.1, 54), "There it is: the film was still on. Drag the red tab to peel it off.", func(): p.cooler.visible = true; p.cooler.transform = held; p.film.visible = true])
		var paste: Acts.Paste = b._fill(Acts.Paste.new(), {"blob": p.paste, "tube": p.tube, "hint": "Old paste always gets wiped off first. Then squeeze out a fresh pea." if made.has("film") else "Dry and cracked. Wipe it all off, then squeeze out a fresh pea."}, {})
		out.append([paste, spot, "", func(): p.cooler.visible = false])
		out.append([b.place("cooler", "Push the cooler straight onto the paste.", b.move(S.x, S.y, b.z(1.02)), Vector3(0, 0, 14), {"heavy": 0.2, "clip": "thunk", "aside": Vector2(0.6, 0.6), "on_done": func(): p.paste.visible = false}), near, "", Callable()])
		out.append([b.turn(os, "Fasten the four screws again.", {"speed": 1.8, "depth": 0.9}), near, "", Callable()])
		if not made.has("cpufan"): out.append([acts["cpufan"], homes["cpufan"][2], "And its fan goes back on CPU_FAN.", Callable()])
		return out
	var a = acts[place]
	if place.begins_with("dir"): return [[a, home, "Tap the fan to turn it round, then drag it back to its place. For real you undo its four screws first.", func(): a.turns = 1; a.begin()]]
	return [[a, home, "", Callable()]]


## One hidden fault for the game of finding it: a mistake, or "role=kind" for a broken part. Common ones come more often.
func plant(last: String) -> String:
	var bag := ["cpu", "ram0", "ram1", "gpu", "panel", "screen", "main", "film", "film", "cpufan", "rear", "dir_rear", "dir0", "fan0",
		"psu=dead", "psu=weak", "psu=weak", "board=dead", "ram=dead", "ram=errors", "ram=errors", "gpu=dead", "gpu=artifacts", "gpu=artifacts", "gpu=crash", "gpu=worn", "cooler=dry", "cooler=worn", "drive=dead", "drive=slow"]
	if Parts.disk() != "none": bag.append_array(["disk=dead", "disk=dead", "diskpower", "diskdata", "disksata"])
	if Parts.of("roof").n > 0: bag.append_array(["roof=worn", "roof=worn"])
	bag = bag.filter(func(q): return q.left(3) != last.left(3))
	var id: String = bag.pick_random(); put(id); return id

func put(id: String) -> void:
	if "=" in id: broken[id.split("=")[0]] = id.split("=")[1]; return
	made[id] = "loose%d" % (randi() % 2) if id.begins_with("ram") else "on" if id == "film" else "back" if id.begins_with("dir") else "out"
	if id in ["panel", "screen", "cpufan"] and not acts[id].others.is_empty() and randf() < 0.7: made[id] = randi() % (acts[id].others.size() if id != "panel" else 3)


# ---------- first start ----------
## Press the button and see what happens, on the PC and on its monitor. If it isn't right: switch off, look for the cause, put it right, try again.
class Boot:
	extends Acts.Act
	const LOOK_AT_PC := "Look at the PC"
	var button := Vector3.ZERO
	var state := "ready"
	var f: Faults
	var m: Monitor
	var s := {}
	var clock := 0.0
	var place := ""
	var todo: Array = []
	var tries := 0
	var looks := 0 ## places and parts that turned out to be fine
	var helped := false
	var closed := false ## the finished PC, with its panels on
	var setup_done := false ## saved and left the BIOS once
	var fast := false ## the memory's profile is on
	var last_end := "" ## how it stopped the last time
	var result := {}
	var error := randi() % 3 ## bad memory never fails the same way twice in a row
	var aside := false ## looking at the PC while the benchmark runs
	var behind := false ## looking at the back of the board
	var _rattle := 0.0
	var beat := 0 ## how far this start has come

	func begin() -> void: f = g.faults; m = g.monitor; tries = 0; looks = 0; setup_done = setup_done or closed or g.hunting; fast = setup_done; _ready_to_start(hint)
	func finish() -> void:
		done = true
		if m: m.off(); m.visible = false
		g.rush = 0.0; g.buttons()

	func _view(v: Dictionary) -> void: g.want = v.duplicate()
	func _whole() -> Dictionary: return g.build.view(Vector3(6, 24, 0), 0.40, 0.34, 124)
	func _to_monitor() -> void: _view(m.close_up())

	func _ready_to_start(text: String) -> void:
		state = "ready"; behind = false; g.power_to(0.0, 0.3); f.still(); _dark(); _view(_whole()); say(text); m.visible = true; m.off(); m.display.flaw = 0.0; g.rush = 0.0; aside = false
		f.standby.visible = not (f.made.has("mains") or f.made.has("main") or f.broken.get("psu") == "dead"); g.buttons()

	func _dark() -> void:
		for q in f.leds: q.visible = false

	func _press() -> void:
		g.sfx.play("click", 20, 0.6); s = f.symptom(); clock = 0.0; beat = 0; tries += 1; helped = false; state = "waking"; g.buttons()
		if s.stage >= 2: g.sfx.play("start"); g.power_to(1.0, 2.4)
		say("")

	func say(t: String) -> void: g.tip.visible = g.hunting and state == "ready"; hint = t; g.hint.text = t; g._say_for = 0.0

	## True once, when the start has reached this second.
	func _at(n: int, secs: float) -> bool:
		if beat != n or clock < secs: return false
		beat += 1; return true

	func tick(dt: float) -> void:
		clock += dt
		if g.power > 0.5 and f.rattles():
			_rattle -= dt
			if _rattle <= 0.0: _rattle = randf_range(0.12, 0.34); g.sfx.play("rattle")
		if state == "fix": _fixing(dt); return
		if state == "bench": _benching(); return
		if state != "waking": return
		if s.stage >= 2: # the board checks one thing after the other
			var k := int((clock - 1.2) / 0.55); var stop: int = s.get("light", -1)
			for i in 4: f.leds[i].visible = clock > 1.2 and stop != -2 and (i == k if stop < 0 or k < stop else i == stop)
		if s.stage < 2 and clock > 1.0: _failed()
		elif s.stage == 2:
			if _at(0, 1.5): _to_monitor(); m.show_page("nosignal")
			if s.light == -1:
				if _at(1, 4.6): _failed()
			elif _at(1, 4.2): _view(g.build.view(Vector3(2.5, 31, -8), 0.35, 0.2, 46)) # the monitor knows nothing, the board does
			elif _at(2, 6.2): _failed()
		elif s.stage == 3:
			var wait := 5.5 if tries == 1 and not setup_done else 0.0
			if _at(0, 1.5): _to_monitor(); m.show_page("nosignal")
			if beat == 1 and wait > 0.0 and clock > 3.0 and hint == "": say("Still black? Don’t switch it off! New memory is setting itself up. For real this can take up to about 15 minutes.")
			if _at(1, 2.6 + wait): m.display.flaw = 0.1 if f.broken.get("gpu") == "artifacts" and not f.on_board_port() else 0.0; m.show_page("post"); g.sfx.play("beep"); say("A picture. It starts.")
			var w := f.warnings(last_end)
			if _at(2, 4.8 + wait):
				if not w.is_empty(): m.show_page("warn", {"lines": w}); g.sfx.play("beep"); say("The board has something to say before it goes on.")
			if beat == 3 and clock > 4.8 + wait + (0.0 if w.is_empty() else 2.6):
				beat = 4
				if not setup_done or not w.is_empty() or f.broken.get("drive") == "dead": _bios()
				else: _load()

	func _bios() -> void:
		state = "bios"; m.show_page("bios", f.bios_page(fast)); say("The BIOS, the board’s own setup page. Is every part here, and does every fan turn?" if fast else "The BIOS, the board’s own setup page. The memory runs slower than you paid for. Switch its profile on: %s here%s." % [Faults.profile(), ", XMP on other boards" if Faults.profile() == "EXPO" else ""]); g.buttons()

	func _profile() -> void:
		fast = not fast; m.display.d.fast = fast; m.display._next = 0.0; g.sfx.play("tick", 10, 0.4); say("Now it runs at the speed on its box. Save and exit." if fast else "Back to the slow basic speed."); g.buttons()

	func _load() -> void:
		state = "loading"; setup_done = true; clock = 0.0; g.buttons()
		if f.broken.get("drive") == "dead":
			m.show_page("nodrive"); s = f._bad("drive", {"stage": 3, "see": "The screen says there is nothing to start from."}); g.create_tween().tween_callback(func(): if state == "loading": _failed()).set_delay(1.6); return
		var first: bool = not closed and not g.hunting and tries == 1; var slow: bool = f.broken.get("drive") == "slow"
		m.show_page("load", {"first": first, "slow": slow}); say("Now the operating system goes on, from a USB stick. For real that takes about 20 minutes." if first else "This takes very long." if slow else "")
		g.create_tween().tween_callback(func(): if state == "loading": _desk()).set_delay(4.2 if first else 8.0 if slow else 2.2)

	func _desk(text := "It works. But does it hold when it has to work hard? The benchmark finds out.") -> void:
		state = "desk"; var o := f.perf(); var ram: Dictionary = Parts.of("ram"); var no: bool = f.on_board_port()
		var two := Parts.disk() != "none"
		m.show_page("desk", {"disk": Models.name_of("disk")[1] if two and not f.no_disk() else "", "warn": "drive" if f.broken.get("drive") == "slow" else "",
			"about": [["Processor", Models.full("cpu")], ["Graphics", "built into the processor" if no else Models.full("gpu"), no], ["Memory", "%d GB, %d MT/s" % [ram.gb, ram.fast if fast else ram.slow], not fast], ["Board", Models.full("board")], ["Drive", Models.full("drive")]] + ([["2nd drive", "not found" if f.no_disk() else Models.full("disk"), f.no_disk()]] if two else []) + [["System", Models.full("os")], ["Score", str(f.bench.score) if f.bench != null and f.bench.score > 0 else "not tested yet"]],
			"temps": [["Processor", "%d °C at rest" % o.idle_c, o.idle_c > 55], ["Graphics", "0 °C, not in use" if no else "38 °C at rest", no], ["In the case", "%d °C" % f.bios_page(fast).inside], ["Cooler fan", "0 rpm" if f.made.has("cpufan") else "140 rpm" if f.cooler_stopped() else "720 rpm", f.cooler_stopped() or f.made.has("cpufan")], ["Noise", "about %d dB under load" % roundi(o.noise)], ["Power", "about %d W under load" % o.watts], ["", "Heat at rest says little. Load it."]]})
		g.sfx.play("start"); say(text); g.buttons()

	func _start_bench() -> void:
		helped = false; result = f.perf(); result["fast"] = fast
		if not fast: result.score = int(result.score * 0.95); result.fps = int(result.fps * 0.95)
		if result.stop == "blue": error = (error + 1 + randi() % 2) % 3; result["error"] = error; result.stop_at = randf_range(5.0, 24.0)
		m.show_page("bench", result); state = "bench"; clock = 0.0; aside = false; _to_monitor(); say("Full load on everything. Watch the heat and the frames per second."); g.buttons()

	func _benching() -> void:
		var d: Display = m.display; var now := d.now
		g.rush = clampf((maxf(now.cpu_c - 55.0, now.gpu_c - 50.0)) / 45.0, 0.0, 1.0)
		if f.broken.get("gpu") == "artifacts" and not f.on_board_port(): d.flaw = clampf(0.1 + d.run / float(result.stop_at), 0.1, 1.0)
		if result.stop != "" and d.run >= result.stop_at: _stopped()
		elif d.run >= Display.LENGTH: _finished()

	func _report(ok: bool) -> void:
		result["done"] = result.stop == ""; result["ok"] = ok; f.bench = {"score": result.score if result.done else 0, "hot": result.cpu_c, "ok": ok, "end": result.stop, "fps": result.fps if result.done else 0}; g.tested(result)

	func _stopped() -> void:
		last_end = result.stop; s = f.verdict(result); m.display.flaw = 0.0; if aside: _flip()
		match result.stop:
			"heat", "power": g.sfx.play("cut", 60, 0.8); g.power_to(0.0, 0.12); m.show_page("nosignal"); g.rush = 0.0
			"blue":
				g.sfx.play("no", 40, 0.5); g.rush = 0.1
				if error < 2: m.show_page("blue", {"code": ERRORS[error]})
				else: m.show_page("desk", {"crash": ERRORS[2]})
			"black": g.sfx.play("no", 40, 0.5); m.show_page("nosignal"); g.rush = 1.0
		_report(false); _failed()

	func _finished() -> void:
		s = f.verdict(result); g.rush = 0.15; if aside: _flip()
		_report(s.is_empty()); m.show_page("score", result); g.sfx.play("start")
		if s.is_empty():
			state = "score"; say("Nothing is broken, but these parts are at their limit: they get so hot that they slow down a little. A stronger cooler or more fans would help." if result.slowed else "It finished, and heat and speed are what these parts should reach. This PC is fine." if fast else "It finished. The memory still runs at its slow speed, which costs a few points. The BIOS can change that."); g.buttons()
		else: _failed()

	func _failed() -> void:
		state = "failed"; say(s.see)
		if s.stage < 3: g.sfx.play("no", 40, 0.5)
		if s.stage == 1: _view(g.build.view(Vector3(3.6, 20, -8), 0.3, 0.2, 52))
		g.buttons()

	## The benchmark ran to its end, so the PC can be used, only not as it should be.
	func _finished_run() -> bool: return m.display.mode == "score"

	func _flip() -> void:
		aside = not aside
		if aside: _view(g.whole() if closed else _whole())
		else: _to_monitor()
		g.buttons()

	func names() -> Array:
		match state:
			"bios": return ["Save and exit" if fast else "Turn on " + Faults.profile(), "Switch off and look inside"]
			"desk": return ["Run the benchmark", "Shut down" if closed else "Shut down and finish"]
			"bench": return ["Look at the screen" if aside else LOOK_AT_PC, "Stop the benchmark"]
			"score": return ["Shut down" if closed else "Shut down and finish", "Back to the desktop"]
			"failed": return ["Switch off and look inside", "What does that mean?" if not helped else "Leave it like that" if _finished_run() else ""]
			"look": return ["Try to start it again", "Replace a part"]
			"close": return ["Fix this", "This looks right"]
		return ["", ""]

	## Further buttons: [name, words, what it does].
	func more() -> Array:
		if state == "desk": return [["Inside", "Switch off and look inside", func(): s = {"stage": 3}; look()]]
		if state == "look" and s.get("stage", 0) == 3 and Parts.disk() != "none": return [["Behind", "Look at the front again" if behind else "Look behind the board", func(): behind = not behind; look("The cable side. Tap a place to have a closer look." if behind else "Tap a place to have a closer look.")]]
		return []

	func _in_sight() -> Array: return f.places(s.stage).filter(func(q): return (q in ["diskpower", "diskdata"]) == behind)

	func pressed(which: int) -> void:
		match state:
			"bios":
				if which == 1: s = {"stage": 3}; look()
				elif fast: g.sfx.play("click", 15, 0.5); _load()
				else: _profile()
			"desk":
				if which == 0: _start_bench()
				else: _leave()
			"bench":
				if which == 0: _flip()
				else: m.display.flaw = minf(m.display.flaw, 0.1); g.rush = 0.0; if aside: _flip()
				if which == 1: _desk("Stopped. Nothing is proven until it runs to the end.")
			"score":
				if which == 0: _leave()
				else: g.rush = 0.0; _desk("Look around, or shut it down.")
			"failed":
				if which == 1 and helped: _leave()
				elif which == 1: helped = true; say(s.means); g.helped("First start: asked what the fault means."); g.buttons()
				else: look()
			"look":
				if which == 0: _ready_to_start("Press the power button on top of the case.")
				elif g.get("job") and g.has_method("replace_part"): g.call("replace_part")
				else: _which_part()
			"close":
				if (which == 0) == f.wrong_at(place):
					if which == 0: todo = f.cure(place); state = "fix"; g.buttons(); _next_fix()
					else: looks += 1; look("That one is fine. What else could it be?")
				elif which == 0: looks += 1; g.refuse("Nothing to fix here, it’s how it should be. Go back and look somewhere else."); g.miss("First start: tried to fix something that was fine.")
				else: g.refuse("Look again. " + f.check_text(place))

	func _leave() -> void:
		for q in f.leftovers(): g.miss("Shut the PC down with a fault still in it.")
		m.off(); g.sfx.play("click", 15, 0.5); finish()

	## A finished PC has to be opened first, so the scene goes back to the step before the panels went on.
	func look(text := "It’s switched off, at the power supply too. Tap a place to have a closer look.") -> void:
		if closed: g.open_up(s); return
		state = "look"; s = s if not s.is_empty() else f.symptom(); g.power_to(0.0, 0.4); m.off(); m.display.flaw = 0.0; g.rush = 0.0; _dark(); f.standby.visible = false; _view(g.build.view(Vector3(0, 17, -10), PI - 0.2, 0.12, 118) if behind else g.build.view(Vector3(3, 20, 0), 0.30, 0.16, 122)); say(text); g.buttons()

	## A shop keeps known good parts to test with. A wrong guess costs a look, never money.
	func _which_part() -> void:
		var v := Screens._sheet(g); g.see(false); g._label(v, 64, 700, Screens.PALE).text = "Which part is bad?"
		g._label(v, 38, 500, Color("b9c7cc")).text = "You swap in a spare that surely works and see if the fault goes away. Look at the plugs first, they’re the usual cause."
		var list := Screens._scroll(v)
		for r in KINDS:
			if r == "disk" and Parts.disk() == "none" or r == "roof" and Parts.of("roof").n == 0: continue
			Catalog.head(g, Screens._card(g, list, r, false, func(): _swap(r)), r, Parts.pick[r], Parts.TITLES[r], "", Screens.PALE, 110)
		Screens._button(g, v, "Back", "Back", false, func(): g.see(true); g.close_page())

	func _swap(role: String) -> void:
		g.see(true); g.close_page()
		if not f.broken.has(role): looks += 1; g.miss("First start: swapped a part that was fine."); g.sfx.play("no", 60, 0.6); say("You try a spare. Nothing changes, so your own %s goes back in. It was fine." % (Parts.TITLES.get(role, "drive") as String).to_lower()); return
		f.bench = null; last_end = ""; g.swap(role)
		if not f.broken.has(role) and g.act == self and state == "look": _ready_to_start("That was it. The new part is in. Press the power button.")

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
		elif place == "cooler":
			f.made.erase("film")
			if f.broken.get("cooler") == "dry": f.broken.erase("cooler")
		f.bench = null; last_end = ""; g._save(); f.still()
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
		elif state in ["bios", "desk"]: _click(m.hit(at))
		elif state == "look":
			var best := 150.0; var id := ""
			for q in _in_sight():
				var d := at.distance_to(on_screen(_spot(q)))
				if d < best: best = d; id = q
			if id == "": g.nudge(); return
			place = id; state = "close"; g.sfx.play("pick", 8, 0.3); _view(f.looks.get(id, f.homes[id][2])); say(f.check_text(id)); g.buttons()

	## A tap on something the monitor shows.
	func _click(what: String) -> void:
		if what == "" or what == "stay": return
		g.sfx.play("tick", 10, 0.4)
		match what:
			"profile": _profile()
			"exit": _load()
			"bench": _start_bench()
			"about", "temps": m.display.open = what
			"shut": m.display.open = ""

	func marks(h: Hints) -> void:
		if state == "fix":
			if not todo[0][0].done: todo[0][0].marks(h)
		elif state == "ready": h.dots.append(on_screen(g.pc.global_transform * button))
		elif state == "close" and place != "cooler": h.dots.append(on_screen(_spot(place)))
		elif state == "look":
			for q in _in_sight(): h.dots.append(on_screen(_spot(q)))
