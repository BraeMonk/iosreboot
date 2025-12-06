extends Node

signal new_discovery(type: String, details: Dictionary)

var islands_discovered: Dictionary = {}
var pois_discovered: int = 0
var resources_gathered: Dictionary = {}
var total_distance: float = 0.0

func discover_island(seed: int, biome: String) -> void:
	if islands_discovered.has(seed):
		return
	islands_discovered[seed] = {"biome": biome, "pois": []}
	var stats: Node = get_node("/root/PlayerStats")
	stats.add_experience(50)
	new_discovery.emit("island", {"seed": seed, "biome": biome})

func discover_poi(poi_type: String, seed: int) -> void:
	if islands_discovered.has(seed):
		var island: Dictionary = islands_discovered[seed]
		if not island["pois"].has(poi_type):
			island["pois"].append(poi_type)
	pois_discovered += 1
	var stats: Node = get_node("/root/PlayerStats")
	stats.add_experience(75)
	new_discovery.emit("poi", {"type": poi_type})

func track_resource(resource_type: String, amount: int) -> void:
	var current: int = resources_gathered.get(resource_type, 0)
	resources_gathered[resource_type] = current + amount

func add_distance(dist: float) -> void:
	total_distance += dist

func get_total_islands() -> int:
	return islands_discovered.size()

func to_dict() -> Dictionary:
	return {
		"islands": islands_discovered,
		"pois": pois_discovered,
		"resources": resources_gathered,
		"distance": total_distance
	}

func from_dict(d: Dictionary) -> void:
	islands_discovered = d.get("islands", {})
	pois_discovered = d.get("pois", 0)
	resources_gathered = d.get("resources", {})
	total_distance = d.get("distance", 0.0)