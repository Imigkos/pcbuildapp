extends "res://src/tryout.gd"
## Desktop checks for the workshop. TOUCH=1 with WORK=1 checks the money rules, then changes every kind of part by hand and hands a PC over.
## SHOP=folder saves pictures of the pages. ROLE=gpu,psu picks which parts to change, PART=13 the PC, FROM=diskB and TO=diskE what comes out and goes in, SLIP=diskdata a plug that is loose as well.

var w: Workshop


func _ready() -> void:
	w = g.work
	if OS.get_environment("SHOP") != "": _pages(OS.get_environment("SHOP"))
	else: _all()

func _fresh() -> void:
	DirAccess.remove_absolute(Shop.FILE); w.shop = Shop.new(); w.shop.load_all()


func _all() -> void:
	Engine.max_fps = 0; get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED; get_window().size = Vector2i(1080, 2340); await _wait(2)
	_fresh()
	if not _money(): return
	var roles := OS.get_environment("ROLE").split(",", false); if roles.is_empty(): roles = PackedStringArray(Shop.SWAPS + ["paste"])
	var n := 0
	for role in roles:
		if role == "build": continue
		for pick in ([Parts.READY, Parts.samples()[3]] if OS.get_environment("ROLE") == "" else [Parts.samples()[int(OS.get_environment("PART"))]]):
			if not await _change(role, Parts.whole(pick)): return
			n += 1; print("  changed by hand: %s" % role)
		if role in ["disk", "roof"] and OS.get_environment("ROLE") == "": # and one that is broken
			if not await _change(role, Parts.whole(Parts.READY).merged({"disk": "diskB", "roof": "roofB"}, true)): return
			n += 1; print("  repaired by hand: %s" % role)
	if (roles.size() > 3 or "build" in roles) and not await _order(): return
	print("TOUCH OK, %d parts changed" % n); Models.forget(); get_tree().quit()


## A thousand clients: every one can be helped within the budget, and helping them is worth it.
func _money() -> bool:
	var s := Shop.new(); s.done = 6; var kinds := {}; var twice := 0; var fees := 0
	for n in 1000:
		s.good = [0, 4, 12, 24][n / 3 % 4]; s.offers.clear(); var j := s.make(["repair", "upgrade", "build"][n % 3]); kinds[j.kind] = kinds.get(j.kind, 0) + 1
		if j.say == "" or j.budget <= 0: return _fail("a client without words or money: %s" % j)
		if j.kind == "repair":
			if j.clue == "": return _fail("a client who can't say how it began: %s" % j)
			if not j.made.is_empty() and not j.broken.is_empty(): twice += 1; if s.level() < 2: return _fail("two faults for a beginner")
			if j.made.is_empty() and j.broken.is_empty(): return _fail("nothing is wrong with this PC")
			var need := 0
			for r in j.broken: var ids := Shop.as_good(j.pick, r); if ids.is_empty(): return _fail("nothing can replace it: %s" % j); need += ids.map(func(q): return Shop.price(r, q)).min()
			if need > j.budget: return _fail("can't be repaired for the money: %s" % j)
			for r in j.broken: if r in ["disk", "roof"] and Shop.price(r, j.pick[r]) == 0: return _fail("broken, but not there: %s" % j)
			if Faults.DISK.any(func(q): return j.made.has(q)): kinds.plug = kinds.get("plug", 0) + 1; if j.pick.disk == "none": return _fail("a loose plug of no drive: %s" % j)
			for r in ["disk", "roof"]:
				if not j.broken.has(r): continue
				kinds["bad " + r] = kinds.get("bad " + r, 0) + 1; var without: Dictionary = j.duplicate(true); without.pick[r] = {"disk": "none", "roof": "open"}[r]; without.made = {}; without.broken = {}
				if s.judge(without, []).stars > 3: return _fail("left out, and still happy: %s" % without)
			for r in j.broken: if not s.buy(j, r, j.pick[r], mini(Shop.price(r, j.pick[r]), Shop.left(j))): return _fail("could not buy")
			j.made = {}; j.broken = {}; var o := s.judge(j, [])
			if o.stars != 5 or o.pay != j.fee: return _fail("a good repair is not worth five stars: %s %s" % [o, j])
		elif j.kind == "upgrade" and j.need.has("part"):
			var good := Shop.fitting(j.pick, j.need.part).filter(func(id): var q: Dictionary = j.duplicate(true); q.pick[j.need.part] = id; q.bought = []; return Shop.price(j.need.part, id) <= j.budget and s.judge(q, []).stars == 5)
			if good.is_empty(): return _fail("nothing does what is asked: %s" % j)
			if s.judge(j, []).stars > 3: return _fail("nothing done and still happy: %s" % j)
			kinds[j.need.part] = kinds.get(j.need.part, 0) + 1
		elif j.kind == "upgrade":
			var ok := Shop.fitting(j.pick, "gpu").filter(func(id): var q: Dictionary = j.pick.duplicate(); q.gpu = id; return Shop.price("gpu", id) <= j.budget and Shop.score(q) >= j.need.score)
			if ok.is_empty(): return _fail("no card does what is asked: %s" % j)
		fees += j.fee
	# a part that wasn't broken is paid by the player, and the good old one stays on the shelf
	s = Shop.new(); s.done = 3; var j := s.make("repair"); j.made = {}; j.broken = {"ram": "dead"}; j.budget = 5000; s.jobs[0] = j; j.started = true
	s.buy(j, "gpu", j.pick.gpu, 200); s.buy(j, "ram", j.pick.ram, 90); j.broken = {}; var o := s.judge(j, [])
	if o.back != 200 or o.stars != 4: return _fail("a wrong guess costs nothing: %s" % o)
	s.money = 300; s.hand_over(j, o)
	if s.money != 300 + o.pay - 200 or s.shelf != [["gpu", j.pick.gpu]] or not s.jobs[0].is_empty(): return _fail("the bill is wrong: %d %s" % [s.money, s.shelf])
	if twice == 0: return _fail("never two things wrong")
	print("  1000 clients: %s, %d euros each" % [kinds, fees / 1000]); return true


func _change(role: String, pick: Dictionary) -> bool:
	var into: String = OS.get_environment("TO")
	if role in ["disk", "roof"]: # added where there was none
		pick = pick.duplicate(); if role == "roof" and Parts.LIST.cooler[pick.cooler].has("rad"): pick.cooler = "low"
		if into == "": into = {"disk": "diskE", "roof": "roofG"}[role] if randf() < 0.5 else {"disk": "diskB", "roof": "roofA"}[role]
	if OS.get_environment("FROM") != "": pick = pick.duplicate(); pick[role] = OS.get_environment("FROM")
	if into == "": into = pick[role] if role != "paste" else ""
	_fresh(); var s: Shop = w.shop; var j: Dictionary = s.make("repair"); j.pick = pick.duplicate(); j.was = pick.duplicate(); j.made = {"panel": "out"} if role == "ram" else {}; j.broken = {"cooler": "dry"} if role == "paste" else {role: Shop.KINDS[role][0]} if Shop.KINDS.has(role) else {}; j.budget = 9000
	for q in ["disk", "roof"]: if role == q and Shop.price(q, pick[q]) == 0: j.broken = {}
	if OS.get_environment("SLIP") != "": j.made = {OS.get_environment("SLIP"): "out"}
	if role in ["disk", "roof"] and j.broken.is_empty() or into in ["none", "open"]: j.kind = "upgrade"; j.need = {"part": role} if role == "roof" else {"part": role, "tb": 1.0}
	if into in ["none", "open"]: j.need = {"score": 1} # taken out for good
	s.offers[0] = j; w.open(); w.client(j); await w._accept(j); w.start(j); await _wait(3)
	if not g.act is Faults.Boot: return _fail("not at the first start")
	g.replace_part(); await _wait(2); (g.page.find_child(role, true, false) as Control).get_meta("tap").call()
	if role != "paste": (g.page.find_child(into, true, false) as Control).get_meta("tap").call(); await _wait(2); _press("Choose"); await _wait(2); _press("Go")
	await _wait(2)
	var n := 0
	while not (g.act is Faults.Boot):
		await _settle(); var a = g.act; n += 1
		if n > 120: return _fail("this never ends")
		if n == 4: w.leave(); await _wait(3); w.start(j); await _wait(3); continue # going away in the middle and coming back
		if a == null or a is Faults.Boot: continue
		if OS.get_environment("LOUD") != "": print("%s %d %s" % [role, n, a.hint])
		if not await _do(a): return false
		for i in 900:
			if a.done: break
			await _wait(1)
		if not a.done: return _fail("not finished")
		await _wait(3)
	if not j.broken.is_empty() or not j.made.is_empty() and role != "ram" and not (j.made.has("disksata") and Parts.disk() != "none") or not j.fit.is_empty(): return _fail("still wrong: %s %s %s" % [j.broken, j.made, j.fit])
	if not await _boot(g.act): return false
	await _wait(60)
	if not j.made.is_empty(): return _fail("the cable is still loose")
	if g.page == null or not j.ran: return _fail("the job isn't ready to hand over")
	var before := s.money; _press("Hand"); await _wait(2)
	if s.money != before + j.fee + roundi(j.fee * 0.25 / 5.0) * 5: return _fail("paid %d for a fee of %d" % [s.money - before, j.fee])
	_press("Go"); await _wait(2); return true


## A whole new PC for a client: choose, buy, build all steps, start, close, hand over. Goes away and comes back once.
func _order() -> bool:
	_fresh(); var s: Shop = w.shop; var j: Dictionary = s.make("build"); var pick := Parts.whole(Parts.samples()[1]); j.budget = Parts.cost(pick) + 20; j.need = {"score": int(Shop.score(pick) * 0.9)}
	s.driver = true; s.offers[0] = j; w.open(); w.client(j); await w._accept(j); w.choose(j, Parts.READY.duplicate(), true); await _wait(2)
	if (g.page.find_child("Go", true, false) as Button).text != "Check that it fits": return _fail("a PC over the budget could be bought")
	w.choose(j, pick, true); await _wait(2); _press("Go"); await _wait(2); var away := false
	for n in 400:
		await _settle(); var a = g.act
		if g.page != null and j.ran: break
		if a == null: continue
		if g.index == 12 and not away:
			away = true; w.leave(); await _wait(3); w.open(); w.start(j); await _wait(2)
			if g.index != 12: return _fail("the build did not go on where it was")
			continue
		if a is Faults.Boot:
			if not await _boot(a): return false
		elif not await _do(a): return false
		for i in 900:
			if a.done: break
			await _wait(1)
		if not a.done: return _fail("not finished")
		await _wait(2)
	if not j.ran: return _fail("the new PC never got ready")
	var before := s.money; _press("Hand"); await _wait(2)
	if s.money <= before or s.stars != [5]: return _fail("not paid for a good new PC: %s" % [s.stars])
	print("  built, sold and paid"); return true


## Drawing is slow without a graphics chip, so only the last frames before a picture are drawn. Needs --fixed-fps 60.
func _shot(where: String, name: String) -> void:
	RenderingServer.render_loop_enabled = true; g.moved(); await _wait(5); get_viewport().get_texture().get_image().save_png("%s/%s.png" % [where, name]); RenderingServer.render_loop_enabled = false; print("shot ", name)

func _pages(where: String) -> void:
	seed(7); _fresh(); await _wait(3); await _shot(where, "front"); w.open(); await _shot(where, "workshop0"); var s: Shop = w.shop
	var j: Dictionary = s.offers[0]; w.client(j); await _shot(where, "client"); await w._accept(j); await _shot(where, "job")
	s.done = 3; s.good = 14; s.stars = [5, 4, 5]; j.asked = true; s.money = 420; s.spaces = 2; s.shelf = [["ram", "ram"]]; s.offers.clear(); s.fill(); var k: Dictionary = s.offers[2]; await w._accept(k); w.open(); await _shot(where, "workshop")
	var b: Dictionary = s.make("build"); w.choose(b, b.pick, true); await _shot(where, "choose")
	w.start(j); g.look = g.want.duplicate(); await _shot(where, "bench"); g.replace_part(); await _shot(where, "which"); w.buy("gpu", func(_q): pass); await _shot(where, "buy"); g.close_page()
	if OS.get_environment("PART") != "": j.pick = Parts.whole(Parts.samples()[int(OS.get_environment("PART"))]); j.made = {}
	for role in OS.get_environment("ROLE").split(",", false):
		w.start(j); j.broken = {role: "dead"}; j.fit = {"role": role, "id": OS.get_environment("TO") if OS.get_environment("TO") != "" else j.pick.get(role, role), "out": false, "old": j.pick.get(role, "")}; w._fit(j)
		for n in 60:
			if g.act is Faults.Boot: break
			g.look = g.want.duplicate(); if g.act is Acts.Show: g.act.tick(g.act.secs * 0.5)
			for q in 40:
				if not g.act is Acts.Show: g.act.tick(0.0167) # parts first glide to where they wait
				for c in g.build.c: if g.build.c[c].visible: g.build.c[c]._process(0.0167)
			await _shot(where, "%s%02d" % [role, n])
			g.act.finish(); g._next()
	j.made = {}; j.broken = {}; j.ran = true; w.hand_over(j); await _shot(where, "paid"); get_tree().quit()
