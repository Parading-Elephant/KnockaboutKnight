extends CharacterBody2D


@onready var collision = $Collision
@onready var laser_body = $LaserBody
@onready var laser_head = $LaserHead
@onready var laser_tail = $LaserTail
@onready var sfx = $SFX


@export var speed : float = 384 # speed of the laser in pixels per second
@export var facing : Vector2 = Vector2.RIGHT # MUST BE BACKWARD

@export var use_boss_gfx = false
@export var quieter = false

# Called when the node enters the scene tree for the first time.
func _ready():
	rotation = facing.angle()
	sfx.play()
	
	if use_boss_gfx:
		laser_body.texture = preload("res://graphics/boss_laser_body.png")
		laser_head.texture = preload("res://graphics/boss_laser_head.png")
		laser_tail.texture = preload("res://graphics/boss_laser_tail.png")
		
	# for quad lasers
	if quieter:
		sfx.volume_db -= 7

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta):
	# evil code alert
	collision.position.x -= speed * delta / 2
	collision.scale.x += speed * delta / 10
	laser_head.position.x -= speed * delta
	laser_body.position.x -= speed * delta / 2
	laser_body.region_rect = Rect2(laser_body.region_rect.position, laser_body.region_rect.size + Vector2(speed * delta * 23.84, 0))
