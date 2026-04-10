extends Area2D

@onready var screen_size = get_viewport_rect().size

func _ready() -> void:
	# Connect the collision signal via code
	body_entered.connect(_on_body_entered)
	respawn()

func _on_body_entered(body: Node2D) -> void:
	# Check if the thing that hit us is the Kernel
	if body.name == "Kernel":
		# Add 1 Bit to the DataManager singleton
		DataManager.add_bits(1)
		# Teleport to a new location
		respawn()

func respawn() -> void:
	# Pick a random spot inside the safe zones so it doesn't spawn out of bounds
	var min_y = (screen_size.y * GameManager.stats["safe_zone_top"]) + 16
	var max_y = (screen_size.y * GameManager.stats["safe_zone_bottom"]) - 16
	
	var random_x = randf_range(16, screen_size.x - 16)
	var random_y = randf_range(min_y, max_y)
	
	global_position = Vector2(random_x, random_y)
