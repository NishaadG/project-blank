extends Node

signal bits_changed(new_total: int)
var bits: int = 500000000
var idle_timer: Timer

func _ready() -> void:
	# Create an invisible clock through code
	idle_timer = Timer.new()
	idle_timer.wait_time = 1.0 # Tick every 1 second
	idle_timer.autostart = true
	add_child(idle_timer)
	
	# Connect the clock tick to our function
	idle_timer.timeout.connect(_on_idle_tick)

func add_bits(amount: int) -> void:
	bits += amount
	bits_changed.emit(bits)

# This runs every single second automatically
func _on_idle_tick() -> void:
	var generation = GameManager.stats["idle_generation"]
	if generation > 0:
		add_bits(generation)
