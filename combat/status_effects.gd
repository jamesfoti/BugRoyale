class_name StatusEffects
extends Node
## What a bite or a web leaves on a body after the hit itself: venom (damage every half second
## for a while) and a slow (the body's speeds cut to a share until it wears off). Added to a
## body the first time something afflicts it (StatusEffects.on) and cleared when the body dies,
## so a respawn starts clean. Only the authority decides: a client's copy does nothing.

## Something took hold of this body: &"venom" or &"slow" (a mode tells the player).
signal afflicted(kind: StringName)

const NODE_NAME: String = "StatusEffects"
const VENOM: StringName = &"venom"
const SLOW: StringName = &"slow"
## Venom hurts in pulses this far apart.
const PULSE_SECONDS: float = 0.5

var _venom_per_second: float = 0.0
var _venom_left: float = 0.0
var _venom_source: Node
var _pulse_left: float = 0.0
## The share of its speed the body is held to (1 when not slowed), and for how much longer.
var _slow_share: float = 1.0
var _slow_left: float = 0.0


## The effects of a body, added if it has none yet; null for anything that is not a fighter's
## body (a hornet, an egg).
static func on(body: Node) -> StatusEffects:
	if not (body is FighterBody) or not is_instance_valid(body):
		return null
	var effects: StatusEffects = body.get_node_or_null(NODE_NAME) as StatusEffects
	if effects == null:
		effects = StatusEffects.new()
		effects.name = NODE_NAME
		body.add_child(effects)
	return effects


func _ready() -> void:
	var health: Damageable = get_parent().get_node_or_null("Damageable") as Damageable
	if health != null:
		health.died.connect(clear)


## Venom: `per_second` damage for `seconds`, credited to `source`. A second dose while one runs
## keeps the stronger of the two and starts the time again.
func poison(per_second: float, seconds: float, source: Node = null) -> void:
	if not Authority.is_host() or per_second <= 0.0 or seconds <= 0.0:
		return
	var fresh: bool = _venom_left <= 0.0
	_venom_per_second = maxf(per_second, _venom_per_second if not fresh else 0.0)
	_venom_left = seconds
	_venom_source = source
	if fresh:
		_pulse_left = PULSE_SECONDS
		afflicted.emit(VENOM)


## A slow: the body moves at `share` of its speed for `seconds`. While one holds, another only
## makes it last longer (the first one's share stays).
func slow(share: float, seconds: float) -> void:
	if not Authority.is_host() or seconds <= 0.0 or share <= 0.0 or share >= 1.0:
		return
	if _slow_left > 0.0:
		_slow_left = maxf(_slow_left, seconds)
		return
	_slow_share = share
	_slow_left = seconds
	(get_parent() as FighterBody).scale_speed(_slow_share)
	afflicted.emit(SLOW)


func is_poisoned() -> bool:
	return _venom_left > 0.0


func is_slowed() -> bool:
	return _slow_left > 0.0


## Everything off at once (the body died, or the match wants it clean).
func clear() -> void:
	_venom_left = 0.0
	_venom_per_second = 0.0
	_venom_source = null
	_end_slow()


func _physics_process(delta: float) -> void:
	if not Authority.is_host():
		return
	if _slow_left > 0.0:
		_slow_left -= delta
		if _slow_left <= 0.0:
			_end_slow()
	if _venom_left <= 0.0:
		return
	_venom_left -= delta
	_pulse_left -= delta
	if _pulse_left > 0.0:
		return
	_pulse_left += PULSE_SECONDS
	var health: Damageable = get_parent().get_node_or_null("Damageable") as Damageable
	if health != null:
		var source: Node = _venom_source if is_instance_valid(_venom_source) else null
		health.apply_damage(_venom_per_second * PULSE_SECONDS, source)


func _end_slow() -> void:
	if _slow_share < 1.0:
		(get_parent() as FighterBody).scale_speed(1.0 / _slow_share)
	_slow_share = 1.0
	_slow_left = 0.0
