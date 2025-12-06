extends Node

const SAVE_PATH := "user://savegame.json"

func save_game() -> void:
	var gs = get_node_or_null("/root/GameState")
	var inv = get_node_or_null("/root/Inventory")
	var stats = get_node_or_null("/root/PlayerStats")
	var journal = get_node_or_null("/root/DiscoveryJournal")
	var crafting = get_node_or_null("/root/CraftingSystem")

	if gs == null or inv == null:
		return

	var data: Dictionary = {
		"game_state": gs.to_dict(),
		"inventory": inv.get_items()
	}
	
	# Add new systems if they exist
	if stats != null:
		data["player_stats"] = stats.to_dict()
	
	if journal != null:
		data["discovery_journal"] = journal.to_dict()
	
	if crafting != null:
		data["crafting_system"] = crafting.to_dict()

	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data))
		f.close()


func load_game() -> void:
	var gs = get_node_or_null("/root/GameState")
	var inv = get_node_or_null("/root/Inventory")
	var stats = get_node_or_null("/root/PlayerStats")
	var journal = get_node_or_null("/root/DiscoveryJournal")
	var crafting = get_node_or_null("/root/CraftingSystem")

	if gs == null or inv == null:
		return

	if not FileAccess.file_exists(SAVE_PATH):
		gs.reset_defaults()
		if stats != null:
			stats.reset_defaults()
		if journal != null:
			journal.reset_defaults()
		return

	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if not f:
		gs.reset_defaults()
		if stats != null:
			stats.reset_defaults()
		if journal != null:
			journal.reset_defaults()
		return

	var txt := f.get_as_text()
	f.close()

	var parsed = JSON.parse_string(txt)
	if typeof(parsed) != TYPE_DICTIONARY:
		gs.reset_defaults()
		if stats != null:
			stats.reset_defaults()
		if journal != null:
			journal.reset_defaults()
		return

	var d: Dictionary = parsed

	if d.has("game_state"):
		gs.from_dict(d["game_state"])
	else:
		gs.reset_defaults()

	if d.has("inventory"):
		inv.items = d["inventory"]
		inv.inventory_changed.emit()
	
	if stats != null:
		if d.has("player_stats"):
			stats.from_dict(d["player_stats"])
		else:
			stats.reset_defaults()
	
	if journal != null:
		if d.has("discovery_journal"):
			journal.from_dict(d["discovery_journal"])
		else:
			journal.reset_defaults()
	
	if crafting != null:
		if d.has("crafting_system"):
			crafting.from_dict(d["crafting_system"])
