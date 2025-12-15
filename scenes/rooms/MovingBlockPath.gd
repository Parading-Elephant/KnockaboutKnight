extends Path2D


var active = false # TODO: set to false w/ initialization code
var follower_speed = 96

# Called when the node enters the scene tree for the first time.
func _ready():
	# disable collision on blocks (for now)
	for block_container in get_children():
		block_container.get_child(0).set_collision(false)


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta):
	if active:
		for follower : PathFollow2D in get_children():
			follower.progress += delta * follower_speed

func show_blocks() -> void:
	# display self
	show()
	
	# enable collision
	for block_container in get_children():
		block_container.get_child(0).set_collision(true)

func start_block_movement() -> void:
	active = true

func stop_block_movement() -> void:
	active = false
