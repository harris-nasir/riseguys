@tool
class_name MovingPlatform
extends AnimatableBody2D

const TILE := 96.0
const HEIGHT := 0.5 ## tiles

@export var enabled := true
@export_range(1, 20, 1, "suffix:tiles") var width := 3:
	set(value):
		width = value
		resize()
@export var one_way := false: ## can jump up from below
	set(value):
		one_way = value
		resize()
@export_custom(PROPERTY_HINT_NONE, "suffix:tiles") var move_to := Vector2(4, 0): ## end position relative from where its placed
	set(value):
		move_to = value
		queue_redraw()
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var travel_time := 2.0 ## for one way
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var wait_time := 0.5 ## paused at each end
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var start_delay := 0.0 ## before it starts, to stagger platforms

@onready var collider: CollisionShape2D = $Collider
@onready var placeholder: ColorRect = $Placeholder

var start_position: Vector2
var time := 0.0


func _ready() -> void:
	collider.shape = collider.shape.duplicate()
	resize()
	start_position = position
	time = -start_delay


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or not enabled:
		return
	time += delta
	position = start_position + move_to * TILE * get_progress()


## from 0 to 1
func get_progress() -> float:
	if time <= 0.0:
		return 0.0
	var leg := travel_time + wait_time
	var t := fmod(time, leg * 2.0)
	var going_back := t >= leg
	var p := smoothstep(0.0, 1.0, minf(fmod(t, leg) / travel_time, 1.0))
	return 1.0 - p if going_back else p


func resize() -> void:
	if not is_node_ready():
		return
	var size := Vector2(width, HEIGHT) * TILE
	collider.shape.size = size
	collider.one_way_collision = one_way
	placeholder.size = size
	placeholder.position = -size / 2.0
	queue_redraw()


func _draw() -> void:
	if not Engine.is_editor_hint():
		return
	var end := move_to * TILE
	var size := Vector2(width, HEIGHT) * TILE
	draw_dashed_line(Vector2.ZERO, end, Color.WHITE, 4.0, 16.0)
	draw_rect(Rect2(end - size / 2.0, size), Color(1, 1, 1, 0.5), false, 4.0)
