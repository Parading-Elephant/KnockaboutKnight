extends StaticBody2D
class_name MovingBlock

@onready var collision_shape = $CollisionShape2D


# Called when the node enters the scene tree for the first time.
#func _ready():
	#pass # Replace with function body.
#
#
## Called every frame. 'delta' is the elapsed time since the previous frame.
#func _process(_delta):
	#pass

func set_collision(b : bool):
	collision_shape.disabled = !b
