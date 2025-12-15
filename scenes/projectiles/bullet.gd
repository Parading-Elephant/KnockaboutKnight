extends CharacterBody2D

var speed = 150.0

func _physics_process(_delta):
	move_and_slide()
