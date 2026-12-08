class_name Bestiary
extends RefCounted
## The bugs a co-op mode sends against the players, one entry a kind: which class it is
## (CharacterSkin), what it fights with, what sets it apart (BotBrain.ability), and when it
## turns up: from which wave of Hold Out and how many, and on which days or nights of Burrow.
## Hornets (a flock, HordeDirector) and husks (any bug the fungus took) are the modes' own;
## everything else that walks or flies at the squad comes from here, so a new enemy is a new
## entry and both modes get it.
##
## An entry:
##   "name", "plural": for the announcements; "hint": what a player should know, in a few words.
##   "character": its class. "skin": a skin scene instead of the class's bot skin.
##   "armed": true keeps the class's gun (CharacterSkin.bot_weapon_for); otherwise "weapon" is
##       its bite (BotBrain.weapon, melee) and its hands are empty.
##   "ability": BotBrain.ability. "flies" and "fly_height": it flies there.
##   "health": instead of the class's. "speed": a share of the class's pace.
##   "detection": how far off it notices a bug.
##   "wave": Hold Out's schedule; "burrow": Burrow's, with "when" (&"day" or &"night") and
##       "role": &"raid" (sets out from afar for the burrow), &"lurk" (sits among the food and
##       strikes at what comes within "lurk_detection") or &"escort" (keeps by the others).
## A schedule gives how many come at a step (a wave, a day): none before "from", "base" at it,
## "per" more each step after (fractions add up: 0.5 is one more every other step), "max" at most.

## Every one of these bugs is in this group, and in one named after its kind (group_of).
const GROUP: StringName = &"bestiary"

const KINDS: Dictionary = {
	&"cockroach":
	{
		"name": "Cockroach",
		"plural": "Cockroaches",
		"hint": "mend when left alone",
		"character": LoadingScreen.PlayerCharacter.COCKROACH,
		"weapon": {"melee": true, "damage": 5.0, "cooldown": 0.7, "range": 2.2},
		"ability": {"regen_per_second": 14.0, "regen_delay": 2.5, "flee_seconds": 1.4},
		"health": 55.0,
		"detection": 90.0,
		"wave": {"from": 1, "base": 2, "per": 1.0, "max": 6},
		"burrow": {"when": &"night", "role": &"raid", "from": 1, "base": 2, "per": 0.5, "max": 5},
	},
	&"spider":
	{
		"name": "Trapdoor Spider",
		"plural": "Trapdoor spiders",
		"hint": "their web slows you",
		"character": LoadingScreen.PlayerCharacter.TRAPDOOR_SPIDER,
		"weapon": {"melee": true, "damage": 16.0, "cooldown": 1.4, "range": 2.5},
		"ability": {"web_range": 16.0, "web_share": 0.45, "web_seconds": 3.5, "web_cooldown": 7.0},
		"detection": 90.0,
		"wave": {"from": 2, "base": 1, "per": 0.5, "max": 4},
	},
	&"black_ant":
	{
		"name": "Black Ant",
		"plural": "Black ants",
		"hint": "armed",
		"character": LoadingScreen.PlayerCharacter.ANT_WARRIOR,
		"skin": CharacterSkin.BLACK_ANT_BOT_SCENE_PATH,
		"armed": true,
		"detection": 120.0,
		"wave": {"from": 3, "base": 2, "per": 0.5, "max": 6},
	},
	&"centipede":
	{
		"name": "Centipede",
		"plural": "Centipedes",
		"hint": "fast, and their bite is venom",
		"character": LoadingScreen.PlayerCharacter.CENTIPEDE,
		"weapon":
		{
			"melee": true,
			"damage": 8.0,
			"cooldown": 1.0,
			"range": 2.4,
			"venom_per_second": 4.0,
			"venom_seconds": 5.0,
		},
		"detection": 90.0,
		"wave": {"from": 3, "base": 1, "per": 0.5, "max": 5},
		"burrow": {"when": &"night", "role": &"raid", "from": 2, "base": 1, "per": 0.5, "max": 4},
	},
	&"moth":
	{
		"name": "Moth",
		"plural": "Moths",
		"hint": "drawn to a lit torch; their dust chokes",
		"character": LoadingScreen.PlayerCharacter.MOTH,
		"weapon": {"melee": true, "damage": 3.0, "cooldown": 1.2, "range": 3.6},
		"ability": {"dust_per_second": 4.0, "dust_radius": 4.0, "light_drawn": true},
		"flies": true,
		"fly_height": 2.0,
		"speed": 0.8,
		"detection": 90.0,
		"wave": {"from": 3, "base": 1, "per": 0.5, "max": 4},
		"burrow": {"when": &"night", "role": &"raid", "from": 1, "base": 1, "per": 0.5, "max": 3},
	},
	&"mantis":
	{
		"name": "Praying Mantis",
		"plural": "Mantises",
		"hint": "they leap",
		"character": LoadingScreen.PlayerCharacter.MANTIS,
		"weapon": {"melee": true, "damage": 14.0, "cooldown": 1.3, "range": 2.6},
		"ability":
		{
			"lunge_range": 11.0,
			"lunge_min": 4.0,
			"lunge_speed": 12.0,
			"lunge_hop": 4.2,
			"lunge_cooldown": 5.0,
			"pounce_scale": 2.0,
		},
		"detection": 90.0,
		"wave": {"from": 4, "base": 1, "per": 0.5, "max": 3},
		"burrow":
		{
			"when": &"day",
			"role": &"lurk",
			"lurk_detection": 11.0,
			"from": 2,
			"base": 1,
			"per": 0.34,
			"max": 3,
		},
	},
	&"butterfly":
	{
		"name": "Butterfly",
		"plural": "Butterflies",
		"hint": "they mend the others: shoot them first",
		"character": LoadingScreen.PlayerCharacter.BUTTERFLY,
		"weapon": {},
		"ability": {"mend_per_second": 10.0, "mend_radius": 7.0, "escort": true},
		"flies": true,
		"fly_height": 4.0,
		"speed": 0.75,
		"detection": 30.0,
		"wave": {"from": 4, "base": 1, "per": 0.34, "max": 2},
		"burrow": {"when": &"day", "role": &"escort", "from": 3, "base": 1, "per": 0.25, "max": 2},
	},
	&"beetle":
	{
		"name": "Rhinoceros Beetle",
		"plural": "Beetles",
		"hint": "armored; they charge and ram",
		"character": LoadingScreen.PlayerCharacter.BEETLE,
		"weapon": {"melee": true, "damage": 16.0, "cooldown": 1.6, "range": 2.8, "knockback": 9.0},
		"ability":
		{"charge_range": 14.0, "charge_seconds": 2.5, "charge_cooldown": 7.0, "pounce_scale": 1.75},
		"detection": 90.0,
		"wave": {"from": 5, "base": 1, "per": 0.5, "max": 3},
		"burrow": {"when": &"night", "role": &"raid", "from": 4, "base": 1, "per": 0.34, "max": 2},
	},
	&"termite":
	{
		"name": "Termite Soldier",
		"plural": "Termite soldiers",
		"hint": "armed with grenades",
		"character": LoadingScreen.PlayerCharacter.TERMITE_SOLDIER,
		"armed": true,
		"detection": 120.0,
		"wave": {"from": 5, "base": 1, "per": 0.5, "max": 3},
	},
	&"wasp":
	{
		"name": "Wasp",
		"plural": "Wasps",
		"hint": "armed, and they fly",
		"character": LoadingScreen.PlayerCharacter.WASP,
		"armed": true,
		"flies": true,
		"fly_height": 5.0,
		"detection": 120.0,
		"wave": {"from": 6, "base": 1, "per": 0.5, "max": 3},
	},
}


static func group_of(kind: StringName) -> StringName:
	return StringName("bestiary_" + String(kind))


static func display_name(kind: StringName, count: int = 1) -> String:
	var entry: Dictionary = KINDS.get(kind, {})
	return str(entry.get("name" if count == 1 else "plural", kind))


## How many come at a step of a schedule (see the top of the file).
static func count_at(schedule: Dictionary, step: int) -> int:
	var from: int = int(schedule.get("from", 1))
	if schedule.is_empty() or step < from:
		return 0
	var grown: float = (
		float(schedule.get("base", 1)) + float(schedule.get("per", 0.0)) * (step - from)
	)
	return mini(floori(grown + 0.001), int(schedule.get("max", 99)))


## Hold Out: kind -> how many on a wave (only the kinds that come).
static func wave_counts(wave: int) -> Dictionary:
	var counts: Dictionary = {}
	for kind: StringName in KINDS:
		var count: int = count_at(KINDS[kind].get("wave", {}), wave)
		if count > 0:
			counts[kind] = count
	return counts


## The kinds whose first wave this is.
static func new_on_wave(wave: int) -> Array[StringName]:
	var kinds: Array[StringName] = []
	for kind: StringName in KINDS:
		var schedule: Dictionary = KINDS[kind].get("wave", {})
		if not schedule.is_empty() and int(schedule.get("from", 1)) == wave:
			kinds.append(kind)
	return kinds


## Burrow: kind -> how many on a day (1 = the first) or its night, each scaled by `scale`.
static func burrow_counts(day: int, night: bool, scale: float = 1.0) -> Dictionary:
	var counts: Dictionary = {}
	for kind: StringName in KINDS:
		var schedule: Dictionary = KINDS[kind].get("burrow", {})
		if schedule.is_empty() or (schedule.get("when", &"night") == &"night") != night:
			continue
		var count: int = roundi(count_at(schedule, day) * scale)
		if count > 0:
			counts[kind] = count
	return counts


## "Centipedes (fast, and their bite is venom)" for each kind, joined for an announcement.
static func describe(kinds: Array[StringName]) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for kind: StringName in kinds:
		var hint: String = str(KINDS[kind].get("hint", ""))
		parts.append(display_name(kind, 2) + (" (%s)" % hint if not hint.is_empty() else ""))
	return ", ".join(parts)


## A bug of a kind on a team at a spot, armed and briefed (null when the map cannot spawn one).
static func spawn(mode: GameMode, kind: StringName, team: int, spot: Vector3) -> Fighter:
	var entry: Dictionary = KINDS[kind]
	var fighter: Fighter = mode.spawn_bot(
		entry["character"], team, spot, str(entry.get("skin", ""))
	)
	if fighter == null:
		return null
	arm(fighter, kind)
	return fighter


## Makes a spawned bot a bug of a kind: its bite or gun, its ability, its wings, health and
## pace. Once per body (the pace is a share of what the body had).
static func arm(fighter: Fighter, kind: StringName) -> void:
	var entry: Dictionary = KINDS[kind]
	var brain: BotBrain = fighter.brain
	brain.target_group = FighterRegistry.FIGHTER_GROUP
	brain.detection_range = float(entry.get("detection", 90.0))
	if not bool(entry.get("armed", false)):
		brain.weapon = (entry.get("weapon", {}) as Dictionary).duplicate()
		fighter.body.apply_hand_item(PlayerItems.Item.NONE)
	brain.ability = (entry.get("ability", {}) as Dictionary).duplicate()
	brain.flies = bool(entry.get("flies", false))
	brain.fly_height = float(entry.get("fly_height", brain.fly_height))
	if entry.has("health"):
		fighter.health.max_health = float(entry["health"])
		fighter.health.health = fighter.health.max_health
	if entry.has("speed"):
		fighter.body.scale_speed(float(entry["speed"]))
	fighter.body.add_to_group(GROUP)
	fighter.body.add_to_group(group_of(kind))
