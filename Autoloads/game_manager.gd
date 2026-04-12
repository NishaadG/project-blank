extends Node

# Tracks the current UI phase
var current_phase: int = 0

# Core player stats
var stats: Dictionary = {
	"speed_multiplier": 4.0, 
	"max_speed": 1500.0,
	"safe_zone_top": 0.0,
	"safe_zone_bottom": 1.0,
	"idle_generation": 0
}

# NEW: The upgrade data dictionary
var upgrades: Dictionary = {
	"speed": {
		"level": 0,
		"base_cost": 15,
		"cost_multiplier": 1.5 
	},
	"unlock_kinetics": {
		"level": 0,
		"base_cost": 20
	},
	"unlock_subroutines": {
		"level": 0,
		"base_cost": 50
	},
	# NEW: The Top HUD Firmware Upgrade
	"unlock_top_hud": {
		"level": 0,
		"base_cost": 30
	},
	"idle_miner": {
		"level": 0,
		"base_cost": 25,
		"cost_multiplier": 1.15
	},
	"extraction_power": {
		"level": 0,
		"base_cost": 50,
		"cost_multiplier": 1.5 # High multiplier! Next levels: 150, 450, 1350...
	}
}

# NEW: The mathematical cost function
func get_upgrade_cost(id: String) -> int:
	var u = upgrades[id]
	# Cost = Base * (Multiplier ^ Level)
	return int(u["base_cost"])	
