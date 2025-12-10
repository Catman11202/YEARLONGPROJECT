# GameManager.gd
extends Node

# --- Game State Variables ---
var current_game_state: String = "MENU"
var current_level_name: String = ""

# --- Player Data ---
var player_health: int = 100
var has_gun: bool = false
var has_bowie_knife: bool = false
var ammo: Dictionary = {"pistol": 0, "shotgun": 0}
var inventory: Array = []
var infection_level: int = 0
var skull_mark_active: bool = false
var gas_station_cashier_state: String = "ALIVE_HOSTILE"
var collected_pill_bottle: bool = false
var has_soda_and_jerky: bool = false

# --- Signals ---
signal game_state_changed(new_state)
signal level_loaded(level_name)
signal player_health_changed(new_health)
signal inventory_updated()
signal infection_progressed(new_level)
signal skull_mark_activated()


func _ready():
	set_process(false)
	print("GameManager initialized.")

# --- Scene Management ---
func load_level(path: String):
	if get_tree().current_scene:
		get_tree().current_scene.queue_free()

	var next_scene_res = load(path)
	if next_scene_res == null:
		push_error("Error: Could not load scene at path: " + path)
		return

	var next_scene_instance = next_scene_res.instantiate()
	get_tree().root.add_child(next_scene_instance)
	get_tree().current_scene = next_scene_instance

	current_level_name = next_scene_instance.name

	game_state_changed.emit("PLAYING")
	level_loaded.emit(current_level_name)

	print("Loaded level: %s" % current_level_name)


func change_game_state(new_state: String):
	if current_game_state != new_state:
		current_game_state = new_state
		game_state_changed.emit(new_state)
		print("Game state changed to: %s" % new_state)

# --- Player Data ---
func take_damage(amount: int):
	player_health = max(0, player_health - amount)
	player_health_changed.emit(player_health)

	if player_health == 0:
		change_game_state("GAME_OVER")
		print("Player defeated!")

func heal_player(amount: int):
	player_health = min(100, player_health + amount)
	player_health_changed.emit(player_health)

func add_item_to_inventory(item_name: String):
	if not inventory.has(item_name):
		inventory.append(item_name)
		inventory_updated.emit()
		print("Added %s to inventory." % item_name)

func remove_item_from_inventory(item_name: String):
	if inventory.has(item_name):
		inventory.erase(item_name)
		inventory_updated.emit()
		print("Removed %s from inventory." % item_name)

func has_item(item_name: String) -> bool:
	return inventory.has(item_name)

func progress_infection():
	infection_level += 1
	infection_progressed.emit(infection_level)
	print("Infection level progressed to: %d" % infection_level)

func activate_skull_mark():
	skull_mark_active = true
	skull_mark_activated.emit()
	print("Skull mark activated!")

# --- Save / Load ---
func save_game():
	var save_dict = {
		"player_health": player_health,
		"has_gun": has_gun,
		"has_bowie_knife": has_bowie_knife,
		"ammo": ammo,
		"inventory": inventory,
		"infection_level": infection_level,
		"skull_mark_active": skull_mark_active,
		"gas_station_cashier_state": gas_station_cashier_state,
		"collected_pill_bottle": collected_pill_bottle,
		"current_level_path": get_tree().current_scene.scene_file_path if get_tree().current_scene else ""
	}

	var file = FileAccess.open("user://savegame.save", FileAccess.WRITE)
	if file:
		file.store_line(JSON.stringify(save_dict))
		file.close()
		print("Game saved.")
	else:
		print("Error saving game.")

func load_game():
	var file = FileAccess.open("user://savegame.save", FileAccess.READ)
	if file == null:
		print("No save game found.")
		return

	var json_string = file.get_as_text()
	file.close()

	var save_dict = JSON.parse_string(json_string)
	if typeof(save_dict) != TYPE_DICTIONARY:
		print("Error parsing save data.")
		return

	# Restore data
	player_health = save_dict.get("player_health", 100)
	has_gun = save_dict.get("has_gun", false)
	has_bowie_knife = save_dict.get("has_bowie_knife", false)
	ammo = save_dict.get("ammo", {"pistol": 0, "shotgun": 0})
	inventory = save_dict.get("inventory", [])
	infection_level = save_dict.get("infection_level", 0)
	skull_mark_active = save_dict.get("skull_mark_active", false)
	gas_station_cashier_state = save_dict.get("gas_station_cashier_state", "ALIVE_HOSTILE")
	collected_pill_bottle = save_dict.get("collected_pill_bottle", false)

	var level_path = save_dict.get("current_level_path", "")
	if level_path != "":
		load_level(level_path)

	# Emit updates
	player_health_changed.emit(player_health)
	inventory_updated.emit()
	infection_progressed.emit(infection_level)
	if skull_mark_active:
		skull_mark_activated.emit()

	print("Game loaded.")
