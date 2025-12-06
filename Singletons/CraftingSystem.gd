extends Node

signal recipe_unlocked(recipe_id: String)
signal item_crafted(recipe_id: String)

var recipes: Dictionary = {}
var unlocked_recipes: Array = []

func _ready() -> void:
	_initialize_recipes()

func _initialize_recipes() -> void:
	recipes = {
		"raft": {
			"name": "Basic Raft",
			"cost": {"wood": 20, "fiber": 10},
			"description": "Sail between islands",
			"xp_reward": 50,
			"auto_unlock": true
		},
		"stone_axe": {
			"name": "Stone Axe",
			"cost": {"wood": 3, "stone": 5},
			"description": "Harvest wood faster",
			"xp_reward": 25,
			"unlock_at_level": 2
		},
		"stone_pickaxe": {
			"name": "Stone Pickaxe",
			"cost": {"wood": 3, "stone": 8},
			"description": "Harvest stone faster",
			"xp_reward": 25,
			"unlock_at_level": 2
		},
		"compass": {
			"name": "Compass",
			"cost": {"iron": 8, "crystal": 2},
			"description": "Reveals POIs on map",
			"xp_reward": 100,
			"unlock_at_level": 4
		},
		"health_potion": {
			"name": "Health Potion",
			"cost": {"herb": 5, "berry": 3},
			"description": "Restores 50 HP",
			"xp_reward": 20,
			"unlock_at_level": 3
		},
		"stamina_food": {
			"name": "Energy Ration",
			"cost": {"berry": 8, "fiber": 2},
			"description": "Restores 50 stamina",
			"xp_reward": 20,
			"unlock_at_level": 3
		}
	}
	
	for recipe_id in recipes:
		if recipes[recipe_id].get("auto_unlock", false):
			unlock_recipe(recipe_id)

func check_level_unlocks(player_level: int) -> void:
	for recipe_id in recipes:
		if unlocked_recipes.has(recipe_id):
			continue
		var recipe: Dictionary = recipes[recipe_id]
		var unlock_level: int = recipe.get("unlock_at_level", 0)
		if unlock_level > 0 and player_level >= unlock_level:
			unlock_recipe(recipe_id)

func can_craft(recipe_id: String) -> bool:
	if not unlocked_recipes.has(recipe_id):
		return false
	var recipe: Dictionary = recipes.get(recipe_id, {})
	if recipe.is_empty():
		return false
	var cost: Dictionary = recipe.get("cost", {})
	var inv: Node = get_node("/root/Inventory")
	return inv.has_items(cost)

func craft_item(recipe_id: String) -> bool:
	if not can_craft(recipe_id):
		return false
	var recipe: Dictionary = recipes[recipe_id]
	var cost: Dictionary = recipe.get("cost", {})
	var inv: Node = get_node("/root/Inventory")
	var stats: Node = get_node("/root/PlayerStats")
	
	var save_chance: float = stats.get_material_save_chance()
	if randf() >= save_chance:
		inv.consume_items(cost)
	
	inv.add_item(recipe_id, 1)
	var xp_reward: int = recipe.get("xp_reward", 10)
	stats.add_experience(xp_reward)
	item_crafted.emit(recipe_id)
	return true

func unlock_recipe(recipe_id: String) -> void:
	if not unlocked_recipes.has(recipe_id):
		unlocked_recipes.append(recipe_id)
		recipe_unlocked.emit(recipe_id)

func is_unlocked(recipe_id: String) -> bool:
	return unlocked_recipes.has(recipe_id)

func to_dict() -> Dictionary:
	return {"unlocked_recipes": unlocked_recipes}

func from_dict(d: Dictionary) -> void:
	unlocked_recipes = d.get("unlocked_recipes", [])
	for recipe_id in recipes:
		if recipes[recipe_id].get("auto_unlock", false):
			if not unlocked_recipes.has(recipe_id):
				unlocked_recipes.append(recipe_id)