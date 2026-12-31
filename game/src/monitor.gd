class_name Monitor
extends Node3D
## The monitor on the bench. A real picture is drawn on it (display.gd), and you can tap what is on it.

const AT := Vector3(-64, 0, 4) ## where it stands; the foot is at the bench's top
const W := 53.2
const H := 29.93
const UP := 25.2 ## middle of the glass above the bench

var g: Node3D
var view := SubViewport.new()
var display := Display.new()
var glass: ShaderMaterial
var led: MeshInstance3D
var glow: MeshInstance3D
var _lit := 0.0
var _old := 0.0


func _ready() -> void:
	position = AT + Vector3(0, -6.2, 0)
	view.size = Vector2i(1280, 720); view.size_2d_override = Vector2i(960, 540); view.size_2d_override_stretch = true; view.disable_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_DISABLED; view.gui_disable_input = true; add_child(view); view.add_child(display)
	_body(); visible = false


func _body() -> void:
	var k := Kit.new(); var shell := Kit.mat(0x1b1f22, 0.5, 0.0, Kit.PLASTIC); var metal := Kit.mat(0x3a4146, 0.38, 0.7, Kit.BRUSHED)
	k.box(shell, W + 1.3, H + 2.5, 1.3, 0, UP - 0.6, 0, 0.35).box(shell, 34, 19, 2.6, 0, UP - 1.0, -1.7, 0.9) # frame and the bulge at the back
	k.box(Mat.BLACK, W + 0.5, 0.35, 0.05, 0, UP + H / 2 + 0.24, 0.66).box(Mat.BLACK, W + 0.5, 0.35, 0.05, 0, UP - H / 2 - 0.24, 0.66)
	k.box(metal, 5.6, 21, 1.5, 0, 11.4, -3.2, 0.5).box(metal, 25, 0.75, 17, 0, 0.4, 0.5, 0.36).box(Mat.RUBBER, 24, 0.12, 16, 0, 0.05, 0.5)
	add_child(k.done())
	# keyboard and mouse
	var d := Kit.new(); d.box(shell, 44, 1.5, 13.6, 0, 0.75, 22, 0.45); var cap := Kit.mat(0x2a3034, 0.6, 0.0, Kit.PLASTIC)
	for r in 5:
		var x := -21.0; var row: Array = [[1.0] , [1.5], [1.75], [2.25], [1.25, 1.25, 1.25, 6.25, 1.25, 1.25]][r]; var n := 0
		while x < 20.6:
			var w: float = (row[n] if n < row.size() else 1.0) * 1.9
			if x + w > 19.2: w = 21.1 - x
			d.box(Mat.CORAL if r == 0 and n == 0 else cap, w - 0.22, 0.7, 1.75, x + w / 2, 1.85 - r * 0.05, 17.9 + r * 2.05, 0.0); x += w; n += 1
	d.add(shell, Kit.lathe([Vector2(1, 0), Vector2(0.97, 0.42), Vector2(0.8, 0.8), Vector2(0.45, 0.97), Vector2(0, 1)], 24), Transform3D(Basis(Vector3(3.1, 0, 0), Vector3(0, 0, -5.0), Vector3(0, 3.0, 0)), Vector3(27.5, 0, 22)))
	d.box(Mat.CORAL, 0.6, 0.5, 1.5, 27.5, 2.6, 19.6, 0.2); add_child(d.done())
	glass = ShaderMaterial.new(); glass.shader = preload("res://shaders/screen.gdshader"); glass.set_shader_parameter("lamps", Kit.lamps()); glass.set_shader_parameter("view", view.get_texture())
	var q := QuadMesh.new(); q.size = Vector2(W, H); var n := Kit.node(q, glass, false); n.position = Vector3(0, UP, 0.7); add_child(n)
	add_child(Models.text(Models.name_of("monitor")[0], 0.75, Color(0.62, 0.67, 0.69), Models.at(0, UP - H / 2 - 0.85, 0.68)))
	led = _soft(Vector2(1.3, 1.3), Color(0.4, 0.8, 1.0)); led.position = Vector3(W / 2 - 1.6, UP - H / 2 - 0.85, 0.72)
	glow = _soft(Vector2(74, 34), Color.BLACK); glow.transform = Models.at(0, 0.10, 17, -PI / 2)


## A soft spot of light.
func _soft(size: Vector2, tint: Color) -> MeshInstance3D:
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; m.albedo_color = tint
	var gt := GradientTexture2D.new(); var gr := Gradient.new(); gr.offsets = PackedFloat32Array([0.0, 0.45, 1.0]); gr.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.3), Color(1, 1, 1, 0)])
	gt.gradient = gr; gt.fill = GradientTexture2D.FILL_RADIAL; gt.fill_from = Vector2(0.5, 0.5); gt.fill_to = Vector2(1.0, 0.5); gt.width = 64; gt.height = 64; m.albedo_texture = gt
	var q := QuadMesh.new(); q.size = size; q.material = m; var n := MeshInstance3D.new(); n.mesh = q; n.layers = 1; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(n); return n


func show_page(mode: String, data := {}) -> void:
	view.size = Vector2i(1280, 720) if g.phone.look < 3 else Vector2i(960, 540); display.go(mode, data)
func off() -> void: display.go("off")

## Where the camera goes to read it.
func close_up() -> Dictionary: return {"at": global_transform * Vector3(0, UP - 5.0, 0), "yaw": 0.0, "tilt": 0.08, "dist": 127.0}

func _process(dt: float) -> void:
	if not visible: return
	var quick := display.tick(dt); var on: float = display.light(); _lit = move_toward(_lit, on, dt * 6.0)
	if quick: view.render_target_update_mode = SubViewport.UPDATE_ONCE; display.queue_redraw(); if display.scene.visible: display.scene.queue_redraw()
	if _lit != _old: glass.set_shader_parameter("lit", _lit); _old = _lit
	(glow.mesh.surface_get_material(0) as StandardMaterial3D).albedo_color = display.tint() * _lit
	(led.mesh.surface_get_material(0) as StandardMaterial3D).albedo_color = Color(0.35, 0.75, 1.0) if on > 0.0 else Color(1.0, 0.5, 0.12) * (0.55 + 0.45 * sin(Time.get_ticks_msec() * 0.003))


## The thing on the screen under a thumb, or "".
func hit(at: Vector2) -> String:
	var cam: Camera3D = g.cam; var inv := global_transform.affine_inverse(); var o := inv * cam.project_ray_origin(at); var d := inv.basis * cam.project_ray_normal(at)
	if absf(d.z) < 0.001: return ""
	var p := o + d * ((0.7 - o.z) / d.z); var uv := Vector2(p.x / W + 0.5, 0.5 - (p.y - UP) / H)
	return display.hit(uv * Vector2(960, 540)) if Rect2(0, 0, 1, 1).has_point(uv) else ""


## Where something on the screen is on the phone, for the hints and the checks.
func place_of(id: String) -> Vector2:
	for q in display.hots:
		if q[1] == id: var c: Vector2 = (q[0] as Rect2).get_center() / Vector2(960, 540); return g.cam.unproject_position(global_transform * Vector3((c.x - 0.5) * W, UP + (0.5 - c.y) * H, 0.7))
	return Vector2.INF
