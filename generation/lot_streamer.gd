class_name LotStreamer
extends Node
## Streams what stands on the map (the lot's crawlspace, house and garden; HouseBuilder hands
## them over) the way the terrain streams its ground, round the players. Each part is built once
## while the world loads (a garden takes most of a second to build, far too long while playing)
## and is then switched on and off by distance:
##
## - out of the local player's view (VIEW round the player or the camera), a part is hidden:
##   nothing of it is drawn;
## - with no fighter near it either (in that view, or BODY_REACH round any other fighter), it is
##   switched off too: it does not process, and its colliders leave the physics world.
##
## A part switched off keeps its place in the tree, its groups and its state (what burnt, what
## was dug), so a world's save and a dig there still reach it. The home lot never switches off
## (the colony, the queen and the farm live there); out of view it is only hidden. Inside a
## crawlspace, the clutter (debris, pipes, ducts, mushrooms, bulbs) shows only within
## INTERIOR_VIEW of the camera or the player: from further out it is out of sight under the house.
##
## Past the view nothing on the map is drawn, part by part or not: every mesh under the map (the
## terrain's chunks too, as they come) gets a visibility range from the camera ending at the
## view plus half its own size. What stands there (ground round other bugs, trees, the house's
## far side) is all haze, but the haze is one colour and the sky is not: drawn, it showed as pale
## shapes against the sky.

## Seconds between passes.
const EVERY: float = 0.1
## How far past its view (or reach) a part shown (or on) goes before it is hidden (or off): no
## flicker at the edge.
const KEEP: float = 96.0
## Round any fighter but the local player: where its body needs the structure to stand on.
const BODY_REACH: float = 64.0
## Round the camera and the local player: where a crawlspace's clutter shows.
const INTERIOR_VIEW: float = 160.0
const INTERIOR_NAMES: Array[StringName] = [
	&"Debris", &"Services", &"Mushrooms", &"Ductwork", &"Bulbs"
]
## How far into the full-detail ring the far ground reaches (world metres): no crack where they
## meet.
const FAR_OVERLAP: float = 4.0
## How long a pass may go on switching parts once it has switched one (microseconds): parts come
## and go over a few passes instead of all in one frame. The first pass switches them all.
const BUDGET_USEC: int = 4000

## The local view (world metres), the terrain's own: past it there is no ground to stand on.
var view: float = 672.0

var _parts: Array[Dictionary] = []
var _wait: float = 0.0
var _first: bool = true
var _cut_off: bool = false
var _cut_materials: Array[ShaderMaterial] = []


func _ready() -> void:
	get_tree().node_added.connect(_on_node_added)


## Adds a part to stream: a node standing over `rect` (world x/z). A home part never switches
## off. `interior` (world x/z), when it has an area, is where the part's crawlspace clutter lies.
func add_part(node: Node3D, rect: Rect2, home: bool = false, interior: Rect2 = Rect2()) -> void:
	(
		_parts
		. append(
			{
				"node": node,
				"rect": rect,
				"home": home,
				"interior": interior,
				"shown": true,
				"on": true,
				"inside": true,
				"mode": node.process_mode,
			}
		)
	)


## How many parts are shown, and how many are on: for a summary line and tests.
func counts() -> Vector2i:
	var shown: int = 0
	var on: int = 0
	for part: Dictionary in _parts:
		shown += int(part["shown"])
		on += int(part["on"])
	return Vector2i(shown, on)


func _process(delta: float) -> void:
	_follow_camera()
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = EVERY
	var near: Array[Vector2] = []
	var others: Array[Vector2] = []
	for node: Node in get_tree().get_nodes_in_group(&"fighter"):
		var body: Node3D = node as Node3D
		if body == null or not body.is_inside_tree():
			continue
		var at := Vector2(body.global_position.x, body.global_position.z)
		if _is_local(body):
			near.append(at)
		else:
			others.append(at)
	if near.is_empty():
		return
	if not _cut_off:
		# Once play is on (the view is the terrain's by then): what is there now; what comes
		# later is cut off as it is added.
		_cut_off = true
		_find_cut_materials()
		var map: Node = get_parent()
		if map != null:
			for node: Node in map.find_children("*", "GeometryInstance3D", true, false):
				cut_off(node as GeometryInstance3D)
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera != null:
		near.append(Vector2(camera.global_position.x, camera.global_position.z))
	stream(near, others)


## One pass: `near` are the local player's points (its body, the camera), `others` every other
## fighter's (world x/z). Parts coming on or into view go first, nearest first; then those going.
func stream(near: Array[Vector2], others: Array[Vector2]) -> void:
	var changes: Array = []
	for part: Dictionary in _parts:
		var node: Node3D = part["node"]
		if not is_instance_valid(node):
			continue
		var rect: Rect2 = part["rect"]
		var from_view: float = _nearest(rect, near)
		var shown: bool = from_view <= view + (KEEP if part["shown"] else 0.0)
		var on: bool = (
			shown
			or bool(part["home"])
			or _nearest(rect, others) <= BODY_REACH + (KEEP if part["on"] else 0.0)
		)
		if shown != bool(part["shown"]) or on != bool(part["on"]):
			var coming: bool = (shown and not part["shown"]) or (on and not part["on"])
			changes.append([0 if coming else 1, from_view, part, shown, on])
		var interior: Rect2 = part["interior"]
		if interior.has_area():
			var inside: bool = (
				_nearest(interior, near) <= INTERIOR_VIEW + (KEEP if part["inside"] else 0.0)
			)
			# Hidden clutter is hidden again every pass: a crawlspace rebuilt builds it shown.
			if inside != bool(part["inside"]) or not inside:
				part["inside"] = inside
				_show_interior(node, inside)
	changes.sort_custom(
		func(left: Array, right: Array) -> bool:
			return left[0] < right[0] or (left[0] == right[0] and float(left[1]) < float(right[1]))
	)
	var started: int = Time.get_ticks_usec()
	for change: Array in changes:
		if not _first and Time.get_ticks_usec() - started > BUDGET_USEC:
			break
		_switch(change[2], change[3], change[4])
	_first = false


func _switch(part: Dictionary, shown: bool, on: bool) -> void:
	var node: Node3D = part["node"]
	part["shown"] = shown
	part["on"] = on
	node.process_mode = part["mode"] if on else Node.PROCESS_MODE_DISABLED
	node.visible = shown


## The ground and the plants stop drawing at the view from the camera, per pixel
## (view_cut.gdshaderinc's draw_distance and draw_origin): the terrains' materials, and the
## plants' under each part's "Plants" (the garden's, tiled too coarsely to cut off whole; the
## toon style has made them shader materials by the time play starts).
func _follow_camera() -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return
	for material: ShaderMaterial in _cut_materials:
		material.set_shader_parameter(&"draw_origin", camera.global_position)


## The materials cut off at the view (_follow_camera), once play is on.
func _find_cut_materials() -> void:
	var materials: Array = []
	for terrain: ChunkedTerrainWorld in MapInfo.terrain_worlds(get_tree()):
		materials.append(terrain.terrain_material)
	for part: Dictionary in _parts:
		var plants: Node = (part["node"] as Node).get_node_or_null(^"Plants")
		if plants == null:
			continue
		for child: Node in plants.get_children():
			if child is GeometryInstance3D and not child.is_in_group(TiledMultiMesh.FAR_GROUP):
				materials.append((child as GeometryInstance3D).material_override)
	for material: Variant in materials:
		_take_cut_material(material as ShaderMaterial)
	# The far detail (the plants' far tiles): only past the full-detail ring.
	for far_node: Node in get_tree().get_nodes_in_group(TiledMultiMesh.FAR_GROUP):
		if far_node is GeometryInstance3D:
			_take_far_material((far_node as GeometryInstance3D).material_override as ShaderMaterial)
	# The far ground: everything past the full-detail ring, a few metres into it so no crack
	# shows where they meet.
	for terrain: ChunkedTerrainWorld in MapInfo.terrain_worlds(get_tree()):
		if not terrain.lod_enabled or not terrain.stream_surface:
			continue
		_take_far_material(terrain.get_lod_material() as ShaderMaterial)
		_take_far_material(terrain.get_lod_water_material() as ShaderMaterial)


## A far detail's material: drawn only past the full-detail ring (a few metres into it, so no
## crack shows where they meet), out to the map's end.
func _take_far_material(far: ShaderMaterial) -> void:
	if far == null or _cut_materials.has(far):
		return
	far.set_shader_parameter(&"draw_distance", 0.0)
	far.set_shader_parameter(&"draw_from", maxf(view - FAR_OVERLAP, 1.0))
	_cut_materials.append(far)


func _take_cut_material(material: ShaderMaterial) -> void:
	if material == null or material.shader == null or _cut_materials.has(material):
		return
	for uniform: Dictionary in material.shader.get_shader_uniform_list():
		if uniform["name"] == "draw_distance":
			material.set_shader_parameter(&"draw_distance", view)
			_cut_materials.append(material)
			return


## Ends a mesh's drawing at the view plus half its size (from the camera to its middle), unless
## it ends nearer already. A mesh with no size yet is left as it is.
func cut_off(shown: GeometryInstance3D) -> void:
	if not is_instance_valid(shown) or not shown.is_inside_tree():
		return
	var half: float
	var terrain: ChunkedTerrainWorld = shown.get_parent() as ChunkedTerrainWorld
	if terrain != null and String(shown.name).begins_with("Lod_"):
		# The far ground and water: drawn out to the map's end (their shader leaves out the
		# near ring).
		return
	if shown.is_in_group(TiledMultiMesh.FAR_GROUP):
		return
	if shown is TerrainChunk:
		if terrain == null:
			return
		half = terrain.get_chunk_world_extent() * sqrt(3.0) * 0.5
	elif terrain != null and String(shown.name).begins_with("Cluster_"):
		# A block of the terrain's chunks: its whole span, whatever it holds now (it is
		# stitched again as its chunks come and go). The ground's shader cuts it off at the
		# view exactly (_follow_camera).
		half = terrain.get_chunk_world_extent() * ChunkedTerrainWorld.CLUSTER_SPAN * sqrt(3.0) * 0.5
	else:
		var bounds: AABB = shown.global_transform * shown.get_aabb()
		if not bounds.has_volume() and not bounds.has_surface():
			return
		half = bounds.size.length() * 0.5
	var end: float = view + half
	if shown.visibility_range_end <= 0.0 or shown.visibility_range_end > end:
		shown.visibility_range_end = end


func _on_node_added(node: Node) -> void:
	if not _cut_off or not node is GeometryInstance3D:
		return
	var map: Node = get_parent()
	if map != null and map.is_ancestor_of(node):
		# Next frame: its mesh is set by then.
		cut_off.call_deferred(node)


func _show_interior(node: Node3D, inside: bool) -> void:
	for child_name: StringName in INTERIOR_NAMES:
		var child: Node3D = node.get_node_or_null(NodePath(child_name)) as Node3D
		if child != null:
			child.visible = inside


## The distance (x/z) from a rectangle to the nearest of some points: 0 inside it; INF for none.
static func _nearest(rect: Rect2, points: Array[Vector2]) -> float:
	var nearest: float = INF
	for point: Vector2 in points:
		var out_x: float = maxf(maxf(rect.position.x - point.x, point.x - rect.end.x), 0.0)
		var out_z: float = maxf(maxf(rect.position.y - point.y, point.y - rect.end.y), 0.0)
		nearest = minf(nearest, Vector2(out_x, out_z).length())
	return nearest


## The terrain's own test: a body says whether it is the local player, or is in "player".
static func _is_local(body: Node3D) -> bool:
	var local: Variant = body.get(&"is_local")
	if local is bool:
		return local
	return body.is_in_group(&"player")
