extends Node3D

const TILE_SIZE := 2.0
var gold := 500
var elixir := 500
var selected_building := "Gold Mine"
var buildings: Array[Node3D] = []
var gold_label: Label
var elixir_label: Label
var status_label: Label

func _ready() -> void:
	_build_world()
	_build_hud()
	_add_building("Town Hall", Vector3.ZERO, false)
	_add_building("Gold Mine", Vector3(-4, 0, -3), false)
	_add_building("Elixir Pump", Vector3(4, 0, -3), false)
	_update_hud()

func _build_world() -> void:
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(32, 32)
	ground.mesh = plane
	ground.position.y = -0.12
	var ground_mat := StandardMaterial3D.new()
	ground_mat.albedo_color = Color(0.30, 0.56, 0.25)
	ground_mat.roughness = 1.0
	ground.material_override = ground_mat
	add_child(ground)

	var camera := Camera3D.new()
	camera.position = Vector3(0, 15, 17)
	camera.rotation_degrees = Vector3(-42, 0, 0)
	camera.current = true
	camera.fov = 48
	add_child(camera)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -25, 0)
	sun.light_energy = 1.25
	add_child(sun)

	for x in range(-7, 8):
		for z in range(-7, 8):
			if (x + z) % 2 == 0:
				var marker := MeshInstance3D.new()
				var tile := BoxMesh.new()
				tile.size = Vector3(1.92, 0.025, 1.92)
				marker.mesh = tile
				marker.position = Vector3(x * TILE_SIZE, -0.09, z * TILE_SIZE)
				var mat := StandardMaterial3D.new()
				mat.albedo_color = Color(0.34, 0.61, 0.28, 0.45)
				mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				marker.material_override = mat
				add_child(marker)

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(root)

	var top := PanelContainer.new()
	top.position = Vector2(18, 16)
	top.custom_minimum_size = Vector2(360, 58)
	root.add_child(top)
	var resources := HBoxContainer.new()
	top.add_child(resources)
	gold_label = Label.new()
	gold_label.text = "Gold: 500"
	gold_label.add_theme_font_size_override("font_size", 22)
	resources.add_child(gold_label)
	var gap := Control.new()
	gap.custom_minimum_size.x = 24
	resources.add_child(gap)
	elixir_label = Label.new()
	elixir_label.text = "Elixir: 500"
	elixir_label.add_theme_font_size_override("font_size", 22)
	resources.add_child(elixir_label)

	var menu := PanelContainer.new()
	menu.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	menu.position = Vector2(-220, -250)
	menu.custom_minimum_size = Vector2(200, 230)
	root.add_child(menu)
	var column := VBoxContainer.new()
	menu.add_child(column)
	var heading := Label.new()
	heading.text = "BUILD"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 22)
	column.add_child(heading)
	for building_name in ["Gold Mine", "Elixir Pump", "Archer Tower", "Barracks", "Wall"]:
		var button := Button.new()
		button.text = building_name
		button.custom_minimum_size.y = 34
		button.pressed.connect(_select_building.bind(building_name))
		column.add_child(button)

	status_label = Label.new()
	status_label.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	status_label.position = Vector2(20, -48)
	status_label.text = "Choose a building, then tap an empty tile."
	status_label.add_theme_font_size_override("font_size", 18)
	root.add_child(status_label)

func _select_building(building_name: String) -> void:
	selected_building = building_name
	status_label.text = "Selected: %s — tap an empty tile to place it." % building_name

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed:
		_try_place_at(event.position)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_try_place_at(event.position)

func _try_place_at(screen_position: Vector2) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var origin := camera.project_ray_origin(screen_position)
	var direction := camera.project_ray_normal(screen_position)
	var hit = Plane(Vector3.UP, 0.0).intersects_ray(origin, direction)
	if hit == null:
		return
	var snapped := Vector3(round(hit.x / TILE_SIZE) * TILE_SIZE, 0, round(hit.z / TILE_SIZE) * TILE_SIZE)
	if abs(snapped.x) > 14 or abs(snapped.z) > 14:
		return
	for existing in buildings:
		if existing.position.distance_to(snapped) < 1.0:
			status_label.text = "That tile is occupied."
			return
	var cost := _get_cost(selected_building)
	if gold < cost.x or elixir < cost.y:
		status_label.text = "Not enough resources for %s." % selected_building
		return
	gold -= cost.x
	elixir -= cost.y
	_add_building(selected_building, snapped, true)
	_update_hud()
	status_label.text = "%s placed!" % selected_building

func _get_cost(building_name: String) -> Vector2i:
	match building_name:
		"Gold Mine": return Vector2i(100, 0)
		"Elixir Pump": return Vector2i(0, 100)
		"Archer Tower": return Vector2i(150, 100)
		"Barracks": return Vector2i(120, 120)
		"Wall": return Vector2i(25, 0)
	return Vector2i.ZERO

func _add_building(building_name: String, at: Vector3, announce: bool) -> void:
	var holder := Node3D.new()
	holder.position = at
	holder.name = building_name.replace(" ", "")
	add_child(holder)
	var base := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(1.45, 1.0, 1.45)
	base.mesh = box
	base.position.y = 0.5
	var mat := StandardMaterial3D.new()
	mat.albedo_color = _building_color(building_name)
	mat.roughness = 0.85
	base.material_override = mat
	holder.add_child(base)

	var roof := MeshInstance3D.new()
	var roof_mesh := PrismMesh.new()
	roof_mesh.size = Vector3(1.7, 0.75, 1.7)
	roof.mesh = roof_mesh
	roof.position.y = 1.25
	var roof_mat := StandardMaterial3D.new()
	roof_mat.albedo_color = Color(0.42, 0.20, 0.12)
	roof.material_override = roof_mat
	holder.add_child(roof)
	buildings.append(holder)

func _building_color(building_name: String) -> Color:
	match building_name:
		"Town Hall": return Color(0.78, 0.48, 0.22)
		"Gold Mine": return Color(0.90, 0.72, 0.18)
		"Elixir Pump": return Color(0.68, 0.25, 0.78)
		"Archer Tower": return Color(0.48, 0.56, 0.66)
		"Barracks": return Color(0.72, 0.32, 0.22)
		"Wall": return Color(0.58, 0.55, 0.48)
	return Color(0.5, 0.6, 0.5)

func _update_hud() -> void:
	gold_label.text = "Gold: %d" % gold
	elixir_label.text = "Elixir: %d" % elixir
