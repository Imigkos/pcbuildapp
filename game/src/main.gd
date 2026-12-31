extends Node3D
## Phone test: slide the graphics card in, plug in its power, press the button.

enum Step { CARD, CABLE, POWER, DONE }

const TEXTS := {
	Step.CARD: ["Fit the graphics card", "Drag the card to the long steel slot. Then keep pushing towards the board until it clicks.", "The gold edge goes in first and the ports face the back of the PC."],
	Step.CABLE: ["Plug in its power", "Drag the plug to the socket on the card’s long side. Push until it clicks.", "Leave no gap at the plug. Keep the first 35 mm of this cable straight."],
	Step.POWER: ["Switch it on", "Press the button below.", ""],
	Step.DONE: ["It runs", "Drag to look around, pinch to zoom.", ""],
}

var step := Step.CARD
var cam := Camera3D.new()
var look := {"at": Vector3(1, 19, 0), "yaw": -0.42, "tilt": 0.16, "dist": 118.0}
var want := look.duplicate()
var card: Node3D
var plug: Node3D
var cable: Cable
var pane: Node3D
var spins: Array = []
var sfx := Sfx.new()
var hints := Hints.new()
var env: Environment
var key: DirectionalLight3D

var power := 0.0
var power_on := false
var angle := 0.0

# dragging
var touches := {}
var held := "" # what the finger holds: card, plug, view
var along := 0.0 # 0 = lined up in front of the slot, 1 = fully in
var railed := false
var seated := false
var hold_offset := Vector3.ZERO
var card_free := Transform3D(Basis.from_euler(Vector3(0.5, 0.30, -0.05)), Vector3(-9, 0.5, 30))
var card_want: Transform3D
var plug_free := Vector3(6.5, 6.2, 11.6)
var plug_want := Vector3.ZERO

# speed
var frames: Array[float] = []
var fps_text := "measuring"
var worst := 0.0
var settle := 2.0
var light := false

var title: Label
var hint: Label
var tip: Label
var button: Button
var speed: Button
var report: Label


func _ready() -> void:
	var t0 := Time.get_ticks_msec()
	Models.glows.clear()
	_world()
	add_child(Models.pc_case())
	add_child(Models.board())
	var c := Models.cooler(); c.position = Models.SOCKET + Vector3(0, 0, 0.5); add_child(c); spins.append(c.find_children("Spin", "", true, false)[0])
	for i in [1, 3]:
		var r := Models.ram(); r.position = Vector3(Models.SLOTS[i], Models.SLOT_Y, Models.B.z + 0.5); add_child(r)
	for y in [10.5, 22.6, 34.7]: _fan(Vector3(22.9, y, 0), Vector3(0, -PI / 2, 0))
	_fan(Vector3(-19.2, 29.4, 1.8), Vector3(0, -PI / 2, 0))
	card = Models.gpu(); add_child(card); spins.append_array(card.find_children("Spin", "", true, false))
	cable = Cable.new(); add_child(cable); cable.setup(6, 2, 0.17, 0.33)
	cable.src = Vector3(9.4, Models.SHROUD + 0.1, 6.55); cable.src_dir = Vector3(0, 1, 0); cable.plug_at = plug_free; cable.fit_length(plug_free)
	plug = Models.plug(); add_child(plug)
	pane = Models.glass(); add_child(pane); pane.position = Vector3(62, 18.9, 13.9); pane.visible = false
	add_child(sfx)
	_ui()
	card_want = card_free; card.transform = card_free; plug_want = plug_free
	_solids(); cable.reset()
	_enter(Step.CARD)
	print("models ready in %d ms" % (Time.get_ticks_msec() - t0))
	if OS.has_feature("editor") or not OS.has_feature("mobile"):
		var shot := OS.get_environment("SHOT")
		if shot != "": _shots(shot)
		if OS.get_environment("TOUCH") != "": _try_touch()


func _fan(p: Vector3, r: Vector3) -> void:
	var f := Models.fan(); f.position = p; f.rotation = r; add_child(f); spins.append(f.get_node("Spin"))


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
	speed = Button.new(); speed.focus_mode = Control.FOCUS_NONE; speed.set_anchors_preset(Control.PRESET_TOP_LEFT); speed.position = Vector2(48, 110)
	speed.add_theme_font_override("font", Models.type(600)); speed.add_theme_font_size_override("font_size", 36)
	for s in ["font_color", "font_hover_color", "font_pressed_color"]: speed.add_theme_color_override(s, Color("c9d0cf"))
	for s in ["normal", "hover", "pressed"]:
		var b := _flat(Color(0.02, 0.04, 0.045, 0.55), 30); b.content_margin_top = 16; b.content_margin_bottom = 16; b.content_margin_left = 30; b.content_margin_right = 30; speed.add_theme_stylebox_override(s, b)
	speed.pressed.connect(_toggle_detail); root.add_child(speed)


func _toggle_detail() -> void:
	light = not light
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED if light else Viewport.MSAA_4X
	get_viewport().scaling_3d_scale = 0.7 if light else 1.0
	env.glow_enabled = not light
	settle = 1.0; worst = 0.0; frames.clear()


func _pressed() -> void:
	if step == Step.POWER:
		sfx.play("click", 25, 0.7); power_on = true
		var tw := create_tween().set_parallel(); tw.tween_property(self, "power", 1.0, 2.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		pane.visible = true
		tw.tween_property(pane, "position", Vector3(2, 18.9, 13.9), 1.5).set_delay(1.2).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.chain().tween_callback(func(): sfx.play("thunk", 30, 0.6))
		_enter(Step.DONE)
	elif step == Step.DONE:
		get_tree().reload_current_scene()


# ---------- steps ----------
func _enter(s: Step) -> void:
	step = s; held = ""; along = 0.0; railed = false; seated = false
	title.text = TEXTS[s][0]; hint.text = TEXTS[s][1]; tip.text = TEXTS[s][2]; tip.visible = tip.text != ""
	button.visible = s >= Step.POWER; button.text = "Power on" if s == Step.POWER else "Start again"
	report.visible = s == Step.DONE
	worst = 0.0; settle = 1.0; frames.clear()
	match s:
		Step.CARD: _go(Vector3(2, 16, 0), 0.34, 0.26, 132)
		Step.CABLE: _go(Vector3(3, 13, 8), 0.52, 0.24, 74)
		Step.POWER: _go(Vector3(2, 18, 0), -0.36, 0.12, 124)
		Step.DONE: _go(Vector3(2, 18, 0), 0.40, 0.14, 126)


func _go(at: Vector3, yaw: float, tilt: float, dist: float) -> void:
	want = {"at": at, "yaw": yaw, "tilt": tilt, "dist": dist}


func _solids() -> void:
	var list: Array[AABB] = [
		AABB(Vector3(-40, -40, -40), Vector3(100, 40 + Models.SHROUD, 80)), # floor of the space the cable lives in
		AABB(Vector3(-40, -40, -40), Vector3(100, 100, 40 + Models.B.z + 1.6)), # board and tray
		AABB(Vector3(21.4, -10, -20), Vector3(10, 60, 40)), # front fans
	]
	if step > Step.CARD or seated: list.append(AABB(Models.GPU_AT + Vector3(-2, -Models.GPU_DEEP - 0.3, 0), Vector3(Models.GPU_LEN + 2.4, Models.GPU_DEEP + 0.9, 13.2)))
	list.append(AABB(Vector3(-13, 20, -9), Vector3(13, 13, 16)))
	cable.solids = list


func _slot() -> Vector3: return Models.GPU_AT
func _socket() -> Vector3: return Models.GPU_AT + Models.gpu_socket()


# ---------- touch ----------
func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if e.pressed:
			touches[e.index] = e.position
			if touches.size() == 1: _grab(e.position)
			else:
				_drop(); held = "view"
		else:
			touches.erase(e.index)
			if touches.is_empty(): _drop()
	elif e is InputEventScreenDrag:
		if touches.size() == 2:
			var other := Vector2.ZERO
			for k in touches:
				if k != e.index: other = touches[k]
			var before: float = (touches.get(e.index, e.position) as Vector2).distance_to(other); var after: float = e.position.distance_to(other)
			want.dist = clampf(want.dist * before / maxf(after, 1.0), 38, 150)
			var pan: Vector2 = e.relative * want.dist * 0.0002
			want.at += (cam.basis.x * -pan.x + cam.basis.y * pan.y); want.at = (want.at as Vector3).clamp(Vector3(-20, 0, -8), Vector3(25, 40, 12))
		touches[e.index] = e.position
		if touches.size() == 1: _drag(e.position, e.relative)


func _grab(at: Vector2) -> void:
	held = "view"
	if step == Step.CARD and not seated and _near_card(at): held = "card"
	if step == Step.CABLE and not seated and at.distance_to(cam.unproject_position(plug.global_position + Vector3(0, 0, 1))) < 170: held = "plug"
	if held != "view":
		sfx.play("pick", 8, 0.25)
		var c := card_want.origin if held == "card" else plug_want
		hold_offset = c - _on_plane(at, _reach().z); hold_offset.z = 0.0


func _near_card(at: Vector2) -> bool:
	for i in 9:
		if at.distance_to(cam.unproject_position(card.transform * Vector3(2 + i * 3.5, -2, 7))) < 170: return true
	return false


## Where things are carried: a plane in front of the open side.
func _reach() -> Vector3:
	return _slot() + Vector3(0, 0, 15.5) if held == "card" else _socket() + Vector3(0, 0, 3.4)


func _on_plane(at: Vector2, z: float) -> Vector3:
	var o := cam.project_ray_origin(at); var d := cam.project_ray_normal(at)
	return o + d * ((z - o.z) / d.z)


func _drag(at: Vector2, rel: Vector2) -> void:
	if held == "view":
		want.yaw = clampf(want.yaw - rel.x * 0.005, -1.25, 1.25); want.tilt = clampf(want.tilt + rel.y * 0.004, -0.35, 1.1)
		return
	if held == "": return
	var start := _reach(); var end := _slot() if held == "card" else _socket()
	if not railed:
		var q := _on_plane(at, start.z) + hold_offset
		# the hand lets go of the offset as the part nears its place, so lining up is easy
		var gap := cam.unproject_position(q).distance_to(cam.unproject_position(start))
		if gap < 95:
			railed = true; along = 0.0; sfx.play("tick", 12, 0.35); q = start
		if held == "card": card_want = Transform3D(Basis.IDENTITY, q)
		else: plug_want = q
		return
	# lined up: the finger now pushes it in
	var a := cam.unproject_position(start); var b := cam.unproject_position(end); var dir := b - a
	var len := maxf(dir.length(), 130.0); dir = dir.normalized() if dir.length() > 20 else Vector2.DOWN
	var move := rel.dot(dir) / len
	if move > 0 and along > 0.80: move *= 0.38 # contacts resist near the end
	if move < 0 and along <= 0.001 and rel.length() > 14: # pulled away
		railed = false; hold_offset = Vector3.ZERO; return
	var was := along; along = clampf(along + move, 0.0, 1.0)
	if int(was * 14) != int(along * 14) and along > 0.72: sfx.play("tick", 6, 0.2)
	var p := start.lerp(end, along)
	if held == "card": card_want.origin = p
	else: plug_want = p
	if along >= 1.0: _seat()


func _seat() -> void:
	seated = true
	if held == "card":
		sfx.play("snap", 45, 0.9); held = ""; hint.text = "Clicked in."; tip.visible = false; _solids()
		await get_tree().create_timer(0.9).timeout
		_enter(Step.CABLE)
	else:
		sfx.play("click", 35, 0.8); held = ""; cable.fit_length(plug_want); cable.length *= 1.04; cable.awake = 200; hint.text = "Clicked in, no gap."; tip.visible = false
		await get_tree().create_timer(1.3).timeout
		_enter(Step.POWER)


func _drop() -> void:
	if held == "card" and not railed: card_want = card_free
	if held == "plug" and not railed: plug_want = plug_free
	if railed and not seated and along > 0.4: hint.text = "Not all the way in yet. Keep pushing until it clicks."
	held = ""


# ---------- every frame ----------
func _process(dt: float) -> void:
	var f := 1.0 - exp(-dt * 7.0)
	for k in look: look[k] = look[k].lerp(want[k], f) if look[k] is Vector3 else lerpf(look[k], want[k], f)
	var dir := Basis.from_euler(Vector3(-look.tilt, look.yaw, 0)) * Vector3(0, 0, 1)
	cam.position = look.at + dir * look.dist; cam.look_at(look.at); cam.v_offset = -look.dist * 0.075
	var g := 1.0 - exp(-dt * 20.0)
	card.transform = card.transform.interpolate_with(card_want, g)
	Kit.solid_material().set_shader_parameter("card_at", card.transform * Vector3(15.7, -2.6, 6.6))
	var before := cable.plug_at
	cable.plug_at = cable.plug_at.lerp(plug_want, g); plug.position = cable.plug_at
	if before.distance_squared_to(cable.plug_at) > 1e-6:
		if not seated: cable.fit_length(cable.plug_at)
		cable.awake = 90
	angle += dt * power * 26.0
	for s in spins: s.rotation.z = angle
	for m in Models.glows: m.set_shader_parameter("power", power)
	get_node("Inside").light_energy = power * 5.0; get_node("Inside2").light_energy = power * 5.0
	key.light_energy = lerpf(1.25, 0.62, power); env.ambient_light_energy = lerpf(0.5, 0.34, power) # the room dims so its own lights show
	sfx.hum(power * 0.5)
	_hints(); _measure(dt)


func _hints() -> void:
	hints.grab = Vector2.INF; hints.goal = Vector2.INF; hints.pushed = -1.0
	if seated or step > Step.CABLE: return
	var is_card := step == Step.CARD
	var part := card.transform * Vector3(8, 0, 0.4) if is_card else plug.position + Vector3(0, 0, 1)
	var goal := _slot() + Vector3(8, 0, 0.4) if is_card else _socket()
	if held in ["", "view"]: hints.grab = cam.unproject_position(card.transform * Vector3(15, -2, 7) if is_card else part)
	hints.goal = cam.unproject_position(goal)
	if railed:
		hints.grab = Vector2.INF
		hints.pushed = along; hints.push_from = cam.unproject_position(part); hints.push_to = hints.goal


func _measure(dt: float) -> void:
	if settle > 0: settle -= dt; return
	frames.append(dt); worst = maxf(worst, dt)
	if frames.size() < 45: return
	var sum := 0.0
	for x in frames: sum += x
	fps_text = "%d fps" % roundi(frames.size() / sum); frames.clear()
	speed.text = fps_text + ("  ·  light" if light else "  ·  full")
	report.text = "Your phone: %s\nSpeed: %s, slowest moment %d fps. Tap the number at the top to compare light and full quality." % [RenderingServer.get_video_adapter_name(), fps_text, roundi(1.0 / maxf(worst, 0.001))]


# ---------- pictures for checking, desktop only ----------
func _shots(where: String) -> void:
	var snap := func(n: String):
		look = want.duplicate(true)
		for i in 6: await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [where, n])
	await snap.call("1-card")
	card_want = Transform3D(Basis.IDENTITY, _slot()); card.transform = card_want; _enter(Step.CABLE); _solids(); cable.reset(); await snap.call("2-cable")
	plug_want = _socket(); cable.plug_at = plug_want; cable.fit_length(plug_want)
	for i in 200: cable.step()
	cable.draw(); await snap.call("3-plugged")
	_enter(Step.DONE); power = 1.0; pane.visible = true; pane.position = Vector3(2, 18.9, 13.9); await snap.call("4-on")
	want.at = Vector3(-2, 15, 6); want.yaw = -0.55; want.tilt = -0.2; want.dist = 60.0; pane.visible = false; await snap.call("5-close")
	print("draws %d, triangles %d" % [RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
	get_tree().quit()


## Plays the whole test with a simulated finger and says where it got stuck.
func _try_touch() -> void:
	RenderingServer.render_loop_enabled = false
	for job in [[Step.CARD, func(): return card.transform * Vector3(15, -2, 7)], [Step.CABLE, func(): return plug.position + Vector3(0, 0, 1)]]:
		for i in 90: await get_tree().process_frame
		if step != job[0]: print("TOUCH FAILED at step ", step); get_tree().quit(1); return
		var a := cam.unproject_position(job[1].call()); _finger(a, true)
		if held == "view": print("TOUCH FAILED: grabbed nothing"); get_tree().quit(1); return
		var start := _reach(); var shift := start - (card_want.origin if held == "card" else plug_want)
		var over := _on_plane(a, start.z) + shift; over.z = start.z; var b := cam.unproject_position(over)
		# the finger holds the part by an offset, so walk until it lines up
		for i in 60:
			if railed: break
			var at := a.lerp(b, i / 40.0); _finger_move(at)
			await get_tree().process_frame
		print("lined up: ", railed)
		var u := (cam.unproject_position(_slot() if held == "card" else _socket()) - cam.unproject_position(start)); var n := 0
		print("push length on screen: %d" % u.length())
		u = u.normalized() if u.length() > 20 else Vector2.DOWN
		while not seated and n < 200:
			n += 1; _finger_move(_last + u * 6); await get_tree().process_frame
		print("seated: %s after %d px" % [seated, n * 6]); _finger(_last, false)
		await get_tree().create_timer(1.6).timeout
	var worst_bend := 0.0
	for i in range(2, Cable.N - 2): worst_bend = maxf(worst_bend, (cable.p[i] - cable.p[i - 1]).angle_to(cable.p[i + 1] - cable.p[i]))
	print("step %d, sharpest bend %d degrees, furthest out %.1f cm" % [step, rad_to_deg(worst_bend), Array(cable.p).map(func(q): return q.z).max()])
	_pressed(); await get_tree().create_timer(3).timeout
	print("TOUCH OK" if step == Step.DONE and power > 0.99 else "TOUCH FAILED at power"); get_tree().quit()


var _last := Vector2.ZERO
func _finger(at: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new(); e.position = at; e.pressed = down; _last = at; _unhandled_input(e)
func _finger_move(at: Vector2) -> void:
	var e := InputEventScreenDrag.new(); e.position = at; e.relative = at - _last; _last = at; _unhandled_input(e)
