extends GutTest
## Every character a player can see is copied from the host's snapshot: a bug, the queen, an
## egg, a hornet and every giant (mouse, rat, frog, mole, robin, cat) each come out as a copy of
## the right kind that shows what the host's shows (where it is, its pose, its health, egg or
## queen, a giant's attacks), keeps up as they change, and
## goes when the host's does. A machine's own bug is never copied, a copy never shows up in a
## snapshot itself, and a mirror's copies are out of the game (no collision, no groups).

const BIRD_SCENE: PackedScene = preload("res://ai/boids/bird.tscn")

var _spawner: PlayerSpawner
var _bug: FighterBody
var _queen: QueenAnt
var _egg: AntEgg
var _mouse: Mouse
var _bird: Bird
## The other giants, each of its own kind.
var _giants: Array[Giant] = []
var _mirror: CharacterReplicas


func before_each() -> void:
	_spawner = PlayerSpawner.new()
	autofree(_spawner)
	_bug = _spawner.create_fighter_body(
		LoadingScreen.PlayerCharacter.ANT_WARRIOR,
		FighterController.new(),
		CharacterSkin.BLACK_ANT_BOT_SCENE_PATH
	)
	_bug.fighter_id = 7
	add_child_autofree(_bug)
	_bug.global_position = Vector3(3.0, 1.0, -2.0)
	_queen = QueenAnt.spawn(self, Vector3(10.0, 0.0, 4.0), Vector3.UP, 0)
	autofree(_queen)
	_egg = AntEgg.spawn(self, Vector3(11.0, 0.0, 5.0), Vector3.UP, 0)
	autofree(_egg)
	_mouse = Mouse.spawn(self, Vector3(-20.0, 0.0, 8.0), null, null)
	autofree(_mouse)
	_bird = BIRD_SCENE.instantiate() as Bird
	add_child_autofree(_bird)
	_bird.set_motion(Vector3(0.0, 12.0, 0.0), Vector3(3.0, 0.0, 1.0))
	_giants = [
		Rat.spawn_rat(self, Vector3(-60.0, 0.0, 8.0), null, null),
		Frog.spawn(self, Vector3(40.0, 0.0, -30.0), null, null),
		Mole.spawn(self, Vector3(0.0, -20.0, 50.0), Vector3(0.0, -20.0, 0.0), null, null),
		Robin.spawn(self, Vector3(0.0, 140.0, 300.0), Vector3(80.0, 0.0, 0.0), null, null),
		Cat.spawn(self, Vector3(-100.0, 0.0, -100.0), null, null),
	]
	for giant: Giant in _giants:
		autofree(giant)
	_mirror = _new_mirror(true)


func test_every_kind_of_character_is_copied_as_the_host_shows_it() -> void:
	var characters: Dictionary = CharacterReplicas.snapshot(get_tree())
	_mirror.apply(characters)
	assert_eq(_mirror.copy_count(), 10, "a bug, the queen, an egg, a hornet and six giants")
	assert_eq(
		_mirror.differences(characters), PackedStringArray(), "each shows what the host's does"
	)
	assert_true(_copy(_bug) is FighterBody, "the bug as a bug")
	assert_eq((_copy(_bug) as FighterBody).character, _bug.character, "of the same class")
	assert_true(_copy(_queen) is QueenAnt)
	assert_true(_copy(_egg) is AntEgg)
	assert_true(_copy(_mouse) is Mouse)
	assert_true(_copy(_bird) is HornetReplica)
	for giant: Giant in _giants:
		var copy: Node3D = _copy(giant)
		assert_eq(copy.get_script(), giant.get_script(), "a %s as a %s" % [giant.name, giant.name])
		assert_true((copy as Giant).replica)
	assert_true((_copy(_bug) as FighterBody).replica, "a copy, not a bug of its own")


func test_copies_keep_up_with_the_host() -> void:
	_mirror.apply(CharacterReplicas.snapshot(get_tree()))
	_bug.global_position += Vector3(4.0, 0.0, 1.0)
	_bug._set_anim_state(_bug.get_skin(), "walk")
	_queen.place(Vector3(12.0, 0.0, 6.0))
	_queen.hatch()
	_egg.health.apply_damage(10.0)
	_mouse.health.apply_damage(100.0)
	_mouse.global_position = Vector3(-30.0, 0.0, 2.0)
	_bird.set_motion(Vector3(5.0, 11.0, 2.0), Vector3(-2.0, 0.0, 3.0))
	await wait_physics_frames(20)
	(_giants[3] as Robin)._strike_miss(Vector3(80.0, 0.0, -9.0))
	_giants[4].health.apply_damage(Cat.MAX_HEALTH * 2.0, null)
	var characters: Dictionary = CharacterReplicas.snapshot(get_tree())
	_mirror.apply(characters)
	assert_eq(_mirror.differences(characters), PackedStringArray())
	var queen_copy: QueenAnt = _copy(_queen) as QueenAnt
	assert_eq(queen_copy.state, QueenAnt.State.SETTLED, "hatched on the host: hatched here")
	assert_true((queen_copy.get_node("Body") as Node3D).visible, "the queen shows, not the egg")
	assert_eq((_copy(_egg) as AntEgg).health.health, AntEgg.MAX_HEALTH - 10.0)
	assert_eq((_copy(_bug) as FighterBody)._anim_state, "walk", "walking as the host's walks")
	assert_eq((_copy(_giants[3]) as Giant)._strikes, 1, "the robin's peck shows")
	assert_false((_copy(_giants[4]) as Giant).is_alive(), "the dead cat lies dead")
	assert_eq((_copy(_giants[4]) as Cat).task, Cat.Task.DEAD)


func test_a_killed_mouse_lies_dead_on_every_machine() -> void:
	_mouse.health.apply_damage(Mouse.MAX_HEALTH * 2.0)
	await wait_physics_frames(2)
	_mirror.apply(CharacterReplicas.snapshot(get_tree()))
	var copy: Mouse = _copy(_mouse) as Mouse
	assert_eq(copy.task, Mouse.Task.DEAD)
	assert_false(copy.is_alive())


func test_a_character_gone_on_the_host_goes_here() -> void:
	_mirror.apply(CharacterReplicas.snapshot(get_tree()))
	var egg_id: int = CharacterReplicas.id_of(_egg)
	_egg.free()
	_mirror.apply(CharacterReplicas.snapshot(get_tree()))
	assert_null(_mirror.copy_of(egg_id), "the egg's copy goes with it")
	assert_eq(_mirror.copy_count(), 9)


func test_this_machines_own_bug_is_not_copied() -> void:
	_mirror.own_fighter_id = 7
	var characters: Dictionary = CharacterReplicas.snapshot(get_tree())
	_mirror.apply(characters)
	assert_null(_mirror.copy_of(CharacterReplicas.id_of(_bug)), "its player moves it here")
	assert_eq(_mirror.copy_count(), 9)
	assert_eq(_mirror.differences(characters), PackedStringArray())


func test_copies_are_not_characters_of_their_own() -> void:
	var client: CharacterReplicas = _new_mirror(false)
	var before: int = CharacterReplicas.snapshot(get_tree()).size()
	client.apply(CharacterReplicas.snapshot(get_tree()))
	assert_eq(client.copy_count(), before)
	assert_eq(CharacterReplicas.snapshot(get_tree()).size(), before, "no copy in a snapshot")


func test_a_mirrors_copies_are_out_of_the_game() -> void:
	_mirror.apply(CharacterReplicas.snapshot(get_tree()))
	var copy: FighterBody = _copy(_bug) as FighterBody
	assert_eq(copy.collision_layer, 0, "nothing bumps into it")
	assert_false(copy.is_in_group(&"fighter"), "no bot hunts it")
	assert_false(copy.get_node("Damageable").is_in_group(&"damageable"), "no blast hurts it")


func test_a_copy_glides_toward_the_host_and_jumps_when_far() -> void:
	var client: CharacterReplicas = _new_mirror(true)
	client.glide = true
	client.apply(CharacterReplicas.snapshot(get_tree()))
	var copy: QueenAnt = _copy(_queen, client) as QueenAnt
	assert_eq(copy.global_position, _queen.global_position, "a new copy starts where it is")
	_queen.set_down(_queen.global_position + Vector3(2.0, 0.0, 0.0))
	client.apply(CharacterReplicas.snapshot(get_tree()))
	copy._process(1.0 / 60.0)
	var gap: float = copy.global_position.distance_to(_queen.global_position)
	assert_between(gap, 0.1, 1.95, "on its way, not there in one frame")
	_queen.set_down(_queen.global_position + Vector3(40.0, 0.0, 0.0))
	client.apply(CharacterReplicas.snapshot(get_tree()))
	copy._process(1.0 / 60.0)
	assert_almost_eq(copy.global_position, _queen.global_position, Vector3.ONE * 0.01, "far: jumps")


func _new_mirror(is_inert: bool) -> CharacterReplicas:
	var mirror := CharacterReplicas.new()
	mirror.inert = is_inert
	mirror.glide = false
	mirror.spawner = _spawner
	add_child_autofree(mirror)
	return mirror


func _copy(host_character: Node, mirror: CharacterReplicas = null) -> Node3D:
	return (mirror if mirror != null else _mirror).copy_of(CharacterReplicas.id_of(host_character))
