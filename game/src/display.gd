class_name Display
extends Control
## Everything the monitor can show, drawn on a picture of 960 by 540. Each page is one function: _bios, _desk, _bench and so on.
## The numbers come from Perf; this file only draws them.

const LENGTH := 30.0 ## seconds a whole benchmark takes here. A real one takes many minutes
const INK := Color("eef3f5")
const DIM := Color("8fa3ad")
const BLUE := Color("8fd8ff")
const HOT := Color("ff8f6b")
const GOOD := Color("8ff0b8")
const EMBER := Color("ff7a4f")

var mode := "off"
var t := 0.0 ## seconds on this page
var d := {}
var hots: Array = [] ## [where, what]: what can be tapped
var open := "" ## a window on the desktop
var flaw := 0.0 ## how broken the picture is, 0 to 1
var scene := ColorRect.new()
var run := 0.0 ## seconds into the benchmark
var trace: Array = [] ## [processor heat, card heat, frames] over the run
var now := {}
var mouse := Vector2(560, 330)
var _goal := Vector2(560, 330)
var _next := 0.0
var _mono: Font
var _fonts := {}


func _ready() -> void:
	size = Vector2(960, 540); scene.size = size; scene.show_behind_parent = true; scene.visible = false
	var m := ShaderMaterial.new(); m.shader = preload("res://shaders/ember.gdshader"); m.set_shader_parameter("grain", preload("res://assets/grain.png")); scene.material = m; add_child(scene)
	var s := SystemFont.new(); s.font_names = PackedStringArray(["monospace", "Droid Sans Mono", "DejaVu Sans Mono", "Courier New"]); _mono = s


func go(to: String, data := {}) -> void:
	if to == "bench": run = 0.0; trace.clear(); now = moment(data, 0.0)
	mode = to; t = 0.0; d = data; open = ""; hots.clear(); scene.visible = to == "bench"; _next = 0.0; queue_redraw()


## Moves on. True when the picture has to be drawn again.
func tick(dt: float) -> bool:
	t += dt; mouse = mouse.lerp(_goal, 1.0 - exp(-dt * 12.0)); _next -= dt
	if mode == "bench":
		run += dt; now = moment(d, run)
		if trace.size() < int(run * 4.0): trace.append([now.cpu_c, now.gpu_c, now.fps])
	if _next > 0.0: return false
	# a PC that manages 9 pictures a second really shows 9 here
	_next = {"bench": 1.0 / clampf(now.get("fps", 60.0), 2.0, 60.0), "off": 1.0, "sleep": 1.0, "nosignal": 0.05, "score": 0.03 if t < 1.6 else 0.5, "desk": 0.03 if mouse.distance_to(_goal) > 1.0 else 0.3, "bios": 0.03 if mouse.distance_to(_goal) > 1.0 else 0.5}.get(mode, 0.04)
	if mode == "bench": (scene.material as ShaderMaterial).set_shader_parameter("t", run); (scene.material as ShaderMaterial).set_shader_parameter("scene", 0 if run < LENGTH / 2 else 1)
	return true


func light() -> float: return 0.0 if mode in ["off", "sleep"] else 1.0
## The colour the screen throws on the bench.
func tint() -> Color: return {"bench": Color(0.42, 0.20, 0.09), "blue": Color(0.05, 0.14, 0.38), "desk": Color(0.12, 0.17, 0.24), "bios": Color(0.05, 0.09, 0.13), "score": Color(0.10, 0.08, 0.08), "post": Color(0.05, 0.06, 0.07)}.get(mode, Color(0.03, 0.035, 0.04))

func hit(at: Vector2) -> String:
	_goal = at; _next = 0.0
	for i in range(hots.size() - 1, -1, -1):
		if (hots[i][0] as Rect2).grow(10).has_point(at): return hots[i][1]
	return ""


# ---------- the benchmark, moment by moment ----------
## Fills in what lies between the start and the figures Perf gives for full load.
static func moment(o: Dictionary, at: float) -> Dictionary:
	var idle: float = o.get("idle_c", 40); var top: float = o.get("cpu_c", 80); var stop: String = o.get("stop", ""); var ends: float = o.get("stop_at", 0.0)
	var cpu := idle + (top - idle) * (1.0 - exp(-at / 4.0))
	if stop == "heat": cpu = idle + (115.0 - idle) * minf(pow(at / ends, 0.42), 1.0)
	var gpu := 33.0 + (float(o.get("gpu_c", 65)) - 33.0) * (1.0 - exp(-at / 5.0))
	var full: float = o.get("healthy_fps", o.get("fps", 60)); var end: float = o.get("fps", 60); var fps := lerpf(full, end, clampf((maxf(cpu, gpu + 8.0) - 88.0) / 8.0, 0.0, 1.0)) if o.get("slowed", false) and not o.get("igpu", false) else end
	if stop == "heat": fps = full * lerpf(1.0, 0.16, clampf((cpu - 94.0) / 16.0, 0.0, 1.0))
	fps *= 1.0 + 0.08 * sin(at * 1.7) + 0.04 * sin(at * 4.3 + 1.0)
	if stop == "black" and at > ends - 3.0: fps *= 0.35
	return {"cpu_c": cpu, "gpu_c": gpu, "fps": maxf(fps, 1.0), "watts": float(o.get("watts", 300)) * minf(0.5 + at * 0.07, 1.0), "cpu_load": 0.74 + 0.12 * sin(at * 0.9), "gpu_load": 0.05 if o.get("igpu", false) else 0.98, "slow": cpu > 94.0}


# ---------- drawing ----------
func _font(weight: int) -> Font:
	if not _fonts.has(weight): _fonts[weight] = Models.type(weight)
	return _fonts[weight]

func say(s: String, x: float, y: float, big: int, c := INK, weight := 500, align := HORIZONTAL_ALIGNMENT_LEFT, wide := -1.0) -> void:
	draw_string(_font(weight), Vector2(x, y), s, align, wide, big, c)

func say_box(s: String, x: float, y: float, wide: float, big: int, c := INK, weight := 500) -> void:
	draw_multiline_string(_font(weight), Vector2(x, y), s, HORIZONTAL_ALIGNMENT_LEFT, wide, big, -1, c)

func typed(s: String, x: float, y: float, big := 24, c := Color("c9d2d6")) -> void: draw_string(_mono, Vector2(x, y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, big, c)

func panel(r: Rect2, c: Color, round := 10, edge := Color.TRANSPARENT) -> void:
	var s := StyleBoxFlat.new(); s.bg_color = c; s.set_corner_radius_all(round)
	if edge.a > 0.0: s.border_color = edge; s.set_border_width_all(2)
	draw_style_box(s, r)

func button(r: Rect2, words: String, id: String, strong := false) -> void:
	panel(r, EMBER if strong else Color(0.16, 0.25, 0.32), 8, Color(0, 0, 0, 0) if strong else Color(0.35, 0.5, 0.6)); hots.append([r, id])
	say(words, r.position.x, r.position.y + r.size.y / 2 + 9, 26, Color("1a1412") if strong else INK, 700, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)

func fill(c: Color) -> void: draw_rect(Rect2(0, 0, 960, 540), c)

func spinner(x: float, y: float, r: float) -> void:
	for i in 6: var a := t * 4.5 - i * 0.42 + sin(t * 2.2 - i * 0.25) * 0.7; draw_circle(Vector2(x + cos(a) * r, y + sin(a) * r), 4.0, Color(1, 1, 1, 1.0 - i * 0.13))

func pointer() -> void:
	var p := PackedVector2Array([Vector2(0, 0), Vector2(0, 25), Vector2(6, 19.5), Vector2(10.5, 29), Vector2(14.5, 27), Vector2(10.3, 18), Vector2(18, 17.5)]); var q := Transform2D(0, mouse) * p
	draw_colored_polygon(q, Color.WHITE); q.append(q[0]); draw_polyline(q, Color.BLACK, 1.6, true)


func _draw() -> void:
	hots.clear()
	if mode != "bench": fill(Color.BLACK)
	call("_" + mode)
	if flaw > 0.0 and not mode in ["off", "sleep", "nosignal"]: _broken()


func _off() -> void: pass
func _sleep() -> void: pass


func _nosignal() -> void:
	if t > 6.5: go("sleep"); return
	var x := 330.0 + sin(t * 0.9) * 150.0; var y := 210.0 + sin(t * 0.67 + 1.0) * 90.0
	panel(Rect2(x, y, 300, 118), Color("1d3f63"), 4, Color("7fb4e0")); say("DisplayPort", x, y + 44, 26, Color("bcd8ee"), 500, HORIZONTAL_ALIGNMENT_CENTER, 300); say("No signal", x, y + 86, 38, INK, 700, HORIZONTAL_ALIGNMENT_CENTER, 300)


## The board's own picture while it starts.
func _post() -> void:
	var n: Array = Models.name_of("board"); fill(Color("07090b"))
	draw_colored_polygon(PackedVector2Array([Vector2(330, 92), Vector2(630, 92), Vector2(600, 100), Vector2(360, 100)]), EMBER)
	say(n[0], 0, 226, 118, INK, 700, HORIZONTAL_ALIGNMENT_CENTER, 960); say(n[1], 0, 290, 44, BLUE, 500, HORIZONTAL_ALIGNMENT_CENTER, 960)
	if t > 0.7: spinner(480, 380, 22)
	say("Press DEL to open the setup", 0, 500, 26, DIM, 500, HORIZONTAL_ALIGNMENT_CENTER, 960)


## Plain letters: what the board says when a check at the start went wrong.
func _warn() -> void:
	typed(Models.full("board") + "  UEFI", 40, 56); typed("CPU: " + Models.full("cpu"), 40, 96); typed("Memory: %d MB  OK" % (int(Parts.of("ram").get("gb", 32)) * 1024), 40, 130)
	var y := 196.0
	for q in d.get("lines", []): typed(q, 40, y, 27, Color("ffd27a")); y += 40.0
	if fmod(t, 1.0) < 0.6: typed("Press F1 to run SETUP", 40, y + 50, 27, INK)


func _nodrive() -> void:
	typed("No bootable device found.", 40, 80, 30); typed("Insert a start-up disk and press any key", 40, 124, 27)
	if fmod(t, 1.0) < 0.6: draw_rect(Rect2(40, 146, 16, 26), Color("c9d2d6"))


## d.rows: [name, value, bad], d.heat, d.fan, d.fans, d.fast, d.profile, d.slow, d.speed
func _bios() -> void:
	fill(Color("0a141c")); draw_rect(Rect2(0, 0, 960, 58), Color("132430")); draw_rect(Rect2(0, 56, 960, 3), EMBER)
	say(Models.full("board"), 24, 40, 30, INK, 700); say("UEFI setup", 24 + _font(700).get_string_size(Models.full("board"), 0, -1, 30).x + 18, 40, 24, DIM); say(Time.get_time_string_from_system().left(5), 836, 40, 30, BLUE, 600, HORIZONTAL_ALIGNMENT_RIGHT, 100)
	panel(Rect2(20, 74, 560, 250), Color("101f2a")); var y := 114.0; var step := minf(47.0, 196.0 / maxf(d.get("rows", []).size() - 1.0, 1.0))
	for r in d.get("rows", []):
		say(r[0], 40, y, 25, DIM); say(r[1], 178, y, 26, HOT if r[2] else INK, 600, HORIZONTAL_ALIGNMENT_LEFT, 392); y += step
	# heat and fans, which change while you look
	panel(Rect2(596, 74, 344, 250), Color("101f2a")); say("Processor", 616, 108, 24, DIM); var bad: bool = d.get("hot", false)
	var heat: float = d.get("heat", 40.0) + (minf(t * 0.6, 14.0) if bad else sin(t) * 0.6)
	say("%d °C" % roundi(heat), 616, 172, 66, HOT if bad else GOOD, 700)
	if bad: say("and rising", 800, 168, 25, HOT, 600)
	say("Cooler fan", 616, 214, 24, DIM); say("%d rpm" % (0 if d.get("fan", 0) == 0 else d.fan + int(sin(t * 3.0) * 6)), 760, 214, 26, HOT if d.get("fan_bad", false) else INK, 600, HORIZONTAL_ALIGNMENT_RIGHT, 160)
	say("Case fans", 616, 254, 24, DIM); say(d.get("fans", ""), 740, 254, 26, HOT if d.get("fans_bad", false) else INK, 600, HORIZONTAL_ALIGNMENT_RIGHT, 180)
	say("In the case", 616, 294, 24, DIM); say("%d °C" % d.get("inside", 29), 760, 294, 26, HOT if d.get("inside_bad", false) else INK, 600, HORIZONTAL_ALIGNMENT_RIGHT, 160)
	# the memory's profile
	var fast: bool = d.get("fast", false); panel(Rect2(20, 340, 920, 100), Color("14301f") if fast else Color("33251a"), 10, GOOD if fast else Color("ffb27a"))
	say("Memory speed", 44, 380, 25, DIM); say("%d MT/s" % (d.get("speed", 0) if fast else d.get("slow", 0)), 44, 420, 38, GOOD if fast else Color("ffb27a"), 700)
	say(d.get("profile", "XMP"), 560, 401, 32, INK, 700, HORIZONTAL_ALIGNMENT_RIGHT, 200); var sw := Rect2(790, 364, 118, 54); panel(sw, GOOD if fast else Color("4a555b"), 27); draw_circle(Vector2(881 if fast else 817, 391), 21, Color.WHITE); hots.append([Rect2(560, 344, 380, 92), "profile"])
	say("Off: slower than the box says" if not fast else "On: the speed you paid for", 250, 401, 24, INK if fast else Color("ffb27a"), 500, HORIZONTAL_ALIGNMENT_LEFT, 330)
	button(Rect2(640, 462, 300, 58), "Save and exit", "exit", fast); say("Saves, then starts the PC again", 24, 499, 24, DIM); pointer()


func _load() -> void:
	var n: Array = Models.name_of("os"); _logo(Vector2(480, 190), 66.0); say(n[1], 0, 330, 44, INK, 600, HORIZONTAL_ALIGNMENT_CENTER, 960); spinner(480, 408, 24)
	if d.get("first", false) and t > 1.2: say("Setting up from the USB stick: %d %%" % mini(int((t - 1.2) * 38.0), 100), 0, 490, 26, DIM, 500, HORIZONTAL_ALIGNMENT_CENTER, 960)
	elif d.get("slow", false) and t > 3.0: say("Checking the drive for errors…", 0, 490, 26, DIM, 500, HORIZONTAL_ALIGNMENT_CENTER, 960)


## A little house with a round door: the made-up system's sign.
func _logo(c: Vector2, r: float) -> void:
	draw_colored_polygon(PackedVector2Array([c + Vector2(-r, -r * 0.1), c + Vector2(0, -r), c + Vector2(r, -r * 0.1), c + Vector2(r, r * 0.8), c + Vector2(-r, r * 0.8)]), BLUE)
	draw_circle(c + Vector2(0, r * 0.28), r * 0.34, Color("07121a")); draw_rect(Rect2(c.x - r * 0.34, c.y + r * 0.28, r * 0.68, r * 0.53), Color("07121a"))


func _desk() -> void:
	var top := Color("16324a"); var low := Color("d9784f")
	for i in 6: # smooth from dark above to warm below
		var c := top.lerp(low, pow(i / 6.0, 1.7)); var e := top.lerp(low, pow((i + 1) / 6.0, 1.7)); draw_polygon(PackedVector2Array([Vector2(0, i * 90), Vector2(960, i * 90), Vector2(960, i * 90 + 90), Vector2(0, i * 90 + 90)]), PackedColorArray([c, c, e, e]))
	draw_circle(Vector2(700, 430), 96, Color("ffd9a8")); draw_circle(Vector2(560, 860), 480, Color("52364a")); draw_circle(Vector2(180, 900), 500, Color("33283c")); draw_circle(Vector2(900, 930), 480, Color("241f30"))
	var icons := [["bench", Models.name_of("bench")[1]], ["temps", "Heat and fans"], ["about", "This PC"]]
	for i in 3:
		var r := Rect2(28, 22 + i * 152, 150, 138); hots.append([r, icons[i][0]]); panel(Rect2(r.position + Vector2(33, 6), Vector2(84, 84)), [EMBER, Color("2f6f9a"), Color("3b4a57")][i], 18); var c := r.position + Vector2(75, 48)
		match i:
			0: draw_colored_polygon(PackedVector2Array([c + Vector2(0, -30), c + Vector2(22, 4), c + Vector2(15, 26), c + Vector2(-15, 26), c + Vector2(-22, 4)]), Color("ffe2c4")); draw_circle(c + Vector2(0, 14), 9, EMBER)
			1: draw_rect(Rect2(c.x - 5, c.y - 28, 10, 40), INK); draw_circle(c + Vector2(0, 18), 12, INK); draw_rect(Rect2(c.x - 2, c.y - 10, 4, 24), HOT); draw_circle(c + Vector2(0, 18), 7, HOT)
			2: panel(Rect2(c.x - 28, c.y - 22, 56, 36), INK, 4); panel(Rect2(c.x - 24, c.y - 18, 48, 28), Color("2f6f9a"), 2); draw_rect(Rect2(c.x - 14, c.y + 20, 28, 5), INK)
		say(icons[i][1], r.position.x - 20, r.position.y + 122, 25, Color.WHITE, 600, HORIZONTAL_ALIGNMENT_CENTER, 190)
	if d.get("disk", "") != "": # the second drive, when the PC can see it
		panel(Rect2(213, 28, 84, 84), Color("6b5a3e"), 18); panel(Rect2(229, 48, 52, 44), INK, 6); draw_rect(Rect2(229, 78, 52, 3), Color("6b5a3e")); draw_circle(Vector2(271, 86), 3.5, GOOD); say(d.disk, 160, 144, 25, Color.WHITE, 600, HORIZONTAL_ALIGNMENT_CENTER, 190)
	draw_rect(Rect2(0, 488, 960, 52), Color(0.05, 0.08, 0.11, 0.92)); _logo(Vector2(480, 514), 17.0); say(Time.get_time_string_from_system().left(5), 836, 523, 26, INK, 600, HORIZONTAL_ALIGNMENT_RIGHT, 100)
	if d.get("warn", "") != "": panel(Rect2(560, 372, 384, 104), Color("2a1d1a"), 10, HOT); say("Drive is failing", 580, 408, 26, HOT, 700); say("Copy your files off it now.", 580, 446, 24, INK)
	if d.has("crash"):
		panel(Rect2(230, 150, 640, 210), Color("eef1f3"), 10); draw_rect(Rect2(230, 160, 640, 44), Color("d5dbe0")); say(Models.name_of("bench")[1], 254, 192, 26, Color("26313a"), 700)
		draw_circle(Vector2(284, 268), 26, Color("d23b2b")); draw_line(Vector2(274, 258), Vector2(294, 278), Color.WHITE, 5, true); draw_line(Vector2(294, 258), Vector2(274, 278), Color.WHITE, 5, true)
		say("The program stopped working.", 334, 262, 29, Color("26313a"), 600); say("Memory could not be read. " + str(d.crash), 334, 302, 25, Color("4b5a65"))
	if open != "": _window()
	pointer()


func _window() -> void:
	var r := Rect2(212, 26, 716, 440); panel(r, Color("101a21"), 12, Color("3a4c58")); draw_rect(Rect2(214, 28, 712, 52), Color("1a2831")); say("This PC" if open == "about" else "Heat and fans", 236, 64, 28, INK, 700)
	var x := Rect2(862, 30, 60, 48); hots.append([Rect2(212, 26, 716, 440), "stay"]); hots.append([x, "shut"]); draw_line(Vector2(880, 42), Vector2(904, 66), INK, 3, true); draw_line(Vector2(904, 42), Vector2(880, 66), INK, 3, true)
	var y := 124.0; var step := minf(50.0, 322.0 / maxf(d.get(open, []).size() - 1.0, 1.0))
	for q in d.get(open, []): say(q[0], 240, y, 26, DIM); say(q[1], 420, y, 27, HOT if q.size() > 2 and q[2] else INK, 600, HORIZONTAL_ALIGNMENT_LEFT, 490); y += step


func _bench() -> void:
	if now.is_empty(): return
	var c: float = now.cpu_c; var v: float = now.gpu_c; panel(Rect2(14, 14, 392, 158), Color(0.02, 0.03, 0.04, 0.72), 8)
	var rows := [["GPU", "%d °C" % v, "%d %%" % roundi(now.gpu_load * 100), v > 88.0], ["CPU", "%d °C" % c, "%d %%" % roundi(now.cpu_load * 100), c > 94.0], ["Power", "%d W" % now.watts, "", false]]
	for i in 3: say(rows[i][0], 32, 52 + i * 46, 30, EMBER, 700); say(rows[i][1], 140, 52 + i * 46, 32, HOT if rows[i][3] else INK, 700, HORIZONTAL_ALIGNMENT_LEFT, 150); say(rows[i][2], 290, 52 + i * 46, 30, INK, 600, HORIZONTAL_ALIGNMENT_RIGHT, 96)
	panel(Rect2(742, 14, 204, 104), Color(0.02, 0.03, 0.04, 0.72), 8); say("%d" % roundi(now.fps), 742, 86, 76, GOOD if now.fps >= 60 else Color("ffcf7a") if now.fps >= 30 else HOT, 700, HORIZONTAL_ALIGNMENT_CENTER, 130); say("fps", 872, 86, 28, DIM, 600)
	if now.slow: panel(Rect2(14, 182, 392, 46), Color(0.35, 0.10, 0.05, 0.85), 8); say("CPU slowing down: too hot", 32, 214, 27, Color("ffd9c8"), 700)
	draw_rect(Rect2(0, 526, 960, 14), Color(0, 0, 0, 0.5)); draw_rect(Rect2(0, 526, 960 * clampf(run / LENGTH, 0.0, 1.0), 14), EMBER)
	say(Models.name_of("bench")[1] + ("   Ember lake" if run < LENGTH / 2 else "   Inside the kiln"), 16, 510, 26, Color(1, 1, 1, 0.8), 600)


## d: Perf's figures and healthy_score.
func _score() -> void:
	fill(Color("0d1317")); draw_rect(Rect2(0, 0, 960, 6), EMBER); var k := 1.0 - pow(1.0 - clampf(t / 1.4, 0.0, 1.0), 3.0); var full: int = d.get("healthy_score", d.score)
	var low: bool = d.score < full * 0.93; say(Models.name_of("bench")[1] + " result", 32, 52, 28, DIM, 600); say("%d" % roundi(d.score * k), 28, 158, 118, HOT if low else INK, 700)
	say("Same parts, all in order: %d" % full, 32, 200, 26, HOT if low else GOOD, 600)
	var y := 60.0
	for q in [["Graphics", str(d.gpu_score), false], ["Processor", str(d.cpu_score), false], ["Average", "%d fps" % d.fps, d.fps < 30], ["Hottest", "CPU %d °C, GPU %d °C" % [d.cpu_c, d.gpu_c], d.get("slowed", false)]]:
		say(q[0], 540, y, 26, DIM); say(q[1], 666, y, 27, HOT if q[2] else INK, 600, HORIZONTAL_ALIGNMENT_LEFT, 290); y += 47.0
	_graph(Rect2(32, 250, 896, 214)); say("Heat over time", 32, 238, 24, DIM); say("Processor", 560, 238, 24, EMBER, 600); say("Graphics card", 720, 238, 24, BLUE, 600)
	if d.get("slowed", false): say("Too hot: parts slowed themselves down", 32, 508, 27, HOT, 700)
	elif d.get("igpu", false): say("The graphics card did nothing", 32, 508, 27, HOT, 700)
	else: say("Steady, with room to spare" if d.cpu_c < 88 else "Warm, but within limits", 32, 508, 27, GOOD, 700)


func _graph(r: Rect2) -> void:
	panel(r, Color("121c22"), 8); var up := func(c: float) -> float: return r.end.y - (c - 20.0) / 100.0 * r.size.y
	for c in [40, 60, 80]: draw_line(Vector2(r.position.x, up.call(c)), Vector2(r.end.x, up.call(c)), Color(1, 1, 1, 0.07), 1.0); say("%d°" % c, r.end.x - 52, up.call(c) - 4, 22, Color(1, 1, 1, 0.4))
	draw_dashed_line(Vector2(r.position.x, up.call(95)), Vector2(r.end.x, up.call(95)), Color(HOT, 0.8), 2.0, 10.0); say("limit 95°", r.position.x + 12, up.call(95) - 6, 22, HOT)
	if trace.size() < 3: return
	for w in [1, 0]:
		var p := PackedVector2Array()
		for i in trace.size(): p.append(Vector2(r.position.x + (r.size.x - 60) * i / (trace.size() - 1.0), clampf(up.call(trace[i][w]), r.position.y, r.end.y)))
		draw_polyline(p, [EMBER, BLUE][w], 4.0, true)


func _blue() -> void:
	fill(Color("1456a8")); say("Something went wrong", 70, 150, 64, Color.WHITE, 700)
	say_box("Your PC ran into a problem it can’t recover from. It is collecting details and has to start again.", 70, 214, 800, 30, Color("dcebff"))
	say("%d %% done" % mini(int(t * 23.0), 100), 70, 340, 34, Color.WHITE, 600); say("Stop code:", 70, 440, 28, Color("b9d4f5")); typed(d.get("code", ""), 230, 440, 30, Color.WHITE)


## Coloured blocks and torn strips, from a card whose memory is failing. They stay put for a moment, then jump.
func _broken() -> void:
	var rnd := RandomNumberGenerator.new(); rnd.seed = 7 + int(t * 7.0 if flaw > 0.5 else t * 1.5) * 131
	var tint := [Color(1, 0, 0.8), Color(0, 1, 0.3), Color(0.1, 0.9, 1), Color(1, 0.9, 0), Color.BLACK, Color.WHITE]
	for i in int(10 + flaw * 80):
		var x := rnd.randi_range(0, 59) * 16; var y := rnd.randi_range(0, 33) * 16; var c: Color = tint[rnd.randi() % 6]
		if rnd.randf() < 0.5: # a checked block
			for q in 8: draw_rect(Rect2(x + (q % 4) * 8, y + (q >> 2) * 16 + (q % 2) * 8, 8, 8), Color(c, 0.9))
		else: draw_rect(Rect2(x, y, 16 * rnd.randi_range(1, 5), 4 if rnd.randf() < 0.6 else 16), Color(c, 0.8))
	if flaw > 0.5:
		for i in 6: draw_rect(Rect2(rnd.randi_range(0, 900), 0, 3, 540), Color(tint[rnd.randi() % 4], 0.6))
