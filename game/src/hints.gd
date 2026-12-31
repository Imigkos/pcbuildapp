class_name Hints
extends Control
## Draws on top of the 3D picture: a ring on what to grab, a ring on where it goes, and the push meter.

var grab := Vector2.INF
var goal := Vector2.INF
var push_from := Vector2.INF
var push_to := Vector2.INF
var pushed := -1.0
var dots: Array[Vector2] = [] ## smaller marks: screws and spots still to do
var dial := Vector2.INF ## turning meter around a screw
var dial_t := 0.0
var level := -1.0 ## how much paste
var level_ok := Vector2.ZERO
var _t := 0.0

const CORAL := Color("ff7a4f")
const INK := Color("f3efe6")


func _process(dt: float) -> void:
	_t += dt
	queue_redraw()


func clear() -> void:
	grab = Vector2.INF; goal = Vector2.INF; pushed = -1.0; dots.clear(); dial = Vector2.INF; level = -1.0


func _draw() -> void:
	var w := 0.5 + 0.5 * sin(_t * 3.4)
	for d in dots:
		draw_arc(d, 24 + w * 5, 0, TAU, 40, Color(CORAL, 0.55 + 0.4 * w), 4, true)
	if dial != Vector2.INF:
		draw_arc(dial, 52, 0, TAU, 64, Color(INK, 0.25), 9, true)
		draw_arc(dial, 52, -PI / 2, -PI / 2 + TAU * maxf(dial_t, 0.01), 64, CORAL, 9, true)
	if level >= 0.0:
		var x := size.x - 96; var y := size.y * 0.56; var h := 420.0
		draw_line(Vector2(x, y), Vector2(x, y - h), Color(INK, 0.2), 16, true)
		draw_line(Vector2(x, y - h * level_ok.x), Vector2(x, y - h * level_ok.y), Color("7fd6a8"), 16, true)
		draw_circle(Vector2(x, y - h * minf(level, 1.0)), 17, INK, true, -1, true)
	if pushed < 0.0 and grab != Vector2.INF and goal != Vector2.INF:
		var d := goal - grab
		if d.length() > 170:
			var u := d.normalized()
			var a := grab + u * 84; var steps := int((d.length() - 140) / 26)
			for i in steps:
				var k := fposmod(float(i) / steps - _t * 0.35, 1.0)
				draw_circle(a + u * 26 * i, 4.0, Color(INK, 0.15 + 0.6 * k * k), true, -1, true)
	if grab != Vector2.INF:
		draw_arc(grab, 62 + w * 10, 0, TAU, 64, Color(CORAL, 0.95 - w * 0.4), 5, true)
	if goal != Vector2.INF:
		draw_arc(goal, 34, 0, TAU, 64, Color(INK, 0.35 + 0.4 * w), 4, true)
	if pushed >= 0.0 and push_from != Vector2.INF:
		var u := (push_to - push_from).normalized(); var s := Vector2(-u.y, u.x)
		var o := push_from + s * 96
		if o.x > size.x - 60 or o.x < 60: o = push_from - s * 96
		var L := 210.0
		draw_line(o, o + u * L, Color(INK, 0.22), 10, true)
		draw_line(o, o + u * L * pushed, CORAL, 10, true)
		var e := o + u * (L + 34)
		draw_colored_polygon(PackedVector2Array([e, e - u * 28 + s * 18, e - u * 28 - s * 18]), Color(CORAL, 0.6 + 0.4 * w))
