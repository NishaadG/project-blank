extends RigidBody2D

@onready var screen_size = get_viewport_rect().size
@onready var speed_trail = $SpeedTrail

# OPTIMIZATION CACHE: Tracks the level so we don't recalculate 60 times a second
var current_speed_lvl: int = -1 
var trail_base_color: Color = Color.WHITE
var flash_tween: Tween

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

func _process(_delta: float) -> void:
	var speed_lvl = GameManager.upgrades["speed"]["level"]
	
	if speed_lvl == 0:
		speed_trail.emitting = false
		return
		
	if speed_lvl != current_speed_lvl:
		if current_speed_lvl != -1: 
			_trigger_power_surge()
		current_speed_lvl = speed_lvl
		_update_trail_visuals(speed_lvl)
		
	# --- THE FIX: Dynamic Directional Emission ---
	if linear_velocity.length() > 50:
		speed_trail.emitting = true
		# linear_velocity.angle() points forward. + PI forces it to point exactly backward!
		speed_trail.rotation = linear_velocity.angle() + PI
	else:
		speed_trail.emitting = false

func _update_trail_visuals(speed_lvl: int) -> void:
	# 1. THE VISUAL COMPRESSION (Re-integrated for deep endgame scaling)
	var visual_tier: float = 0.0
	if speed_lvl <= 100:
		visual_tier = float(speed_lvl) 
	elif speed_lvl <= 1000:
		visual_tier = 100.0 + float(speed_lvl - 100) / 10.0 
	else:
		visual_tier = 190.0 + float(speed_lvl - 1000) / 100.0 
		
	# 2. HYPER-SCALING MATH
	var power_factor = sqrt(visual_tier) 
		
	# 3. BLINDING INTENSITY 
	var brightness = clamp(1.0 + (power_factor * 0.4), 1.0, 5.0) 
	trail_base_color = Color(brightness, brightness, brightness, 1.0) 
	speed_trail.self_modulate = trail_base_color 
	
	# 4. MASSIVE PARTICLE DENSITY (Increased multiplier, capped at a heavy 600)
	speed_trail.amount = int(clamp(20 + (visual_tier * 8.0), 20, 600))
	
	if speed_trail.process_material:
		# Safety Lock: Particles stay sharp and don't eat the Kernel
		speed_trail.process_material.scale_min = 0.5 
		speed_trail.process_material.scale_max = 0.9 
		
		# 5. EXPANDED CHAOS ENGINE
		# Spread widens aggressively up to 75 degrees
		var chaos_spread = clamp(power_factor * 3.5, 0.0, 75.0) 
		speed_trail.process_material.spread = chaos_spread 
		
		# Exhaust velocity shoots out much faster
		var exhaust_speed = clamp(20.0 + (power_factor * 15.0), 20.0, 350.0)
		speed_trail.process_material.initial_velocity_min = exhaust_speed
		speed_trail.process_material.initial_velocity_max = exhaust_speed * 1.5

func _trigger_power_surge() -> void:
	if flash_tween:
		flash_tween.kill()
		
	flash_tween = create_tween()
	speed_trail.self_modulate = Color(5.0, 5.0, 5.0, 1.0) # Even brighter flash!
	flash_tween.tween_property(speed_trail, "self_modulate", trail_base_color, 0.5)
