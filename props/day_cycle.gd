class_name DayCycle
extends Node
## Day and night over a loaded map. The clock runs on every machine (the host's snapshot keeps
## them together); the map's sun swings from dawn to dusk, and the sky, the ambient light and a
## plain-colour background dim with it. After dark a faint moon lights the ground from the other
## side. Modes read daylight() and hear dusk and dawn. Underground the light fades: every
## frame the cycle casts rays from the camera over the upper hemisphere, and the share that
## reach open air without touching the ground is how much sky the camera has; the sun and the
## ambient light dim with it, down to a floor, so a deep tunnel is dark and a torch matters.
##
## The map's own resources are left alone: the environment, its sky and the sky material are
## duplicated before anything is changed, so the main menu's sky stays bright.

signal dusk
signal dawn

## The group a cycle joins, for what lights up after dark (StringLights).
const GROUP: StringName = &"day_cycle"
## Seconds of daylight, then of night, in one cycle.
const DAY_SECONDS: float = 300.0
const NIGHT_SECONDS: float = 180.0
const CYCLE_SECONDS: float = DAY_SECONDS + NIGHT_SECONDS
## Ambient light and the sky fade over this long either side of dusk and dawn.
const TWILIGHT_SECONDS: float = 30.0
## The sun (and the moon) are at full strength this high above the horizon (sine of elevation).
const HORIZON_FADE: float = 0.2
const MOON_ENERGY: float = 0.07
const MOON_COLOR := Color(0.55, 0.65, 0.95)
## How dark ambient light and a plain background get at the bottom of the night.
const NIGHT_AMBIENT: float = 0.3
const NIGHT_BACKGROUND: float = 0.18
const NIGHT_SKY := Color(0.03, 0.04, 0.09)
const SKY_COLOR_PARAMETERS: Array[String] = [
	"sky_top_color", "sky_horizon_color", "ground_glow_color"
]
## The sky probe: how far a ray goes looking for open air, the share of rays that must get
## there for full light, how dark it gets with none, and how fast the light eases between
## the two (so a step through the entrance is a fade, not a flick).
const SKY_RAY_LENGTH: float = 45.0
const SKY_OPEN: float = 0.35
const SKY_DARK_FLOOR: float = 0.07
const SKY_FADE_PER_SECOND: float = 2.0
## Things in a ray's way that are not ground (glass, a lid, props) it looks past at most.
const SKY_LOOK_PAST: int = 4
## Rays per ring and each ring's elevation above the horizon, plus one straight up.
const SKY_RINGS: Array = [[8, 15.0], [8, 45.0], [4, 75.0]]
## Under full cloud (overcast 1, see Weather): the share of the sun and of the ambient light
## left, and the grey the sky turns. A lightning flash (flash 1) adds this much ambient light
## and whitens the sky this far.
const OVERCAST_SUN: float = 0.25
const OVERCAST_AMBIENT: float = 0.6
const OVERCAST_SKY := Color(0.36, 0.39, 0.43)
const FLASH_AMBIENT: float = 2.5
const FLASH_SKY: float = 0.7

## Runs the clock faster (headless smoke tests); 1 is real time.
static var speed: float = 1.0

## Seconds into the cycle: 0 is dawn, DAY_SECONDS is dusk.
var time: float = DAY_SECONDS * 0.25
var running: bool = true
## How much cloud covers the sky (0 clear, 1 a storm's), and a lightning flash's light (1 at
## the strike, fading). Set by the Weather.
var overcast: float = 0.0
var flash: float = 0.0

var _sun: DirectionalLight3D
var _sun_energy: float = 1.0
var _sun_color: Color = Color.WHITE
var _sun_east: Vector3 = Vector3.RIGHT
var _sun_north: Vector3 = Vector3.FORWARD
var _environment: Environment
var _ambient_energy: float = 1.0
var _background: Color = Color.BLACK
var _sky_material: ShaderMaterial
var _sky_colors: Dictionary = {}
var _was_night: bool = false
## Share of the probe's rays that reach open air, eased.
var _sky: float = 1.0
var _sky_rays: PackedVector3Array = sky_fan()


func _enter_tree() -> void:
	add_to_group(GROUP)


func _process(delta: float) -> void:
	if running:
		advance(delta * speed)
	_probe_sky(delta)
	_apply()


# --- The clock -----------------------------------------------------------------------------------


## Moves the clock on and reports what it crossed: 1 for dusk, 2 for dawn, 0 for neither.
func advance(seconds: float) -> int:
	time = fposmod(time + seconds, CYCLE_SECONDS)
	var night: bool = is_night()
	var crossed: int = 0
	if night and not _was_night:
		crossed = 1
		dusk.emit()
	elif _was_night and not night:
		crossed = 2
		dawn.emit()
	_was_night = night
	return crossed


## Sets the clock (a saved world, a host's snapshot) without ringing dusk or dawn.
func set_time(seconds: float) -> void:
	time = fposmod(seconds, CYCLE_SECONDS)
	_was_night = is_night()


func is_night() -> bool:
	return is_night_at(time)


func daylight() -> float:
	return daylight_at(time)


static func is_night_at(seconds: float) -> bool:
	return fposmod(seconds, CYCLE_SECONDS) >= DAY_SECONDS


## 1 by day, 0 by night, eased through the twilight around dusk and dawn.
static func daylight_at(seconds: float) -> float:
	var t: float = fposmod(seconds, CYCLE_SECONDS)
	var half: float = TWILIGHT_SECONDS * 0.5
	var after_dusk: float = smoothstep(DAY_SECONDS - half, DAY_SECONDS + half, t)
	# Dawn sits at both ends of the cycle: past midnight, t counts down to it from below zero.
	var midnight: float = DAY_SECONDS + NIGHT_SECONDS * 0.5
	var since_dawn: float = t if t < midnight else t - CYCLE_SECONDS
	var after_dawn: float = smoothstep(-half, half, since_dawn)
	return minf(1.0 - after_dusk, after_dawn)


## Seconds until the next dusk (by day) or dawn (by night).
static func seconds_to_change_at(seconds: float) -> float:
	var t: float = fposmod(seconds, CYCLE_SECONDS)
	return (DAY_SECONDS - t) if t < DAY_SECONDS else (CYCLE_SECONDS - t)


## How bright the sun and ambient light are for a camera that sees this share of the sky:
## full from SKY_OPEN up, SKY_DARK_FLOOR with none.
static func enclosed_light(sky_share: float) -> float:
	return lerpf(SKY_DARK_FLOOR, 1.0, clampf(sky_share / SKY_OPEN, 0.0, 1.0))


## The probe's ray directions: rings at SKY_RINGS' elevations and one straight up.
static func sky_fan() -> PackedVector3Array:
	var fan := PackedVector3Array([Vector3.UP])
	for ring: Array in SKY_RINGS:
		var count: int = int(ring[0])
		var elevation: float = deg_to_rad(float(ring[1]))
		for index: int in count:
			var azimuth: float = TAU * index / count
			fan.append(
				Vector3(
					cos(elevation) * cos(azimuth), sin(elevation), cos(elevation) * sin(azimuth)
				)
			)
	return fan


## "4:05": minutes and seconds.
static func clock_text(seconds: float) -> String:
	var whole: int = maxi(ceili(seconds), 0)
	return "%d:%02d" % [floori(whole / 60.0), whole % 60]


## Where the sun is from the ground (unit vector): on the east horizon at dawn, overhead at
## midday, on the west horizon at dusk and below the ground through the night.
static func sun_direction_at(seconds: float, east: Vector3, north: Vector3) -> Vector3:
	var t: float = fposmod(seconds, CYCLE_SECONDS)
	var angle: float
	if t < DAY_SECONDS:
		angle = PI * t / DAY_SECONDS
	else:
		angle = PI + PI * (t - DAY_SECONDS) / NIGHT_SECONDS
	# A touch of north keeps the sun off the zenith, so the light always has a horizontal
	# component to aim along.
	return (east * cos(angle) + Vector3.UP * sin(angle) + north * 0.3).normalized()


# --- The map -------------------------------------------------------------------------------------


## Finds the map's sun and environment and takes copies of what the cycle will change.
func attach(scene_root: Node) -> void:
	for node: Node in scene_root.find_children("*", "DirectionalLight3D", true, false):
		var light: DirectionalLight3D = node as DirectionalLight3D
		if _sun == null or light.get_parent() == scene_root:
			_sun = light
	if _sun != null:
		_sun_energy = _sun.light_energy
		_sun_color = _sun.light_color
		var toward_sun: Vector3 = _sun.global_basis.z
		var flat: Vector3 = Vector3(toward_sun.x, 0.0, toward_sun.z)
		_sun_east = flat.normalized() if flat.length() > 0.01 else Vector3.RIGHT
		_sun_north = _sun_east.cross(Vector3.UP).normalized()
	var environments: Array[Node] = scene_root.find_children("*", "WorldEnvironment", true, false)
	if environments.is_empty() or (environments[0] as WorldEnvironment).environment == null:
		return
	var world_environment: WorldEnvironment = environments[0] as WorldEnvironment
	_environment = world_environment.environment.duplicate() as Environment
	world_environment.environment = _environment
	_ambient_energy = _environment.ambient_light_energy
	_background = _environment.background_color
	if _environment.sky != null and _environment.sky.sky_material is ShaderMaterial:
		var sky: Sky = _environment.sky.duplicate() as Sky
		_sky_material = sky.sky_material.duplicate() as ShaderMaterial
		sky.sky_material = _sky_material
		_environment.sky = sky
		for parameter: String in SKY_COLOR_PARAMETERS:
			var value: Variant = _sky_material.get_shader_parameter(parameter)
			if value is Color:
				_sky_colors[parameter] = value


## Counts the camera's rays that reach open air without touching the ground and eases _sky
## toward that share. Only the terrain's own ground counts: a roof over the whole map (the
## terrarium's glass lid), a mushroom cap or a log is not a tunnel, and is looked past.
func _probe_sky(delta: float) -> void:
	if not is_inside_tree():
		return
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null or not camera.is_inside_tree():
		return
	var space: PhysicsDirectSpaceState3D = camera.get_world_3d().direct_space_state
	var worlds: Array[ChunkedTerrainWorld] = MapInfo.terrain_worlds(get_tree())
	var from: Vector3 = camera.global_position
	var open: int = 0
	for direction: Vector3 in _sky_rays:
		if _reaches_open_air(space, from, from + direction * SKY_RAY_LENGTH, worlds):
			open += 1
	var share: float = float(open) / _sky_rays.size()
	_sky = move_toward(_sky, share, SKY_FADE_PER_SECOND * delta)


## Whether a ray meets none of the terrain's ground. Anything else on the terrain layer in its
## way is looked past, SKY_LOOK_PAST of them at most. A map with no terrain world counts every
## hit as ground.
static func _reaches_open_air(
	space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3, worlds: Array[ChunkedTerrainWorld]
) -> bool:
	var query := PhysicsRayQueryParameters3D.create(from, to, MapInfo.TERRAIN_LAYER)
	for _look: int in SKY_LOOK_PAST + 1:
		# A roof or a wall of the terrain's own is no ground: it is looked through.
		var hit: Dictionary = TerrainStructures.cast_past_structures(space, query)
		if hit.is_empty():
			return true
		if worlds.is_empty():
			return false
		var collider: Node = hit.get("collider") as Node
		for world: ChunkedTerrainWorld in worlds:
			if collider != null and world.is_ancestor_of(collider):
				return false
		var past: Array[RID] = query.exclude
		past.append(hit.get("rid"))
		query.exclude = past
	return false


func _apply() -> void:
	var light: float = daylight()
	var shade: float = enclosed_light(_sky)
	var sun_direction: Vector3 = sun_direction_at(time, _sun_east, _sun_north)
	if _sun != null and is_instance_valid(_sun):
		var sun_up: float = clampf(sun_direction.y / HORIZON_FADE, 0.0, 1.0)
		var moon_up: float = clampf(-sun_direction.y / HORIZON_FADE, 0.0, 1.0)
		var toward: Vector3 = sun_direction if sun_direction.y >= 0.0 else -sun_direction
		_sun.look_at(_sun.global_position - toward, Vector3.UP)
		var clouded: float = lerpf(1.0, OVERCAST_SUN, overcast)
		_sun.light_energy = (_sun_energy * sun_up + MOON_ENERGY * moon_up) * shade * clouded
		_sun.light_color = _sun_color.lerp(MOON_COLOR, moon_up)
	if _environment != null:
		_environment.ambient_light_energy = (
			_ambient_energy
			* (
				lerpf(NIGHT_AMBIENT, 1.0, light) * lerpf(1.0, OVERCAST_AMBIENT, overcast)
				+ flash * FLASH_AMBIENT
			)
			* shade
		)
		if _environment.background_mode == Environment.BG_COLOR:
			_environment.background_color = _background * lerpf(NIGHT_BACKGROUND, 1.0, light)
	if _sky_material != null:
		_sky_material.set_shader_parameter("sun_direction", sun_direction)
		for parameter: String in _sky_colors:
			var day_color: Color = (_sky_colors[parameter] as Color).lerp(OVERCAST_SKY, overcast)
			var sky_color: Color = NIGHT_SKY.lerp(day_color, light)
			_sky_material.set_shader_parameter(
				parameter, sky_color.lerp(Color.WHITE, flash * FLASH_SKY)
			)
