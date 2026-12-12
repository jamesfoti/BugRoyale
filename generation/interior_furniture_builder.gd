class_name InteriorFurnitureBuilder
extends RefCounted
## Builds recognizable furniture from simple box primitives: each piece is a list of parts (a
## box's size and middle in the piece's own metres, its colour, what it is made of), built as
## meshes with colliders (build) or as the terrain's own solids, so it digs like the ground
## (solids).

## What a part is made of, unless it says otherwise.
const DEFAULT_KIND: TerrainMaterials.Kind = TerrainMaterials.Kind.WOOD


static func build(
	placement: InteriorRoomFurniture.Placement, furniture_scale: float = 1.0
) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 1
	body.position = placement.position
	body.rotation.y = placement.rotation_y
	body.name = InteriorRoomFurniture.FurnitureType.keys()[placement.furniture_type]
	var mesh_scale: float = maxf(furniture_scale, 0.1)
	for part: Dictionary in parts(placement.furniture_type):
		_add_box(body, part["size"], part["position"], part["color"], part["collides"])
	if mesh_scale != 1.0:
		body.scale = Vector3.ONE * mesh_scale
	return body


## A piece as terrain solids (TerrainStructures.box, turned with the piece), in world metres at
## `furniture_scale` world metres a piece metre. A part on the floor reaches `lap` into it, and
## a part under another (a leg, a bed's frame) reaches `lap` up into it, so no lip is left
## where they join (see TerrainStructures.overlap).
static func solids(
	placement: InteriorRoomFurniture.Placement, furniture_scale: float, lap: float
) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var turn := Basis(Vector3.UP, placement.rotation_y)
	for part: Dictionary in parts(placement.furniture_type):
		var size: Vector3 = (part["size"] as Vector3) * furniture_scale
		var middle: Vector3 = (part["position"] as Vector3) * furniture_scale
		var low: float = middle.y - size.y * 0.5
		var high: float = middle.y + size.y * 0.5
		if is_zero_approx(low):
			low -= lap
		if part.get("under", false):
			high += lap
		size.y = high - low
		middle.y = (low + high) * 0.5
		var color: Color = part["color"]
		var box: Dictionary = TerrainStructures.box(
			size, placement.position + turn * middle, part.get("kind", DEFAULT_KIND), color
		)
		box["basis"] = turn
		result.append(box)
	return result


## A piece's parts: {size, position (its middle), color, collides, kind (TerrainMaterials,
## wood by default), under (a part another stands on)}, in the piece's own metres, its floor at
## y = 0.
static func parts(furniture_type: InteriorRoomFurniture.FurnitureType) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	match furniture_type:
		InteriorRoomFurniture.FurnitureType.COUCH:
			_couch(result)
		InteriorRoomFurniture.FurnitureType.ARMCHAIR:
			_armchair(result)
		InteriorRoomFurniture.FurnitureType.COFFEE_TABLE:
			_table_with_legs(
				result, Vector3(1.1, 0.08, 0.7), 0.35, Color(0.35, 0.25, 0.15), 0.12, 0.05
			)
		InteriorRoomFurniture.FurnitureType.DINING_TABLE:
			_table_with_legs(
				result, Vector3(1.6, 0.08, 0.9), 0.75, Color(0.4, 0.28, 0.18), 0.14, 0.07
			)
		InteriorRoomFurniture.FurnitureType.CHAIR, InteriorRoomFurniture.FurnitureType.DESK_CHAIR:
			_chair(result)
		InteriorRoomFurniture.FurnitureType.BED:
			_bed(result)
		InteriorRoomFurniture.FurnitureType.DESK:
			_table_with_legs(
				result, Vector3(1.3, 0.08, 0.65), 0.75, Color(0.42, 0.3, 0.2), 0.12, 0.06
			)
		InteriorRoomFurniture.FurnitureType.DRESSER:
			_part(result, Vector3(1.0, 0.9, 0.45), Vector3(0.0, 0.45, 0.0), Color(0.4, 0.3, 0.22))
		InteriorRoomFurniture.FurnitureType.BOOKSHELF:
			_part(result, Vector3(0.9, 1.8, 0.35), Vector3(0.0, 0.9, 0.0), Color(0.35, 0.25, 0.18))
		InteriorRoomFurniture.FurnitureType.COUNTER:
			_part(result, Vector3(2.0, 0.9, 0.6), Vector3(0.0, 0.45, 0.0), Color(0.75, 0.75, 0.78))
		InteriorRoomFurniture.FurnitureType.ISLAND:
			_part(result, Vector3(1.2, 0.9, 0.8), Vector3(0.0, 0.45, 0.0), Color(0.7, 0.7, 0.72))
		InteriorRoomFurniture.FurnitureType.TOILET:
			_part(
				result,
				Vector3(0.45, 0.4, 0.6),
				Vector3(0.0, 0.2, 0.0),
				Color(0.92, 0.92, 0.94),
				true,
				TerrainMaterials.Kind.PORCELAIN
			)
		InteriorRoomFurniture.FurnitureType.SINK:
			_part(
				result,
				Vector3(0.6, 0.85, 0.45),
				Vector3(0.0, 0.425, 0.0),
				Color(0.88, 0.88, 0.9),
				true,
				TerrainMaterials.Kind.PORCELAIN
			)
		InteriorRoomFurniture.FurnitureType.TUB:
			_part(
				result,
				Vector3(1.5, 0.55, 0.75),
				Vector3(0.0, 0.275, 0.0),
				Color(0.9, 0.9, 0.92),
				true,
				TerrainMaterials.Kind.PORCELAIN
			)
		InteriorRoomFurniture.FurnitureType.TV_STAND:
			_tv_stand(result)
		InteriorRoomFurniture.FurnitureType.FLOOR_LAMP:
			_floor_lamp(result)
		InteriorRoomFurniture.FurnitureType.RUG:
			_part(
				result,
				Vector3(2.0, 0.02, 1.4),
				Vector3(0.0, 0.01, 0.0),
				Color(0.55, 0.35, 0.3),
				false,
				TerrainMaterials.Kind.FABRIC
			)
	return result


static func _part(
	result: Array[Dictionary],
	size: Vector3,
	position: Vector3,
	color: Color,
	collides: bool = true,
	kind: TerrainMaterials.Kind = DEFAULT_KIND,
	under: bool = false
) -> void:
	(
		result
		. append(
			{
				"size": size,
				"position": position,
				"color": color,
				"collides": collides,
				"kind": kind,
				"under": under,
			}
		)
	)


static func _add_box(
	parent: Node3D, size: Vector3, position: Vector3, color: Color, add_collision: bool = true
) -> void:
	var mesh_instance := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh_instance.mesh = box
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	mesh_instance.material_override = material
	mesh_instance.position = position
	parent.add_child(mesh_instance)
	if add_collision:
		var collision := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		collision.shape = shape
		collision.position = position
		parent.add_child(collision)


static func _four_legs(
	result: Array[Dictionary],
	footprint_x: float,
	footprint_z: float,
	leg_height: float,
	inset: float,
	leg_size: float,
	color: Color
) -> void:
	if leg_height <= 0.05:
		return
	var offset_x: float = footprint_x * 0.5 - inset
	var offset_z: float = footprint_z * 0.5 - inset
	var leg_dim := Vector3(leg_size, leg_height, leg_size)
	var leg_y: float = leg_height * 0.5
	for x_sign: float in [-1.0, 1.0]:
		for z_sign: float in [-1.0, 1.0]:
			_part(
				result,
				leg_dim,
				Vector3(x_sign * offset_x, leg_y, z_sign * offset_z),
				color,
				true,
				DEFAULT_KIND,
				true
			)


static func _table_with_legs(
	result: Array[Dictionary],
	top_size: Vector3,
	top_center_y: float,
	color: Color,
	leg_inset: float = 0.1,
	leg_size: float = 0.06
) -> void:
	_part(result, top_size, Vector3(0.0, top_center_y, 0.0), color)
	var leg_height: float = top_center_y - top_size.y * 0.5
	_four_legs(
		result, top_size.x, top_size.z, leg_height, leg_inset, leg_size, color.darkened(0.08)
	)


static func _couch(result: Array[Dictionary]) -> void:
	var fabric := TerrainMaterials.Kind.FABRIC
	_part(
		result,
		Vector3(2.2, 0.45, 0.9),
		Vector3(0.0, 0.225, 0.0),
		Color(0.45, 0.35, 0.55),
		true,
		fabric
	)
	_part(
		result,
		Vector3(2.2, 0.55, 0.2),
		Vector3(0.0, 0.55, -0.35),
		Color(0.42, 0.32, 0.52),
		true,
		fabric
	)


static func _armchair(result: Array[Dictionary]) -> void:
	var fabric := TerrainMaterials.Kind.FABRIC
	_part(
		result, Vector3(0.9, 0.4, 0.9), Vector3(0.0, 0.2, 0.0), Color(0.5, 0.4, 0.35), true, fabric
	)
	_part(
		result,
		Vector3(0.9, 0.5, 0.15),
		Vector3(0.0, 0.45, -0.38),
		Color(0.48, 0.38, 0.33),
		true,
		fabric
	)


static func _chair(result: Array[Dictionary]) -> void:
	var color := Color(0.38, 0.28, 0.2)
	var seat_size := Vector3(0.45, 0.05, 0.45)
	var seat_y: float = 0.45
	_part(result, seat_size, Vector3(0.0, seat_y, 0.0), color)
	_four_legs(
		result,
		seat_size.x,
		seat_size.z,
		seat_y - seat_size.y * 0.5,
		0.05,
		0.04,
		color.darkened(0.08)
	)
	_part(result, Vector3(0.45, 0.5, 0.08), Vector3(0.0, 0.7, -0.2), color)


static func _bed(result: Array[Dictionary]) -> void:
	var mattress_color := Color(0.85, 0.85, 0.9)
	var frame_color := Color(0.55, 0.45, 0.4)
	var leg_color := frame_color.darkened(0.1)
	var leg_height: float = 0.12
	var leg_size: float = 0.08
	var base_thickness: float = 0.08
	var mattress_size := Vector3(1.6, 0.35, 2.1)
	var frame_size := Vector3(mattress_size.x - 0.12, base_thickness, mattress_size.z - 0.12)
	var frame_y: float = leg_height + base_thickness * 0.5
	var mattress_y: float = leg_height + base_thickness + mattress_size.y * 0.5

	_four_legs(result, frame_size.x, frame_size.z, leg_height, 0.04, leg_size, leg_color)
	_part(result, frame_size, Vector3(0.0, frame_y, 0.0), frame_color, true, DEFAULT_KIND, true)
	_part(
		result,
		mattress_size,
		Vector3(0.0, mattress_y, 0.0),
		mattress_color,
		true,
		TerrainMaterials.Kind.FABRIC
	)
	_part(
		result,
		Vector3(1.6, 0.6, 0.15),
		Vector3(0.0, mattress_y + 0.25, -mattress_size.z * 0.5 + 0.075),
		frame_color
	)


static func _tv_stand(result: Array[Dictionary]) -> void:
	var color := Color(0.2, 0.2, 0.22)
	_table_with_legs(result, Vector3(1.4, 0.06, 0.4), 0.45, color, 0.12, 0.05)
	_part(
		result,
		Vector3(1.2, 0.7, 0.06),
		Vector3(0.0, 0.75, -0.05),
		Color(0.08, 0.08, 0.1),
		false,
		TerrainMaterials.Kind.SHEET_METAL
	)


static func _floor_lamp(result: Array[Dictionary]) -> void:
	_part(
		result,
		Vector3(0.08, 1.6, 0.08),
		Vector3(0.0, 0.8, 0.0),
		Color(0.25, 0.25, 0.28),
		false,
		TerrainMaterials.Kind.SHEET_METAL
	)
	_part(
		result,
		Vector3(0.35, 0.2, 0.35),
		Vector3(0.0, 1.5, 0.0),
		Color(0.95, 0.9, 0.75),
		false,
		TerrainMaterials.Kind.FABRIC
	)
