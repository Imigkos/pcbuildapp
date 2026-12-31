extends SceneTree
## Checks that PCs behave sensibly: run with  godot --headless --path game -s ../tools/perf_check.gd
var bad := 0
func want(ok: bool, what: String) -> void:
	if not ok: bad += 1; print("WRONG: ", what)
func _init() -> void:
	# stand-in figures while a part has none of its own
	var L: Dictionary = Parts.LIST
	for b in Parts.samples():
		var o := Perf.of(b); print("%s %s %s %s: %s" % [b.cpu, b.cooler, b.gpu, b["case"], o])
		want(o.stop == "", "a sound PC stops: %s" % o.stop)
		want(o.gpu_c < 88, "the card is too hot in a sound PC: %d" % o.gpu_c)
		for m in [["film", "on"], ["cpufan", "out"]]:
			var h := Perf.of(b, {m[0]: m[1]}); want(h.cpu_c > o.cpu_c or h.stop != "", "%s makes no difference" % m[0]); want(h.score <= o.score, "%s makes it faster" % m[0]); print("   %s: %d C, score %d, %s at %d s" % [m[0], h.cpu_c, h.score, h.stop, h.stop_at])
		var i := Perf.of(b, {"screen": 0}); want(i.igpu == Parts.LIST.cpu[b.cpu].igpu, "picture from the processor"); want(not i.igpu or i.fps < 12, "the processor draws too fast: %d" % i.fps)
		want(Perf.of(b, {}, {"gpu": "worn"}).gpu_c > 90, "a worn card stays cool"); want(Perf.of(b, {"film": "on"}).healthy_score == o.score, "healthy score")
		want(Perf.of(b, {"dir0": "back", "rear": "out"}).case_c > o.case_c, "bad airflow makes no difference")
		for k in [["cooler", "dry"], ["cooler", "worn"], ["psu", "weak"], ["gpu", "crash"], ["gpu", "artifacts"], ["ram", "errors"], ["gpu", "worn"], ["fan", "worn"]]:
			var h := Perf.of(b, {}, {k[0]: k[1]}); print("   %s %s: cpu %d, gpu %d, score %d, %s at %d s" % [k[0], k[1], h.cpu_c, h.gpu_c, h.score, h.stop, h.stop_at])
			want(h.stop != "" or h.score < o.score or h.cpu_c > o.cpu_c or h.case_c > o.case_c or h.gpu_c > o.gpu_c, "%s %s can't be noticed" % k)
		if L.roof[b.get("roof", "open")].n > 0:
			var h := Perf.of(b, {}, {"roof": "worn"}); want(h.noise > o.noise and h.case_c >= o.case_c and h.stop == "", "a worn roof fan can't be noticed: %s dB, was %s" % [h.noise, o.noise])
	for role in L:
		for id in L[role]:
			for f in {"cpu": ["price", "score"], "gpu": ["price", "score"], "cooler": ["price", "noise"], "fan": ["price", "noise", "air"], "case": ["price", "open"]}.get(role, ["price"]): want(L[role][id].has(f), "%s has no %s" % [id, f])
	print("PERF OK" if bad == 0 else "%d wrong" % bad); quit(1 if bad else 0)
