class_name Pebble
extends RigidBody2D
## A physics pebble. Gameplay rules (merging, scoring, danger) live in Game;
## this node only handles its own body, growth animation and jelly wobble.

const GROW_TIME := 0.14

var uid := 0
var level := 1
var radius := 20.0
var born_time := 0.0          ## game time when spawned
var chain_depth := 0          ## >0 when this pebble was created by a merge
var consumed := false         ## set once merged/removed; never reused

var art: PebbleArt
var _shape: CircleShape2D
var _from_radius := 0.0
var _grow_t := 1.0
var _squash := 0.0
var _squash_vel := 0.0
var _prev_speed := 0.0

static var _material: PhysicsMaterial


func setup(p_uid: int, p_level: int, p_born_time: float, from_radius: float = -1.0) -> Pebble:
	uid = p_uid
	level = p_level
	radius = PebbleDefs.radius(level)
	born_time = p_born_time
	name = "Pebble_%d" % uid

	if _material == null:
		_material = PhysicsMaterial.new()
		_material.friction = 0.28
		_material.bounce = 0.06
	physics_material_override = _material
	mass = pow(radius / 22.0, 2.0)
	linear_damp = 0.15
	angular_damp = 1.2
	continuous_cd = RigidBody2D.CCD_MODE_CAST_SHAPE
	contact_monitor = true
	max_contacts_reported = 8
	collision_layer = 1
	collision_mask = 1

	_shape = CircleShape2D.new()
	var col := CollisionShape2D.new()
	col.shape = _shape
	add_child(col)

	art = PebbleArt.new().setup(level)
	add_child(art)

	if from_radius > 0.0 and from_radius < radius:
		_from_radius = from_radius
		_grow_t = 0.0
		_shape.radius = from_radius
	else:
		_shape.radius = radius
	_apply_visual_scale()

	body_entered.connect(_on_body_entered)
	return self


func is_growing() -> bool:
	return _grow_t < 1.0


func kick_squash(amount: float) -> void:
	_squash_vel += amount


func _physics_process(delta: float) -> void:
	if _grow_t < 1.0:
		_grow_t = minf(_grow_t + delta / GROW_TIME, 1.0)
		var e := 1.0 - pow(1.0 - _grow_t, 3.0)
		_shape.radius = lerpf(_from_radius, radius, e)
		if _grow_t >= 1.0:
			kick_squash(-3.5)
	_prev_speed = linear_velocity.length()


func _process(delta: float) -> void:
	# damped spring for jelly wobble
	var k := 260.0
	var d := 14.0
	_squash_vel += (-_squash * k - _squash_vel * d) * delta
	_squash = clampf(_squash + _squash_vel * delta, -0.25, 0.25)
	art.global_rotation = 0.0
	art.set_spin(rotation)
	_apply_visual_scale()


func _apply_visual_scale() -> void:
	var g := _shape.radius / radius
	art.scale = Vector2(g * (1.0 + _squash), g * (1.0 - _squash))


func _on_body_entered(_other: Node) -> void:
	var s := clampf((_prev_speed - 120.0) / 900.0, 0.0, 1.0)
	if s > 0.0:
		kick_squash(4.0 * s)
