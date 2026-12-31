class_name Hints
extends Control
## Draws on top of the 3D picture: a ring on what to grab, a ring on where it goes, marks on screws, and a ring that bursts when something clicks in.

var grab := Vector2.INF ## take hold here
var goal := Vector2.INF ## and bring it here
var locked := false ## it is over the right place, let go
var push_from := Vector2.INF
var push_to := Vector2.INF
var pushed := -1.0 ## how far along a pull is
var turn := Vector2.INF ## tap this to turn it
var dots: Array[Vector2] = [] ## smaller marks: screws and spots still to do
var dial := Vector2.INF ## turning meter around a screw
var dial_t := 0.0
var level := -1.0 ## how much paste
var level_ok := Vector2.ZERO
var pops: Array = [] ## [where, how old, how big]
var wake := 0.0 ## a tap that missed makes the rings stand out for a moment
var _t := 0.0

const CORAL := Color("ff7a4f")
const INK := Color("f3efe6")
const OK := Color("7fd6a8")


func _process(dt: float) -> void:
	_t += dt; wake = maxf(wake - dt * 1.6, 0.0)
	for q in pops: q[1] += dt * 2.6
	pops = pops.filter(func(q): return q[1] < 1.0)
	queue_redraw()


func clear() -> void:
	grab = Vector2.INF; goal = Vector2.INF; locked = false; pushed = -1.0; turn = Vector2.INF; dots.clear(); dial = Vector2.INF; level = -1.0


func _draw() -> void:
	var w := 0.5 + 0.5 * sin(_t * 4.2)
	for q in pops:
		var e: float = 1.0 - pow(1.0 - q[1], 3.0)
		draw_arc(q[0], (30 + 120 * e) * q[2], 0, TAU, 36, Color(INK, (1.0 - q[1]) * 0.9), 10 * (1.0 - q[1]) + 1, true)
	for d in dots: draw_arc(d, 26 + w * 6 + wake * 18, 0, TAU, 24, Color(CORAL, 0.6 + 0.4 * w), 5, true)
	if dial != Vector2.INF:
		draw_arc(dial, 60, 0, TAU, 40, Color(INK, 0.3), 11, true)
		if dial_t > 0.01: draw_arc(dial, 60, -PI / 2, -PI / 2 + TAU * dial_t, 40, CORAL, 11, true)
	if level >= 0.0:
		var x := size.x - 96; var y := size.y * 0.56; var h := 460.0
		draw_line(Vector2(x, y), Vector2(x, y - h), Color(INK, 0.25), 22, true)
		draw_line(Vector2(x, y - h * level_ok.x), Vector2(x, y - h * level_ok.y), Color("7fd6a8"), 22, true)
		draw_circle(Vector2(x, y - h * minf(level, 1.0)), 24, INK, true, -1, true)
	if turn != Vector2.INF: # an arrow that goes round
		var a := _t * 1.6; draw_arc(turn, 118, a, a + 4.6, 40, Color(INK, 0.85), 8, true)
		var e := turn + Vector2.from_angle(a + 4.6) * 118; var u := Vector2.from_angle(a + 4.6 + PI / 2); var s := Vector2(-u.y, u.x)
		draw_colored_polygon(PackedVector2Array([e + u * 34, e + s * 24, e - s * 24]), Color(INK, 0.95))
	if grab != Vector2.INF and goal != Vector2.INF: # dots that run from the part to its place
		var d := goal - grab
		if d.length() > 190:
			var u := d.normalized(); var steps := int((d.length() - 150) / 30)
			for i in steps:
				var k := fposmod(float(i) / steps - _t * 0.5, 1.0); draw_circle(grab + u * (84 + 30 * i), 5.0, Color(INK, 0.15 + 0.65 * k * k))
	if grab != Vector2.INF: draw_arc(grab, 66 + w * 12 + wake * 34, 0, TAU, 40, Color(CORAL, 1.0 - w * 0.35), 7, true)
	if goal != Vector2.INF:
		if locked: draw_circle(goal, 74, Color(OK, 0.22), true, -1, true); draw_arc(goal, 74, 0, TAU, 40, OK, 9, true)
		else: draw_arc(goal, 46 + w * 6 + wake * 20, 0, TAU, 40, Color(INK, 0.55 + 0.4 * w), 6, true)
	if pushed >= 0.0 and push_from != Vector2.INF: # which way to pull, and how far along it is
		var u := (push_to - push_from).normalized(); var s := Vector2(-u.y, u.x); var o := push_from + s * 130
		if o.x > size.x - 60 or o.x < 60: o = push_from - s * 130
		draw_line(o, o + u * 230, Color(INK, 0.25), 13, true); draw_line(o, o + u * 230 * pushed, CORAL, 13, true)
		var e := o + u * 270; draw_colored_polygon(PackedVector2Array([e, e - u * 34 + s * 22, e - u * 34 - s * 22]), Color(CORAL, 0.6 + 0.4 * w))
