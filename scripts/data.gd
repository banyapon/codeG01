extends RefCounted
## =====================================================================
##  data.gd — ALL game content for Dragon Warrior II : Betrayal (codeG01)
##  Levels, bosses (and their attack patterns), weapons, powers, story.
##  Edit numbers here to rebalance; game.gd only reads this data.
## =====================================================================

const WEAPONS := [
	{"id": "bone",    "name": "Bone Shards",   "th": "เศษกระดูก",   "color": Color(0.95, 0.9, 0.75), "rate": 0.12, "dmg": 6.0},
	{"id": "frost",   "name": "Frost Lance",   "th": "หอกน้ำแข็ง",   "color": Color(0.55, 0.85, 1.0), "rate": 0.22, "dmg": 15.0},
	{"id": "flame",   "name": "Hellfire",      "th": "เพลิงนรก",     "color": Color(1.0, 0.5, 0.15), "rate": 0.045, "dmg": 3.0},
	{"id": "wisp",    "name": "Soul Wisps",    "th": "ดวงวิญญาณ",    "color": Color(0.5, 1.0, 0.85), "rate": 0.2, "dmg": 6.0},
	{"id": "thunder", "name": "Thunder Chain", "th": "สายฟ้าโซ่",    "color": Color(0.75, 0.7, 1.0), "rate": 0.3, "dmg": 13.0},
]

## 4 powers (keys Z X C V or the on-screen buttons). dur = seconds active, cd = cooldown.
const POWERS := [
	{"id": "aegis", "name": "AEGIS", "th": "โล่", "key": "Z", "dur": 5.0, "cd": 18.0, "color": Color(0.4, 0.7, 1.0)},
	{"id": "rift",  "name": "RIFT",  "th": "หยุดเวลา", "key": "X", "dur": 6.0, "cd": 24.0, "color": Color(0.7, 0.5, 1.0)},
	{"id": "roar",  "name": "ROAR",  "th": "คำราม", "key": "C", "dur": 0.0, "cd": 30.0, "color": Color(1.0, 0.85, 0.3)},
	{"id": "rage",  "name": "RAGE",  "th": "คลั่ง", "key": "V", "dur": 7.0, "cd": 26.0, "color": Color(1.0, 0.25, 0.25)},
]

## Minion types. sprite = 8-frame strip in game/sprites.
const ENEMIES := {
	"wasp":     {"sprite": "enemy_wasp8",     "hp": 18.0, "r": 34.0, "scale": 0.62, "score": 100},
	"skullbat": {"sprite": "enemy_skullbat8", "hp": 10.0, "r": 28.0, "scale": 0.7,  "score": 80},
	"eye":      {"sprite": "enemy_eye8",      "hp": 70.0, "r": 48.0, "scale": 0.7,  "score": 300},
	"leech":    {"sprite": "enemy_leech8",    "hp": 32.0, "r": 38.0, "scale": 0.7,  "score": 160},
}

## Bosses. phases: list of pattern lists; a new phase starts at each hp threshold.
const BOSSES := [
	{"name": "The Flayed Herald", "th": "ผู้ประกาศไร้หนัง", "hp": 1400.0, "color": Color(1.0, 0.3, 0.3),
		"phases": [["aimed_fan", "ring"], ["spiral", "aimed_fan", "ring"]], "thresholds": [0.5]},
	{"name": "Mother of Ribs", "th": "มารดาแห่งซี่โครง", "hp": 1800.0, "color": Color(1.0, 0.85, 0.4),
		"phases": [["wall_gap", "summon"], ["rain", "wall_gap", "summon"]], "thresholds": [0.5]},
	{"name": "The Weeping Eye", "th": "ดวงตาร่ำไห้", "hp": 2200.0, "color": Color(1.0, 0.2, 0.25),
		"phases": [["laser_sweep", "ring"], ["cross_lasers", "aimed_fan"]], "thresholds": [0.5]},
	{"name": "Saint of Maggots", "th": "นักบุญหนอนเน่า", "hp": 2600.0, "color": Color(0.85, 1.0, 0.5),
		"phases": [["homing_swarm", "summon"], ["flower", "homing_swarm"]], "thresholds": [0.5]},
	{"name": "The Iron Choir", "th": "คณะประสานเสียงเหล็ก", "hp": 3000.0, "color": Color(1.0, 0.4, 0.2),
		"phases": [["double_spiral", "wall_gap"], ["flower", "ring", "double_spiral"]], "thresholds": [0.5]},
	{"name": "Butcher Seraph", "th": "เทวทูตเพชฌฆาต", "hp": 3400.0, "color": Color(0.9, 0.1, 0.1),
		"phases": [["charge", "aimed_fan"], ["charge", "blood_burst", "rain"]], "thresholds": [0.5]},
	{"name": "The Hollow King", "th": "ราชันกลวง", "hp": 3800.0, "color": Color(0.75, 0.45, 1.0),
		"phases": [["summon", "laser_sweep"], ["spiral", "homing_swarm", "laser_sweep"]], "thresholds": [0.5]},
	{"name": "Leviathan of Sinew", "th": "เลวีอาธานเส้นเอ็น", "hp": 4200.0, "color": Color(1.0, 0.45, 0.45),
		"phases": [["wall_gap", "homing_swarm"], ["charge", "double_spiral"]], "thresholds": [0.5]},
	{"name": "Cardinal Rot", "th": "พระคาร์ดินัลเน่า", "hp": 4800.0, "color": Color(0.7, 1.0, 0.3),
		"phases": [["flower", "rain", "ring"], ["cross_lasers", "blood_burst", "homing_swarm"]], "thresholds": [0.5]},
	{"name": "The Throne That Bleeds", "th": "บัลลังก์โลหิต", "hp": 6500.0, "color": Color(1.0, 0.1, 0.15),
		"phases": [["aimed_fan", "wall_gap", "spiral"], ["cross_lasers", "homing_swarm", "blood_burst"],
			["double_spiral", "rain", "laser_sweep", "summon", "flower"]], "thresholds": [0.66, 0.33]},
]

## 10 levels. far = far background texture, tint = colour applied to the other layers.
## mix = spawn weights for minions, duration = seconds of waves before the boss.
const LEVELS := [
	{"name": "The Flayed Sky",     "th": "ฟ้าไร้หนัง",        "far": "bg_far",      "tint": Color(1, 1, 1),        "duration": 45.0, "rate": 1.6, "mix": {"wasp": 3, "skullbat": 2}},
	{"name": "Ossuary Drift",      "th": "สุสานล่องลอย",      "far": "bg_far",      "tint": Color(0.9, 0.85, 1.0), "duration": 50.0, "rate": 1.5, "mix": {"wasp": 3, "skullbat": 3, "leech": 1}},
	{"name": "Sea of Eyes",        "th": "ทะเลดวงตา",         "far": "far_flesh",   "tint": Color(1.0, 0.8, 0.8),  "duration": 52.0, "rate": 1.45, "mix": {"wasp": 2, "eye": 2, "skullbat": 2}},
	{"name": "Maggot Choir",       "th": "คณะหนอน",           "far": "far_flesh",   "tint": Color(0.85, 1.0, 0.75), "duration": 55.0, "rate": 1.4, "mix": {"leech": 3, "skullbat": 2, "eye": 1}},
	{"name": "Frozen Requiem",     "th": "บทสวดเยือกแข็ง",    "far": "far_frost",   "tint": Color(0.75, 0.9, 1.1), "duration": 55.0, "rate": 1.35, "mix": {"wasp": 2, "eye": 2, "leech": 2}},
	{"name": "Abattoir Stars",     "th": "ดาวโรงเชือด",       "far": "far_inferno", "tint": Color(1.1, 0.75, 0.6), "duration": 58.0, "rate": 1.3, "mix": {"skullbat": 4, "leech": 2, "wasp": 2}},
	{"name": "The Hollow Court",   "th": "ราชสำนักกลวง",      "far": "far_frost",   "tint": Color(0.85, 0.7, 1.1), "duration": 60.0, "rate": 1.25, "mix": {"eye": 2, "wasp": 3, "skullbat": 2}},
	{"name": "Sinew Abyss",        "th": "ห้วงเส้นเอ็น",       "far": "bg_far",      "tint": Color(1.1, 0.6, 0.6),  "duration": 60.0, "rate": 1.2, "mix": {"leech": 3, "eye": 2, "skullbat": 3}},
	{"name": "Plague Cathedral",   "th": "มหาวิหารโรคระบาด",   "far": "far_flesh",   "tint": Color(0.8, 1.05, 0.6), "duration": 62.0, "rate": 1.15, "mix": {"wasp": 3, "eye": 3, "leech": 2}},
	{"name": "The Bleeding Throne", "th": "บัลลังก์โลหิต",      "far": "far_inferno", "tint": Color(1.2, 0.5, 0.5),  "duration": 65.0, "rate": 1.1, "mix": {"wasp": 3, "eye": 3, "leech": 3, "skullbat": 3}},
]

## ---------------------------------------------------------------------
##  STORY — each cutscene is a list of panels: [image, english, thai]
##  "before" = shown before that level index starts (0-based); "ending" after level 10.
## ---------------------------------------------------------------------
const CUTSCENES := {
	"before_0": [
		["cut01", "They called me traitor. Regent Malgrave burned the mark into my flesh before the whole court.",
			"พวกเขาเรียกข้าว่ากบฏ ผู้สำเร็จราชการมัลเกรฟประทับตรานั้นลงบนเนื้อข้า ต่อหน้าราชสำนักทั้งปวง"],
		["cut01", "He swore I opened the Bone Gates. That I loosed the Ten Abominations upon the realm.",
			"เขาสาบานว่าข้าเปิดประตูกระดูก ปลดปล่อยสิบอสุรกายสู่แผ่นดิน"],
		["cut02", "Azhrath came for me through the glass. Chains break easily. Lies do not — not until I cut them out.",
			"อัซราธบินทะลุกระจกมารับข้า โซ่ขาดได้ง่ายดาย แต่คำโกหกไม่ขาด จนกว่าข้าจะเฉือนมันออกมาเอง"],
		["cut02", "Ten Abominations. Ten heads. I am Varek Ashborne, and I will carry every one of them home — with my name.",
			"สิบอสุรกาย สิบหัว ข้าคือวาเร็ก แอชบอร์น ข้าจะนำทุกหัวกลับบ้าน พร้อมชื่อเสียงของข้า"],
	],
	"before_1": [
		["cut03", "In the Herald's nest, among the bones, something still breathed. A hatchling — blue as Azhrath.",
			"ในรังของผู้ประกาศ ท่ามกลางกองกระดูก ยังมีบางสิ่งหายใจอยู่ ลูกมังกรสีน้ำเงินเหมือนอัซราธ"],
		["cut03", "I named him Sliver. He bites. He stays. Now we are three.",
			"ข้าตั้งชื่อมันว่าสลิเวอร์ มันกัด และมันอยู่ เราจึงเป็นสาม"],
	],
	"before_3": [
		["cut04", "Three Abominations fallen. The villagers watch from the ruins. They still throw stones. Let them.",
			"สามอสุรกายล้มลงแล้ว ชาวบ้านเฝ้ามองจากซากปรักหักพัง พวกเขายังขว้างหินใส่ข้า ปล่อยพวกเขาไป"],
	],
	"before_6": [
		["cut05", "Inside the Butcher's ribs I found it: the Regent's crest. The Abominations were never mine. They were HIS.",
			"ในซี่โครงของเพชฌฆาต ข้าพบตราของผู้สำเร็จราชการ อสุรกายพวกนี้ไม่เคยเป็นของข้า แต่เป็นของ 'เขา'"],
		["cut05", "Malgrave never feared the monsters. He fed them.",
			"มัลเกรฟไม่เคยกลัวปีศาจ เขาเลี้ยงมันไว้เอง"],
	],
	"before_9": [
		["cut06", "The Throne That Bleeds. Malgrave sits where the Queen once sat, and the throne drinks the realm dry.",
			"บัลลังก์โลหิต มัลเกรฟนั่งอยู่ ณ ที่ที่ราชินีเคยประทับ และบัลลังก์ดื่มกินแผ่นดินจนแห้งเหือด"],
		["cut06", "No more lies. Only blood.", "ไม่มีคำโกหกอีกแล้ว มีเพียงเลือด"],
	],
	"ending": [
		["cut07", "The throne fell. The crown shattered. Those who threw stones now raise their fists — for me.",
			"บัลลังก์ล่มสลาย มงกุฎแตกกระจาย ผู้ที่เคยขว้างหิน บัดนี้ชูกำปั้นเพื่อข้า"],
		["cut07", "Traitor no more. The brand on my shoulder is only a scar now.",
			"ไม่ใช่กบฏอีกต่อไป ตราบนบ่าของข้า บัดนี้เป็นเพียงแผลเป็น"],
		["cut08", "Varek Ashborne, Dragon Knight of the Blue. Name restored. The sky is ours.",
			"วาเร็ก แอชบอร์น อัศวินมังกรสีน้ำเงิน ชื่อเสียงกลับคืนมาแล้ว ท้องฟ้าเป็นของเรา"],
	],
}
