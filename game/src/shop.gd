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
## Used only while a part has no price of its own.
const GUESS := {"cpu": 220, "board": 160, "ram": 95, "cooler": 45, "gpu": 420, "psu": 95, "case": 90, "drive": 80, "fan": 14, "cables": 25}
const KINDS := {"cpu": ["dead"], "board": ["dead"], "ram": ["dead", "errors"], "gpu": ["dead", "artifacts", "crash", "worn"], "psu": ["dead", "weak"], "cooler": ["dry", "worn"], "drive": ["dead", "slow"], "fan": ["worn"]}
const SWAPS := ["gpu", "ram", "cpu", "cooler", "psu", "board", "drive", "fan"] ## what can be taken out and replaced by hand

var money := START_MONEY
var spaces := 1
var driver := false ## the electric screwdriver
var done := 0 ## jobs handed over
var stars: Array = [] ## the last ten verdicts
var jobs: Array = [{}, {}] ## one for each space, empty when nothing stands there
var offers: Array = []
var shelf: Array = [] ## spare parts of your own: [role, id]
var count := 0


# ---------- keeping it ----------
const KEEP := ["money", "spaces", "driver", "done", "stars", "jobs", "offers", "shelf", "count"]

func load_all() -> void:
	var f := ConfigFile.new()
	if f.load(FILE) == OK:
		for k in KEEP: set(k, f.get_value("shop", k, get(k)))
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
	for r in Parts.ROLES:
		if not j.pick.has(r): j.pick[r] = Parts.READY[r]
		if not Parts.LIST[r].has(j.pick[r]): return false
	return true


# ---------- parts and prices ----------
static func price(role: String, id: String) -> int:
	var q: Dictionary = Parts.LIST.get(role, {}).get(id, {})
	return int(q.get("eur", q.get("price", GUESS.get(role, 50))))

static func cost(pick: Dictionary) -> int:
	var n := 0
	for r in Parts.ROLES: n += price(r, pick[r])
	return n

## Parts of one kind that go into this PC without anything else having to change.
static func fitting(pick: Dictionary, role: String) -> Array:
	return Parts.LIST.get(role, {}).keys().filter(func(id): return why_not(pick, role, id) == "")

static func why_not(pick: Dictionary, role: String, id: String) -> String:
	if not Parts.LIST.has(role): return ""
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
		if Parts.check(b).is_empty() and Perf.of(b).stop == "": return b
	return Parts.samples().pick_random().duplicate()


# ---------- clients ----------
func rating() -> float: return 0.0 if stars.is_empty() else float(stars.reduce(func(a, b): return a + b, 0)) / stars.size()

## There are always three people waiting. The first one is an easy repair; builds and upgrades come once you've shown what you can do.
func fill() -> void:
	while offers.size() < 3:
		var kind := "repair"; var i := offers.size()
		if done >= 1 and not offers.any(func(q): return q.kind == "upgrade"): kind = "upgrade"
		elif done >= 2 and not offers.any(func(q): return q.kind == "build"): kind = "build"
		elif done == 0 and i == 1: kind = "upgrade"
		elif done == 0 and i == 2: kind = "build"
		offers.append(make(kind))

func make(kind: String) -> Dictionary:
	count += 1; var taken := (offers + jobs).map(func(q): return q.get("who", ""))
	var j := {"id": count, "who": NAMES.filter(func(q): return not q in taken).pick_random(), "kind": kind, "made": {}, "broken": {}, "step": -1, "route": [], "bought": [], "need": {}, "fit": {}, "started": false, "ran": false}
	j.pick = any_pc()
	match kind:
		"repair": _wreck(j)
		"upgrade": _wish(j)
		"build": _order(j)
	j.was = j.pick.duplicate(); return j

static func _up(x: float, to := 10) -> int: return int(ceil(x / to)) * to


## Something is wrong with this one: a part that gave up, or something put together badly. Early on only ever one thing.
func _wreck(j: Dictionary) -> void:
	var mistake := randf() < 0.35 and done > 0
	if mistake: j.made = slip(["cpu", "ram", "gpu", "panel", "main", "film", "cpufan", "screen"].pick_random())
	if not mistake or (done >= 5 and randf() < 0.3):
		var all: Dictionary = KINDS; var roles := all.keys().filter(func(r): return Parts.LIST.has(r) and (done > 1 or r in ["gpu", "ram", "psu", "cooler"]))
		var r: String = roles.pick_random(); j.broken = {r: all[r].pick_random()}
	var low := 0; var high := 0
	for r in j.broken:
		var all := fitting(j.pick, r).map(func(q): return price(r, q)); all.sort()
		low += 40 if all.is_empty() else all[0]; high += maxi(price(r, j.pick[r]), 40)
	if j.broken.is_empty(): low = 30; high = 160
	j.budget = _up(maxf(randf_range(low * 1.1, maxf(high * 1.25, low * 1.4)), 30.0)); j.fee = [45, 50, 55, 60, 70].pick_random() + (45 if j.broken.has("board") else 0)
	j.say = complaint(j.made, j.broken)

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
	return ["It got loud and warm. Something isn’t right.", "It rattles, and it runs warmer than it used to."].pick_random()


## Wants more speed out of the PC they have.
func _wish(j: Dictionary) -> void:
	for n in 200:
		var now := score(j.pick); var better := []
		for id in fitting(j.pick, "gpu"):
			var q: Dictionary = j.pick.duplicate(); q.gpu = id; var s := score(q)
			if s > now * 1.2 and Perf.of(q).stop == "": better.append([price("gpu", id), s])
		if better.is_empty(): j.pick = any_pc(); continue
		better.sort(); var goal: Array = better[randi() % mini(better.size(), 3)]
		j.need = {"score": int(goal[1] * 0.97 / 100.0) * 100}; j.budget = _up(goal[0] * randf_range(1.05, 1.25)); j.fee = [50, 60, 65].pick_random()
		j.say = ["My games stutter. I want %d points in the benchmark, like my brother.", "It was quick once. Can you get it to %d points?", "I don’t want a new PC, only a faster one. %d points would do."].pick_random() % j.need.score
		return
	j.kind = "repair"; _wreck(j) # nothing faster in the list fits any of them

## Wants a whole new PC. The numbers come from a PC that can really be bought for that money.
func _order(j: Dictionary) -> void:
	var p := Perf.of(j.pick); j.need = {"score": int(p.score * 0.92 / 100.0) * 100}; j.budget = _up(cost(j.pick) * randf_range(1.06, 1.2), 50); j.fee = [120, 130, 150].pick_random()
	if randf() < 0.35: j.need.noise = ceilf(p.noise + 1.5)
	j.say = ["A new PC for games, please. %d points or more in the benchmark.", "I saved up all year. It should reach %d points.", "I’ve never owned a real PC. My friends say %d points is good."].pick_random() % j.need.score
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
	money -= you; var needed: bool = j.broken.has(role) or j.kind == "upgrade" and role in ["gpu", "cpu", "psu"] or role == "paste" and (j.made.has("film") or j.broken.get("cooler") == "dry")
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
		if now < before * 0.85: bad.call(1, "It’s slower than it was: %d points instead of %d." % [now, before])
	elif left_wrong.is_empty():
		if p.score < j.need.score: bad.call(2 if p.score < j.need.score * 0.85 else 1, "It reaches %d points. %d were asked for." % [p.score, j.need.score])
		else: o.lines.append("It reaches %d points, as asked." % p.score)
		if j.need.has("noise"):
			if p.noise > j.need.noise: bad.call(1, "It’s too loud for a bedroom: %d dB instead of %d." % [roundi(p.noise), j.need.noise])
			else: o.lines.append("It’s quiet enough to sleep next to.")
	if left_wrong.is_empty() and p.stop != "": bad.call(3, {"heat": "It overheats and switches off in games.", "power": "The power supply gives up in games.", "black": "The picture goes black in games.", "blue": "It crashes with an error screen."}.get(p.stop, "It doesn’t get through a game."))
	elif left_wrong.is_empty() and p.slowed: bad.call(1, "It gets so hot that it slows itself down.")
	# parts that weren't needed go on your shelf, and the client doesn't pay for them
	var extra: Array = j.bought.filter(func(q): return not q.needed and q.eur > 0)
	for q in extra: o.back += q.eur - q.you; o.lines.append("%s wasn’t the problem. You pay for it yourself and keep the old one as a spare." % ("The paste" if q.role == "paste" else "The old " + Parts.TITLES.get(q.role, "part").to_lower()))
	if not extra.is_empty(): o.stars -= 1
	o.stars = clampi(o.stars, 1, 5)
	o.pay = 0 if not left_wrong.is_empty() or p.stop != "" else roundi(j.fee * [0, 0.4, 0.6, 0.8, 1.0, 1.0][o.stars])
	o.tip = roundi(j.fee * 0.25 / 5.0) * 5 if o.stars == 5 else 0
	o.spent = spent(j) - o.back
	return o

func hand_over(j: Dictionary, o: Dictionary) -> void:
	money = maxi(money + o.pay + o.tip - o.back, 0); done += 1; stars.append(o.stars)
	if stars.size() > 10: stars.pop_front()
	for q in j.bought: if not q.needed and q.role != "paste" and q.old != "": shelf.append([q.role, q.old])
	_gone(j)

## Giving it back unfinished costs some of your good name, and any part the client didn't need.
func give_up(j: Dictionary) -> void:
	if j.started: stars.append(2)
	if stars.size() > 10: stars.pop_front()
	for q in j.bought: if not q.needed: money = maxi(money - (q.eur - q.you), 0)
	_gone(j)

func _gone(j: Dictionary) -> void:
	for i in jobs.size(): if is_same(jobs[i], j): jobs[i] = {}
	DirAccess.remove_absolute(photo(j)); fill(); save()

static func photo(j: Dictionary) -> String: return "user://pc_%d.png" % j.id
