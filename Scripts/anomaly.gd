extends Area2D

@onready var screen_size = get_viewport_rect().size
@onready var impact_burst = $ImpactBurst

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	respawn()

func _on_body_entered(body: Node2D) -> void:
	if body.name == "Kernel":
		var ext_lvl = GameManager.upgrades["extraction_power"]["level"]
		var hit_value = ext_lvl if ext_lvl > 0 else 1 
		DataManager.add_bits(hit_value)
		
		# 1. SAVE THE EXACT IMPACT LOCATION
		var impact_site = global_position
		
		# 2. TELEPORT THE ANOMALY AWAY FIRST
		respawn()
		
		# 3. SNAP THE EMITTER BACK TO THE IMPACT SITE AND FIRE
		if ext_lvl > 0:
			var visual_tier: float = 0.0
			if ext_lvl <= 100:
				visual_tier = float(ext_lvl)
			elif ext_lvl <= 1000:
				visual_tier = 100.0 + float(ext_lvl - 100) / 10.0
			else:
				visual_tier = 190.0 + float(ext_lvl - 1000) / 100.0

			# The Magic Line: Moves the particle node back to where the Anomaly used to be
			impact_burst.global_position = impact_site 
			impact_burst.restart()
			
			impact_burst.amount = int(clamp(1 + (visual_tier * 0.7), 1, 150))
			
			var brightness = clamp(0.2 + (visual_tier * 0.006), 0.2, 1.5)
			impact_burst.self_modulate = Color(brightness, brightness, brightness, 1.0)
			
			if impact_burst.process_material:
				var burst_speed = clamp(50.0 + (visual_tier * 1.0), 50.0, 250.0)
				impact_burst.process_material.initial_velocity_min = burst_speed
				impact_burst.process_material.initial_velocity_max = burst_speed * 1.2
				
				impact_burst.process_material.scale_min = 0.8
				impact_burst.process_material.scale_max = 1.0

func respawn() -> void:
	var min_y = (screen_size.y * GameManager.stats["safe_zone_top"]) + 16
	var max_y = (screen_size.y * GameManager.stats["safe_zone_bottom"]) - 16
	
	var random_x = randf_range(16, screen_size.x - 16)
	var random_y = randf_range(min_y, max_y)
	
	global_position = Vector2(random_x, random_y)
