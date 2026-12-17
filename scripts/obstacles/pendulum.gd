@tool
class_name Pendulum
extends Node2D

enum Mode {
	BALL,
	HANDLE,
}

const TILE := Grid.TILE
const BALL_RADIUS := 0.75 ## tiles
const HANDLE_RADIUS := 0.4 ## tiles
const LIFT := 0.5 ## upward part of the ball's knock, so it throws you up and ahead instead of into the floor
const SLOW := 96.0 ## px/s, below this (ends of the swing) the ball just knocks away from its center

@export var enabled := true:
	set(value):
		enabled = value
		rebuild()
@export var mode := Mode.HANDLE:
	set(value):
		mode = value
		rebuild()
@export_range(1, 20, 0.25, "suffix:tiles") var length := 4.0:
	set(value):
		length = value
		rebuild()
@export_range(0, 85, 1, "suffix:°") var swing_angle := 45.0: ## on each side
	set(value):
		swing_angle = value
		rebuild()
@export_range(0.1, 10, 0.05, "or_greater", "suffix:s") var period := 2.5: ## one full swing
	set(value):
		period = value
		rebuild()
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var time_offset := 0.0: ## starts this far into the swing, to put pendulums out of step
	set(value):
		time_offset = value
		time = value
		rebuild()
@export_custom(PROPERTY_HINT_NONE, "suffix:tiles/s") var force := 12.0

var time := 0.0

@onready var bob: Node2D = $Bob
@onready var hazard: Hazard = $Bob/Hazard
@onready var hazard_shape: CollisionShape2D = $Bob/Hazard/Shape
@onready var grab_surface: GrabSurface = $Bob/GrabSurface
@onready var grab_shape: CollisionShape2D = $Bob/GrabSurface/Shape


func _ready() -> void:
	hazard_shape.shape = hazard_shape.shape.duplicate()
	grab_shape.shape = grab_shape.shape.duplicate()
	rebuild()
	process_physics_priority = -1 # move before the player, so a hanging player isn't a frame behind
	if not Engine.is_editor_hint():
		hazard.force = force


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or not enabled:
		return
	time += delta
	var last := bob.global_position
	bob.position = Vector2(0, length * TILE).rotated(get_angle())
	# knock along the swing, on top of the ball's own speed, so it throws you ahead of it and never runs through you
	var velocity := (bob.global_position - last) / delta
	hazard.carry = velocity
	hazard.direction = velocity.normalized() + Vector2.UP * LIFT if velocity.length() > SLOW else Vector2.ZERO
	queue_redraw()


func get_angle() -> float:
	return deg_to_rad(swing_angle) * sin(TAU * time / period)


func rebuild() -> void:
	if not is_node_ready():
		return
	bob.position = Vector2(0, length * TILE).rotated(get_angle())
	hazard_shape.shape.radius = BALL_RADIUS * TILE
	grab_shape.shape.radius = HANDLE_RADIUS * TILE
	# only the part for the mode is live, set in game only: in the editor those scripts don't run
	# and monitoring would save as an override in every level
	if not Engine.is_editor_hint():
		hazard.enabled = enabled and mode == Mode.BALL
		grab_surface.enabled = enabled and mode == Mode.HANDLE
		hazard.monitoring = mode == Mode.BALL
		grab_surface.monitoring = mode == Mode.HANDLE
	queue_redraw()


func _draw() -> void:
	if not is_node_ready():
		return
	var color := Color(0.6, 0.6, 0.65) if enabled else Color(0.4, 0.4, 0.4)
	draw_line(Vector2.ZERO, bob.position, color, 8.0)
	draw_circle(Vector2.ZERO, 12.0, color)
	if mode == Mode.BALL:
		draw_circle(bob.position, BALL_RADIUS * TILE, Color(0.35, 0.3, 0.4))
	else:
		draw_circle(bob.position, HANDLE_RADIUS * TILE, Color(0.95, 0.8, 0.2), false, 10.0)
	if Engine.is_editor_hint():
		# swing preview
		var end_angle := deg_to_rad(swing_angle)
		draw_arc(Vector2.ZERO, length * TILE, PI / 2.0 - end_angle, PI / 2.0 + end_angle, 32, Color.WHITE, 4.0)
		for side in [-1.0, 1.0]:
			draw_dashed_line(Vector2.ZERO, Vector2(0, length * TILE).rotated(side * end_angle), Color.WHITE, 4.0, 16.0)
