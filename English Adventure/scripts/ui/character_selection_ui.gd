extends Control
## Character Selection Screen (#3): Boy Adventurer vs Girl Adventurer, equal abilities,
## large illustration, descriptions, selection glow/pulse, nickname input, Back & Confirm guards.

const RANDOM_NAMES_BOY := ["Leo", "Minh", "Nam", "Khang", "Binh"]
const RANDOM_NAMES_GIRL := ["Mia", "Linh", "An", "Vy", "Chi"]

var _selected_gender: String = "boy"
var _is_submitting: bool = false
var _drag_boy: bool = false
var _drag_girl: bool = false
var _nickname_edited_by_user: bool = false

@onready var root_margin: MarginContainer = $RootMargin
@onready var root_scroll: ScrollContainer = $RootMargin/Scroll
@onready var back_btn: Button = $RootMargin/Scroll/VBox/HeaderRow/BackBtn
@onready var header_title: Label = $RootMargin/Scroll/VBox/HeaderRow/Title
@onready var header_spacer: Control = $RootMargin/Scroll/VBox/HeaderRow/Spacer
@onready var boy_card: PanelContainer = $RootMargin/Scroll/VBox/CardsRow/BoyCard
@onready var girl_card: PanelContainer = $RootMargin/Scroll/VBox/CardsRow/GirlCard
@onready var boy_select_btn: Button = $RootMargin/Scroll/VBox/CardsRow/BoyCard/Margin/VBox/SelectBoyBtn
@onready var girl_select_btn: Button = $RootMargin/Scroll/VBox/CardsRow/GirlCard/Margin/VBox/SelectGirlBtn
@onready var boy_preview: SubViewportContainer = $RootMargin/Scroll/VBox/CardsRow/BoyCard/Margin/VBox/Preview
@onready var girl_preview: SubViewportContainer = $RootMargin/Scroll/VBox/CardsRow/GirlCard/Margin/VBox/Preview
@onready var boy_stage: Diorama3DStage = $RootMargin/Scroll/VBox/CardsRow/BoyCard/Margin/VBox/Preview/SubViewport/Stage3D
@onready var girl_stage: Diorama3DStage = $RootMargin/Scroll/VBox/CardsRow/GirlCard/Margin/VBox/Preview/SubViewport/Stage3D
@onready var boy_desc: Label = $RootMargin/Scroll/VBox/CardsRow/BoyCard/Margin/VBox/Desc
@onready var girl_desc: Label = $RootMargin/Scroll/VBox/CardsRow/GirlCard/Margin/VBox/Desc
@onready var cards_row: BoxContainer = $RootMargin/Scroll/VBox/CardsRow
@onready var nickname_input: LineEdit = $RootMargin/Scroll/VBox/BottomPanel/Margin/VBox/NameRow/NicknameInput
@onready var random_name_btn: Button = $RootMargin/Scroll/VBox/BottomPanel/Margin/VBox/NameRow/RandomNameBtn
@onready var confirm_btn: Button = $RootMargin/Scroll/VBox/BottomPanel/Margin/VBox/ConfirmBtn
@onready var selected_info_label: Label = $RootMargin/Scroll/VBox/BottomPanel/Margin/VBox/SelectedInfoLabel


func _ready() -> void:
	UIDesignSystem.apply_button_variant(back_btn, "back")
	UIDesignSystem.apply_button_variant(random_name_btn, "secondary")
	UIDesignSystem.apply_button_variant(confirm_btn, "confirm")
	for b: Button in [back_btn, boy_select_btn, girl_select_btn, random_name_btn, confirm_btn]:
		UIAnimator.attach_button_feedback(b)

	back_btn.pressed.connect(func() -> void: SceneRouter.go_to_main_menu())
	boy_select_btn.pressed.connect(func() -> void: _select_character("boy"))
	girl_select_btn.pressed.connect(func() -> void: _select_character("girl"))
	boy_preview.gui_input.connect(func(ev: InputEvent) -> void: _on_preview_drag(ev, true))
	girl_preview.gui_input.connect(func(ev: InputEvent) -> void: _on_preview_drag(ev, false))
	boy_preview.tooltip_text = LocalizationManager.tr_key("char_drag_hint", "Kéo để xoay 360°")
	girl_preview.tooltip_text = LocalizationManager.tr_key("char_drag_hint", "Kéo để xoay 360°")
	random_name_btn.pressed.connect(_on_random_name_pressed)
	confirm_btn.pressed.connect(_on_confirm_pressed)
	nickname_input.text_changed.connect(func(_t: String) -> void: _nickname_edited_by_user = true)
	EventBus.viewport_breakpoint_changed.connect(_on_breakpoint_changed)

	var boy_cfg := DataRepository.get_character_config("boy")
	var girl_cfg := DataRepository.get_character_config("girl")
	boy_desc.text = str(boy_cfg.get("description_vi", "Thích khám phá mọi ngóc ngách trên Đảo Chữ Cái cùng Buddy."))
	girl_desc.text = str(girl_cfg.get("description_vi", "Ham học hỏi, nhanh nhẹn và luôn sẵn sàng giúp đỡ cư dân."))

	_select_character(GameStateManager.selected_character)
	nickname_input.text = "Leo" if _selected_gender == "boy" else "Mia"
	_nickname_edited_by_user = false
	if root_scroll != null:
		root_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_apply_responsive_layout()


func _select_character(gender: String) -> void:
	_selected_gender = gender
	var is_boy := gender == "boy"
	if not _nickname_edited_by_user and nickname_input != null:
		nickname_input.text = "Leo" if is_boy else "Mia"

	var selected_style := UIDesignSystem.make_panel_style(Color(0.14, 0.25, 0.44, 0.98), UIDesignSystem.SECONDARY, 16, 3, 0, 0)
	var idle_style := UIDesignSystem.make_panel_style(Color(0.1, 0.16, 0.28, 0.88), UIDesignSystem.BORDER_DEFAULT, 16, 2, 0, 0)
	boy_card.add_theme_stylebox_override("panel", selected_style if is_boy else idle_style)
	girl_card.add_theme_stylebox_override("panel", selected_style if not is_boy else idle_style)

	boy_card.modulate = Color.WHITE if is_boy else Color(0.84, 0.88, 0.94, 0.92)
	girl_card.modulate = Color.WHITE if not is_boy else Color(0.84, 0.88, 0.94, 0.92)

	UIDesignSystem.apply_button_variant(boy_select_btn, "reward" if is_boy else "primary")
	UIDesignSystem.apply_button_variant(girl_select_btn, "reward" if not is_boy else "primary")
	boy_select_btn.text = "Đang chọn Leo [OK]" if is_boy else "Chọn Leo"
	girl_select_btn.text = "Đang chọn Mia [OK]" if not is_boy else "Chọn Mia"

	var cfg := DataRepository.get_character_config(gender)
	selected_info_label.text = "Đã chọn: %s — %s" % [
		str(cfg.get("name_vi", gender)),
		str(cfg.get("stats_note_vi", ""))
	]

	var active_preview := boy_preview if is_boy else girl_preview
	UIAnimator.animate_pulse_once(active_preview)


func _on_preview_drag(event: InputEvent, is_boy: bool) -> void:
	var stage := boy_stage if is_boy else girl_stage
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if is_boy:
				_drag_boy = mb.pressed
			else:
				_drag_girl = mb.pressed
			if mb.pressed:
				_select_character("boy" if is_boy else "girl")
	elif event is InputEventMouseMotion:
		var active := _drag_boy if is_boy else _drag_girl
		if active and stage != null:
			stage.rotate_turntable((event as InputEventMouseMotion).relative.x * 0.015)
	elif event is InputEventScreenDrag and stage != null:
		stage.rotate_turntable((event as InputEventScreenDrag).relative.x * 0.015)


func _on_random_name_pressed() -> void:
	var pool := RANDOM_NAMES_BOY if _selected_gender == "boy" else RANDOM_NAMES_GIRL
	nickname_input.text = pool[randi() % pool.size()]


func _on_confirm_pressed() -> void:
	if _is_submitting:
		return
	var nick := nickname_input.text.strip_edges()
	if nick.length() < 2:
		UIManager.show_notification("Biệt danh cần tối thiểu 2 ký tự — đã điền tên gợi ý giúp bạn!", "warning")
		nick = "Leo" if _selected_gender == "boy" else "Mia"
		nickname_input.text = nick
		return
	_is_submitting = true
	confirm_btn.disabled = true
	GameStateManager.set_character_profile(_selected_gender, nick)
	if not GameStateManager.world_intro_seen:
		SceneRouter.go_to_world_introduction()
	else:
		SceneRouter.enter_area("welcome_village")


func _on_breakpoint_changed(_bp: String, _size: Vector2) -> void:
	_apply_responsive_layout()


func _apply_responsive_layout() -> void:
	var vp := get_viewport().get_visible_rect().size
	var is_portrait := vp.y > vp.x or SceneRouter.current_breakpoint == SceneRouter.Breakpoint.MOBILE_PORTRAIT
	var compact := vp.x < 700.0 or vp.y < 560.0
	ResponsiveHelper.apply_safe_margin_to_container(root_margin, get_viewport(), 10 if compact else 18)
	if is_portrait:
		var cur_bottom := root_margin.get_theme_constant("margin_bottom")
		root_margin.add_theme_constant_override("margin_bottom", maxi(cur_bottom, 26))
	header_spacer.visible = vp.x >= 640.0
	header_title.add_theme_font_size_override("font_size", 17 if compact else 26)
	back_btn.custom_minimum_size = Vector2(88 if compact else 120, 38 if compact else 42)
	cards_row.vertical = vp.x < 700.0 or is_portrait
	cards_row.add_theme_constant_override("separation", 12 if compact else 22)
	var card_min_w := 0.0 if cards_row.vertical else 260.0
	boy_card.custom_minimum_size = Vector2(card_min_w, 190.0 if compact else 240.0)
	girl_card.custom_minimum_size = Vector2(card_min_w, 190.0 if compact else 240.0)
	var compact_h := vp.y < 540.0
	boy_preview.custom_minimum_size = Vector2(120, 125) if compact_h else (Vector2(140, 150) if is_portrait else Vector2(160, 190))
	girl_preview.custom_minimum_size = Vector2(120, 125) if compact_h else (Vector2(140, 150) if is_portrait else Vector2(160, 190))
	var narrow := vp.x < 520.0
	nickname_input.custom_minimum_size = Vector2(clampf(vp.x - 230.0, 125.0, 200.0), 40) if narrow else Vector2(210, 42)
	random_name_btn.custom_minimum_size = Vector2(96 if narrow else 124, 40 if narrow else 42)
	confirm_btn.custom_minimum_size = Vector2(minf(280.0, vp.x - 56.0), 46 if compact else 52)
	selected_info_label.add_theme_font_size_override("font_size", 13 if narrow else 15)
