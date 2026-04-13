extends Node2D

# --- UI REFERENCES ---
@onready var console_log = $UI/ConsoleLog
@onready var hack_button = $UI/HackButton
@onready var system_panel = $UI/SystemPanel
@onready var tab_container = $UI/SystemPanel/TabContainer
@onready var top_hud = $UI/TopHUD
@onready var bits_label = $UI/TopHUD/BitsLabel
@onready var pulse_manager = $UI/PulseManager
# --- BUTTON REFERENCES ---
@onready var unlock_top_hud_btn = $UI/SystemPanel/TabContainer/Systems/VBoxContainer/UnlockTopHudBtn
@onready var unlock_kinetics_btn = $UI/SystemPanel/TabContainer/Systems/VBoxContainer/UnlockKineticsBtn
@onready var unlock_subroutines_btn = $UI/SystemPanel/TabContainer/Systems/VBoxContainer/UnlockSubroutinesBtn
@onready var upgrade_speed_btn = $UI/SystemPanel/TabContainer/Kinetics/VBoxContainer/UpgradeSpeedBtn
@onready var upgrade_idle_btn = $UI/SystemPanel/TabContainer/Subroutines/VBoxContainer/UpgradeIdleBtn
@onready var upgrade_extraction_btn = $UI/SystemPanel/TabContainer/Kinetics/VBoxContainer/UpgradeExtractionBtn
@onready var upgrade_bus_btn = $UI/SystemPanel/TabContainer/Subroutines/VBoxContainer/UpgradeBusBtn # Or wherever you put it
@onready var perimeter_bus = $PerimeterBus
# --- ENTITY REFERENCES ---
@onready var kernel = $Kernel
@onready var anomaly_container = $AnomalyContainer
@onready var upgrade_multithread_btn = $UI/SystemPanel/TabContainer/Kinetics/VBoxContainer/UpgradeMultiThreadBtn

# We load the actual Anomaly file so we can copy it infinitely
const ANOMALY_SCENE = preload("res://Scenes/anomaly.tscn") # WARNING: Make sure this path is correct for your project!

func _ready() -> void:
	randomize()
	
	# Connect global signals
	DataManager.bits_changed.connect(_on_bits_changed)
	
	# Connect UI click signals
	hack_button.pressed.connect(_on_hack_button_pressed)
	unlock_top_hud_btn.pressed.connect(_on_unlock_top_hud_pressed)
	unlock_kinetics_btn.pressed.connect(_on_unlock_kinetics_pressed)
	unlock_subroutines_btn.pressed.connect(_on_unlock_subroutines_pressed)
	upgrade_speed_btn.pressed.connect(_on_upgrade_speed_pressed)
	upgrade_idle_btn.pressed.connect(_on_upgrade_idle_pressed)
	upgrade_extraction_btn.pressed.connect(_on_upgrade_extraction_pressed)
	start_pulse_animation()
	update_pulse_lines() # In case we load a save file later
	# Initial UI sync
	upgrade_multithread_btn.pressed.connect(_on_upgrade_multithread_pressed)
	_sync_anomalies() # Ensure we spawn our first one when the game starts!
	upgrade_bus_btn.pressed.connect(_on_upgrade_bus_pressed)
	update_ui()

func _on_bits_changed(total_bits: int) -> void:
	# Phase 1 trigger
	if total_bits >= 1 and GameManager.current_phase == 0:
		GameManager.current_phase = 1
		
	# Phase 2 hack availability
	if GameManager.current_phase == 1 and total_bits >= 10:
		hack_button.visible = true
		
	update_ui()

func _on_hack_button_pressed() -> void:
	if DataManager.bits >= 10:
		DataManager.add_bits(-10) 
		GameManager.current_phase = 2
		
		# Shrink the arena to the top 75%
		GameManager.stats["safe_zone_bottom"] = 0.75 
		
		# RELOCATION PROTOCOL: Move entities out of the UI zone safely
		var new_center_y = (get_viewport_rect().size.y * 0.75) / 2
		kernel.global_position = Vector2(get_viewport_rect().size.x / 2, new_center_y)
		kernel.linear_velocity = Vector2.ZERO 
		
		for a in anomaly_container.get_children():
			a.respawn()
		
		console_log.text = "> SYSTEM_PANEL.EXE MOUNTED."
		update_ui()

func _on_unlock_top_hud_pressed() -> void:
	var cost = GameManager.upgrades["unlock_top_hud"]["base_cost"]
	if DataManager.bits >= cost and GameManager.upgrades["unlock_top_hud"]["level"] == 0:
		DataManager.add_bits(-cost)
		GameManager.upgrades["unlock_top_hud"]["level"] = 1
		
		# DYNAMIC BOUNDARY SHIFT: Reserve the top 5%
		GameManager.stats["safe_zone_top"] = 0.037
		
		# RELOCATION: If kernel is at the very top, push it down slightly
		if kernel.global_position.y < get_viewport_rect().size.y * 0.05:
			kernel.global_position.y = (get_viewport_rect().size.y * 0.05) + 20
		
		for a in anomaly_container.get_children():
			a.respawn()
		update_ui()

func _on_unlock_kinetics_pressed() -> void:
	var cost = GameManager.upgrades["unlock_kinetics"]["base_cost"]
	if DataManager.bits >= cost and GameManager.upgrades["unlock_kinetics"]["level"] == 0:
		DataManager.add_bits(-cost)
		GameManager.upgrades["unlock_kinetics"]["level"] = 1
		update_ui()

func _on_unlock_subroutines_pressed() -> void:
	var cost = GameManager.upgrades["unlock_subroutines"]["base_cost"]
	if DataManager.bits >= cost and GameManager.upgrades["unlock_subroutines"]["level"] == 0:
		DataManager.add_bits(-cost)
		GameManager.upgrades["unlock_subroutines"]["level"] = 1
		update_ui()

func _on_upgrade_speed_pressed() -> void:
	var cost = GameManager.get_upgrade_cost("speed")
	if DataManager.bits >= cost:
		DataManager.add_bits(-cost)
		GameManager.upgrades["speed"]["level"] += 1
		GameManager.stats["max_speed"] += 500.0 
		update_ui()

func _on_upgrade_idle_pressed() -> void:
	var cost = GameManager.get_upgrade_cost("idle_miner")
	if DataManager.bits >= cost:
		DataManager.add_bits(-cost)
		GameManager.upgrades["idle_miner"]["level"] += 1
		GameManager.stats["idle_generation"] += 1 # Adds 1 passive Bit per second
		update_ui()
		update_pulse_lines()

func update_ui() -> void:
	# Core Phase Visibility
	hack_button.visible = (GameManager.current_phase == 1 and DataManager.bits >= 10)
	system_panel.visible = (GameManager.current_phase >= 2)
	
	# The Whisper Log
	if GameManager.current_phase >= 1:
		console_log.text = "> DATA FRAGMENTS RECOVERED: " + str(DataManager.bits)
		
	# Phase 2 UI Logic
	if GameManager.current_phase >= 2:
		
		# TOP HUD VISIBILITY & LOGIC
		var hud_unlocked = GameManager.upgrades["unlock_top_hud"]["level"] == 1
		top_hud.visible = hud_unlocked
		unlock_top_hud_btn.visible = !hud_unlocked
		
		if hud_unlocked:
			bits_label.text = "BITS: " + str(DataManager.bits)
		
		# Kinetics Unlock & Tab Management
		var kinetics_unlocked = GameManager.upgrades["unlock_kinetics"]["level"] == 1
		unlock_kinetics_btn.visible = !kinetics_unlocked
		tab_container.set_tab_hidden(1, !kinetics_unlocked) 
		
		# Subroutines Unlock & Tab Management
		var subroutines_unlocked = GameManager.upgrades["unlock_subroutines"]["level"] == 1
		unlock_subroutines_btn.visible = !subroutines_unlocked
		tab_container.set_tab_hidden(2, !subroutines_unlocked)
		
		# Update Kinetics Button Text
		var speed_lvl = GameManager.upgrades["speed"]["level"]
		var speed_cost = GameManager.get_upgrade_cost("speed")
		upgrade_speed_btn.text = "> Overclock_Thrusters.sh -- [ Lvl " + str(speed_lvl) + " ] (Cost: " + str(speed_cost) + ")"
		
		# Update Idle Button Text
		var idle_lvl = GameManager.upgrades["idle_miner"]["level"]
		var idle_cost = GameManager.get_upgrade_cost("idle_miner")
		upgrade_idle_btn.text = "> Execute_Daemon: [ Bit_Miner.exe ] -- Lvl " + str(idle_lvl) + " (Cost: " + str(idle_cost) + ")"
		
		var ext_lvl = GameManager.upgrades["extraction_power"]["level"]
		var ext_cost = GameManager.get_upgrade_cost("extraction_power")
		upgrade_extraction_btn.text = "> Override_Extraction.sh -- [ Lvl " + str(ext_lvl) + " ] (Cost: " + str(ext_cost) + ")"
		# --- SECRET UNLOCK LOGIC ---
		
		# Only reveal the Multi-Thread button if Extraction is Level 10 or higher
		if ext_lvl >= 10:
			upgrade_multithread_btn.visible = true
			
			# Update its text
			var mt_lvl = GameManager.upgrades["multi_thread"]["level"]
			var mt_cost = GameManager.get_upgrade_cost("multi_thread")
			upgrade_multithread_btn.text = "> Multi_Thread.exe -- [ Lvl " + str(mt_lvl) + " ] (Cost: " + str(mt_cost) + ")"
		else:
			upgrade_multithread_btn.visible = false
			
			# --- PERIMETER BUS SECRET UNLOCK ---
		# Checks if your base bit miner is level 10
		var miner_lvl = GameManager.upgrades["idle_miner"]["level"] 
		
		if miner_lvl >= 10:
			upgrade_bus_btn.visible = true
			var bus_lvl = GameManager.upgrades["perimeter_bus"]["level"]
			var bus_cost = GameManager.get_upgrade_cost("perimeter_bus")
			# Properly formatted to match your other upgrades
			upgrade_bus_btn.text = "> Perimeter_Bus.exe -- [ Lvl " + str(bus_lvl) + " ] (Cost: " + str(bus_cost) + ")"
		else:
			upgrade_bus_btn.visible = false
# --- THE FIBER OPTIC ARRAY ---

func update_pulse_lines() -> void:
	# (Removed the z_index line so these stay safely under the UI)
	
	var total_miners = GameManager.stats["idle_generation"]
	var max_visual_lines = 500 
	
	var target_lines = min(total_miners, max_visual_lines)
	var current_lines = pulse_manager.get_child_count()
	
	var compression_ratio = max(1.0, float(total_miners) / float(max_visual_lines))
	var line_thickness = clamp(1.0 + (compression_ratio / 20.0), 1.0, 6.0)
	
	# 1. Update existing lines safely (Only touch Width, let the Anchor handle Height)
	for line in pulse_manager.get_children():
		line.size.x = line_thickness 
	
	# 2. Spawn missing lines
	while current_lines < target_lines:
		var line = ColorRect.new()
		
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE 
		line.color = Color(0.9, 0.9, 0.9, 0.0) 
		var glow_material = CanvasItemMaterial.new()
		glow_material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		line.material = glow_material
		
		line.set_anchors_preset(Control.PRESET_LEFT_WIDE)
		
		# THE FIX: Only set custom minimum width. Godot's anchor will perfectly stretch the height!
		line.custom_minimum_size.x = line_thickness
		line.size.x = line_thickness 
		
		var max_x = get_viewport_rect().size.x - line_thickness
		line.position.x = randf_range(0.0, max_x)
		
		pulse_manager.add_child(line)
		current_lines += 1
		
func start_pulse_animation() -> void:
	var pulse_tween = create_tween().set_loops()
	
	# Fades to 15% opacity (Additive blending makes this look much brighter when they stack!)
	pulse_tween.tween_method(_set_array_alpha, 0.0, 0.15, 2.0).set_ease(Tween.EASE_IN_OUT)
	pulse_tween.tween_method(_set_array_alpha, 0.15, 0.0, 2.0).set_ease(Tween.EASE_IN_OUT)
	pulse_tween.tween_interval(1.5)

func _set_array_alpha(value: float) -> void:
	# This function is called rapidly by the tween, applying the exact alpha to EVERY line at once
	for line in pulse_manager.get_children():
		line.color.a = value
		
func _on_upgrade_extraction_pressed() -> void:
	var cost = GameManager.get_upgrade_cost("extraction_power")
	if DataManager.bits >= cost:
		DataManager.add_bits(-cost)
		GameManager.upgrades["extraction_power"]["level"] += 1
		update_ui()
func _sync_anomalies() -> void:
	var target_amount = GameManager.stats["max_anomalies"]
	var current_amount = anomaly_container.get_child_count()
	
	# If we have less anomalies than our stat allows, spawn the missing ones!
	while current_amount < target_amount:
		var new_anomaly = ANOMALY_SCENE.instantiate()
		anomaly_container.add_child(new_anomaly)
		# (The anomaly.gd script's _ready() function will automatically teleport it to a safe random spot!)
		current_amount += 1

func _on_upgrade_multithread_pressed() -> void:
	var cost = GameManager.get_upgrade_cost("multi_thread")
	if DataManager.bits >= cost:
		DataManager.add_bits(-cost)
		GameManager.upgrades["multi_thread"]["level"] += 1
		GameManager.stats["max_anomalies"] += 1
		_sync_anomalies() # Instantly spawns the new target!
		update_ui()

func _on_upgrade_bus_pressed() -> void:
	var cost = GameManager.get_upgrade_cost("perimeter_bus")
	if DataManager.bits >= cost:
		DataManager.add_bits(-cost)
		GameManager.upgrades["perimeter_bus"]["level"] += 1
		perimeter_bus._sync_packets() 
		update_ui()
