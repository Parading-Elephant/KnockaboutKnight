extends Area2D
class_name Pickup

signal touched(type : PickupTypes)

enum PickupTypes {HealthPickup, MaxHealthUpgrade, Key}

@export var type : PickupTypes

@onready var sprite = $Sprite
@onready var hitbox = $Hitbox
@onready var sfx = $SFX


# Called when the node enters the scene tree for the first time.
#func _ready():
	#pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
#func _process(delta):
	#pass

func _on_body_entered(body):
	if body is Player:
		touched.emit(type)
		
		match type:
			PickupTypes.HealthPickup:
				sfx.play(0.5)
			PickupTypes.MaxHealthUpgrade:
				sfx.play()
			PickupTypes.Key:
				sfx.play()
		
		# disable
		hide()
		set_deferred("monitoring", false)
		set_deferred("monitorable", false)

func _on_sfx_finished():
	queue_free()
