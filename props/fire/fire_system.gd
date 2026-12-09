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
## and once burning up it may set light to the plants whose flames would nearly touch its own,
## so a fire walks through a lawn or a bed and dies where the plants stand apart. In the open
## the wind (the Weather's) drives it: further and faster downwind, hardly at all upwind, and
## in a strong wind embers carry it a few plants' lengths downwind. Bugs in the flames are
## burnt. While it rains nothing in the open catches, and what burns there goes out within a
## second or two; under a roof or underground a fire burns on. A plant standing in water does
## not burn.
##
## The flames run on every machine (as the liquids do, peers may see a fire take a slightly
## different path); the burns to bugs are the host's. Burrow saves what burnt (export_state).

const FUEL_GROUP: StringName = &"fuel"
const SOURCE_GROUP: StringName = &"fire_source"
const GROUP: StringName = &"fire_system"
## Seconds a plant burns (more for a big one: BURN_PER_METRE a metre of its flame's radius).
const BURN_SECONDS_MIN: float = 5.0
const BURN_SECONDS_MAX: float = 8.0
const BURN_PER_METRE: float = 0.15
## How a fire spreads: a plant that catches takes SPREAD_WARMUP seconds to burn up, then every
## SPREAD_EVERY seconds it may light each unburnt plant whose flame comes within SPREAD_REACH
## times the smaller of the two flames' radii of its flame's edge (about as far as a flame is
## tall; the smaller, so a big plant burning does not light grass far across the yard), each
## with SPREAD_CHANCE. So a fire walks from plant to plant where they grow close and stops
## where they stand apart.
const SPREAD_WARMUP: float = 1.5
const SPREAD_EVERY: float = 1.0
const SPREAD_CHANCE: float = 0.3
const SPREAD_REACH: float = 2.5
## Wind (the weather's, 0 to 1 strong; only in the open) drives a fire: downwind the reach is
## stretched by up to WIND_REACH times its strength and the chance raised, upwind the reach
## shrinks by up to WIND_UPWIND times and the chance drops. From EMBER_WIND on, a burning plant
## may throw an ember downwind (up to EMBER_CHANCE each time it spreads, in a gale) that lands
## EMBER_MIN to EMBER_MAX times its flame's radius away, scattered EMBER_SCATTER of that to the
## side, and lights the plant it falls on. The flames and smoke lean FLAME_LEAN with the wind.
const WIND_REACH: float = 2.0
const WIND_UPWIND: float = 0.6
const EMBER_WIND: float = 0.45
const EMBER_CHANCE: float = 0.2
const EMBER_MIN: float = 3.0
const EMBER_MAX: float = 8.0
const EMBER_SCATTER: float = 0.3
const FLAME_LEAN: float = 3.0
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
## The wind now (the weather's), across the ground.
var _wind: Vector3 = Vector3.ZERO
var _flame_mesh: QuadMesh
## Flames and smoke out in the wind, and under shelter.
var _flame_process: ParticleProcessMaterial
var _still_flame_process: ParticleProcessMaterial
var _flame_material: StandardMaterial3D
var _smoke_process: ParticleProcessMaterial
var _still_smoke_process: ParticleProcessMaterial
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


## Lights the fuel within a radius of a point, each with a chance; the plants lit. Nothing in
## the open catches in the rain.
func ignite(at: Vector3, radius: float, chance: float = 1.0) -> int:
	var raining: bool = is_raining()
	var lit: int = 0
	for provider: Node in get_tree().get_nodes_in_group(FUEL_GROUP):
		for fuel: Dictionary in provider.call("fuel_near", at, radius):
			if _rng.randf() < chance and _catch(provider, fuel, raining):
				lit += 1
	return lit


## Whether it is raining on the map (a Weather says so).
func is_raining() -> bool:
	var weather: Node = _weather()
	return weather != null and bool(weather.call("is_raining"))


## The wind now, across the ground (its length its strength, 0 to 1); none without a Weather.
func get_wind() -> Vector3:
	var weather: Node = _weather()
	if weather == null or not weather.has_method("get_wind"):
		return Vector3.ZERO
	return weather.call("get_wind")


## Whether rain and wind reach a point: not under a roof or underground (the Weather says).
func is_in_the_open(at: Vector3) -> bool:
	var weather: Node = _weather()
	if weather == null or not weather.has_method("is_sheltered"):
		return true
	return not bool(weather.call("is_sheltered", at))


func _weather() -> Node:
	return get_tree().get_first_node_in_group(Atmosphere.WEATHER_GROUP)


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
	_wind = get_wind()
	_source_left -= delta
	if _source_left <= 0.0:
		_source_left = SOURCE_EVERY
		_light_from_sources()
	_lean_flames()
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
## (spent, in the rain, wet, or too much is burning already).
func _catch(provider: Node, fuel: Dictionary, raining: bool) -> bool:
	if _burning.size() >= MAX_BURNING:
		return false
	var at: Vector3 = fuel["at"]
	var size: float = fuel["size"]
	var open: bool = is_in_the_open(at)
	if (raining and open) or _in_water(at, size):
		return false
	provider.call("burn_fuel", fuel["key"])
	var flame := Flame.new()
	flame.at = at
	flame.size = size
	flame.open = open
	flame.left = _rng.randf_range(BURN_SECONDS_MIN, BURN_SECONDS_MAX) + size * BURN_PER_METRE
	flame.spread_left = SPREAD_WARMUP + _rng.randf_range(0.0, SPREAD_EVERY)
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
		var rained_on: bool = raining and flame.open
		flame.left -= delta * (RAIN_QUENCH if rained_on else 1.0)
		if flame.left <= 0.0:
			_undraw(flame)
			continue
		still.append(flame)
		flame.spread_left -= delta
		if flame.spread_left <= 0.0 and not rained_on:
			flame.spread_left = SPREAD_EVERY
			spreading.append(flame)
		if flame.light != null:
			flame.light.light_energy = 3.0 + 1.0 * sin(flame.left * 19.0) * sin(flame.left * 7.1)
	_burning = still
	for flame: Flame in spreading:
		_spread(flame, raining)
	_hand_out_lights()


## A burning plant may light the plants whose flames come near its own: within SPREAD_REACH
## times the smaller flame's size of its flame's edge, further downwind and less far upwind;
## and in a strong wind it may throw an ember.
func _spread(flame: Flame, raining: bool) -> void:
	var wind: Vector3 = _wind if flame.open else Vector3.ZERO
	var strength: float = minf(wind.length(), 1.0)
	var downwind: Vector3 = wind.normalized() if strength > 0.001 else Vector3.ZERO
	var farthest: float = flame.size * (1.0 + SPREAD_REACH * (1.0 + WIND_REACH * strength))
	for provider: Node in get_tree().get_nodes_in_group(FUEL_GROUP):
		for fuel: Dictionary in provider.call("fuel_near", flame.at, farthest):
			var size: float = fuel["size"]
			var toward: Vector3 = (fuel["at"] as Vector3) - flame.at
			var across := Vector3(toward.x, 0.0, toward.z)
			var along: float = across.normalized().dot(downwind) if across.length() > 0.001 else 0.0
			var push: float = strength * along
			var stretch: float = 1.0 + (WIND_REACH if push > 0.0 else WIND_UPWIND) * push
			var reach: float = minf(flame.size, size) * SPREAD_REACH * stretch
			if toward.length() - flame.size - size > reach:
				continue
			if _rng.randf() < SPREAD_CHANCE * (1.0 + push):
				_catch(provider, fuel, raining)
	var ember_chance: float = EMBER_CHANCE * inverse_lerp(EMBER_WIND, 1.0, strength)
	if strength >= EMBER_WIND and _rng.randf() < ember_chance:
		_throw_ember(flame, downwind, raining)


## An ember carried downwind from a burning plant lights the plant it falls on, if any.
func _throw_ember(flame: Flame, downwind: Vector3, raining: bool) -> void:
	var side := Vector3(-downwind.z, 0.0, downwind.x)
	var distance: float = flame.size * _rng.randf_range(EMBER_MIN, EMBER_MAX)
	var scatter: float = distance * _rng.randf_range(-EMBER_SCATTER, EMBER_SCATTER)
	var landing: Vector3 = flame.at + downwind * distance + side * scatter
	for provider: Node in get_tree().get_nodes_in_group(FUEL_GROUP):
		for fuel: Dictionary in provider.call("fuel_near", landing, flame.size * 0.5):
			if _catch(provider, fuel, raining):
				return


## The flames and smoke out in the open lean with the wind.
func _lean_flames() -> void:
	if _flame_process == null:
		return
	_flame_process.gravity = Vector3.UP + _wind * FLAME_LEAN
	_smoke_process.gravity = Vector3.UP * 0.4 + _wind * FLAME_LEAN * 0.6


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
	emitter.process_material = _flame_process if flame.open else _still_flame_process
	var smoke: GPUParticles3D = emitter.get_child(0)
	smoke.process_material = _smoke_process if flame.open else _still_smoke_process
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
	_still_flame_process = _flame_process.duplicate()
	_still_smoke_process = _smoke_process.duplicate()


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
	## Out under the sky, where the rain and the wind reach it.
	var open: bool = true
	var emitter: GPUParticles3D
	var light: OmniLight3D
