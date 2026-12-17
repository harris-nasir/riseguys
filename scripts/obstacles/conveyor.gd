@tool
class_name Conveyor
extends StaticBody2D

const TILE := Grid.TILE
const HEIGHT := 1.0 ## tiles
const ARROW_GAP := 0.5 ## tiles between arrows

@export var enabled := true:
	set(value):
		enabled = value
		update_velocity()
@export_range(1, 40, 1, "suffix:tiles") var width := 4:
	set(value):
		width = value
		resize()
@export_custom(PROPERTY_HINT_NONE, "suffix:tiles/s") var speed := 3.0: ## negative runs left
	set(value):
		speed = value
		update_velocity()

var scroll := 0.0 ## tiles, moves the arrows

@onready var collider: CollisionShape2D = $Collider
@onready var placeholder: ColorRect = $Placeholder


func _ready() -> void:
	collider.shape = collider.shape.duplicate()
	resize()
	update_velocity()


func _process(delta: float) -> void:
	if Engine.is_editor_hint() or not enabled:
		return
	scroll = fposmod(scroll + speed * delta, ARROW_GAP)
	queue_redraw()


func update_velocity() -> void:
	constant_linear_velocity = Vector2(speed * TILE if enabled else 0.0, 0.0)
	queue_redraw()


func resize() -> void:
	if not is_node_ready():
		return
	var size := Vector2(width, HEIGHT) * TILE
	collider.shape.size = size
	placeholder.size = size
	placeholder.position = -size / 2.0
	queue_redraw()


func _draw() -> void:
	if is_zero_approx(speed):
		return
	var direction := signf(speed)
	var half := Vector2(width, HEIGHT) * TILE / 2.0
	var arrow := TILE * 0.15
	var x := -half.x + arrow + scroll * TILE
	while x < half.x - arrow: # keep arrows inside the belt
		var tip := Vector2(x + arrow * direction, -half.y + arrow * 1.5)
		var back := Vector2(-arrow * direction, 0)
		draw_polyline([tip + back + Vector2(0, -arrow), tip, tip + back + Vector2(0, arrow)], Color(1, 1, 1, 0.6), 4.0)
		x += ARROW_GAP * TILE
