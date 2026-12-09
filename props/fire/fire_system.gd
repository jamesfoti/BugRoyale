class_name FireSystem
extends Node
## Fire in the vegetation. Whatever grows on a map that can burn is filed by its owner (the
## garden's plants and lawn, the terrarium's moss, ferns and leaves, Burrow's crops): a node in
## FUEL_GROUP answers fuel_near(point, reach) with the fuel there not yet burnt, and burn_fuel(key)
## chars one. Things that are alight (a lit torch, a burning gas jet or pool) are in SOURCE_GROUP
## and give get_fire_reach() (Vector4: where, and a radius; 0 when not burning); a blast lights
## what is round it (ignite_at). Fuel in reach of something alight catches now and then.
##
## A plant that catches is charred at once and burns for a few seconds, a flame its own size,
## and while it burns it may set light to the fuel within its reach, so a fire runs through a
## lawn or a bed and dies where the plants stand too far apart. Bugs in the flames are burnt.
## While it rains nothing catches, and what is burning goes out within a second or two; a
## plant standing in water does not burn.
##
## The flames run on every machine (as the liquids do, peers may see a fire take a slightly
## different path); the burns to bugs are the host's. Burrow saves what burnt (export_state).

const FUEL_GROUP: StringName = &"fuel"
const SOURCE_GROUP: StringName = &"fire_source"
const GROUP: StringName = &"fire_system"
## Seconds a plant burns (more for a big one: BURN_PER_METRE a metre of its flame's radius).
const BURN_SECONDS_MIN: float = 4.0
const BURN_SECONDS_MAX: float = 7.0
const BURN_PER_METRE: float = 0.15
## How a fire spreads: every SPREAD_EVERY seconds a burning plant may light each unburnt plant
## within its reach (SPREAD_REACH times its flame's radius, plus SPREAD_EXTRA metres), each
## with SPREAD_CHANCE.
const SPREAD_EVERY: float = 0.6
const SPREAD_CHANCE: float = 0.3
const SPREAD_REACH: float = 1.5
const SPREAD_EXTRA: float = 4.0
## How often things alight are looked at, and the chance a plant in their reach catches each time.
const SOURCE_EVERY: float = 0.25
const SOURCE_CHANCE: float = 0.3
## While it rains a burning plant burns down this many times faster.
const RAIN_QUENCH: float = 6.0
## Burns to whatever stands in a flame: damage a second, dealt every BURN_EVERY seconds.
const BURN_DAMAGE: float = 8.0
const BURN_EVERY: float = 0.25
## The most plants burning at once (more do not catch until some burn out), the most of them
## drawn with flames, and with a light.
const MAX_BURNING: int = 400
const MAX_DRAWN: int = 72
const MAX_LIGHTS: int = 6
const FLAME_COLOR := Color(1.0, 0.6, 0.25)

## Plants burning: [Flame].
var _burning: Array[Flame] = []
var _source_left: float = 0.0
var _burn_left: float = 0.0
var _rng := RandomNumberGenerator.new()
var _map: MapInfo
## Flame emitters and lights not in use.
var _spare_emitters: Array[GPUParticles3D] = []
var _spare_lights: Array[OmniLight3D] = []
var _drawn: int = 0
var _lit: int = 0
## A save's burnt fuel by owner (fuel_name -> keys), charred again once each owner is ready.
var _to_restore: Dictionary = {}
var _restore_left: float = 0.0
var _flame_mesh: QuadMesh
var _flame_process: ParticleProcessMaterial
var _flame_material: StandardMaterial3D
var _smoke_process: ParticleProcessMaterial
var _smoke_material: StandardMaterial3D


## Gives a map its fire (the GameMode adds one to every match).
static func attach(scene_root: Node, map: MapInfo) -> FireSystem:
	var system := FireSystem.new()
	system.name = "FireSystem"
	system._map = map
	scene_root.add_child(system)
	return system


## The fire system of a scene tree, or null.
static func find(tree: SceneTree) -> FireSystem:
	return tree.get_first_node_in_group(GROUP) as FireSystem if tree != null else null


## Lights the fuel within a radius of a point (a blast), each with a chance; the plants lit.
static func ignite_at(tree: SceneTree, at: Vector3, radius: float, chance: float = 1.0) -> int:
	var system: FireSystem = find(tree)
	return system.ignite(at, radius, chance) if system != null else 0


func _ready() -> void:
	add_to_group(GROUP)
	_rng.randomize()


## Lights the fuel within a radius of a point, each with a chance; the plants lit. Nothing
## catches in the rain.
func ignite(at: Vector3, radius: float, chance: float = 1.0) -> int:
	if is_raining():
		return 0
	var lit: int = 0
	for provider: Node in get_tree().get_nodes_in_group(FUEL_GROUP):
		for fuel: Dictionary in provider.call("fuel_near", at, radius):
			if _rng.randf() < chance and _catch(provider, fuel):
				lit += 1
	return lit


## Whether it is raining on the map (a Weather says so).
func is_raining() -> bool:
	var weather: Node = get_tree().get_first_node_in_group(Atmosphere.WEATHER_GROUP)
	return weather != null and bool(weather.call("is_raining"))


func burning_count() -> int:
	return _burning.size()


## Where the plants burning now are, for probes and the minimap.
func burning_points() -> PackedVector3Array:
	var points := PackedVector3Array()
	for flame: Flame in _burning:
		points.append(flame.at)
	return points


func _process(delta: float) -> void:
	var raining: bool = is_raining()
	_source_left -= delta
	if _source_left <= 0.0:
		_source_left = SOURCE_EVERY
		if not raining:
			_light_from_sources()
	_burn(delta, raining)
	if Authority.is_host():
		_burn_left -= delta
		if _burn_left <= 0.0:
			_burn_left = BURN_EVERY
			_burn_what_stands_in_flames()
	_restore_left -= delta
	if _restore_left <= 0.0 and not _to_restore.is_empty():
		_restore_left = 1.0
		_restore_burnt()


## Fuel in reach of anything alight may catch.
func _light_from_sources() -> void:
	for source: Node in get_tree().get_nodes_in_group(SOURCE_GROUP):
		var reach: Vector4 = source.call("get_fire_reach")
		if reach.w <= 0.0:
			continue
		ignite(Vector3(reach.x, reach.y, reach.z), reach.w, SOURCE_CHANCE)


## A piece of fuel catches: charred by its owner, and a flame over it. False when it would not
## (spent, wet, or too much is burning already).
func _catch(provider: Node, fuel: Dictionary) -> bool:
	if _burning.size() >= MAX_BURNING:
		return false
	var at: Vector3 = fuel["at"]
	var size: float = fuel["size"]
	if _in_water(at, size):
		return false
	provider.call("burn_fuel", fuel["key"])
	var flame := Flame.new()
	flame.at = at
	flame.size = size
	flame.left = _rng.randf_range(BURN_SECONDS_MIN, BURN_SECONDS_MAX) + size * BURN_PER_METRE
	flame.spread_left = _rng.randf_range(0.0, SPREAD_EVERY)
	_burning.append(flame)
	_draw(flame)
	return true


## Whether water stands round a plant's foot (within its flame's size under the point it burns at).
func _in_water(at: Vector3, size: float) -> bool:
	if _map == null:
		return false
	var terrain: ChunkedTerrainWorld = _map.editable_terrain()
	if terrain == null:
		return false
	var liquid: Dictionary = terrain.liquid_at(at)
	return int(liquid.get("kind", 0)) != 0 and float(liquid.get("depth", -INF)) > -size


## Burns the flames down, spreads them, and puts out the spent ones.
func _burn(delta: float, raining: bool) -> void:
	if _burning.is_empty():
		return
	var spreading: Array[Flame] = []
	var still: Array[Flame] = []
	for flame: Flame in _burning:
		flame.left -= delta * (RAIN_QUENCH if raining else 1.0)
		if flame.left <= 0.0:
			_undraw(flame)
			continue
		still.append(flame)
		flame.spread_left -= delta
		if flame.spread_left <= 0.0 and not raining:
			flame.spread_left = SPREAD_EVERY
			spreading.append(flame)
		if flame.light != null:
			flame.light.light_energy = 3.0 + 1.0 * sin(flame.left * 19.0) * sin(flame.left * 7.1)
	_burning = still
	for flame: Flame in spreading:
		ignite(flame.at, flame.size * SPREAD_REACH + SPREAD_EXTRA, SPREAD_CHANCE)
	_hand_out_lights()


## Whatever can be hurt standing in a flame (inside its radius across, from a little under its
## foot to its top) is burnt, by one flame at most each time.
func _burn_what_stands_in_flames() -> void:
	if _burning.is_empty():
		return
	for node: Node in get_tree().get_nodes_in_group(&"damageable"):
		var damageable: Damageable = node as Damageable
		if damageable == null or not damageable.is_alive():
			continue
		var target: Node3D = damageable.get_parent() as Node3D
		if target == null or not target.is_inside_tree():
			continue
		var spot: Vector3 = target.global_position
		for flame: Flame in _burning:
			if Vector2(spot.x - flame.at.x, spot.z - flame.at.z).length() > flame.size:
				continue
			if spot.y < flame.at.y - flame.size * 1.5 or spot.y > flame.at.y + flame.size:
				continue
			damageable.apply_damage(BURN_DAMAGE * BURN_EVERY, self)
			break


# --- Drawing ------------------------------------------------------------------------------------


## A flame and its smoke over a burning plant, while there are emitters to spare.
func _draw(flame: Flame) -> void:
	if _drawn >= MAX_DRAWN and _spare_emitters.is_empty():
		return
	var emitter: GPUParticles3D
	if _spare_emitters.is_empty():
		emitter = _make_emitter()
		_drawn += 1
	else:
		emitter = _spare_emitters.pop_back()
	# The emitter is built a metre across; its scale makes it the plant's size.
	emitter.scale = Vector3.ONE * maxf(flame.size, 0.5)
	emitter.global_position = flame.at - Vector3.UP * flame.size * 0.4
	emitter.visible = true
	emitter.emitting = true
	(emitter.get_child(0) as GPUParticles3D).emitting = true
	flame.emitter = emitter


func _undraw(flame: Flame) -> void:
	if flame.emitter != null:
		flame.emitter.emitting = false
		(flame.emitter.get_child(0) as GPUParticles3D).emitting = false
		_spare_emitters.append(flame.emitter)
		flame.emitter = null
	if flame.light != null:
		flame.light.visible = false
		_spare_lights.append(flame.light)
		flame.light = null


## The few lights go to the biggest flames drawn without one.
func _hand_out_lights() -> void:
	for flame: Flame in _burning:
		if flame.light != null or flame.emitter == null:
			continue
		var light: OmniLight3D
		if not _spare_lights.is_empty():
			light = _spare_lights.pop_back()
		elif _lit < MAX_LIGHTS:
			light = OmniLight3D.new()
			light.name = "FireLight"
			light.light_color = FLAME_COLOR
			light.shadow_enabled = false
			light.omni_attenuation = 1.2
			add_child(light)
			_lit += 1
		else:
			return
		light.omni_range = flame.size * 4.0 + 6.0
		light.global_position = flame.at + Vector3.UP * flame.size * 0.5
		light.visible = true
		flame.light = light


## A flame emitter a metre across, with a smoke emitter as its child (both in local space, so
## the node's scale sizes them).
func _make_emitter() -> GPUParticles3D:
	if _flame_mesh == null:
		_build_resources()
	var flames := GPUParticles3D.new()
	flames.name = "Flames"
	flames.amount = 28
	flames.lifetime = 0.8
	flames.local_coords = true
	flames.visibility_aabb = AABB(Vector3(-2.0, -1.0, -2.0), Vector3(4.0, 5.0, 4.0))
	flames.process_material = _flame_process
	flames.draw_pass_1 = _flame_mesh
	flames.material_override = _flame_material
	var smoke := GPUParticles3D.new()
	smoke.name = "Smoke"
	smoke.amount = 10
	smoke.lifetime = 2.6
	smoke.local_coords = true
	smoke.visibility_aabb = AABB(Vector3(-3.0, -1.0, -3.0), Vector3(6.0, 9.0, 6.0))
	smoke.process_material = _smoke_process
	smoke.draw_pass_1 = _flame_mesh
	smoke.material_override = _smoke_material
	flames.add_child(smoke)
	add_child(flames)
	return flames


func _build_resources() -> void:
	_flame_mesh = QuadMesh.new()
	_flame_mesh.size = Vector2(1.0, 1.0)
	_flame_process = ParticleProcessMaterial.new()
	_flame_process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	_flame_process.emission_sphere_radius = 0.6
	_flame_process.direction = Vector3.UP
	_flame_process.spread = 12.0
	_flame_process.initial_velocity_min = 1.2
	_flame_process.initial_velocity_max = 2.2
	_flame_process.gravity = Vector3(0.0, 1.0, 0.0)
	var scale_curve := Curve.new()
	scale_curve.add_point(Vector2(0.0, 0.6))
	scale_curve.add_point(Vector2(0.4, 1.0))
	scale_curve.add_point(Vector2(1.0, 0.2))
	var scale_texture := CurveTexture.new()
	scale_texture.curve = scale_curve
	_flame_process.scale_curve = scale_texture
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1.0, 0.78, 0.35, 1.0))
	ramp.set_color(1, Color(0.6, 0.08, 0.0, 0.0))
	ramp.add_point(0.35, Color(1.0, 0.45, 0.08, 0.9))
	ramp.add_point(0.7, Color(0.85, 0.22, 0.03, 0.5))
	var ramp_texture := GradientTexture1D.new()
	ramp_texture.gradient = ramp
	_flame_process.color_ramp = ramp_texture
	_flame_material = StandardMaterial3D.new()
	_flame_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_flame_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_flame_material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_flame_material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	_flame_material.vertex_color_use_as_albedo = true
	_flame_material.albedo_texture = GasJet._soft_dot()
	_flame_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_smoke_process = ParticleProcessMaterial.new()
	_smoke_process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	_smoke_process.emission_sphere_radius = 0.5
	_smoke_process.direction = Vector3.UP
	_smoke_process.spread = 15.0
	_smoke_process.initial_velocity_min = 1.2
	_smoke_process.initial_velocity_max = 1.8
	_smoke_process.gravity = Vector3(0.0, 0.4, 0.0)
	var smoke_curve := Curve.new()
	smoke_curve.add_point(Vector2(0.0, 0.8))
	smoke_curve.add_point(Vector2(1.0, 2.6))
	var smoke_scale := CurveTexture.new()
	smoke_scale.curve = smoke_curve
	_smoke_process.scale_curve = smoke_scale
	var smoke_ramp := Gradient.new()
	smoke_ramp.set_color(0, Color(0.25, 0.23, 0.22, 0.0))
	smoke_ramp.set_color(1, Color(0.35, 0.35, 0.36, 0.0))
	smoke_ramp.add_point(0.2, Color(0.22, 0.21, 0.2, 0.55))
	var smoke_ramp_texture := GradientTexture1D.new()
	smoke_ramp_texture.gradient = smoke_ramp
	_smoke_process.color_ramp = smoke_ramp_texture
	_smoke_material = StandardMaterial3D.new()
	_smoke_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_smoke_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_smoke_material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	_smoke_material.vertex_color_use_as_albedo = true
	_smoke_material.albedo_texture = GasJet._soft_dot()
	_smoke_material.cull_mode = BaseMaterial3D.CULL_DISABLED


# --- Saving --------------------------------------------------------------------------------------


## What burnt, by owner (fuel_name -> its burnt keys), for a world's save.
func export_state() -> Dictionary:
	var burnt: Dictionary = {}
	for provider: Node in get_tree().get_nodes_in_group(FUEL_GROUP):
		var keys: Array = provider.call("burnt_fuel")
		if not keys.is_empty():
			burnt[String(provider.call("fuel_name"))] = keys
	for owner_name: String in _to_restore:
		if not burnt.has(owner_name):
			burnt[owner_name] = _to_restore[owner_name]
	return {"burnt": burnt}


## A save's burnt fuel: charred again as each owner is ready (the garden builds after the map).
func import_state(state: Dictionary) -> void:
	_to_restore = (state.get("burnt", {}) as Dictionary).duplicate()
	_restore_left = 0.0


func _restore_burnt() -> void:
	for provider: Node in get_tree().get_nodes_in_group(FUEL_GROUP):
		var owner_name: String = String(provider.call("fuel_name"))
		if not _to_restore.has(owner_name) or not bool(provider.call("is_fuel_ready")):
			continue
		for key: Variant in _to_restore[owner_name]:
			provider.call("burn_fuel", key)
		_to_restore.erase(owner_name)


## One plant burning.
class Flame:
	var at: Vector3
	var size: float
	var left: float
	var spread_left: float
	var emitter: GPUParticles3D
	var light: OmniLight3D
