class_name Phone
extends Node
## Asks the phone for its fastest screen speed, and lowers the picture quality in small steps only if it can't keep up.

## [name, most pixels across, edge smoothing, fine shadow edges, how many pixels a simpler shape may be off]
const LOOKS := [["best", 1080, Viewport.MSAA_4X, 1.0, 1.0], ["high", 900, Viewport.MSAA_4X, 1.0, 1.0], ["medium", 800, Viewport.MSAA_2X, 0.0, 2.0], ["light", 660, Viewport.MSAA_2X, 0.0, 4.0], ["lightest", 520, Viewport.MSAA_DISABLED, 0.0, 6.0]]

var g: Node3D
var look := 0
var by_hand := false
var goal := 60.0
var _sum := 0.0
var _n := 0
var _late := 0 ## frames that missed the screen's beat
var _slow := 0 ## windows in a row that were too slow
var _settle := 3.0
var _worst := 0.0
var _asked := 0.0
var _before := 0.0 ## speed before the last step down
var _give_up := false ## stepping down did not help, so something else sets the pace


func start() -> void:
	var f := ConfigFile.new()
	if f.load("user://look.cfg") == OK: look = clampi(f.get_value("look", "step", 0), 0, LOOKS.size() - 1); by_hand = f.get_value("look", "by_hand", false)
	_use(); _fast_screen()


func fresh() -> void: _settle = 1.0; _sum = 0.0; _n = 0; _late = 0; _worst = 0.0


func _use() -> void:
	var q: Array = LOOKS[look]; var v := get_viewport(); var across := float(DisplayServer.window_get_size().x)
	v.msaa_3d = q[2]; v.scaling_3d_scale = clampf(float(q[1]) / maxf(across, 1.0), 0.3, 1.0); Kit.set_light("fine", q[3]); v.mesh_lod_threshold = q[4]; g.shadow.mesh_lod_threshold = q[4]; fresh()


func _save() -> void:
	var f := ConfigFile.new(); f.set_value("look", "step", look); f.set_value("look", "by_hand", by_hand); f.save("user://look.cfg")


## The badge at the top: tap to compare looks. After the last one the game chooses by itself again.
func next_look() -> void:
	look += 1; by_hand = true
	if look >= LOOKS.size(): look = 0; by_hand = false
	_use(); _save()


func frame(dt: float) -> void:
	var real := get_process_delta_time()
	_asked -= dt
	if _asked <= 0.0: _asked = 2.0; goal = maxf(DisplayServer.screen_get_refresh_rate(), 30.0) if OS.has_feature("mobile") else 60.0
	if _settle > 0.0: _settle -= dt; return
	_sum += real; _n += 1; _worst = maxf(_worst, real)
	if real > 1.35 / goal: _late += 1
	if _sum < 0.75: return
	var fps := _n / _sum; var late := float(_late) / _n; _sum = 0.0; _n = 0; _late = 0
	g.speed.visible = true; g.speed.text = "%d fps  ·  %s%s" % [roundi(fps), LOOKS[look][0], "" if by_hand else "  ·  auto"]
	g.report.text = "This phone: %s, %d fps on a %d Hz screen at the “%s” look. Tap the number at the top to compare looks." % [RenderingServer.get_video_adapter_name(), roundi(fps), roundi(goal), LOOKS[look][0]]
	_slow = _slow + 1 if late > 0.25 else 0
	if by_hand or _give_up or not OS.has_feature("mobile"): return
	if _before > 0.0: # a lower look has to earn its keep
		if fps < _before * 1.08: _give_up = true; look -= 1; _use(); _save(); return
		_before = 0.0
	if _slow >= 3 and look < LOOKS.size() - 1: _slow = 0; _before = fps; look += 1; _use(); _save()


## Android runs many apps at 60 even on a 120 Hz screen unless the app asks for more.
func _fast_screen() -> void:
	if not OS.has_feature("android") or not Engine.has_singleton("AndroidRuntime"): return
	var android = Engine.get_singleton("AndroidRuntime"); var activity = android.getActivity()
	if activity == null: return
	activity.runOnUiThread(android.createRunnableFromGodotCallable(func() -> void:
		var window = activity.getWindow(); var screen = activity.getWindowManager().getDefaultDisplay()
		if window == null or screen == null: return
		var now = screen.getMode(); var best = null; var top := 0.0
		for m in screen.getSupportedModes():
			if m.getPhysicalWidth() == now.getPhysicalWidth() and m.getPhysicalHeight() == now.getPhysicalHeight() and m.getRefreshRate() > top: top = m.getRefreshRate(); best = m
		if best == null: return
		var a = window.getAttributes(); a.preferredDisplayModeId = best.getModeId(); a.preferredRefreshRate = top; window.setAttributes(a)))
