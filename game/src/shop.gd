class_name Shop
extends RefCounted
## The rules of the workshop: clients, their budgets, the spaces where their PCs stand, and your money. No pictures and no screens here.
## A job holds a whole PC (pick, made, broken, step), so it can wait in its space while you work on another one.

const FILE := "user://shop.cfg"
const START_MONEY := 150
const SPACE_COST := 250
const DRIVER_COST := 120
const PASTE_COST := 5
const NAMES := ["Marta", "Jonas", "Aylin", "Tom", "Eleni", "Piotr", "Nora", "Sami", "Lucia", "Henrik", "Dora", "Mehdi", "Ines", "Karl", "Yuki", "Rosa", "Finn", "Leila", "Andrei", "Greta"]
const KINDS := {"cpu": ["dead"], "board": ["dead"], "ram": ["dead", "errors"], "gpu": ["dead", "artifacts", "crash", "worn"], "psu": ["dead", "weak"], "cooler": ["dry", "worn"], "drive": ["dead", "slow"], "fan": ["worn"], "disk": ["dead"], "roof": ["worn"]}
const SWAPS := ["gpu", "ram", "cpu", "cooler", "psu", "board", "drive", "disk", "fan", "roof"] ## what can be taken out and replaced by hand

var money := START_MONEY
var spaces := 1
var driver := false ## the electric screwdriver
var done := 0 ## jobs handed over
var good := 0 ## your good name: grows with happy clients, shrinks with unhappy ones
var stars: Array = [] ## the last ten verdicts
var jobs: Array = [{}, {}] ## one for each space, empty when nothing stands there
var offers: Array = []
var shelf: Array = [] ## spare parts of your own: [role, id]
var count := 0


# ---------- keeping it ----------
const KEEP := ["money", "spaces", "driver", "done", "good", "stars", "jobs", "offers", "shelf", "count"]

func load_all() -> void:
	var f := ConfigFile.new()
	if f.load(FILE) == OK:
		for k in KEEP: set(k, f.get_value("shop", k, get(k)))
		if not f.has_section_key("shop", "good"): for n in stars: good = maxi(good + n - 2, 0) # saved by 0.6.28
	for list in [jobs, offers]:
		for j in list: if not j.is_empty() and not _known(j): j.clear()
	offers = offers.filter(func(j): return not j.is_empty())
	fill()

func save() -> void:
	var f := ConfigFile.new()
	for k in KEEP: f.set_value("shop", k, get(k))
	f.save(FILE)

## A job saved by an older version may name a part that is gone, or miss a kind of part that is new.
func _known(j: Dictionary) -> bool:
	for r in j.pick: if not Parts.LIST.has(r) or not Parts.LIST[r].has(j.pick[r]): return false
	j.pick = Parts.whole(j.pick); j.was = Parts.whole(j.was); return true


# ---------- parts and prices ----------
## One piece. Fans are replaced one at a time.
static func price(role: String, id: String) -> int: return Parts.price(role, id)

## Parts of one kind that go into this PC without anything else having to change.
static func fitting(pick: Dictionary, role: String) -> Array:
	return Parts.LIST[role].keys().filter(func(id): return why_not(pick, role, id) == "")

static func why_not(pick: Dictionary, role: String, id: String) -> String:
	var q := pick.duplicate(); q[role] = id
	for c in Parts.check(q):
		if c[1]: return c[2]
	return ""

static func score(pick: Dictionary, made := {}, broken := {}) -> int: return int(Perf.of(pick, made, broken).score)

## A PC that fits together, put together at random.
static func any_pc() -> Dictionary:
	for n in 300:
		var b := Parts.READY.duplicate()
		b.cpu = Parts.LIST.cpu.keys().pick_random()
		b.board = Parts.LIST.board.keys().filter(func(q): return Parts.LIST.board[q].socket == Parts.LIST.cpu[b.cpu].socket).pick_random()
		b.ram = Parts.LIST.ram.keys().filter(func(q): return Parts.LIST.ram[q].ddr == Parts.LIST.board[b.board].ddr).pick_random()
		for r in Parts.ROLES: if not r in ["cpu", "board", "ram"]: b[r] = Parts.LIST[r].keys().pick_random()
		for r in ["disk", "roof"]: if randf() < 0.7: b[r] = Parts.READY[r] # most people do without
		if not Parts.check(b).is_empty(): continue
		var p := Perf.of(b)
		if p.stop == "" and not p.slowed: return b
	return Parts.samples().pick_random().duplicate()


# ---------- clients ----------
const LEVELS := [[0, "New in town", ""], [4, "Known in the street", "PCs that only fail under load, and better pay"], [12, "Known in town", "PCs with two things wrong, and better pay"], [24, "Everybody asks for you", "Expensive PCs, and the best pay"]]
const PAY := [1.0, 1.2, 1.45, 1.8]

func level() -> int:
	var n := 0
	for i in LEVELS.size(): if good >= LEVELS[i][0]: n = i
	return n

func _verdict(n: int) -> void:
	good = maxi(good + n - 2, 0); stars.append(n)
	if stars.size() > 10: stars.pop_front()

func rating() -> float: return 0.0 if stars.is_empty() else float(stars.reduce(func(a, b): return a + b, 0)) / stars.size()

## There are always three people waiting. The first one is an easy repair; builds and upgrades come once you've shown what you can do.
func fill() -> void:
	while offers.size() < 3:
		var kind := "repair"; var i := offers.size()
		if i > 0 and not offers.any(func(q): return q.kind == "upgrade"): kind = "upgrade"
		elif i > 0 and not offers.any(func(q): return q.kind == "build"): kind = "build"
		offers.append(make(kind))

func make(kind: String) -> Dictionary:
	count += 1; var taken := (offers + jobs).map(func(q): return q.get("who", ""))
	var j := {"id": count, "who": NAMES.filter(func(q): return not q in taken).pick_random(), "kind": kind, "made": {}, "broken": {}, "step": -1, "route": [], "bought": [], "need": {}, "fit": {}, "started": false, "ran": false}
	j.pick = any_pc()
	if level() >= 3: # well known: people with good PCs come to you
		for n in 2: var q := any_pc(); if Parts.cost(q) > Parts.cost(j.pick): j.pick = q
	match kind:
		"repair": _wreck(j)
		"upgrade": _wish(j)
		"build": _order(j)
	j.fee = roundi(j.fee * PAY[level()] / 5.0) * 5; j.was = j.pick.duplicate(); return j

static func _up(x: float, to := 10) -> int: return int(ceil(x / to)) * to


## Something is wrong with this one: a part that gave up, or something put together badly. Early on only ever one thing.
func _wreck(j: Dictionary) -> void:
	var n := level(); var both := n >= 2 and randf() < 0.45; var mistake := both or (done > 0 and randf() < 0.35)
	if mistake:
		j.made = slip((["cpu", "ram", "gpu", "panel", "main", "screen"] + (["film", "cpufan", Faults.DISK.pick_random()] if n > 0 else [])).pick_random())
		if j.made.keys()[0] in Faults.DISK and not _with(j, "disk"): j.made = slip("panel")
	if both or not mistake:
		# what fails under load is harder to find than what is dead, so it comes later
		var r: String = (KINDS.keys() if n > 0 else ["gpu", "ram", "psu"]).pick_random()
		if j.made.has("film") or j.made.has("cpufan"): r = ["gpu", "ram", "psu", "drive"].pick_random()
		if r == "disk" and Faults.DISK.any(func(q): return j.made.has(q)) or r in ["disk", "roof"] and not _with(j, r): r = "gpu"
		j.broken = {r: KINDS[r].pick_random() if n > 0 else KINDS[r][0]}
	j.clue = clue(j.made, j.broken)
	var low := 0; var high := 0
	for r in j.broken:
		var all := as_good(j.pick, r).map(func(q): return price(r, q)); all.sort()
		low += all[0]; high += maxi(price(r, j.pick[r]), 40)
	if j.broken.is_empty(): low = 30; high = 160
	j.budget = _up(maxf(randf_range(low * 1.1, maxf(high * 1.25, low * 1.4)), 30.0)); j.fee = [45, 50, 55, 60, 70].pick_random() + (45 if j.broken.has("board") else 0)
	j.say = complaint(j.made, j.broken)

## Makes sure there is a second drive or a roof fan in this PC, so that it can fail. False when there's no room for one.
func _with(j: Dictionary, role: String) -> bool:
	if Parts.price(role, j.pick[role]) > 0: return true
	var all := fitting(j.pick, role).filter(func(id): var q: Dictionary = j.pick.duplicate(); q[role] = id; var p := Perf.of(q); return Parts.price(role, id) > 0 and p.stop == "" and not p.slowed)
	if all.is_empty(): return false
	j.pick[role] = all.pick_random(); return true

## What can stand in for a broken part. A second drive needs as much room as the old one, and leaving a part out is no repair.
static func as_good(pick: Dictionary, role: String) -> Array:
	return fitting(pick, role).filter(func(id): return not role in ["disk", "roof"] or price(role, id) > 0 and Parts.LIST[role][id].get("tb", 0) >= Parts.LIST[role][pick[role]].get("tb", 0))

## What the client answers when you ask how it began. Faults that look the same begin in different ways.
static func clue(made: Dictionary, broken: Dictionary) -> String:
	var out := []
	for id in made: out.append("My cousin put in a new cooler. It has been like this since then." if id in ["film", "cpufan"] else "I cleaned it inside last weekend and pulled a few things out. I put everything back, I think.")
	for r in broken: out.append({
		"psu dead": "There was a pop, and it smelled burnt.", "psu weak": "It began months ago and only happens in heavy games.",
		"board dead": "There was a storm that night. Nobody has opened it.", "cpu dead": "It simply stopped. Nobody has opened it.",
		"ram dead": "It crashed a few times last week, with an error screen.", "ram errors": "It can happen at any time, even when I write a letter.",
		"gpu dead": "The picture flickered for days before that.", "gpu artifacts": "Only in games. Films and letters look fine.", "gpu crash": "Only in games. Films and letters are fine.", "gpu worn": "It roars in games, and it got louder over the year.",
		"cooler dry": "It’s years old, and nobody has ever opened it.", "cooler worn": "Something in the middle used to rattle. Now it’s quiet.",
		"drive dead": "It got slower and slower for a week.", "drive slow": "Everything takes long to open. Once a game runs, it runs well.", "fan worn": "The noise comes from the back.",
		"disk dead": "For a week it came and went. Now it stays away. Nobody has opened the PC.", "roof worn": "The noise comes from the top."}["%s %s" % [r, broken[r]]])
	return " ".join(PackedStringArray(out))

static func slip(id: String) -> Dictionary:
	match id:
		"ram": return {"ram%d" % (randi() % 2): "loose%d" % (randi() % 2)}
		"film": return {"film": "on"}
	return {id: "out"}

## What somebody says who doesn't know the cause. Different faults sound the same.
static func complaint(made: Dictionary, broken: Dictionary) -> String:
	var b: Array = broken.keys().map(func(r): return "%s %s" % [r, broken[r]]); var has := func(list: Array) -> bool: return list.any(func(q): return q in b or made.has(q))
	if has.call(["psu dead", "main", "mains"]): return ["It’s completely dead. No light, no sound, nothing.", "I pressed the button this morning and nothing happened at all."].pick_random()
	if has.call(["board dead", "panel"]): return ["The button does nothing. It worked last week.", "It won’t switch on any more. I press and press."].pick_random()
	if has.call(["cpu dead", "ram dead", "gpu dead", "cpu", "ram0", "ram1", "gpu", "screen"]): return ["The fans spin, but my screen stays black.", "It sounds like it’s on, but I get no picture.", "I moved house and now the screen stays black."].pick_random()
	if has.call(["drive dead"]): return "It says there’s no system on it. My photos are safe on a stick, so do what you must."
	if has.call(["psu weak"]): return ["In games it goes off as if somebody pulled the plug.", "It’s fine for letters. Start a game, and click, it’s off."].pick_random()
	if has.call(["ram errors"]): return "It crashes with an error screen. Never at the same moment."
	if has.call(["gpu artifacts", "gpu crash"]): return ["Coloured blocks all over my games, and then nothing.", "The picture goes away in the middle of a game. The sound keeps going."].pick_random()
	if has.call(["cooler dry", "cooler worn", "cooler fan", "film", "cpufan"]): return ["It gets slower and slower, and then it switches itself off.", "It’s so hot you could fry an egg on it."].pick_random()
	if has.call(["drive slow"]): return "It takes ages to start. I make coffee and it still isn’t ready."
	if has.call(["disk dead"] + Faults.DISK): return ["My films are gone. The second drive doesn’t show up any more.", "It runs fine, but half my games have vanished. They were on the second drive."].pick_random()
	return ["It got loud and warm. Something isn’t right.", "It rattles, and it runs warmer than it used to."].pick_random()


## Wants more speed out of the PC they have.
func _wish(j: Dictionary) -> void:
	if randf() < 0.4 and (_more_room(j) if randf() < 0.55 else _more_air(j)): return
	for n in 200:
		var now := score(j.pick); var better := []
		for id in fitting(j.pick, "gpu"):
			var q: Dictionary = j.pick.duplicate(); q.gpu = id; var s := score(q)
			if s > now * 1.2 and Perf.of(q).stop == "": better.append([price("gpu", id), s])
		if better.is_empty(): j.pick = any_pc(); continue
		better.sort(); var goal: Array = better[randi() % mini(better.size(), 3)]
		j.need = {"score": int(goal[1] * 0.97 / 100.0) * 100}; j.budget = _up(goal[0] * randf_range(1.05, 1.25)); j.fee = [50, 60, 65].pick_random()
		j.say = ["My games stutter. I want %s points in the benchmark, like my brother.", "It was quick once. Can you get it to %s points?", "I don’t want a new PC, only a faster one. %s points would do."].pick_random() % Parts._dots(j.need.score)
		return
	j.kind = "repair"; _wreck(j) # nothing faster in the list fits any of them

## Wants a second drive, or a bigger one.
func _more_room(j: Dictionary) -> bool:
	var tb: float = [1.0, 2.0, 2.0, 4.0].pick_random()
	if Parts.LIST.disk[j.pick.disk].tb >= tb: j.pick.disk = "none"
	var all := fitting(j.pick, "disk").filter(func(q): return Parts.LIST.disk[q].tb >= tb).map(func(q): return price("disk", q)); all.sort()
	if all.is_empty(): return false
	j.need = {"part": "disk", "tb": tb}; j.budget = _up(all[0] * randf_range(1.05, 1.9)); j.fee = [40, 45, 50].pick_random()
	j.say = ["My photos don’t fit any more. I need a second drive, %d TB or more.", "Every new game means deleting an old one. Give me %d TB more.", "I film a lot, and my PC is full. Another %d TB would help."].pick_random() % int(tb); return true

## Wants fans under the roof that aren't too loud. The noise comes from fans that can be bought for that money.
func _more_air(j: Dictionary) -> bool:
	j.pick.roof = "open"
	var goal: String = "" ; var all := fitting(j.pick, "roof").filter(func(q): return Parts.LIST.roof[q].n > 0)
	if all.is_empty(): return false # a radiator hangs there
	goal = all.pick_random(); var q: Dictionary = j.pick.duplicate(); q.roof = goal
	j.need = {"part": "roof", "noise": ceilf(Perf.of(q).noise)}; j.budget = _up(price("roof", goal) * randf_range(1.05, 1.5)); j.fee = [40, 45, 50].pick_random()
	j.say = "It gets warm in there. Please put fans in the roof, but it can’t be louder than %d dB when I play." % j.need.noise; return true

## Wants a whole new PC. The numbers come from a PC that can really be bought for that money.
func _order(j: Dictionary) -> void:
	var p := Perf.of(j.pick); j.need = {"score": int(p.score * 0.92 / 100.0) * 100}; j.budget = _up(Parts.cost(j.pick) * randf_range(1.06, 1.2), 50); j.fee = [120, 130, 150].pick_random()
	if randf() < 0.35: j.need.noise = ceilf(p.noise + 1.5)
	j.say = ["A new PC for games, please. %s points or more in the benchmark.", "I saved up all year. It should reach %s points.", "I’ve never owned a real PC. My friends say %s points is good."].pick_random() % Parts._dots(j.need.score)
	if j.need.has("noise"): j.say += " And it sits next to my bed, so no more than %d dB." % j.need.noise
	j.pick = Parts.READY.duplicate(); j.step = 0


# ---------- the spaces ----------
func free_space() -> int:
	for i in spaces: if jobs[i].is_empty(): return i
	return -1

func take(offer: Dictionary) -> bool:
	var i := free_space()
	if i < 0: return false
	offers.erase(offer); jobs[i] = offer; save(); return true

func buy_space() -> bool:
	if spaces >= 2 or money < SPACE_COST: return false
	money -= SPACE_COST; spaces = 2; save(); return true

func buy_driver() -> bool:
	if driver or money < DRIVER_COST: return false
	money -= DRIVER_COST; driver = true; save(); return true


# ---------- buying for a client ----------
static func spent(j: Dictionary) -> int: return j.bought.reduce(func(n, q): return n + q.eur - q.you, 0)
static func left(j: Dictionary) -> int: return j.budget - spent(j)

func spare(role: String, id: String) -> bool: return [role, id] in shelf

## Pays for a part: first from the client's budget, the rest from your own pocket. A spare from your shelf costs nothing.
func buy(j: Dictionary, role: String, id: String, eur: int) -> bool:
	if spare(role, id): shelf.erase([role, id]); eur = 0
	var you := maxi(eur - maxi(left(j), 0), 0)
	if you > money: return false
	money -= you; var needed: bool = j.broken.has(role) or j.kind == "upgrade" and (role == j.need.part if j.need.has("part") else role in ["gpu", "cpu", "psu"]) or role == "paste" and (j.made.has("film") or j.broken.get("cooler") == "dry")
	if role == "paste" and j.broken.get("cooler") == "worn": needed = false
	j.bought.append({"role": role, "id": id, "eur": eur, "you": you, "needed": needed, "old": j.pick.get(role, "")}); save(); return true


# ---------- handing it over ----------
## How the client sees it. left_wrong: what is still wrong, in words.
func judge(j: Dictionary, left_wrong: Array) -> Dictionary:
	var p := Perf.of(j.pick, j.made, j.broken); var o := {"stars": 5, "lines": [], "pay": 0, "back": 0}
	var bad := func(n: int, t: String): o.stars -= n; o.lines.append(t)
	for t in left_wrong: bad.call(2, t)
	if j.kind == "repair" and left_wrong.is_empty():
		o.lines.append("It works again.")
		var before := score(j.was); var now: int = p.score
		var tb: float = Parts.LIST.disk[j.pick.disk].tb; var had: float = Parts.LIST.disk[j.was.disk].tb
		if tb < had: bad.call(1 if tb > 0 else 2, "The second drive has %s. The old one had %s." % [Parts._room(tb), Parts._room(had)] if tb > 0 else "The second drive is gone.")
		if Parts.LIST.roof[j.pick.roof].n == 0 and Parts.LIST.roof[j.was.roof].n > 0: bad.call(2, "The roof fans are gone.")
		if now < before * 0.85: bad.call(1, "It’s slower than it was: %s points instead of %s." % [Parts._dots(now), Parts._dots(before)])
	elif left_wrong.is_empty():
		if j.need.has("tb"):
			var tb: float = Parts.LIST.disk[j.pick.disk].tb
			if tb < j.need.tb: bad.call(2, "The second drive has %s. %s were asked for." % [Parts._room(tb), Parts._room(j.need.tb)] if tb > 0 else "There is no second drive in it.")
			else: o.lines.append("There’s plenty of room now.")
		elif j.need.get("part") == "roof":
			if Parts.LIST.roof[j.pick.roof].n == 0: bad.call(2, "There are no fans in the roof.")
			else: o.lines.append("The warm air gets out at the top now.")
		elif p.score < j.need.score: bad.call(2 if p.score < j.need.score * 0.85 else 1, "It reaches %s points. %s were asked for." % [Parts._dots(p.score), Parts._dots(j.need.score)])
		else: o.lines.append("It reaches %s points, as asked." % Parts._dots(p.score))
		if j.need.has("noise"):
			if p.noise > j.need.noise: bad.call(1, "It’s too loud: %d dB instead of %d." % [roundi(p.noise), j.need.noise])
			else: o.lines.append("It’s quiet enough.")
	if left_wrong.is_empty() and p.stop != "": bad.call(3, {"heat": "It overheats and switches off in games.", "power": "The power supply gives up in games.", "black": "The picture goes black in games.", "blue": "It crashes with an error screen."}.get(p.stop, "It doesn’t get through a game."))
	elif left_wrong.is_empty() and p.slowed and not (j.kind != "build" and Perf.of(j.was).slowed): bad.call(1, "It gets so hot that it slows itself down.")
	# parts that weren't needed go on your shelf, and the client doesn't pay for them
	var extra: Array = j.bought.filter(func(q): return not q.needed and q.eur > 0)
	for q in extra: o.back += q.eur - q.you; o.lines.append("%s wasn’t the problem. You pay for it yourself and keep the old one as a spare." % ("The paste" if q.role == "paste" else "The old " + Workshop._low(q.role)))
	if not extra.is_empty(): o.stars -= 1
	o.stars = clampi(o.stars, 1, 5)
	o.pay = 0 if not left_wrong.is_empty() or p.stop != "" else roundi(j.fee * [0, 0.4, 0.6, 0.8, 1.0, 1.0][o.stars])
	o.tip = roundi(j.fee * 0.25 / 5.0) * 5 if o.stars == 5 else 0
	o.spent = spent(j) - o.back
	return o

func hand_over(j: Dictionary, o: Dictionary) -> void:
	money = maxi(money + o.pay + o.tip - o.back, 0); done += 1; _verdict(o.stars)
	for q in j.bought: if not q.needed and q.role != "paste" and q.old != "" and price(q.role, q.old) > 0: shelf.append([q.role, q.old])
	_gone(j)

## Giving it back unfinished costs some of your good name, and any part the client didn't need.
func give_up(j: Dictionary) -> void:
	if j.started: _verdict(1)
	for q in j.bought: if not q.needed: money = maxi(money - (q.eur - q.you), 0)
	_gone(j)

func _gone(j: Dictionary) -> void:
	for i in jobs.size(): if is_same(jobs[i], j): jobs[i] = {}
	DirAccess.remove_absolute(photo(j)); fill(); save()

static func photo(j: Dictionary) -> String: return "user://pc_%d.png" % j.id
