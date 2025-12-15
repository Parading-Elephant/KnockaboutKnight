extends StaticBody2D
class_name SinkingBlock

@onready var sprite = $Sprite
@onready var sink_sfx = $SinkSFX

## Called when the node enters the scene tree for the first time.
#func _ready():
	#pass # Replace with function body.
#
#
## Called every frame. 'delta' is the elapsed time since the previous frame.
#func _process(delta):
	#pass

func sink() -> void:
	# set deletion timer
	
	# play SFX
	sink_sfx.play()
	
	# play animation
	sprite.play("sinking")
	
	return


func _on_sprite_animation_finished():
	queue_free()
