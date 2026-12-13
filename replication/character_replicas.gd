class_name CharacterReplicas
extends Node3D
## Every character a player can see, kept the same on every machine. On the host, each one
## (every bug, the queen and her eggs, the mouse, every hornet) is in GROUP and describes itself:
## its kind, what a copy is built from (replica_spawn) and how it stands now (replica_state).
## snapshot() gathers them, one entry an id. On a client, apply() takes such a snapshot and keeps
## a copy of each character under this node: built when its id first comes, moved and posed
## from each snapshot (gliding toward where the host has it), freed when its id stops coming.
## A copy runs no mind of its own: no AI, no physics of its own, no decisions; what it does is
## what the host's character did.
##
## The network is not built yet; when it is, the host sends snapshot() and each client hands it
## to apply(). Until then a mirror (inert) checks the round trip beside the host's own
## characters: copies on no collision layer, in no gameplay group and not running (posed by
## each apply, not animating between), so nothing on the host takes them for the real thing
## and they cost the host nothing between checks.
##
## A character class joins in by:
##   - joining GROUP when it is not a copy (`replica` false) and answering replica_kind(),
##     replica_spawn() -> Dictionary and replica_state() -> Dictionary;
##   - a static make_replica(spawn) building an unparented copy (`replica` true), listed in
##     _build;
##   - apply_replica_state(state, glide), and the copy's replica_state() answering the same as
##     the host's for what it was given (the round trip the tests and the smoke test check).

const GROUP: StringName = &"replicated"
const ID_META: StringName = &"replica_id"
## A copy farther than this from where the host has it jumps there instead of gliding.
const SNAP_DISTANCE: float = 8.0
## How fast a copy closes on where the host has it (per second, exponential).
const GLIDE_RATE: float = 18.0

static var _next_id: int = 1

## A mirror beside the host's own characters: copies collide with nothing and join no group.
var inert: bool = false
## Copies glide toward each snapshot (false: they jump there at once).
var glide: bool = true
## This machine's own fighter (Fighter.id) is never copied: its player moves it. 0 for none.
var own_fighter_id: int = 0
## Where a fighter's copy comes from (the map's PlayerSpawner); found in the scene when null.
var spawner: PlayerSpawner

## id -> the copy, and id -> its kind.
var _copies: Dictionary = {}
var _kinds: Dictionary = {}


## The host's characters now: id -> {"kind", "spawn", "state"}.
static func snapshot(tree: SceneTree) -> Dictionary:
	var out: Dictionary = {}
	for node: Node in tree.get_nodes_in_group(GROUP):
		if not node.is_inside_tree() or node.is_queued_for_deletion():
			continue
		out[id_of(node)] = {
			"kind": node.call("replica_kind"),
			"spawn": node.call("replica_spawn"),
			"state": node.call("replica_state"),
		}
	return out


## A character's id: the same for it in every snapshot (given the first time it is asked).
static func id_of(node: Node) -> int:
	if not node.has_meta(ID_META):
		node.set_meta(ID_META, _next_id)
		_next_id += 1
	return int(node.get_meta(ID_META))


## Where a copy should be after a frame of gliding toward the host's transform: straight there
## when gliding is off or it is far off.
static func glide_toward(
	from: Transform3D, to: Transform3D, delta: float, glide_on: bool = true
) -> Transform3D:
	if not glide_on or from.origin.distance_to(to.origin) > SNAP_DISTANCE:
		return to
	return from.interpolate_with(to, 1.0 - exp(-GLIDE_RATE * delta))


## Brings the copies in line with a host's snapshot. Returns how many copies it built.
func apply(characters: Dictionary) -> int:
	var built: int = 0
	for id: int in _copies.keys():
		if not characters.has(id) or not is_instance_valid(_copies[id]):
			_drop(id)
	for id: int in characters:
		var entry: Dictionary = characters[id]
		var kind: StringName = entry.get("kind", &"")
		var spawn: Dictionary = entry.get("spawn", {})
		if own_fighter_id > 0 and int(spawn.get("fighter_id", 0)) == own_fighter_id:
			continue
		var copy: Node3D = _copies.get(id) as Node3D
		if copy == null or _kinds.get(id) != kind:
			_drop(id)
			copy = _build(kind, spawn)
			if copy == null:
				continue
			copy.name = "%s%d" % [String(kind).to_pascal_case(), id]
			add_child(copy)
			built += 1
			_copies[id] = copy
			_kinds[id] = kind
			if inert:
				_make_inert(copy)
			# A new copy starts where the host has it, not gliding in from the origin.
			copy.call("apply_replica_state", entry.get("state", {}), false)
		copy.call("apply_replica_state", entry.get("state", {}), glide)
		if inert:
			# Back in play turns a body's collision and processing back on.
			copy.process_mode = Node.PROCESS_MODE_DISABLED
			if copy is CollisionObject3D:
				(copy as CollisionObject3D).collision_layer = 0
	return built


## The copy of a character (null when there is none).
func copy_of(id: int) -> Node3D:
	var copy: Node3D = _copies.get(id) as Node3D
	return copy if copy != null and is_instance_valid(copy) else null


func copy_count() -> int:
	return _copies.size()


## What differs between a snapshot and the copies (each copy's own replica_state against the
## host's): an empty list when every character the host has is copied exactly.
func differences(characters: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	for id: int in characters:
		var entry: Dictionary = characters[id]
		var spawn: Dictionary = entry.get("spawn", {})
		if own_fighter_id > 0 and int(spawn.get("fighter_id", 0)) == own_fighter_id:
			continue
		var copy: Node3D = copy_of(id)
		if copy == null:
			out.append("%s %d: no copy" % [entry.get("kind"), id])
			continue
		var shown: Dictionary = copy.call("replica_state")
		var wanted: Dictionary = entry.get("state", {})
		for key: String in wanted:
			if not _same(wanted[key], shown.get(key)):
				out.append(
					(
						"%s %d: %s is %s, host has %s"
						% [entry.get("kind"), id, key, shown.get(key), wanted[key]]
					)
				)
	for id: int in _copies:
		if not characters.has(id):
			out.append("%s %d: copied but gone on the host" % [_kinds[id], id])
	return out


func _build(kind: StringName, spawn: Dictionary) -> Node3D:
	match kind:
		FighterBody.REPLICA_KIND:
			return FighterBody.make_replica(spawn, _spawner())
		Mouse.REPLICA_KIND:
			return Mouse.make_replica(spawn)
		Rat.RAT_KIND:
			return Rat.make_rat_replica(spawn)
		Frog.REPLICA_KIND:
			return Frog.make_replica(spawn)
		Mole.REPLICA_KIND:
			return Mole.make_replica(spawn)
		Robin.REPLICA_KIND:
			return Robin.make_replica(spawn)
		Cat.REPLICA_KIND:
			return Cat.make_replica(spawn)
		QueenAnt.REPLICA_KIND:
			return QueenAnt.make_replica(spawn)
		AntEgg.REPLICA_KIND:
			return AntEgg.make_replica(spawn)
		Bird.REPLICA_KIND:
			return HornetReplica.make_replica(spawn)
	push_warning("[CharacterReplicas] No copy for a %s." % kind)
	return null


func _drop(id: int) -> void:
	var copy: Variant = _copies.get(id)
	if copy != null and is_instance_valid(copy):
		(copy as Node).queue_free()
	_copies.erase(id)
	_kinds.erase(id)


func _spawner() -> PlayerSpawner:
	if spawner == null and is_inside_tree():
		var found: Array[Node] = get_tree().root.find_children("*", "PlayerSpawner", true, false)
		spawner = found[0] as PlayerSpawner if not found.is_empty() else null
	return spawner


## Out of the game beside the host's own: no collision and no group, the copy and all under it.
static func _make_inert(node: Node) -> void:
	if node is CollisionObject3D:
		(node as CollisionObject3D).collision_layer = 0
		(node as CollisionObject3D).collision_mask = 0
	for group: StringName in node.get_groups():
		node.remove_from_group(group)
	for child: Node in node.get_children():
		_make_inert(child)


static func _same(left: Variant, right: Variant) -> bool:
	if left is Transform3D and right is Transform3D:
		return (left as Transform3D).is_equal_approx(right)
	if left is Vector3 and right is Vector3:
		return (left as Vector3).is_equal_approx(right)
	if left is Quaternion and right is Quaternion:
		return (left as Quaternion).is_equal_approx(right)
	if (left is float or left is int) and (right is float or right is int):
		return is_equal_approx(float(left), float(right))
	return left == right
