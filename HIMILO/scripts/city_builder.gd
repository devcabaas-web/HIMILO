## HIMILO — City Environment Builder
## Procedurally constructs a compact city block with roads, buildings,
## sidewalks, street lights, and props using PBR materials.
## Attach to a Node3D in the main scene.

extends Node3D

# --- Materials ---
var mat_asphalt: StandardMaterial3D
var mat_concrete: StandardMaterial3D
var mat_building_glass: StandardMaterial3D
var mat_metal: StandardMaterial3D
var mat_road_line: StandardMaterial3D

# --- City parameters ---
@export var city_size: int = 3  # blocks per side
@export var block_size: float = 40.0
@export var road_width: float = 8.0
@export var building_min_height: float = 8.0
@export var building_max_height: float = 35.0

func _ready() -> void:
	_load_materials()
	_build_ground()
	_build_roads()
	_build_buildings()
	_build_sidewalks()
	_build_street_lights()
	_build_props()

func _load_materials() -> void:
	mat_asphalt = load("res://materials/asphalt.tres")
	mat_concrete = load("res://materials/concrete.tres")
	mat_building_glass = load("res://materials/building_glass.tres")
	mat_metal = load("res://materials/metal.tres")
	mat_road_line = load("res://materials/road_line.tres")

func _build_ground() -> void:
	var total_size := (city_size * block_size + road_width) * 2.0
	var ground := MeshInstance3D.new()
	ground.name = "Ground"
	var plane := PlaneMesh.new()
	plane.size = Vector2(total_size, total_size)
	ground.mesh = plane
	ground.material_override = mat_asphalt
	ground.position = Vector3.ZERO
	add_child(ground)

	# Static body for ground collision
	var body := StaticBody3D.new()
	body.name = "GroundBody"
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(total_size, 0.1, total_size)
	col.shape = shape
	col.position = Vector3(0, -0.05, 0)
	body.add_child(col)
	add_child(body)

func _build_roads() -> void:
	var half_extent := city_size * block_size * 0.5
	# Main roads along X axis
	for i in range(city_size + 1):
		var z := -half_extent + i * block_size
		var road := MeshInstance3D.new()
		road.name = "RoadX_%d" % i
		var road_plane := PlaneMesh.new()
		road_plane.size = Vector2(half_extent * 2.0 + road_width, road_width)
		road.mesh = road_plane
		road.material_override = mat_asphalt
		road.position = Vector3(0, 0.01, z)
		add_child(road)
		# Center line
		_add_road_line(Vector3(0, 0.02, z), Vector3(half_extent * 2.0, 0.02, 0.15), true)

	# Main roads along Z axis
	for i in range(city_size + 1):
		var x := -half_extent + i * block_size
		var road := MeshInstance3D.new()
		road.name = "RoadZ_%d" % i
		var road_plane := PlaneMesh.new()
		road_plane.size = Vector2(road_width, half_extent * 2.0 + road_width)
		road.mesh = road_plane
		road.material_override = mat_asphalt
		road.position = Vector3(x, 0.01, 0)
		add_child(road)
		# Center line
		_add_road_line(Vector3(x, 0.02, 0), Vector3(0.15, 0.02, half_extent * 2.0), false)

func _add_road_line(pos: Vector3, size: Vector3, is_x: bool) -> void:
	var line := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	line.mesh = box
	line.material_override = mat_road_line
	line.position = pos
	add_child(line)

func _build_buildings() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 12345  # Deterministic city
	var half_extent := city_size * block_size * 0.5

	for bx in range(city_size):
		for bz in range(city_size):
			var block_center := Vector3(
				-half_extent + bx * block_size + block_size * 0.5 + road_width * 0.5,
				0,
				-half_extent + bz * block_size + block_size * 0.5 + road_width * 0.5
			)
			# Place 2-4 buildings per block
			var buildings_per_block := rng.randi_range(2, 4)
			for b in range(buildings_per_block):
				var offset := Vector3(
					rng.randf_range(-block_size * 0.3, block_size * 0.3),
					0,
					rng.randf_range(-block_size * 0.3, block_size * 0.3)
				)
				var height := rng.randf_range(building_min_height, building_max_height)
				var width := rng.randf_range(6.0, 12.0)
				var depth := rng.randf_range(6.0, 12.0)
				_create_building(block_center + offset, width, height, depth, rng)

func _create_building(pos: Vector3, w: float, h: float, d: float, rng: RandomNumberGenerator) -> void:
	var building := StaticBody3D.new()
	building.name = "Building"
	building.position = pos + Vector3(0, h * 0.5, 0)

	# Main structure
	var structure := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(w, h, d)
	structure.mesh = box
	structure.material_override = mat_concrete
	building.add_child(structure)

	# Window grid (simplified — emissive panels on facades)
	var floors := int(h / 3.0)
	var cols_x := int(w / 2.0)
	var cols_z := int(d / 2.0)

	for floor in range(floors):
		var y := -h * 0.5 + 2.0 + floor * 3.0
		# Windows on +X face
		for c in range(cols_z):
			var wz := -d * 0.5 + 1.0 + c * 2.0
			_add_window(building, Vector3(w * 0.5 + 0.05, y, wz), Vector3(0.05, 1.2, 1.2))
		# Windows on -X face
		for c in range(cols_z):
			var wz := -d * 0.5 + 1.0 + c * 2.0
			_add_window(building, Vector3(-w * 0.5 - 0.05, y, wz), Vector3(0.05, 1.2, 1.2))
		# Windows on +Z face
		for c in range(cols_x):
			var wx := -w * 0.5 + 1.0 + c * 2.0
			_add_window(building, Vector3(wx, y, d * 0.5 + 0.05), Vector3(1.2, 1.2, 0.05))
		# Windows on -Z face
		for c in range(cols_x):
			var wx := -w * 0.5 + 1.0 + c * 2.0
			_add_window(building, Vector3(wx, y, -d * 0.5 - 0.05), Vector3(1.2, 1.2, 0.05))

	# Collision
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(w, h, d)
	col.shape = shape
	building.add_child(col)

	add_child(building)

func _add_window(parent: StaticBody3D, pos: Vector3, size: Vector3) -> void:
	var win := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	win.mesh = box
	win.material_override = mat_building_glass
	win.position = pos
	parent.add_child(win)

func _build_sidewalks() -> void:
	var half_extent := city_size * block_size * 0.5
	# Sidewalk strips along each road
	for i in range(city_size + 1):
		var z := -half_extent + i * block_size
		for side in [-1, 1]:
			var sw := MeshInstance3D.new()
			sw.name = "SidewalkX_%d_%d" % [i, side]
			var plane := PlaneMesh.new()
			plane.size = Vector2(half_extent * 2.0, 2.0)
			sw.mesh = plane
			sw.material_override = mat_concrete
			sw.position = Vector3(0, 0.015, z + side * (road_width * 0.5 + 1.0))
			add_child(sw)

		var x := -half_extent + i * block_size
		for side in [-1, 1]:
			var sw := MeshInstance3D.new()
			sw.name = "SidewalkZ_%d_%d" % [i, side]
			var plane := PlaneMesh.new()
			plane.size = Vector2(2.0, half_extent * 2.0)
			sw.mesh = plane
			sw.material_override = mat_concrete
			sw.position = Vector3(x + side * (road_width * 0.5 + 1.0), 0.015, 0)
			add_child(sw)

func _build_street_lights() -> void:
	var half_extent := city_size * block_size * 0.5
	var light_count := 0
	for i in range(city_size + 1):
		var z := -half_extent + i * block_size
		for x_pos in range(-int(half_extent) + 10, int(half_extent), 20):
			_create_street_light(Vector3(x_pos, 0, z + road_width * 0.5 + 1.5))
			light_count += 1

func _create_street_light(pos: Vector3) -> void:
	var pole := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.05
	cyl.bottom_radius = 0.08
	cyl.height = 5.0
	pole.mesh = cyl
	pole.material_override = mat_metal
	pole.position = pos + Vector3(0, 2.5, 0)
	add_child(pole)

	# Lamp head
	var lamp := MeshInstance3D.new()
	var lamp_box := BoxMesh.new()
	lamp_box.size = Vector3(0.3, 0.15, 0.5)
	lamp.mesh = lamp_box
	var lamp_mat := StandardMaterial3D.new()
	lamp_mat.albedo_color = Color(1.0, 0.9, 0.7, 1)
	lamp_mat.emission_enabled = true
	lamp_mat.emission = Color(1.0, 0.85, 0.6, 1)
	lamp_mat.emission_energy_multiplier = 2.0
	lamp.material_override = lamp_mat
	lamp.position = pos + Vector3(0, 5.0, 0)
	add_child(lamp)

	# OmniLight for actual illumination (limited range for performance)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.85, 0.6)
	light.light_energy = 1.5
	light.omni_range = 8.0
	light.position = pos + Vector3(0, 4.8, 0)
	add_child(light)

func _build_props() -> void:
	# A few dumpsters, benches, etc.
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	var half_extent := city_size * block_size * 0.5

	for i in range(10):
		var x := rng.randf_range(-half_extent, half_extent)
		var z := rng.randf_range(-half_extent, half_extent)
		# Skip if on a road
		var on_road := false
		for r in range(city_size + 1):
			var road_pos := -half_extent + r * block_size
			if abs(x - road_pos) < road_width or abs(z - road_pos) < road_width:
				on_road = true
				break
		if on_road:
			continue

		# Dumpster
		var dumpster := MeshInstance3D.new()
		var d_box := BoxMesh.new()
		d_box.size = Vector3(1.5, 1.0, 1.0)
		dumpster.mesh = d_box
		var dump_mat := StandardMaterial3D.new()
		dump_mat.albedo_color = Color(0.1, 0.3, 0.15, 1)
		dump_mat.metallic = 0.5
		dump_mat.roughness = 0.5
		dumpster.material_override = dump_mat
		dumpster.position = Vector3(x, 0.5, z)
		add_child(dumpster)