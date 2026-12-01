extends RefCounted
## =====================================================================
##  game_data.gd  —  ALL game content lives here (data-driven design)
## =====================================================================
##  Students: to add a new card or enemy you only edit this file.
##  main.gd reads these dictionaries and never hard-codes card logic
##  for a specific card – it only understands generic "effects".
##
##  CARD FORMAT
##    "card_id": {
##        "name":  shown on the card
##        "cost":  energy needed to play
##        "type":  "attack" | "skill" | "power"  (only changes the colour)
##        "desc":  text on the card ({str} is replaced by Strength bonus)
##        "effects": Array of effect dictionaries, applied in order:
##            {"type":"damage",     "amount":6, "hits":1}  -> selected enemy
##            {"type":"damage_all", "amount":4}            -> every enemy
##            {"type":"block",      "amount":5}            -> gain Block
##            {"type":"heal",       "amount":6}            -> restore HP
##            {"type":"strength",   "amount":2}            -> +damage per hit
##            {"type":"draw",       "amount":2}            -> draw cards
##            {"type":"energy",     "amount":1}            -> gain energy
##        "exhaust": true  (optional) -> removed for the rest of the battle
##    }
## =====================================================================

const CARDS := {
	# ---------- starter cards ----------
	"strike": {
		"name": "Strike", "cost": 1, "type": "attack",
		"desc": "Deal 6 damage.",
		"effects": [{"type": "damage", "amount": 6, "hits": 1}],
	},
	"defend": {
		"name": "Defend", "cost": 1, "type": "skill",
		"desc": "Gain 5 Block.",
		"effects": [{"type": "block", "amount": 5}],
	},
	"bandage": {
		"name": "Bandage", "cost": 1, "type": "skill",
		"desc": "Heal 6 HP.\nExhaust.",
		"effects": [{"type": "heal", "amount": 6}],
		"exhaust": true,
	},
	"war_cry": {
		"name": "War Cry", "cost": 1, "type": "power",
		"desc": "Gain 2 Strength\n(+2 dmg per hit).",
		"effects": [{"type": "strength", "amount": 2}],
	},
	"flurry": {
		"name": "Flurry", "cost": 1, "type": "attack",
		"desc": "Deal 3 damage\n3 times.",
		"effects": [{"type": "damage", "amount": 3, "hits": 3}],
	},
	"insight": {
		"name": "Insight", "cost": 0, "type": "skill",
		"desc": "Draw 2 cards.",
		"effects": [{"type": "draw", "amount": 2}],
	},
	# ---------- reward-only cards ----------
	"heavy_blow": {
		"name": "Heavy Blow", "cost": 2, "type": "attack",
		"desc": "Deal 14 damage.",
		"effects": [{"type": "damage", "amount": 14, "hits": 1}],
	},
	"shield_bash": {
		"name": "Shield Bash", "cost": 1, "type": "attack",
		"desc": "Deal 5 damage.\nGain 4 Block.",
		"effects": [{"type": "damage", "amount": 5, "hits": 1}, {"type": "block", "amount": 4}],
	},
	"whirlwind": {
		"name": "Whirlwind", "cost": 2, "type": "attack",
		"desc": "Deal 7 damage\nto ALL enemies.",
		"effects": [{"type": "damage_all", "amount": 7}],
	},
	"iron_wall": {
		"name": "Iron Wall", "cost": 2, "type": "skill",
		"desc": "Gain 12 Block.",
		"effects": [{"type": "block", "amount": 12}],
	},
	"adrenaline": {
		"name": "Adrenaline", "cost": 0, "type": "skill",
		"desc": "Gain 1 Energy.\nDraw 1. Exhaust.",
		"effects": [{"type": "energy", "amount": 1}, {"type": "draw", "amount": 1}],
		"exhaust": true,
	},
	"second_wind": {
		"name": "Second Wind", "cost": 1, "type": "skill",
		"desc": "Heal 4 HP.\nGain 4 Block.",
		"effects": [{"type": "heal", "amount": 4}, {"type": "block", "amount": 4}],
	},
	"berserk": {
		"name": "Berserk", "cost": 2, "type": "power",
		"desc": "Gain 4 Strength.",
		"effects": [{"type": "strength", "amount": 4}],
	},
	"twin_strike": {
		"name": "Twin Strike", "cost": 1, "type": "attack",
		"desc": "Deal 5 damage\ntwice.",
		"effects": [{"type": "damage", "amount": 5, "hits": 2}],
	},
}

## Deck the player starts every run with (card ids, duplicates allowed).
const STARTER_DECK := [
	"strike", "strike", "strike", "strike",
	"defend", "defend", "defend",
	"flurry", "bandage", "war_cry", "insight",
]

## Cards that can appear as a reward after winning a battle.
const REWARD_POOL := [
	"heavy_blow", "shield_bash", "whirlwind", "iron_wall", "adrenaline",
	"second_wind", "berserk", "twin_strike", "flurry", "insight", "war_cry",
]

## ---------------------------------------------------------------------
##  ENEMIES
##  "pattern" is a list of intents the enemy cycles through, in order.
##  The NEXT intent is always shown above the enemy (telegraphing),
##  so the player can plan Block vs. Attack.
##    {"type":"attack", "amount":7, "hits":1}
##    {"type":"block",  "amount":6}
##    {"type":"buff",   "amount":2}   -> enemy gains Strength
## ---------------------------------------------------------------------
const ENEMIES := {
	"slime": {
		"name": "Green Slime", "hp": 26, "color": Color(0.30, 0.75, 0.35),
		"pattern": [
			{"type": "attack", "amount": 6, "hits": 1},
			{"type": "block", "amount": 5},
			{"type": "attack", "amount": 8, "hits": 1},
		],
	},
	"goblin": {
		"name": "Goblin Rogue", "hp": 22, "color": Color(0.80, 0.55, 0.20),
		"pattern": [
			{"type": "attack", "amount": 3, "hits": 2},
			{"type": "buff", "amount": 2},
			{"type": "attack", "amount": 4, "hits": 2},
		],
	},
	"bat": {
		"name": "Cave Bat", "hp": 14, "color": Color(0.55, 0.40, 0.75),
		"pattern": [
			{"type": "attack", "amount": 4, "hits": 1},
			{"type": "attack", "amount": 2, "hits": 3},
		],
	},
	"orc_boss": {
		"name": "Orc Warlord", "hp": 80, "color": Color(0.75, 0.22, 0.22),
		"pattern": [
			{"type": "buff", "amount": 3},
			{"type": "attack", "amount": 12, "hits": 1},
			{"type": "block", "amount": 10},
			{"type": "attack", "amount": 4, "hits": 3},
		],
	},
}

## The run: one entry per battle, each a list of enemy ids.
const ENCOUNTERS := [
	["slime"],
	["goblin", "bat"],
	["orc_boss"],
]
