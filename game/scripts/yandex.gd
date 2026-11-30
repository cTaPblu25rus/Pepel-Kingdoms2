extends Node



signal reward_done(ok: bool)

var web: = false
var sdk: = false
var lang: = "ru"
var ad_open: = false
var _cbs: Array = []
var _playing: = false
var _focus_lost: = false
var _save_t: = 0.0
var _last_reward: = -9999.0
const REWARD_CD: = 180.0


func _ready() -> void :
	process_mode = Node.PROCESS_MODE_ALWAYS
	web = OS.has_feature("web")
	if not web:
		return
	var w = JavaScriptBridge.get_interface("window")
	if w == null or w.PepelYa == null:
		return
	_bind(w.PepelYa, "onPause", func(_a): _sdk_pause(true))
	_bind(w.PepelYa, "onResume", func(_a): _sdk_pause(false))
	_bind(w.PepelYa, "onFocus", func(a): _focus(bool(a[0])))
	_bind(w.PepelYa, "onAdOpen", func(_a): _ad_state(true))
	_bind(w.PepelYa, "onAdClose", func(_a): _ad_state(false))
	_bind(w.PepelYa, "onReward", func(a): _rewarded(bool(a[0])))
	_bind(w.PepelYa, "onLang", func(a): lang = str(a[0]))
	JavaScriptBridge.eval("window.PepelYa.bound()", true)


func _bind(obj, name: String, f: Callable) -> void :
	var cb = JavaScriptBridge.create_callback(f)
	_cbs.append(cb)
	obj.setCb(name, cb)


func _js(code: String) -> void :
	if web:
		JavaScriptBridge.eval(code, true)



func loading_ready() -> void :
	_js("window.PepelYa && window.PepelYa.ready()")



func interstitial() -> void :
	_js("window.PepelYa && window.PepelYa.interstitial()")



func has_ads() -> bool:
	if web and not sdk:
		sdk = bool(JavaScriptBridge.eval("!!(window.PepelYa && window.PepelYa.hasSdk())", true))
	return sdk


func rewarded() -> bool:
	if not has_ads() or ad_open:
		return false
	_js("window.PepelYa.rewarded()")
	return true


func gift_ready() -> bool:
	return Time.get_ticks_msec() / 1000.0 - _last_reward >= REWARD_CD


func gift_wait() -> int:
	return int(ceil(REWARD_CD - (Time.get_ticks_msec() / 1000.0 - _last_reward)))


func _rewarded(ok: bool) -> void :
	if ok:
		_last_reward = Time.get_ticks_msec() / 1000.0
	reward_done.emit(ok)


func _ad_state(open: bool) -> void :
	ad_open = open
	_apply_pause()


func _sdk_pause(p: bool) -> void :
	set_meta("sdk_pause", p)
	_apply_pause()


func _focus(has: bool) -> void :
	_focus_lost = not has
	_apply_pause()
	if not has:
		_autosave()



func _apply_pause() -> void :
	var hold: = ad_open or bool(get_meta("sdk_pause", false))
	AudioServer.set_bus_mute(0, hold or _focus_lost)
	var w = _world()
	if hold:
		set_meta("was_paused", get_tree().paused if not has_meta("held") else get_meta("was_paused"))
		set_meta("held", true)
		get_tree().paused = true
	elif has_meta("held"):
		remove_meta("held")
		get_tree().paused = bool(get_meta("was_paused", false)) or (w != null and w.hud.modal)


func _world():
	var m = Net.main
	if m == null or m.current == null:
		return null
	var cur = m.current
	if cur.has_method("autosave") and cur.get("hud") != null and cur.get("player") != null:
		return cur
	return null


func _autosave() -> void :
	var w = _world()
	if w != null and w.player != null and not w.player.dead:
		w.autosave()


func _process(delta: float) -> void :
	if not web:
		return
	var w = _world()

	var playing: bool = w != null and not get_tree().paused and not w.hud.modal and not ad_open
	if playing != _playing:
		_playing = playing
		_js("window.PepelYa && window.PepelYa.gameplay(%s)" % ("true" if playing else "false"))

	if w != null:
		_save_t += delta
		if _save_t > 60.0:
			_save_t = 0.0
			_autosave()
