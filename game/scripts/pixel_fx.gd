extends RefCounted
## Optional atlas adapter for patch-gg/pixelfx, pinned in tools/export_pixelfx.sh.
## Original effects remain intact when atlases are absent or quality is low.
static var cache: Dictionary = {}

static func _load_atlas(id: String) -> Dictionary:
	if cache.has(id):
		return cache[id]
	var base := "res://assets/pixelfx/" + id
	if not ResourceLoader.exists(base + ".png") or not FileAccess.file_exists(base + ".json"):
		cache[id] = {}
		return {}
	var tex := load(base + ".png") as Texture2D
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(base + ".json"))
	if tex == null or not data is Dictionary:
		return {}
	var entries: Variant = data.get("frames", [])
	if not entries is Array or entries.is_empty() or entries.size() > 512:
		return {}
	var frames := SpriteFrames.new()
	frames.set_animation_loop("default", false)
	frames.set_animation_speed("default", 12.0)
	var frame_size := Vector2.ZERO
	for item in entries:
		if not item is Dictionary or not item.get("frame", null) is Dictionary:
			return {}
		var r: Dictionary = item["frame"]
		var region := Rect2(float(r.get("x", 0)), float(r.get("y", 0)), float(r.get("w", 0)), float(r.get("h", 0)))
		if region.size.x <= 0.0 or region.size.y <= 0.0 or not Rect2(Vector2.ZERO, tex.get_size()).encloses(region):
			return {}
		var a := AtlasTexture.new()
		a.atlas = tex
		a.region = region
		frames.add_frame("default", a, clampf(float(item.get("duration", 83.3)), 10.0, 1000.0) * 0.012)
		if frame_size == Vector2.ZERO:
			frame_size = region.size
	var offset := Vector2.ZERO
	var pivot: Variant = data.get("meta", {}).get("pixelfx", {}).get("pivot", null)
	if pivot is Array and pivot.size() >= 2:
		offset = frame_size * 0.5 - Vector2(float(pivot[0]), float(pivot[1]))
	var result := {"frames": frames, "offset": offset}
	cache[id] = result
	return result

static func play(parent: Node2D, id: String, p: Vector2, visual_scale: float) -> void:
	if parent.get_tree().get_nodes_in_group("pixelfx_optional").size() >= 4:
		return
	var data := _load_atlas(id)
	if data.is_empty():
		return
	var sprite := AnimatedSprite2D.new()
	sprite.sprite_frames = data["frames"]
	sprite.offset = data["offset"]
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.position = p
	sprite.scale = Vector2.ONE * visual_scale
	sprite.modulate = Color(1.0, 1.0, 1.0, 0.8)
	sprite.add_to_group("pixelfx_optional")
	parent.add_child(sprite)
	sprite.animation_finished.connect(sprite.queue_free)
	sprite.play("default")
