class_name Catalog
## Everything that can be bought, plus rewards. All names and designs are original.

const VEHICLES := {
	"mynah": {"name": "Mynah 1.2", "type": "Car", "price": 0, "level": 1, "top": 145.0, "acc": 4.2, "grip": 1.0, "engine": "petrol", "about": "A cheerful city hatchback and your first set of wheels."},
	"vidhu": {"name": "Vidhu City", "type": "Electric", "price": 9500, "level": 2, "top": 110.0, "acc": 4.8, "grip": 1.05, "engine": "ev", "about": "A tiny electric runabout that turns on a coin."},
	"punchi_tuk": {"name": "Punchi Tuk", "type": "Tuk Tuk", "price": 6000, "level": 1, "top": 68.0, "acc": 2.9, "grip": 0.9, "engine": "tuk", "about": "Three wheels, one bench seat and the true sound of Colombo."},
	"nil_tuk": {"name": "Nil Tuk E", "type": "Tuk Tuk", "price": 11500, "level": 4, "top": 75.0, "acc": 3.8, "grip": 0.95, "engine": "ev", "about": "A silent electric tuk tuk with a bright white canopy."},
	"kingfisher": {"name": "Kingfisher 150", "type": "Motorcycle", "price": 7500, "level": 2, "top": 118.0, "acc": 5.0, "grip": 1.0, "engine": "bike", "about": "A light commuter motorcycle for gliding along Marine Drive."},
	"samanala": {"name": "Samanala Scooter", "type": "Motorcycle", "price": 5200, "level": 1, "top": 82.0, "acc": 3.9, "grip": 1.0, "engine": "ev", "about": "An easy electric scooter with a flat footboard."},
	"monsoon": {"name": "Monsoon 600", "type": "Motorcycle", "price": 42000, "level": 9, "top": 215.0, "acc": 9.5, "grip": 1.15, "engine": "sport", "about": "A faired sport motorcycle with a howling engine note."},
	"kaputa": {"name": "Kaputa Sedan", "type": "Car", "price": 24000, "level": 4, "top": 190.0, "acc": 5.6, "grip": 1.05, "engine": "petrol", "about": "A calm four door sedan with chrome details."},
	"horton": {"name": "Horton Crossover", "type": "SUV", "price": 38000, "level": 6, "top": 185.0, "acc": 5.8, "grip": 1.05, "engine": "petrol", "about": "A two tone crossover made for weekend sightseeing."},
	"yala": {"name": "Yala 4X4", "type": "SUV", "price": 56000, "level": 8, "top": 170.0, "acc": 5.4, "grip": 1.0, "engine": "diesel", "about": "A tall and square explorer with room for the whole family."},
	"nelum_e": {"name": "Nelum E", "type": "Electric", "price": 78000, "level": 10, "top": 225.0, "acc": 9.8, "grip": 1.15, "engine": "ev", "about": "A smooth glass roofed electric sedan with instant power."},
	"royale": {"name": "Ran Royale", "type": "Luxury", "price": 135000, "level": 13, "top": 240.0, "acc": 7.4, "grip": 1.08, "engine": "v8", "about": "A stately limousine trimmed in tan leather."},
	"tharu": {"name": "Tharu GT", "type": "Sports", "price": 98000, "level": 11, "top": 260.0, "acc": 9.2, "grip": 1.2, "engine": "sport", "about": "A long nosed grand tourer for golden evenings."},
	"comet": {"name": "Ceylon Comet", "type": "Sports", "price": 240000, "level": 17, "top": 305.0, "acc": 12.5, "grip": 1.32, "engine": "v8", "about": "A low mid engined dream car. The crown of any garage."},
	"cityline": {"name": "City Line 138", "type": "Bus", "price": 65000, "level": 7, "top": 95.0, "acc": 2.3, "grip": 0.85, "engine": "diesel", "about": "The classic Colombo city bus with its red and yellow bands."},
	"lakdiva": {"name": "Lakdiva Coach", "type": "Bus", "price": 120000, "level": 12, "top": 118.0, "acc": 2.5, "grip": 0.85, "engine": "diesel", "about": "A high deck touring coach with panoramic windows."},
}
const PROPERTIES := {
	"pettah_room": {"name": "Pettah Rooftop Room", "price": 8000, "level": 2, "lat": 6.9361, "lon": 79.8533, "slots": 2, "bonus": 2, "about": "A tiny room above the market streets with a view of the Lotus Tower."},
	"bamba_flat": {"name": "Bambalapitiya Sea Flat", "price": 26000, "level": 4, "lat": 6.8946, "lon": 79.8540, "slots": 3, "bonus": 4, "about": "Two rooms, one balcony and the sound of the waves."},
	"wella_house": {"name": "Havelock Town House", "price": 48000, "level": 6, "lat": 6.8920, "lon": 79.8630, "slots": 4, "bonus": 6, "about": "A family home with a mango tree and a wide gate."},
	"lake_loft": {"name": "Beira Lake Loft", "price": 85000, "level": 9, "lat": 6.9196, "lon": 79.8563, "slots": 5, "bonus": 8, "about": "Tall windows facing the water and the city lights."},
	"gardens_villa": {"name": "Cinnamon Gardens Villa", "price": 160000, "level": 12, "lat": 6.9116, "lon": 79.8690, "slots": 6, "bonus": 11, "about": "A white villa on a street shaded by old rain trees."},
	"port_marina": {"name": "Port City Marina Suite", "price": 275000, "level": 15, "lat": 6.9374, "lon": 79.8389, "slots": 7, "bonus": 14, "about": "A corner suite where the sea is on both sides."},
	"sky_penthouse": {"name": "Galle Face Penthouse", "price": 520000, "level": 20, "lat": 6.9265, "lon": 79.8459, "slots": 10, "bonus": 20, "about": "The highest home in Colombo with sunset every evening."},
}
## slot, name, price, level, colour options, pattern
const CLOTHES := {
	"tshirt": {"slot": "top", "name": "Cotton Tee", "price": 0, "level": 1}, "polo": {"slot": "top", "name": "Polo Shirt", "price": 350, "level": 1},
	"shirt": {"slot": "top", "name": "Long Sleeve Shirt", "price": 600, "level": 2}, "hoodie": {"slot": "top", "name": "Harbour Hoodie", "price": 900, "level": 3},
	"tshirt_batik": {"slot": "top", "base": "tshirt", "name": "Batik Tee", "price": 1200, "level": 4, "pattern": 3}, "shirt_batik": {"slot": "top", "base": "shirt", "name": "Batik Shirt", "price": 2400, "level": 6, "pattern": 3},
	"tshirt_stripe": {"slot": "top", "base": "tshirt", "name": "Striped Tee", "price": 500, "level": 2, "pattern": 1}, "shirt_check": {"slot": "top", "base": "shirt", "name": "Check Shirt", "price": 850, "level": 3, "pattern": 2},
	"jeans": {"slot": "bot", "name": "Blue Jeans", "price": 0, "level": 1, "pattern": 4}, "trousers": {"slot": "bot", "name": "Tailored Trousers", "price": 700, "level": 2}, "shorts": {"slot": "bot", "name": "Beach Shorts", "price": 300, "level": 1},
	"shorts_check": {"slot": "bot", "base": "shorts", "name": "Check Shorts", "price": 450, "level": 2, "pattern": 2}, "sarong": {"slot": "bot", "name": "Sarong", "price": 800, "level": 3}, "sarong_batik": {"slot": "bot", "base": "sarong", "name": "Batik Sarong", "price": 1900, "level": 5, "pattern": 3},
	"sneaker": {"slot": "shoe", "name": "Street Sneakers", "price": 0, "level": 1}, "formal": {"slot": "shoe", "name": "Leather Shoes", "price": 1100, "level": 4},
	"none_hat": {"slot": "hat", "base": "", "name": "No Hat", "price": 0, "level": 1}, "cap": {"slot": "hat", "name": "Cruise Cap", "price": 250, "level": 1}, "sun": {"slot": "hat", "name": "Sun Hat", "price": 400, "level": 2}, "helmet": {"slot": "hat", "name": "Riding Helmet", "price": 600, "level": 2},
	"none_glass": {"slot": "glass", "base": "", "name": "No Glasses", "price": 0, "level": 1}, "sun_glass": {"slot": "glass", "base": "sun", "name": "Sunglasses", "price": 650, "level": 2}, "clear_glass": {"slot": "glass", "base": "clear", "name": "Clear Glasses", "price": 300, "level": 1},
	"none_bag": {"slot": "bag", "base": "", "name": "No Bag", "price": 0, "level": 1}, "backpack": {"slot": "bag", "name": "Explorer Backpack", "price": 750, "level": 3},
}
const SWATCH := ["f2f2ef", "101114", "14213d", "1f5fa8", "17a2b8", "0f7a5a", "7a9a2f", "f2b71c", "e2711d", "b3202a", "8a1f4f", "6a3fa0", "c9a27a", "5c4433", "8c9299"]
const PAINTS := {"c8102e": "Pettah Red", "f4f4f0": "Temple White", "0b0c0f": "Night Black", "0a2a6b": "Codexus Navy", "00b8d4": "Lagoon Cyan", "9aa3ab": "Harbour Silver", "3c4248": "Monsoon Grey", "0e5e4a": "Tea Green", "f2a900": "Sunset Gold", "e2571e": "King Coconut", "6b2d73": "Mangosteen", "c7b08a": "Cinnamon Sand", "2f6fd0": "Ocean Blue", "7d1128": "Rambutan"}
const FINISH := {"0": ["Metallic", 0], "1": ["Solid Gloss", 400], "2": ["Matte", 1500], "3": ["Pearl", 3000]}
const RIMS := {"9ea3aa": ["Silver", 0], "151619": ["Gloss Black", 800], "b08a3e": ["Bronze", 1400], "f0f0f0": ["White", 900], "00b8d4": ["Cyan", 1800]}
const PAINT_PRICE := 600

static func xp_for(level: int) -> int: return int(180.0 * pow(level - 1, 1.55))
static func level_for(xp: int) -> int:
	var l := 1
	while l < 60 and xp >= xp_for(l + 1): l += 1
	return l
static func title(level: int) -> String:
	for p in [[45, "Legend of Colombo"], [35, "Island Icon"], [25, "City Star"], [18, "Skyline Cruiser"], [12, "Ocean Drive Regular"], [8, "Street Explorer"], [4, "Local Friend"]]:
		if level >= p[0]: return p[1]
	return "New Arrival"
static func money(v: int) -> String:
	var s := str(absi(v)); var o := ""
	for i in s.length():
		if i and (s.length() - i) % 3 == 0: o += ","
		o += s[i]
	return ("minus " if v < 0 else "") + "Rs " + o
