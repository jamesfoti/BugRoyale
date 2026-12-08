extends GutTest
## The Bestiary and what its bugs do: the schedules that say which kinds come on which wave of
## Hold Out and which day or night of Burrow; every class having a rigged skin to wear; venom
## and slows wearing off (StatusEffects); a beetle's armor; and a bot's abilities (BotBrain):
## a butterfly mends its own side and not the other, a moth's dust does the opposite and it
## goes for the torch bearer first, a cockroach mends once left alone, a centipede's bite
## leaves venom, a beetle's throws what it hits, and a husk sent out twice is no slower.

const _ANIMATIONS: PackedStringArray = ["idle", "walk", "run", "jump", "fall"]


func test_a_schedule_starts_at_its_step_and_grows_to_its_cap() -> void:
	var schedule: Dictionary = {"from": 3, "base": 1, "per": 0.5, "max": 3}
	assert_eq(Bestiary.count_at(schedule, 2), 0, "nothing before it starts")
	assert_eq(Bestiary.count_at(schedule, 3), 1)
	assert_eq(Bestiary.count_at(schedule, 4), 1, "half a bug more is none more")
	assert_eq(Bestiary.count_at(schedule, 5), 2)
	assert_eq(Bestiary.count_at(schedule, 20), 3, "never past the cap")
	assert_eq(Bestiary.count_at({}, 5), 0, "no schedule, no bugs")


func test_the_first_wave_is_light_and_every_kind_has_come_by_the_sixth() -> void:
	var first: Dictionary = Bestiary.wave_counts(1)
	assert_true(first.has(&"cockroach"), "something walks in on the first wave")
	assert_false(first.has(&"beetle"), "the heavy ones wait")
	var sixth: Dictionary = Bestiary.wave_counts(6)
	for kind: StringName in Bestiary.KINDS:
		if Bestiary.KINDS[kind].has("wave"):
			assert_true(sixth.has(kind), "%s has come by wave six" % kind)
	for kind: StringName in Bestiary.new_on_wave(3):
		assert_false(Bestiary.wave_counts(2).has(kind), "%s is new on wave three" % kind)


func test_burrow_keeps_day_bugs_and_night_bugs_apart() -> void:
	var day: Dictionary = Bestiary.burrow_counts(5, false)
	var night: Dictionary = Bestiary.burrow_counts(5, true)
	assert_true(day.has(&"mantis") and day.has(&"butterfly"), "lurkers and menders by day")
	assert_true(night.has(&"cockroach") and night.has(&"moth") and night.has(&"centipede"))
	for kind: StringName in day:
		assert_false(night.has(kind), "%s keeps to the day" % kind)
	assert_true(Bestiary.burrow_counts(5, true, 0.0).is_empty(), "scaled to nothing")
	assert_false(Bestiary.burrow_counts(1, true).has(&"beetle"), "no beetle on the first night")


func test_hold_out_sends_hornets_and_the_bestiary_together() -> void:
	var mode: GameMode = load("res://modes/hold_out.gd").new()
	var first: Dictionary = mode._wave_counts(1)
	var second: Dictionary = mode._wave_counts(2)
	mode.free()
	assert_gt(int(first.get(&"hornet", 0)), 0, "hornets from the first wave")
	assert_gt(int(first.get(&"cockroach", 0)), 0, "and not only hornets")
	assert_false(first.has(&"husk"), "husks wait for the second")
	assert_true(second.has(&"husk") and second.has(&"spider"))


func test_every_class_has_a_rigged_skin_for_players_and_bots() -> void:
	for character: LoadingScreen.PlayerCharacter in LoadingScreen.PlayerCharacter.values():
		var stats: Dictionary = CharacterSkin.stats_for(character)
		assert_false(stats.is_empty(), "class %d is in the table" % character)
		for path: String in [
			CharacterSkin.scene_path_for(character), CharacterSkin.bot_scene_path_for(character)
		]:
			var scene: PackedScene = load(path) as PackedScene
			assert_not_null(scene, path)
			if scene == null:
				continue
			var skin: Node = scene.instantiate()
			var skeleton: Skeleton3D = skin.find_child("Skeleton3D", true, false) as Skeleton3D
			var player: AnimationPlayer = (
				skin.find_child("AnimationPlayer", true, false) as AnimationPlayer
			)
			assert_gt(skeleton.find_bone("DEF-hand.R"), -1, "%s has a hand to hold with" % path)
			for animation: String in _ANIMATIONS:
				assert_true(player.has_animation(animation), "%s: %s" % [path, animation])
			if bool(stats.get("can_fly", false)):
				assert_true(player.has_animation("fly"), "%s flies" % path)
			skin.free()


func test_every_kind_is_a_class_with_a_way_to_fight_or_a_reason_not_to() -> void:
	for kind: StringName in Bestiary.KINDS:
		var entry: Dictionary = Bestiary.KINDS[kind]
		assert_true(entry.has("wave") or entry.has("burrow"), "%s turns up somewhere" % kind)
		assert_false(CharacterSkin.stats_for(entry["character"]).is_empty(), "%s is a class" % kind)
		var fights: bool = (
			bool(entry.get("armed", false))
			or not (entry.get("weapon", {}) as Dictionary).is_empty()
			or (entry.get("ability", {}) as Dictionary).has("escort")
		)
		assert_true(fights, "%s bites, shoots or mends" % kind)


func test_venom_hurts_in_pulses_and_wears_off() -> void:
	var body: FighterBody = _make_body(1, Vector3.ZERO)
	var health: Damageable = body.get_node("Damageable") as Damageable
	var effects: StatusEffects = StatusEffects.on(body)
	watch_signals(effects)
	effects.poison(4.0, 2.0)
	assert_signal_emitted_with_parameters(effects, "afflicted", [StatusEffects.VENOM])
	for _pulse: int in 8:
		effects._physics_process(0.5)
	assert_almost_eq(health.health, 92.0, 0.01, "four pulses of two, then nothing")
	assert_false(effects.is_poisoned())
	assert_eq(StatusEffects.on(body), effects, "one set of effects a body")


func test_a_slow_cuts_the_speed_and_gives_it_back() -> void:
	var body: GroundPlayer = _make_body(1, Vector3.ZERO) as GroundPlayer
	var effects: StatusEffects = StatusEffects.on(body)
	effects.slow(0.5, 2.0)
	effects.slow(0.2, 1.0)
	assert_almost_eq(body.speed, 2.5, 0.001, "the first slow's share holds")
	effects._physics_process(2.1)
	assert_almost_eq(body.speed, 5.0, 0.001, "worn off")
	effects.slow(0.5, 2.0)
	(body.get_node("Damageable") as Damageable).apply_damage(1000.0)
	assert_almost_eq(body.speed, 5.0, 0.001, "death clears it")


func test_a_beetle_takes_a_share_of_every_hit() -> void:
	var body: FighterBody = _make_body(1, Vector3.ZERO)
	var health: Damageable = body.get_node("Damageable") as Damageable
	CharacterSkin.apply_class_stats(body, health, LoadingScreen.PlayerCharacter.BEETLE)
	assert_almost_eq(health.health, 190.0, 0.01)
	health.apply_damage(100.0)
	assert_almost_eq(health.health, 125.0, 0.01, "its shell turned 35 of the 100")
	CharacterSkin.apply_class_stats(body, health, LoadingScreen.PlayerCharacter.ANT_WARRIOR)
	assert_almost_eq(health.damage_scale, 1.0, 0.001, "an ant has no shell")


func test_a_butterfly_mends_its_own_side_and_a_moths_dust_hurts_the_other() -> void:
	var butterfly: BotBrain = _make_bug(&"butterfly", 9, Vector3.ZERO)
	var friend: Damageable = _make_body(9, Vector3(3.0, 0.0, 0.0)).get_node("Damageable")
	var foe: Damageable = _make_body(1, Vector3(-3.0, 0.0, 0.0)).get_node("Damageable")
	friend.health = 50.0
	foe.health = 50.0
	butterfly._aura_timer = 0.0
	butterfly._tick_ability(0.1)
	assert_almost_eq(friend.health, 55.0, 0.01, "half a second of mending")
	assert_almost_eq(foe.health, 50.0, 0.01, "not for the enemy")
	var moth: BotBrain = _make_bug(&"moth", 9, Vector3(-2.0, 0.0, 0.0))
	moth._aura_timer = 0.0
	moth._tick_ability(0.1)
	assert_almost_eq(foe.health, 48.0, 0.01, "half a second of dust")
	assert_almost_eq(friend.health, 55.0, 0.01, "its own side breathes easy")


func test_a_cockroach_mends_only_when_left_alone() -> void:
	var roach: BotBrain = _make_bug(&"cockroach", 9, Vector3.ZERO)
	var health: Damageable = roach.get_parent().get_node("Damageable") as Damageable
	assert_almost_eq(health.max_health, 55.0, 0.01, "the bestiary's health, not the class's")
	health.apply_damage(30.0)
	roach._tick_ability(1.0)
	assert_almost_eq(health.health, 25.0, 0.01, "just hurt: nothing yet")
	assert_gt(roach._flee_left, 0.0, "and it bolts")
	roach._tick_ability(1.4)
	assert_almost_eq(health.health, 25.0, 0.01, "still too soon")
	roach._tick_ability(1.0)
	assert_almost_eq(health.health, 39.0, 0.01, "left alone, a second of mending")


func test_a_centipedes_bite_leaves_venom_and_a_beetles_throws() -> void:
	var centipede: BotBrain = _make_bug(&"centipede", 9, Vector3.ZERO)
	var victim: GroundPlayer = _make_body(1, Vector3(1.5, 0.0, 0.0)) as GroundPlayer
	centipede._apply_bite(victim, 8.0)
	assert_almost_eq((victim.get_node("Damageable") as Damageable).health, 92.0, 0.01)
	assert_true(StatusEffects.on(victim).is_poisoned(), "venom in the bite")
	assert_eq(victim._launch, Vector3.INF, "a centipede throws nobody")
	var beetle: BotBrain = _make_bug(&"beetle", 9, Vector3(-1.0, 0.0, 0.0))
	beetle._apply_bite(victim, 16.0)
	assert_gt(victim._launch.x, 5.0, "thrown away from the beetle")
	assert_gt(victim._launch.y, 0.0, "and off its feet")
	var friend: GroundPlayer = _make_body(9, Vector3(0.0, 0.0, 2.0)) as GroundPlayer
	beetle._apply_bite(friend, 16.0)
	assert_eq(friend._launch, Vector3.INF, "a hit that did not land throws nobody")


func test_a_moth_goes_for_the_torch_bearer_before_a_nearer_bug() -> void:
	var moth: BotBrain = _make_bug(&"moth", 9, Vector3.ZERO)
	var near: FighterBody = _make_body(1, Vector3(5.0, 0.0, 0.0))
	var far: FighterBody = _make_body(1, Vector3(25.0, 0.0, 0.0))
	await wait_physics_frames(2)
	assert_eq(moth._find_target(), near, "no light: the nearest")
	far.get_skin().equip_torch()
	assert_eq(moth._find_target(), far, "a lit torch draws it")


func test_a_husk_sent_out_again_is_no_slower() -> void:
	var brain: BotBrain = _make_bug(&"beetle", 9, Vector3.ZERO)
	var body: GroundPlayer = brain.get_parent() as GroundPlayer
	var pace: float = body.speed
	brain.become_husk(99, 0.8)
	brain.become_husk(99, 0.8)
	assert_almost_eq(body.speed, pace * 0.8, 0.001, "the shamble is taken on once")
	assert_true(brain.ability.is_empty(), "and the fungus leaves it no tricks")


## A bug of a Bestiary kind on a team: a body with its brain, armed as the modes arm it.
func _make_bug(kind: StringName, team: int, at: Vector3) -> BotBrain:
	var brain := BotBrain.new()
	brain.name = "BotBrain"
	brain.map = MapInfo.new()
	var body: FighterBody = _make_body(team, at, brain)
	var fighter: Fighter = Fighter.for_body(body, 100 + get_child_count())
	Bestiary.arm(fighter, kind)
	return brain


## A bot's body standing in the tree (no terrain: it never moves on its own).
func _make_body(team: int, at: Vector3, brain: BotBrain = null) -> FighterBody:
	var body := GroundPlayer.new()
	body.use_bot_skin = true
	body.skin_override_path = CharacterSkin.BLACK_ANT_BOT_SCENE_PATH
	body.auto_spawn = false
	body.collision_layer = MapInfo.FIGHTER_LAYER
	body.collision_mask = MapInfo.TERRAIN_LAYER
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.3
	capsule.height = 1.2
	shape.shape = capsule
	body.add_child(shape)
	var visual_root := Node3D.new()
	visual_root.name = "VisualRoot"
	body.add_child(visual_root)
	var health := Damageable.new()
	health.name = "Damageable"
	health.team = team
	body.add_child(health)
	if brain != null:
		body.add_child(brain)
	body.position = at
	add_child_autoqfree(body)
	return body
