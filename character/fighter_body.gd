class_name FighterBody
extends CharacterBody3D
## A bug on the map: the player at this keyboard, a bot, or (later) a remote player. The body
## moves, climbs, shoots and animates; what it does each physics frame comes from its
## FighterController child as a FighterInput, so one body serves every kind of pilot. The
## GroundPlayer subclass supplies the movement. Everything
## that belongs to the one human at this machine (HUD, inventory, terrain focus, mouse capture)
## only runs when is_local.

const _MIN_DIR_LEN_SQ: float = 0.0001
## Bots far from every human cost less: beyond FAR_DISTANCE the body steps its physics every
## FAR_STRIDE-th frame (with the step scaled to cover the gap), beyond ANIMATE_DISTANCE the
## skin stops animating and casting shadows, and beyond DRAW_DISTANCE it is not drawn. The
## tier is rechecked every TIER_CHECK_FRAMES. Humans always get everything.
const FAR_DISTANCE: float = 40.0
const FAR_STRIDE: int = 3
const ANIMATE_DISTANCE: float = 60.0
const DRAW_DISTANCE: float = 160.0
const TIER_CHECK_FRAMES: int = 15
## A body resting on another bug steps this far off it each physics step (about 9 m/s). Any
## contact facing up at least this much is resting on it: the steep round flank of a bug counts
## as floor to stand still on, so the flank must count too.
const STAND_ON_NORMAL: float = 0.1
const SLIDE_OFF_STEP: float = 0.15
## Its kind among the characters every player sees (CharacterReplicas).
const REPLICA_KIND: StringName = &"fighter"

## Which bug this body is: skin, stats and weapon. Set before the body enters the tree.
var character: LoadingScreen.PlayerCharacter = LoadingScreen.selected_player_character
## Bots wear the lighter bot skin of their class (or an explicit scene, e.g. the black ant).
var use_bot_skin: bool = false
var skin_override_path: String = ""
## The local player finds its own spot on the ground when it enters the tree; bots and remote
## players are placed by whoever spawned them (respawn_at).
var auto_spawn: bool = true
## The pilot. Found among the children on ready; a body without one gets the local controller.
var controller: FighterController
var is_local: bool = false
## The match's number for this fighter (Fighter.id); 0 outside a match.
var fighter_id: int = 0
## A copy of the host's bug on another machine (CharacterReplicas): it moves, faces, animates
## and holds what the host's does, and does nothing of its own.
var replica: bool = false
## What it holds (PlayerItems.Item), once something was put in its hands; -1 before.
var hand_item: int = -1

var _intent: FighterInput = FighterInput.new()
var _in_play: bool = true
var _spawned: bool = false
var _terrain_focus: bool = false
var _anim_state: String = ""
var _skin: CharacterSkin
var _visual_root: Node3D
var _shooter: Node
var _far: bool = false
var _animated: bool = true
var _tier_check_frame: int = 0
## How many frames this physics step stands for (FAR_STRIDE on a far bot's active frame).
var _step_scale: float = 1.0
## A copy: where the host has it, and which way its model faces there.
var _replica_transform: Transform3D = Transform3D.IDENTITY
var _replica_facing: Quaternion = Quaternion.IDENTITY
var _replica_glide: bool = true


func _ready() -> void:
	add_to_group("fighter")
	if replica:
		# Placed by the host's snapshots; standing from the start, so it can hold things.
		_spawned = true
	else:
		add_to_group(CharacterReplicas.GROUP)
	_visual_root = get_node_or_null("VisualRoot") as Node3D
	_skin = CharacterSkin.install(_visual_root, character, use_bot_skin, skin_override_path)
	for child: Node in get_children():
		if child is FighterController:
			controller = child as FighterController
			break
	if controller == null:
		controller = LocalFighterController.new()
		controller.name = "LocalFighterController"
		add_child(controller)
	is_local = controller.is_local()
	_shooter = get_node_or_null("ShooterTest")
	if is_local:
		call_deferred("_connect_terrain_hud")
	elif _skin != null:
		for mesh: Node in _skin.find_children("*", "MeshInstance3D", true, false):
			(mesh as MeshInstance3D).visibility_range_end = DRAW_DISTANCE


# --- Pilot ------------------------------------------------------------------------------------


## Asks the controller what to do this frame and hands the shot part to the weapon. Called once
## per physics step by the subclass, before it moves.
func sample_input(delta: float) -> void:
	_intent = controller.sample(self, delta) if controller != null else FighterInput.new()
	if not is_local and _shooter != null and _shooter.has_method("handle_input"):
		_shooter.call("handle_input", _intent)


func get_input() -> FighterInput:
	return _intent


# --- Tiers ------------------------------------------------------------------------------------


## Called first thing in a physics step: the delta the step should use (a far bot's active
## frame covers the skipped ones), or a negative number when this frame is skipped.
func begin_physics_frame(delta: float) -> float:
	_step_scale = 1.0
	if is_local or not (controller is BotBrain):
		return delta
	var frame: int = Engine.get_physics_frames()
	if frame >= _tier_check_frame:
		_tier_check_frame = frame + TIER_CHECK_FRAMES
		_update_tier(FighterRegistry.distance_to_nearest_human(get_tree(), global_position))
	if _far and (frame + fighter_id) % FAR_STRIDE != 0:
		return -1.0
	if _far:
		_step_scale = float(FAR_STRIDE)
	return delta * _step_scale


## Moves the body for the step; a far bot's one step covers its skipped frames.
func slide_step() -> void:
	_stop_pushing_into_fighters()
	velocity *= _step_scale
	move_and_slide()
	velocity /= _step_scale
	_slide_off_fighters()


## A bug touching another stops pushing into it. The other's round top reads as a slope, and a
## bug that kept walking into it would ride up onto its back (and, nudged off, walk up again).
## Only the push sideways goes; it can still circle round, back off, fall or jump.
func _stop_pushing_into_fighters() -> void:
	for collision_index: int in get_slide_collision_count():
		var collision: KinematicCollision3D = get_slide_collision(collision_index)
		if not collision.get_collider() is FighterBody:
			continue
		var away: Vector3 = collision.get_normal().slide(up_direction)
		if away.length_squared() < 0.0001:
			continue
		away = away.normalized()
		var into: float = velocity.dot(away)
		if into < 0.0:
			velocity -= away * into


## Nobody stands on another bug: a body that came to rest on one (a beetle that charged onto
## the player's back) steps off it sideways, a little each step, without passing through
## anything.
func _slide_off_fighters() -> void:
	for collision_index: int in get_slide_collision_count():
		var collision: KinematicCollision3D = get_slide_collision(collision_index)
		var under: FighterBody = collision.get_collider() as FighterBody
		if under == null or collision.get_normal().dot(up_direction) < STAND_ON_NORMAL:
			continue
		var away: Vector3 = (global_position - under.global_position).slide(up_direction)
		if away.length_squared() < 0.0001:
			away = (-global_basis.z).slide(up_direction)
		if away.length_squared() < 0.0001:
			away = up_direction.cross(Vector3.RIGHT)
		move_and_collide(away.normalized() * SLIDE_OFF_STEP)
		return


func is_far_tier() -> bool:
	return _far


func _update_tier(distance_to_human: float) -> void:
	_far = distance_to_human > FAR_DISTANCE
	var animate: bool = distance_to_human <= ANIMATE_DISTANCE
	if animate == _animated or _skin == null:
		return
	_animated = animate
	_skin.process_mode = Node.PROCESS_MODE_INHERIT if animate else Node.PROCESS_MODE_DISABLED
	for mesh: Node in _skin.find_children("*", "MeshInstance3D", true, false):
		(mesh as MeshInstance3D).cast_shadow = (
			GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			if animate
			else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		)


## The input's forward, flattened onto the surface the body stands on; falls back to the input's
## up (a camera looking straight down the surface normal) and then to the body's own facing.
func get_view_flat_forward() -> Vector3:
	var surface_up: Vector3 = get_surface_up()
	var forward: Vector3 = _intent.view_forward.slide(surface_up)
	if forward.length_squared() < _MIN_DIR_LEN_SQ:
		forward = _intent.view_up.slide(surface_up)
	if forward.length_squared() < _MIN_DIR_LEN_SQ:
		return _get_flat_forward()
	return forward.normalized()


func get_view_flat_right() -> Vector3:
	var forward: Vector3 = get_view_flat_forward()
	if forward.length_squared() < _MIN_DIR_LEN_SQ:
		return Vector3.ZERO
	return forward.cross(get_surface_up()).normalized()


## Up of whatever the body stands on (world up, or a climbed wall).
func get_surface_up() -> Vector3:
	return Vector3.UP


## Where the model faces, flattened onto the surface. Subclasses implement.
func _get_flat_forward() -> Vector3:
	return Vector3.FORWARD


# --- In and out of play -----------------------------------------------------------------------


func is_in_play() -> bool:
	return _in_play


func is_spawned() -> bool:
	return _spawned


## Out of play (dead): frozen, hidden, not collidable, not thinking. Back in play: the reverse.
func set_in_play(active: bool) -> void:
	_in_play = active
	process_mode = Node.PROCESS_MODE_INHERIT if active else Node.PROCESS_MODE_DISABLED
	if _visual_root != null:
		_visual_root.visible = active
	collision_layer = MapInfo.FIGHTER_LAYER if active else 0
	if not active:
		velocity = Vector3.ZERO


## Back in play at a position with whatever health it has (a ghost getting its body back).
func place(position_on_map: Vector3) -> void:
	set_in_play(true)
	_place_at(position_on_map)


## Puts the body back in play at a position, or at a random spot on the ground when INF.
func respawn_at(position_on_map: Vector3 = Vector3.INF) -> void:
	set_in_play(true)
	if position_on_map == Vector3.INF:
		respawn_random()
	else:
		_place_at(position_on_map)


## Subclasses: a fresh spawn at a random ground spot.
func respawn_random() -> void:
	pass


## Subclasses: a fresh spawn at a given spot.
func _place_at(_position_on_map: Vector3) -> void:
	pass


## Throws the body: this velocity replaces its own for the step, and it has no say over where
## it goes until it lands (a mantis's leap, whatever a beetle rams). Subclasses that move
## implement it.
func launch(_launch_velocity: Vector3) -> void:
	pass


## Multiplies every movement speed the subclass exposes (a husk's shamble).
func scale_speed(factor: float) -> void:
	for property: String in [
		"speed", "run_speed", "climb_speed", "climb_run_speed", "fly_speed", "fly_run_speed"
	]:
		if property in self:
			set(property, float(get(property)) * factor)


# --- Skin and animation -----------------------------------------------------------------------


func get_skin() -> CharacterSkin:
	return _skin


func _get_skin() -> CharacterSkin:
	return _skin


func get_visual_root() -> Node3D:
	return _visual_root


func _set_anim_state(skin: CharacterSkin, state_name: String) -> void:
	if _anim_state == state_name:
		return
	_anim_state = state_name
	skin.set_state(state_name)


# --- Seen by every player (CharacterReplicas) ------------------------------------------------


## A copy of a host's bug, from its replica_spawn (unparented): its class, skin and number,
## piloted by nothing.
static func make_replica(spawn: Dictionary, from_spawner: PlayerSpawner) -> FighterBody:
	if from_spawner == null:
		push_warning("[FighterBody] No PlayerSpawner to build a copy of a bug with.")
		return null
	var body: FighterBody = from_spawner.create_fighter_body(
		int(spawn.get("character", 0)) as LoadingScreen.PlayerCharacter,
		FighterController.new(),
		str(spawn.get("skin", ""))
	)
	if body == null:
		return null
	body.replica = true
	body.use_bot_skin = bool(spawn.get("bot_skin", true))
	body.fighter_id = int(spawn.get("fighter_id", 0))
	return body


func replica_kind() -> StringName:
	return REPLICA_KIND


func replica_spawn() -> Dictionary:
	return {
		"character": int(character),
		"skin": skin_override_path,
		"bot_skin": use_bot_skin,
		"fighter_id": fighter_id,
	}


func replica_state() -> Dictionary:
	var health: Damageable = get_node_or_null("Damageable") as Damageable
	return {
		"transform": global_transform,
		"facing":
		(
			_visual_root.basis.get_rotation_quaternion()
			if _visual_root != null
			else Quaternion.IDENTITY
		),
		"anim": _anim_state,
		"in_play": _in_play,
		"health": health.health if health != null else 0.0,
		"team": health.team if health != null else Damageable.NO_TEAM,
		"item": hand_item,
		"torch": _skin != null and _skin.is_torch_equipped(),
	}


func apply_replica_state(state: Dictionary, glide: bool) -> void:
	_replica_glide = glide
	_replica_transform = state.get("transform", global_transform)
	_replica_facing = state.get("facing", _replica_facing)
	if not glide or not is_inside_tree():
		_follow_replica(0.0)
	var in_play: bool = bool(state.get("in_play", _in_play))
	if in_play != _in_play:
		set_in_play(in_play)
	var health: Damageable = get_node_or_null("Damageable") as Damageable
	if health != null:
		health.show_health(float(state.get("health", health.health)))
		health.team = int(state.get("team", health.team))
	var item: int = int(state.get("item", hand_item))
	if item >= 0 and item != hand_item:
		apply_hand_item(item as PlayerItems.Item)
	if _skin != null:
		var anim: String = str(state.get("anim", ""))
		if not anim.is_empty():
			_set_anim_state(_skin, anim)
		if bool(state.get("torch", false)) != _skin.is_torch_equipped():
			_skin.toggle_torch()


func _process(delta: float) -> void:
	if not replica:
		return
	_follow_replica(delta)
	# Far from this machine's player a copy stops animating, as a far bot does on the host.
	var frame: int = Engine.get_process_frames()
	if frame >= _tier_check_frame:
		_tier_check_frame = frame + TIER_CHECK_FRAMES
		_update_tier(FighterRegistry.distance_to_nearest_human(get_tree(), global_position))


## A copy glides toward where the host has it (or is put there, gliding off).
func _follow_replica(delta: float) -> void:
	global_transform = CharacterReplicas.glide_toward(
		global_transform, _replica_transform, delta, _replica_glide and delta > 0.0
	)
	if _visual_root == null:
		return
	var facing: Quaternion = _visual_root.basis.get_rotation_quaternion()
	if _replica_glide and delta > 0.0:
		facing = facing.slerp(_replica_facing, 1.0 - exp(-CharacterReplicas.GLIDE_RATE * delta))
	else:
		facing = _replica_facing
	_visual_root.basis = Basis(facing).scaled(_visual_root.basis.get_scale())


# --- Terrain editing, inventory and the HUD (the local player only) ---------------------------


func is_terrain_focus_active() -> bool:
	return _terrain_focus


func exit_terrain_focus() -> void:
	_set_terrain_focus(false)


## True while a menu or the terrain focus has the controls: the body idles.
func is_ui_blocking() -> bool:
	return is_local and (_terrain_focus or _is_item_menu_open())


func _set_terrain_focus(enabled: bool) -> void:
	if _terrain_focus == enabled:
		return
	_terrain_focus = enabled
	velocity = Vector3.ZERO
	if not is_local:
		return
	if _terrain_focus:
		Input.set_mouse_mode(Input.MOUSE_MODE_CONFINED_HIDDEN)
	else:
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)


func _is_terrain_edit_active() -> bool:
	if not is_local:
		return false
	var terrain_brush: TerrainBrush = (
		get_tree().get_first_node_in_group("terrain_brush") as TerrainBrush
	)
	return terrain_brush != null and terrain_brush.get_edit_mode() != TerrainBrush.EditMode.OFF


func _is_item_menu_open() -> bool:
	if not is_local:
		return false
	var player_item_menu: PlayerItemMenu = (
		get_tree().get_first_node_in_group("player_item_menu") as PlayerItemMenu
	)
	return player_item_menu != null and player_item_menu.is_open()


func _terrain_hud() -> CanvasLayer:
	if not is_local:
		return null
	return get_tree().get_first_node_in_group("terrain_hud") as CanvasLayer


func _connect_terrain_hud() -> void:
	var terrain_hud_layer: CanvasLayer = _terrain_hud()
	if terrain_hud_layer == null:
		return
	if terrain_hud_layer.has_signal("terrain_edit_mode_changed"):
		terrain_hud_layer.terrain_edit_mode_changed.connect(_on_terrain_edit_mode_changed)
	if terrain_hud_layer.has_method("get_item_menu"):
		var player_item_menu: PlayerItemMenu = terrain_hud_layer.get_item_menu()
		if player_item_menu != null:
			player_item_menu.item_selected.connect(apply_hand_item)
	var terrain_brush: TerrainBrush = (
		get_tree().get_first_node_in_group("terrain_brush") as TerrainBrush
	)
	if terrain_brush != null:
		_on_terrain_edit_mode_changed(terrain_brush.get_edit_mode())
	if _skin != null:
		_skin.torch_equipped_changed.connect(_on_torch_equipped_changed)


## Puts an item in the bug's hands: the skin shows it, and for the local player the terrain HUD
## follows (pickaxe mode on or off) and the inventory highlights it.
func apply_hand_item(item: PlayerItems.Item) -> void:
	if not _spawned:
		return
	var skin: CharacterSkin = _skin
	if skin.is_torch_busy() or skin.is_pickaxe_busy():
		return
	var terrain_hud_layer: CanvasLayer = _terrain_hud()
	match item:
		PlayerItems.Item.NONE:
			if skin.is_torch_equipped():
				skin.stow_torch()
			if terrain_hud_layer != null and terrain_hud_layer.has_method("set_edit_mode"):
				terrain_hud_layer.set_edit_mode(TerrainBrush.EditMode.OFF)
		PlayerItems.Item.TORCH:
			if terrain_hud_layer != null and terrain_hud_layer.has_method("set_edit_mode"):
				terrain_hud_layer.set_edit_mode(TerrainBrush.EditMode.OFF)
			if not skin.is_torch_equipped():
				skin.equip_torch()
		PlayerItems.Item.PICKAXE_DESTROY, PlayerItems.Item.PICKAXE_ADD:
			if skin.is_torch_equipped():
				skin.stow_torch()
			if terrain_hud_layer != null and terrain_hud_layer.has_method("set_edit_mode"):
				terrain_hud_layer.set_edit_mode(PlayerItems.edit_mode_from_item(item))
		PlayerItems.Item.BUCKET_SCOOP, PlayerItems.Item.BUCKET_POUR:
			if skin.is_torch_equipped():
				skin.stow_torch()
			if terrain_hud_layer != null and terrain_hud_layer.has_method("set_edit_mode"):
				terrain_hud_layer.set_edit_mode(PlayerItems.edit_mode_from_item(item))
		_:
			if PlayerItems.is_weapon(item):
				if skin.is_torch_equipped():
					skin.stow_torch()
				if terrain_hud_layer != null and terrain_hud_layer.has_method("set_edit_mode"):
					terrain_hud_layer.set_edit_mode(TerrainBrush.EditMode.OFF)
	PlayerItems.apply_weapon_visual(skin, item)
	hand_item = item
	_sync_item_menu(item)


func _toggle_item_menu() -> void:
	if get_tree().paused:
		return
	var terrain_hud_layer: CanvasLayer = _terrain_hud()
	if terrain_hud_layer == null or not terrain_hud_layer.has_method("get_item_menu"):
		return
	var player_item_menu: PlayerItemMenu = terrain_hud_layer.get_item_menu()
	if player_item_menu != null:
		player_item_menu.toggle_menu()


func _sync_item_menu(item: PlayerItems.Item) -> void:
	var terrain_hud_layer: CanvasLayer = _terrain_hud()
	if terrain_hud_layer == null or not terrain_hud_layer.has_method("get_item_menu"):
		return
	var player_item_menu: PlayerItemMenu = terrain_hud_layer.get_item_menu()
	if player_item_menu != null:
		player_item_menu.set_active_item(item)


func _on_torch_equipped_changed(equipped: bool) -> void:
	if equipped:
		_sync_item_menu(PlayerItems.Item.TORCH)
	elif not _is_terrain_edit_active():
		_sync_item_menu(PlayerItems.Item.NONE)


func _on_terrain_edit_mode_changed(mode: TerrainBrush.EditMode) -> void:
	_skin.set_terrain_edit_equipped(mode != TerrainBrush.EditMode.OFF)
	if mode != TerrainBrush.EditMode.OFF:
		_sync_item_menu(PlayerItems.item_from_edit_mode(mode))
	elif not _skin.is_torch_equipped():
		_sync_item_menu(PlayerItems.Item.NONE)


## The UI keys shared by every world: inventory, terrain focus. Movement edges (jump, climb) are
## the local controller's. Subclasses call this from their _unhandled_input.
func _handle_ui_input(event: InputEvent) -> void:
	if not is_local or get_tree().paused:
		return
	if _is_item_menu_open():
		if event.is_action_pressed("item_menu"):
			_toggle_item_menu()
			get_viewport().set_input_as_handled()
		return
	if _terrain_focus and event.is_action_pressed("ui_cancel"):
		_set_terrain_focus(false)
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("terrain_focus"):
		if not _terrain_focus and not _is_terrain_edit_active():
			return
		_set_terrain_focus(not _terrain_focus)
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("item_menu"):
		_toggle_item_menu()
		get_viewport().set_input_as_handled()
