extends Node3D
## KingdomWar3D - expanded single-player village and raid prototype.
## All visuals are procedural so the project remains self-contained.

const TILE_SIZE := 2.0
const SAVE_PATH := "user://kingdomwar3d_save.cfg"
const MAX_RESOURCE := 99999
const BUILDINGS := {
	"Gold Mine": {"gold": 100, "elixir": 0, "hp": 300, "income": 8, "color": Color(0.90, 0.72, 0.18)},
	"Elixir Pump": {"gold": 0, "elixir": 100, "hp": 300, "income": 8, "color": Color(0.68, 0.25, 0.78)},
	"Archer Tower": {"gold": 150, "elixir": 100, "hp": 650, "income": 0, "color": Color(0.48, 0.56, 0.66)},
	"Barracks": {"gold": 120, "elixir": 120, "hp": 500, "income": 0, "color": Color(0.72, 0.32, 0.22)},
	"Wall": {"gold": 25, "elixir": 0, "hp": 900, "income": 0, "color": Color(0.58, 0.55, 0.48)},
	"Army Camp": {"gold": 100, "elixir": 100, "hp": 700, "income": 0, "color": Color(0.30, 0.55, 0.78)},
	"Gold Storage": {"gold": 150, "elixir": 0, "hp": 800, "income": 0, "color": Color(0.78, 0.61, 0.18)},
	"Elixir Storage": {"gold": 0, "elixir": 150, "hp": 800, "income": 0, "color": Color(0.62, 0.30, 0.78)},
	"Cannon": {"gold": 200, "elixir": 150, "hp": 850, "income": 0, "color": Color(0.38, 0.42, 0.48)},
	"Builder Hut": {"gold": 250, "elixir": 250, "hp": 600, "income": 0, "color": Color(0.58, 0.38, 0.22)}
}

var gold := 500
var elixir := 500
var trophies := 0
var selected_building := "Gold Mine"
var selected_node: Node3D
var buildings: Array[Node3D] = []
var army := 0
var max_army := 10
var gold_capacity := 5000
var elixir_capacity := 5000
var raid_losses := 0
var battle_active := false
var battle_time := 0.0
var battle_duration := 22.0
var battle_troops := 0
var battle_destroyed := 0
var battle_damage := 0.0
var status_label: Label
var gold_label: Label
var elixir_label: Label
var trophy_label: Label
var army_label: Label
var detail_label: Label
var battle_label: Label
var build_menu: VBoxContainer
var action_menu: VBoxContainer
var income_timer: Timer
var autosave_timer: Timer
var enemy_nodes: Array[Node3D] = []
var troop_nodes: Array[Node3D] = []
var rng := RandomNumberGenerator.new()
var selection_ring: MeshInstance3D
var world_camera: Camera3D
var placement_ghost: MeshInstance3D
var placement_ghost_material: StandardMaterial3D

func _ready() -> void:
	rng.randomize()
	_build_world()
	_build_hud()
	_create_placement_preview()
	_create_default_village()
	_start_timers()
	_load_game()
	_update_hud()

func _process(delta: float) -> void:
	if battle_active:
		_update_battle(delta)

func _create_placement_preview() -> void:
	placement_ghost = MeshInstance3D.new()
	var preview_mesh := BoxMesh.new()
	preview_mesh.size = Vector3(1.82, 0.10, 1.82)
	placement_ghost.mesh = preview_mesh
	placement_ghost.position.y = 0.06
	placement_ghost_material = StandardMaterial3D.new()
	placement_ghost_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	placement_ghost_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	placement_ghost_material.albedo_color = Color(0.25, 0.95, 0.35, 0.42)
	placement_ghost.material_override = placement_ghost_material
	placement_ghost.visible = false
	add_child(placement_ghost)

func _is_hud_position(screen_position: Vector2) -> bool:
	var viewport_size := get_viewport().get_visible_rect().size
	return screen_position.x >= viewport_size.x - 184 or screen_position.y < 66 or screen_position.y >= viewport_size.y - 112

func _update_placement_preview(screen_position: Vector2) -> void:
	if placement_ghost == null or battle_active:
		return
	if _is_hud_position(screen_position):
		placement_ghost.visible = false
		return
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var origin := camera.project_ray_origin(screen_position)
	var direction := camera.project_ray_normal(screen_position)
	var hit = Plane(Vector3.UP, 0.0).intersects_ray(origin, direction)
	if hit == null:
		placement_ghost.visible = false
		return
	var snapped := Vector3(round(hit.x / TILE_SIZE) * TILE_SIZE, 0.06, round(hit.z / TILE_SIZE) * TILE_SIZE)
	placement_ghost.position = snapped
	var valid := abs(snapped.x) <= 14 and abs(snapped.z) <= 14
	for existing in buildings:
		if is_instance_valid(existing) and existing.position.distance_to(snapped) < 1.0:
			valid = false
			break
	var cost: Dictionary = BUILDINGS.get(selected_building, {"gold": 0, "elixir": 0})
	valid = valid and gold >= int(cost.get("gold", 0)) and elixir >= int(cost.get("elixir", 0))
	placement_ghost_material.albedo_color = Color(0.25, 0.95, 0.35, 0.42) if valid else Color(0.98, 0.22, 0.16, 0.48)
	placement_ghost.visible = true

func _build_world() -> void:
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(34, 34)
	ground.mesh = plane
	ground.position.y = -0.16
	var ground_mat := StandardMaterial3D.new()
	ground_mat.albedo_color = Color(0.30, 0.56, 0.25)
	ground_mat.roughness = 1.0
	ground.material_override = ground_mat
	add_child(ground)

	world_camera = Camera3D.new()
	world_camera.position = Vector3(0, 19, 22)
	world_camera.rotation_degrees = Vector3(-43, 0, 0)
	world_camera.current = true
	world_camera.fov = 48
	add_child(world_camera)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -25, 0)
	sun.light_energy = 1.25
	add_child(sun)

	var environment := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.72, 0.78, 0.86)
	env.ambient_light_energy = 0.8
	environment.environment = env
	add_child(environment)

	for x in range(-8, 9):
		for z in range(-8, 9):
			if (x + z) % 2 == 0:
				var tile_node := MeshInstance3D.new()
				var tile := BoxMesh.new()
				tile.size = Vector3(1.92, 0.025, 1.92)
				tile_node.mesh = tile
				tile_node.position = Vector3(x * TILE_SIZE, -0.12, z * TILE_SIZE)
				var tile_mat := StandardMaterial3D.new()
				tile_mat.albedo_color = Color(0.34, 0.61, 0.28)
				tile_node.material_override = tile_mat
				add_child(tile_node)
	_add_world_decor()

func _add_world_decor() -> void:
	# Low-poly trees and rocks frame the buildable village without blocking its grid.
	for i in range(18):
		var side := i % 4
		var offset := -15.0 + float(i / 4) * 7.0
		var at := Vector3(offset, 0.0, -16.0) if side == 0 else Vector3(offset, 0.0, 16.0) if side == 1 else Vector3(-16.0, 0.0, offset) if side == 2 else Vector3(16.0, 0.0, offset)
		var trunk := MeshInstance3D.new()
		var trunk_mesh := CylinderMesh.new()
		trunk_mesh.top_radius = 0.16
		trunk_mesh.bottom_radius = 0.24
		trunk_mesh.height = 1.2
		trunk.mesh = trunk_mesh
		trunk.position = at + Vector3(0, 0.6, 0)
		var bark := StandardMaterial3D.new()
		bark.albedo_color = Color(0.30, 0.17, 0.09)
		trunk.material_override = bark
		add_child(trunk)
		var crown := MeshInstance3D.new()
		var crown_mesh := SphereMesh.new()
		crown_mesh.radius = 1.0
		crown_mesh.height = 1.8
		crown.mesh = crown_mesh
		crown.position = at + Vector3(0, 1.75, 0)
		crown.scale = Vector3(1.0, 1.15, 1.0)
		var leaves := StandardMaterial3D.new()
		leaves.albedo_color = Color(0.16 + float(i % 3) * 0.035, 0.38 + float(i % 2) * 0.06, 0.14)
		leaves.roughness = 1.0
		crown.material_override = leaves
		add_child(crown)

func _zoom_camera(factor: float) -> void:
	if world_camera == null:
		return
	var distance := clampf(world_camera.position.z * factor, 14.0, 32.0)
	world_camera.position = Vector3(0.0, distance * 0.86, distance)

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# The full-screen HUD root must not consume taps intended for the 3D world.
	# Individual buttons and panels keep their normal mouse filtering.
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)

	var top := PanelContainer.new()
	_apply_panel_style(top, Color(0.10, 0.16, 0.22, 0.96))
	top.position = Vector2(12, 10)
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top.position = Vector2(10, 10)
	top.offset_right = -196
	top.custom_minimum_size = Vector2(0, 50)
	root.add_child(top)
	var resources := HBoxContainer.new()
	top.add_child(resources)
	gold_label = _make_label("GOLD 500", 15)
	resources.add_child(gold_label)
	resources.add_child(_spacer(10))
	elixir_label = _make_label("ELIXIR 500", 15)
	resources.add_child(elixir_label)
	resources.add_child(_spacer(10))
	trophy_label = _make_label("CUPS 0", 15)
	resources.add_child(trophy_label)

	var right := PanelContainer.new()
	_apply_panel_style(right, Color(0.10, 0.16, 0.22, 0.96))
	right.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	right.position = Vector2(-184, 68)
	right.custom_minimum_size = Vector2(174, 390)
	root.add_child(right)
	var right_col := VBoxContainer.new()
	right.add_child(right_col)
	var build_title := _make_label("VILLAGE", 21)
	build_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	right_col.add_child(build_title)
	var build_scroll := ScrollContainer.new()
	build_scroll.custom_minimum_size = Vector2(150, 210)
	build_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right_col.add_child(build_scroll)
	build_menu = VBoxContainer.new()
	build_scroll.add_child(build_menu)
	for name in ["Gold Mine", "Elixir Pump", "Archer Tower", "Barracks", "Wall", "Army Camp", "Gold Storage", "Elixir Storage", "Cannon", "Builder Hut"]:
		var b := Button.new()
		b.text = name
		b.custom_minimum_size.y = 34
		_style_button(b)
		b.pressed.connect(_select_building.bind(name))
		build_menu.add_child(b)
	var upgrade_button := Button.new()
	upgrade_button.text = "UPGRADE SELECTED"
	upgrade_button.custom_minimum_size.y = 42
	_style_button(upgrade_button, Color(0.20, 0.43, 0.24))
	upgrade_button.pressed.connect(_upgrade_selected)
	right_col.add_child(upgrade_button)
	var save_button := Button.new()
	save_button.text = "Save village"
	_style_button(save_button, Color(0.20, 0.32, 0.48))
	save_button.pressed.connect(_save_game)
	right_col.add_child(save_button)

	var bottom := PanelContainer.new()
	_apply_panel_style(bottom, Color(0.10, 0.16, 0.22, 0.96))
	bottom.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	bottom.position = Vector2(12, -122)
	bottom.custom_minimum_size = Vector2(190, 108)
	root.add_child(bottom)
	action_menu = VBoxContainer.new()
	bottom.add_child(action_menu)
	army_label = _make_label("Army: 0 / 20", 17)
	action_menu.add_child(army_label)
	var train := Button.new()
	train.text = "TRAIN  •  50 ELIXIR"
	train.custom_minimum_size.y = 34
	_style_button(train, Color(0.40, 0.22, 0.55))
	train.pressed.connect(_train_troop)
	action_menu.add_child(train)
	var raid := Button.new()
	raid.text = "ATTACK  /  RAID"
	raid.custom_minimum_size.y = 36
	_style_button(raid, Color(0.65, 0.22, 0.12))
	raid.pressed.connect(_start_raid)
	action_menu.add_child(raid)

	var status_panel := PanelContainer.new()
	_apply_panel_style(status_panel, Color(0.08, 0.12, 0.17, 0.94))
	status_panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	status_panel.position = Vector2(12, -58)
	status_panel.offset_right = -196
	status_panel.custom_minimum_size.y = 46
	root.add_child(status_panel)
	status_label = _make_label("Build your village, train troops and raid an enemy base.", 16)
	status_panel.add_child(status_label)

	var battle_panel := PanelContainer.new()
	_apply_panel_style(battle_panel, Color(0.42, 0.12, 0.09, 0.97))
	battle_panel.set_anchors_preset(Control.PRESET_TOP_WIDE)
	battle_panel.position = Vector2(0, 66)
	battle_panel.visible = false
	root.add_child(battle_panel)
	battle_label = _make_label("", 18)
	battle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	battle_panel.add_child(battle_label)
	battle_panel.name = "BattlePanel"
	set_meta("battle_panel", battle_panel)

	detail_label = _make_label("", 14)
	detail_label.set_anchors_preset(Control.PRESET_TOP_LEFT)
	detail_label.position = Vector2(16, 70)
	root.add_child(detail_label)


func _apply_panel_style(panel: PanelContainer, color: Color) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = Color(0.82, 0.69, 0.38, 0.95)
	style.set_border_width_all(2)
	style.set_corner_radius_all(12)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	panel.add_theme_stylebox_override("panel", style)

func _style_button(button: Button, accent: Color = Color(0.22, 0.32, 0.39)) -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = accent
	normal.border_color = accent.lightened(0.35)
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(8)
	normal.content_margin_left = 8
	normal.content_margin_right = 8
	normal.content_margin_top = 5
	normal.content_margin_bottom = 5
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = accent.lightened(0.18)
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = accent.darkened(0.2)
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_color_override("font_color", Color(1.0, 0.96, 0.82))
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_font_size_override("font_size", 15)

func _spawn_floating_text(at: Vector3, message: String, tint: Color) -> void:
	var label := Label3D.new()
	label.text = message
	label.font_size = 48
	label.pixel_size = 0.008
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.modulate = tint
	label.outline_size = 8
	label.outline_modulate = Color(0.08, 0.08, 0.08, 0.9)
	label.position = at + Vector3(0, 1.8, 0)
	add_child(label)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(label, "position:y", label.position.y + 2.0, 1.0).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "modulate:a", 0.0, 1.0).set_delay(0.35)
	tween.chain().tween_callback(label.queue_free)

func _spawn_build_effect(at: Vector3, tint: Color) -> void:
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.72
	torus.outer_radius = 0.88
	ring.mesh = torus
	ring.position = at + Vector3(0, 0.12, 0)
	var glow := StandardMaterial3D.new()
	glow.albedo_color = tint
	glow.emission_enabled = true
	glow.emission = tint
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.albedo_color.a = 0.85
	ring.material_override = glow
	add_child(ring)
	ring.scale = Vector3(0.25, 0.25, 0.25)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(ring, "scale", Vector3(2.3, 2.3, 2.3), 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(glow, "albedo_color:a", 0.0, 0.55)
	tween.chain().tween_callback(ring.queue_free)
	_spawn_floating_text(at, "BUILT!", Color(1.0, 0.9, 0.48))

func _show_selection_ring(target: Node3D) -> void:
	if is_instance_valid(selection_ring):
		selection_ring.queue_free()
	selection_ring = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.95
	torus.outer_radius = 1.08
	selection_ring.mesh = torus
	selection_ring.position = target.position + Vector3(0, 0.08, 0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.88, 0.28)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.72, 0.12)
	selection_ring.material_override = mat
	add_child(selection_ring)

func _make_label(value: String, size: int) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size", size)
	return label

func _spacer(width: float) -> Control:
	var gap := Control.new()
	gap.custom_minimum_size.x = width
	return gap

func _start_timers() -> void:
	income_timer = Timer.new()
	income_timer.wait_time = 5.0
	income_timer.timeout.connect(_collect_income)
	add_child(income_timer)
	income_timer.start()
	autosave_timer = Timer.new()
	autosave_timer.wait_time = 30.0
	autosave_timer.timeout.connect(_save_game)
	add_child(autosave_timer)
	autosave_timer.start()

func _create_default_village() -> void:
	_add_building("Town Hall", Vector3.ZERO, false)
	_add_building("Gold Mine", Vector3(-4, 0, -3), false)
	_add_building("Elixir Pump", Vector3(4, 0, -3), false)
	_add_building("Barracks", Vector3(-4, 0, 3), false)
	_add_building("Army Camp", Vector3(4, 0, 3), false)
	_recalculate_capacities()

func _select_building(building_name: String) -> void:
	selected_building = building_name
	selected_node = null
	if placement_ghost != null:
		placement_ghost.visible = false
	detail_label.text = "Placing: %s | Tap an empty tile." % building_name
	status_label.text = "Selected %s. Tap an empty tile to build." % building_name

func _input(event: InputEvent) -> void:
	if battle_active:
		return
	if event is InputEventMouseMotion:
		_update_placement_preview(event.position)
	elif event is InputEventScreenDrag:
		_update_placement_preview(event.position)
	elif event is InputEventScreenTouch and event.pressed:
		_update_placement_preview(event.position)
		_try_place_at(event.position)
	elif event is InputEventMagnifyGesture:
		_zoom_camera(1.0 / maxf(event.factor, 0.1))
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			_try_place_at(event.position)
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom_camera(0.92)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom_camera(1.08)

func _try_place_at(screen_position: Vector2) -> void:
	# Ignore taps over the HUD.
	var viewport_size := get_viewport().get_visible_rect().size
	# Reserve only the actual HUD strips so most of the phone screen remains playable.
	if _is_hud_position(screen_position):
		return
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
			selected_node = existing
			_show_selection_ring(existing)
			detail_label.text = "%s | Level %d | HP %d" % [existing.get_meta("kind"), existing.get_meta("level"), existing.get_meta("hp")]
			status_label.text = "Selected %s. Upgrade it or choose another building." % existing.get_meta("kind")
			return
	var cost: Dictionary = BUILDINGS.get(selected_building, {"gold": 0, "elixir": 0})
	if gold < cost.gold or elixir < cost.elixir:
		status_label.text = "Not enough resources for %s." % selected_building
		return
	gold -= cost.gold
	elixir -= cost.elixir
	_add_building(selected_building, snapped, true)
	_update_hud()
	_update_placement_preview(screen_position)
	status_label.text = "%s built. It will generate resources over time." % selected_building

func _add_building(kind: String, at: Vector3, announce: bool, level: int = 1) -> Node3D:
	var holder := Node3D.new()
	holder.position = at
	holder.name = kind.replace(" ", "") + "_" + str(buildings.size())
	holder.set_meta("kind", kind)
	holder.set_meta("level", level)
	var data: Dictionary = BUILDINGS.get(kind, {"hp": 1200, "income": 0, "color": Color(0.8, 0.5, 0.2)})
	holder.set_meta("hp", int(data.hp) * level)
	add_child(holder)
	var base := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(1.45, 1.0 + level * 0.12, 1.45)
	base.mesh = box
	base.position.y = box.size.y * 0.5
	var mat := StandardMaterial3D.new()
	mat.albedo_color = data.color
	mat.roughness = 0.85
	base.material_override = mat
	holder.add_child(base)
	var roof := MeshInstance3D.new()
	var roof_mesh := PrismMesh.new()
	roof_mesh.size = Vector3(1.7, 0.75, 1.7)
	roof.mesh = roof_mesh
	roof.position.y = 1.25 + level * 0.12
	var roof_mat := StandardMaterial3D.new()
	roof_mat.albedo_color = Color(0.42, 0.20, 0.12)
	roof_mat.roughness = 0.9
	roof.material_override = roof_mat
	holder.add_child(roof)
	_add_building_details(holder, kind, level, data.color)
	buildings.append(holder)
	if announce:
		_spawn_build_effect(at, data.color)
		status_label.text = "%s placed." % kind
	return holder

func _add_building_details(holder: Node3D, kind: String, level: int, accent: Color) -> void:
	# Extra procedural geometry gives each structure a recognizable silhouette
	# without external assets, keeping Android exports self-contained.
	if kind == "Town Hall":
		var tower := MeshInstance3D.new()
		var tower_mesh := BoxMesh.new()
		tower_mesh.size = Vector3(0.48, 1.55, 0.48)
		tower.mesh = tower_mesh
		tower.position = Vector3(0.35, 1.55, 0.2)
		var tower_mat := StandardMaterial3D.new()
		tower_mat.albedo_color = Color(0.82, 0.70, 0.48)
		tower.material_override = tower_mat
		holder.add_child(tower)
		_add_roof_cap(holder, Vector3(0.35, 2.42, 0.2), Color(0.55, 0.16, 0.12), 0.55)
	elif kind == "Gold Mine" or kind == "Elixir Pump":
		var pipe := MeshInstance3D.new()
		var pipe_mesh := CylinderMesh.new()
		pipe_mesh.top_radius = 0.12
		pipe_mesh.bottom_radius = 0.16
		pipe_mesh.height = 1.0
		pipe.mesh = pipe_mesh
		pipe.position = Vector3(0.48, 1.0, 0.35)
		var pipe_mat := StandardMaterial3D.new()
		pipe_mat.albedo_color = accent.lightened(0.25)
		pipe_mat.metallic = 0.35
		pipe.material_override = pipe_mat
		holder.add_child(pipe)
		var tank := MeshInstance3D.new()
		var tank_mesh := CylinderMesh.new()
		tank_mesh.top_radius = 0.38
		tank_mesh.bottom_radius = 0.38
		tank_mesh.height = 0.72
		tank.mesh = tank_mesh
		tank.position = Vector3(-0.42, 0.88, -0.32)
		tank.material_override = pipe_mat
		holder.add_child(tank)
	elif kind == "Archer Tower" or kind == "Cannon":
		var barrel := MeshInstance3D.new()
		var barrel_mesh := CylinderMesh.new()
		barrel_mesh.top_radius = 0.17 if kind == "Cannon" else 0.10
		barrel_mesh.bottom_radius = 0.20 if kind == "Cannon" else 0.13
		barrel_mesh.height = 0.9 if kind == "Cannon" else 0.55
		barrel.mesh = barrel_mesh
		barrel.rotation_degrees.x = 90
		barrel.position = Vector3(0.0, 1.0 + level * 0.12, -0.48)
		var metal := StandardMaterial3D.new()
		metal.albedo_color = Color(0.22, 0.25, 0.29)
		metal.metallic = 0.55
		barrel.material_override = metal
		holder.add_child(barrel)
	elif kind == "Barracks" or kind == "Builder Hut":
		var door := MeshInstance3D.new()
		var door_mesh := BoxMesh.new()
		door_mesh.size = Vector3(0.42, 0.72, 0.08)
		door.mesh = door_mesh
		door.position = Vector3(0.0, 0.38, -0.76)
		var wood := StandardMaterial3D.new()
		wood.albedo_color = Color(0.20, 0.10, 0.055)
		door.material_override = wood
		holder.add_child(door)
	elif kind == "Wall":
		var cap := MeshInstance3D.new()
		var cap_mesh := BoxMesh.new()
		cap_mesh.size = Vector3(1.55, 0.16, 1.55)
		cap.mesh = cap_mesh
		cap.position.y = 0.62
		var stone := StandardMaterial3D.new()
		stone.albedo_color = Color(0.78, 0.75, 0.66)
		cap.material_override = stone
		holder.add_child(cap)

func _add_roof_cap(holder: Node3D, at: Vector3, tint: Color, radius: float) -> void:
	var cap := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.02
	mesh.bottom_radius = radius
	mesh.height = 0.55
	cap.mesh = mesh
	cap.position = at
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	cap.material_override = mat
	holder.add_child(cap)

func _upgrade_selected() -> void:
	if selected_node == null or not is_instance_valid(selected_node):
		status_label.text = "Tap one of your buildings first."
		return
	var kind: String = selected_node.get_meta("kind")
	var level: int = selected_node.get_meta("level")
	var cost_gold := 100 * level
	var cost_elixir := 75 * level
	if gold < cost_gold or elixir < cost_elixir:
		status_label.text = "Upgrade needs %d gold and %d elixir." % [cost_gold, cost_elixir]
		return
	gold -= cost_gold
	elixir -= cost_elixir
	var position_now := selected_node.position
	if is_instance_valid(selection_ring):
		selection_ring.queue_free()
		selection_ring = null
	var new_level := level + 1
	buildings.erase(selected_node)
	selected_node.queue_free()
	selected_node = _add_building(kind, position_now, false, new_level)
	_recalculate_capacities()
	_update_hud()
	detail_label.text = "%s | Level %d" % [kind, new_level]
	status_label.text = "%s upgraded to level %d!" % [kind, new_level]
	_spawn_build_effect(position_now, Color(0.95, 0.78, 0.25))

func _collect_income() -> void:
	if battle_active:
		return
	for building in buildings:
		if not is_instance_valid(building):
			continue
		var kind: String = building.get_meta("kind")
		var level: int = building.get_meta("level")
		if kind == "Gold Mine":
			gold = mini(gold + 8 * level, gold_capacity)
			_spawn_floating_text(building.position, "+8 GOLD", Color(1.0, 0.82, 0.22))
		elif kind == "Elixir Pump":
			elixir = mini(elixir + 8 * level, elixir_capacity)
			_spawn_floating_text(building.position, "+8 ELIXIR", Color(0.82, 0.48, 1.0))
	_update_hud()

func _train_troop() -> void:
	if battle_active:
		status_label.text = "You cannot train during a raid."
		return
	if army >= max_army:
		status_label.text = "Army camp is full."
		return
	var has_barracks := false
	for b in buildings:
		if b.get_meta("kind") == "Barracks":
			has_barracks = true
			break
	if not has_barracks:
		status_label.text = "Build a Barracks before training troops."
		return
	if elixir < 50:
		status_label.text = "Not enough elixir. You need 50."
		return
	elixir -= 50
	army += 1
	_update_hud()
	status_label.text = "Troop trained. Your army is ready."

func _start_raid() -> void:
	if battle_active:
		return
	if army <= 0:
		status_label.text = "Train at least one troop before attacking."
		return
	battle_active = true
	battle_time = 0.0
	battle_troops = army
	battle_destroyed = 0
	battle_damage = 0.0
	raid_losses = 0
	army = 0
	for building in buildings:
		building.visible = false
	_spawn_enemy_base()
	for i in range(battle_troops):
		var troop := MeshInstance3D.new()
		var mesh := CapsuleMesh.new()
		mesh.radius = 0.28
		mesh.height = 0.8
		troop.mesh = mesh
		troop.position = Vector3(-3.0 + float(i % 5) * 1.4, 0.55, 13.0 + float(i / 5) * 0.8)
		var material := StandardMaterial3D.new()
		material.albedo_color = Color(0.22, 0.48, 0.95)
		troop.material_override = material
		add_child(troop)
		troop_nodes.append(troop)
	_update_hud()
	var panel: PanelContainer = get_meta("battle_panel")
	panel.visible = true
	battle_label.text = "RAID IN PROGRESS — troops advancing!"
	status_label.text = "Your troops are attacking the enemy village. Survive and destroy buildings!"

func _spawn_enemy_base() -> void:
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(18, 12)
	ground.mesh = plane
	ground.position = Vector3(0, -0.08, -11)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.42, 0.32, 0.25)
	ground.material_override = material
	add_child(ground)
	enemy_nodes.append(ground)
	for i in range(5):
		var enemy := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(1.8, 2.0, 1.8)
		enemy.mesh = mesh
		enemy.position = Vector3(-6 + i * 3, 1, -12 + (i % 2) * 3)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = [Color(0.75, 0.34, 0.22), Color(0.62, 0.56, 0.42), Color(0.42, 0.52, 0.68)][i % 3]
		enemy.material_override = mat
		enemy.set_meta("hp", 100.0)
		enemy.set_meta("defense", 0.8 if i == 2 else 0.0)
		add_child(enemy)
		enemy_nodes.append(enemy)

func _update_battle(delta: float) -> void:
	battle_time += delta
	var defensive_power := 0.0
	for node in enemy_nodes:
		if is_instance_valid(node) and node.has_meta("defense") and float(node.get_meta("hp")) > 0.0:
			defensive_power += float(node.get_meta("defense"))
	if defensive_power <= 0.0:
		defensive_power = 0.25
	raid_losses = mini(battle_troops, int(battle_time * defensive_power * 0.35))
	var survivors_now := maxi(0, battle_troops - raid_losses)
	# Troops seek the first living structure and deal damage only when in range.
	var living_targets: Array[Node3D] = []
	for i in range(1, enemy_nodes.size()):
		var candidate: Node3D = enemy_nodes[i]
		if is_instance_valid(candidate) and float(candidate.get_meta("hp", 0.0)) > 0.0:
			living_targets.append(candidate)
	battle_destroyed = 5 - living_targets.size()
	for i in range(troop_nodes.size()):
		var troop: Node3D = troop_nodes[i]
		if not is_instance_valid(troop):
			continue
		if i >= survivors_now:
			troop.visible = false
			continue
		troop.visible = true
		if living_targets.is_empty():
			continue
		var target: Node3D = living_targets[i % living_targets.size()]
		var destination := target.position + Vector3(0.0, 0.45, 1.25)
		troop.position = troop.position.move_toward(destination, delta * 2.4)
		troop.position.y = 0.55 + sin(battle_time * 6.0 + i) * 0.08
		if troop.position.distance_to(destination) < 1.7:
			var hp := float(target.get_meta("hp"))
			hp -= delta * 28.0
			target.set_meta("hp", hp)
			battle_damage += delta * 28.0
			if hp <= 0.0:
				target.visible = false
				_spawn_floating_text(target.position, "DESTROYED!", Color(1.0, 0.65, 0.25))
	battle_destroyed = 5
	for i in range(1, enemy_nodes.size()):
		var enemy: Node3D = enemy_nodes[i]
		if is_instance_valid(enemy) and float(enemy.get_meta("hp", 0.0)) > 0.0:
			battle_destroyed -= 1
	var percent := mini(battle_destroyed * 20, 100)
	battle_label.text = "RAID  %d%% destroyed  |  %d troops left" % [percent, survivors_now]
	if battle_time >= battle_duration or battle_destroyed >= 5 or raid_losses >= battle_troops:
		_finish_raid()

func _finish_raid() -> void:
	battle_active = false
	var percent := mini(battle_destroyed * 20, 100)
	var reward_gold := 100 + percent * 8
	var reward_elixir := 100 + percent * 8
	gold = mini(gold + reward_gold, gold_capacity)
	elixir = mini(elixir + reward_elixir, elixir_capacity)
	if percent >= 50:
		trophies += 5 + int(percent / 20)
	army = mini(max_army, maxi(0, battle_troops - raid_losses))
	for node in troop_nodes:
		if is_instance_valid(node):
			node.queue_free()
	troop_nodes.clear()
	for node in enemy_nodes:
		if is_instance_valid(node):
			node.queue_free()
	enemy_nodes.clear()
	for building in buildings:
		if is_instance_valid(building):
			building.visible = true
	var panel: PanelContainer = get_meta("battle_panel")
	panel.visible = false
	_update_hud()
	status_label.text = "Raid complete: %d%% destroyed. Loot: %d gold + %d elixir. Survivors: %d." % [percent, reward_gold, reward_elixir, army]
	_save_game()

func _recalculate_capacities() -> void:
	max_army = 0
	gold_capacity = 5000
	elixir_capacity = 5000
	for building in buildings:
		if not is_instance_valid(building):
			continue
		var kind: String = building.get_meta("kind")
		var level: int = int(building.get_meta("level"))
		if kind == "Army Camp":
			max_army += 10 * level
		elif kind == "Gold Storage":
			gold_capacity += 5000 * level
		elif kind == "Elixir Storage":
			elixir_capacity += 5000 * level
	max_army = maxi(max_army, 10)
	army = mini(army, max_army)
	gold = mini(gold, gold_capacity)
	elixir = mini(elixir, elixir_capacity)

func _update_hud() -> void:
	if gold_label == null:
		return
	gold_label.text = "GOLD %d" % gold
	elixir_label.text = "ELIXIR %d" % elixir
	trophy_label.text = "CUPS %d" % trophies
	army_label.text = "Army: %d / %d" % [army, max_army]

func _save_game() -> void:
	var config := ConfigFile.new()
	config.set_value("village", "gold", gold)
	config.set_value("village", "elixir", elixir)
	config.set_value("village", "trophies", trophies)
	config.set_value("village", "army", army)
	config.set_value("village", "version", 2)
	var saved_buildings: Array[Dictionary] = []
	for building in buildings:
		if is_instance_valid(building):
			saved_buildings.append({
				"kind": building.get_meta("kind"),
				"x": building.position.x,
				"z": building.position.z,
				"level": building.get_meta("level")
			})
	config.set_value("village", "buildings", saved_buildings)
	var err := config.save(SAVE_PATH)
	if err == OK and status_label != null:
		status_label.text = "Village saved on this device."

func _load_game() -> void:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) != OK:
		return
	gold = int(config.get_value("village", "gold", gold))
	elixir = int(config.get_value("village", "elixir", elixir))
	trophies = int(config.get_value("village", "trophies", trophies))
	army = int(config.get_value("village", "army", army))
	var saved = config.get_value("village", "buildings", [])
	if saved is Array and not saved.is_empty():
		for building in buildings:
			if is_instance_valid(building):
				building.queue_free()
		buildings.clear()
		for item in saved:
			if item is Dictionary and BUILDINGS.has(item.get("kind", "")):
				_add_building(item.kind, Vector3(float(item.x), 0, float(item.z)), false, int(item.get("level", 1)))
		status_label.text = "Village restored from your last save."
	_recalculate_capacities()
