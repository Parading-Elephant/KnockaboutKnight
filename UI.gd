extends Sprite2D

@onready var health_bar = $HealthBar
@onready var health_bar_empty_panels = $HealthBar/Empty
@onready var health_bar_full_panels = $HealthBar/Full

@onready var keys = $Keys


var max_keys = 5

# Called when the node enters the scene tree for the first time.
#func _ready():
	#pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
#func _process(delta):
	#pass


# update health bar to represent provided HP value
func update_health_bar(hp, max_hp):
	# mildly horrifying solution
	# originally used TextureProgressBar but it didn't play nice with my combination of variable length and notch-based progress
	
	# if empty_panels somehow has more children than full_panels or vice versa, throw error
	if health_bar_empty_panels.get_child_count() != health_bar_full_panels.get_child_count():
		printerr("update_health_bar: $UI/HealthBar/Empty has %s children, $UI/HealthBar/Full has %s" % [health_bar_empty_panels.get_child_count(), health_bar_full_panels.get_child_count()])
	
	for i : int in health_bar_empty_panels.get_child_count():
		if max_hp > i:
			health_bar_empty_panels.get_child(i).show()
			if hp > i:
				health_bar_full_panels.get_child(i).show()
			else:
				health_bar_full_panels.get_child(i).hide()
		# technically not necessary since maximum hp shouldn't go down, but theoretically could
		# come up with saving/loading, max HP drain (lol), etc.
		else:
			#empty_panels[i].hide()
			health_bar_empty_panels.get_child(i).hide()
			health_bar_full_panels.get_child(i).hide()

func update_keys(keys_held):
	for i in max_keys:
		if keys_held > i:
			keys.get_child(i).show()
		else:
			keys.get_child(i).hide()
