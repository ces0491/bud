class_name LooseGear
extends Area3D
## A gear knocked loose by a hit. It flies out and bounces, and either
## character can grab it back for LIFETIME seconds. After that it shrinks
## away and its gear goes back to where it was found. The game scene makes
## these (see main.gd) and listens for `regained` and `lost`.

signal regained(source: Gear)
signal lost(source: Gear)

const LIFETIME := 5.0
## Seconds before it can be picked up, so it gets clear of whoever dropped it.
const PICKUP_DELAY := 0.45
const GRAVITY := 22.0
const RADIUS := 0.35
const KILL_HEIGHT := -15.0

## The gear in the level this one came from.
var source: Gear
var velocity := Vector3.ZERO

var _age := 0.0
var _resting := false
var _done := false
var _root: Node3D


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	var cs := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = 0.6
	cs.shape = shape
	add_child(cs)
	_root = Node3D.new()
	add_child(_root)
	Gear.build_model(_root)
	_root.scale = Vector3.ONE * 0.85


func _physics_process(delta: float) -> void:
	if _done:
		return
	_age += delta
	_root.rotation.y += (9.0 if not _resting else 3.0) * delta
	if not _resting:
		_fly(delta)
	if global_position.y < KILL_HEIGHT:
		_expire()
		return
	# A slow swell in its last two seconds says it's about to go.
	var left := LIFETIME - _age
	if left < 2.0:
		_root.scale = Vector3.ONE * (0.85 + 0.12 * sin(_age * 9.0)) * clampf(left / 0.4, 0.0, 1.0)
	if left <= 0.0:
		_expire()
		return
	if _age >= PICKUP_DELAY:
		for body in get_overlapping_bodies():
			if body is PlayableCharacter:
				_grab()
				return


func _fly(delta: float) -> void:
	velocity.y -= GRAVITY * delta
	var from := global_position
	var to := from + velocity * delta
	var query := PhysicsRayQueryParameters3D.create(from, to + velocity.normalized() * RADIUS, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		global_position = to
		return
	var normal: Vector3 = hit["normal"]
	var at: Vector3 = hit["position"]
	global_position = at + normal * RADIUS
	velocity = velocity.bounce(normal) * 0.45
	if normal.y > 0.6:
		velocity.x *= 0.7
		velocity.z *= 0.7
		if absf(velocity.y) < 1.6:
			_resting = true
			velocity = Vector3.ZERO


func _grab() -> void:
	_done = true
	Fx.sparkle(self, global_position, Color(1.0, 0.85, 0.3), 14)
	Sfx.play("gear", 1.1, 0.0, 0.03)
	regained.emit(source)
	queue_free()


func _expire() -> void:
	_done = true
	Fx.sparkle(self, global_position, Color(1.0, 0.95, 0.8), 6)
	lost.emit(source)
	queue_free()
