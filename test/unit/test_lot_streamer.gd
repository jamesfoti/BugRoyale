extends GutTest
## LotStreamer: a part in the local player's view is shown and on; out of it, hidden, and off
## too unless another fighter is near it or it is the home lot's; a part switched off takes its
## colliders out of the physics world and gives them back when it comes on; a crawlspace's
## clutter shows only near the player; and a part switches back only past the KEEP margin.

const VIEW: float = 600.0


func _part(at: Vector2) -> Node3D:
	var part := Node3D.new()
	part.position = Vector3(at.x, 0.0, at.y)
	add_child_autofree(part)
	return part


func _streamer() -> LotStreamer:
	var streamer := LotStreamer.new()
	streamer.view = VIEW
	add_child_autofree(streamer)
	streamer.set_process(false)
	return streamer


func test_parts_show_in_view_and_switch_off_away_from_every_fighter() -> void:
	var streamer: LotStreamer = _streamer()
	var near: Node3D = _part(Vector2.ZERO)
	var far: Node3D = _part(Vector2(2000.0, 0.0))
	var visited: Node3D = _part(Vector2(0.0, 3000.0))
	var home: Node3D = _part(Vector2(-3000.0, 0.0))
	streamer.add_part(near, Rect2(-100.0, -100.0, 200.0, 200.0))
	streamer.add_part(far, Rect2(1900.0, -100.0, 200.0, 200.0))
	streamer.add_part(visited, Rect2(-100.0, 2900.0, 200.0, 200.0))
	streamer.add_part(home, Rect2(-3100.0, -100.0, 200.0, 200.0), true)
	var player: Array[Vector2] = [Vector2(0.0, 0.0)]
	var bot: Array[Vector2] = [Vector2(0.0, 2950.0)]
	streamer.stream(player, bot)
	assert_true(near.visible and near.can_process(), "in view: shown and on")
	assert_false(far.visible or far.can_process(), "out of view, no one near: hidden and off")
	assert_false(visited.visible, "out of the player's view: hidden")
	assert_true(visited.can_process(), "a bot stands on it: on")
	assert_false(home.visible, "the home lot out of view: hidden")
	assert_true(home.can_process(), "the home lot never switches off")
	assert_eq(streamer.counts(), Vector2i(1, 3))
	# Walking toward the far part: it comes into view only inside the view, goes only past KEEP.
	var closer: Array[Vector2] = [Vector2(1900.0 - VIEW + 10.0, 0.0)]
	streamer.stream(closer, bot)
	assert_true(far.visible and far.can_process(), "into view")
	var back: Array[Vector2] = [Vector2(1900.0 - VIEW - LotStreamer.KEEP * 0.5, 0.0)]
	streamer.stream(back, bot)
	assert_true(far.visible, "kept just past the view")
	var gone: Array[Vector2] = [Vector2(1900.0 - VIEW - LotStreamer.KEEP - 10.0, 0.0)]
	streamer.stream(gone, bot)
	assert_false(far.visible, "hidden past the margin")


func test_a_part_switched_off_leaves_the_physics_world() -> void:
	var streamer: LotStreamer = _streamer()
	var part: Node3D = _part(Vector2(5000.0, 0.0))
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3.ONE * 4.0
	shape.shape = box
	body.add_child(shape)
	part.add_child(body)
	streamer.add_part(part, Rect2(4990.0, -10.0, 20.0, 20.0))
	await wait_physics_frames(2)
	assert_true(_hits(Vector3(5000.0, 10.0, 0.0)), "on: a ray down hits it")
	var player: Array[Vector2] = [Vector2.ZERO]
	var nobody: Array[Vector2] = []
	streamer.stream(player, nobody)
	await wait_physics_frames(2)
	assert_false(_hits(Vector3(5000.0, 10.0, 0.0)), "off: nothing to hit")
	var there: Array[Vector2] = [Vector2(5000.0, 0.0)]
	streamer.stream(there, nobody)
	await wait_physics_frames(2)
	assert_true(_hits(Vector3(5000.0, 10.0, 0.0)), "back on: hit again")


func test_crawlspace_clutter_shows_only_near_the_player() -> void:
	var streamer: LotStreamer = _streamer()
	var part: Node3D = _part(Vector2.ZERO)
	var debris := Node3D.new()
	debris.name = "Debris"
	part.add_child(debris)
	var framing := Node3D.new()
	framing.name = "Framing"
	part.add_child(framing)
	var house := Rect2(-50.0, -50.0, 100.0, 100.0)
	streamer.add_part(part, house.grow(200.0), false, house)
	var outside: Array[Vector2] = [Vector2(50.0 + LotStreamer.INTERIOR_VIEW + 120.0, 0.0)]
	var nobody: Array[Vector2] = []
	streamer.stream(outside, nobody)
	assert_true(part.visible, "the lot in view")
	assert_false(debris.visible, "its clutter out of sight")
	assert_true(framing.visible, "its framing shows")
	var under: Array[Vector2] = [Vector2(10.0, 0.0)]
	streamer.stream(under, nobody)
	assert_true(debris.visible, "near the house: the clutter shows")


func _hits(from: Vector3) -> bool:
	var space: PhysicsDirectSpaceState3D = get_viewport().world_3d.direct_space_state
	var query := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 20.0)
	return not space.intersect_ray(query).is_empty()
