class_name Homes
## Everything about owning and furnishing a home: the rooms, the things that can
## stand in them, who sells them, and what a comfortable home gives back.

## width, depth, height, view height above the water, inner wall (0 none, else share of the width) and beds in words
const SHELL := {
	"pettah_room": [5.4, 5.6, 2.9, 15.0, 0.0], "bamba_flat": [8.4, 7.0, 2.9, 24.0, 0.60], "wella_house": [11.4, 9.0, 3.1, 11.0, 0.58], "lake_loft": [12.5, 9.0, 4.0, 30.0, 0.64], "gardens_villa": [15.0, 11.0, 3.6, 11.0, 0.62], "port_marina": [16.0, 11.0, 3.4, 46.0, 0.62], "sky_penthouse": [18.0, 13.0, 4.2, 92.0, 0.62]}
const CATS := [["live", "Living", "home"], ["sleep", "Bedroom", "heart"], ["cook", "Kitchen", "bag"], ["tech", "Electronics", "bolt"], ["light", "Lighting", "day"], ["deco", "Decor", "brush"], ["finish", "Finishes", "star"]]
## shop, name, price, level, category, layer, comfort, light strength, height of a usable top
## layers: floor, flat (rugs), wall (hangs at the given height), ceil, top (stands on furniture)
const F := {
	"sofa": ["property_center", "Three Seat Sofa", 2800, 1, "live", "floor", 16], "corner_sofa": ["property_center", "Corner Sofa", 5200, 4, "live", "floor", 24], "armchair": ["property_center", "Armchair", 1300, 1, "live", "floor", 8], "coffee_table": ["property_center", "Coffee Table", 700, 1, "live", "floor", 5, 0, 0.42], "side_board": ["property_center", "Media Cabinet", 1500, 2, "live", "floor", 7, 0, 0.68], "bookshelf": ["publications", "Full Bookshelf", 1700, 2, "live", "floor", 9], "desk": ["codexus", "Work Desk And Computer", 3400, 3, "live", "floor", 14, 0, 0.755], "office_chair": ["codexus", "Office Chair", 900, 2, "live", "floor", 5],
	"bed_single": ["property_center", "Single Bed", 1400, 1, "sleep", "floor", 12], "bed_double": ["property_center", "Double Bed", 3200, 2, "sleep", "floor", 20], "night_table": ["property_center", "Bedside Table", 420, 1, "sleep", "floor", 3, 0, 0.52], "wardrobe": ["clothing_center", "Mirror Wardrobe", 2600, 3, "sleep", "floor", 11], "bath_tub": ["property_center", "Free Standing Bath", 4200, 5, "sleep", "floor", 13],
	"dining_set": ["property_center", "Dining Table For Four", 2400, 2, "cook", "floor", 14, 0, 0.766], "kitchen": ["property_center", "Fitted Kitchen", 6800, 3, "cook", "floor", 24, 0, 0.895], "kitchen_island": ["property_center", "Kitchen Island", 3600, 5, "cook", "floor", 12, 0, 0.895], "juice_bar": ["flaventia", "Flaventia Juice Bar", 5200, 5, "cook", "floor", 15, 0, 1.06], "fridge": ["ewowe", "", 0, 0, "cook", "floor", 14], "microwave": ["ewowe", "", 0, 0, "cook", "top", 6],
	"tv": ["ewowe", "", 0, 0, "tech", "wall", 13, 0, 0, 1.05], "tv_wall": ["ewowe", "", 0, 0, "tech", "wall", 22, 0, 0, 0.92], "speaker": ["ewowe", "", 0, 0, "tech", "floor", 8], "console": ["ewowe", "", 0, 0, "tech", "top", 9], "laptop": ["ewowe", "", 0, 0, "tech", "top", 9], "aircon": ["ewowe", "", 0, 0, "tech", "wall", 12, 0, 0, 2.25], "washer": ["ewowe", "", 0, 0, "tech", "floor", 10, 0, 0.85], "vacuum": ["ewowe", "", 0, 0, "tech", "floor", 7], "smart_panel": ["electronics", "Smart Home Panel", 1900, 3, "tech", "wall", 9, 0, 0, 1.35], "solar_battery": ["electronics", "Solar Home Battery", 9800, 7, "tech", "wall", 20, 0, 0, 0.35], "helper_robot": ["xivix", "Home Helper Robot", 24000, 9, "tech", "floor", 26],
	"ceiling_fan": ["electronics", "Ceiling Fan With Light", 850, 1, "light", "ceil", 8, 1.0], "pendant": ["electronics", "Pendant Trio", 1100, 2, "light", "ceil", 7, 1.1], "chandelier": ["electronics", "Brass Chandelier", 4600, 6, "light", "ceil", 15, 1.6], "floor_lamp": ["electronics", "Floor Lamp", 620, 1, "light", "floor", 5, 0.9], "table_lamp": ["electronics", "Table Lamp", 380, 1, "light", "top", 4, 0.6], "wall_light": ["electronics", "Wall Light", 340, 1, "light", "wall", 4, 0.5, 0, 1.75],
	"rug": ["clothing_center", "Woven Rug", 780, 1, "deco", "flat", 6], "round_rug": ["clothing_center", "Round Rug", 640, 1, "deco", "flat", 5], "plant_big": ["agro", "Rubber Plant", 460, 1, "deco", "floor", 6], "plant_palm": ["agro", "Indoor Palm", 720, 2, "deco", "floor", 8], "plant_small": ["agro", "Desk Plant", 160, 1, "deco", "top", 3], "garden_shelf": ["agro", "Herb Shelf", 1100, 2, "deco", "floor", 9], "art_sunset": ["adlab", "Sunset Painting", 900, 1, "deco", "wall", 6, 0, 0, 1.30], "art_lotus": ["adlab", "Lotus Painting", 1000, 2, "deco", "wall", 6, 0, 0, 1.20], "art_city": ["adlab", "Skyline Painting", 1300, 3, "deco", "wall", 8, 0, 0, 1.35], "wall_flag": ["publications", "Framed National Flag", 500, 1, "deco", "wall", 5, 0, 0, 1.55], "wall_mirror": ["property_center", "Round Mirror", 680, 1, "deco", "wall", 5, 0, 0, 1.15], "wall_clock": ["property_center", "Wall Clock", 240, 1, "deco", "wall", 2, 0, 0, 1.85]}
const GIFT := {"robot": "helper_robot", "garden": "garden_shelf", "books": "bookshelf"}   ## things from the stores that also stand in a home
const WALLS := ["f2efe8", "e6ddcc", "d9c2a4", "c9d6cf", "9db8b0", "b9c9d8", "5d7f95", "d8b0a0", "a4573f", "3c4248"]
const FLOORS := {"wood": ["Warm Wood", 0], "dark": ["Dark Wood", 600], "tile": ["Polished Tile", 800], "marble": ["White Marble", 2200]}
const STARS := [40, 100, 190, 300, 440]

static var size := {}
static func box(id: String) -> Array:   ## min x, y, z and max x, y, z in metres
	if size.is_empty(): size = JSON.parse_string(FileAccess.get_file_as_string("res://assets/models/home/home.json"))
	return size.get(id, [-0.3, 0, -0.3, 0.3, 0.6, 0.3])
static func name_of(id: String) -> String: return F[id][1] if F[id][1] != "" else Catalog.GOODS[id].name
static func level_of(id: String) -> int: return int(F[id][3]) if int(F[id][3]) > 0 else int(Catalog.GOODS[id].level)
static func price_of(id: String) -> int:
	if int(F[id][2]) == 0: return Profile.price(id)
	var sh: String = F[id][0]; return int(round(float(F[id][2]) * (1.0 - 0.04 * (Careers.rank(sh) - 1) if Careers.B.has(sh) else 1.0) / 10.0) * 10)
static func at(id: String, k: int, other = 0.0): return F[id][k] if F[id].size() > k else other
static func room(home: String) -> Dictionary:
	if not Profile.d.has("rooms"): Profile.d.rooms = {}
	if not Profile.d.rooms.has(home): Profile.d.rooms[home] = {"items": [], "wall": WALLS[0], "floor": "wood", "floors": ["wood"]}
	return Profile.d.rooms[home]
static func stock(id: String) -> int: return int(Profile.d.get("stock", {}).get(id, 0))
static func add_stock(id: String, n: int) -> void: var s: Dictionary = Profile.d.get("stock", {}); s[id] = maxi(0, int(s.get(id, 0)) + n); Profile.d.stock = s
## devices bought in a store arrive at home by themselves
static func sync() -> void:
	var g: Array = Profile.d.get("given", [])
	for k in Profile.d.goods:
		var id: String = GIFT.get(k, k)
		if F.has(id) and not g.has(k): g.append(k); add_stock(id, 1)
	Profile.d.given = g
static func buy(id: String) -> String:
	var p := price_of(id)
	if Profile.level() < level_of(id): return "You need level %d" % level_of(id)
	var e := Profile._spend(p, name_of(id))
	if e != "": return e
	add_stock(id, 1); Profile.add_xp(maxi(5, p / 60)); Profile.save(); return ""
static func comfort(home: String) -> int:
	var seen := {}; var c := 0.0
	for q in room(home).items:
		var id: String = q[0]; var n: int = seen.get(id, 0)
		if F.has(id): c += float(F[id][6]) * (1.0 if n == 0 else 0.35 if n < 4 else 0.0); seen[id] = n + 1
	var cats := {}
	for id in seen: cats[F[id][4]] = true
	return int(c * (1.0 + 0.04 * cats.size()))
static func stars(home: String) -> int:
	var c := comfort(home); var n := 0
	for s in STARS: n += int(c >= s)
	return n
static func bonus() -> float:
	var b := 0.0
	for h in Profile.d.homes: b += float(stars(h)) * 0.8
	return b
