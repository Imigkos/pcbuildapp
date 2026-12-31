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
var env: Environment
var key: DirectionalLight3D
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
var held := false

var frames: Array[float] = []
var fps_text := ""
var worst := 0.0
var settle := 3.0
var light := false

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
	Models.glows.clear()
	_world()
	add_child(pc); add_child(rig); add_child(sfx)
	pc.add_child(Models.pc_case()); rig.add_child(Models.board())
	var pb := Models.power_button(); pb.position = Vector3(22.6, Models.Y1 + 0.1, 8.2); pc.add_child(pb)
	for y in [10.5, 22.6, 34.7]:
		var f := Models.fan(); f.position = Vector3(22.9, y, 0); f.rotation = Vector3(0, -PI / 2, 0); pc.add_child(f); spins.append(f.get_node("Spin"))
	driver = Models.screwdriver(); driver.visible = false; add_child(driver)
	build.setup(self)
	_ui()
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
	index = -1; show_case(); _skip_to(build.steps.size()); to_case(1.0); power = 1.0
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
	power = 0.0; report.visible = false; button.visible = false; again.visible = false; _enter(i)


func _case_step() -> int:
	for i in build.steps.size():
		if build.steps[i].title == "Open the case": return i
	return 0


func _reset_parts() -> void:
	for n in [pc, rig]:
		for q in n.get_children(): q.queue_free()
	Models.glows = Models.glows.filter(func(m): return m.get_reference_count() > 0); Models.glows.clear(); spins.clear()
	pc.add_child(Models.pc_case()); rig.add_child(Models.board()); rig.transform = Build.LIE
	var pb := Models.power_button(); pb.position = Vector3(22.6, Models.Y1 + 0.1, 8.2); pc.add_child(pb)
	for y in [10.5, 22.6, 34.7]:
		var f := Models.fan(); f.position = Vector3(22.9, y, 0); f.rotation = Vector3(0, -PI / 2, 0); pc.add_child(f); spins.append(f.get_node("Spin"))
	build = Build.new(); build.setup(self)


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
	index = i; act_i = 0; finished = false; _save()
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
	act.begin(); hint.text = act.hint; _say_for = 0.0; settle = maxf(settle, 0.6)


func _next() -> void:
	act_i += 1
	if act_i < build.steps[index].acts.size(): _begin(); return
	if index + 1 < build.steps.size(): _enter(index + 1); return
	# done
	finished = true; act = null; index = build.steps.size(); _save()
	want = {"at": Vector3(2, 18, 0), "yaw": 0.40, "tilt": 0.14, "dist": 130.0}
	title.text = "It runs"; hint.text = "You built a whole PC, in the order you’d do it for real."; tip.visible = false; report.visible = true
	button.visible = true; button.text = "Back to the start"; count.text = ""; settle = 1.0; worst = 0.0; frames.clear()


# ---------- things steps ask for ----------
func say(t: String) -> void:
	hint.text = t; _say_for = 3.5

func refuse(t: String) -> void:
	sfx.play("no", 60, 0.6); say(t); _say_for = 6.0

func _to_table() -> void:
	pc.visible = false; rig.visible = true; rig.transform = Build.LIE
	Kit.solid_material().set_shader_parameter("in_case", 0.0); Kit.solid_material().set_shader_parameter("card_at", Vector3(0, 0, 400))

func show_case() -> void:
	pc.visible = true; build.p.glass.visible = true; build.p.glass.position = Vector3(2, 18.9, Models.Z1 + 0.25)
	for i in 2: build.p["th%d" % i].visible = true

## The board moves off to the left while the case comes in from the right.
func to_case(t: float) -> void:
	Kit.solid_material().set_shader_parameter("in_case", 1.0)
	pc.position.x = (1.0 - t) * 90.0
	if index >= 0 and index <= _case_step(): rig.position.x = Build.LIE.origin.x - t * 90.0; rig.visible = t < 1.0
	else: rig.visible = true

func lay_solids(card: bool) -> void:
	var list: Array[AABB] = [
		AABB(Vector3(-40, -40, -40), Vector3(100, 40 + Models.SHROUD, 80)),
		AABB(Vector3(-18.6, 4.9, -40), Vector3(24.6, 30.6, 40 + Models.B.z + 0.3)), AABB(Vector3(-40, -40, -40), Vector3(100, 100, 40 + Models.TRAY + 0.9)),
		AABB(Vector3(21.4, -10, -20), Vector3(10, 60, 40)), AABB(Vector3(-12.6, 20.3, -9), Vector3(9.9, 12.6, 17)), AABB(Vector3(-1.1, 19.4, -9), Vector3(3.5, 14.4, 5.0)),
	]
	if card: list.append(AABB(Models.GPU_AT + Vector3(-2, -Models.GPU_DEEP - 0.3, 0), Vector3(Models.GPU_LEN + 2.4, Models.GPU_DEEP + 0.9, 13.2)))
	for k in build.c:
		if not k in ["cpufan", "screen", "mains"]: build.c[k].solids = list

func power_to(v: float, secs: float) -> void:
	create_tween().tween_property(self, "power", v, secs).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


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
	env = Environment.new()
	var sky := Sky.new(); var m := ShaderMaterial.new(); m.shader = preload("res://shaders/studio.gdshader")
	sky.sky_material = m; sky.radiance_size = Sky.RADIANCE_SIZE_256; sky.process_mode = Sky.PROCESS_MODE_QUALITY
	env.background_mode = Environment.BG_SKY; env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; env.ambient_light_energy = 0.5
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES; env.tonemap_exposure = 0.92; env.tonemap_white = 6.0
	env.glow_enabled = true; env.glow_intensity = 0.9; env.glow_strength = 1.0; env.glow_bloom = 0.0; env.glow_hdr_threshold = 1.05
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	var we := WorldEnvironment.new(); we.environment = env; add_child(we)
	key = DirectionalLight3D.new(); key.light_color = Color(1.0, 0.965, 0.91); key.light_energy = 1.25
	key.look_at_from_position(Vector3(-26, 40, 52), Vector3.ZERO)
	key.shadow_enabled = true; key.shadow_blur = 1.6; key.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	key.directional_shadow_max_distance = 210; key.shadow_bias = 0.06; key.shadow_normal_bias = 1.4; key.light_angular_distance = 0.0
	add_child(key)
	var rim := DirectionalLight3D.new(); rim.light_color = Color(0.72, 0.88, 1.0); rim.light_energy = 0.55
	rim.look_at_from_position(Vector3(50, 16, -8), Vector3.ZERO); add_child(rim)
	var glow := OmniLight3D.new(); glow.name = "Inside"; glow.position = Vector3(2, 24, 3); glow.omni_range = 34; glow.light_energy = 0; glow.light_color = Color(1.0, 0.5, 0.32); add_child(glow)
	var glow2 := OmniLight3D.new(); glow2.name = "Inside2"; glow2.position = Vector3(16, 14, 2); glow2.omni_range = 26; glow2.light_energy = 0; glow2.light_color = Color(0.35, 0.85, 0.9); add_child(glow2)
	cam.fov = 26; cam.near = 4; cam.far = 420; cam.keep_aspect = Camera3D.KEEP_WIDTH; add_child(cam)
	var floor_mesh := PlaneMesh.new(); floor_mesh.size = Vector2(130, 100)
	var fm := ShaderMaterial.new(); fm.shader = preload("res://shaders/floor.gdshader")
	var f := Kit.node(floor_mesh, fm, false); f.position = Vector3(2, Models.Y0 - 1.0, 4); add_child(f)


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
	title = _label(box, 78, 700, Color("f6f1e7")); hint = _label(box, 44, 500, Color("c9d0cf")); tip = _label(box, 38, 500, Color("ff9a78"))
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
	speed.visible = false; speed.pressed.connect(_toggle_detail); root.add_child(speed)


func _toggle_detail() -> void:
	light = not light
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED if light else Viewport.MSAA_4X
	get_viewport().scaling_3d_scale = 0.7 if light else 1.0
	env.glow_enabled = not light
	settle = 1.0; worst = 0.0; frames.clear()


# ---------- touch ----------
func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if e.pressed:
			touches[e.index] = e.position
			held = touches.size() == 1 and act != null and _wait <= 0.0 and act.press(e.position)
			if touches.size() == 2 and act: act.release()
		else:
			touches.erase(e.index)
			if held and act: act.release()
			held = false
	elif e is InputEventScreenDrag:
		if touches.size() == 2:
			var other := Vector2.ZERO
			for k in touches:
				if k != e.index: other = touches[k]
			var before: float = (touches.get(e.index, e.position) as Vector2).distance_to(other); var after: float = e.position.distance_to(other)
			want.dist = clampf(want.dist * before / maxf(after, 1.0), 14, 160)
			var pan: Vector2 = e.relative * want.dist * 0.0002
			want.at += cam.basis.x * -pan.x + cam.basis.y * pan.y
		elif held and act: act.move(e.position, e.relative)
		elif touches.size() == 1:
			want.yaw -= e.relative.x * 0.004; want.tilt = clampf(want.tilt + e.relative.y * 0.004, -0.35, 1.35)
		touches[e.index] = e.position


# ---------- every frame ----------
func _process(dt: float) -> void:
	view_size = get_viewport().get_visible_rect().size
	if index < 0 and touches.is_empty(): want.yaw = 0.40 + sin(Time.get_ticks_msec() * 0.00025) * 0.35
	var f := 1.0 - exp(-dt * 5.0)
	for k in look: look[k] = look[k].lerp(want[k], f) if look[k] is Vector3 else lerpf(look[k], want[k], f)
	cam.transform = _pose(look); cam.v_offset = look.dist * SHIFT
	if act:
		act.tick(dt)
		if act.done and _wait <= 0.0: _wait = 0.15 if act is Acts.Show else 0.55
		if _wait > 0.0:
			_wait -= dt
			if _wait <= 0.0: _wait = 0.0; held = false; _next()
	if _say_for > 0.0:
		_say_for -= dt
		if _say_for <= 0.0 and act: hint.text = act.hint
	if build.p.gpu.visible: Kit.solid_material().set_shader_parameter("card_at", build.p.gpu.global_transform * Vector3(15.7, -2.6, 6.6))
	angle += dt * power * 26.0
	for s in spins: s.rotation.z = angle
	for m in Models.glows: m.set_shader_parameter("power", power)
	get_node("Inside").light_energy = power * 5.0; get_node("Inside2").light_energy = power * 5.0
	key.light_energy = lerpf(1.25, 0.62, power); env.ambient_light_energy = lerpf(0.5, 0.34, power) # the room dims so its own lights show
	sfx.hum(power * 0.4)
	hints.clear()
	if act and not act.done: act.marks(hints)
	_measure(dt)


func _measure(dt: float) -> void:
	if settle > 0: settle -= dt; return
	frames.append(dt); worst = maxf(worst, dt)
	if frames.size() < 45: return
	var sum := 0.0
	for x in frames: sum += x
	fps_text = "%d fps" % roundi(frames.size() / sum); frames.clear()
	speed.visible = true; speed.text = fps_text + ("  ·  light" if light else "  ·  full")
	report.text = "This phone: %s, %s, slowest moment %d fps. Tap the number at the top to compare light and full quality." % [RenderingServer.get_video_adapter_name(), fps_text, roundi(1.0 / maxf(worst, 0.001))]
