class_name Catalog
## Everything that can be bought, plus rewards. All names and designs are original.

const VEHICLES := {
	"mynah": {"name": "Savion Metro 1.2", "type": "Car", "price": 0, "level": 1, "top": 145.0, "acc": 4.2, "grip": 1.0, "engine": "petrol", "about": "A well mannered city hatchback and your first set of wheels."},
	"vidhu": {"name": "Savion Metro EV", "type": "Electric", "price": 9500, "level": 2, "top": 110.0, "acc": 4.8, "grip": 1.05, "engine": "ev", "about": "A compact electric city car with a very tight turning circle."},
	"punchi_tuk": {"name": "Savion Trio 200", "type": "Three Wheeler", "price": 6000, "level": 1, "top": 68.0, "acc": 2.9, "grip": 0.9, "engine": "tuk", "about": "A dependable petrol three wheeler with room for passengers and luggage."},
	"nil_tuk": {"name": "Savion Trio Electric", "type": "Three Wheeler", "price": 11500, "level": 4, "top": 75.0, "acc": 3.8, "grip": 0.95, "engine": "ev", "about": "A silent electric three wheeler with a bright white canopy."},
	"kingfisher": {"name": "Savion SX 150", "type": "Motorcycle", "price": 7500, "level": 2, "top": 118.0, "acc": 5.0, "grip": 1.0, "engine": "bike", "about": "A light commuter motorcycle for gliding along Marine Drive."},
	"samanala": {"name": "Savion Glide Electric", "type": "Motorcycle", "price": 5200, "level": 1, "top": 82.0, "acc": 3.9, "grip": 1.0, "engine": "ev", "about": "An easy electric scooter with a flat footboard."},
	"monsoon": {"name": "Savion SX 600 R", "type": "Motorcycle", "price": 42000, "level": 9, "top": 215.0, "acc": 9.5, "grip": 1.15, "engine": "sport", "about": "A faired sport motorcycle with a howling engine note."},
	"kaputa": {"name": "Savion Regent Sedan", "type": "Car", "price": 24000, "level": 4, "top": 190.0, "acc": 5.6, "grip": 1.05, "engine": "petrol", "about": "A calm four door sedan with chrome details."},
	"horton": {"name": "Savion Crestline", "type": "SUV", "price": 38000, "level": 6, "top": 185.0, "acc": 5.8, "grip": 1.05, "engine": "petrol", "about": "A two tone crossover made for weekend sightseeing."},
	"yala": {"name": "Savion Summit 4X4", "type": "SUV", "price": 56000, "level": 8, "top": 170.0, "acc": 5.4, "grip": 1.0, "engine": "diesel", "about": "A tall and square explorer with room for the whole family."},
	"nelum_e": {"name": "Savion Aero EV", "type": "Electric", "price": 78000, "level": 10, "top": 225.0, "acc": 9.8, "grip": 1.15, "engine": "ev", "about": "A smooth glass roofed electric sedan with instant power."},
	"royale": {"name": "Savion Sovereign", "type": "Luxury", "price": 135000, "level": 13, "top": 240.0, "acc": 7.4, "grip": 1.08, "engine": "v8", "about": "A stately limousine trimmed in tan leather."},
	"tharu": {"name": "Savion Vantor GT", "type": "Sports", "price": 98000, "level": 11, "top": 260.0, "acc": 9.2, "grip": 1.2, "engine": "sport", "about": "A long nosed grand tourer for golden evenings."},
	"comet": {"name": "Savion Apex V8", "type": "Sports", "price": 240000, "level": 17, "top": 305.0, "acc": 12.5, "grip": 1.32, "engine": "v8", "about": "A low mid engined sports car. The crown of any garage."},
	"cityline": {"name": "Savion CityLiner 138", "type": "Bus", "price": 65000, "level": 7, "top": 95.0, "acc": 2.3, "grip": 0.85, "engine": "diesel", "about": "The classic Colombo city bus with its red and yellow bands."},
	"lakdiva": {"name": "Savion TourLiner Coach", "type": "Bus", "price": 120000, "level": 12, "top": 118.0, "acc": 2.5, "grip": 0.85, "engine": "diesel", "about": "A high deck touring coach with panoramic windows."},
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
	"v_jersey": {"slot": "top", "base": "tshirt", "name": "Number 23 Jersey", "price": 1800, "level": 1, "c": "6fb1e2", "photo": 1, "wear": {"f": "jersey_f", "b": "jersey_f", "trim": "ffffff", "cuffs": 1}},
	"v_jersey_cocoa": {"slot": "top", "base": "tshirt", "name": "Cocoa 23 Jersey", "price": 1800, "level": 2, "c": "452a22", "photo": 3, "wear": {"f": "jersey_pink_f", "b": "jersey_pink_f", "trim": "e79ab8", "cuffs": 1}},
	"v_college": {"slot": "top", "base": "sweat", "name": "College Sweatshirt", "price": 2600, "level": 2, "c": "17151a", "photo": 0, "wear": {"f": "college_f", "trim": "e87a9c", "sleeve": 1}},
	"v_blush": {"fit": "w", "slot": "top", "base": "sweat", "name": "Blush Sweatshirt", "price": 2600, "level": 3, "c": "ea8fb4", "photo": 4, "wear": {"f": "college_white_f", "trim": "fff0f6", "sleeve": 1}},
	"v_script": {"fit": "w", "slot": "top", "base": "sweat", "name": "Script Sweatshirt", "price": 2900, "level": 3, "c": "d5121c", "photo": 5, "wear": {"f": "script_f", "trim": "ffffff", "cuffs": 1, "hem": 0}},
	"v_bloom": {"slot": "top", "base": "tshirt", "name": "Night Bloom Tee", "price": 2400, "level": 2, "c": "131316", "photo": 2, "wear": {"b": "bloom_b", "w": 3.1, "y": 0.7}},
	"v_polo": {"slot": "top", "base": "polo", "name": "Sea Air Polo", "price": 2200, "level": 2, "c": "12492f", "photo": 6, "wear": {"f": "chest_f", "trim": "d9c79a", "cuffs": 1}},
	"v_pinstripe": {"fit": "m", "slot": "top", "base": "polo", "name": "Pinstripe Polo", "price": 2800, "level": 4, "c": "121214", "pattern": 5, "photo": 10, "wear": {"f": "script_f", "trim": "ffffff", "cuffs": 1, "w": 2.9, "y": 1.1}},
	"v_dark": {"fit": "m", "slot": "top", "base": "tshirt", "name": "After Dark Tee", "price": 2500, "level": 3, "c": "1c1c1f", "photo": 9, "wear": {"f": "gothic_f"}},
	"v_tank": {"slot": "top", "base": "tank", "name": "Active Tank", "price": 1500, "level": 1, "c": "101c3c", "photo": 7, "wear": {"f": "chest_f"}},
	"v_train": {"slot": "top", "base": "tshirt", "name": "Training Tee", "price": 1700, "level": 2, "c": "141416", "photo": 8, "wear": {"b": "train_b"}},
	"v_track": {"slot": "bot", "base": "trousers", "name": "Active Track Pants", "price": 1900, "level": 1, "c": "11131c", "photo": 7, "wear": {"trim": "f2f2f2", "leg": 1}},
	"v_linen": {"slot": "bot", "base": "trousers", "name": "Linen Trousers", "price": 1600, "level": 2, "c": "d9cdb8", "photo": 6}, "v_lilac": {"fit": "w", "slot": "bot", "base": "trousers", "name": "Lilac Trousers", "price": 1700, "level": 2, "c": "b48bd0", "photo": 2}, "v_wash": {"slot": "bot", "base": "jeans", "name": "Light Wash Jeans", "price": 1500, "level": 1, "c": "7ea6cf", "pattern": 4, "photo": 1},
	"jeans": {"slot": "bot", "name": "Blue Jeans", "price": 0, "level": 1, "pattern": 4}, "trousers": {"slot": "bot", "name": "Tailored Trousers", "price": 700, "level": 2}, "shorts": {"slot": "bot", "name": "Beach Shorts", "price": 300, "level": 1},
	"shorts_check": {"slot": "bot", "base": "shorts", "name": "Check Shorts", "price": 450, "level": 2, "pattern": 2}, "sarong": {"fit": "m", "slot": "bot", "name": "Sarong", "price": 800, "level": 3}, "sarong_batik": {"fit": "m", "slot": "bot", "base": "sarong", "name": "Batik Sarong", "price": 1900, "level": 5, "pattern": 3},
	"sneaker": {"slot": "shoe", "name": "Street Sneakers", "price": 0, "level": 1}, "formal": {"slot": "shoe", "name": "Leather Shoes", "price": 1100, "level": 4},
	"none_hat": {"slot": "hat", "base": "", "name": "No Hat", "price": 0, "level": 1}, "cap": {"slot": "hat", "name": "Cruise Cap", "price": 250, "level": 1}, "sun": {"slot": "hat", "name": "Sun Hat", "price": 400, "level": 2}, "helmet": {"slot": "hat", "name": "Riding Helmet", "price": 600, "level": 2},
	"none_glass": {"slot": "glass", "base": "", "name": "No Glasses", "price": 0, "level": 1}, "sun_glass": {"slot": "glass", "base": "sun", "name": "Sunglasses", "price": 650, "level": 2}, "clear_glass": {"slot": "glass", "base": "clear", "name": "Clear Glasses", "price": 300, "level": 1},
	"none_bag": {"slot": "bag", "base": "", "name": "No Bag", "price": 0, "level": 1}, "backpack": {"slot": "bag", "name": "Explorer Backpack", "price": 750, "level": 3},
}
## things sold by the other family stores. pic is [atlas, cell], use says what it does
## juice: walk and run faster for a while. earn: earn more for a while. keep: owned once, adds its bonus for good
const GOODS := {
	"support": {"shop": "codexus", "name": "IT Support Plan", "price": 1100, "level": 2, "pic": ["wide", 30], "use": "earn", "t": 360.0, "pct": 14, "xp": 40, "about": "Your apps never stop. Earn 14 percent more for 6 minutes."},
	"cloud": {"shop": "codexus", "name": "Cloud Office Suite", "price": 6400, "level": 4, "pic": ["wide", 30], "use": "keep", "bonus": 1.8, "xp": 180, "about": "Jobs, maps and payments on one screen. Adds 1.8 percent."},
	"website": {"shop": "codexus", "name": "Personal Website", "price": 12500, "level": 7, "pic": ["wide", 30], "use": "keep", "bonus": 2.4, "xp": 260, "about": "Clients find you day and night. Adds 2.4 percent."},
	"juice_7": {"shop": "flaventia", "name": "Mango Juice", "price": 120, "level": 1, "pic": ["product", 7], "use": "juice", "t": 90.0, "about": "Ice cold 250 ml. Walk and run faster for 90 seconds."},
	"juice_8": {"shop": "flaventia", "name": "Pineapple Juice", "price": 120, "level": 1, "pic": ["product", 8], "use": "juice", "t": 90.0, "about": "Sweet and sharp. Walk and run faster for 90 seconds."},
	"juice_9": {"shop": "flaventia", "name": "Watermelon Juice", "price": 120, "level": 1, "pic": ["product", 9], "use": "juice", "t": 90.0, "about": "Beach day in a can. Walk and run faster for 90 seconds."},
	"juice_10": {"shop": "flaventia", "name": "Orange Juice", "price": 120, "level": 1, "pic": ["product", 10], "use": "juice", "t": 90.0, "about": "A bright start. Walk and run faster for 90 seconds."},
	"juice_11": {"shop": "flaventia", "name": "Grapes Juice", "price": 150, "level": 2, "pic": ["product", 11], "use": "juice", "t": 120.0, "about": "Deep and fruity. Walk and run faster for 2 minutes."},
	"juice_12": {"shop": "flaventia", "name": "Avocado Juice", "price": 180, "level": 2, "pic": ["product", 12], "use": "juice", "t": 150.0, "about": "Creamy and filling. Walk and run faster for 150 seconds."},
	"spice_1": {"shop": "flaventia", "name": "Cinnamon Powder", "price": 380, "level": 1, "pic": ["product", 1], "use": "keep", "bonus": 0.5, "xp": 40, "about": "250 g of true Ceylon cinnamon for your kitchen shelf."},
	"spice_2": {"shop": "flaventia", "name": "Turmeric Powder", "price": 360, "level": 1, "pic": ["product", 2], "use": "keep", "bonus": 0.5, "xp": 40, "about": "Golden colour for every curry."},
	"spice_3": {"shop": "flaventia", "name": "Chili Powder", "price": 370, "level": 2, "pic": ["product", 3], "use": "keep", "bonus": 0.5, "xp": 40, "about": "Warm, red and proud of it."},
	"spice_4": {"shop": "flaventia", "name": "Black Pepper Powder", "price": 420, "level": 2, "pic": ["product", 4], "use": "keep", "bonus": 0.5, "xp": 40, "about": "The spice that ships crossed oceans for."},
	"spice_5": {"shop": "flaventia", "name": "Garlic Powder", "price": 390, "level": 3, "pic": ["product", 5], "use": "keep", "bonus": 0.5, "xp": 40, "about": "Big flavour without the chopping."},
	"spice_6": {"shop": "flaventia", "name": "Cardamom Powder", "price": 520, "level": 3, "pic": ["product", 6], "use": "keep", "bonus": 0.5, "xp": 40, "about": "For milk tea on a rainy evening."},
	"phone_lite": {"shop": "ewowe", "name": "EWOWE Phone Lite", "price": 3200, "level": 1, "pic": ["item", "phone_lite"], "use": "keep", "bonus": 0.8, "xp": 90, "photo": 10, "about": "Light, colourful and quick. Landmark photos pay 10 percent more."},
	"phone": {"shop": "ewowe", "name": "EWOWE Smart Phone", "price": 9000, "level": 3, "pic": ["item", "phone"], "use": "keep", "bonus": 2.0, "xp": 200, "photo": 25, "about": "A brighter camera. Landmark photos pay 25 percent more."},
	"phone_pro": {"shop": "ewowe", "name": "EWOWE Phone Pro", "price": 26000, "level": 8, "pic": ["item", "phone_pro"], "use": "keep", "bonus": 3.0, "xp": 420, "photo": 45, "about": "Three lenses for golden evenings. Landmark photos pay 45 percent more."},
	"powerbank": {"shop": "ewowe", "name": "EWOWE Power Bank", "price": 1400, "level": 1, "pic": ["item", "powerbank"], "use": "keep", "bonus": 0.5, "xp": 40, "about": "A full charge in your pocket for long days."},
	"buds": {"shop": "ewowe", "name": "EWOWE Ear Buds", "price": 2600, "level": 2, "pic": ["item", "buds"], "use": "keep", "bonus": 0.7, "xp": 70, "ride": 5, "about": "Clear calls on the move. Rides pay 5 percent more."},
	"watch": {"shop": "ewowe", "name": "EWOWE Watch", "price": 6800, "level": 3, "pic": ["item", "watch"], "use": "keep", "bonus": 1.2, "xp": 150, "about": "Steps, heart and time on your wrist. Adds 1.2 percent."},
	"headphones": {"shop": "ewowe", "name": "EWOWE Studio Headphones", "price": 5400, "level": 3, "pic": ["item", "headphones"], "use": "keep", "bonus": 1.0, "xp": 120, "about": "Closes the door on traffic noise."},
	"speaker": {"shop": "ewowe", "name": "EWOWE Party Speaker", "price": 4800, "level": 2, "pic": ["item", "speaker"], "use": "keep", "bonus": 0.9, "xp": 110, "ride": 8, "about": "Two drivers and a ring of light. Rides pay 8 percent more."},
	"tablet": {"shop": "ewowe", "name": "EWOWE Tablet", "price": 12500, "level": 4, "pic": ["item", "tablet"], "use": "keep", "bonus": 1.8, "xp": 240, "about": "Sketch, read and plan the next trip."},
	"laptop": {"shop": "ewowe", "name": "EWOWE Laptop", "price": 24000, "level": 6, "pic": ["item", "laptop"], "use": "keep", "bonus": 2.6, "xp": 380, "about": "Thin, silent and ready for work. Adds 2.6 percent."},
	"camera": {"shop": "ewowe", "name": "EWOWE Travel Camera", "price": 18500, "level": 5, "pic": ["item", "camera"], "use": "keep", "bonus": 1.6, "xp": 300, "photo": 35, "about": "Real glass, real colour. Landmark photos pay 35 percent more."},
	"console": {"shop": "ewowe", "name": "EWOWE Play Console", "price": 16500, "level": 5, "pic": ["item", "console"], "use": "keep", "bonus": 1.5, "xp": 300, "about": "Friday nights with friends start here."},
	"tv": {"shop": "ewowe", "name": "EWOWE Vision TV", "price": 14000, "level": 5, "pic": ["item", "tv"], "use": "keep", "bonus": 2.5, "xp": 260, "about": "A cinema wall for your home. Adds 2.5 percent to everything you earn."},
	"tv_wall": {"shop": "ewowe", "name": "EWOWE Vision Wall 85", "price": 48000, "level": 10, "pic": ["item", "tv_wall"], "use": "keep", "bonus": 3.6, "xp": 560, "about": "Edge to edge picture with its own sound bar."},
	"aircon": {"shop": "ewowe", "name": "EWOWE Cool Air", "price": 15500, "level": 4, "pic": ["item", "aircon"], "use": "keep", "bonus": 1.7, "xp": 260, "about": "A cool room on the warmest afternoon."},
	"fridge": {"shop": "ewowe", "name": "EWOWE Smart Fridge", "price": 32000, "level": 7, "pic": ["item", "fridge"], "use": "keep", "bonus": 2.8, "xp": 420, "about": "Shows recipes and keeps Flaventia cans ice cold."},
	"washer": {"shop": "ewowe", "name": "EWOWE Quiet Washer", "price": 21000, "level": 6, "pic": ["item", "washer"], "use": "keep", "bonus": 2.2, "xp": 340, "about": "Forty five minutes and hardly a sound."},
	"microwave": {"shop": "ewowe", "name": "EWOWE Microwave", "price": 7600, "level": 3, "pic": ["item", "microwave"], "use": "keep", "bonus": 1.1, "xp": 140, "about": "Warm rice and curry in two and a half minutes."},
	"vacuum": {"shop": "ewowe", "name": "EWOWE Robot Vacuum", "price": 11800, "level": 4, "pic": ["item", "vacuum"], "use": "keep", "bonus": 1.5, "xp": 220, "about": "Finds every corner and returns to its dock."},
	"smart_home": {"shop": "ewowe", "name": "EWOWE Smart Home Set", "price": 22000, "level": 8, "pic": ["wide", 19], "use": "keep", "bonus": 3.0, "xp": 380, "about": "Screen, washer and lights that work together. Adds 3 percent."},
	"service": {"shop": "electronics", "name": "Full Electronic Service", "price": 900, "level": 1, "pic": ["wide", 20], "use": "earn", "t": 300.0, "pct": 12, "about": "Dash, battery and sound checked. Earn 12 percent more for 5 minutes."},
	"sound": {"shop": "electronics", "name": "Cabin Sound Upgrade", "price": 5200, "level": 4, "pic": ["wide", 21], "use": "keep", "bonus": 1.5, "xp": 150, "ride": 15, "about": "Passengers love it. Rides pay 15 percent more."},
	"garden": {"shop": "agro", "name": "Balcony Garden Set", "price": 1600, "level": 1, "pic": ["wide", 23], "use": "keep", "bonus": 1.0, "xp": 90, "about": "Pots, soil and herbs that love sea air. Adds 1 percent."},
	"trees": {"shop": "agro", "name": "Plant A City Tree", "price": 650, "level": 1, "pic": ["wide", 22], "use": "earn", "t": 180.0, "pct": 8, "xp": 25, "about": "CT Agro plants a rain tree in your name. Earn 8 percent more for 3 minutes."},
	"paper": {"shop": "publications", "name": "Morning Newspaper", "price": 80, "level": 1, "pic": ["wide", 25], "use": "earn", "t": 180.0, "pct": 6, "about": "Know the city first. Earn 6 percent more for 3 minutes."},
	"books": {"shop": "publications", "name": "Three Book Collection", "price": 2400, "level": 2, "pic": ["wide", 24], "use": "keep", "bonus": 1.0, "xp": 220, "about": "Ocean Tales, Island Gardens and City of Light. A lot of experience in three covers."},
	"robot": {"shop": "xivix", "name": "XIVIX Helper Robot", "price": 38000, "level": 10, "pic": ["wide", 28], "use": "keep", "bonus": 4.0, "xp": 500, "about": "It waters plants, folds shirts and adds 4 percent to everything you earn."},
	"lab": {"shop": "xivix", "name": "Research Day Pass", "price": 1200, "level": 3, "pic": ["wide", 29], "use": "earn", "t": 300.0, "pct": 15, "xp": 60, "about": "Test new route planning AI for a day. Earn 15 percent more for 5 minutes."},
	"campaign": {"shop": "adlab", "name": "City Wide Campaign", "price": 2600, "level": 4, "pic": ["wide", 26], "use": "earn", "t": 480.0, "pct": 20, "xp": 80, "about": "AdLab puts your name on the big screens. Earn 20 percent more for 8 minutes."},
	"brandkit": {"shop": "adlab", "name": "Personal Brand Kit", "price": 7800, "level": 6, "pic": ["wide", 27], "use": "keep", "bonus": 2.0, "xp": 180, "about": "A name people remember. Adds 2 percent."},
}
const STORES := {"electronics": "Every electronic service under one roof", "ewowe": "Smart phones, screens and home electronics", "flaventia": "Real fruit juices and island spices", "agro": "Plants, soil and garden care", "publications": "Books, newspapers and magazines", "xivix": "Research and development in AI, robotics and technology", "codexus": "Software, networks and IT support", "adlab": "Advertising and marketing that stops traffic"}
const BRAND := "Savion"
const SWATCH := ["f2f2ef", "101114", "14213d", "1f5fa8", "17a2b8", "0f7a5a", "7a9a2f", "f2b71c", "e2711d", "b3202a", "8a1f4f", "6a3fa0", "c9a27a", "5c4433", "8c9299"]
const PAINTS := {"c8102e": "Pettah Red", "f4f4f0": "Temple White", "0b0c0f": "Night Black", "0a2a6b": "Codexus Navy", "00b8d4": "Lagoon Cyan", "9aa3ab": "Harbour Silver", "3c4248": "Monsoon Grey", "0e5e4a": "Tea Green", "f2a900": "Sunset Gold", "e2571e": "King Coconut", "6b2d73": "Mangosteen", "c7b08a": "Cinnamon Sand", "2f6fd0": "Ocean Blue", "7d1128": "Rambutan"}
const FINISH := {"0": ["Metallic", 0], "1": ["Solid Gloss", 400], "2": ["Matte", 1500], "3": ["Pearl", 3000]}
const RIMS := {"9ea3aa": ["Silver", 0], "151619": ["Gloss Black", 800], "b08a3e": ["Bronze", 1400], "f0f0f0": ["White", 900], "00b8d4": ["Cyan", 1800]}
const PAINT_PRICE := 600

## "m" men, "w" women, "" made in both cuts
static func fits(id: String, sex: String) -> bool: var f: String = CLOTHES.get(id, {}).get("fit", ""); return f == "" or f == ("m" if sex == "male" else "w")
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
