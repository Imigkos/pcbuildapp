class_name Perf
## How a PC behaves, worked out from its parts and what is wrong with it. Nothing here touches the screen, so everybody can ask:
## the monitor, the clients and the parts list. The figures are our own estimates, not measured benchmarks.

## pick: role -> part. made: mistakes (see Faults.made). broken: role -> what is wrong with that part (see docs/next.md).
## Gives: score, cpu_score, gpu_score, fps, cpu_c, gpu_c, case_c (full load), idle_c, watts, supply, noise (dB), slowed,
## stop: "" fine, "heat" switches off, "power" switches off, "black" picture goes, "blue" stop screen. stop_at: seconds into the benchmark.
static func of(pick: Dictionary, made := {}, broken := {}) -> Dictionary:
	var q := {}
	for r in Parts.LIST: q[r] = Parts.LIST[r].get(pick.get(r, ""), {})
	var cpu: Dictionary = q.cpu; var gpu: Dictionary = q.gpu; var o := {"stop": "", "stop_at": 0.0}
	var fans := _fans(pick, made, broken); var air: float = fans[0]
	var gpu_w: float = gpu.get("watts", 0); var cpu_w: float = cpu.get("peak", 65)
	o.case_c = 24.0 + (gpu_w * 0.62 + cpu_w * 0.45) * 0.115 / maxf(air, 0.35)
	var keep: float = q.cooler.get("keep", 100); var hold := 1.0
	if made.get("cpufan") is String or broken.get("cooler") == "worn": hold *= 0.34
	if made.has("film"): hold *= 0.22
	if broken.get("cooler") == "dry": hold *= 0.45
	o.cpu_c = o.case_c + 52.0 * cpu_w / (keep * hold); o.gpu_c = o.case_c + 32.0 + gpu_w * 0.03 + (22.0 if broken.get("gpu") == "worn" else 0.0)
	o.idle_c = 27.0 + 9.0 / hold
	var slow := clampf(1.0 - (o.cpu_c - 95.0) / 90.0, 0.35, 1.0); var slow_g := clampf(1.0 - (o.gpu_c - 86.0) / 60.0, 0.5, 1.0)
	o.slowed = slow < 1.0 or slow_g < 1.0
	var ram_ok := 0.93 if made.has("ram_slot") or made.has("slow_ram") else 1.0
	o.cpu_score = roundi(float(cpu.get("score", 1000)) * slow * ram_ok); o.gpu_score = roundi(float(gpu.get("score", 0)) * slow_g)
	# a slow half holds back the quick one
	o.score = roundi(1.0 / (0.25 / maxf(o.cpu_score, 1.0) + 0.75 / maxf(o.gpu_score, 1.0))) if o.gpu_score > 0 else roundi(o.cpu_score * 0.12)
	o.fps = roundi(minf(o.gpu_score / 85.0, o.cpu_score / 60.0))
	o.watts = roundi(cpu_w * 0.9 + gpu_w + 60.0); o.supply = int(q.psu.get("w", 500) * (0.5 if broken.get("psu") == "weak" else 1.0))
	o.noise = snappedf(24.0 + 10.0 * log(1.0 + fans[1] + float(q.cooler.get("noise", 5)) / 5.0 + gpu_w / 120.0) / log(10.0), 0.5)
	if o.cpu_c >= 118.0: o.stop = "heat"; o.stop_at = clampf(26.0 - (o.cpu_c - 118.0) * 0.12, 5.0, 26.0)
	elif o.watts > o.supply: o.stop = "power"; o.stop_at = 9.0
	elif broken.get("gpu") in ["crash", "artifacts"]: o.stop = "black"; o.stop_at = 14.0
	elif broken.get("ram") == "errors": o.stop = "blue"; o.stop_at = 11.0
	for k in ["cpu_c", "gpu_c", "case_c", "idle_c"]: o[k] = roundi(minf(o[k], 118.0))
	return o


## [how well air moves, 1 is good; how much noise the case fans add]
static func _fans(pick: Dictionary, made: Dictionary, broken: Dictionary) -> Array:
	var box: Dictionary = Parts.LIST["case"].get(pick.get("case", ""), {}); var n: int = int(box.get("front", 2)) + 1
	var f: Dictionary = Parts.LIST.get("fan", {}).get(pick.get("fan", ""), {}); var air: float = f.get("air", 50.0); var good := 0.0
	var dead := 0; var back := 0
	for id in made:
		if (id as String).begins_with("dir"): back += 1
		elif id == "rear" or (id as String).begins_with("fan"): dead += 1
	if broken.get("fan") == "worn": dead += 1
	good = maxf(n - dead - back * 1.4, 0.0) * air / 50.0
	return [clampf(0.35 + good * 0.2 * float(box.get("open", 1.0)), 0.35, 1.7), maxf(n - dead, 0) * float(f.get("noise", 5.0)) / 5.0]
