extends Node
## The player's save: balance, inventory, progress, daily goals and achievements.
## Every purchase goes through buy(), which checks price, level, duplicates and balance.

signal money_changed(value: int, delta: int)
signal xp_changed(xp: int, delta: int)
signal leveled(level: int)
signal toast(title: String, text: String, kind: String)
signal inventory_changed

const START := 4000
var file := "user://profile.json"
var d := {}
const DAILY := {
	"drive": ["Drive 6 km around the city", 6000.0, 700], "photo": ["Take 2 landmark photos", 2.0, 600], "trial": ["Finish a time challenge", 1.0, 800], "park": ["Complete 2 parking challenges", 2.0, 700], "ride": ["Give 2 passenger rides", 2.0, 800], "walk": ["Walk 800 metres", 800.0, 500], "sunset": ["Watch the sunset at Galle Face Green", 1.0, 900], "visit": ["Visit 3 landmarks", 3.0, 600], "job": ["Finish 2 jobs for any business", 2.0, 1000]}
const ACHIEVE := {
	"first_drive": ["First Drive", "Drive your first kilometre", "dist", 1000.0, 500], "road_100": ["Road Regular", "Drive 100 km in total", "dist", 100000.0, 6000], "discover_5": ["Curious Visitor", "Discover 5 landmarks", "found", 5.0, 1200], "discover_all": ["Colombo Expert", "Discover every landmark", "found", 30.0, 15000], "photo_10": ["Shutterbug", "Take 10 landmark photos", "photos", 10.0, 2500], "park_5": ["Neat and Tidy", "Finish 5 parking challenges", "parks", 5.0, 1500], "trial_5": ["Against the Clock", "Finish 5 time challenges", "trials", 5.0, 2500], "ride_10": ["Friendly Driver", "Give 10 passenger rides", "rides", 10.0, 3000], "garage_5": ["Collector", "Own 5 vehicles", "garage", 5.0, 5000], "job_1": ["First Pay Day", "Finish your first job", "jobs", 1.0, 800], "job_25": ["Hard Worker", "Finish 25 jobs", "jobs", 25.0, 6000], "job_100": ["Pillar of the City", "Finish 100 jobs", "jobs", 100.0, 25000], "ranks_10": ["Well Known", "Hold a career with all eleven businesses", "careers", 11.0, 12000], "home_1": ["Home Sweet Home", "Buy your first home", "homes", 1.0, 2000], "decor_10": ["Interior Designer", "Place 10 things in one home", "placed", 10.0, 3000], "stars_3": ["A Place To Love", "Give a home 3 stars", "stars", 3.0, 6000], "stars_5": ["Dream Home", "Give a home 5 stars", "stars", 5.0, 20000], "social": ["Better Together", "Join or host a multiplayer session", "sessions", 1.0, 800], "event_3": ["Crowd Favourite", "Finish 3 multiplayer events", "events", 3.0, 4000], "tour_3": ["Tour Guide", "Finish 3 sightseeing tours", "tours", 3.0, 2500], "smooth": ["Smooth Operator", "Drive 5 km without a single bump", "smooth", 5000.0, 2000]}

func fresh() -> Dictionary:
	return {"v": 1, "name": "Traveller", "money": START, "xp": 0, "vehicles": {"mynah": {"paint": "c8102e", "finish": 0, "rim": "9ea3aa"}}, "current": "mynah", "homes": [], "home": "", "clothes": ["tshirt", "jeans", "sneaker", "none_hat", "none_glass", "none_bag"], "paints": [], "look": {}, "found": [], "photos_done": {}, "best": {}, "stats": {}, "done": [], "daily": {}, "goods": [], "stock": {}, "rooms": {}, "given": [], "rep": {}, "log": [], "texts": [], "hour": 8.0, "first": true}

func _ready() -> void:
	load_save(); get_tree().auto_accept_quit = true
func load_save() -> void:
	d = fresh()
	if FileAccess.file_exists(file):
		var j = JSON.parse_string(FileAccess.get_file_as_string(file))
		if j is Dictionary: d.merge(j, true); d.money = maxi(0, int(d.money)); d.xp = maxi(0, int(d.xp))
	roll_daily()
var memo := ""
func note(t: String, v: int) -> void: d.log.push_front([t, v]); if d.log.size() > 30: d.log.pop_back()
func save() -> void:
	var f := FileAccess.open(file + ".tmp", FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(d)); f.close()
		DirAccess.rename_absolute(ProjectSettings.globalize_path(file + ".tmp"), ProjectSettings.globalize_path(file))
func reset() -> void: d = fresh(); roll_daily(); save(); inventory_changed.emit(); money_changed.emit(d.money, 0)

func level_part() -> float: var l := level(); var a := Catalog.xp_for(l); return clampf(float(int(d.xp) - a) / maxf(1.0, Catalog.xp_for(l + 1) - a), 0.0, 1.0)
## a career with a store lowers its prices, 4 percent for every rank
func price(id: String) -> int: var it: Dictionary = Catalog.GOODS[id]; return int(int(it.price) * (1.0 - 0.04 * (Careers.rank(it.shop) - 1)))
func level() -> int: return Catalog.level_for(int(d.xp))
func earn(amount: int, xp: int, why := "", quiet := false) -> int:
	if amount < 0: return 0
	var bonus := 0
	for h in d.homes: bonus = maxi(bonus, int(Catalog.PROPERTIES[h].bonus))
	var pct := float(bonus) + Homes.bonus() + keep_bonus() + (buff_pct if buff_t > 0.0 else 0.0); amount += int(amount * pct / 100.0); d.money = int(d.money) + amount; money_changed.emit(d.money, amount)
	if amount > 0: note(why if why != "" else (memo if memo != "" else "Reward"), amount); memo = ""
	if xp > 0: add_xp(xp)
	if why != "" and not quiet: toast.emit(why, "Earned " + Catalog.money(amount), "money")
	save(); return amount
func add_xp(x: int) -> void:
	var a := level(); d.xp = int(d.xp) + x; xp_changed.emit(d.xp, x)
	for l in range(a + 1, level() + 1): d.money = int(d.money) + l * 250; money_changed.emit(d.money, l * 250); leveled.emit(l)

## returns an empty string on success, otherwise the reason
func buy(kind: String, id: String) -> String:
	var tab: Dictionary = {"vehicle": Catalog.VEHICLES, "home": Catalog.PROPERTIES, "cloth": Catalog.CLOTHES}.get(kind, {})
	if not tab.has(id): return "This item is not available"
	var it: Dictionary = tab[id]
	if owns(kind, id): return "You already own this"
	if level() < int(it.level): return "Unlocks at level %d" % int(it.level)
	var err := _spend(int(it.price), it.name)
	if err != "": return err
	match kind:
		"vehicle": d.vehicles[id] = {"paint": ["c8102e", "9aa3ab", "00b8d4", "f4f4f0"][hash(id) % 4], "finish": 0, "rim": "9ea3aa"}; d.current = id
		"home": d.homes.append(id); d.home = id
		"cloth": d.clothes.append(id)
	inventory_changed.emit(); save(); check(); return ""
## the smaller family stores
var buff_t := 0.0
var buff_pct := 0.0
func keep_bonus() -> float:
	var o := 0.0
	for g in d.goods: if Catalog.GOODS.has(g): o += float(Catalog.GOODS[g].get("bonus", 0.0))
	return o
func good_pct(k: String) -> int:
	var o := 0
	for g in d.goods: if Catalog.GOODS.has(g): o += int(Catalog.GOODS[g].get(k, 0))
	return o
func buy_good(id: String) -> String:
	if not Catalog.GOODS.has(id): return "This item is not available"
	var it: Dictionary = Catalog.GOODS[id]
	if it.use == "keep" and d.goods.has(id): return "You already own this"
	if level() < int(it.level): return "Unlocks at level %d" % int(it.level)
	if it.use == "earn" and buff_t > 10.0 and buff_pct > float(it.pct): return "A stronger boost is still active"
	var e := _spend(price(id), it.name)
	if e != "": return e
	if it.use == "keep": d.goods.append(id)
	elif it.use == "earn": buff_t = float(it.t); buff_pct = float(it.pct)
	if int(it.get("xp", 0)) > 0: add_xp(int(it.xp))
	save(); return ""
func owns(kind: String, id: String) -> bool:
	match kind:
		"vehicle": return d.vehicles.has(id)
		"home": return d.homes.has(id)
		"cloth": return d.clothes.has(id)
	return false
func _spend(p: int, what := "Purchase") -> String:
	if p < 0: return "Invalid price"
	if int(d.money) < p: return "You need %s more" % Catalog.money(p - int(d.money))
	d.money = int(d.money) - p; if p > 0: note(what, -p)
	money_changed.emit(d.money, -p); return ""
func style_price(id: String, s: Dictionary) -> int:
	if not d.vehicles.has(id): return -1
	var o: Dictionary = d.vehicles[id]; var c := 0
	if s.paint != o.paint: c += Catalog.PAINT_PRICE
	if int(s.finish) != int(o.finish): c += int(Catalog.FINISH[str(int(s.finish))][1])
	if s.rim != o.rim: c += int(Catalog.RIMS[s.rim][1])
	return c
func restyle(id: String, s: Dictionary) -> String:
	if not d.vehicles.has(id): return "You do not own this vehicle"
	if not Catalog.PAINTS.has(s.paint) or not Catalog.RIMS.has(s.rim) or not Catalog.FINISH.has(str(int(s.finish))): return "This style is not available"
	if s.paint == d.vehicles[id].paint and int(s.finish) == int(d.vehicles[id].finish) and s.rim == d.vehicles[id].rim: return "Nothing has changed"
	var e := _spend(style_price(id, s))
	if e != "": return e
	d.vehicles[id] = {"paint": s.paint, "finish": int(s.finish), "rim": s.rim}; inventory_changed.emit(); save(); return ""

func stat(n: String) -> float:
	match n:
		"found": return d.found.size()
		"garage": return d.vehicles.size()
		"homes": return d.homes.size()
		"careers": return d.rep.values().filter(func(v): return int(v) > 0).size()
	return float(d.stats.get(n, 0.0))
func bump(n: String, v := 1.0) -> void: d.stats[n] = float(d.stats.get(n, 0.0)) + v
func roll_daily() -> void:
	var day := Time.get_date_string_from_system()
	if d.daily.get("day", "") == day: return
	var r := RandomNumberGenerator.new(); r.seed = hash(day); var ks := DAILY.keys(); var pick := []
	while pick.size() < 3: var k = ks[r.randi() % ks.size()]; if not pick.has(k): pick.append(k)
	d.daily = {"day": day, "goals": pick, "prog": {}, "claimed": []}
func daily(k: String, v := 1.0) -> void:
	if not d.daily.goals.has(k) or d.daily.claimed.has(k): return
	d.daily.prog[k] = float(d.daily.prog.get(k, 0.0)) + v
	if d.daily.prog[k] >= DAILY[k][1]: d.daily.claimed.append(k); earn(DAILY[k][2], 90, "", true); toast.emit("Daily goal complete", "%s. Earned %s" % [DAILY[k][0], Catalog.money(DAILY[k][2])], "star")
func check() -> void:
	for k in ACHIEVE:
		if not d.done.has(k) and stat(ACHIEVE[k][2]) >= ACHIEVE[k][3]: d.done.append(k); earn(ACHIEVE[k][4], 150, "", true); toast.emit("Achievement: " + ACHIEVE[k][0], "%s. Earned %s" % [ACHIEVE[k][1], Catalog.money(ACHIEVE[k][4])], "star")

func voice() -> int: return 1 if String(look().get("sex", "male")) == "female" else 0   ## which set of phone contacts is in use
func look() -> Dictionary:
	var l := {"sex": "male", "skin": 3, "hair": 0, "hairstyle": "short", "top": "tshirt", "top_c": "f2f2ef", "bot": "jeans", "bot_c": "14213d", "shoe": "sneaker", "shoe_c": "f2f2ef", "hat": "none_hat", "hat_c": "17a2b8", "glass": "none_glass", "bag": "none_bag", "bag_c": "14213d"}
	l.merge(d.look, true); return l
## converts catalogue items into the fields used by the character model
static func resolve(l: Dictionary) -> Dictionary:
	var o := l.duplicate()
	for s in ["top", "bot", "shoe", "hat", "glass", "bag"]:
		var id := String(l.get(s, ""))
		if Catalog.CLOTHES.has(id):
			var it: Dictionary = Catalog.CLOTHES[id]; o[s] = it.get("base", id)
			if s in ["top", "bot"]: o[s + "_p"] = int(it.get("pattern", 0)); o[s + "_w"] = it.get("wear", {})
			if it.has("c"): o[s + "_c"] = it.c   # designed colour of the collection piece
	o.top_c2 = "f2b71c" if l.get("top_c", "") in ["14213d", "101114", "0f7a5a", "8a1f4f", "6a3fa0"] else "14213d"; o.bot_c2 = "f2b71c"; return o
