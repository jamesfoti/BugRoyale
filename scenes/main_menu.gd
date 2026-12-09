extends Control
## Entry menu. Play opens the mode page (the catalog's front door, each with its description), a
## mode opens the map
## page (see ModeCatalog), and a map starts the match. Choose Player and Settings are their own
## pages. Each page hides the one beneath it and Escape steps back.

const LOADING_SCREEN_SCENE_PATH: String = "res://scenes/loading_screen.tscn"
## Extra space around the character in the Choose Player preview.
const PREVIEW_FRAMING_PADDING: float = 1.15

const PAGE_DESCRIPTION_COLOR: Color = Color(0.78, 0.82, 0.9)
const SEED_INVALID_COLOR: Color = Color(1.0, 0.55, 0.5)

var _preview_player_scenes: Dictionary[LoadingScreen.PlayerCharacter, PackedScene] = {}
var _preview_instance: Node3D
var _preview_rotation_degrees_per_second: float = 25.0
var _preview_selected_character: LoadingScreen.PlayerCharacter = (
	LoadingScreen.PlayerCharacter.ANT_WARRIOR
)

var _mode_page: Control
var _mode_buttons: Dictionary = {}
var _map_page: Control
var _map_page_title: Label
var _map_page_description: Label
var _map_buttons: VBoxContainer
var _format_row: HBoxContainer
## Each page's scroll box, so a long list (the modes) scrolls instead of overflowing the window.
var _page_scrolls: Dictionary = {}
var _chosen_mode_id: String = ""
var _chosen_format_id: String = ""
## The world seed box on the mode page and the line under it.
var _seed_edit: LineEdit
var _seed_note: Label

## The title and button column. Hidden while a page is open, the way the pause menu hides its
## own panel behind Settings, so nothing shows through.
@onready var _main_page: Control = $UI/Margin
@onready var _title: Label = $UI/Margin/VBox/Title
@onready var _play_button: Button = $UI/Margin/VBox/Buttons/PlayButton
@onready var _choose_player_button: Button = $UI/Margin/VBox/Buttons/ChoosePlayerButton
@onready var _settings_button: Button = $UI/Margin/VBox/Buttons/SettingsButton
@onready var _quit_button: Button = $UI/Margin/VBox/Buttons/QuitButton
@onready var _settings_menu: Control = $UI/SettingsMenu
@onready var _player_select_page: Control = $UI/PlayerSelectPage
@onready var _select_panel: Control = $UI/PlayerSelectPage/CenterPanel/Margin/VBox
@onready var _player_name_label: Label = _select_panel.get_node("PlayerName")
@onready var _player_description_label: Label = _select_panel.get_node("PlayerDescription")
@onready var _preview_use_button: Button = _select_panel.get_node("Buttons/UseButton")
@onready var _preview_previous_button: Button = _select_panel.get_node("Buttons/PreviousButton")
@onready var _preview_next_button: Button = _select_panel.get_node("Buttons/NextButton")
@onready var _preview_back_button: Button = _select_panel.get_node("BackButton")
@onready var _sky_viewport: SubViewport = $SkyViewportContainer/SkyViewport
@onready var _preview_container: Control = _select_panel.get_node("PreviewContainer")
@onready var _preview_viewport: SubViewport = _preview_container.get_node("PreviewViewport")
@onready var _preview_root: Node3D = _preview_viewport.get_node("PreviewRoot")
@onready var _preview_camera: Camera3D = _preview_viewport.get_node("PreviewCamera")


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	_sky_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	# A seeded match leaves saved worlds alone; back at the menu they load and save again.
	WorldSave.enabled = true
	_set_preview_viewport_active(false)
	_title.text = str(ProjectSettings.get_setting("application/config/name", "BugRoyale"))
	_setup_preview_scenes()
	_preview_selected_character = LoadingScreen.selected_player_character
	_choose_player_button.pressed.connect(_on_choose_player_pressed)
	_settings_button.pressed.connect(_on_settings_pressed)
	_settings_menu.closed.connect(_on_settings_closed)
	_preview_use_button.pressed.connect(_on_preview_use_pressed)
	_preview_previous_button.pressed.connect(_cycle_preview_character.bind(-1))
	_preview_next_button.pressed.connect(_cycle_preview_character.bind(1))
	# Cycling needs at least two characters; the buttons stay for future bugs.
	var has_choices: bool = LoadingScreen.PlayerCharacter.size() > 1
	_preview_previous_button.disabled = not has_choices
	_preview_next_button.disabled = not has_choices
	_preview_back_button.pressed.connect(_on_preview_back_pressed)
	_play_button.pressed.connect(_open_mode_page)
	_quit_button.pressed.connect(get_tree().quit)
	_build_mode_page()
	_build_map_page()
	get_viewport().size_changed.connect(
		func() -> void:
			_fit_page(_mode_page)
			_fit_page(_map_page)
	)
	_play_button.grab_focus()
	# The preview character is only spawned while the Choose Player page is open.


## Escape steps back one page (the Settings page handles its own).
func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel"):
		return
	if _map_page.visible:
		_close_map_page()
	elif _mode_page.visible:
		_close_mode_page()
	elif _player_select_page.visible:
		_on_preview_back_pressed()
	else:
		return
	get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if _preview_instance == null:
		return
	_preview_instance.rotate_y(deg_to_rad(_preview_rotation_degrees_per_second * delta))


func _setup_preview_scenes() -> void:
	for character: LoadingScreen.PlayerCharacter in LoadingScreen.PlayerCharacter.values():
		var scene: PackedScene = load(CharacterSkin.scene_path_for(character)) as PackedScene
		if scene != null:
			_preview_player_scenes[character] = scene


func _cycle_preview_character(direction: int) -> void:
	var characters: Array = LoadingScreen.PlayerCharacter.values()
	var index: int = characters.find(_preview_selected_character)
	_preview_selected_character = characters[posmod(index + direction, characters.size())]
	_update_preview_display()


## Swaps the main button column for a page, or back. Returning refocuses the button that opened
## the page so keyboard and gamepad navigation picks up where it left off.
func _show_main_page(focus_button: Button = null) -> void:
	_main_page.visible = true
	if focus_button != null:
		focus_button.grab_focus()


func _hide_main_page() -> void:
	_main_page.visible = false


func _on_settings_pressed() -> void:
	_hide_main_page()
	_settings_menu.open()


func _on_settings_closed() -> void:
	_show_main_page(_settings_button)


func _on_choose_player_pressed() -> void:
	_preview_selected_character = LoadingScreen.selected_player_character
	_hide_main_page()
	_player_select_page.visible = true
	_set_preview_viewport_active(true)
	_update_preview_display()
	_preview_use_button.grab_focus()


func _on_preview_use_pressed() -> void:
	_set_selected_character(_preview_selected_character)
	_close_player_select_page()


func _on_preview_back_pressed() -> void:
	_close_player_select_page()
	_preview_selected_character = LoadingScreen.selected_player_character


func _close_player_select_page() -> void:
	_player_select_page.visible = false
	_set_preview_viewport_active(false)
	_clear_preview_character()
	_show_main_page(_choose_player_button)


func _clear_preview_character() -> void:
	if _preview_instance != null:
		_preview_instance.queue_free()
		_preview_instance = null


func _set_selected_character(selected_character: LoadingScreen.PlayerCharacter) -> void:
	LoadingScreen.selected_player_character = selected_character


func _update_preview_display() -> void:
	var selected_character: LoadingScreen.PlayerCharacter = _preview_selected_character
	_player_name_label.text = _display_name_for_character(selected_character)
	_player_description_label.text = (
		"%s\n%s"
		% [
			CharacterSkin.role_for(selected_character),
			CharacterSkin.description_for(selected_character)
		]
	)
	_spawn_preview_character(selected_character)


func _spawn_preview_character(selected_character: LoadingScreen.PlayerCharacter) -> void:
	_clear_preview_character()

	var preview_scene: PackedScene = (
		_preview_player_scenes.get(selected_character, null) as PackedScene
	)
	if preview_scene == null:
		return

	var preview_node: Node = preview_scene.instantiate()
	if not preview_node is Node3D:
		preview_node.queue_free()
		return
	_preview_instance = preview_node as Node3D
	_preview_root.add_child(_preview_instance)
	_preview_instance.position = Vector3.ZERO
	_preview_instance.rotation = Vector3.ZERO
	_set_idle_state_if_supported(_preview_instance)
	_frame_preview_camera()


## Fits the preview camera to the character's bounds, so differently sized characters fill the view.
func _frame_preview_camera() -> void:
	var bounds := AABB()
	var has_bounds: bool = false
	for mesh_instance: MeshInstance3D in _preview_instance.find_children(
		"*", "MeshInstance3D", true, false
	):
		if mesh_instance.mesh == null or not mesh_instance.is_visible_in_tree():
			continue
		var mesh_bounds: AABB = mesh_instance.global_transform * mesh_instance.get_aabb()
		bounds = mesh_bounds if not has_bounds else bounds.merge(mesh_bounds)
		has_bounds = true
	if not has_bounds:
		return
	var half_fov: float = deg_to_rad(_preview_camera.fov * 0.5)
	var aspect: float = float(_preview_viewport.size.x) / maxf(float(_preview_viewport.size.y), 1.0)
	# The character spins, so fit its widest horizontal extent as well as its height.
	var spin_width: float = Vector2(bounds.size.x, bounds.size.z).length()
	var distance: float = (
		maxf(bounds.size.y * 0.5 / tan(half_fov), spin_width * 0.5 / (tan(half_fov) * aspect))
		* PREVIEW_FRAMING_PADDING
	)
	var center: Vector3 = bounds.get_center()
	var view_direction: Vector3 = (
		Vector3(sin(deg_to_rad(-12.0)), 0.12, cos(deg_to_rad(-12.0))).normalized()
	)
	_preview_camera.global_position = center + view_direction * distance
	_preview_camera.look_at(center)


func _set_idle_state_if_supported(preview_node: Node3D) -> void:
	if preview_node.has_method("set_state"):
		preview_node.call("set_state", "idle")
	var animation_player: AnimationPlayer = (
		preview_node.find_child("AnimationPlayer", true, false) as AnimationPlayer
	)
	if animation_player == null:
		return
	if animation_player.has_animation("Idle"):
		animation_player.play("Idle")
	elif animation_player.has_animation("idle"):
		animation_player.play("idle")
	elif animation_player.has_animation("Idle_1"):
		animation_player.play("Idle_1")
	elif animation_player.has_animation("walk"):
		animation_player.play("walk")


func _display_name_for_character(selected_character: LoadingScreen.PlayerCharacter) -> String:
	return CharacterSkin.display_name_for(selected_character)


func _set_preview_viewport_active(active: bool) -> void:
	if _preview_viewport == null:
		return
	_preview_viewport.render_target_update_mode = (
		SubViewport.UPDATE_ALWAYS if active else SubViewport.UPDATE_DISABLED
	)


# --- Play flow: Play -> mode -> map -> start ------------------------------------------------


func _open_mode_page() -> void:
	_hide_main_page()
	_mode_page.visible = true
	_fit_page(_mode_page)
	var first: Button = _mode_buttons.get(_chosen_mode_id, _mode_buttons.values().front()) as Button
	if first != null:
		first.grab_focus()


func _close_mode_page() -> void:
	_mode_page.visible = false
	_show_main_page(_play_button)


func _on_mode_pressed(mode_id: String) -> void:
	_chosen_mode_id = mode_id
	_chosen_format_id = ModeCatalog.default_format(mode_id)
	var mode_info: Dictionary = ModeCatalog.mode(mode_id)
	var maps: Array = ModeCatalog.maps_for(mode_id, _chosen_format_id)
	var one_map: bool = maps.size() == 1 and ModeCatalog.formats_for(mode_id).size() <= 1
	# With only one map there is nothing to choose, unless a saved world on it can be carried
	# on or started over (Burrow's one world): then the page offers both.
	var saved: bool = (
		one_map and bool(mode_info.get("persistent", false)) and WorldSave.exists(mode_id, maps[0])
	)
	if one_map and not saved:
		_start_match(maps[0])
		return
	_map_page_title.text = (
		mode_info.get("name", "") + (": Carry On or Start Over" if saved else ": Choose a Map")
	)
	_map_page_description.text = mode_info.get("description", "")
	if _typed_seed() != 0:
		_map_page_description.text += "\nWorld seed %d" % _typed_seed()
	_rebuild_format_row()
	_rebuild_map_buttons()
	_mode_page.visible = false
	_map_page.visible = true
	_fit_page(_map_page)
	var first: Node = _map_buttons.get_child(0) if _map_buttons.get_child_count() > 0 else null
	if first is HBoxContainer:
		first = first.get_child(0)
	if first is Button:
		(first as Button).grab_focus()


## One toggle per format the mode supports (hidden when there is no choice).
func _rebuild_format_row() -> void:
	for child: Node in _format_row.get_children():
		child.queue_free()
	var formats: Array = ModeCatalog.formats_for(_chosen_mode_id)
	_format_row.visible = formats.size() > 1
	for format_id: String in formats:
		var info: Dictionary = ModeCatalog.format(format_id)
		var button := Button.new()
		button.text = "%s  %s" % [info.get("name", format_id), info.get("short", "")]
		button.toggle_mode = true
		button.button_pressed = format_id == _chosen_format_id
		button.custom_minimum_size = Vector2(0, 36)
		button.pressed.connect(_on_format_pressed.bind(format_id))
		_format_row.add_child(button)


func _on_format_pressed(format_id: String) -> void:
	_chosen_format_id = format_id
	_rebuild_format_row()
	_rebuild_map_buttons()
	_fit_page(_map_page)


## The maps big enough for the chosen format. In a persistent mode a map with a saved world
## says how far it got, with a button beside it to wipe the world and start over.
func _rebuild_map_buttons() -> void:
	for child: Node in _map_buttons.get_children():
		child.queue_free()
	var persistent: bool = bool(ModeCatalog.mode(_chosen_mode_id).get("persistent", false))
	for map_id: String in ModeCatalog.maps_for(_chosen_mode_id, _chosen_format_id):
		var map_button := Button.new()
		map_button.text = ModeCatalog.map_name(map_id)
		map_button.custom_minimum_size = Vector2(280, 44)
		map_button.pressed.connect(_start_match.bind(map_id))
		var summary: String = WorldSave.summary(_chosen_mode_id, map_id) if persistent else ""
		if summary.is_empty():
			_map_buttons.add_child(map_button)
			continue
		map_button.text = "Carry on: %s  —  %s" % [ModeCatalog.map_name(map_id), summary]
		map_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		row.add_child(map_button)
		var start_over := Button.new()
		start_over.text = "Start over"
		start_over.tooltip_text = (
			"Deletes the saved world on this map and starts a new one."
			if ModeCatalog.maps_for(_chosen_mode_id, _chosen_format_id).size() == 1
			else "Deletes the saved world on this map."
		)
		start_over.custom_minimum_size = Vector2(0, 44)
		start_over.pressed.connect(_on_start_over_pressed.bind(map_id))
		row.add_child(start_over)
		_map_buttons.add_child(row)


## Wipes a map's saved world. With the mode's only map, that is a new game: it starts.
func _on_start_over_pressed(map_id: String) -> void:
	WorldSave.delete(_chosen_mode_id, map_id)
	if ModeCatalog.maps_for(_chosen_mode_id, _chosen_format_id).size() == 1:
		_start_match(map_id)
		return
	_rebuild_map_buttons()
	_fit_page(_map_page)


func _close_map_page() -> void:
	_map_page.visible = false
	_mode_page.visible = true
	var mode_button: Button = _mode_buttons.get(_chosen_mode_id) as Button
	if mode_button != null:
		mode_button.grab_focus()


func _start_match(map_id: String) -> void:
	var mode_info: Dictionary = ModeCatalog.mode(_chosen_mode_id)
	# Colony matches are ants against ants; a solo match keeps the chosen bug.
	var solo: bool = int(ModeCatalog.format(_chosen_format_id).get("teams", 2)) == 0
	if mode_info.has("forced_character") and not solo:
		_set_selected_character(mode_info["forced_character"])
	# A typed seed builds that ground (as a bug report names it). In a persistent mode that is a
	# one-off: the saved world was dug on other ground, so it is neither loaded nor saved over.
	var seed_value: int = _typed_seed()
	LoadingScreen.chosen_terrain_seed = seed_value
	LoadingScreen.pending_terrain_seed = seed_value
	WorldSave.enabled = seed_value == 0
	LoadingScreen.pending_mode_id = _chosen_mode_id
	LoadingScreen.pending_format_id = _chosen_format_id
	LoadingScreen.pending_scene_path = ModeCatalog.map_scene(map_id)
	get_tree().change_scene_to_file(LOADING_SCREEN_SCENE_PATH)


## The seed in the box, or 0 (a fresh world) when it is empty or not a whole number.
func _typed_seed() -> int:
	var text: String = _seed_edit.text.strip_edges()
	if not text.is_valid_int():
		return 0
	return text.to_int()


## The world seed box: empty plays a fresh world each match, a number builds that one (the seed
## a bug report or the debug HUD shows), for every mode.
func _build_seed_row() -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var label := Label.new()
	label.text = "World seed"
	row.add_child(label)
	_seed_edit = LineEdit.new()
	_seed_edit.name = "SeedEdit"
	_seed_edit.placeholder_text = "Random"
	_seed_edit.max_length = 10
	_seed_edit.clear_button_enabled = true
	_seed_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_seed_edit.tooltip_text = "A seed from a bug report or the debug HUD (F3) builds that world again."
	if LoadingScreen.chosen_terrain_seed != 0:
		_seed_edit.text = str(LoadingScreen.chosen_terrain_seed)
	_seed_edit.text_changed.connect(func(_text: String) -> void: _update_seed_note())
	row.add_child(_seed_edit)
	box.add_child(row)
	_seed_note = Label.new()
	_seed_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_seed_note.custom_minimum_size = Vector2(400, 0)
	_seed_note.add_theme_font_size_override("font_size", 13)
	box.add_child(_seed_note)
	_update_seed_note()
	return box


func _update_seed_note() -> void:
	var text: String = _seed_edit.text.strip_edges()
	var color: Color = PAGE_DESCRIPTION_COLOR
	if text.is_empty():
		_seed_note.text = "Empty: a fresh world every match."
	elif not text.is_valid_int() or text.to_int() == 0:
		_seed_note.text = "Not a seed: type a whole number, or leave it empty."
		color = SEED_INVALID_COLOR
	else:
		_seed_note.text = (
			"World %d in every mode. Burrow on it is a one-off: your colony is not saved over."
			% text.to_int()
		)
	_seed_note.add_theme_color_override("font_color", color)
	# The note's height changes with its text: the page sizes again once it is laid out.
	if _mode_page != null and _mode_page.visible:
		_fit_page.call_deferred(_mode_page)


## One button per mode with its description underneath; the persistent Burrow sits apart from
## the matches.
func _build_mode_page() -> void:
	var column: VBoxContainer
	var built: Array = _build_page("ModeSelectPage", 460)
	_mode_page = built[0]
	column = built[1]
	column.add_child(_page_title("Choose a game mode"))
	for mode_id: String in ModeCatalog.front_door():
		var mode_info: Dictionary = ModeCatalog.mode(mode_id)
		var entry := VBoxContainer.new()
		entry.add_theme_constant_override("separation", 2)
		var button := Button.new()
		button.text = mode_info.get("name", mode_id)
		button.custom_minimum_size = Vector2(400, 44)
		button.pressed.connect(_on_mode_pressed.bind(mode_id))
		entry.add_child(button)
		var description := Label.new()
		description.text = mode_info.get("description", "")
		description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		description.custom_minimum_size = Vector2(400, 0)
		description.add_theme_font_size_override("font_size", 13)
		description.add_theme_color_override("font_color", PAGE_DESCRIPTION_COLOR)
		entry.add_child(description)
		column.add_child(entry)
		_mode_buttons[mode_id] = button
	column.add_child(_build_seed_row())
	var back := Button.new()
	back.text = "Back"
	back.pressed.connect(_close_mode_page)
	column.add_child(back)


func _build_map_page() -> void:
	var built: Array = _build_page("MapSelectPage", 420)
	_map_page = built[0]
	var column: VBoxContainer = built[1]
	_map_page_title = _page_title("")
	column.add_child(_map_page_title)
	_map_page_description = Label.new()
	_map_page_description.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_map_page_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_map_page_description.custom_minimum_size = Vector2(380, 0)
	_map_page_description.add_theme_color_override("font_color", PAGE_DESCRIPTION_COLOR)
	column.add_child(_map_page_description)
	_format_row = HBoxContainer.new()
	_format_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_format_row.add_theme_constant_override("separation", 8)
	column.add_child(_format_row)
	_map_buttons = VBoxContainer.new()
	_map_buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	_map_buttons.add_theme_constant_override("separation", 8)
	column.add_child(_map_buttons)
	var back := Button.new()
	back.text = "Back"
	back.pressed.connect(_close_map_page)
	column.add_child(back)


## A hidden full-screen page: dimmed backdrop and a centered panel. Returns [page, column].
func _build_page(page_name: String, panel_width: float) -> Array:
	var page := Control.new()
	page.name = page_name
	page.set_anchors_preset(Control.PRESET_FULL_RECT)
	page.visible = false
	$UI.add_child(page)

	var backdrop := ColorRect.new()
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.0, 0.0, 0.0, 0.55)
	page.add_child(backdrop)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	page.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(panel_width, 0)
	center.add_child(panel)
	var margin := MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 20)
	panel.add_child(margin)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	margin.add_child(scroll)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(column)
	_page_scrolls[page] = scroll
	return [page, column]


## Caps a page's panel at the window height, so its list scrolls instead of running off screen.
func _fit_page(page: Control) -> void:
	var scroll: ScrollContainer = _page_scrolls.get(page) as ScrollContainer
	if scroll == null or scroll.get_child_count() == 0:
		return
	var column: Control = scroll.get_child(0) as Control
	var available: float = get_viewport_rect().size.y - 120.0
	scroll.custom_minimum_size = Vector2(
		0.0, minf(column.get_combined_minimum_size().y, maxf(available, 200.0))
	)


func _page_title(text: String) -> Label:
	var title := Label.new()
	title.text = text
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 22)
	return title
