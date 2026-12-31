class_name Perf
## How a PC behaves, worked out from its parts and what is wrong with it. Nothing here touches the screen, so everybody can ask:
## the monitor, the clients and the parts list. The figures are our own estimates, not measured benchmarks.

## pick: role -> part. made: mistakes (see Faults.made). broken: role -> what is wrong with that part (see docs/next.md).
## Gives: score, healthy_score (the same parts with nothing wrong), igpu (the processor draws the picture), cpu_score, gpu_score, fps, cpu_c, gpu_c, case_c (full load), idle_c, watts, supply, noise (dB), slowed,
## stop: "" fine, "heat" switches off, "power" switches off, "black" picture goes, "blue" stop screen. stop_at: seconds into the benchmark.
static func of(pick: Dictionary, made := {}, broken := {}) -> Dictionary:
	var q := {}
	for r in Parts.LIST: q[r] = Parts.LIST[r].get(pick.get(r, ""), {})
	# the monitor hangs on the board, or there is no card: the processor draws the picture, badly
	var igpu: bool = (made.get("screen") is int or q.gpu.is_empty()) and q.cpu.get("igpu", false)
	var cpu: Dictionary = q.cpu; var gpu: Dictionary = q.gpu if not igpu else {"score": 600, "watts": 15}; var o := {"stop": "", "stop_at": 0.0, "igpu": igpu}
	var fans := _fans(pick, made, broken); var air: float = fans[0]
	var gpu_w: float = gpu.get("watts", 0); var cpu_w: float = cpu.get("peak", 65)
	o.case_c = 24.0 + (gpu_w * 0.6 + cpu_w * 0.4) * 0.045 / air
	if broken.get("fan") == "worn": o.case_c += 2.0 # the back fan stands still, right where the warm air should leave, however many others there are
	var keep: float = q.cooler.get("keep", 100); var hold := 1.0
	if made.get("cpufan") is String or broken.get("cooler") == "worn": hold *= 0.34
	if made.has("film"): hold *= 0.22
	if broken.get("cooler") == "dry": hold *= 0.62
	o.cpu_c = o.case_c + 48.0 * cpu_w / (keep * hold); o.gpu_c = o.case_c + 24.0 + gpu_w * 0.035 + (30.0 if broken.get("gpu") == "worn" and not igpu else 0.0)
	if broken.get("gpu") == "worn" and not igpu: o.gpu_c = maxf(o.gpu_c, 92.0)
	o.idle_c = o.case_c * 0.4 + 17.0 + 8.0 / hold
	var hot: bool = o.cpu_c >= 118.0 and hold < 0.5 # a cooler that is only too small makes it slow, it does not switch it off
	var slow := clampf(1.0 - (o.cpu_c - 95.0) / 70.0, 0.35, 1.0); var slow_g := clampf(1.0 - (o.gpu_c - 84.0) / 50.0, 0.5, 1.0)
	o.slowed = slow < 1.0 or slow_g < 1.0
	var ram: float = 0.93 if made.has("ram_slot") else 1.0
	o.cpu_score = roundi(float(cpu.get("score", 1000)) * slow * ram); o.gpu_score = roundi(float(gpu.get("score", 0)) * slow_g)
	# a slow half holds back the quick one
	o.score = roundi(1.0 / (0.25 / maxf(o.cpu_score, 1.0) + 0.75 / maxf(o.gpu_score, 1.0))) if o.gpu_score > 0 else roundi(o.cpu_score * 0.12)
	o.fps = roundi(1.0 / pow(pow(130.0 / maxf(o.gpu_score, 1.0), 4.0) + pow(80.0 / maxf(o.cpu_score, 1.0), 4.0), 0.25))
	o.watts = roundi(cpu_w * 0.9 + gpu_w + 60.0); o.supply = int(q.psu.get("w", 500))
	o.noise = _noise(fans[1], [q.cooler.get("noise", 4.0) + (3.0 if broken.get("cooler") == "worn" else 0.0), gpu_w / 45.0 + (4.0 if broken.get("gpu") == "worn" and not igpu else 0.0)] + ([10.0] if broken.get("fan") == "worn" or broken.get("roof") == "worn" else []))
	if hot: o.stop = "heat"; o.stop_at = clampf(26.0 - (o.cpu_c - 118.0) * 0.12, 5.0, 26.0)
	elif o.watts > o.supply or broken.get("psu") == "weak": o.stop = "power"; o.stop_at = 9.0
	elif not igpu and broken.get("gpu") in ["crash", "artifacts"]: o.stop = "black"; o.stop_at = 14.0
	elif broken.get("ram") == "errors": o.stop = "blue"; o.stop_at = 11.0
	o.cpu_c = minf(o.cpu_c, 105.0); o.gpu_c = minf(o.gpu_c, 98.0)
	for k in ["cpu_c", "gpu_c", "case_c", "idle_c"]: o[k] = roundi(o[k])
	o.healthy_score = o.score if made.is_empty() and broken.is_empty() else of(pick).score
	return o


## Many small sounds make one: two equal fans are only 3 dB louder than one.
static func _noise(fans: Array, rest: Array) -> float:
	var sum := 0.0
	for n in fans + rest: sum += pow(10.0, (18.0 + 2.0 * float(n)) / 10.0)
	return snappedf(10.0 * log(sum) / log(10.0), 0.5)


## [how well air moves, 1 is good; how loud each turning case fan is]
static func _fans(pick: Dictionary, made: Dictionary, broken: Dictionary) -> Array:
	var box: Dictionary = Parts.LIST["case"].get(pick.get("case", ""), {}); var n: int = int(box.get("front", 2)) + 1
	var f: Dictionary = Parts.LIST.get("fan", {}).get(pick.get("fan", ""), {}); var dead := 0; var back := 0
	for id in made:
		if (id as String).begins_with("dir"): back += 1
		elif id == "rear" or ((id as String).begins_with("fan") and id != "fan"): dead += 1
	if broken.get("fan") == "worn": dead += 1
	var good := maxf(n - dead - back * 1.4, 0.0) * float(f.get("air", 50.0)) / 50.0; var turning := []
	for i in maxi(n - dead, 0): turning.append(f.get("noise", 4.0))
	var roof: Dictionary = Parts.LIST["roof"].get(pick.get("roof", ""), {}) # they only help warm air out, so they do a bit less
	if roof.get("n", 0) > 0:
		var up: Dictionary = Parts.LIST["fan"][roof.like]; good += roof.n * 0.6 * up.air / 50.0
		if broken.get("roof") == "worn": good -= 0.6 * up.air / 50.0 # one of them stands still and rattles
		for i in roof.n - (1 if broken.get("roof") == "worn" else 0): turning.append(up.noise)
	return [clampf(0.35 + good * 0.2 * float(box.get("open", 1.0)), 0.35, 1.7), turning]
