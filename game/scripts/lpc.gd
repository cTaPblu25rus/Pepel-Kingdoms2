extends Node2D


signal finished(anim: String)

const ANIM: = {
	"walk": {"cols": 9, "fps": 11.0, "loop": true}, 
	"slash": {"cols": 6, "fps": 16.0, "loop": false}, 
	"thrust": {"cols": 8, "fps": 16.0, "loop": false}, 
	"shoot": {"cols": 13, "fps": 26.0, "loop": false}, 
	"spellcast": {"cols": 7, "fps": 16.0, "loop": false}, 
	"hurt": {"cols": 6, "fps": 10.0, "loop": false}, 
}
const DIRS: = ["up", "left", "down", "right"]

var look: Dictionary = {}
var layers: Array = []
var anim: = "walk"
var dir: = 2
var frame_f: = 0.0
var moving: = false
var playing_once: = false
var speed_mul: = 1.0
var last_pose := -1


func set_look(l: Dictionary) -> void :
	look = l
	for c in get_children():
		c.queue_free()
	layers.clear()
	var order: Array = []
	var w: String = l.get("weapon", "")
	if w == "bow":
		order.append(["bow_bg", ""])
	elif w == "staff":
		order.append(["staff_bg", ""])
	elif w == "spear":
		order.append(["spear_bg", ""])
	if l.get("cape", "") != "":
		order.append(["cape_bg", l.get("cape", "")])
	order.append([l.get("body", "body_m"), l.get("skin", "")])
	order.append([l.get("head", "head_m"), l.get("skin", "")])
	if l.get("feet", "") != "":
		order.append([l["feet"], l.get("feet_col", "6a4a30")])
	if l.get("legs", "") != "":
		order.append([l["legs"], l.get("legs_col", "")])
	if l.get("torso", "") != "":
		order.append([l["torso"], l.get("torso_col", "")])
	if l.get("cape", "") != "":
		order.append(["cape_fg", l.get("cape", "")])
	if l.get("neck", "") != "":
		order.append([l["neck"], ""])
	if l.get("beard", "") != "":
		order.append([l["beard"], l.get("hair_col", "")])
	var hat: String = l.get("hat", "")
	if l.get("hair", "") != "" and hat not in ["helmet", "hood"] and not hat.begins_with("helm_"):
		order.append([l["hair"], l.get("hair_col", "")])
	if l.get("veil", false):
		order.append(["veil", ""])
	if l.get("hat", "") != "":
		order.append([l["hat"], l.get("hat_col", "")])
	if w == "dagger":
		order.append(["dagger", ""])
	elif w == "bow":
		order.append(["bow_fg", ""])
		order.append(["arrow", ""])
	elif w == "staff":
		order.append(["staff_fg", ""])
	elif w == "spear":
		order.append(["spear_fg", ""])
	for o in order:
		var s: = Sprite2D.new()
		s.centered = true
		s.offset = Vector2(0, -26)
		if str(o[1]) != "":
			s.modulate = Color.html("#" + str(o[1]))
		add_child(s)
		layers.append({"sprite": s, "key": str(o[0])})
	_apply_anim()


static func tex_for(key: String, a: String) -> Texture2D:
	return Game.res("res://assets/lpc/%s_%s.png" % [key, a])


func _apply_anim() -> void :
	last_pose = -1
	var spec: Dictionary = ANIM[anim]
	for L in layers:
		var s: Sprite2D = L["sprite"]
		var t: Texture2D = tex_for(L["key"], anim)
		if t == null:
			s.visible = false
			continue
		s.visible = true
		s.texture = t
		s.hframes = int(spec["cols"])
		s.vframes = max(1, int(t.get_height() / 64))
	_apply_frame()


func _apply_frame() -> void :
	var spec: Dictionary = ANIM[anim]
	var cols: = int(spec["cols"])
	var col: = int(frame_f) % cols
	if anim == "walk" and not moving:
		col = 0
	var pose := dir * 16 + col
	if pose == last_pose:
		return
	last_pose = pose
	for L in layers:
		var s: Sprite2D = L["sprite"]
		if not s.visible:
			continue
		var row: int = dir if s.vframes >= 4 else 0
		s.frame = clamp(row * cols + col, 0, s.hframes * s.vframes - 1)


func set_dir_vec(v: Vector2) -> void :
	if v.length() < 0.01:
		return
	if abs(v.x) > abs(v.y):
		dir = 3 if v.x > 0 else 1
	else:
		dir = 2 if v.y > 0 else 0


func play(a: String) -> void :
	if not ANIM.has(a):
		a = "walk"
	anim = a
	frame_f = 0.0
	playing_once = not bool(ANIM[a]["loop"])
	_apply_anim()


func walk(is_moving: bool) -> void :
	if playing_once:
		return
	moving = is_moving
	if anim != "walk":
		anim = "walk"
		_apply_anim()


func _process(delta: float) -> void :
	if layers.is_empty():
		return
	var spec: Dictionary = ANIM[anim]
	var cols: = int(spec["cols"])
	if anim == "walk":
		if moving:
			frame_f += delta * float(spec["fps"]) * speed_mul
			if frame_f >= cols:
				frame_f = 1.0
		else:
			frame_f = 0.0
	else:
		frame_f += delta * float(spec["fps"])
		if frame_f >= cols:
			if anim == "hurt":
				frame_f = cols - 0.01
				_apply_frame()
				if playing_once:
					playing_once = false
					finished.emit("hurt")
				return
			var done: = anim
			playing_once = false
			anim = "walk"
			frame_f = 0.0
			_apply_anim()
			finished.emit(done)
			return
	_apply_frame()



static func random_look(rng: RandomNumberGenerator, gender: String, job: String, child: bool = false) -> Dictionary:
	var l: = {}
	var skin: String = Db.SKINS[rng.randi() % Db.SKINS.size()]
	var hc: String = Db.HAIR_COLORS[rng.randi() % Db.HAIR_COLORS.size()]
	var cc: String = Db.CLOTH_COLORS[rng.randi() % Db.CLOTH_COLORS.size()]
	var lc: String = Db.CLOTH_COLORS[rng.randi() % Db.CLOTH_COLORS.size()]
	l["skin"] = skin
	l["hair_col"] = hc
	if child:
		l["body"] = "body_c"
		l["head"] = "head_c"
		l["hair"] = ["hairc_wavy", "hairc_short", "hairc_bangs"][rng.randi() % 3]
		l["torso"] = "shirt_c"
		l["torso_col"] = cc
		l["legs"] = "pants_c"
		l["legs_col"] = lc
		return l
	if gender == "f":
		l["body"] = "body_f"
		l["head"] = "head_f"
		l["hair"] = ["hair_long", "hair_bob", "hair_pixie", "hair_curly", "hair_bangs", "hair_long"][rng.randi() % 6]
		l["torso"] = ["shirt_f", "tunic_f", "robe_f"][rng.randi() % 3]
		l["legs"] = ["pants_f", "skirt_f"][rng.randi() % 2]
		l["feet"] = "shoes_f"
	else:
		l["body"] = "body_m"
		l["head"] = "head_m"
		l["hair"] = ["hair_plain", "hair_messy", "hair_buzz", "hair_bangs", "hair_plain"][rng.randi() % 5]
		l["torso"] = ["shirt_m", "vest_m", "shirt_m"][rng.randi() % 3]
		l["legs"] = "pants_m"
		l["feet"] = "boots_m"
		if rng.randf() < 0.35:
			l["beard"] = "beard"
	l["torso_col"] = cc
	l["legs_col"] = lc
	var fem: = gender == "f"
	match job:
		"guard":
			l["torso"] = "plate_f" if fem else "plate_m"
			l["torso_col"] = ""
			l["hat"] = "helmet"
			l["weapon"] = "spear"
		"smith":
			l["torso"] = "leather_f" if fem else "leather_m"
			l["torso_col"] = ""
		"hunter":
			l["torso"] = "leather_f" if fem else "leather_m"
			l["torso_col"] = ""
			l["hat"] = "hood"
			l["hat_col"] = "3a5a30"
			l["weapon"] = "bow"
		"lumberjack":
			l["torso"] = "vest_m" if not fem else "tunic_f"
			l["torso_col"] = ["8a3030", "6a4a2a", "2f6a3a"][rng.randi() % 3]
			l["weapon"] = "dagger"
			if not fem and rng.randf() < 0.6:
				l["beard"] = "beard"
		"adventurer":
			l["torso"] = "leather_f" if fem else "leather_m"
			l["torso_col"] = ""
			l["hat"] = ["helm_nasal", "hood", "helm_spangen", ""][rng.randi() % 4]
			l["hat_col"] = "5a3a6a"
			l["weapon"] = ["dagger", "bow", "staff", "spear"][rng.randi() % 4]
			if rng.randf() < 0.5:
				l["cape"] = ["8a3030", "305080", "2f6a3a", "6a3070"][rng.randi() % 4]
		"healer":
			l["torso"] = "robe_f" if fem else "shirt_m"
			l["torso_col"] = "e0e0e0"
			if not fem:
				l["hat"] = "wizard"
		"king", "queen":
			l["hat"] = "crown"
			l["torso_col"] = "802030"
			if fem:
				l["torso"] = "bodice_f"
				l["legs"] = "gown_f"
				l["legs_col"] = "802030"
			else:
				l["torso"] = "collared_m"
				l["legs"] = "flegs_m"
				l["legs_col"] = "2a2030"
		"count", "baron", "lady":
			l["torso"] = "bodice_f" if fem else ("collared_m" if job == "count" else "frock_m")
			l["legs"] = "gown_f" if fem else "flegs_m"
			l["torso_col"] = cc
			l["legs_col"] = cc if fem else "2a2a30"
			l["feet"] = "shoes_f" if fem else "shoes_m"
			if job == "baron" and not fem:
				l["neck"] = "bowtie"
			if job == "count" and fem:
				l["hat"] = "tiara"
		"elder":
			l["torso"] = "robe_f" if fem else "vest_m"
			l["hair_col"] = "e0e0e0"
			if not fem:
				l["beard"] = "beard"
		"royal", "knight":
			l["torso"] = "plate_f" if fem else "plate_m"
			l["torso_col"] = ""
			l["hat"] = "helm_great" if job == "knight" else "helmet"
			l["weapon"] = "spear" if job == "royal" else "dagger"
		"militia":
			l["torso"] = "leather_f" if fem else "leather_m"
			l["torso_col"] = ""
			l["hat"] = "hood"
			l["hat_col"] = "6a5a40"
			l["weapon"] = "spear"
		"advisor":
			l["torso"] = "robe_f"
			l["torso_col"] = "3a2a60"
			l["hat"] = "wizard"
			l["hair_col"] = "d0d0d0"
		"alchemist":
			l["torso"] = "robe_f"
			l["torso_col"] = "4a2f6a"
			l["hat"] = "wizard"
			l["hat_col"] = "4a2f6a"
		"apprentice":
			l["torso_col"] = "4f7a52"
		"priest":
			l["torso"] = "robe_f"
			l["torso_col"] = "f2ede0"
			l["cape"] = "c9a227"
			l["hair_col"] = "d8d8d8" if rng.randf() < 0.5 else l.get("hair_col", "")
			if not fem:
				l["beard"] = "beard"
		"nun":
			l["torso"] = "robe_f"
			l["torso_col"] = "26222e"
			l["hat"] = "hood"
			l["hat_col"] = "26222e"
		"jester":
			l["torso"] = "shirt_f" if fem else "shirt_m"
			l["torso_col"] = "c03090"
			l["legs_col"] = "e0c020"
			l["hat"] = "hood"
			l["hat_col"] = "30a040"
	return l
