@tool
class_name FallingTile
extends AnimatableBody2D

enum State {
	IDLE,
	SHAKING,
	FALLING,
	GONE,
}

const TILE := Grid.TILE
const HEIGHT := 0.5 ## tiles
const FALL_TIME := 0.75 ## seconds it falls before disappearing
const SHAKE := 4.0 ## px
const SENSOR_HEIGHT := 8.0 ## px above the top that counts as landing on it

@export var enabled := true
@export_range(1, 20, 1, "suffix:tiles") var width := 2:
	set(value):
		width = value
		resize()
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var shake_time := 0.5 ## warning before it drops
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var respawn_time := 2.0 ## after it disappears

var state := State.IDLE
var timer := 0.0
var fall_speed := 0.0
var start_position: Vector2

@onready var collider: CollisionShape2D = $Collider
@onready var placeholder: ColorRect = $Placeholder
@onready var sensor: Area2D = $Sensor
@onready var sensor_shape: CollisionShape2D = $Sensor/Shape


func _ready() -> void:
	collider.shape = collider.shape.duplicate()
	sensor_shape.shape = sensor_shape.shape.duplicate()
	resize()
	start_position = position
	if not Engine.is_editor_hint():
		sensor.body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	timer -= delta
	match state:
		State.SHAKING:
			# only the visual shakes, the collider stays put so you can still stand on it
			var rest_x := -width * TILE / 2.0
			placeholder.position.x = rest_x + randf_range(-SHAKE, SHAKE)
			if timer <= 0.0:
				placeholder.position.x = rest_x
				collider.set_deferred("disabled", true)
				fall_speed = 0.0
				timer = FALL_TIME
				state = State.FALLING

		State.FALLING:
			fall_speed += get_gravity().y * delta
			position.y += fall_speed * delta
			if timer <= 0.0:
				hide()
				position = start_position
				timer = respawn_time
				state = State.GONE

		State.GONE:
			# never reappear inside the player or a crate
			if timer <= 0.0 and is_start_clear():
				show()
				collider.set_deferred("disabled", false)
				modulate.a = 0.0
				create_tween().tween_property(self, "modulate:a", 1.0, 0.2)
				state = State.IDLE


func _on_body_entered(body: Node2D) -> void:
	if enabled and state == State.IDLE and (body is PlayerCharacter or body is Grabbable):
		timer = shake_time
		state = State.SHAKING


func is_start_clear() -> bool:
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = collider.shape
	query.transform = global_transform
	query.exclude = [get_rid()]
	for hit in get_world_2d().direct_space_state.intersect_shape(query):
		if hit.collider is PlayerCharacter or hit.collider is Grabbable:
			return false
	return true


func resize() -> void:
	if not is_node_ready():
		return
	var size := Vector2(width, HEIGHT) * TILE
	collider.shape.size = size
	placeholder.size = size
	placeholder.position = -size / 2.0
	sensor_shape.shape.size = Vector2(size.x, SENSOR_HEIGHT)
	sensor_shape.position.y = -size.y / 2.0 - SENSOR_HEIGHT / 2.0
