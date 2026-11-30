extends Node


var SAVE_PATH: = "user://kingdoms.save"
const SETTINGS_PATH: = "user://settings.cfg"
const INV_SIZE: = 32
const HOTBAR: = 8
const DAY_MIN: = 1440.0
const MIN_PER_SEC: = 2.0

var state: Dictionary = {}
var font: Font
var title_font: Font
var bold_font: Font
var music_player: AudioStreamPlayer
var _music_name: = ""
var _cache: Dictionary = {}
var _sfx_count: = 0
var no_audio := DisplayServer.get_name() == "headless"
const GRAPHICS_NAMES = ["Низкая", "Средняя", "Высокая", "Ультра"]
const FPS_LIMITS = [30, 60, 90, 120, 0]
var settings: = {"music": 0.7, "sfx": 0.9, "joy": 1.0, "last_ip": "", "server_address": "", "server_port": 7777, "quality": 1, "fps_limit": 60, "show_fps": false}
var fps_overlay: CanvasLayer
var fps_label: Label
var fps_timer := 0.0


func _ready() -> void :
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--save="):
			SAVE_PATH = a.substr(7)
	process_mode = Node.PROCESS_MODE_ALWAYS
	var sym: Font = load("res://assets/ui/symbols.ttf")
	var med: FontFile = load("res://assets/ui/text_med.ttf")
	var bold: FontFile = load("res://assets/ui/text_bold.ttf")
	if sym != null:
		med.fallbacks = [sym]
		bold.fallbacks = [sym]
	font = med
	bold_font = bold
	title_font = load("res://assets/ui/font.ttf")
	if title_font is FontFile:
		(title_font as FontFile).fallbacks = [font]
	_setup_input()
	music_player = AudioStreamPlayer.new()
	add_child(music_player)
	_load_settings()
	new_state({})



func new_state(char_data: Dictionary) -> void :
	var prof: String = char_data.get("prof", "warrior")
	var pd: Dictionary = Db.PROFESSIONS.get(prof, Db.PROFESSIONS["warrior"])
	state = {
		"version": 2, 
		"seed": int(char_data.get("seed", randi() % 999999)), 
		"time": 8.0 * 60.0, 
		"player": {
			"name": char_data.get("name", "Странник"), 
			"gender": char_data.get("gender", "m"), 
			"prof": prof, 
			"look": char_data.get("look", {}), 
			"level": 1, "xp": 0, "gold": 30 + int(pd.get("gold", 0)), 
			"max_hp": 100.0 + float(pd.get("hp", 0)), "hp": 100.0 + float(pd.get("hp", 0)), 
			"max_mp": 60.0 + float(pd.get("mp", 0)), "mp": 60.0 + float(pd.get("mp", 0)), 
			"st": 100.0, "food": 80.0, "drink": 80.0, 
			"x": 0.0, "y": 0.0, 
			"inv": [], "sel": 0, 
			"equip": {"armor": "", "head": ""}, 
			"kills": 0, 
		}, 
		"chunks": {}, 
		"containers": {}, 
		"npcs": {}, 
		"spouse": {}, 
		"children": [], 
		"home": [], 
		"tamed": [], 
		"quests": [], 
		"quests_done": 0, 
		"rep": {}, 
		"towns_known": {}, 
		"explored": {}, 
		"cave": "", 
		"cave_return": [], 
		"caves_cleared": {}, 
		"flags": {}, 
		"next_qid": 1, 
	}
	var inv: Array = []
	for i in INV_SIZE:
		inv.append({})
	state["player"]["inv"] = inv
	for id in pd.get("items", {}).keys():
		add_item(id, int(pd["items"][id]))
	add_item("axe" if not prof in ["smith", "lumberjack", "builder", "berserker"] else "potion_hp", 1)
	if prof == "mage":
		pass


func P() -> Dictionary:
	return state["player"]



const SKILLS: = {
	"str": {"n": "Сила", "d": "+8% урона в ближнем бою за ранг", "icon": "sword_iron"}, 
	"archery": {"n": "Меткость", "d": "+8% урона из лука, стрельба быстрее", "icon": "bow"}, 
	"magic": {"n": "Чародейство", "d": "+8% урона чарами, −8% расхода маны", "icon": "staff"}, 
	"vit": {"n": "Стойкость", "d": "+15 к здоровью за ранг", "icon": "armor_iron"}, 
	"gather": {"n": "Добытчик", "d": "Быстрее рубка и добыча, шанс двойной добычи", "icon": "pickaxe"}, 
	"craft": {"n": "Мастер", "d": "Шанс 10% за ранг создать вдвое больше", "icon": "workbench"}, 
	"charm": {"n": "Обаяние", "d": "Жители теплеют быстрее, цены ниже на 3% за ранг", "icon": "flowers"}, 
	"survival": {"n": "Выживание", "d": "Голод и жажда растут на 8% медленнее за ранг", "icon": "meat"}, 
}
const SKILL_MAX: = 5


func skill(k: String) -> int:
	return int(P().get("skills", {}).get(k, 0))


func upg(id: String) -> int:
	return int(P().get("upg", {}).get(id, 0))


func buff(k: String) -> bool:
	var b: Dictionary = P().get("buffs", {})
	if float(b.get(k, -1.0)) > minutes():
		return true

	return k in ["str", "speed", "def", "regen"] and float(b.get("brew", -1.0)) > minutes()



func gear(k: String) -> float:
	var t: = 0.0
	var eq: Dictionary = P()["equip"]
	for slot in eq.keys():
		var id: String = eq[slot]
		if id == "":
			continue
		t += float(Db.item(id).get(k, 0.0))
		if k == "def" and Db.item(id).has("def"):
			t += upg(id)
	return t


func flag(n: String) -> bool:
	return bool(state["flags"].get(n, false))


func set_flag(n: String, v = true) -> void :
	state["flags"][n] = v


func prof() -> String:
	return str(P()["prof"])



func perk(k: String, def: float = 1.0) -> float:
	return float(Db.PROFESSIONS.get(prof(), {}).get("perks", {}).get(k, def))



func inv() -> Array:
	return P()["inv"]


func count_item(id: String) -> int:
	var c: = 0
	for s in inv():
		if s.get("id", "") == id:
			c += int(s["c"])
	return c


func max_stack(id: String) -> int:
	var t: String = Db.item(id).get("t", "res")
	if t in ["tool", "weapon", "armor"]:
		return 1
	return 99



func add_item(id: String, n: int) -> int:
	if n <= 0 or id == "":
		return 0
	var ms: = max_stack(id)
	var a: = inv()
	for s in a:
		if s.get("id", "") == id and int(s["c"]) < ms:
			var put: int = min(n, ms - int(s["c"]))
			s["c"] = int(s["c"]) + put
			n -= put
			if n <= 0:
				return 0
	for i in a.size():
		if a[i].is_empty():
			var put2: int = min(n, ms)
			a[i] = {"id": id, "c": put2}
			n -= put2
			if n <= 0:
				return 0
	return n


func remove_item(id: String, n: int) -> bool:
	if count_item(id) < n:
		return false
	var a: = inv()
	for i in range(a.size() - 1, -1, -1):
		if n <= 0:
			break
		if a[i].get("id", "") == id:
			var take: int = min(n, int(a[i]["c"]))
			a[i]["c"] = int(a[i]["c"]) - take
			n -= take
			if int(a[i]["c"]) <= 0:
				a[i] = {}
	return true


func remove_slot(i: int, n: int = 1) -> void :
	var a: = inv()
	if a[i].is_empty():
		return
	a[i]["c"] = int(a[i]["c"]) - n
	if int(a[i]["c"]) <= 0:
		a[i] = {}


func selected() -> Dictionary:
	var i: = int(P()["sel"])
	return inv()[i]


func selected_id() -> String:
	return str(selected().get("id", ""))


func can_craft(r: Dictionary) -> bool:
	for k in r["need"].keys():
		if count_item(k) < int(r["need"][k]):
			return false
	return true



func minutes() -> float:
	return float(state["time"])


func day() -> int:
	return int(minutes() / DAY_MIN) + 1


func hour() -> float:
	return fmod(minutes(), DAY_MIN) / 60.0


func is_night() -> bool:
	var h: = hour()
	return h >= 21.0 or h < 5.5


func clock_text() -> String:
	var h: = int(hour())
	var m: = int(fmod(minutes(), 60.0))
	return "%s • День %d  %02d:%02d" % [preload("res://scripts/living_world.gd").season(day()), day(), h, m]



func save_game() -> void :
	if Net.guest():
		_save_guest()
		return
	_write_save(state)


func _write_save(snapshot: Dictionary) -> void:
	var temp := SAVE_PATH + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null:
		push_warning("Не удалось открыть временное сохранение.")
		return
	file.store_var(snapshot)
	file.flush()
	var ok := file.get_error() == OK
	file.close()
	if not ok:
		push_warning("Не удалось записать сохранение.")
		return
	var current := ProjectSettings.globalize_path(SAVE_PATH)
	var backup := current + ".bak"
	if FileAccess.file_exists(current) and not _read_snapshot(current).is_empty():
		if DirAccess.rename_absolute(current, backup) != OK:
			push_warning("Не удалось обновить резервное сохранение.")
			return
	if DirAccess.rename_absolute(ProjectSettings.globalize_path(temp), current) != OK:
		push_warning("Не удалось завершить сохранение.")


func _read_snapshot(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null or file.get_length() < 4:
		return {}
	var length := file.get_32()
	if length != file.get_length() - 4:
		return {}
	file.seek(0)
	var snapshot = file.get_var(false)
	if snapshot is Dictionary and snapshot.get("version") == 2 and snapshot.get("player") is Dictionary:
		return snapshot
	return {}


func read_save() -> Dictionary:
	var snapshot := _read_snapshot(SAVE_PATH)
	return _read_snapshot(SAVE_PATH + ".bak") if snapshot.is_empty() else snapshot


func _save_guest() -> void :
	var own: = read_save()
	if own.is_empty():
		return
	var mine: Dictionary = state["player"].duplicate(true)
	var old: Dictionary = own.get("player", {})
	mine["x"] = old.get("x", 0.0)
	mine["y"] = old.get("y", 0.0)
	own["player"] = mine
	for k in ["skills", "upg", "buffs", "stats", "flags"]:
		if state.has(k):
			own[k] = state[k]
	_write_save(own)


func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH) or FileAccess.file_exists(SAVE_PATH + ".bak")


func load_game() -> bool:
	var s := read_save()
	if not s.is_empty():
		new_state({})
		for k in s.keys():
			state[k] = s[k]
		_fix_romance()
		return true
	return false



func _fix_romance() -> void :
	var pg: = str(P().get("gender", "m"))
	var fi: Dictionary = state.get("fiance", {})
	if not fi.is_empty() and str(fi.get("gender", "")) == pg:
		if state["npcs"].has(str(fi.get("id", ""))):
			state["npcs"][str(fi["id"])]["status"] = "friend"
		state.erase("fiance")
	var sp: Dictionary = state.get("spouse", {})
	if not sp.is_empty() and str(sp.get("gender", "")) == pg:
		state["spouse"] = {}


func delete_save() -> void :
	for suffix in ["", ".bak", ".tmp"]:
		var path := ProjectSettings.globalize_path(SAVE_PATH + suffix)
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)


func _load_settings() -> void :
	var cf: = ConfigFile.new()
	if cf.load(SETTINGS_PATH) == OK:
		for k in settings.keys():
			settings[k] = cf.get_value("s", k, settings[k])
	apply_settings()


func save_settings() -> void :
	var cf: = ConfigFile.new()
	for k in settings.keys():
		cf.set_value("s", k, settings[k])
	cf.save(SETTINGS_PATH)
	apply_settings()


func graphics_quality() -> int:
	return clampi(int(settings.get("quality", 1)), 0, 3)


func _process(delta: float) -> void:
	if fps_label == null or not fps_label.visible:
		return
	fps_timer += delta
	if fps_timer >= 0.5:
		fps_timer = 0.0
		fps_label.text = "%d FPS" % Engine.get_frames_per_second()


func apply_settings() -> void :
	settings["quality"] = graphics_quality()
	var cap := int(settings.get("fps_limit", 60))
	if not FPS_LIMITS.has(cap): cap = 60
	settings["fps_limit"] = cap
	Engine.max_fps = cap
	if fps_overlay == null:
		fps_overlay = CanvasLayer.new()
		fps_overlay.layer = 100
		add_child(fps_overlay)
		fps_label = Label.new()
		fps_label.position = Vector2(6, 40)
		fps_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		fps_label.add_theme_font_size_override("font_size", 10)
		fps_label.add_theme_color_override("font_outline_color", Color.BLACK)
		fps_label.add_theme_constant_override("outline_size", 4)
		fps_overlay.add_child(fps_label)
	fps_label.visible = bool(settings.get("show_fps", false))
	for node in get_tree().get_nodes_in_group("graphics_campfire"):
		if is_instance_valid(node):
			var amount: int = [8, 16, 30, 48][graphics_quality()]
			if node.amount != amount: node.amount = amount
	if music_player != null and music_player.playing:
		music_player.volume_db = _vol_db(float(settings["music"])) - 8.0


func _vol_db(v: float) -> float:
	return linear_to_db(max(v, 0.001))



func _add_keys(action: String, keys: Array) -> void :
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for k in keys:
		var ev: = InputEventKey.new()
		ev.physical_keycode = k
		InputMap.action_add_event(action, ev)


func _setup_input() -> void :
	_add_keys("up", [KEY_W, KEY_UP])
	_add_keys("down", [KEY_S, KEY_DOWN])
	_add_keys("left", [KEY_A, KEY_LEFT])
	_add_keys("right", [KEY_D, KEY_RIGHT])
	_add_keys("attack", [KEY_SPACE, KEY_J])
	_add_keys("use", [KEY_E, KEY_K])
	_add_keys("inventory", [KEY_I, KEY_TAB])
	_add_keys("build", [KEY_B])
	_add_keys("map", [KEY_M])
	_add_keys("journal", [KEY_Q])
	_add_keys("pause", [KEY_ESCAPE, KEY_P])
	for i in 8:
		_add_keys("slot%d" % i, [KEY_1 + i])



func res(path: String):
	if _cache.has(path):
		return _cache[path]
	var r = null
	if ResourceLoader.exists(path):
		r = load(path)
	_cache[path] = r
	return r


func sfx(sname: String, vol: float = 0.0, pitch_var: float = 0.08) -> void :
	if no_audio or _sfx_count > 16 or float(settings["sfx"]) <= 0.01:
		return
	var st: AudioStream = res("res://assets/sfx/" + sname)
	if st == null:
		return
	var p: = AudioStreamPlayer.new()
	p.stream = st
	p.volume_db = vol + _vol_db(float(settings["sfx"]))
	p.pitch_scale = randf_range(1.0 - pitch_var, 1.0 + pitch_var)
	add_child(p)
	_sfx_count += 1
	p.finished.connect(_on_sfx_done.bind(p))
	p.play()


func _on_sfx_done(p: AudioStreamPlayer) -> void :
	_sfx_count -= 1
	p.queue_free()


func music(mname: String) -> void :
	if no_audio or mname == _music_name:
		return
	_music_name = mname
	if mname == "":
		music_player.stop()
		return
	var st: AudioStream = res("res://assets/music/" + mname)
	if st == null:
		return
	if st is AudioStreamOggVorbis:
		(st as AudioStreamOggVorbis).loop = true
	elif st is AudioStreamMP3:
		(st as AudioStreamMP3).loop = true
	music_player.stream = st
	music_player.volume_db = -40.0
	music_player.play()
	var tw: = create_tween()
	tw.tween_property(music_player, "volume_db", _vol_db(float(settings["music"])) - 8.0, 1.5)



func light_texture(size: int = 256) -> GradientTexture2D:
	var key: = "light%d" % size
	if _cache.has(key):
		return _cache[key]
	var g: = Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	var t: = GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = size
	t.height = size
	_cache[key] = t
	return t


func fx_frames(path: String, fw: int, fh: int, count: int, fps: float, loop: bool = false) -> SpriteFrames:
	var key: = "fx" + path + str(fps) + str(loop) + str(count)
	if _cache.has(key):
		return _cache[key]
	var tex: Texture2D = load(path)
	var cols: = int(tex.get_width() / fw)
	var sf: = SpriteFrames.new()
	sf.set_animation_speed("default", fps)
	sf.set_animation_loop("default", loop)
	for i in count:
		var at: = AtlasTexture.new()
		at.atlas = tex
		at.region = Rect2((i % cols) * fw, int(i / cols) * fh, fw, fh)
		sf.add_frame("default", at)
	_cache[key] = sf
	return sf



static func hash01(a: int, b: int, salt: int = 0) -> float:
	var h: int = (a * 374761393 + b * 668265263 + salt * 1274126177) & 2147483647
	h = ((h ^ (h >> 13)) * 1274126177) & 2147483647
	h = h ^ (h >> 16)
	return float(h % 100000) / 100000.0


static func hashi(a: int, b: int, salt: int, n: int) -> int:
	return int(hash01(a, b, salt) * n) % max(n, 1)
