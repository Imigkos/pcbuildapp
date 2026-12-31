class_name Hints
extends Control
## Draws on top of the 3D picture: a ring on what to grab, a ring on where it goes, and the push meter.

var grab := Vector2.INF
var goal := Vector2.INF
var push_from := Vector2.INF
var push_to := Vector2.INF
var pushed := -1.0
var _t := 0.0

const CORAL := Color("ff7a4f")
const INK := Color("f3efe6")


func _process(dt: float) -> void:
	_t += dt
	queue_redraw()


func _draw() -> void:
	var w := 0.5 + 0.5 * sin(_t * 3.4)
	if pushed < 0.0 and grab != Vector2.INF and goal != Vector2.INF:
		var d := goal - grab
		if d.length() > 150:
			var u := d.normalized()
			var a := grab + u * 66; var steps := int((d.length() - 130) / 26)
			for i in steps:
				var k := fposmod(float(i) / steps - _t * 0.35, 1.0)
				draw_circle(a + u * 26 * i, 4.0, Color(INK, 0.15 + 0.6 * k * k), true, -1, true)
	if grab != Vector2.INF:
		draw_arc(grab, 46 + w * 8, 0, TAU, 64, Color(CORAL, 0.95 - w * 0.4), 5, true)
		draw_circle(grab, 9, Color(INK, 0.9), true, -1, true)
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
