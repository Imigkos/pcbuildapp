class_name Workshop
extends RefCounted
## The pages of the workshop and what happens between them: take a job, work on it at the bench, buy, fit, hand it over.
## The rules and the money are in shop.gd, the hand work of changing a part in swap.gd.

const PALE := Screens.PALE
const SOFT := Color("b9c7cc")
const GREY := Screens.GREY
const GOLD := Color("ffcf7a")
const GREEN := Color("8ff0b8")
const KIND := {"repair": "Repair", "upgrade": "Upgrade", "build": "New PC"}

var g: Node3D
var shop := Shop.new()
var spare_time := {} ## stands in for a job when somebody only practises finding faults


func setup(game: Node3D) -> void: g = game; shop.load_all()

func job() -> Dictionary: return g.job


# ---------- small pieces ----------
func _text(into: Control, size: int, weight: int, color: Color, words: String) -> Label:
	var l: Label = g._label(into, size, weight, color); l.text = words; return l

func _card(into: Control, id: String, color: Color, does := Callable()) -> VBoxContainer:
	var p := PanelContainer.new(); p.name = id; var sb: StyleBoxFlat = g._flat(color, 26); sb.content_margin_left = 32; sb.content_margin_right = 32; sb.content_margin_top = 24; sb.content_margin_bottom = 24
	p.add_theme_stylebox_override("panel", sb); p.mouse_filter = Control.MOUSE_FILTER_PASS; into.add_child(p)
	var v := VBoxContainer.new(); v.mouse_filter = Control.MOUSE_FILTER_IGNORE; v.add_theme_constant_override("separation", 8); p.add_child(v)
	if does.is_valid(): _tappable(p, does)
	return v

static func _low(role: String) -> String: return "SSD" if role == "drive" else _title(role).to_lower()
static func _title(role: String) -> String: return "Back fan" if role == "fan" else Parts.TITLES.get(role, role)

func _tappable(p: Control, does: Callable) -> void:
	p.set_meta("tap", does); var from := [Vector2.INF]
	p.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed: from[0] = e.global_position
			elif from[0].distance_to(e.global_position) < 28: g.sfx.play("click", 12, 0.4); does.call())

func _pair(into: Control, left: String, right: String, color := PALE, size := 40) -> void:
	var h := HBoxContainer.new(); h.mouse_filter = Control.MOUSE_FILTER_IGNORE; into.add_child(h)
	var a := _text(h, size, 500, SOFT, left); a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var b := _text(h, size, 700, color, right); b.autowrap_mode = TextServer.AUTOWRAP_OFF; b.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

static func _points(n: int) -> String: return Parts._dots(n) + " points"

## Five stars drawn as shapes, because the typeface has none.
class Stars:
	extends Control
	var n := 0.0
	var big := 44.0
	func _init(value: float, size_ := 44.0) -> void: n = value; big = size_; custom_minimum_size = Vector2(big * 5.6, big); mouse_filter = MOUSE_FILTER_IGNORE
	func _draw() -> void:
		for i in 5:
			var p := PackedVector2Array(); var c := Vector2(big * (0.5 + i * 1.12), big * 0.5)
			for k in 10: p.append(c + Vector2.from_angle(-PI / 2 + k * PI / 5) * big * (0.5 if k % 2 == 0 else 0.21))
			draw_colored_polygon(p, Color("ffcf7a") if i + 0.5 <= n else Color("33464d"))

func _photo(j: Dictionary) -> Texture2D:
	var f := Shop.photo(j)
	if not FileAccess.file_exists(f): return null
	var i := Image.load_from_file(f); return ImageTexture.create_from_image(i) if i else null

func _picture(into: Control, j: Dictionary, tall: float) -> void:
	var t := _photo(j)
	if t == null: return
	var r := TextureRect.new(); r.texture = t; r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; r.custom_minimum_size = Vector2(0, tall); r.mouse_filter = Control.MOUSE_FILTER_IGNORE; r.clip_contents = true; into.add_child(r)

func _building(j: Dictionary) -> bool: return j.get("kind") == "build" and j.step < g.build.steps.size()

func status(j: Dictionary) -> String:
	if j.kind == "build" and j.bought.is_empty(): return "Parts not chosen yet"
	if _building(j): return "Building: step %d of %d" % [maxi(j.step, 0) + 1, g.build.steps.size()]
	if not j.fit.is_empty() or not j.route.is_empty(): return "A part is half fitted"
	if j.ran: return "Ready to hand over"
	return "On the bench" if j.started else "Not looked at yet"


# ---------- the workshop ----------
func open() -> void:
	if not g.job.is_empty(): keep()
	g.job = {}; g.act = null; g.queue.clear(); g.route.clear(); g._power_now(0.0); g.see(false); shop.save()
	var v := Screens._sheet(g); var top := HBoxContainer.new(); v.add_child(top)
	var name := _text(top, 64, 700, PALE, "Your workshop"); name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var m := _text(top, 60, 700, GREEN, "€%d" % shop.money); m.autowrap_mode = TextServer.AUTOWRAP_OFF; m.name = "Money"
	if shop.stars.is_empty(): _text(v, 38, 500, SOFT, "Take a job, find the fault, buy the part, fit it, and get paid.")
	else:
		var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 24); v.add_child(h); h.add_child(Stars.new(shop.rating()))
		_text(h, 38, 500, SOFT, "%d job%s done" % [shop.done, "" if shop.done == 1 else "s"]).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var n := shop.level(); _pair(v, Shop.LEVELS[n][1], "")
		if n + 1 < Shop.LEVELS.size():
			var from: int = Shop.LEVELS[n][0]; var to: int = Shop.LEVELS[n + 1][0]; var bar := ProgressBar.new(); bar.show_percentage = false; bar.min_value = from; bar.max_value = to; bar.value = shop.good; bar.custom_minimum_size = Vector2(0, 14); bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
			for q in [["background", Color("20333a")], ["fill", GOLD]]: var sb := StyleBoxFlat.new(); sb.bg_color = q[1]; sb.set_corner_radius_all(7); bar.add_theme_stylebox_override(q[0], sb)
			v.add_child(bar); _text(v, 34, 500, GREY, "Next: " + Shop.LEVELS[n + 1][2])
	var list := Screens._scroll(v)
	_shelf(list)
	_text(list, 44, 700, PALE, "Waiting for you")
	for j in shop.offers:
		var c := _card(list, "Offer%d" % j.id, Color("18272c"), func(): client(j))
		_pair(c, "%s  ·  %s" % [j.who, KIND[j.kind]], "up to " + Catalog.money(j.budget), GOLD)
		_text(c, 42, 500, PALE, "“%s”" % j.say)
	if not shop.driver:
		var c := _card(list, "Driver", Color("131f23"), _buy_driver); _pair(c, "Electric screwdriver", "€%d" % Shop.DRIVER_COST, PALE if shop.money >= Shop.DRIVER_COST else GREY); _text(c, 36, 500, GREY, "Turns every screw in half the time.")
	if not shop.shelf.is_empty():
		_text(list, 44, 700, PALE, "Your spare parts")
		for q in shop.shelf: _text(list, 38, 500, SOFT, "%s: %s" % [Parts.TITLES.get(q[0], q[0].capitalize()), Models.brand(q[1])])
	Screens._button(g, v, "Back", "Back to the start", false, func(): g.get_tree().reload_current_scene())


## The two spaces side by side, each with a picture of the PC that stands there, on one wooden board.
func _shelf(list: Control) -> void:
	var box := VBoxContainer.new(); box.add_theme_constant_override("separation", 0); list.add_child(box)
	var row := HBoxContainer.new(); row.add_theme_constant_override("separation", 24); box.add_child(row)
	for i in 2:
		var j: Dictionary = shop.jobs[i]; var does := Callable()
		if i >= shop.spaces: does = _buy_space
		elif not j.is_empty(): does = func(): show_job(j)
		var c := _card(row, "Space%d" % i, Color("1b2d33") if not j.is_empty() else Color("111c20"), does)
		var p: Control = c.get_parent(); p.size_flags_horizontal = Control.SIZE_EXPAND_FILL; p.custom_minimum_size = Vector2(0, 640 if shop.jobs.any(func(q): return not q.is_empty()) else 300); p.size_flags_stretch_ratio = 1.0; c.custom_minimum_size.x = 10
		if not j.is_empty():
			_picture(c, j, 400); _text(c, 44, 700, PALE, j.who); _text(c, 35, 600, GREEN if j.ran else GOLD, status(j))
		elif i < shop.spaces: _text(c, 44, 700, GREY, "Free space"); _text(c, 35, 500, GREY, "Pick a client below.")
		else: _text(c, 44, 700, GREY, "A second space"); _text(c, 35, 500, GREY, "Work on two PCs at once."); _text(c, 46, 700, PALE if shop.money >= Shop.SPACE_COST else GREY, "€%d" % Shop.SPACE_COST)
	var wood := TextureRect.new(); wood.texture = preload("res://assets/wood.png"); wood.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; wood.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED; wood.custom_minimum_size = Vector2(0, 26); wood.clip_contents = true; wood.mouse_filter = Control.MOUSE_FILTER_IGNORE; box.add_child(wood)

func _buy_space() -> void:
	if shop.buy_space(): g.sfx.play("thunk", 30, 0.8); open()
	else: g.sfx.play("no", 60, 0.6)

func _buy_driver() -> void:
	if shop.buy_driver(): g.sfx.play("thunk", 30, 0.8); open()
	else: g.sfx.play("no", 60, 0.6)


# ---------- one client ----------
func _head(v: Control, j: Dictionary) -> void:
	_text(v, 64, 700, PALE, j.who); _text(v, 46, 500, PALE, "“%s”" % j.say)

## The parts of a PC with their pictures. A tap unfolds what is known about one.
func _parts(list: Control, j: Dictionary) -> void:
	for r in Parts.ROLES:
		var new: bool = j.bought.any(func(q): return q.role == r and q.id == j.pick[r]); var open_now := [null]; var body := [null]
		body[0] = Screens._card(g, list, "Part" + r, false, func():
			if open_now[0] != null and is_instance_valid(open_now[0]): open_now[0].queue_free(); open_now[0] = null
			else: open_now[0] = Catalog._details(g, body[0], r, j.pick[r], j.pick))
		Catalog.head(g, body[0], r, j.pick[r], Parts.TITLES[r], "new" if new else "", GREEN, 110)

func client(j: Dictionary) -> void:
	var v := Screens._sheet(g); _head(v, j); var list := Screens._scroll(v)
	var c := _card(list, "Deal", Color("18272c")); _pair(c, "Can spend on parts", "€%d" % j.budget, GOLD); _pair(c, "Pays you for the work", "€%d" % j.fee, GREEN)
	if j.need.has("score"): _pair(c, "Benchmark", _points(j.need.score))
	if j.need.has("tb"): _pair(c, "Second drive", "%s or more" % Parts._room(j.need.tb))
	if j.need.has("noise"): _pair(c, "At most", "%d dB" % j.need.noise)
	if j.kind == "repair": _text(list, 38, 500, GOLD, "Be sure before you buy. If a part wasn’t broken, you pay for the new one yourself.")
	if j.kind == "build": _text(list, 40, 500, SOFT, "You choose every part, build it by hand and hand it over running.")
	else: _text(list, 44, 700, PALE, "The PC"); _parts(list, j)
	if shop.free_space() >= 0: Screens._button(g, v, "Go", "Take the job", true, func(): _accept(j))
	else: _text(v, 40, 600, GOLD, "No free space. Finish the PC you have first" + (", or buy a second space." if shop.spaces < 2 else "."))
	Screens._button(g, v, "Back", "Back", false, open)

func _accept(j: Dictionary) -> void:
	if not shop.take(j): return
	if j.kind != "build": await _snapshot(j)
	show_job(j)


func show_job(j: Dictionary) -> void:
	g.see(false); var v := Screens._sheet(g); _head(v, j); var list := Screens._scroll(v); _picture(list, j, 620)
	var c := _card(list, "Deal", Color("18272c")); _pair(c, status(j), "")
	_pair(c, "Left to spend", "€%d of €%d" % [maxi(Shop.left(j), 0), j.budget], GOLD)
	if j.need.has("score"): _pair(c, "Benchmark wanted", _points(j.need.score))
	if j.started: var n: int = j.get("points", 0); _pair(c, "Benchmark", _points(n) if n > 0 else "stopped halfway" if n < 0 else "not tested yet", PALE if n >= 0 else Screens.BAD)
	if j.need.has("tb"): _pair(c, "Second drive", "%s or more" % Parts._room(j.need.tb))
	if j.need.has("noise"): _pair(c, "At most", "%d dB" % j.need.noise)
	if j.get("clue", "") != "":
		if j.get("asked", false): _text(list, 42, 500, GOLD, "“%s”" % j.clue)
		else: Screens._button(g, list, "Ask", "Ask how it began", false, func(): j.asked = true; shop.save(); show_job(j))
	var chosen: bool = j.kind != "build" or not j.bought.is_empty()
	if chosen: _text(list, 44, 700, PALE, "The PC"); _parts(list, j)
	if not chosen: Screens._button(g, v, "Go", "Choose the parts", true, func(): choose(j, _start_with()))
	elif j.ran: Screens._button(g, v, "Hand", "Hand it over to %s" % j.who, true, func(): hand_over(j)); Screens._button(g, v, "Go", "Back to the bench", false, func(): start(j))
	else:
		Screens._button(g, v, "Go", "Work on it", true, func(): start(j))
	if not j.ran: Screens._button(g, v, "Drop", "Give it back unfinished" if j.started else "Say no to this job", false, func(): give_up(j))
	Screens._button(g, v, "Back", "Back to the workshop", false, open)


func give_up(j: Dictionary) -> void:
	var v := Screens._sheet(g); _text(v, 64, 700, PALE, "Give it back?"); var gap := Control.new(); gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_text(v, 44, 500, SOFT, "%s takes the PC home as it is. You don’t get paid%s." % [j.who, " and your rating goes down" if j.started else ""]); v.add_child(gap)
	Screens._button(g, v, "Go", "Yes, give it back", true, func(): shop.give_up(j); open())
	Screens._button(g, v, "Back", "No, keep it", false, func(): show_job(j))


# ---------- choosing a whole PC ----------
## A cheap PC that fits together. Making it good enough for the money is the player's part.
func _start_with() -> Dictionary:
	var all := Parts.samples(); all.sort_custom(func(a, b): return Parts.cost(a) < Parts.cost(b)); return all[0]

func choose(j: Dictionary, pick: Dictionary, checked := false) -> void:
	var v := Screens._sheet(g); var found := Parts.check(pick) if checked else []; var sum := Parts.cost(pick); var over: bool = sum > j.budget; var bad := found.any(func(q): return q[1])
	_text(v, 60, 700, PALE, "A PC for %s" % j.who)
	_text(v, 38, 500, SOFT, "“%s”" % j.say)
	_pair(v, "All parts together", "%s of %s" % [Catalog.money(sum), Catalog.money(j.budget)], Screens.BAD if over else GREEN, 46)
	if checked and not bad: _pair(v, "About", "%s%s" % [_points(Shop.score(pick)), ", %d dB" % roundi(Perf.of(pick).noise) if j.need.has("noise") else ""], PALE, 46)
	var list := Screens._scroll(v)
	for r in Parts.ROLES:
		var mine := found.filter(func(q): return q[0] == r); var worst := mine.any(func(q): return q[1]); var n := Parts.fans_in(pick) if r == "fan" else 1; var eur := Shop.price(r, pick[r]) * n
		var body := Screens._card(g, list, r, false, func(): Catalog.open(g, r, pick[r], func(id): var q := pick.duplicate(); if id != "": q[r] = id; choose(j, q), {"budget": (j.budget - sum + eur) / n, "pick": pick, "words": "€%d of €%d left for this." % [maxi(j.budget - sum + eur, 0), j.budget]}))
		var top := Catalog.head(g, body, r, pick[r], Parts.TITLES[r] + ("  ·  %d of them" % n if n > 1 else ""), Catalog.money(eur))
		if not mine.is_empty(): _text(top, 34, 600, Screens.BAD if worst else Screens.WARN, "\n".join(PackedStringArray(mine.map(func(q): return q[2]))))
	if checked and not bad and not over: Screens._button(g, v, "Go", "Buy them for €%d" % sum, true, func():
		j.pick = pick.duplicate(); j.was = pick.duplicate(); j.bought = [{"role": "all", "id": "", "eur": sum, "you": 0, "needed": true, "old": ""}]; j.step = 0; shop.save(); g.sfx.play("thunk", 30, 0.8); start(j))
	else: Screens._button(g, v, "Go", "Check that it fits", true, func(): choose(j, pick, true))
	if checked and over: _text(v, 38, 600, Screens.BAD, "That is %s more than %s can spend. Choose something cheaper." % [Catalog.money(sum - j.budget), j.who]); v.move_child(v.get_child(v.get_child_count() - 1), v.get_child_count() - 2)
	Screens._button(g, v, "Back", "Back", false, func(): show_job(j))


# ---------- at the bench ----------
func keep() -> void:
	var j: Dictionary = g.job
	if (j.kind == "build" and _building(j)) or not g.route.is_empty(): j.step = maxi(g.index, 0)
	j.route = g.route.duplicate(); shop.save()

func start(j: Dictionary) -> void:
	g.close_page(); g.see(true); g.job = j; g.practice = false; g.missed = {}; g.finished = false; j.started = true; g.queue.clear(); g.route = j.route.duplicate()
	Parts.apply(j.pick); g.faults.made = j.made; g.faults.broken = j.broken
	if _building(j) or not g.route.is_empty(): g.hunting = false; g.start_at(maxi(j.step, 0))
	else: bench()
	if not j.fit.is_empty(): _fit(j)

## The finished PC, open and switched off, ready to be tried.
func bench() -> void:
	var j: Dictionary = g.job; g.hunting = j.is_empty() or not _building(j); g.start_at(0, "First start")
	for a in g.build.steps[g.index].acts.slice(0, 2): a.finish()
	if g.hunting: g.count.text = ""; _no_line()
	_try()

## The line at the top counts the steps of a whole build, so it goes away when there are none.
func _no_line() -> void: g.create_tween().tween_property(g.line, "size:x", 0.0, 0.5)

## A finished benchmark. The client's page shows what it reached.
func tested(result: Dictionary) -> void:
	if g.job.is_empty(): return
	g.job.points = int(result.score) if result.get("done", false) else -1; shop.save()

func _try() -> void:
	g.act_i = 2; g._begin(); var j: Dictionary = g.job
	g.title.text = "Find the fault" if j.is_empty() or j.kind == "repair" else "Upgrade for " + j.who if j.kind == "upgrade" else "First start"
	if not j.is_empty(): g.tip.text = "“%s”" % j.say
	g.act.hint = "Press the power button on top of the case."; g.act.begin()

## Leaving the bench in the middle. The PC goes back to its space as it is.
func leave() -> void: var j: Dictionary = g.job; keep(); g.act = null; g.queue.clear(); open_job(j)
func open_job(j: Dictionary) -> void: g.job = {}; g.route.clear(); show_job(j)

## The PC starts and nobody touches it any more: back to the client's page.
func finished() -> void:
	var j: Dictionary = g.job; j.ran = true
	if j.kind == "build" and g.index >= g.build.steps.size(): j.step = g.index
	g.route.clear(); keep(); g.job = {}; await _snapshot(j); show_job(j)


## The electric screwdriver, once you own it. Thumbscrews are still turned by hand.
func tools(a) -> void:
	if shop.driver and not g.job.is_empty() and a is Acts.Screws and not a.fingers and not a.has_meta("quick"): a.speed *= 2.0; a.set_meta("quick", true)


# ---------- replacing a part ----------
## Which part? The PC doesn't tell; the player has to know.
func replace_part() -> void:
	var j: Dictionary = g.job; var v := Screens._sheet(g); _text(v, 64, 700, PALE, "Which part do you want to replace?")
	if not j.is_empty(): _pair(v, "Left to spend", "€%d" % maxi(Shop.left(j), 0), GOLD); _pair(v, "Your own money", "€%d" % shop.money, GREEN)
	var list := Screens._scroll(v)
	for q in shop.shelf if not j.is_empty() else []:
		if Shop.why_not(j.pick, q[0], q[1]) == "": Catalog.head(g, Screens._card(g, list, "Spare" + q[0], true, func(): _confirm(j, q[0], q[1], func(id): _begin_fit(q[0], id))), q[0], q[1], "A spare from your shelf", "free", GREEN)
	for r in Shop.SWAPS: Catalog.head(g, Screens._card(g, list, r, false, func(): replace(r)), r, Parts.pick[r], _title(r), "")
	var c := Screens._card(g, list, "paste", false, func(): replace("paste")); _pair(c, "Fresh paste for the cooler", "€%d" % Shop.PASTE_COST); _text(c, 34, 500, GREY, "Take the cooler off, clean it and put it back on.")
	Screens._button(g, v, "Back", "Back", false, func(): g.close_page())

## Buy a part for the PC on the bench. done gets its id, or "" when nothing was bought.
func buy(role: String, done: Callable) -> void:
	var j: Dictionary = g.job; var given: String = Parts.pick.get(role, role)
	if j.is_empty() or not Parts.LIST.has(role):
		if j.is_empty() or shop.buy(j, role, given, Shop.PASTE_COST if role == "paste" else Shop.price(role, given)): g.close_page(); done.call(given)
		else: _refuse("That costs more than there is left, and you can’t pay the rest yourself.")
		return
	var left := maxi(Shop.left(j), 0)
	Catalog.open(g, role, given, func(id: String):
		if id == "": g.close_page(); done.call("")
		else: _confirm(j, role, id, done),
		{"budget": left + shop.money, "fits": true, "pick": j.pick, "title": "New memory" if role == "ram" else "Roof fans" if role == "roof" else ("A new " if role == "drive" else "A new ") + _low(role), "words": "€%d left from %s. Anything above that comes out of your own €%d." % [left, j.who, shop.money], "button": "Take this one"})

func _refuse(t: String) -> void:
	g.sfx.play("no", 60, 0.6); var old := g.page.find_child("Why", true, false) as Label
	if old: old.text = t
	else: var l := _text(g.page.get_child(0), 40, 600, Screens.BAD, t); l.name = "Why"; l.get_parent().move_child(l, 2)

func _confirm(j: Dictionary, role: String, id: String, done: Callable) -> void:
	var why := Shop.why_not(j.pick, role, id)
	if why != "": _refuse(why); return
	var eur := 0 if shop.spare(role, id) else Shop.price(role, id); var you := maxi(eur - maxi(Shop.left(j), 0), 0)
	if you > shop.money: _refuse("That’s €%d more than there is left, and you only have €%d yourself." % [you, shop.money]); return
	var v := Screens._sheet(g); _text(v, 60, 700, PALE, Models.brand(id)); _text(v, 40, 500, SOFT, Parts.spec(role, id))
	var c := _card(v, "Deal", Color("18272c")); _pair(c, "Price", "€%d" % eur); _pair(c, "%s pays" % j.who, "€%d" % (eur - you), GOLD)
	if you > 0: _pair(c, "You pay", "€%d" % you, Screens.BAD)
	if j.kind != "repair" and role in ["gpu", "cpu"]: var q := Parts.pick.duplicate(); q[role] = id; _pair(c, "The PC would reach about", _points(Shop.score(q)))
	var gap := Control.new(); gap.size_flags_vertical = Control.SIZE_EXPAND_FILL; v.add_child(gap)
	Screens._button(g, v, "Go", "Buy it and fit it", true, func():
		if shop.buy(j, role, id, eur): g.sfx.play("thunk", 30, 0.8); g.close_page(); done.call(id))
	Screens._button(g, v, "Back", "Back", false, func(): buy(role, done))


func replace(role: String) -> void:
	buy(role, func(id: String):
		if id == "" or id == Parts.pick.get(role) and Parts.price(role, id) == 0: g.buttons(); return # nothing instead of nothing
		_begin_fit(role, id))


func _begin_fit(role: String, id: String) -> void:
	var j: Dictionary = g.job if not g.job.is_empty() else {"pick": Parts.pick.duplicate(), "made": g.faults.made, "broken": g.faults.broken, "kind": "hunt", "route": [], "ran": false}
	j.fit = {"role": role, "id": id, "out": false, "old": Parts.pick.get(role, "")}; j.ran = false; j.points = 0
	if g.job.is_empty(): spare_time = j
	else: shop.save()
	_fit(j)


func _fit(j: Dictionary) -> void:
	var role: String = j.fit.role; g._power_now(0.0); g.monitor.visible = false; g.faults.standby.visible = false
	for q in g.faults.leds: q.visible = false
	g.title.text = {"paste": "Fresh paste", "gpu": "Replace the graphics card"}.merged({"disk": "Fit a second drive"} if role == "disk" and Parts.LIST.disk[j.fit.get("old", Parts.pick.disk)].kind == "none" else {"roof": "Fit roof fans"} if role == "roof" and Parts.LIST.roof[j.fit.get("old", Parts.pick.roof)].n == 0 else {}).get(role, "Replace the " + _low(role)); g.tip.visible = false; g.count.text = ""
	if j.fit.out: _fit_in(j)
	else: g.run(Swap.new(g).out(role).filter(func(q): return not q[0] is Swap.Unplug or q[0].node.visible), func(): _fit_in(j)) # a plug that was never in can’t be pulled

func _fit_in(j: Dictionary) -> void:
	var role: String = j.fit.role; var made: Dictionary = j.made
	if role != "paste" and j.pick.has(role): j.pick[role] = j.fit.id
	j.broken.erase(role); j.fit.out = true
	if role == "paste" and j.broken.get("cooler") == "dry": j.broken.erase("cooler")
	Parts.apply(j.pick); g.faults.bench = null
	if role == "board": # a new board is half a new PC
		j.fit = {}; made.clear(); g._reset_parts(); g.route = Swap.new(g).route(); g.hunting = false; g.start_at(g.route.pop_front()); return
	if role == "ram": made.erase("ram0"); made.erase("ram1")
	if role == "cooler": made.erase("film")
	if role == "disk" and Parts.disk() == "none": for q in Faults.DISK: made.erase(q)
	var was: bool = g.hunting; var title: String = g.title.text; g.start_at(0, "First start"); g.hunting = was; g.title.text = title; g.count.text = ""; g.tip.visible = false; _no_line()
	for a in g.build.steps[g.index].acts.slice(0, 2): a.finish()
	var list := Swap.new(g).into(role, j.fit.get("old", "")); made.erase("film") if role in ["cpu", "paste"] else null
	g.faults.edge.visible = false
	g.run(list, func(): j.fit = {}; _save(j); _try())

func _save(j: Dictionary) -> void:
	if not g.job.is_empty(): shop.save()


# ---------- handing over ----------
func wrong(j: Dictionary) -> Array:
	g.faults.made = j.made; g.faults.broken = j.broken; var o: Array = g.faults.leftovers()
	for r in j.broken: var t: String = "The %s is still %s." % [_low(r), "broken" if j.broken[r] == "dead" else "not right"]; if not t in o: o.append(t)
	if o.is_empty() and not j.made.is_empty(): o.append("It still doesn’t start.")
	return o

func hand_over(j: Dictionary) -> void:
	Parts.apply(j.pick); var o := shop.judge(j, wrong(j)); var was := shop.level(); shop.hand_over(j, o)
	var v := Screens._sheet(g); _text(v, 64, 700, PALE, "%s says" % j.who); var up := shop.level() > was; v.add_child(Stars.new(o.stars, 92))
	_text(v, 46, 500, PALE, ["“I’m not coming back.”", "“Hm. That’s not what I hoped for.”", "“It works, but…”", "“Good work, thank you.”", "“Perfect. I’ll tell everybody about you.”"][o.stars - 1])
	var list := Screens._scroll(v)
	for t in o.lines: _text(list, 40, 500, SOFT, "•  " + t)
	var c := _card(list, "Bill", Color("18272c")); _pair(c, "For your work", "€%d" % o.pay, GREEN)
	if o.tip > 0: _pair(c, "Tip", "€%d" % o.tip, GREEN)
	if o.back > 0: _pair(c, "Parts you pay for yourself", "−€%d" % o.back, Screens.BAD)
	_pair(c, "You have now", "€%d" % shop.money)
	if up: _text(list, 46, 700, GOLD, Shop.LEVELS[shop.level()][1] + "!"); _text(list, 40, 500, SOFT, "New clients: %s." % Shop.LEVELS[shop.level()][2])
	g.sfx.play("start" if o.stars > 3 else "no", 40, 0.6)
	Screens._button(g, v, "Go", "Back to the workshop", true, open)


# ---------- the picture for the shelf ----------
## Puts the PC together once, closed and switched off, and takes its picture from the front.
func _snapshot(j: Dictionary) -> void:
	if DisplayServer.get_name() == "headless": return
	Parts.apply(j.pick); g.faults.made = j.made; g.faults.broken = {}; g.act = null; g.index = -1; g._reset_parts(); g.show_case(); g._skip_to(g.build.steps.size()); g.to_case(1.0); g._power_now(0.0); g.see(true)
	for n in 60:
		for c in g.build.c: if g.build.c[c].visible: g.build.c[c]._process(0.0167)
	RenderingServer.render_loop_enabled = true; g.moved(); var eye := SubViewport.new(); eye.size = Vector2i(460, 520); eye.world_3d = g.get_viewport().find_world_3d(); eye.msaa_3d = Viewport.MSAA_4X; eye.render_target_update_mode = SubViewport.UPDATE_ALWAYS; eye.positional_shadow_atlas_size = 0; g.add_child(eye)
	var c := Camera3D.new(); c.fov = 26; c.near = 2.5; c.far = 420; c.keep_aspect = Camera3D.KEEP_WIDTH; c.cull_mask = 1; eye.add_child(c); var w: Dictionary = g.whole(); w.dist = 136.0; w.yaw = 0.55; c.transform = g._pose(w); c.current = true
	for n in 5: await g.get_tree().process_frame
	await RenderingServer.frame_post_draw
	eye.get_texture().get_image().save_png(Shop.photo(j)); eye.queue_free()
