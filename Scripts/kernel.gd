extends RigidBody2D

@onready var screen_size = get_viewport_rect().size

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		var click_pos = get_global_mouse_position()
		var direction = global_position.direction_to(click_pos)
		var distance = global_position.distance_to(click_pos)
		
		# Calculate raw power
		var impulse_strength = distance * GameManager.stats["speed_multiplier"]
		
		# THE FIX: Cap the power at your current max_speed stat
		impulse_strength = min(impulse_strength, GameManager.stats["max_speed"])
		
		linear_velocity = Vector2.ZERO 
		apply_central_impulse(direction * impulse_strength)
		
func _integrate_forces(state: PhysicsDirectBodyState2D) -> void:
	var current_pos = state.transform.origin
	var min_y = (screen_size.y * GameManager.stats["safe_zone_top"]) + 16
	var max_y = (screen_size.y * GameManager.stats["safe_zone_bottom"]) - 16
	
	var hit_wall = false
	
	# X-Axis Boundaries
	# Only kill momentum if it's at the wall AND trying to move further into it (< 0 is left, > 0 is right)
	if current_pos.x <= 16 and state.linear_velocity.x < 0:
		current_pos.x = 16
		state.linear_velocity.x = 0
		hit_wall = true
	elif current_pos.x >= screen_size.x - 16 and state.linear_velocity.x > 0:
		current_pos.x = screen_size.x - 16
		state.linear_velocity.x = 0
		hit_wall = true
		
	# Y-Axis Boundaries
	if current_pos.y <= min_y and state.linear_velocity.y < 0:
		current_pos.y = min_y
		state.linear_velocity.y = 0
		hit_wall = true
	elif current_pos.y >= max_y and state.linear_velocity.y > 0:
		current_pos.y = max_y
		state.linear_velocity.y = 0
		hit_wall = true
		
	if hit_wall:
		state.transform.origin = current_pos
