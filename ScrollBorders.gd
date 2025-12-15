extends Node2D

signal border_touched(direction : Vector2i)

# Called when the node enters the scene tree for the first time.
#func _ready():
	#pass

# Called every frame. 'delta' is the elapsed time since the previous frame.
#func _process(delta):
	#pass

func get_left_border_x() -> int:
	return $BorderL.position.x

func get_right_border_x() -> int:
	return $BorderR.position.x

func get_up_border_y() -> int:
	return $BorderU.position.y

func get_down_border_y() -> int:
	return $BorderD.position.y

func _on_border_l_body_entered(_body):
	border_touched.emit(Vector2i.LEFT)

func _on_border_r_body_entered(_body):
	border_touched.emit(Vector2i.RIGHT)

func _on_border_u_body_entered(_body):
	border_touched.emit(Vector2i.UP)

func _on_border_d_body_entered(_body):
	border_touched.emit(Vector2i.DOWN)
