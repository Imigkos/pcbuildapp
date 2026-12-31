extends Node3D
## Runs the build: shows one step at a time, moves the camera and passes touches to the current action.

var cam := Camera3D.new()
var look := {"at": Vector3(2, 18, 0), "yaw": 0.40, "tilt": 0.14, "dist": 128.0}
var want := look.duplicate()
var pc := Node3D.new() ## the case and everything fixed to it
var rig := Node3D.new() ## the board and everything fitted on it
var driver: Node3D
var build := Build.new()
var spins: Array = []
var sfx := Sfx.new()
var hints := Hints.new()
var phone := Phone.new()
var shadow := SubViewport.new() ## a picture taken from the lamp, only when something has moved
var shadow_for := 0
var pad: Node3D
var bench: ShaderMaterial
var back: ShaderMaterial
var view_size := Vector2(1080, 2340)

var power := 0.0
var angle := 0.0
var index := -1 ## step on screen, -1 is the front page
var act_i := 0
var act: Acts.Act
var finished := false
var _wait := 0.0
var _say_for := 0.0

var touches := {}
var held := false ## the current action is using the thumb
var down_for := -1.0
var strayed := false
var down_at := Vector2.ZERO
var kick := Vector3.ZERO

var title: Label
var hint: Label
var tip: Label
var report: Label
var count: Label
var line: ColorRect
var button: Button
var again: Button
var speed: Button
var root_ui: Control
var page: Control


func _ready() -> void:
	var t0 := Time.get_ticks_msec()
	_world()
	add_child(pc); add_child(rig); add_child(sfx); add_child(phone); phone.g = self
	_shell()
	_ui()
	phone.start()
	print("models ready in %d ms" % (Time.get_ticks_msec() - t0))
	view_size = get_viewport().get_visible_rect().size
	front_page()
	print("front page ready in %d ms" % (Time.get_ticks_msec() - t0))
	if not OS.has_feature("mobile"):
		if OS.get_environment("SHOT") != "" or OS.get_environment("TOUCH") != "":
			var t := preload("res://src/tryout.gd").new(); t.g = self; add_child(t)


# ---------- the build ----------
func saved() -> int:
	var f := ConfigFile.new()
	return clampi(f.get_value("build", "step", 0), 0, build.steps.size()) if f.load("user://save.cfg") == OK else 0


func _save() -> void:
	var f := ConfigFile.new(); f.set_value("build", "step", index); f.save("user://save.cfg")


## The finished PC, running, behind the title.
func front_page() -> void:
	index = -1; show_case(); _skip_to(build.steps.size()); to_case(1.0); _power_now(1.0)
	want = {"at": Vector3(2, 18, 0), "yaw": 0.40, "tilt": 0.14, "dist": 130.0}; look = want.duplicate()
	title.text = "Build a PC"; hint.text = "One complete PC, %d steps, every one by hand and in the real order." % build.steps.size(); tip.visible = false
	var s := saved()
	button.visible = true; button.text = "Continue at step %d" % (s + 1) if s > 0 and s < build.steps.size() else "Start building"
	again.visible = s > 0 and s < build.steps.size(); report.visible = true; count.text = ""; line.size.x = 0


func _pressed() -> void:
	if finished: get_tree().reload_current_scene()
	else: start_at(saved() if again.visible else 0)


## Build state is easiest to trust from a clean start, so the scene is made anew and stepped forward.
func start_at(i: int) -> void:
	_reset_parts(); _skip_to(i)
	if i > _case_step(): pc.visible = true; index = i; to_case(1.0)
	else: _to_table()
	_power_now(0.0); report.visible = false; button.visible = false; again.visible = false; _enter(i)


func _case_step() -> int:
	for i in build.steps.size():
		if build.steps[i].title == "Open the case": return i
	return 0


func _reset_parts() -> void:
	for n in [pc, rig]:
		for q in n.get_children(): n.remove_child(q); q.queue_free()
	if driver: driver.queue_free()
	Kit.lit_now.clear(); spins.clear(); _shell(); rig.transform = Build.LIE


## The empty case and the bare board, then every loose part, hidden until its step.
func _shell() -> void:
	pc.add_child(Models.pc_case()); rig.add_child(Models.board())
	var pb := Models.power_button(); pb.position = Vector3(22.6, Models.Y1 + 0.1, 8.2); pc.add_child(pb)
	for y in [10.5, 22.6, 34.7]:
		var f := Models.fan(); f.position = Vector3(22.9, y, 0); f.rotation = Vector3(0, -PI / 2, 0); pc.add_child(f); spins.append(f.get_node("Spin"))
	driver = Models.screwdriver(); driver.visible = false; add_child(driver)
	build = Build.new(); build.setup(self); _merged = {}


## Screws that are in for good become one shape per group, which saves the phone a lot of small jobs.
var _merged := {}
func _tidy(upto: int) -> void:
	var later := {}
	for i in range(upto, build.steps.size()):
		for a in build.steps[i].acts:
			if a is Acts.Screws: later[a.list[0][0]] = true
	for i in upto:
		for a in build.steps[i].acts:
			if not a is Acts.Screws or a.loosen or a.list.size() < 2 or later.has(a.list[0][0]) or _merged.has(a.list[0][0]): continue
			var k := Kit.new(); var one: Node3D = a.list[0][0]; _merged[one] = true
			for q in a.list: k.add_mesh((q[0] as MeshInstance3D).mesh, (q[0] as Node3D).transform); (q[0] as Node3D).visible = false
			one.get_parent().add_child(k.done())


func _skip_to(n: int) -> void:
	lay_solids(n > 16)
	for i in n:
		var s: Dictionary = build.steps[i]
		if s.start.is_valid(): s.start.call()
		for a in s.acts:
			if a.has_meta("before"): (a.get_meta("before") as Callable).call()
			a.finish()
	close_page()


func _enter(i: int) -> void:
	_tidy(i); index = i; act_i = 0; finished = false; _save()
	var s: Dictionary = build.steps[i]
	if s.start.is_valid(): s.start.call()
	title.text = s.title; tip.text = s.tip; tip.visible = true
	count.text = "Step %d of %d" % [i + 1, build.steps.size()]
	create_tween().tween_property(line, "size:x", view_size.x * (i + 1.0) / build.steps.size(), 0.5)
	_begin()


func _begin() -> void:
	var s: Dictionary = build.steps[index]
	act = s.acts[act_i]; act.done = false; driver.visible = false
	var v: Dictionary = act.view if not act.view.is_empty() else s.view
	want = v.duplicate()
	if act.has_meta("before"): (act.get_meta("before") as Callable).call()
	act.begin(); hint.text = act.hint; _say_for = 0.0; held = false; strayed = true; moved()


func _next() -> void:
	act_i += 1
	if act_i < build.steps[index].acts.size(): _begin(); return
	if index + 1 < build.steps.size(): _enter(index + 1); return
	# done
	finished = true; act = null; index = build.steps.size(); _save()
	want = {"at": Vector3(2, 18, 0), "yaw": 0.40, "tilt": 0.14, "dist": 130.0}
	title.text = "It runs"; hint.text = "You built a whole PC, in the order you’d do it for real."; tip.visible = false; report.visible = true
	button.visible = true; button.text = "Back to the start"; count.text = ""; phone.fresh()


# ---------- things steps ask for ----------
func say(t: String) -> void:
	hint.text = t; _say_for = 3.5

func refuse(t: String) -> void:
	sfx.play("no", 60, 0.6); say(t); _say_for = 6.0

## Something changed place, so the shadow picture has to be taken again.
func moved() -> void: shadow_for = 4

## A ring that bursts where something clicked in.
func burst(at: Vector3, big := 1.0) -> void: hints.pops.append([cam.unproject_position(at), 0.0, big])

## The whole view gives a little when a part seats.
func bump(dir: Vector3) -> void: kick += dir * want.dist * 0.007

## A tap that did nothing: show again what to grab.
func nudge() -> void: hints.wake = 1.0

func _to_table() -> void:
	pc.visible = false; rig.visible = true; rig.transform = Build.LIE; pad.visible = true; pad.position.x = 0
	Kit.set_light("in_case", 0.0); Kit.set_light("card_at", Vector3(0, 0, 400)); bench.set_shader_parameter("stand", Vector4(0, -0.1, 13.0, 16.0)); moved()

func show_case() -> void:
	pc.visible = true; build.p.glass.visible = true; build.p.glass.position = Vector3(2, 18.9, Models.Z1 + 0.25)
	for i in 2: build.p["th%d" % i].visible = true

## The board moves off to the left while the case comes in from the right.
func to_case(t: float) -> void:
	Kit.set_light("in_case", 1.0); moved()
	pc.position.x = (1.0 - t) * 90.0
	if index >= 0 and index <= _case_step(): rig.position.x = Build.LIE.origin.x - t * 90.0; rig.visible = t < 1.0; pad.position.x = -t * 90.0; pad.visible = t < 1.0
	else: rig.visible = index != _case_step() + 1; pad.visible = false # while you check the standoffs the board waits out of sight
	bench.set_shader_parameter("stand", Vector4(2.0 + pc.position.x, 0.5, 21.5, 11.5))

func lay_solids(card: bool) -> void:
	var list: Array[AABB] = [
		AABB(Vector3(-40, -40, -40), Vector3(100, 40 + Models.SHROUD, 80)),
		AABB(Vector3(-18.6, 4.9, -40), Vector3(24.6, 30.6, 40 + Models.B.z + 0.3)), AABB(Vector3(-40, -40, -40), Vector3(100, 100, 40 + Models.TRAY + 0.9)),
		AABB(Vector3(21.4, -10, -20), Vector3(10, 60, 40)), AABB(Vector3(-12.6, 20.3, -9), Vector3(9.9, 12.6, 17)), AABB(Vector3(-1.1, 19.4, -9), Vector3(3.5, 14.4, 5.0)),
	]
	if card: list.append(AABB(Models.GPU_AT + Vector3(-2, -Models.GPU_DEEP - 0.3, 0), Vector3(Models.GPU_LEN + 2.4, Models.GPU_DEEP + 0.9, 13.2)))
	for k in build.c:
		if not k in ["cpufan", "screen", "mains"]: build.c[k].solids = list

var _fade: Tween
func _power_now(v: float) -> void:
	if _fade: _fade.kill()
	power = v

func power_to(v: float, secs: float) -> void:
	if _fade: _fade.kill()
	_fade = create_tween(); _fade.tween_property(self, "power", v, secs).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


# ---------- the monitor ----------
func bios(a: Acts.Act) -> void:
	close_page()
	var card := PanelContainer.new(); var sb := _flat(Color("0c1a24"), 28); sb.border_color = Color("1c2226"); sb.set_border_width_all(18); card.add_theme_stylebox_override("panel", sb)
	card.set_anchors_preset(Control.PRESET_TOP_WIDE); card.offset_left = 50; card.offset_right = -50; card.offset_top = 260; root_ui.add_child(card); page = card
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 26); card.add_child(v)
	_label(v, 50, 700, Color("8fd8ff")).text = "BIOS  ·  " + Models.full("board")
	_label(v, 38, 500, Color("b9c7cc")).text = "The first picture you get. Check that every part is here."
	for r in [["Processor", Models.full("cpu")], ["Memory", Models.full("ram")], ["Drive", Models.full("drive")], ["Graphics", Models.full("gpu")], ["Processor heat", "41 °C"], ["Cooler fan", "720 rpm"]]:
		var h := HBoxContainer.new(); v.add_child(h)
		var l := _label(h, 42, 500, Color("8fa3aa")); l.text = r[0]; l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; l.size_flags_stretch_ratio = 0.7
		var q := _label(h, 42, 600, Color("f3f6f6")); q.text = r[1]; q.size_flags_horizontal = Control.SIZE_EXPAND_FILL; q.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var sp := _label(v, 46, 700, Color("ffb27a")); sp.text = "Memory speed: 4800 MT/s"
	var note := _label(v, 38, 500, Color("b9c7cc")); note.text = "Slower than what you paid for. Turn on the memory’s own profile, called EXPO here and XMP on other boards."
	var b := Button.new(); b.name = "Go"; b.focus_mode = Control.FOCUS_NONE; b.custom_minimum_size = Vector2(0, 130); b.text = "Turn on EXPO"
	b.add_theme_font_override("font", Models.type(700)); b.add_theme_font_size_override("font_size", 46)
	for s in ["font_color", "font_hover_color", "font_pressed_color"]: b.add_theme_color_override(s, Color("07121a"))
	for s in ["normal", "hover", "pressed"]: b.add_theme_stylebox_override(s, _flat(Color("8fd8ff"), 24))
	v.add_child(b)
	b.pressed.connect(func():
		sfx.play("click", 15, 0.5)
		if b.text == "Turn on EXPO": sp.text = "Memory speed: 6000 MT/s"; sp.add_theme_color_override("font_color", Color("8ff0b8")); note.text = "Rated speed. Save it, and install the operating system from a USB stick."; b.text = "Save and exit"
		else: close_page(); a.done = true)

func close_page() -> void:
	if page: page.queue_free(); page = null


# ---------- camera ----------
func _pose(l: Dictionary) -> Transform3D:
	var b := Basis.from_euler(Vector3(-l.tilt, l.yaw, 0))
	return Transform3D(b, l.at + b.z * l.dist)

func cam_basis_wanted() -> Basis: return _pose(want).basis

## The point where a spot on the screen meets a plane, seen from where the camera is going.
func through_screen(spot: Vector2, plane: Plane) -> Vector3:
	var x := _pose(want); var half := tan(deg_to_rad(cam.fov) * 0.5); var tall := view_size.y / view_size.x
	var d := x.basis * Vector3((spot.x - 0.5) * 2.0 * half, -(spot.y - 0.5) * 2.0 * half * tall, -1.0)
	var o: Vector3 = x.origin + x.basis.y * want.dist * SHIFT
	var q = plane.intersects_ray(o, d.normalized())
	return q if q != null and (q as Vector3).distance_to(o) < want.dist * 1.6 else o + d.normalized() * want.dist * 0.75


const SHIFT := -0.085 ## looks a little low, so the subject sits above the text


func _world() -> void:
	var env := Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color("0b1113"); env.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED; env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	var we := WorldEnvironment.new(); we.environment = env; add_child(we)
	cam.fov = 26; cam.near = 2.5; cam.far = 420; cam.keep_aspect = Camera3D.KEEP_WIDTH; cam.cull_mask = 1; add_child(cam)
	back = ShaderMaterial.new(); back.shader = preload("res://shaders/back.gdshader"); back.render_priority = 100
	var q := QuadMesh.new(); q.size = Vector2(220, 620); var b := Kit.node(q, back, false); b.position.z = -405; cam.add_child(b)
	var table := Models.bench(); bench = table.material_override; bench.render_priority = 50; add_child(table); add_child(Models.clutter())
	pad = Models.pad(); pad.position = Vector3(0, -5.87, -0.15); add_child(pad)
	# the lamp's own view of the bench
	var eye := Camera3D.new(); eye.projection = Camera3D.PROJECTION_ORTHOGONAL; eye.size = 92; eye.near = 5; eye.far = 175; eye.cull_mask = 2
	var key := Vector3(-0.36841, 0.56679, 0.73683); eye.look_at_from_position(Vector3(1, 15, 5) + key * 90.0, Vector3(1, 15, 5))
	var white := Environment.new(); white.background_mode = Environment.BG_COLOR; white.background_color = Color.WHITE; white.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED; eye.environment = white
	shadow.size = Vector2i(1024, 1024); shadow.render_target_update_mode = SubViewport.UPDATE_DISABLED; shadow.msaa_3d = Viewport.MSAA_DISABLED; shadow.positional_shadow_atlas_size = 0
	shadow.add_child(eye); add_child(shadow); eye.current = true
	var w := eye.transform.affine_inverse(); var fit := Transform3D(Basis.from_scale(Vector3(1.0 / 92, 1.0 / 92, -1.0 / 170)), Vector3(0.5, 0.5, -5.0 / 170))
	Kit.set_light("to_shade", Projection(fit * w)); Kit.set_light("shade_map", shadow.get_texture()); Kit.set_light("shade_on", 1.0)


# ---------- screen text ----------
func _label(parent: Control, size: int, weight: int, color: Color) -> Label:
	var l := Label.new(); l.add_theme_font_override("font", Models.type(weight)); l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l); return l


func _flat(c: Color, r := 40) -> StyleBoxFlat:
	var s := StyleBoxFlat.new(); s.bg_color = c; s.set_corner_radius_all(r); s.content_margin_left = 48; s.content_margin_right = 48; s.content_margin_top = 30; s.content_margin_bottom = 30
	s.corner_detail = 12
	return s


func _ui() -> void:
	var ui := CanvasLayer.new(); add_child(ui)
	var root := Control.new(); root.set_anchors_preset(Control.PRESET_FULL_RECT); root.mouse_filter = Control.MOUSE_FILTER_IGNORE; ui.add_child(root)
	var shade := TextureRect.new(); var gt := GradientTexture2D.new(); var gr := Gradient.new() # keeps the words readable over the picture
	gr.offsets = PackedFloat32Array([0.0, 0.38, 1.0]); gr.colors = PackedColorArray([Color(0.03, 0.055, 0.062, 0), Color(0.03, 0.055, 0.062, 0.82), Color(0.02, 0.035, 0.04, 0.97)])
	gt.gradient = gr; gt.fill_from = Vector2(0, 0); gt.fill_to = Vector2(0, 1); gt.width = 8; gt.height = 256; shade.texture = gt; shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.set_anchors_preset(Control.PRESET_FULL_RECT); shade.anchor_top = 0.70; shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; root.add_child(shade)
	hints.set_anchors_preset(Control.PRESET_FULL_RECT); hints.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.add_child(hints)
	var box := VBoxContainer.new(); box.set_anchors_preset(Control.PRESET_BOTTOM_WIDE); box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	box.offset_left = 72; box.offset_right = -72; box.offset_bottom = -110; box.offset_top = -110; box.mouse_filter = Control.MOUSE_FILTER_IGNORE; box.add_theme_constant_override("separation", 20); root.add_child(box)
	title = _label(box, 74, 700, Color("f6f1e7")); hint = _label(box, 50, 500, Color("e3e6e2")); tip = _label(box, 41, 500, Color("ff9a78"))
	report = _label(box, 38, 500, Color("c9d0cf")); report.visible = false
	button = Button.new(); button.custom_minimum_size = Vector2(0, 150); button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_override("font", Models.type(700)); button.add_theme_font_size_override("font_size", 50)
	for s in ["font_color", "font_hover_color", "font_pressed_color"]: button.add_theme_color_override(s, Color("1a1412"))
	button.add_theme_stylebox_override("normal", _flat(Color("ff7a4f"))); button.add_theme_stylebox_override("hover", _flat(Color("ff7a4f"))); button.add_theme_stylebox_override("pressed", _flat(Color("e0603a")))
	button.pressed.connect(_pressed); box.add_child(button)
	again = Button.new(); again.focus_mode = Control.FOCUS_NONE; again.custom_minimum_size = Vector2(0, 110); again.flat = true; again.text = "Start from the beginning"
	again.add_theme_font_override("font", Models.type(600)); again.add_theme_font_size_override("font_size", 42)
	for s in ["font_color", "font_hover_color", "font_pressed_color"]: again.add_theme_color_override(s, Color("c9d0cf"))
	again.pressed.connect(func(): start_at(0)); box.add_child(again)
	count = _label(root, 38, 600, Color("9fb0b0")); count.position = Vector2(300, 126); count.size = Vector2(710, 60); count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	line = ColorRect.new(); line.color = Color("ff7a4f"); line.position = Vector2(0, 78); line.size = Vector2(0, 8); root.add_child(line)
	root_ui = root
	speed = Button.new(); speed.focus_mode = Control.FOCUS_NONE; speed.set_anchors_preset(Control.PRESET_TOP_LEFT); speed.position = Vector2(48, 110)
	speed.add_theme_font_override("font", Models.type(600)); speed.add_theme_font_size_override("font_size", 36)
	for s in ["font_color", "font_hover_color", "font_pressed_color"]: speed.add_theme_color_override(s, Color("c9d0cf"))
	for s in ["normal", "hover", "pressed"]:
		var b := _flat(Color(0.02, 0.04, 0.045, 0.55), 30); b.content_margin_top = 16; b.content_margin_bottom = 16; b.content_margin_left = 30; b.content_margin_right = 30; speed.add_theme_stylebox_override(s, b)
	speed.visible = false; speed.pressed.connect(phone.next_look); root.add_child(speed)


# ---------- touch ----------
## One thumb: it drags what it touches, and turns the view anywhere else. Two fingers zoom and shift.
func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if e.pressed:
			touches[e.index] = e.position
			if touches.size() == 1: down_for = 0.0; down_at = e.position; strayed = false; held = act != null and not act.done and _wait <= 0.0 and act.press(e.position)
			else:
				if held and act: act.cancel()
				held = false; strayed = true
		else:
			var was_only := touches.size() == 1; touches.erase(e.index)
			if held: _let_go()
			elif was_only and not strayed and act and not act.done and _wait <= 0.0: act.tap(e.position)
			if touches.is_empty(): down_for = -1.0
	elif e is InputEventScreenDrag:
		if touches.size() == 2:
			var other := Vector2.ZERO
			for k in touches:
				if k != e.index: other = touches[k]
			var before: float = (touches.get(e.index, e.position) as Vector2).distance_to(other); var after: float = e.position.distance_to(other)
			want.dist = clampf(want.dist * before / maxf(after, 1.0), 9, 160)
			var pan: Vector2 = e.relative * want.dist * 0.0002
			want.at += cam.basis.x * -pan.x + cam.basis.y * pan.y
		elif held and act: act.move(e.position, e.relative)
		elif touches.size() == 1:
			if e.position.distance_to(down_at) > 30: strayed = true
			if strayed: want.yaw -= e.relative.x * 0.004; want.tilt = clampf(want.tilt + e.relative.y * 0.004, 0.0 if index > _case_step() else 0.15, 1.35)
		touches[e.index] = e.position


func _let_go() -> void:
	if held and act: act.release()
	held = false


# ---------- every frame ----------
func _process(dt: float) -> void:
	dt = minf(dt, 0.05); view_size = get_viewport().get_visible_rect().size
	if index < 0 and touches.is_empty(): want.yaw = 0.40 + sin(Time.get_ticks_msec() * 0.00025) * 0.35
	if down_for >= 0.0:
		down_for += dt
		if down_for > 0.13 and not held and not strayed and touches.size() == 1 and act and not act.done and _wait <= 0.0: held = act.hold(down_at)
	var f := 1.0 - exp(-dt * 7.0)
	for k in look: look[k] = look[k].lerp(want[k], f) if look[k] is Vector3 else lerpf(look[k], want[k], f)
	kick = kick.lerp(Vector3.ZERO, 1.0 - exp(-dt * 14.0))
	cam.transform = _pose(look); cam.position += kick; cam.v_offset = look.dist * SHIFT
	if act:
		act.tick(dt)
		if act.done and _wait <= 0.0: _wait = 0.12 if act is Acts.Show else 0.34
		if _wait > 0.0:
			_wait -= dt
			if _wait <= 0.0: _wait = 0.0; _next()
	if _say_for > 0.0:
		_say_for -= dt
		if _say_for <= 0.0 and act: hint.text = act.hint
	if build.p.gpu.visible: Kit.set_light("card_at", build.p.gpu.global_transform * Vector3(15.7, -2.6, 6.6))
	if power != _lit:
		_lit = power; Kit.set_light("power", power)
		for n in get_tree().get_nodes_in_group("halo"): (n as Node3D).visible = power > 0.01
	if power > 0.0:
		angle = fposmod(angle + dt * power * 26.0, TAU)
		for s in spins: s.rotation.z = angle
	if build.p.backcables.visible or cam.position.z < 0: # what lies behind the tray is only drawn when you can see behind it
		for id in ["backcables", "tie0", "tie1", "tie2"]: (build.p[id] as MeshInstance3D).layers = 3 if cam.position.z < 12.0 else 2
	sfx.hum(power * 0.4)
	hints.clear()
	if act and not act.done: act.marks(hints)
	for k in build.c:
		if not build.c[k].still: shadow_for = 2; break
	shadow_for -= 1
	shadow.render_target_update_mode = SubViewport.UPDATE_ONCE if shadow_for >= 0 else SubViewport.UPDATE_DISABLED
	phone.frame(dt)

var _lit := -1.0
