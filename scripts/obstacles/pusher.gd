@tool
class_name Pusher
extends AnimatableBody2D

const TILE := Grid.TILE
const REACH := 8.0 ## px the front strip sticks out past the face

@export var enabled := true
@export_range(1, 20, 1, "suffix:tiles") var width := 2:
	set(value):
		width = value
		resize()
@export_range(1, 20, 1, "suffix:tiles") var height := 1:
	set(value):
		height = value
		resize()
@export_custom(PROPERTY_HINT_NONE, "suffix:tiles") var push_to := Vector2(-3, 0): ## end point, relative to where it is placed
	set(value):
		push_to = value
		resize()
@export_range(0.05, 5, 0.05, "or_greater", "suffix:s") var out_time := 0.15
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var hold_time := 0.4
@export_range(0.05, 5, 0.05, "or_greater", "suffix:s") var back_time := 0.8
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var wait_time := 0.8
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var start_delay := 0.0 ## before it starts, to put pushers on a rhythm
@export_custom(PROPERTY_HINT_NONE, "suffix:tiles/s") var force := 14.0

var start_position: Vector2
var time := 0.0

@onready var collider: CollisionShape2D = $Collider
@onready var placeholder: ColorRect = $Placeholder
@onready var hazard: Hazard = $Hazard
@onready var hazard_shape: CollisionShape2D = $Hazard/Shape


func _ready() -> void:
	collider.shape = collider.shape.duplicate()
	hazard_shape.shape = hazard_shape.shape.duplicate()
	resize()
	start_position = position
	time = -start_delay
	if not Engine.is_editor_hint():
		hazard.force = force
		hazard.direction = push_to
		hazard.monitoring = false


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if not enabled:
		hazard.monitoring = false
		return
	time += delta
	if time < 0.0:
		return # still in start_delay
	var t := fmod(time, out_time + hold_time + back_time + wait_time)
	var progress := 0.0
	if t < out_time:
		progress = t / out_time
	elif t < out_time + hold_time:
		progress = 1.0
	elif t < out_time + hold_time + back_time:
		progress = 1.0 - smoothstep(0.0, 1.0, (t - out_time - hold_time) / back_time)
	# turning monitoring on also catches whoever is already standing in front
	hazard.monitoring = t < out_time
	position = start_position + push_to * TILE * progress


## the side facing push_to, as a unit vector along the main axis
func front() -> Vector2:
	if absf(push_to.x) >= absf(push_to.y):
		return Vector2(signf(push_to.x), 0)
	return Vector2(0, signf(push_to.y))


func resize() -> void:
	if not is_node_ready():
		return
	var size := Vector2(width, height) * TILE
	collider.shape.size = size
	placeholder.size = size
	placeholder.position = -size / 2.0
	# the hazard is a thin strip on the front face, sticking out by REACH
	var facing := front()
	var along_face := Vector2(absf(facing.y), absf(facing.x))
	hazard_shape.shape.size = along_face * size + (Vector2.ONE - along_face) * REACH
	hazard_shape.position = facing * (size + Vector2(REACH, REACH)) / 2.0
	queue_redraw()


func _draw() -> void:
	var size := Vector2(width, height) * TILE
	# red line on the side that knocks
	var facing := front()
	var face_center := facing * size / 2.0
	var face_half := Vector2(facing.y, facing.x) * size / 2.0
	draw_line(face_center + face_half, face_center - face_half, Color(0.9, 0.2, 0.2), 12.0)
	if Engine.is_editor_hint():
		var end := push_to * TILE
		draw_dashed_line(Vector2.ZERO, end, Color.WHITE, 4.0, 16.0)
		draw_rect(Rect2(end - size / 2.0, size), Color(1, 1, 1, 0.5), false, 4.0)
