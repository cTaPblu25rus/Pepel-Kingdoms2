extends Node2D


const LpcScript: = preload("res://scripts/lpc.gd")

var world
var peer: = 0
var body: Node2D
var label: Label
var bar_bg: ColorRect
var bar: ColorRect
var target: = Vector2.ZERO
var mode: = "over"
var area: = ""
var hp: = 100.0
var max_hp: = 100.0
var dead: = false
var riding: = ""
var level: = 1
var pname: = ""
var _anim: = "walk"
var _has_pos: = false


func _ready() -> void :
	add_to_group("remote_player")
	body = Node2D.new()
	body.set_script(LpcScript)
	add_child(body)
	label = Label.new()
	label.add_theme_font_size_override("font_size", 8)
	label.add_theme_color_override("font_color", Color(0.6, 1, 0.75))
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	label.add_theme_constant_override("outline_size", 3)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.position = Vector2(-50, -72)
	label.size = Vector2(100, 10)
	add_child(label)
	bar_bg = ColorRect.new()
	bar_bg.color = Color(0, 0, 0, 0.6)
	bar_bg.position = Vector2(-14, -60)
	bar_bg.size = Vector2(28, 3)
	add_child(bar_bg)
	bar = ColorRect.new()
	bar.color = Color(0.3, 1, 0.4)
	bar.position = Vector2(-14, -60)
	bar.size = Vector2(28, 3)
	add_child(bar)
	visible = false


func set_info(info: Dictionary) -> void :
	pname = str(info.get("name", "Игрок"))
	set_look(info.get("look", {}), int(info.get("level", 1)))


func set_look(look: Dictionary, lv: int) -> void :
	level = lv
	if body == null:
		return
	if not look.is_empty():
		var d: int = body.dir
		body.set_look(look)
		body.dir = d
	label.text = "%s · ур.%d" % [pname, level]



func apply_state(s: Array) -> void :
	target = Vector2(float(s[0]), float(s[1]))
	if not _has_pos:
		position = target
		_has_pos = true
	body.dir = int(s[2])
	var an: String = str(s[3])
	if an != _anim:
		_anim = an
		if an != "walk":
			body.play(an)
	body.walk(bool(s[4]))
	mode = str(s[5])
	area = str(s[6])
	hp = float(s[7])
	max_hp = max(1.0, float(s[8]))
	var was_dead: = dead
	dead = bool(s[9])
	riding = str(s[10])
	bar.size.x = 28.0 * clampf(hp / max_hp, 0.0, 1.0)
	bar.color = Color(0.3, 1, 0.4) if hp / max_hp > 0.35 else Color(1, 0.35, 0.3)
	if dead and not was_dead:
		body.play("hurt")
		modulate = Color(0.6, 0.6, 0.6, 0.7)
	elif not dead and was_dead:
		modulate = Color.WHITE



func same_place() -> bool:
	if world == null:
		return false
	return mode == world.mode and area == Net.area_key(world)



func in_world() -> bool:
	return _has_pos and mode == "over" and not dead


func _process(delta: float) -> void :
	visible = _has_pos and same_place()
	if not _has_pos:
		return
	var d: = target.distance_to(position)
	if d > 400.0:
		position = target
	else:
		position = position.lerp(target, clampf(delta * 12.0, 0.0, 1.0))



func take_damage(amount: float, src: Vector2) -> void :
	if dead:
		return
	body.modulate = Color(1, 0.35, 0.35)
	create_tween().tween_property(body, "modulate", Color.WHITE, 0.3)
	Net.hurt_remote(peer, amount, src)


func clear_line(a: Vector2, b: Vector2) -> bool:
	return world.player.clear_line(a, b)
