extends CharacterBody2D

@export var base_speed: float = 150.0

@onready var ia: Area2D = $InteractArea
@onready var GameState: Node = get_node("/root/GameState")
@onready var PlayerStats: Node = get_node("/root/PlayerStats")
@onready var DiscoveryJournal: Node = get_node("/root/DiscoveryJournal")
@onready var CraftingSystem: Node = get_node("/root/CraftingSystem")

var target: Area2D = null
var last_position: Vector2 = Vector2.ZERO

var has_stone_axe: bool = false
var has_iron_axe: bool = false
var has_stone_pickaxe: bool = false
var has_iron_pickaxe: bool = false
var has_compass: bool = false

const RAFT_COST := {
	"wood": 20,
	"fiber": 10
}

func _ready() -> void:
	ia.area_entered.connect(_on_enter)
	ia.area_exited.connect(_on_exit)
	last_position = global_position
	
	var inv: Node = get_node("/root/Inventory")
	inv.inventory_changed.connect(_update_equipment)
	_update_equipment()
	
	PlayerStats.level_up.connect(_on_level_up)

func _update_equipment() -> void:
	var inv: Node = get_node("/root/Inventory")
	has_stone_axe = inv.get_amount("stone_axe") > 0
	has_iron_axe = inv.get_amount("iron_axe") > 0
	has_stone_pickaxe = inv.get_amount("stone_pickaxe") > 0
	has_iron_pickaxe = inv.get_amount("iron_pickaxe") > 0
	has_compass = inv.get_amount("compass") > 0

func _physics_process(delta: float) -> void:
	var v: Vector2 = Vector2(
		Input.get_action_strength("move_right") - Input.get_action_strength("move_left"),
		Input.get_action_strength("move_down") - Input.get_action_strength("move_up")
	)
	
	if v.length() > 0.0:
		var speed: float = base_speed + PlayerStats.get_move_speed_bonus()
		v = v.normalized() * speed
		
		var dist: float = v.length() * delta
		DiscoveryJournal.add_distance(dist)
	
	velocity = v
	move_and_slide()
	
	if velocity.length() < 10.0:
		PlayerStats.restore_stamina(10.0 * delta)

func _input(e: InputEvent) -> void:
	if e.is_action_pressed("interact"):
		_interact()
	elif e.is_action_pressed("craft_raft"):
		_try_craft_raft()
	elif e.is_action_pressed("ui_accept"):
		_use_consumable()

func _on_enter(a: Area2D) -> void:
	if a.is_in_group("resource") or a.is_in_group("home_dock") or a.is_in_group("poi"):
		target = a
		var hud := _get_hud()
		if hud != null:
			if a.is_in_group("resource"):
				hud.call("show_message", "Press E to harvest", 1.5)
			elif a.is_in_group("home_dock"):
				hud.call("show_message", "Press E to dock", 1.5)
			elif a.is_in_group("poi"):
				hud.call("show_message", "Press E to investigate", 1.5)

func _on_exit(a: Area2D) -> void:
	if a == target:
		target = null

func _interact() -> void:
	if target != null:
		if target.is_in_group("resource") and target.has_method("harvest"):
			if not PlayerStats.use_stamina(5.0):
				var hud := _get_hud()
				if hud:
					hud.call("show_message", "Too tired!", 1.5)
				return
			
			var resource_type: String = target.resource_type if target.has_method("get") else ""
			var bonus_amount: int = 0
			
			if resource_type == "wood":
				if has_iron_axe:
					bonus_amount = 2
				elif has_stone_axe:
					bonus_amount = 1
			elif resource_type == "stone":
				if has_iron_pickaxe:
					bonus_amount = 2
				elif has_stone_pickaxe:
					bonus_amount = 1
			
			target.harvest()
			
			if bonus_amount > 0:
				var inv: Node = get_node("/root/Inventory")
				inv.add_item(resource_type, bonus_amount)
			
			DiscoveryJournal.track_resource(resource_type, 1 + bonus_amount)
			PlayerStats.add_experience(5)
			return

		if target.is_in_group("home_dock"):
			if not GameState.raft_unlocked:
				var hud := _get_hud()
				if hud:
					hud.call("show_message", "Need raft (Press R)", 2.0)
				return

			var main_dock: Node = get_tree().root.get_node("Main")
			if GameState.at_home and main_dock and main_dock.has_method("travel_back_from_home"):
				main_dock.travel_back_from_home()
				return
			elif not GameState.at_home and main_dock and main_dock.has_method("travel_to_home_island"):
				main_dock.travel_to_home_island()
				return

		if target.is_in_group("poi"):
			var poi_type: String = "unknown"
			if target.has_method("get"):
				poi_type = target.poi_type
			
			DiscoveryJournal.discover_poi(poi_type, GameState.current_seed)
			_apply_poi_effect(poi_type)
			
			var hud := _get_hud()
			if hud:
				hud.call("show_message", "Discovery! +75 XP", 2.0)
			return

	var world_node: Node = get_tree().get_first_node_in_group("world")
	if world_node and world_node.has_method("is_shore") and world_node.call("is_shore", global_position):
		if not GameState.raft_unlocked:
			var hud := _get_hud()
			if hud:
				hud.call("show_message", "Need raft (Press R)", 2.0)
			return

		var main_world: Node = get_tree().root.get_node("Main")
		if main_world and main_world.has_method("travel_to_new_island"):
			DiscoveryJournal.discover_island(GameState.current_seed, GameState.current_biome)
			main_world.travel_to_new_island()

func _apply_poi_effect(poi_type: String) -> void:
	match poi_type:
		"grove":
			PlayerStats.heal(30.0)
		"shrine":
			PlayerStats.restore_stamina(50.0)
		"crystal_pillar":
			PlayerStats.add_experience(25)
		"lantern":
			PlayerStats.heal(20.0)
			PlayerStats.restore_stamina(20.0)

func _try_craft_raft() -> void:
	if GameState.raft_unlocked:
		var hud := _get_hud()
		if hud:
			hud.call("show_message", "Already have raft", 1.5)
		return

	if not CraftingSystem.can_craft("raft"):
		var hud := _get_hud()
		if hud:
			hud.call("show_message", "Need 20 wood + 10 fiber", 2.0)
		return

	CraftingSystem.craft_item("raft")
	GameState.raft_unlocked = true

	var save: Node = get_node("/root/SaveManager")
	save.call("save_game")

	var hud := _get_hud()
	if hud:
		hud.call("show_message", "Raft built!", 2.0)

func _use_consumable() -> void:
	var inv: Node = get_node("/root/Inventory")
	
	if inv.get_amount("health_potion") > 0 and PlayerStats.current_health < PlayerStats.max_health:
		inv.remove_item("health_potion", 1)
		PlayerStats.heal(50.0)
		var hud := _get_hud()
		if hud:
			hud.call("show_message", "Used Health Potion +50 HP", 1.5)
		return
	
	if inv.get_amount("stamina_food") > 0 and PlayerStats.current_stamina < PlayerStats.max_stamina:
		inv.remove_item("stamina_food", 1)
		PlayerStats.restore_stamina(50.0)
		var hud := _get_hud()
		if hud:
			hud.call("show_message", "Used Energy Ration +50 SP", 1.5)
		return

func _on_level_up(new_level: int) -> void:
	CraftingSystem.check_level_unlocks(new_level)

func _get_hud() -> Node:
	var main: Node = get_tree().root.get_node("Main")
	if main == null:
		return null
	if main.has_node("HUD"):
		return main.get_node("HUD")
	return null