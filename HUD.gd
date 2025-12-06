extends CanvasLayer

@onready var root: Control = $Root
@onready var inventory_label: Label = $Root/InventoryLabel
@onready var message_label: Label = $Root/MessageLabel
@onready var island_label: Label = $Root/IslandLabel
@onready var map_panel: Control = $Root/MapPanel

# New UI elements
@onready var stats_panel: Panel = $Root/StatsPanel
@onready var level_label: Label = $Root/StatsPanel/VBox/LevelLabel
@onready var xp_bar: ProgressBar = $Root/StatsPanel/VBox/XPBar
@onready var health_bar: ProgressBar = $Root/StatsPanel/VBox/HealthBar
@onready var stamina_bar: ProgressBar = $Root/StatsPanel/VBox/StaminaBar

@onready var skill_menu: Panel = $Root/SkillMenu
@onready var skill_tree: VBoxContainer = $Root/SkillMenu/ScrollContainer/SkillTree

@onready var craft_menu: Panel = $Root/CraftMenu
@onready var recipe_list: VBoxContainer = $Root/CraftMenu/ScrollContainer/RecipeList

var message_timer: float = 0.0


func _ready() -> void:
	var inv: Node = get_node("/root/Inventory")
	inv.inventory_changed.connect(_on_inventory_changed)
	_on_inventory_changed()

	var stats: Node = get_node("/root/PlayerStats")
	stats.stats_changed.connect(_update_stats_display)
	stats.level_up.connect(_on_level_up)
	_update_stats_display()

	map_panel.visible = false
	skill_menu.visible = false
	craft_menu.visible = false
	
	_update_island_label()
	_build_skill_tree()
	_build_craft_menu()


func _process(delta: float) -> void:
	if message_timer > 0.0:
		message_timer -= delta
		if message_timer <= 0.0:
			message_label.text = ""


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_map"):
		map_panel.visible = not map_panel.visible
		map_panel.queue_redraw()
		if map_panel.visible:
			show_message("Map opened (M to close).", 1.5)
	
	elif event.is_action_pressed("ui_cancel"):  # ESC
		if skill_menu.visible:
			skill_menu.visible = false
		elif craft_menu.visible:
			craft_menu.visible = false
	
	elif event.is_action_pressed("ui_page_up"):  # Page Up for skills
		skill_menu.visible = not skill_menu.visible
		if skill_menu.visible:
			_build_skill_tree()
	
	elif event.is_action_pressed("ui_page_down"):  # Page Down for crafting
		craft_menu.visible = not craft_menu.visible
		if craft_menu.visible:
			_build_craft_menu()


func show_message(msg: String, duration: float = 2.0) -> void:
	message_label.text = msg
	message_timer = duration


func _on_inventory_changed() -> void:
	var inv: Node = get_node("/root/Inventory")
	var items: Dictionary = inv.call("get_items")

	var parts: Array[String] = []
	var keys: Array = items.keys()
	keys.sort()
	for k in keys:
		var key_str: String = str(k)
		var amt: int = int(items[key_str])
		parts.append(key_str.capitalize() + ": " + str(amt))

	if parts.size() == 0:
		inventory_label.text = "Inventory: (empty)"
	else:
		inventory_label.text = "Inventory: " + "  |  ".join(parts)


func _update_island_label() -> void:
	var gs: Node = get_node("/root/GameState")
	var seed: int = gs.current_seed
	var biome: String = gs.current_biome
	island_label.text = "Island " + str(seed) + " (" + biome + ")"


func _update_stats_display() -> void:
	var stats: Node = get_node("/root/PlayerStats")
	
	level_label.text = "Level " + str(stats.level)
	
	if stats.skill_points > 0:
		level_label.text += " [" + str(stats.skill_points) + " SP]"
	
	var xp_needed: int = stats.call("_xp_for_next_level")
	xp_bar.max_value = xp_needed
	xp_bar.value = stats.experience
	
	health_bar.max_value = stats.max_health
	health_bar.value = stats.current_health
	
	stamina_bar.max_value = stats.max_stamina
	stamina_bar.value = stats.current_stamina


func _on_level_up(new_level: int) -> void:
	show_message("LEVEL UP! Now level " + str(new_level) + "!", 3.0)


func _build_skill_tree() -> void:
	# Clear existing
	for child in skill_tree.get_children():
		child.queue_free()
	
	var stats: Node = get_node("/root/PlayerStats")
	
	# Title
	var title := Label.new()
	title.text = "=== SKILL TREE (PageUp) ==="
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	skill_tree.add_child(title)
	
	var sp_label := Label.new()
	sp_label.text = "Skill Points: " + str(stats.skill_points)
	skill_tree.add_child(sp_label)
	
	_add_separator(skill_tree)
	
	# Explorer tree
	_add_skill_category(skill_tree, "EXPLORER")
	_add_skill_button(skill_tree, "explorer_speed", "Swift Feet", "Move speed +" + str(stats.explorer_speed * 15))
	_add_skill_button(skill_tree, "explorer_vision", "Eagle Eye", "Discovery range +" + str(stats.explorer_vision * 50))
	_add_skill_button(skill_tree, "explorer_luck", "Fortune's Favor", "Resource bonus +" + str(int(stats.explorer_luck * 15)) + "%")
	
	_add_separator(skill_tree)
	
	# Craftsman tree
	_add_skill_category(skill_tree, "CRAFTSMAN")
	_add_skill_button(skill_tree, "craftsman_efficiency", "Efficient Craft", str(stats.craftsman_efficiency * 10) + "% to save materials")
	_add_skill_button(skill_tree, "craftsman_quality", "Master Craft", "+" + str(stats.craftsman_quality) + " quality bonus")
	_add_skill_button(skill_tree, "craftsman_speed", "Quick Hands", str(int(stats.craftsman_speed * 10)) + "% faster crafting")
	
	_add_separator(skill_tree)
	
	# Navigator tree
	_add_skill_category(skill_tree, "NAVIGATOR")
	_add_skill_button(skill_tree, "navigator_sailing", "Master Sailor", "Sail faster")
	_add_skill_button(skill_tree, "navigator_weather", "Storm Walker", "Weather resistance")
	_add_skill_button(skill_tree, "navigator_charts", "Cartographer", "Better map reveals")


func _add_skill_category(container: VBoxContainer, title: String) -> void:
	var label := Label.new()
	label.text = "--- " + title + " ---"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	container.add_child(label)


func _add_skill_button(container: VBoxContainer, skill_name: String, display_name: String, desc: String) -> void:
	var stats: Node = get_node("/root/PlayerStats")
	var current_level: int = stats.get(skill_name)
	
	var hbox := HBoxContainer.new()
	
	var btn := Button.new()
	btn.text = "+"
	btn.custom_minimum_size = Vector2(30, 30)
	btn.disabled = not stats.can_upgrade_skill(skill_name)
	btn.pressed.connect(_on_skill_upgrade.bind(skill_name))
	hbox.add_child(btn)
	
	var label := Label.new()
	label.text = display_name + " [" + str(current_level) + "/5] - " + desc
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.add_child(label)
	
	container.add_child(hbox)


func _add_separator(container: VBoxContainer) -> void:
	var sep := HSeparator.new()
	container.add_child(sep)


func _on_skill_upgrade(skill_name: String) -> void:
	var stats: Node = get_node("/root/PlayerStats")
	if stats.upgrade_skill(skill_name):
		show_message("Skill upgraded!", 1.5)
		_build_skill_tree()


func _build_craft_menu() -> void:
	# Clear existing
	for child in recipe_list.get_children():
		child.queue_free()
	
	var crafting: Node = get_node("/root/CraftingSystem")
	var inv: Node = get_node("/root/Inventory")
	
	# Title
	var title := Label.new()
	title.text = "=== CRAFTING (PageDown) ==="
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	recipe_list.add_child(title)
	
	_add_separator(recipe_list)
	
	# Show all unlocked recipes
	var unlocked: Array = crafting.get_unlocked_recipes()
	var all_recipes: Dictionary = crafting.get_all_recipes()
	
	for recipe_id in unlocked:
		if not all_recipes.has(recipe_id):
			continue
		
		var recipe: Dictionary = all_recipes[recipe_id]
		var can_craft: bool = crafting.can_craft(recipe_id)
		
		var vbox := VBoxContainer.new()
		
		# Recipe name and description
		var name_label := Label.new()
		name_label.text = recipe["name"]
		vbox.add_child(name_label)
		
		var desc_label := Label.new()
		desc_label.text = recipe.get("description", "")
		desc_label.modulate = Color(0.7, 0.7, 0.7)
		vbox.add_child(desc_label)
		
		# Cost
		var cost: Dictionary = recipe.get("cost", {})
		var cost_text: String = "Cost: "
		var cost_parts: Array[String] = []
		for mat in cost:
			var need: int = cost[mat]
			var have: int = inv.get_amount(str(mat))
			var color_code: String = "[color=red]" if have < need else "[color=green]"
			cost_parts.append(color_code + str(mat).capitalize() + " " + str(have) + "/" + str(need) + "[/color]")
		
		var cost_label := RichTextLabel.new()
		cost_label.bbcode_enabled = true
		cost_label.text = "Cost: " + " | ".join(cost_parts)
		cost_label.fit_content = true
		cost_label.scroll_active = false
		cost_label.custom_minimum_size = Vector2(0, 25)
		vbox.add_child(cost_label)
		
		# Craft button
		var btn := Button.new()
		btn.text = "Craft " + recipe["name"]
		btn.disabled = not can_craft
		btn.pressed.connect(_on_craft_recipe.bind(recipe_id))
		vbox.add_child(btn)
		
		_add_separator(vbox)
		
		recipe_list.add_child(vbox)


func _on_craft_recipe(recipe_id: String) -> void:
	var crafting: Node = get_node("/root/CraftingSystem")
	if crafting.craft_item(recipe_id):
		var recipes: Dictionary = crafting.get_all_recipes()
		var recipe: Dictionary = recipes.get(recipe_id, {})
		show_message("Crafted " + recipe.get("name", recipe_id) + "!", 2.0)
		_build_craft_menu()
