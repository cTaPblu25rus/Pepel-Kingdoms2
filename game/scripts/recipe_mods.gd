extends RefCounted

const FOLDER := "user://mods/"
const EXAMPLE := '{"id":"field_medicine","output":"potion_hp","count":1,"ingredients":{"berries":6}}'

static func recipe(data: Variant, items: Dictionary) -> Dictionary:
	if not data is Dictionary:
		return {}
	var id = data.get("id")
	var output = data.get("output")
	var need = data.get("ingredients")
	var count = data.get("count", 1)
	if not id is String or not id.is_valid_identifier() or id.length() > 48:
		return {}
	if not output is String or not items.has(output) or not _quantity(count):
		return {}
	if not need is Dictionary or need.is_empty() or need.size() > 4:
		return {}
	var ingredients := {}
	for item in need:
		if not items.has(item) or not _quantity(need[item]):
			return {}
		ingredients[item] = int(need[item])
	return {"o": output, "c": int(count), "need": ingredients, "st": "", "mod_id": id}

static func _quantity(value: Variant) -> bool:
	return (value is float or value is int) and value >= 1 and value <= 99 and int(value) == value

static func load_all(items: Dictionary, recipes: Array) -> void:
	if not DirAccess.dir_exists_absolute(FOLDER):
		return
	for file in DirAccess.get_files_at(FOLDER):
		if file.get_extension() != "json":
			continue
		var handle := FileAccess.open(FOLDER + file, FileAccess.READ)
		if handle == null or handle.get_length() > 8192:
			continue
		var r := recipe(JSON.parse_string(handle.get_as_text()), items)
		if not r.is_empty() and file == str(r.mod_id) + ".json":
			recipes.push_front(r)

static func install(source: String, items: Dictionary, recipes: Array) -> String:
	if source.to_utf8_buffer().size() > 8192:
		return "Слишком большой рецепт."
	var r := recipe(JSON.parse_string(source), items)
	if r.is_empty():
		return "Проверьте ID предметов, название мода и количества от 1 до 99."
	if DirAccess.make_dir_recursive_absolute(FOLDER) != OK:
		return "Не удалось создать папку модов."
	var path := FOLDER + str(r.mod_id) + ".json"
	var handle := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if handle == null:
		return "Не удалось записать файл."
	handle.store_string(source)
	handle.close()
	if DirAccess.rename_absolute(path + ".tmp", path) != OK:
		return "Не удалось сохранить рецепт."
	for i in range(recipes.size() - 1, -1, -1):
		if recipes[i].get("mod_id", "") == r.mod_id:
			recipes.remove_at(i)
	recipes.push_front(r)
	return "Готово. Рецепт доступен в сумке на вкладке «Крафт»."
