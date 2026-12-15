class_name StringLights
extends Node3D
## Strings of bulbs hung between points (a garden's string lights): a sagging cable, a bulb every
## BULB_SPACING along it and one light a span, none casting shadows. They come on after dusk
## while a DayCycle runs, and stay dark by day and in a mode without one.

## Real metres (times the scale): the bulbs' spacing and size, the cable's thickness, and how far
## a span sags in the middle for each metre of its length.
const BULB_SPACING: float = 0.3
const BULB_RADIUS: float = 0.035
const CABLE_RADIUS: float = 0.006
const SAG_PER_METRE: float = 0.08
const CABLE_SEGMENTS: int = 12
const WARM := Color(1.0, 0.82, 0.55)
const CABLE_COLOR := Color(0.08, 0.08, 0.08)
## The bulbs' glow when lit, a span's light, and the daylight they come on under.
const GLOW: float = 3.0
const LIGHT_ENERGY: float = 1.4
const LIT_BELOW: float = 0.4
## How often (seconds) they look at the time.
const CHECK_SECONDS: float = 1.0

var _bulb_material: StandardMaterial3D
var _lights: Array[OmniLight3D] = []
var _lit: bool = true
var _wait: float = 0.0


## Lights along spans (each {"from", "to"}, world points) at a scale (world metres per real one).
static func create(spans: Array, scale: float) -> StringLights:
	var lights := StringLights.new()
	lights.name = "StringLights"
	lights._build(spans, scale)
	lights._set_lit(false)
	return lights


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = CHECK_SECONDS
	var cycle: DayCycle = get_tree().get_first_node_in_group(DayCycle.GROUP) as DayCycle
	var lit: bool = cycle != null and cycle.daylight() < LIT_BELOW
	if lit != _lit:
		_set_lit(lit)


func _build(spans: Array, scale: float) -> void:
	_bulb_material = StandardMaterial3D.new()
	_bulb_material.albedo_color = WARM
	_bulb_material.emission_enabled = true
	_bulb_material.emission = WARM
	var cable := SurfaceTool.new()
	cable.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bulbs: Array[Vector3] = []
	for span: Dictionary in spans:
		var from: Vector3 = span["from"]
		var to: Vector3 = span["to"]
		var length: float = from.distance_to(to)
		var sag: float = SAG_PER_METRE * length
		var previous: Vector3 = from
		for segment: int in range(1, CABLE_SEGMENTS + 1):
			var point: Vector3 = _hanging(from, to, sag, float(segment) / CABLE_SEGMENTS)
			_rod(cable, previous, point, CABLE_RADIUS * scale)
			previous = point
		var count: int = maxi(int(length / (BULB_SPACING * scale)), 1)
		for index: int in count:
			bulbs.append(
				_hanging(from, to, sag, (index + 0.5) / count) + Vector3.DOWN * BULB_RADIUS * scale
			)
		var light := OmniLight3D.new()
		light.name = "SpanLight"
		light.light_color = WARM
		light.light_energy = LIGHT_ENERGY
		light.omni_range = length * 0.7 + 1.5 * scale
		light.omni_attenuation = 1.2
		light.shadow_enabled = false
		light.position = _hanging(from, to, sag, 0.5) + Vector3.DOWN * 0.1 * scale
		add_child(light)
		_lights.append(light)
	var wire_material := StandardMaterial3D.new()
	wire_material.albedo_color = CABLE_COLOR
	wire_material.roughness = 0.7
	var wire := MeshInstance3D.new()
	wire.name = "Cable"
	wire.mesh = cable.commit()
	wire.material_override = wire_material
	wire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(wire)
	var sphere := SphereMesh.new()
	sphere.radius = BULB_RADIUS * scale
	sphere.height = BULB_RADIUS * 2.4 * scale
	sphere.radial_segments = 8
	sphere.rings = 4
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = sphere
	multimesh.instance_count = bulbs.size()
	for index: int in bulbs.size():
		multimesh.set_instance_transform(index, Transform3D(Basis(), bulbs[index]))
	var drawn := MultiMeshInstance3D.new()
	drawn.name = "Bulbs"
	drawn.multimesh = multimesh
	drawn.material_override = _bulb_material
	drawn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(drawn)


func _set_lit(lit: bool) -> void:
	_lit = lit
	_bulb_material.emission_energy_multiplier = GLOW if lit else 0.0
	_bulb_material.albedo_color = WARM if lit else WARM.darkened(0.45)
	for light: OmniLight3D in _lights:
		light.visible = lit


## A point a share of the way along a span, hanging in a curve `sag` under the straight line at
## its middle.
static func _hanging(from: Vector3, to: Vector3, sag: float, share: float) -> Vector3:
	return from.lerp(to, share) + Vector3.DOWN * sag * 4.0 * share * (1.0 - share)


## A six-sided rod between two points.
static func _rod(tool: SurfaceTool, from: Vector3, to: Vector3, radius: float) -> void:
	var axis: Vector3 = (to - from).normalized()
	var side: Vector3 = (
		axis.cross(Vector3.RIGHT if absf(axis.x) < 0.9 else Vector3.FORWARD).normalized()
	)
	var other: Vector3 = axis.cross(side).normalized()
	for index: int in 6:
		var first: float = TAU * index / 6.0
		var second: float = TAU * (index + 1) / 6.0
		var near: Vector3 = (side * cos(first) + other * sin(first)) * radius
		var far: Vector3 = (side * cos(second) + other * sin(second)) * radius
		var normal: Vector3 = (near + far).normalized()
		for corner: Vector3 in [
			from + near, from + far, to + near, to + near, from + far, to + far
		]:
			tool.set_normal(normal)
			tool.add_vertex(corner)
