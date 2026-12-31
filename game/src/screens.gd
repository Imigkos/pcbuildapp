class_name Screens
## Full pages: choosing the parts, and the list at the end.

const BLUE := Color("8fd8ff")
const PALE := Color("f3f6f6")
const GREY := Color("93a5ab")
const BAD := Color("ff8f6b")
const WARN := Color("ffcf7a")


static func _sheet(g) -> VBoxContainer:
	g.close_page()
	var back := Panel.new(); var sb := StyleBoxFlat.new(); sb.bg_color = Color("0b1518"); back.add_theme_stylebox_override("panel", sb); back.set_anchors_preset(Control.PRESET_FULL_RECT); g.root_ui.add_child(back); g.page = back
	var v := VBoxContainer.new(); v.set_anchors_preset(Control.PRESET_FULL_RECT); v.offset_left = 60; v.offset_right = -60; v.offset_top = 130; v.offset_bottom = -90; v.add_theme_constant_override("separation", 22); back.add_child(v)
	return v


static func _scroll(v: VBoxContainer) -> VBoxContainer:
	var s := ScrollContainer.new(); s.size_flags_vertical = Control.SIZE_EXPAND_FILL; s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; s.scroll_deadzone = 24; v.add_child(s)
	var inside := VBoxContainer.new(); inside.size_flags_horizontal = Control.SIZE_EXPAND_FILL; inside.add_theme_constant_override("separation", 14); s.add_child(inside); return inside


## A row you can tap: small word, name, details. Lets a drag through so the list still scrolls.
static func _row(g, into: Control, id: String, small: String, name: String, more: String, note: String, note_color: Color, strong: bool, does: Callable) -> void:
	var p := PanelContainer.new(); var sb: StyleBoxFlat = g._flat(Color("18272c") if not strong else Color("20383f"), 22); sb.content_margin_left = 32; sb.content_margin_right = 32; sb.content_margin_top = 18; sb.content_margin_bottom = 18
	if strong: sb.border_color = Color("ff7a4f"); sb.set_border_width_all(4)
	p.add_theme_stylebox_override("panel", sb); p.mouse_filter = Control.MOUSE_FILTER_PASS; p.name = id; into.add_child(p)
	var v := VBoxContainer.new(); v.mouse_filter = Control.MOUSE_FILTER_IGNORE; v.add_theme_constant_override("separation", 4); p.add_child(v)
	if small != "": g._label(v, 32, 600, GREY).text = small
	g._label(v, 44, 700, PALE).text = name
	if more != "": g._label(v, 33, 500, Color("b9c7cc")).text = more
	if note != "": g._label(v, 34, 600, note_color).text = note
	p.set_meta("tap", does); var from := [Vector2.INF]
	p.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed: from[0] = e.global_position
			elif from[0].distance_to(e.global_position) < 28: g.sfx.play("click", 12, 0.4); does.call())


static func _button(g, into: Control, id: String, words: String, strong: bool, does: Callable) -> Button:
	var b := Button.new(); b.name = id; b.text = words; b.focus_mode = Control.FOCUS_NONE; b.custom_minimum_size = Vector2(0, 140 if strong else 104); b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.add_theme_font_override("font", Models.type(700 if strong else 600)); b.add_theme_font_size_override("font_size", 48 if strong else 42)
	for s in ["font_color", "font_hover_color", "font_pressed_color"]: b.add_theme_color_override(s, Color("1a1412") if strong else Color("dfe6e4"))
	for s in ["normal", "hover", "pressed"]: b.add_theme_stylebox_override(s, g._flat(Color("ff7a4f") if strong else Color(0.16, 0.24, 0.27, 0.85), 34))
	b.pressed.connect(does); into.add_child(b); return b


## The list of seven parts. What doesn't fit is only said once you ask, as in a shop that lets you buy anything.
static func shop(g, pick: Dictionary, checked := false) -> void:
	var v := _sheet(g); var found := Parts.check(pick) if checked else []; var bad := found.any(func(q): return q[1])
	g._label(v, 64, 700, PALE).text = "Choose your parts"
	g._label(v, 38, 500, Color("b9c7cc")).text = "Read what’s on each box, then check that it all fits together." if not checked else "Something doesn’t fit. Change it and check again." if bad else "It all fits."
	var list := _scroll(v)
	for r in Parts.ROLES:
		var mine := found.filter(func(q): return q[0] == r); var words := "\n".join(PackedStringArray(mine.map(func(q): return q[2]))); var worst := mine.any(func(q): return q[1])
		_row(g, list, r, Parts.TITLES[r], Models.brand(pick[r]), Parts.spec(r, pick[r]), words, BAD if worst else WARN, false, func(): options(g, pick, r))
	if checked and not bad: _button(g, v, "Go", "Build this PC", true, func(): g.close_page(); g.begin_with(pick))
	else: _button(g, v, "Go", "Check that it fits", true, func(): shop(g, pick, true))
	_button(g, v, "Back", "Back", false, func(): g.close_page(); g.buttons())


static func options(g, pick: Dictionary, role: String) -> void:
	var v := _sheet(g); g._label(v, 64, 700, PALE).text = Parts.TITLES[role]
	var list := _scroll(v)
	for id in Parts.LIST[role]:
		_row(g, list, id, "", Models.brand(id), Parts.spec(role, id), "", GREY, id == pick[role], func(): var q := pick.duplicate(); q[role] = id; shop(g, q))
	_button(g, v, "Back", "Back", false, func(): shop(g, pick))


## What is still wrong with the finished PC and, after practice, everything that went wrong on the way.
static func report(g, left: Array, missed: Dictionary, practice: bool) -> void:
	var v := _sheet(g); var clean := left.is_empty() and missed.is_empty()
	g._label(v, 64, 700, PALE).text = "What you missed" if not clean else "Nothing missed"
	var list := _scroll(v)
	if clean: g._label(list, 42, 500, Color("8ff0b8")).text = "You built it from memory without one mistake. You’re ready for a real one."
	if not left.is_empty():
		g._label(list, 40, 700, BAD).text = "Still wrong in the finished PC"
		for q in left: g._label(list, 40, 500, PALE).text = "•  " + q
	if practice and not missed.is_empty():
		g._label(list, 40, 700, WARN).text = "On the way"
		for q in missed: g._label(list, 38, 500, Color("cfd8d8")).text = "•  " + q + ("" if missed[q] < 2 else "  (%d times)" % missed[q])
	_button(g, v, "Go", "Done", true, func(): g.close_page())
