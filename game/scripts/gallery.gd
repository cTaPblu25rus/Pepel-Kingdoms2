extends Node2D


const LpcScript: = preload("res://scripts/lpc.gd")
var cam: Camera2D

func _ready() -> void :
	var bg: = ColorRect.new()
	bg.color = Color(0.36, 0.6, 0.3)
	bg.position = Vector2(-200, -200)
	bg.size = Vector2(6000, 6000)
	bg.z_index = -20
	add_child(bg)
	cam = Camera2D.new()
	cam.zoom = Vector2(0.5, 0.5)
	add_child(cam)
	cam.make_current()
	var files: = DirAccess.get_files_at("res://assets/obj")
	var x: = 20.0
	var y: = 140.0
	var rowh: = 0.0
	var ents: = Node2D.new()
	ents.y_sort_enabled = true
	add_child(ents)
	for f in files:
		if not f.ends_with(".png"):
			continue
		var tex: Texture2D = load("res://assets/obj/" + f)
		if tex.get_width() > 300:
			continue
		if x + tex.get_width() > 1260:
			x = 20
			y += rowh + 26
			rowh = 0
		var n: = Node2D.new()
		n.position = Vector2(x + tex.get_width() / 2.0, y + tex.get_height())
		var s: = Sprite2D.new()
		s.texture = tex
		s.centered = false
		s.position = Vector2( - tex.get_width() / 2.0, - tex.get_height())
		n.add_child(s)
		var l: = Label.new()
		l.text = f.get_basename()
		l.add_theme_font_size_override("font_size", 8)
		l.position = Vector2( - tex.get_width() / 2.0, 2)
		n.add_child(l)
		ents.add_child(n)
		x += tex.get_width() + 10
		rowh = max(rowh, tex.get_height())

	var rng: = RandomNumberGenerator.new()
	rng.seed = 5
	var jobs: = ["villager", "guard", "smith", "hunter", "healer", "king", "queen", "merchant", "child"]
	for i in 18:
		var c: = Node2D.new()
		c.set_script(LpcScript)
		c.position = Vector2(60 + (i % 9) * 140, 3200 + int(i / 9) * 120)
		ents.add_child(c)
		var j: String = jobs[i % jobs.size()]
		c.set_look(LpcScript.random_look(rng, "f" if i % 2 else "m", j, j == "child"))
		c.dir = 2
	for k in Db.MOBS.keys():
		pass
	cam.position = Vector2(640, 360)
