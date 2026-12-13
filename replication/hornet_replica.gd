class_name HornetReplica
extends Node3D
## A copy of a host's hornet on another machine (CharacterReplicas). On the host a flock flies
## its birds and draws them all as one batch; a copy is one bird drawn on its own, the same
## drone mesh (or cone) at the same place on it, gliding to where the host has it, tumbling as
## the host's does once it is shot down.

var _mesh_offset: Transform3D = Transform3D.IDENTITY
var _target: Transform3D = Transform3D.IDENTITY
var _glide: bool = true
var _dead: bool = false
var _drawn: MeshInstance3D


## A copy from a hornet's replica_spawn (unparented).
static func make_replica(spawn: Dictionary) -> HornetReplica:
	var hornet := HornetReplica.new()
	var scene_path: String = str(spawn.get("scene", ""))
	var mesh: Mesh = null
	if not scene_path.is_empty() and ResourceLoader.exists(scene_path):
		mesh = BirdFlock.drone_mesh_from(load(scene_path) as PackedScene)
	if mesh == null:
		mesh = BirdFlock.cone_mesh()
	hornet._mesh_offset = spawn.get("offset", Transform3D.IDENTITY)
	hornet._drawn = MeshInstance3D.new()
	hornet._drawn.name = "Drone"
	hornet._drawn.mesh = mesh
	hornet._drawn.transform = hornet._mesh_offset
	hornet.add_child(hornet._drawn)
	return hornet


func replica_state() -> Dictionary:
	return {"transform": global_transform, "dead": _dead}


func apply_replica_state(shown: Dictionary, glide: bool) -> void:
	_glide = glide
	_target = shown.get("transform", global_transform)
	_dead = bool(shown.get("dead", _dead))
	if not glide or not is_inside_tree():
		global_transform = _target


func _process(delta: float) -> void:
	global_transform = CharacterReplicas.glide_toward(global_transform, _target, delta, _glide)
