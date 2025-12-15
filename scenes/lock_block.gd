extends StaticBody2D
class_name LockBlock

signal touched

@onready var activate_timer = $ActivateTimer


# hack to fix a strange bug where blocks would be touched upon entry if located where player left
# previous screen
var active : bool = false

# Called when the node enters the scene tree for the first time.
func _ready():
	activate_timer.start()


# Called every frame. 'delta' is the elapsed time since the previous frame.
#func _process(delta):
	#pass

func _on_unlock_range_body_entered(body):
	if active && body is Player:
		touched.emit()


func _on_activate_timer_timeout():
	active = true
