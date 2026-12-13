class_name RobinModel
extends GiantModel
## A robin's look, built from rounded shapes until it has a modelled one: a round olive-brown
## body with an orange-red breast and a pale belly, a round head with a thin dark beak and black
## eyes, a cocked tail, two thin legs and wings folded at its sides. Facing -Z, feet at the
## origin, world metres (about eighteen tall at 1:80). pose() moves it each frame: legs running
## with its pace, head bobbing, wings beating in flight (FLY), the head drawn back before a peck
## (CROUCH), on its side dead. strike() stabs the beak down at a point.

const BACK_COLOR := Color(0.42, 0.37, 0.27)
const BREAST_COLOR := Color(0.86, 0.38, 0.16)
const BELLY_COLOR := Color(0.9, 0.87, 0.8)
const BEAK_COLOR := Color(0.15, 0.13, 0.1)
const LEG_COLOR := Color(0.55, 0.42, 0.33)
const HIP_HEIGHT: float = 6.5
## A peck: how long the stab takes down and back.
const PECK_SECONDS: float = 0.3

var _body: Node3D
var _head: Node3D
var _wings: Array[Node3D] = []
var _legs: Array[Node3D] = []
var _tail: Node3D
var _time: float = 0.0
var _stride: float = 0.0
var _flap: float = 0.0
var _peck: float = -1.0
var _peck_dip: float = 1.0
var _draw_back: float = 0.0
var _roll: float = 0.0


func _init() -> void:
	var back: StandardMaterial3D = _material(BACK_COLOR, 0.85)
	var breast: StandardMaterial3D = _material(BREAST_COLOR, 0.8)
	var belly: StandardMaterial3D = _material(BELLY_COLOR, 0.85)
	var beak: StandardMaterial3D = _material(BEAK_COLOR, 0.4)
	var leg_material: StandardMaterial3D = _material(LEG_COLOR, 0.6)
	_body = Node3D.new()
	_body.name = "Body"
	add_child(_body)
	_part(_body, "Back", Vector3(4.6, 4.8, 7.0), Vector3(0.0, 11.0, 0.8), back)
	_part(_body, "Breast", Vector3(4.2, 4.6, 4.2), Vector3(0.0, 10.4, -2.0), breast)
	_part(_body, "Belly", Vector3(3.6, 3.0, 4.0), Vector3(0.0, 8.6, 0.8), belly)
	_head = _joint(_body, "Head", Vector3(0.0, 15.0, -3.4))
	_part(_head, "Crown", Vector3(3.0, 3.0, 3.2), Vector3.ZERO, back)
	_part(_head, "Face", Vector3(2.6, 2.4, 2.4), Vector3(0.0, -0.8, -0.9), breast)
	var bill: MeshInstance3D = _part(
		_head, "Beak", Vector3(0.45, 0.4, 2.0), Vector3(0.0, -0.4, -3.6), beak
	)
	bill.rotation.x = 0.12
	var eye: StandardMaterial3D = _material(Color(0.02, 0.02, 0.02), 0.1)
	for side: float in [-1.0, 1.0]:
		_part(_head, "Eye", Vector3.ONE * 0.5, Vector3(1.9 * side, 0.4, -1.5), eye)
		var wing: Node3D = _joint(_body, "Wing", Vector3(3.6 * side, 12.6, -0.5))
		var feathers: MeshInstance3D = _part(
			wing, "Feathers", Vector3(1.0, 3.2, 6.5), Vector3(0.4 * side, -1.4, 2.0), back
		)
		feathers.rotation.x = -0.25
		_wings.append(wing)
		var leg: Node3D = _joint(_body, "Leg", Vector3(1.6 * side, HIP_HEIGHT + 0.6, 0.6))
		_limb(leg, "Shank", 0.32, HIP_HEIGHT + 0.6, leg_material)
		for toe: int in 3:
			var claw: MeshInstance3D = _part(
				leg,
				"Toe",
				Vector3(0.22, 0.18, 1.4),
				Vector3((toe - 1) * 0.5, -HIP_HEIGHT - 0.4, -1.0),
				leg_material
			)
			claw.rotation.y = (toe - 1) * 0.35
		_legs.append(leg)
	_tail = _joint(_body, "Tail", Vector3(0.0, 11.5, 6.8))
	var fan: MeshInstance3D = _part(
		_tail, "Fan", Vector3(2.0, 0.5, 5.0), Vector3(0.0, 0.4, 4.0), back
	)
	fan.rotation.x = -0.15


## Moves it for a frame: going at speed (metres a second) in a pose.
func pose(delta: float, speed: float, how: GiantModel.Pose) -> void:
	_time += delta
	var flying: bool = how == GiantModel.Pose.FLY
	var roll: float = PI * 0.5 if how == GiantModel.Pose.DEAD else 0.0
	_roll = lerpf(_roll, roll, minf(delta * 3.0, 1.0))
	_body.rotation.z = _roll
	_body.position.y = -_roll / (PI * 0.5) * 5.0
	_flap = lerpf(_flap, 1.0 if flying else 0.0, minf(delta * 6.0, 1.0))
	for index: int in _wings.size():
		var side: float = -1.0 if index == 0 else 1.0
		var beat: float = sin(_time * 14.0) * 0.9 * _flap
		_wings[index].rotation = Vector3(0.0, 0.0, side * (_flap * 1.25 + beat))
	_stride += delta * speed * 0.6
	for index: int in _legs.size():
		var swing: float = sin(_stride + index * PI) * 0.6 * clampf(speed / 6.0, 0.0, 1.0)
		_legs[index].rotation.x = swing if not flying else 0.9
	_draw_back = lerpf(
		_draw_back, 1.0 if how == GiantModel.Pose.CROUCH else 0.0, minf(delta * 10.0, 1.0)
	)
	var dip: float = 0.0
	if _peck >= 0.0:
		_peck += delta
		dip = sin(clampf(_peck / PECK_SECONDS, 0.0, 1.0) * PI)
		if _peck >= PECK_SECONDS:
			_peck = -1.0
	var bob: float = sin(_time * 3.0) * 0.25 if speed < 0.5 and not flying else 0.0
	_head.position = Vector3(0.0, 15.0 + bob + _draw_back * 1.2, -3.4 + _draw_back * 1.0)
	_head.position += Vector3(0.0, -8.0, -4.5) * dip * _peck_dip
	_head.rotation.x = -1.0 * dip * _peck_dip + _draw_back * 0.3
	_tail.rotation.x = 0.25 + sin(_time * 2.0) * 0.08


## Stabs the beak down at a point in the world (INF: the ground ahead).
func strike(at: Vector3 = Vector3.INF) -> void:
	_peck = 0.0
	_peck_dip = 1.0
	if at != Vector3.INF and is_inside_tree():
		var local: Vector3 = to_local(at)
		_peck_dip = clampf((15.0 - local.y) / 12.0, 0.4, 1.3)
