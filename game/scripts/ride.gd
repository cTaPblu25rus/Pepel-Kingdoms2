extends Node2D


const SCL: = 0.8

const FEET: = [108.0, 94.0, 98.0, 94.0]
const CUT: = [74.0, 60.0, 60.0, 60.0]
const RIDER_Y: = [-14.0, -16.0, -24.0, -16.0]
const TINT: = {"horse": Color(1, 1, 1, 1), "ghost": Color(0.62, 0.92, 1.0, 0.72), "fire": Color(1.0, 0.62, 0.4, 1)}

var back: Sprite2D
var front: Sprite2D
var kind: = ""
var color: = "brown"
var dir: = 2
var t: = 0.0
var moving: = false


func _init() -> void :
	back = Sprite2D.new()
	front = Sprite2D.new()
	for s in [back, front]:
		s.centered = false
		s.region_enabled = true
		s.scale = Vector2(SCL, SCL)
	visible = false


func setup(k: String, c: String) -> void :
	kind = k
	color = c
	var tex_c: = c
	if k == "ghost":
		tex_c = "white"
	elif k == "fire":
		tex_c = "golden"
	var tex: Texture2D = Game.res("res://assets/mount/horse_%s.png" % tex_c)
	back.texture = tex
	front.texture = tex
	back.modulate = TINT.get(k, Color.WHITE)
	front.modulate = back.modulate
	visible = k != ""
	back.visible = visible
	front.visible = visible
	_apply()


func rider_offset() -> float:
	return RIDER_Y[dir]


func update(d: int, is_moving: bool, delta: float) -> void :
	if kind == "":
		return
	dir = d
	moving = is_moving
	t += delta * (10.0 if moving else 1.2)
	_apply()


func _apply() -> void :
	var row: = dir if moving else 4 + dir
	var col: = int(t) % 4 if moving else 0
	if not moving and int(t / 6.0) % 3 == 2:
		row = 9 + dir
		col = int(t * 2.0) % 4
	var fx: = col * 128.0
	var fy: = row * 128.0
	var feet: float = FEET[dir]
	var cut: float = CUT[dir]
	back.region_rect = Rect2(fx, fy, 128, 128)
	back.position = Vector2(-64.0 * SCL, - feet * SCL)
	front.region_rect = Rect2(fx, fy + cut, 128, 128 - cut)
	front.position = Vector2(-64.0 * SCL, (cut - feet) * SCL)
