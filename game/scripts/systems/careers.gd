class_name Careers
## Work for all eleven Codexus family businesses. Every job pays money, experience and
## reputation. Reputation lifts your rank, and each rank opens better paid jobs,
## raises your wages and lowers the prices in that store.

const STEP := [0, 60, 160, 320, 560]   ## reputation needed for ranks 1 to 5
const ORDER := ["flaventia", "electronics", "ewowe", "agro", "publications", "clothing_center", "adlab", "vehicle_center", "codexus", "property_center", "xivix"]
## kind: deliver, visit (a customer and a hands on task), photo, collect, drive, desk (a task at the store)
const B := {
	"flaventia": {"name": "Flaventia", "icon": "juice", "boss": ["Isuru", "Ishara"], "a": "ff8a00", "b": "d8ff00", "ranks": ["Juice Runner", "Blender", "Taste Maker", "Fruit Buyer", "Flavour Master"], "jobs": [
		{"id": "f1", "name": "Cold juice run", "kind": "deliver", "n": 2, "item": "ice cold cans", "rank": 1, "pay": 520, "about": "Two customers are thirsty. Bring the cans while they are cold."},
		{"id": "f2", "name": "Blend the orders", "kind": "desk", "game": "blend", "rank": 1, "pay": 420, "about": "Follow the recipe card and stop the blender at the right moment."},
		{"id": "f3", "name": "Fruit basket hunt", "kind": "collect", "n": 6, "item": "fruit baskets", "at": "town_hall", "rank": 2, "pay": 760, "about": "Six baskets wait around the park. Collect them on foot."},
		{"id": "f4", "name": "Spice route", "kind": "deliver", "n": 4, "item": "spice boxes", "rank": 3, "pay": 1250, "about": "Four kitchens need cinnamon, pepper and cardamom."},
		{"id": "f5", "name": "Festival juice bar", "kind": "visit", "n": 3, "game": "blend", "rank": 4, "pay": 1900, "about": "Three events, three recipes, all in one afternoon."}]},
	"electronics": {"name": "CT Electronics", "icon": "chip", "boss": ["Nuwan", "Nadee"], "a": "2c2cff", "b": "ffe600", "ranks": ["Helper", "Technician", "Senior Technician", "Workshop Lead", "Chief Engineer"], "jobs": [
		{"id": "e1", "name": "Rewire a radio", "kind": "desk", "game": "wires", "rank": 1, "pay": 430, "about": "Match every wire with its socket."},
		{"id": "e2", "name": "Home service call", "kind": "visit", "n": 1, "game": "wires", "rank": 1, "pay": 640, "about": "A customer has no power in the kitchen. Drive over and fix it."},
		{"id": "e3", "name": "Parts delivery", "kind": "deliver", "n": 3, "item": "spare parts", "rank": 2, "pay": 900, "about": "Three workshops are waiting for parts."},
		{"id": "e4", "name": "Street light check", "kind": "visit", "n": 3, "game": "network", "rank": 3, "pay": 1400, "about": "Three junction boxes lost their connection."},
		{"id": "e5", "name": "Big building repair", "kind": "visit", "n": 4, "game": "wires", "rank": 4, "pay": 2300, "about": "Four floors, four panels, one steady hand."}]},
	"ewowe": {"name": "EWOWE", "icon": "phone", "boss": ["Tharindu", "Tharushi"], "a": "7a4bff", "b": "35f0d0", "ranks": ["Shop Assistant", "Device Guide", "Repair Artist", "Store Manager", "Innovation Head"], "jobs": [
		{"id": "w1", "name": "Phone repair bench", "kind": "desk", "game": "repair", "rank": 1, "pay": 450, "about": "Watch the order of the parts, then put them back in."},
		{"id": "w2", "name": "New phone delivery", "kind": "deliver", "n": 2, "item": "smart phones", "rank": 1, "pay": 560, "about": "Two new phones, two excited owners."},
		{"id": "w3", "name": "TV installation", "kind": "visit", "n": 2, "game": "network", "rank": 2, "pay": 1050, "about": "Hang the screen, then connect the signal."},
		{"id": "w4", "name": "Camera test walk", "kind": "photo", "at": ["lotus_tower", "independence_hall"], "rank": 3, "pay": 1300, "about": "Show what the new camera can do at two landmarks."},
		{"id": "w5", "name": "Smart home day", "kind": "visit", "n": 3, "game": "repair", "rank": 4, "pay": 2200, "about": "Three homes become smart homes today."}]},
	"agro": {"name": "CT Agro", "icon": "leaf", "boss": ["Sunil", "Sunethra"], "a": "1c6a16", "b": "f2e200", "ranks": ["Gardener", "Plant Carer", "Grower", "Field Officer", "Green City Leader"], "jobs": [
		{"id": "a1", "name": "Nursery care", "kind": "desk", "game": "plant", "rank": 1, "pay": 430, "about": "Keep water, light and soil in the green zone."},
		{"id": "a2", "name": "Seedling search", "kind": "collect", "n": 6, "item": "seedlings", "at": "independence_hall", "rank": 1, "pay": 620, "about": "Wind carried six young plants across the lawn."},
		{"id": "a3", "name": "Plant delivery", "kind": "deliver", "n": 3, "item": "potted plants", "rank": 2, "pay": 880, "about": "Drive gently. Leaves do not like bumps."},
		{"id": "a4", "name": "Garden doctor", "kind": "visit", "n": 2, "game": "plant", "rank": 3, "pay": 1350, "about": "Two gardens need help before the weekend."},
		{"id": "a5", "name": "Green the city", "kind": "visit", "n": 4, "game": "plant", "rank": 4, "pay": 2300, "about": "Plant and care for four new street trees."}]},
	"publications": {"name": "CT Publications", "icon": "news", "boss": ["Mahesh", "Malini"], "a": "c00d0a", "b": "ffd400", "ranks": ["Paper Carrier", "Reporter", "Photographer", "Editor", "Editor in Chief"], "jobs": [
		{"id": "p1", "name": "Morning paper round", "kind": "deliver", "n": 3, "item": "newspapers", "rank": 1, "pay": 600, "about": "Three doors before breakfast gets cold."},
		{"id": "p2", "name": "News desk", "kind": "desk", "game": "sort", "rank": 1, "pay": 440, "about": "Send every headline to the right page."},
		{"id": "p3", "name": "Front page photo", "kind": "photo", "at": ["old_parliament"], "rank": 2, "pay": 850, "about": "The editor wants a strong picture of the Old Parliament."},
		{"id": "p4", "name": "Heritage story", "kind": "photo", "at": ["clock_tower", "national_museum", "red_mosque"], "rank": 3, "pay": 1600, "about": "Three landmarks for the weekend magazine."},
		{"id": "p5", "name": "Book fair", "kind": "deliver", "n": 5, "item": "book boxes", "rank": 4, "pay": 2100, "about": "Five schools are opening new libraries."}]},
	"clothing_center": {"name": "VAGRONA", "icon": "hanger", "boss": ["Dilshan", "Dilini"], "a": "3a3a42", "b": "f4f4f4", "ranks": ["Store Assistant", "Stylist", "Senior Stylist", "Collection Lead", "Creative Director"], "jobs": [
		{"id": "v1", "name": "Style a client", "kind": "desk", "game": "style", "rank": 1, "pay": 460, "about": "Read the wish and build the outfit."},
		{"id": "v2", "name": "Boutique delivery", "kind": "deliver", "n": 2, "item": "garment bags", "rank": 1, "pay": 560, "about": "Two orders, both for tonight."},
		{"id": "v3", "name": "Location scouting", "kind": "photo", "at": ["one_galle_face"], "rank": 2, "pay": 840, "about": "Find the backdrop for the next campaign."},
		{"id": "v4", "name": "Home styling", "kind": "visit", "n": 2, "game": "style", "rank": 3, "pay": 1450, "about": "Two clients want a new look at home."},
		{"id": "v5", "name": "Fashion week", "kind": "visit", "n": 4, "game": "style", "rank": 4, "pay": 2500, "about": "Four models are waiting backstage."}]},
	"adlab": {"name": "AdLab", "icon": "ad", "boss": ["Ravin", "Ravini"], "a": "ff2a22", "b": "ff9a3d", "ranks": ["Runner", "Planner", "Campaign Maker", "Art Director", "Agency Partner"], "jobs": [
		{"id": "d1", "name": "Place the adverts", "kind": "desk", "game": "place", "rank": 1, "pay": 450, "about": "Give each advert the place where its people are."},
		{"id": "d2", "name": "Poster run", "kind": "deliver", "n": 3, "item": "poster rolls", "rank": 1, "pay": 640, "about": "Three walls are empty and the client is on the phone."},
		{"id": "d3", "name": "Billboard check", "kind": "photo", "at": ["cinnamon_life"], "rank": 2, "pay": 860, "about": "Photograph the skyline for the campaign report."},
		{"id": "d4", "name": "Screen repair", "kind": "visit", "n": 2, "game": "network", "rank": 3, "pay": 1400, "about": "Two digital screens went dark at rush hour."},
		{"id": "d5", "name": "City wide launch", "kind": "visit", "n": 4, "game": "place", "rank": 4, "pay": 2400, "about": "Four districts, one big launch day."}]},
	"vehicle_center": {"name": "CT Motors", "icon": "wheel", "boss": ["Chamara", "Chamari"], "a": "5a52ff", "b": "8ad0ff", "ranks": ["Valet", "Test Driver", "Sales Advisor", "Showroom Lead", "Motor Director"], "jobs": [
		{"id": "m1", "name": "Mix the paint", "kind": "desk", "game": "paint", "rank": 1, "pay": 450, "about": "Mix red, green and blue until the colours match."},
		{"id": "m2", "name": "Gentle test drive", "kind": "drive", "to": "independence_hall", "rank": 1, "pay": 650, "about": "Show how smooth a Savion is. No bumps please."},
		{"id": "m3", "name": "Vehicle handover", "kind": "deliver", "n": 2, "item": "sets of keys", "rank": 2, "pay": 900, "about": "Two happy owners are waiting for their keys."},
		{"id": "m4", "name": "Night showcase", "kind": "drive", "to": "one_galle_face", "rank": 3, "pay": 1350, "about": "Roll past the towers in style and without a scratch."},
		{"id": "m5", "name": "Studio makeover", "kind": "visit", "n": 3, "game": "paint", "rank": 4, "pay": 2200, "about": "Three owners want a colour nobody else has."}]},
	"property_center": {"name": "CT Estates", "icon": "home", "boss": ["Nadun", "Nadeesha"], "a": "0000d8", "b": "ff2a2a", "ranks": ["Letting Assistant", "Property Agent", "Interior Planner", "Estate Manager", "Property Director"], "jobs": [
		{"id": "h1", "name": "Mix a wall colour", "kind": "desk", "game": "paint", "rank": 1, "pay": 460, "about": "A client brought a colour sample. Match it for the living room."},
		{"id": "h2", "name": "Key handover", "kind": "deliver", "n": 2, "item": "sets of house keys", "rank": 1, "pay": 620, "about": "Two families move in today. Bring them their keys."},
		{"id": "h3", "name": "Listing photos", "kind": "photo", "at": ["altair", "wtc"], "rank": 2, "pay": 1000, "about": "Good pictures sell homes. Photograph two towers from the street."},
		{"id": "h4", "name": "Repaint three flats", "kind": "visit", "n": 3, "game": "paint", "rank": 3, "pay": 1650, "about": "Three flats need fresh walls before the viewing."},
		{"id": "h5", "name": "Ready for move in", "kind": "visit", "n": 4, "game": "wires", "rank": 4, "pay": 2600, "about": "Check the power in four new homes and hand them over."}]},
	"codexus": {"name": "Codexus Technologies", "icon": "network", "boss": ["Kavindu", "Kavindi"], "a": "0a6fd0", "b": "35f0d0", "ranks": ["Intern", "Support Engineer", "Network Engineer", "Solution Architect", "Technology Partner"], "jobs": [
		{"id": "c1", "name": "Connect the office", "kind": "desk", "game": "network", "rank": 1, "pay": 460, "about": "Turn the tiles until the signal reaches every desk."},
		{"id": "c2", "name": "Laptop round", "kind": "deliver", "n": 2, "item": "laptops", "rank": 1, "pay": 580, "about": "Two new team members start today."},
		{"id": "c3", "name": "On site support", "kind": "visit", "n": 2, "game": "network", "rank": 2, "pay": 1080, "about": "Two offices are offline. You are the hero."},
		{"id": "c4", "name": "Signal survey", "kind": "photo", "at": ["boc_tower", "wtc"], "rank": 3, "pay": 1400, "about": "Photograph two towers where the new network antennas will stand."},
		{"id": "c5", "name": "Smart city rollout", "kind": "visit", "n": 4, "game": "route", "rank": 4, "pay": 2500, "about": "Program four service robots across the city."}]},
	"xivix": {"name": "XIVIX", "icon": "robot", "boss": ["Dr Amal", "Dr Amaya"], "a": "4a1a90", "b": "c08aff", "ranks": ["Lab Guest", "Research Assistant", "Robotics Engineer", "Lead Scientist", "Visionary"], "jobs": [
		{"id": "x1", "name": "Teach a robot", "kind": "desk", "game": "route", "rank": 1, "pay": 480, "about": "Write the steps that bring the robot to its charger."},
		{"id": "x2", "name": "Lost drones", "kind": "collect", "n": 5, "item": "little drones", "at": "nelum_pokuna", "rank": 1, "pay": 680, "about": "Five test drones landed near the theatre."},
		{"id": "x3", "name": "Prototype transport", "kind": "drive", "to": "lotus_tower", "rank": 2, "pay": 980, "about": "The prototype is sensitive. Drive like a cloud."},
		{"id": "x4", "name": "Field experiment", "kind": "visit", "n": 2, "game": "route", "rank": 3, "pay": 1500, "about": "Two robots need new instructions on location."},
		{"id": "x5", "name": "Mind of the machine", "kind": "visit", "n": 3, "game": "repair", "rank": 4, "pay": 2600, "about": "Rebuild the memory of three helpers."}]}}

static func rep(id: String) -> int: return int(Profile.d.get("rep", {}).get(id, 0))
static func rank(id: String) -> int:
	var r := rep(id); var k := 1
	for i in STEP.size(): if r >= STEP[i]: k = i + 1
	return k
static func part(id: String) -> float: var k := rank(id); return 1.0 if k >= STEP.size() else float(rep(id) - STEP[k - 1]) / float(STEP[k] - STEP[k - 1])
static func title(id: String) -> String: return B[id].ranks[rank(id) - 1]
static func wage(id: String, j: Dictionary) -> int: return int(int(j.pay) * (1.0 + 0.08 * (rank(id) - 1) + 0.02 * mini(Profile.level(), 25)))
static func gain(j: Dictionary) -> int: return 14 + 9 * int(j.rank)
static func job(id: String, jid: String) -> Dictionary:
	for j in B[id].jobs: if j.id == jid: return j
	return {}
static func add(id: String, v: int) -> void:
	var a := rank(id); Profile.d.rep[id] = rep(id) + v; var b := rank(id)
	if b > a: var gift := 600 * b * b; Profile.earn(gift, 120 * b, "", true); Profile.toast.emit("%s at %s" % [title(id), B[id].name], "New rank. Bonus %s, better pay and lower prices" % Catalog.money(gift), "work"); Sfx.ui("level")
static func open_jobs(id: String) -> Array: return B[id].jobs.filter(func(j): return rank(id) >= int(j.rank))
## the person who answers for a business
static func boss(b: String) -> String: return B[b].boss[Profile.voice()]
