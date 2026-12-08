class_name CharacterSkin
extends Node3D
## Interface shared by every playable character skin (ant, and future bugs).
## Players, the shooter and the HUD talk to whichever skin is the first child of VisualRoot.
## Methods here are safe defaults; skins override what they support.

signal torch_equipped_changed(equipped: bool)
signal pickaxe_equipped_changed(equipped: bool)

const DEFAULT_SKIN_SCENE_PATH: String = "res://character/ant/skins/soldier_ant.tscn"
## Bot skin for the Black colony in Ants vs Ants (the player's Red colony uses the soldier ant).
const BLACK_ANT_BOT_SCENE_PATH: String = "res://character/ant/skins/little_black_ant_bot.tscn"
## Per class: skin scene, display name, role, description, and stats. max_health replaces the
## player's Damageable health; speed and jump multiply the controller's speed, run_speed and
## jump_velocity; can_fly lets the class take off by jumping in mid-air; armor is the share of
## every hit the class takes (a beetle's shell). Models are built by
## tools/blender/create_bugs.py. Add an entry per new class. What a class does as an enemy
## (its bite, its ability, when it turns up) is in Bestiary.
const CHARACTERS: Dictionary = {
	LoadingScreen.PlayerCharacter.ANT_WARRIOR:
	{
		"scene": "res://character/ant/skins/soldier_ant.tscn",
		"bot_scene": "res://character/ant/skins/soldier_ant_bot.tscn",
		"weapon": PlayerItems.Item.WEAPON_AK,
		"bot_weapon": {"damage": 7.0, "cooldown": 0.28, "range": 45.0, "spread_degrees": 3.5},
		"name": "Ant Warrior",
		"role": "Assault / All-Rounder",
		"description":
		(
			"High stamina, balanced armor and rapid ground speed. "
			+ "Formidable mandibles for close quarters and acid-artillery for range."
		),
		"max_health": 110.0,
		"speed": 1.15,
		"jump": 1.0,
	},
	LoadingScreen.PlayerCharacter.TERMITE_SOLDIER:
	{
		"scene": "res://character/termite/skins/dampwood_termite.tscn",
		"bot_scene": "res://character/termite/skins/dampwood_termite_bot.tscn",
		"weapon": PlayerItems.Item.WEAPON_GRENADE_LAUNCHER,
		"bot_weapon": {"damage": 20.0, "cooldown": 1.1, "range": 28.0, "spread_degrees": 4.0},
		"name": "Termite Soldier",
		"role": "Heavy Juggernaut",
		"description":
		(
			"Tank class. Slow but heavily armored. "
			+ "Close-range chemical sprays and a defensive pheromone shield to protect the squad."
		),
		"max_health": 170.0,
		"speed": 0.75,
		"jump": 0.8,
	},
	LoadingScreen.PlayerCharacter.WASP:
	{
		"scene": "res://character/wasp/skins/yellowjacket_wasp.tscn",
		"bot_scene": "res://character/wasp/skins/yellowjacket_wasp_bot.tscn",
		"weapon": PlayerItems.Item.WEAPON_PISTOL,
		"bot_weapon": {"damage": 10.0, "cooldown": 0.3, "range": 30.0, "spread_degrees": 4.0},
		"name": "Wasp",
		"role": "Airborne Skirmisher",
		"description":
		(
			"High mobility and rapid-fire stingers for hit-and-run attacks. "
			+ "Fragile armor, but incredibly hard to hit in mid-air."
		),
		"max_health": 70.0,
		"speed": 1.25,
		"jump": 1.1,
		"can_fly": true,
	},
	LoadingScreen.PlayerCharacter.TRAPDOOR_SPIDER:
	{
		"scene": "res://character/spider/skins/trapdoor_spider.tscn",
		"bot_scene": "res://character/spider/skins/trapdoor_spider_bot.tscn",
		"weapon": PlayerItems.Item.WEAPON_SNIPER,
		"bot_weapon": {"damage": 18.0, "cooldown": 1.5, "range": 90.0, "spread_degrees": 1.2},
		"name": "Trapdoor Spider",
		"role": "Stealth Sniper",
		"description":
		(
			"Camouflages into terrain and foliage, sets web traps to anchor enemies, "
			+ "then strikes with high-damage venom shots."
		),
		"max_health": 90.0,
		"speed": 1.0,
		"jump": 1.25,
	},
	LoadingScreen.PlayerCharacter.BEETLE:
	{
		"scene": "res://character/beetle/skins/rhinoceros_beetle.tscn",
		"bot_scene": "res://character/beetle/skins/rhinoceros_beetle_bot.tscn",
		"weapon": PlayerItems.Item.WEAPON_ROCKET_LAUNCHER,
		"bot_weapon": {"damage": 30.0, "cooldown": 2.4, "range": 35.0, "spread_degrees": 3.0},
		"name": "Rhinoceros Beetle",
		"role": "Armored Bruiser",
		"description":
		(
			"The slowest bug and the hardest to put down: its shell turns a third of every "
			+ "hit. As an enemy it lowers its horn and charges, and what it rams goes flying."
		),
		"max_health": 190.0,
		"speed": 0.8,
		"jump": 0.8,
		"armor": 0.65,
	},
	LoadingScreen.PlayerCharacter.MANTIS:
	{
		"scene": "res://character/mantis/skins/praying_mantis.tscn",
		"bot_scene": "res://character/mantis/skins/praying_mantis_bot.tscn",
		"weapon": PlayerItems.Item.WEAPON_AK,
		"bot_weapon": {"damage": 7.0, "cooldown": 0.3, "range": 40.0, "spread_degrees": 3.0},
		"name": "Praying Mantis",
		"role": "Ambush Duelist",
		"description":
		(
			"Long legs and the highest jump of any bug. As an enemy it waits dead still, "
			+ "then leaps ten metres onto its prey and strikes hard on landing."
		),
		"max_health": 95.0,
		"speed": 1.1,
		"jump": 1.5,
	},
	LoadingScreen.PlayerCharacter.CENTIPEDE:
	{
		"scene": "res://character/centipede/skins/giant_centipede.tscn",
		"bot_scene": "res://character/centipede/skins/giant_centipede_bot.tscn",
		"weapon": PlayerItems.Item.WEAPON_PISTOL,
		"bot_weapon": {"damage": 10.0, "cooldown": 0.32, "range": 28.0, "spread_degrees": 4.0},
		"name": "Centipede",
		"role": "Venomous Runner",
		"description":
		(
			"The fastest thing on the ground. As an enemy it runs its prey down, and its "
			+ "bite leaves venom that keeps hurting after it has let go."
		),
		"max_health": 85.0,
		"speed": 1.35,
		"jump": 0.9,
	},
	LoadingScreen.PlayerCharacter.COCKROACH:
	{
		"scene": "res://character/cockroach/skins/american_cockroach.tscn",
		"bot_scene": "res://character/cockroach/skins/american_cockroach_bot.tscn",
		"weapon": PlayerItems.Item.WEAPON_PISTOL,
		"bot_weapon": {"damage": 10.0, "cooldown": 0.3, "range": 26.0, "spread_degrees": 4.5},
		"name": "Cockroach",
		"role": "Scavenger / Survivor",
		"description":
		(
			"Quick, flat and stubborn. As an enemy it comes in numbers, scuttles off when "
			+ "it is hurt and is whole again a few seconds later, so finish what you start."
		),
		"max_health": 80.0,
		"speed": 1.3,
		"jump": 1.0,
	},
	LoadingScreen.PlayerCharacter.BUTTERFLY:
	{
		"scene": "res://character/butterfly/skins/monarch_butterfly.tscn",
		"bot_scene": "res://character/butterfly/skins/monarch_butterfly_bot.tscn",
		"weapon": PlayerItems.Item.WEAPON_PISTOL,
		"bot_weapon": {"damage": 10.0, "cooldown": 0.34, "range": 30.0, "spread_degrees": 4.0},
		"name": "Butterfly",
		"role": "Airborne Support",
		"description":
		(
			"Flies, and breaks if you look at it hard. As an enemy it never attacks: it "
			+ "flutters over the others and mends them, so it is the one to shoot first."
		),
		"max_health": 60.0,
		"speed": 1.0,
		"jump": 1.1,
		"can_fly": true,
	},
	LoadingScreen.PlayerCharacter.MOTH:
	{
		"scene": "res://character/moth/skins/luna_moth.tscn",
		"bot_scene": "res://character/moth/skins/luna_moth_bot.tscn",
		"weapon": PlayerItems.Item.WEAPON_AK,
		"bot_weapon": {"damage": 7.0, "cooldown": 0.3, "range": 38.0, "spread_degrees": 3.5},
		"name": "Moth",
		"role": "Night Flyer",
		"description":
		(
			"Flies low and soft. As an enemy it goes for whoever carries a lit torch "
			+ "before anyone else, and the dust off its wings chokes everything near it."
		),
		"max_health": 75.0,
		"speed": 1.05,
		"jump": 1.1,
		"can_fly": true,
	},
}


static func _entry(character: LoadingScreen.PlayerCharacter) -> Dictionary:
	return CHARACTERS.get(character, {})


static func scene_path_for(character: LoadingScreen.PlayerCharacter) -> String:
	return _entry(character).get("scene", DEFAULT_SKIN_SCENE_PATH)


static func display_name_for(character: LoadingScreen.PlayerCharacter) -> String:
	return _entry(character).get("name", "Unknown Bug")


static func role_for(character: LoadingScreen.PlayerCharacter) -> String:
	return _entry(character).get("role", "")


## Lightweight skin used when this class is played by a bot.
static func bot_scene_path_for(character: LoadingScreen.PlayerCharacter) -> String:
	return _entry(character).get("bot_scene", scene_path_for(character))


## Gun this class carries, and the bot version of it (damage, cooldown, range, spread).
static func weapon_for(character: LoadingScreen.PlayerCharacter) -> PlayerItems.Item:
	return _entry(character).get("weapon", PlayerItems.Item.WEAPON_AK)


static func bot_weapon_for(character: LoadingScreen.PlayerCharacter) -> Dictionary:
	return _entry(character).get("bot_weapon", {})


static func stats_for(character: LoadingScreen.PlayerCharacter) -> Dictionary:
	return _entry(character)


static func description_for(character: LoadingScreen.PlayerCharacter) -> String:
	return _entry(character).get("description", "")


## Applies a class's health, armor, speed and jump to a freshly spawned body (the selected class by
## default).
static func apply_class_stats(
	player: Node,
	damageable: Damageable,
	character: LoadingScreen.PlayerCharacter = LoadingScreen.selected_player_character
) -> void:
	var entry: Dictionary = _entry(character)
	if damageable != null and entry.has("max_health"):
		damageable.max_health = entry["max_health"]
		damageable.health = damageable.max_health
	if damageable != null:
		damageable.damage_scale = entry.get("armor", 1.0)
	var speed_multiplier: float = entry.get("speed", 1.0)
	var jump_multiplier: float = entry.get("jump", 1.0)
	for property: String in ["speed", "run_speed"]:
		if property in player:
			player.set(property, float(player.get(property)) * speed_multiplier)
	if "jump_velocity" in player:
		player.set("jump_velocity", float(player.get("jump_velocity")) * jump_multiplier)
	if "can_fly" in player:
		player.set("can_fly", entry.get("can_fly", false))


## Makes the selected character the skin under visual_root (replacing the scene's default skin
## when another character is chosen) and returns it.
static func install_selected(visual_root: Node3D) -> CharacterSkin:
	return install(visual_root, LoadingScreen.selected_player_character)


## Makes a character the skin under visual_root and returns it: the class's full skin, its
## lighter bot skin, or an explicit scene (e.g. the black ant colony).
static func install(
	visual_root: Node3D,
	character: LoadingScreen.PlayerCharacter,
	bot_variant: bool = false,
	override_path: String = ""
) -> CharacterSkin:
	var current: CharacterSkin = null
	if visual_root.get_child_count() > 0:
		current = visual_root.get_child(0) as CharacterSkin
	var wanted_path: String = override_path
	if wanted_path.is_empty():
		wanted_path = bot_scene_path_for(character) if bot_variant else scene_path_for(character)
	if current != null and current.scene_file_path == wanted_path:
		return current
	var skin_scene: PackedScene = load(wanted_path) as PackedScene
	if skin_scene == null:
		push_error("[CharacterSkin] Missing skin scene: %s" % wanted_path)
		return current
	var skin: CharacterSkin = skin_scene.instantiate() as CharacterSkin
	if current != null:
		skin.transform = current.transform
		visual_root.remove_child(current)
		current.queue_free()
	visual_root.add_child(skin)
	visual_root.move_child(skin, 0)
	return skin


func set_state(_state_name: String) -> void:
	pass


func is_waving() -> bool:
	return false


func toggle_torch() -> void:
	if is_torch_equipped():
		stow_torch()
	else:
		equip_torch()


func equip_torch() -> void:
	pass


func stow_torch() -> void:
	pass


func is_torch_equipped() -> bool:
	return false


func is_torch_busy() -> bool:
	return false


func set_terrain_edit_equipped(_active: bool) -> void:
	pass


func is_pickaxe_equipped() -> bool:
	return false


func is_pickaxe_busy() -> bool:
	return false


func set_equipped_weapon_from_item(_item: PlayerItems.Item) -> void:
	pass


func has_weapon_equipped() -> bool:
	return false


func get_equipped_weapon_item() -> PlayerItems.Item:
	return PlayerItems.Item.NONE
