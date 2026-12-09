class_name FuelGrid
extends RefCounted
## What can burn, filed on a grid so a fire finds its neighbours without looking at every plant
## on the map. Each entry is a key (its owner's own: an instance number, a pair), the point it
## burns at (the middle of its leaves) and how big its flame is (a radius in world metres). An
## entry burnt or dug out is spent and found no more.

var _cell: float = 16.0
## Vector2i -> PackedInt32Array of entry numbers.
var _cells: Dictionary = {}
var _keys: Array = []
var _points: PackedVector3Array = PackedVector3Array()
var _sizes: PackedFloat32Array = PackedFloat32Array()
var _spent: PackedByteArray = PackedByteArray()
var _number_of: Dictionary = {}
var _largest: float = 0.0


## A grid of cells this many metres across (about the reach of a fire's spread).
func _init(cell_size: float = 16.0) -> void:
	_cell = maxf(cell_size, 1.0)


func add(key: Variant, at: Vector3, size: float) -> void:
	var number: int = _keys.size()
	_keys.append(key)
	_points.append(at)
	_sizes.append(size)
	_spent.append(0)
	_number_of[key] = number
	_largest = maxf(_largest, size)
	var cell: Vector2i = _cell_of(at)
	var filed: PackedInt32Array = _cells.get(cell, PackedInt32Array())
	filed.append(number)
	_cells[cell] = filed


## The fuel not yet spent whose flame would reach within `reach` of a point (its own size
## counts): [{"key", "at", "size"}].
func near(at: Vector3, reach: float) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	var span: int = ceili((reach + _largest) / _cell)
	var middle: Vector2i = _cell_of(at)
	for cell_x: int in range(middle.x - span, middle.x + span + 1):
		for cell_z: int in range(middle.y - span, middle.y + span + 1):
			var filed: Variant = _cells.get(Vector2i(cell_x, cell_z))
			if filed == null:
				continue
			for number: int in filed as PackedInt32Array:
				if _spent[number] != 0:
					continue
				if _points[number].distance_to(at) > reach + _sizes[number]:
					continue
				found.append({"key": _keys[number], "at": _points[number], "size": _sizes[number]})
	return found


## Marks an entry spent (burnt, dug out); false when it was spent already or is not here.
func spend(key: Variant) -> bool:
	var number: Variant = _number_of.get(key)
	if number == null or _spent[int(number)] != 0:
		return false
	_spent[int(number)] = 1
	return true


func is_spent(key: Variant) -> bool:
	var number: Variant = _number_of.get(key)
	return number == null or _spent[int(number)] != 0


func size() -> int:
	return _keys.size()


func _cell_of(at: Vector3) -> Vector2i:
	return Vector2i(floori(at.x / _cell), floori(at.z / _cell))
