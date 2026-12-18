@tool
class_name JumpPad
extends StaticBody2D

const TILE := Grid.TILE
const HEIGHT := 0.25 ## tiles, thickness of the pad
const SENSOR_HEIGHT := 8.0 ## px strip above the top
const LIFT_OFF := 0.1 ## s without control on straight pads, just to leave the floor

@export var enabled := true
@export_range(1, 20, 1, "suffix:tiles") var width := 2:
	set(value):
		width = value
		resize()
@export_custom(PROPERTY_HINT_NONE, "suffix:tiles") var height := 6.0: ## how high it launches you
	set(value):
		height = value
		queue_redraw()
@export_range(-75, 75, 1, "suffix:°") var angle := 0.0: ## from straight up, positive leans right
	set(value):
		angle = value
		queue_redraw()

@onready var collider: CollisionShape2D = $Collider
@onready var placeholder: ColorRect = $Placeholder
@onready var sensor: Area2D = $Sensor
@onready var sensor_shape: CollisionShape2D = $Sensor/Shape


func _ready() -> void:
	collider.shape = collider.shape.duplicate()
	sensor_shape.shape = sensor_shape.shape.duplicate()
	resize()
	if not Engine.is_editor_hint():
		sensor.body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	if not enabled or not body is PlayerCharacter:
		return
	var player := body as PlayerCharacter
	# vertical speed to reach height under the player's own gravity, sideways from the angle
	# gravity is applied before moving each frame, which loses half a frame of speed, so add it back
	var half_step := player.fall_gravity / Engine.physics_ticks_per_second / 2.0
	var up := half_step + sqrt(half_step * half_step + 2.0 * player.fall_gravity * height * TILE)
	var push := Vector2(up * tan(deg_to_rad(angle)), -up)
	var stun := LIFT_OFF if is_zero_approx(angle) else 2.0 * up / player.fall_gravity
	player.knockback(push, stun)


func resize() -> void:
	if not is_node_ready():
		return
	var size := Vector2(width, HEIGHT) * TILE
	collider.shape.size = size
	placeholder.size = size
	placeholder.position = -size / 2.0
	sensor_shape.shape.size = Vector2(size.x, SENSOR_HEIGHT)
	sensor_shape.position = Vector2(0, -size.y / 2.0 - SENSOR_HEIGHT / 2.0)
	queue_redraw()


func _draw() -> void:
	if not Engine.is_editor_hint():
		return
	# launch direction preview
	var top := Vector2(0, -HEIGHT * TILE / 2.0)
	var end := top + Vector2(height * TILE * tan(deg_to_rad(angle)), -height * TILE)
	draw_dashed_line(top, end, Color.WHITE, 4.0, 16.0)
	draw_circle(end, 12.0, Color.WHITE)
