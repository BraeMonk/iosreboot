extends Node

signal stats_changed
signal level_up(new_level: int)

var level: int = 1
var experience: int = 0
var skill_points: int = 0

var explorer_speed: int = 0
var explorer_vision: int = 0
var explorer_luck: int = 0

var craftsman_efficiency: int = 0
var craftsman_quality: int = 0
var craftsman_speed: int = 0

var navigator_sailing: int = 0
var navigator_weather: int = 0
var navigator_charts: int = 0

var max_health: float = 100.0
var current_health: float = 100.0
var max_stamina: float = 100.0
var current_stamina: float = 100.0

var _move_speed_bonus: float = 0.0
var _discovery_range: float = 0.0
var _resource_multiplier: float = 1.0

func _ready() -> void:
	_recalculate_bonuses()

func add_experience(amount: int) -> void:
	experience += amount
	var xp_needed := experience_for_next_level()
	
	while experience >= xp_needed:
		experience -= xp_needed
		level += 1
		skill_points += 2
		max_health += 10.0
		max_stamina += 5.0
		current_health = max_health
		current_stamina = max_stamina
		level_up.emit(level)
		xp_needed = experience_for_next_level()
	
	stats_changed.emit()

func experience_for_next_level() -> int:
	return int(100.0 * pow(1.5, level - 1))

func can_upgrade_skill(skill_name: String) -> bool:
	if skill_points <= 0:
		return false
	var current := get(skill_name)
	return current < 5

func upgrade_skill(skill_name: String) -> bool:
	if not can_upgrade_skill(skill_name):
		return false
	
	var current := get(skill_name)
	set(skill_name, current + 1)
	skill_points -= 1
	_recalculate_bonuses()
	stats_changed.emit()
	return true

func _recalculate_bonuses() -> void:
	_move_speed_bonus = explorer_speed * 15.0
	_discovery_range = 50.0 + (explorer_vision * 50.0)
	_resource_multiplier = 1.0 + (explorer_luck * 0.15)

func get_move_speed_bonus() -> float:
	return _move_speed_bonus

func get_material_save_chance() -> float:
	return craftsman_efficiency * 0.1

func heal(amount: float) -> void:
	current_health = min(current_health + amount, max_health)
	stats_changed.emit()

func use_stamina(amount: float) -> bool:
	if current_stamina >= amount:
		current_stamina -= amount
		stats_changed.emit()
		return true
	return false

func restore_stamina(amount: float) -> void:
	current_stamina = min(current_stamina + amount, max_stamina)
	stats_changed.emit()

func to_dict() -> Dictionary:
	return {
		"level": level,
		"experience": experience,
		"skill_points": skill_points,
		"explorer_speed": explorer_speed,
		"explorer_vision": explorer_vision,
		"explorer_luck": explorer_luck,
		"craftsman_efficiency": craftsman_efficiency,
		"craftsman_quality": craftsman_quality,
		"craftsman_speed": craftsman_speed,
		"navigator_sailing": navigator_sailing,
		"navigator_weather": navigator_weather,
		"navigator_charts": navigator_charts,
		"current_health": current_health,
		"current_stamina": current_stamina
	}

func from_dict(d: Dictionary) -> void:
	level = d.get("level", 1)
	experience = d.get("experience", 0)
	skill_points = d.get("skill_points", 0)
	explorer_speed = d.get("explorer_speed", 0)
	explorer_vision = d.get("explorer_vision", 0)
	explorer_luck = d.get("explorer_luck", 0)
	craftsman_efficiency = d.get("craftsman_efficiency", 0)
	craftsman_quality = d.get("craftsman_quality", 0)
	craftsman_speed = d.get("craftsman_speed", 0)
	navigator_sailing = d.get("navigator_sailing", 0)
	navigator_weather = d.get("navigator_weather", 0)
	navigator_charts = d.get("navigator_charts", 0)
	max_health = 100.0 + ((level - 1) * 10.0)
	max_stamina = 100.0 + ((level - 1) * 5.0)
	current_health = d.get("current_health", max_health)
	current_stamina = d.get("current_stamina", max_stamina)
	_recalculate_bonuses()
	stats_changed.emit()