extends RefCounted


const TS: = 32
const CH: = 16
const CHPX: = 512
const REGION: = 64
const KREG: = 4

enum {GRASS, FLOWERS, FOREST, DIRT, CURSED, SAND, COBBLE, WATER, CFLOOR, CWALL}
const OVERLAY_ORDER: = [FOREST, DIRT, CURSED, SAND, COBBLE, WATER]
const TERRAIN_FILE: = {FOREST: "forest", DIRT: "dirt", CURSED: "dirt2", SAND: "sand", COBBLE: "cobble", WATER: "water", CWALL: "cavewall"}

var seed_v: = 0
var n_elev: FastNoiseLite
var n_det: FastNoiseLite
var n_moist: FastNoiseLite
var n_temp: FastNoiseLite
var n_curse: FastNoiseLite
var n_rock: FastNoiseLite
var _towns: Dictionary = {}
var _mutex: = Mutex.new()
var blocks: Dictionary = {}
var grass_img: Image
var flowers_img: Image
var cfloor_img: Image


func _init(s: int) -> void :
	seed_v = s
	n_elev = _noise(s, 0.0055, 4)
	n_det = _noise(s + 11, 0.05, 2)
	n_moist = _noise(s + 23, 0.0045, 3)
	n_temp = _noise(s + 37, 0.0022, 2)
	n_curse = _noise(s + 51, 0.0035, 3)
	n_rock = _noise(s + 67, 0.012, 2)


func load_images() -> void :
	for code in TERRAIN_FILE.keys():
		var tex: Texture2D = load("res://assets/terrain/%s.png" % TERRAIN_FILE[code])
		var img: = tex.get_image()
		img.convert(Image.FORMAT_RGBA8)
		blocks[code] = img
	grass_img = (load("res://assets/terrain/grass.png") as Texture2D).get_image()
	grass_img.convert(Image.FORMAT_RGBA8)
	flowers_img = (load("res://assets/terrain/flowers.png") as Texture2D).get_image()
	flowers_img.convert(Image.FORMAT_RGBA8)
	cfloor_img = (load("res://assets/terrain/cavefloor.png") as Texture2D).get_image()
	cfloor_img.convert(Image.FORMAT_RGBA8)


static func _noise(s: int, f: float, oct: int) -> FastNoiseLite:
	var n: = FastNoiseLite.new()
	n.seed = s
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = f
	n.fractal_type = FastNoiseLite.FRACTAL_FBM
	n.fractal_octaves = oct
	return n



func kingdom_key(rx: int, ry: int) -> Vector2i:
	return Vector2i(floori(float(rx) / KREG), floori(float(ry) / KREG))


func kingdom_name(k: Vector2i) -> String:
	var a: String = Db.KINGDOM_A[Game.hashi(k.x, k.y, seed_v + 5, Db.KINGDOM_A.size())]
	var b: String = Db.KINGDOM_B[Game.hashi(k.x, k.y, seed_v + 6, Db.KINGDOM_B.size())]
	return a + b


const K_COLORS: = [["a8242c", "Алое", "алым"], ["2a4aa8", "Лазурное", "лазурным"], ["2a7a3a", "Изумрудное", "зелёным"], ["c8a020", "Золотое", "золотым"], 
	["6a2a90", "Пурпурное", "пурпурным"], ["e8e8f0", "Белое", "белым"], ["303038", "Чёрное", "чёрным"], ["c86020", "Огненное", "огненным"]]
const K_BEASTS: = ["Сокола", "Медведя", "Волка", "Льва", "Дракона", "Оленя", "Ворона", "Змея", "Грифона", "Вепря"]
const K_MOTTO: = ["Честь превыше жизни", "Огнём и сталью", "Пока горит очаг", "Земля помнит", "Ни шагу назад", "Свет во тьме", 
	"Хлеб и меч", "Мы — стена", "Верность до конца", "Тихая вода глубока"]
const K_HELMS: = ["helm_nasal", "helm_norman", "helm_spangen", "helm_barbuta", "helm_great", "helm_horned", "helmet"]
const K_TINTS: = [Color(1, 1, 1), Color(1.0, 0.9, 0.78), Color(0.86, 0.9, 1.0), Color(0.9, 1.0, 0.88), Color(1.0, 0.86, 0.86), Color(0.92, 0.88, 1.0)]
const K_SPEC: = [["weapon", "Кузнецы королевства славятся на весь мир: оружие здесь дешевле"], ["food", "Плодородные поля: еда здесь дешевле"], 
	["potion", "Знахари древних родов: зелья и свитки здесь дешевле"], ["place", "Мастера-плотники: мебель и стройматериалы дешевле"], 
	["armor", "Бронники и ювелиры: доспехи и украшения дешевле"], ["gift", "Торговый путь: подарки и диковины дешевле"]]
const K_KING_NUM: = ["", " II", " III", " IV", " Мудрый", " Храбрый", " Справедливый", " Суровый", " Молодой", " Старый"]



func kingdom_info(k: Vector2i) -> Dictionary:
	var a: = k.x * 7 + 3
	var b: = k.y * 13 + 5
	var col: Array = K_COLORS[Game.hashi(a, b, seed_v + 301, K_COLORS.size())]
	var spec: Array = K_SPEC[Game.hashi(a, b, seed_v + 302, K_SPEC.size())]
	return {"col": col[0], "col_name": col[1], "col_ins": col[2], "beast": K_BEASTS[Game.hashi(a, b, seed_v + 303, K_BEASTS.size())], 
		"motto": K_MOTTO[Game.hashi(a, b, seed_v + 304, K_MOTTO.size())], "helm": K_HELMS[Game.hashi(a, b, seed_v + 305, K_HELMS.size())], 
		"tint": K_TINTS[Game.hashi(a, b, seed_v + 306, K_TINTS.size())], 
		"king": N_MALE[Game.hashi(a, b, seed_v + 307, N_MALE.size())] + K_KING_NUM[Game.hashi(a, b, seed_v + 308, K_KING_NUM.size())], 
		"queen": N_FEMALE[Game.hashi(a, b, seed_v + 309, N_FEMALE.size())], 
		"spec": spec[0], "spec_txt": spec[1]}


const N_MALE: = ["Борис", "Ярослав", "Михаил", "Святослав", "Глеб", "Тимофей", "Аким", "Демид", "Егор", "Фёдор", "Ратибор", "Всеволод", "Лука", "Остап", "Добрыня", "Мирон", "Савва", "Игнат", "Захар", "Влас", "Елисей", "Матвей", "Прохор", "Кузьма"]
const N_FEMALE: = ["Алёна", "Василиса", "Дарина", "Милава", "Забава", "Ольга", "Злата", "Арина", "Любава", "Ульяна", "Есения", "Агата", "Мира", "Вера", "Ясна", "Марфа", "Полина", "Варвара", "Радмила", "Лада", "Таисия", "Ксения", "Елена", "Снежана"]


func ruler_name(rx: int, ry: int, rank: String) -> Dictionary:
	var g: = "f" if Game.hash01(rx, ry, seed_v + 311) < 0.3 else "m"
	var nm: String = (N_FEMALE if g == "f" else N_MALE)[Game.hashi(rx, ry, seed_v + 312, 24)]
	var title: String = {"city": "Граф" if g == "m" else "Графиня", "town": "Барон" if g == "m" else "Баронесса", 
		"village": "Староста", "capital": "Король"}.get(rank, "Староста")
	return {"name": nm, "g": g, "title": title, "job": {"city": "count", "town": "baron", "village": "elder"}.get(rank, "elder")}


func is_capital_region(rx: int, ry: int) -> bool:
	var k: = kingdom_key(rx, ry)
	return rx == k.x * KREG + 1 and ry == k.y * KREG + 1



func town(rx: int, ry: int) -> Dictionary:
	var key: = Vector2i(rx, ry)
	_mutex.lock()
	if _towns.has(key):
		var t: Dictionary = _towns[key]
		_mutex.unlock()
		return t
	_mutex.unlock()
	var t2: = {}
	var cap: = is_capital_region(rx, ry)
	var chance: = Game.hash01(rx, ry, seed_v + 1)
	if cap or chance < 0.3:
		var ox: = 24 + Game.hashi(rx, ry, seed_v + 2, 16)
		var oy: = 24 + Game.hashi(rx, ry, seed_v + 3, 16)
		var cx: = rx * REGION + ox
		var cy: = ry * REGION + oy
		if cap or _raw_elev(cx, cy) > -0.15:
			var a: String = Db.TOWN_A[Game.hashi(rx, ry, seed_v + 7, Db.TOWN_A.size())]
			var b: String = Db.TOWN_B[Game.hashi(rx, ry, seed_v + 8, Db.TOWN_B.size())]
			var k: = kingdom_key(rx, ry)
			var rk: = "capital"
			if not cap:
				var rr: = Game.hash01(rx, ry, seed_v + 11)
				rk = "city" if rr < 0.3 else ("town" if rr < 0.68 else "village")
			t2 = {"rx": rx, "ry": ry, "cx": cx, "cy": cy, "r": 23 if cap else 20, "capital": cap, 
				"name": a + b, "kingdom": kingdom_name(k), "kkey": "%d,%d" % [k.x, k.y], "rank": rk, 
				"kinfo": kingdom_info(k), "ruler": ruler_name(rx, ry, rk)}
	_mutex.lock()
	_towns[key] = t2
	_mutex.unlock()
	return t2


func region_of(tx: int, ty: int) -> Vector2i:
	return Vector2i(floori(float(tx) / REGION), floori(float(ty) / REGION))


func town_for_tile(tx: int, ty: int, margin: int = 0) -> Dictionary:
	var r: = region_of(tx, ty)
	var t: = town(r.x, r.y)
	if t.is_empty():
		return t
	var rr: int = int(t["r"]) + margin
	if abs(tx - int(t["cx"])) <= rr and abs(ty - int(t["cy"])) <= rr:
		return t
	return {}


func nearest_towns(tx: int, ty: int, radius_regions: int = 2) -> Array:
	var r: = region_of(tx, ty)
	var out: Array = []
	for dy in range( - radius_regions, radius_regions + 1):
		for dx in range( - radius_regions, radius_regions + 1):
			var t: = town(r.x + dx, r.y + dy)
			if not t.is_empty():
				out.append(t)
	out.sort_custom( func(a, b): return Vector2(a["cx"] - tx, a["cy"] - ty).length() < Vector2(b["cx"] - tx, b["cy"] - ty).length())
	return out



func region_sites(rx: int, ry: int) -> Array:
	var out: Array = []
	var t: = town(rx, ry)
	for i in 4:
		var kind: String = ["cave", "den", "dungeon", "caravan"][i]
		if kind == "den" and Game.hash01(rx, ry, seed_v + 90) > 0.55:
			continue
		if kind == "dungeon" and Game.hash01(rx, ry, seed_v + 95) > 0.4 and not (rx == 1 and ry == 2):
			continue
		if kind == "caravan" and Game.hash01(rx, ry, seed_v + 97) > 0.35:
			continue
		var sx: = rx * REGION + 6 + Game.hashi(rx, ry, seed_v + 40 + i * 7, REGION - 12)
		var sy: = ry * REGION + 6 + Game.hashi(rx, ry, seed_v + 41 + i * 7, REGION - 12)
		if not t.is_empty() and abs(sx - int(t["cx"])) < int(t["r"]) + 8 and abs(sy - int(t["cy"])) < int(t["r"]) + 8:
			continue
		if _raw_elev(sx, sy) < -0.2:
			continue
		if kind == "cave":
			var origin := Vector2i(sx, sy)
			var best_score := -INF
			for offset in [Vector2i.ZERO, Vector2i(3, -2), Vector2i(-4, 2), Vector2i(1, 4), Vector2i(-2, -4)]:
				var at: Vector2i = origin + offset
				if not town_for_tile(at.x, at.y, 7).is_empty() or _raw_elev(at.x, at.y + 1) < -0.18 or _raw_elev(at.x, at.y) < -0.18:
					continue
				var score := n_rock.get_noise_2d(at.x, at.y) + _raw_elev(at.x, at.y) * 0.6
				if score > best_score:
					best_score = score
					sx = at.x
					sy = at.y
		var clash: = false
		for prev in out:
			if abs(int(prev["tx"]) - sx) < 14 and abs(int(prev["ty"]) - sy) < 14:
				clash = true
		if clash:
			continue
		var d: = {"kind": kind, "tx": sx, "ty": sy, "id": "%s_%d_%d" % [kind, rx, ry]}
		if kind == "caravan":
			d["mob"] = "bandit"
		if kind == "den":
			var b: = biome(sx, sy)
			var types: = ["bandit", "goblin"]
			if b == "cursed":
				types = ["skeleton", "zombie"]
			elif b == "desert":
				types = ["bandit", "worm"]
			d["mob"] = types[Game.hashi(rx, ry, seed_v + 93, types.size())]
			d["boss"] = Game.hash01(rx, ry, seed_v + 94) < 0.25
		out.append(d)

	if Game.hash01(rx, ry, seed_v + 130) < 0.55 or (rx == 2 and ry == 1):
		for tryi in 6:
			var lx: = rx * REGION + 10 + Game.hashi(rx, ry, seed_v + 131 + tryi * 3, REGION - 20)
			var ly: = ry * REGION + 10 + Game.hashi(rx, ry, seed_v + 132 + tryi * 3, REGION - 20)
			if not t.is_empty() and abs(lx - int(t["cx"])) < int(t["r"]) + 14 and abs(ly - int(t["cy"])) < int(t["r"]) + 14:
				continue
			var near: = false
			for prev in out:
				if abs(int(prev["tx"]) - lx) < 18 and abs(int(prev["ty"]) - ly) < 18:
					near = true
			if near:
				continue
			var el: = _raw_elev(lx, ly)
			if el < -0.2:
				continue
			var bb: = biome(lx, ly)
			var boss: = ""
			if el < -0.07 and bb in ["plains", "forest", "autumn"]:
				boss = "witch"
			elif bb == "forest":
				boss = "leshy"
			elif bb == "desert":
				boss = "sandworm"
			if boss != "":
				out.append({"kind": "lair", "tx": lx, "ty": ly, "id": "lair_%d_%d" % [rx, ry], "boss": boss})
				break
	return out



func _raw_elev(tx: int, ty: int) -> float:
	var e: = n_elev.get_noise_2d(tx, ty)

	var d: = Vector2(tx - 96, ty - 96).length()
	if d < 70.0:
		e = lerp(0.25, e, d / 70.0)
	return e


func biome(tx: int, ty: int) -> String:
	var c: = code(tx, ty)
	match c:
		WATER:
			return "water"
		COBBLE:
			return "town"
		CURSED:
			return "cursed"
		SAND:
			return "beach" if _raw_elev(tx, ty) < -0.18 else "desert"
		FOREST:
			return "forest"
	if n_temp.get_noise_2d(tx, ty) < -0.3:
		return "autumn"
	return "plains"


func code(tx: int, ty: int) -> int:
	var t: = town_for_tile(tx, ty, 4)
	if not t.is_empty():
		var rr: int = int(t["r"])
		var dx: int = abs(tx - int(t["cx"]))
		var dy: int = abs(ty - int(t["cy"]))
		if dx <= rr + 1 and dy <= rr + 1:
			var local := Vector2i(tx - int(t["cx"]), ty - int(t["cy"]))
			var door := Vector2i(-19, -2) if t["capital"] else Vector2i(-15, -3)
			var yard := local - door
			var bank := Vector2((yard.x - 6.0) / 2.5, (yard.y + 1.8) / 1.6)
			if bank.length_squared() < 1.0:
				return WATER
			if bank.length_squared() < 1.65:
				return SAND
			if absi(yard.x) <= 1 and yard.y >= 0 and local.y < 0:
				return DIRT
			if dx <= 1 or dy <= 1 or (dx <= 5 and dy <= 5) or dx >= rr or dy >= rr:
				return COBBLE
			if (tx * 7 + ty * 13) % 11 == 0:
				return FLOWERS
			return GRASS
		return GRASS
	var e: = _raw_elev(tx, ty) + n_det.get_noise_2d(tx, ty) * 0.04
	if e < -0.3:
		return WATER
	if e < -0.24:
		return SAND
	var tmp: = n_temp.get_noise_2d(tx, ty)
	var m: = n_moist.get_noise_2d(tx, ty)
	if tmp > 0.32 and m < 0.0:
		return SAND
	if n_curse.get_noise_2d(tx, ty) > 0.38:
		return CURSED
	if m > 0.16:
		return FOREST
	var d: = n_det.get_noise_2d(tx, ty)
	if m < -0.22 and d > 0.25:
		return DIRT
	if d < -0.45:
		return FLOWERS
	return GRASS


func is_water(tx: int, ty: int) -> bool:
	return code(tx, ty) == WATER




func gen_chunk(cx: int, cy: int) -> Dictionary:
	var W: = CH + 2
	var codes: = PackedByteArray()
	codes.resize(W * W)
	for y in W:
		for x in W:
			codes[y * W + x] = code(cx * CH + x - 1, cy * CH + y - 1)
	var img: = render_codes(codes, W, cx * 7919 + cy * 104729)
	var objs: = _chunk_objects(cx, cy, codes, W)
	return {"codes": codes, "image": img, "objs": objs}


func render_codes(codes: PackedByteArray, W: int, salt: int) -> Image:
	var inner: = W - 2
	var img: = Image.create(inner * TS, inner * TS, false, Image.FORMAT_RGBA8)
	for y in inner:
		for x in inner:
			var c: int = codes[(y + 1) * W + (x + 1)]
			var px: = x * TS
			var py: = y * TS
			var v: = Game.hashi(x + salt, y, 3, 3)
			if c == CFLOOR or c == CWALL:
				img.blit_rect(cfloor_img, Rect2i(v * 32, 160, 32, 32), Vector2i(px, py))
			elif c == FLOWERS:
				img.blit_rect(flowers_img, Rect2i(v * 32, 160, 32, 32), Vector2i(px, py))
			else:
				img.blit_rect(grass_img, Rect2i(v * 32, 160, 32, 32), Vector2i(px, py))
			var layers: = [CWALL] if c == CWALL else OVERLAY_ORDER
			for L in layers:
				if L > c and L != CWALL:
					break
				if L != c:

					var near: = false
					for dy in range(-1, 2):
						for dx in range(-1, 2):
							if codes[(y + 1 + dy) * W + (x + 1 + dx)] == L:
								near = true
					if not near:
						continue
				_blit_auto(img, blocks[L], codes, W, x + 1, y + 1, L, px, py, v)
	return img


func _has(codes: PackedByteArray, W: int, x: int, y: int, L: int) -> bool:
	var c: int = codes[y * W + x]
	if L == CWALL:
		return c == CWALL
	return c == L or (c > L and c <= WATER)


func _blit_auto(img: Image, blk: Image, codes: PackedByteArray, W: int, x: int, y: int, L: int, px: int, py: int, v: int) -> void :
	for qy in 2:
		for qx in 2:
			var dx: = -1 if qx == 0 else 1
			var dy: = -1 if qy == 0 else 1
			var h: = _has(codes, W, x + dx, y, L)
			var vv: = _has(codes, W, x, y + dy, L)
			var dg: = _has(codes, W, x + dx, y + dy, L)
			var tc: = 1
			var tr: = 3
			if h and vv and dg:
				tc = v
				tr = 5
			elif h and vv:
				tc = 2 - qx
				tr = 1 - qy
			elif vv:
				tc = 0 if qx == 0 else 2
				tr = 3
			elif h:
				tc = 1
				tr = 2 if qy == 0 else 4
			else:
				tc = 0 if qx == 0 else 2
				tr = 2 if qy == 0 else 4
			img.blend_rect(blk, Rect2i(tc * 32 + qx * 16, tr * 32 + qy * 16, 16, 16), Vector2i(px + qx * 16, py + qy * 16))



const TREES_GREEN: = ["tree_green_a", "tree_green_b", "tree_green_c", "tree_green_d", "tree_green_e", "tree_green_g", "tree_green_pine", "tree_green_thin", "tree_pale_c", "tree_pale_pine", "tree_round", "smalltree"]
const TREES_FOREST: = ["tree_green_f", "tree_green_h", "tree_green_i", "tree_green_oak", "tree_pale_e", "tree_pale_h", "tree_pale_oak", "tree_green_pine", "pine1", "tree_pale_pine", "tree_green_c"]
const TREES_AUTUMN: = ["tree_orange_a", "tree_orange_b", "tree_orange_c", "tree_orange_d", "tree_orange_e", "tree_orange_g", "tree_orange_pine", "tree_orange_oak", "tree_orange_h"]
const TREES_DEAD: = ["tree_dead_a", "tree_dead_b", "tree_dead_c", "tree_dead_d", "tree_dead_g", "tree_dead_h", "tree_dead_i", "tree_dead_thin"]


func _chunk_objects(cx: int, cy: int, codes: PackedByteArray, W: int) -> Array:
	var out: Array = []
	var idx: = 0
	for y in CH:
		for x in CH:
			var tx: = cx * CH + x
			var ty: = cy * CH + y
			var c: int = codes[(y + 1) * W + (x + 1)]
			if c == WATER or c == COBBLE:
				continue
			if not town_for_tile(tx, ty, 5).is_empty():
				continue
			var r: = Game.hash01(tx, ty, seed_v + 100)
			var r2: = Game.hash01(tx, ty, seed_v + 101)
			var px: = tx * TS + 16
			var py: = ty * TS + 28
			var o: = {}
			var rock: = n_rock.get_noise_2d(tx, ty)
			if rock > 0.42 and c != SAND or (c == SAND and rock > 0.5):
				if r < 0.1:
					var ore: = "ore_stone"
					if r2 < 0.18:
						ore = "ore_iron"
					elif r2 < 0.3:
						ore = "ore_coal"
					elif r2 < 0.36:
						ore = "ore_gold"
					elif r2 < 0.39:
						ore = "ore_crystal"
					o = {"k": "ore", "s": ore}
				elif r < 0.13:
					o = {"k": "rock", "s": "bigrock"}
			if o.is_empty():
				match c:
					FOREST:
						if r < 0.13:
							o = {"k": "tree", "s": TREES_FOREST[int(r2 * TREES_FOREST.size()) % TREES_FOREST.size()]}
						elif r < 0.16:
							o = {"k": "bush", "s": "bush1"}
						elif r < 0.175:
							o = {"k": "mush", "s": "mushroom"}
					GRASS, FLOWERS, DIRT:
						var autumn: = n_temp.get_noise_2d(tx, ty) < -0.3
						if r < 0.018:
							var lst: = TREES_AUTUMN if autumn else TREES_GREEN
							o = {"k": "tree", "s": lst[int(r2 * lst.size()) % lst.size()]}
						elif r < 0.028:
							o = {"k": "bush", "s": "bush2"}
						elif r < 0.032:
							o = {"k": "rock", "s": "rockg1"}
						elif r < 0.034:
							o = {"k": "deco", "s": "stump", "solid": true}
						elif r < 0.0348:
							o = {"k": "search", "s": "wreck", "sk": "wreck"}
						elif r < 0.0353:
							o = {"k": "search", "s": "ruin", "sk": "ruin"}
					SAND:
						if r < 0.012:
							o = {"k": "rock", "s": "rockg2"}
						elif r < 0.02:
							o = {"k": "tree", "s": TREES_DEAD[int(r2 * TREES_DEAD.size()) % TREES_DEAD.size()]}
						elif r < 0.024:
							o = {"k": "ore", "s": "ore_stone"}
						elif r < 0.0255:
							o = {"k": "search", "s": "wreck", "sk": "wreck"}
					CURSED:
						if r < 0.05:
							o = {"k": "tree", "s": TREES_DEAD[int(r2 * TREES_DEAD.size()) % TREES_DEAD.size()]}
						elif r < 0.065:
							o = {"k": "deco", "s": "cross", "solid": true}
						elif r < 0.07:
							o = {"k": "ore", "s": "ore_coal"}
						elif r < 0.072:
							o = {"k": "deco", "s": "statue", "solid": true}
						elif r < 0.078:
							o = {"k": "search", "s": "tombstone" if r2 < 0.5 else "grave_cross", "sk": "grave"}
						elif r < 0.0795:
							o = {"k": "search", "s": "ruin", "sk": "ruin"}
			if not o.is_empty():
				o["x"] = px
				o["y"] = py
				o["i"] = idx
				out.append(o)
			idx += 1

	var reg: = region_of(cx * CH, cy * CH)
	for site in region_sites(reg.x, reg.y):
		var stx: int = site["tx"]
		var sty: int = site["ty"]
		if floori(float(stx) / CH) == cx and floori(float(sty) / CH) == cy:
			var o2: Dictionary = site.duplicate()
			o2["k"] = site["kind"]
			o2["s"] = {"cave": "cave", "den": "logs", "dungeon": "dungeon", "caravan": "caravan"}.get(site["kind"], "logs")
			if site["kind"] == "lair":
				o2["s"] = {"witch": "witch_hut", "leshy": "leshy_tree", "sandworm": "ribcage"}[site["boss"]]
			o2["x"] = stx * TS + 16
			o2["y"] = sty * TS + 28
			o2["i"] = 9000 + out.size()

			var keep: Array = []
			for ob in out:
				if Vector2(ob["x"], ob["y"]).distance_to(Vector2(o2["x"], o2["y"]) + (Vector2(0, 90) if site["kind"] == "lair" else Vector2.ZERO)) > (300.0 if site["kind"] == "lair" else 120.0):
					keep.append(ob)
			out = keep
			out.append(o2)

	for site in region_sites(reg.x, reg.y):
		if site["kind"] != "lair":
			continue
		var lc: = Vector2(int(site["tx"]) * TS + 16, int(site["ty"]) * TS + 118)
		if abs(lc.x - (cx * CH + CH / 2) * TS) > CH * TS + 320 or abs(lc.y - (cy * CH + CH / 2) * TS) > CH * TS + 320:
			continue
		var keep2: Array = []
		for ob in out:
			if ob.get("k", "") == "lair" or Vector2(ob["x"], ob["y"]).distance_to(lc) > 300.0:
				keep2.append(ob)
		out = keep2
	return out



const CAVE_W: = 48



static func _flood(grid: PackedByteArray, W: int, start: Vector2i) -> PackedByteArray:
	var seen: = PackedByteArray()
	seen.resize(W * W)
	if grid[start.y * W + start.x] != 0:
		return seen
	var st: Array = [start]
	seen[start.y * W + start.x] = 1
	while not st.is_empty():
		var p: Vector2i = st.pop_back()
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var q: Vector2i = p + d
			if q.x < 0 or q.y < 0 or q.x >= W or q.y >= W:
				continue
			var i: int = q.y * W + q.x
			if grid[i] == 0 and seen[i] == 0:
				seen[i] = 1
				st.append(q)
	return seen


static func _connect_cave(grid: PackedByteArray, W: int, start: Vector2i, rng: RandomNumberGenerator) -> void :
	for guard in 40:
		var seen: = _flood(grid, W, start)

		var pocket: Array = []
		for i in W * W:
			if grid[i] == 0 and seen[i] == 0:
				var tmp: = grid.duplicate()
				var ps: = _flood(tmp, W, Vector2i(i % W, i / W))
				for j in W * W:
					if ps[j] == 1:
						pocket.append(Vector2i(j % W, j / W))
				break
		if pocket.is_empty():
			return
		if pocket.size() < 14:
			for c in pocket:
				grid[c.y * W + c.x] = 1
			continue

		var best_a: Vector2i = pocket[0]
		var best_b: = start
		var bd: = 1000000000.0
		for k in range(0, pocket.size(), 3):
			var a: Vector2i = pocket[k]
			for r in range(1, W):
				var found: = false
				for dy in range( - r, r + 1):
					for dx in [ - r, r] if abs(dy) != r else range( - r, r + 1):
						var q: = a + Vector2i(dx, dy)
						if q.x < 0 or q.y < 0 or q.x >= W or q.y >= W:
							continue
						if seen[q.y * W + q.x] == 1:
							var dd: = Vector2(a - q).length()
							if dd < bd:
								bd = dd
								best_a = a
								best_b = q
							found = true
				if found or r > bd:
					break
		var p: = best_a
		while p != best_b:
			for o in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
				var q: Vector2i = p + o
				if q.x > 1 and q.y > 1 and q.x < W - 2 and q.y < W - 2:
					grid[q.y * W + q.x] = 0
			if p.x != best_b.x and (rng.randf() < 0.5 or p.y == best_b.y):
				p.x += 1 if best_b.x > p.x else -1
			else:
				p.y += 1 if best_b.y > p.y else -1


func gen_cave(cave_id: String, depth_mul: float) -> Dictionary:
	var rng: = RandomNumberGenerator.new()
	rng.seed = hash(cave_id) + seed_v
	var W: = CAVE_W
	var grid: = PackedByteArray()
	grid.resize(W * W)
	for i in W * W:
		grid[i] = 1 if rng.randf() < 0.45 else 0
	for it in 5:
		var ng: = grid.duplicate()
		for y in W:
			for x in W:
				var n: = 0
				for dy in range(-1, 2):
					for dx in range(-1, 2):
						var xx: = x + dx
						var yy: = y + dy
						if xx < 0 or yy < 0 or xx >= W or yy >= W or grid[yy * W + xx] == 1:
							n += 1
				ng[y * W + x] = 1 if n >= 5 else 0
		grid = ng

	var sx: = W / 2
	var sy: = W - 6
	for y in W:
		for x in W:
			if x < 2 or y < 2 or x >= W - 2 or y >= W - 2:
				grid[y * W + x] = 1
			if Vector2(x - sx, y - sy).length() < 4.0:
				grid[y * W + x] = 0

	var pts: Array = [Vector2i(sx, sy)]
	for i in 5:
		pts.append(Vector2i(rng.randi_range(5, W - 6), rng.randi_range(5, W - 10)))
	for i in range(1, pts.size()):
		var a: Vector2i = pts[i - 1]
		var b: Vector2i = pts[i]
		var p: = a
		while p != b:
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					var q: = p + Vector2i(dx, dy)
					if q.x > 1 and q.y > 1 and q.x < W - 2 and q.y < W - 2:
						grid[q.y * W + q.x] = 0
			if p.x != b.x and (rng.randf() < 0.5 or p.y == b.y):
				p.x += 1 if b.x > p.x else -1
			else:
				p.y += 1 if b.y > p.y else -1

	if cave_id.begins_with("rift:"):
		for y in range(4, W - 4):
			var axis := sx + roundi(sin(float(y) * 0.22) * 6.0)
			for x in range(3, W - 3):
				if abs(x - axis) <= 3 or (cave_id == "rift:glass" and y % 10 <= 2):
					grid[y * W + x] = 0
	_connect_cave(grid, W, Vector2i(sx, sy), rng)

	var W2: = W + 2
	var codes: = PackedByteArray()
	codes.resize(W2 * W2)
	for y in W2:
		for x in W2:
			var gx: = x - 1
			var gy: = y - 1
			var wall: = gx < 0 or gy < 0 or gx >= W or gy >= W or grid[gy * W + gx] == 1
			codes[y * W2 + x] = CWALL if wall else CFLOOR
	var img: = render_codes(codes, W2, hash(cave_id))
	var objs: Array = []
	var floor_cells: Array = []
	for y in range(2, W - 2):
		for x in range(2, W - 2):
			if grid[y * W + x] == 0 and Vector2(x - sx, y - sy).length() > 5.0:
				floor_cells.append(Vector2i(x, y))
	floor_cells.shuffle()
	var n_ore: = 26
	var n_chest: = 2
	var k: = 0
	for cell in floor_cells:
		var free: = true
		for o in objs:
			if Vector2(o["tx"], o["ty"]).distance_to(Vector2(cell.x, cell.y)) < 2.0:
				free = false
				break
		if not free:
			continue
		if k < n_ore:
			var r: = rng.randf()
			var ore: = "ore_stone"
			if r < 0.3:
				ore = "ore_iron"
			elif r < 0.5:
				ore = "ore_coal"
			elif r < 0.62:
				ore = "ore_gold"
			elif r < 0.74:
				ore = "ore_crystal"
			objs.append({"k": "ore", "s": ore, "tx": cell.x, "ty": cell.y})
		elif k < n_ore + n_chest:
			objs.append({"k": "loot", "s": "chest", "tx": cell.x, "ty": cell.y})
		else:
			break
		k += 1
	for i in objs.size():
		objs[i]["x"] = int(objs[i]["tx"]) * TS + 16
		objs[i]["y"] = int(objs[i]["ty"]) * TS + 28
		objs[i]["i"] = i
	objs.append({"k": "exit", "s": "ladder", "x": sx * TS + 16, "y": (sy + 2) * TS + 28, "i": 999})
	return {"grid": grid, "w": W, "image": img, "objs": objs, "spawn": Vector2(sx * TS + 16, sy * TS + 16), "floor": floor_cells}
