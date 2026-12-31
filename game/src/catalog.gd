class_name Catalog
## The list of all parts of one kind, with a picture, the price and, on a tap, everything about it.

const SORTS := {"cpu": "Benchmark", "gpu": "Benchmark", "ram": "Speed", "cooler": "Cooling", "psu": "Power", "case": "Air", "drive": "Speed", "fan": "Air", "disk": "Room", "roof": "Air"}
const BAR := Color("8fd8ff")
static var by_price := true


static func money(n: int) -> String: return "free" if n == 0 else "€%s" % Parts._dots(n)


## Opens the list. on_choose gets the id, or "" when the player goes back without choosing.
## more: budget (euros left, below 0 for no limit), title, button ("Choose" or "Buy"), pick (the PC it is for),
## fits (true: parts that don't fit that PC can't be chosen, and say why), words (a line under the title).
static func open(g, role: String, current: String, on_choose: Callable, more := {}) -> void:
	var v := Screens._sheet(g); var budget: int = more.get("budget", -1); var pc: Dictionary = Parts.whole(more.get("pick", Parts.pick))
	Screens._label_in(g, v, 64, 700, Screens.PALE, more.get("title", Parts.TITLES[role]))
	var words: String = more.get("words", "Tap one to see more." if budget < 0 else "%s left to spend. Tap one to see more." % money(budget) if budget > 0 else "No money left.")
	Screens._label_in(g, v, 38, 500, Color("b9c7cc"), words)
	var ids: Array = Parts.LIST[role].keys(); var sortable := SORTS.has(role)
	ids.sort_custom(func(a, b):
		if by_price or not sortable: return Parts.price(role, a) < Parts.price(role, b)
		return _best(role, a) > _best(role, b))
	if sortable:
		var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 16); v.add_child(h)
		for way in [true, false]:
			var b := Screens._button(g, h, "ByPrice" if way else "ByBest", "Cheapest first" if way else {"Benchmark": "Fastest first", "Speed": "Fastest first", "Cooling": "Coolest first", "Power": "Strongest first", "Air": "Most air first", "Room": "Most room first"}[SORTS[role]], false, func(): by_price = way; g.sfx.play("click", 12, 0.4); open(g, role, current, on_choose, more))
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			if way == by_price: b.add_theme_stylebox_override("normal", g._flat(Color("2c525d"), 34))
	var list := Screens._scroll(v); var shown := [null]
	for id: String in ids: _row(g, list, role, id, id == current, budget, pc, on_choose, more, shown)
	Screens._button(g, v, "Back", "Back", false, func(): on_choose.call(""))
	# start where the part you have now is
	var now := list.get_node_or_null(current) as Control
	if now: (func(): if is_instance_valid(now): (list.get_parent() as ScrollContainer).scroll_vertical = int(now.position.y) - 200).call_deferred()


static func _best(role: String, id: String) -> float: var q := Parts.bars(role, id); return 0.0 if q.is_empty() else q[0][1]


## Picture, name and price. Also used by other pages.
static func head(g, into: Control, role: String, id: String, small: String, price: String, price_color := Screens.PALE, size := 150) -> VBoxContainer:
	var h := HBoxContainer.new(); h.mouse_filter = Control.MOUSE_FILTER_IGNORE; h.add_theme_constant_override("separation", 26); into.add_child(h)
	var under := PanelContainer.new(); var sb := StyleBoxFlat.new(); sb.bg_color = Color("3b525a"); sb.set_corner_radius_all(18); sb.set_content_margin_all(6); under.add_theme_stylebox_override("panel", sb); under.size_flags_vertical = Control.SIZE_SHRINK_CENTER; under.mouse_filter = Control.MOUSE_FILTER_IGNORE; h.add_child(under)
	var t := TextureRect.new(); t.texture = Icons.of(role, id); t.custom_minimum_size = Vector2(size, size); t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; t.size_flags_vertical = Control.SIZE_SHRINK_CENTER; t.mouse_filter = Control.MOUSE_FILTER_IGNORE; under.add_child(t)
	var v := VBoxContainer.new(); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; v.size_flags_vertical = Control.SIZE_SHRINK_CENTER; v.mouse_filter = Control.MOUSE_FILTER_IGNORE; v.add_theme_constant_override("separation", 2); h.add_child(v)
	if small != "": Screens._label_in(g, v, 32, 600, Screens.GREY, small)
	Screens._label_in(g, v, 42, 700, Screens.PALE, Models.brand(id)); Screens._label_in(g, v, 32, 500, Color("b9c7cc"), Parts.spec(role, id))
	if price != "":
		var p := Screens._label_in(g, h, 42, 700, price_color, price); p.autowrap_mode = TextServer.AUTOWRAP_OFF; p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return v


static func _row(g, list: Control, role: String, id: String, mine: bool, budget: int, pc: Dictionary, on_choose: Callable, more: Dictionary, shown: Array) -> void:
	var cost := Parts.price(role, id); var dear := budget >= 0 and cost > budget; var why := ""
	if more.get("fits", false):
		var t := pc.duplicate(); t[role] = id; var was := Parts.check(pc).filter(func(q): return q[1]).size()
		var bad := Parts.check(t).filter(func(q): return q[1])
		if bad.size() > was or (bad.size() > 0 and was == 0): why = bad[0][2]
	var open_row := [Callable()]
	var body := Screens._card(g, list, id, mine, func(): open_row[0].call())
	var top := head(g, body, role, id, "In this PC now" if mine else "", money(cost), Screens.BAD if dear else Screens.PALE)
	if why != "": Screens._label_in(g, top, 32, 600, Screens.BAD, "Doesn’t fit this PC")
	open_row[0] = func():
		var was_open: bool = shown[0] != null and is_instance_valid(shown[0]) and shown[0].get_parent() == body
		if shown[0] != null and is_instance_valid(shown[0]): shown[0].get_parent().remove_child(shown[0]); shown[0].queue_free()
		shown[0] = null
		if was_open: return
		shown[0] = _details(g, body, role, id, pc)
		if why != "": Screens._label_in(g, shown[0], 36, 600, Screens.BAD, why)
		elif dear: Screens._label_in(g, shown[0], 36, 600, Screens.BAD, "That is %s more than there is to spend." % money(cost - budget))
		var b := Screens._button(g, shown[0], "Choose", more.get("button", "Choose this one"), true, func(): g.sfx.play("click", 15, 0.5); on_choose.call(id))
		b.disabled = why != "" or dear
		if b.disabled: b.modulate.a = 0.35
		# once it has its size, bring all of it into view
		await list.get_tree().process_frame
		if is_instance_valid(body) and body.is_inside_tree(): (list.get_parent() as ScrollContainer).ensure_control_visible(body.get_parent())


static func _details(g, into: Control, role: String, id: String, pc: Dictionary) -> VBoxContainer:
	var v := VBoxContainer.new(); v.name = "Details"; v.mouse_filter = Control.MOUSE_FILTER_IGNORE; v.add_theme_constant_override("separation", 14); into.add_child(v)
	Screens._label_in(g, v, 38, 500, Color("e3e6e2"), Parts.LIST[role][id].note + ".")
	for q in Parts.bars(role, id): _bar(g, v, q[0], q[1], q[2])
	for q in Parts.facts(role, id): line(g, v, q[0], q[1])
	if role in ["cpu", "gpu", "cooler", "case", "fan", "roof"]: # what it would do in the PC at hand
		var t := pc.duplicate(); t[role] = id
		if Parts.fits(t):
			var o := Perf.of(t)
			line(g, v, "In this PC", "%s points, about %d fps" % [Parts._dots(o.score), o.fps] if role in ["cpu", "gpu"] else "processor %d °C, %d dB" % [o.cpu_c, o.noise], BAR)
	return v


## Name on the left, value on the right.
static func line(g, into: Control, what: String, value: String, color := Screens.PALE) -> void:
	var h := HBoxContainer.new(); h.mouse_filter = Control.MOUSE_FILTER_IGNORE; h.add_theme_constant_override("separation", 20); into.add_child(h)
	Screens._label_in(g, h, 34, 500, Screens.GREY, what).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var l := Screens._label_in(g, h, 34, 600, color, value); l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; l.size_flags_stretch_ratio = 1.25; l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


static func _bar(g, into: Control, what: String, part: float, value: String) -> void:
	line(g, into, what, value)
	var back := Panel.new(); back.custom_minimum_size = Vector2(0, 16); back.mouse_filter = Control.MOUSE_FILTER_IGNORE; into.add_child(back)
	var a := StyleBoxFlat.new(); a.bg_color = Color("0b1518"); a.set_corner_radius_all(8); back.add_theme_stylebox_override("panel", a)
	var full := Panel.new(); full.anchor_right = clampf(part, 0.04, 1.0); full.anchor_bottom = 1.0; full.mouse_filter = Control.MOUSE_FILTER_IGNORE; back.add_child(full)
	var b := StyleBoxFlat.new(); b.bg_color = BAR; b.set_corner_radius_all(8); full.add_theme_stylebox_override("panel", b)
