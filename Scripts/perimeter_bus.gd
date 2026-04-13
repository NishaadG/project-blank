extends Node2D

@onready var screen_size = get_viewport_rect().size

var track: Path2D
var packets: Array[PathFollow2D] = []
var idle_timer: Timer

func _ready() -> void:
	z_index = 100 
	
	track = Path2D.new()
	var curve = Curve2D.new()
	curve.add_point(Vector2(0, 0)) 
	curve.add_point(Vector2(screen_size.x, 0)) 
	curve.add_point(Vector2(screen_size.x, screen_size.y)) 
	curve.add_point(Vector2(0, screen_size.y)) 
	curve.add_point(Vector2(0, 0)) 
	track.curve = curve
	add_child(track)
	
	idle_timer = Timer.new()
	idle_timer.wait_time = 1.0
	idle_timer.autostart = true
	idle_timer.timeout.connect(_on_idle_tick)
	add_child(idle_timer)
	
	_sync_packets()

func _process(delta: float) -> void:
	var bus_lvl = GameManager.upgrades["perimeter_bus"]["level"]
	if bus_lvl == 0:
		return 
		
	# SPEED: Calm, readable speed that caps at 250px/s
	var current_speed = clamp(40.0 + float(bus_lvl), 40.0, 250.0)

	for packet in packets:
		packet.progress += current_speed * delta

func _sync_packets() -> void:
	var bus_lvl = GameManager.upgrades["perimeter_bus"]["level"]
	
	# THE FIX: 1:1 Scaling up to 500, then decrease the rate
	var target_amount = 0
	if bus_lvl <= 500:
		target_amount = bus_lvl # Exactly 1 packet per level
	else:
		# After 500, the brakes kick in (1 packet every 10 levels)
		target_amount = 500 + int((bus_lvl - 500) / 10.0) 
		
	var current_amount = packets.size()
	
	# COLOR: Scales much slower so it doesn't max out until around 500 packets
	var brightness = clamp(0.2 + (target_amount * 0.0008), 0.2, 0.6)
	var current_color = Color(brightness, brightness, brightness, 1.0)
	
	while current_amount < target_amount:
		var new_follower = PathFollow2D.new()
		new_follower.loop = true
		new_follower.rotates = true 
		
		var visual = ColorRect.new()
		visual.size = Vector2(8, 3) 
		visual.position = Vector2(-4, -1.5) 
		new_follower.add_child(visual)
		
		track.add_child(new_follower)
		new_follower.progress_ratio = randf() 
		
		packets.append(new_follower)
		current_amount += 1
		
	for packet in packets:
		var vis = packet.get_child(0) as ColorRect
		if vis:
			vis.color = current_color

func _on_idle_tick() -> void:
	var bus_lvl = GameManager.upgrades["perimeter_bus"]["level"]
	if bus_lvl > 0:
		var payout = bus_lvl * 15 
		DataManager.add_bits(payout)
