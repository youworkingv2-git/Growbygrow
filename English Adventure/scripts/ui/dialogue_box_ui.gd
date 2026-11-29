extends PanelContainer
## Shared Dialogue UI supporting speaker portrait, typewriter text reveal,
## bilingual EN + VI toggleable display, NPC Voice playback (Play/Replay/Pause/Resume),
## verified subtitle-segment sync (without faking per-word timing when timestamps are absent),
## interactive Dialogue Choices, Continue and Skip buttons.

signal next_requested()
signal close_requested()
signal choice_selected(choice_index: int)

var _full_vi_text: String = ""
var _current_en_text: String = ""
var _current_speaker_id: String = ""
var _current_audio_path: String = ""
var _subtitle_segments: Array = []
var _char_timer: float = 0.0
var _revealed_chars: int = 0
var _is_typing: bool = false
var _show_vi: bool = true
var _has_choices: bool = false

var _choices_flow: HFlowContainer = null
var _buttons_flow: HFlowContainer = null
var _vi_toggle_btn: Button = null
var _voice_btn: Button = null
var _pause_voice_btn: Button = null

@onready var box_margin: MarginContainer = $Margin
@onready var box_hbox: HBoxContainer = $Margin/HBox
@onready var portrait: TextureRect = $Margin/HBox/Portrait
@onready var speaker_label: Label = $Margin/HBox/TextCol/SpeakerName
@onready var text_en_label: Label = $Margin/HBox/TextCol/Scroll/Lines/TextEn
@onready var text_vi_label: Label = $Margin/HBox/TextCol/Scroll/Lines/TextVi
@onready var next_btn: Button = $Margin/HBox/TextCol/ButtonsRow/NextBtn
@onready var close_btn: Button = $Margin/HBox/TextCol/ButtonsRow/CloseBtn


func _ready() -> void:
	visible = false
	UIDesignSystem.apply_button_variant(next_btn, "primary")
	UIDesignSystem.apply_button_variant(close_btn, "secondary")
	UIAnimator.attach_button_feedback(next_btn)
	UIAnimator.attach_button_feedback(close_btn)
	next_btn.pressed.connect(_on_next_pressed)
	close_btn.pressed.connect(func() -> void:
		if AudioManager.voice_manager != null:
			AudioManager.voice_manager.stop()
		close_requested.emit()
	)
	_build_dynamic_controls()
	_apply_responsive()
	EventBus.viewport_breakpoint_changed.connect(func(_b: String, _s: Vector2) -> void: _apply_responsive())
	EventBus.voice_playback_started.connect(func(_sp: String, _txt: String, _m: Dictionary) -> void: _refresh_voice_controls())
	EventBus.voice_playback_finished.connect(func(_sp: String, _m: Dictionary) -> void: _refresh_voice_controls())


func _build_dynamic_controls() -> void:
	var text_col := $Margin/HBox/TextCol as VBoxContainer
	var btns_row := $Margin/HBox/TextCol/ButtonsRow as HBoxContainer
	btns_row.visible = false

	_buttons_flow = HFlowContainer.new()
	_buttons_flow.name = "ButtonsFlow"
	_buttons_flow.alignment = FlowContainer.ALIGNMENT_END
	_buttons_flow.add_theme_constant_override("h_separation", 8)
	_buttons_flow.add_theme_constant_override("v_separation", 6)
	text_col.add_child(_buttons_flow)

	_voice_btn = Button.new()
	_voice_btn.custom_minimum_size = Vector2(92, 34)
	_voice_btn.focus_mode = Control.FOCUS_NONE
	_voice_btn.text = LocalizationManager.tr_key("btn_play_voice", "Nghe thoại")
	UIDesignSystem.apply_button_variant(_voice_btn, "secondary")
	_voice_btn.pressed.connect(_on_play_voice)
	_buttons_flow.add_child(_voice_btn)

	_pause_voice_btn = Button.new()
	_pause_voice_btn.custom_minimum_size = Vector2(88, 34)
	_pause_voice_btn.focus_mode = Control.FOCUS_NONE
	_pause_voice_btn.text = "Tạm dừng"
	_pause_voice_btn.visible = false
	UIDesignSystem.apply_button_variant(_pause_voice_btn, "secondary")
	_pause_voice_btn.pressed.connect(_on_toggle_pause_voice)
	_buttons_flow.add_child(_pause_voice_btn)

	_vi_toggle_btn = Button.new()
	_vi_toggle_btn.custom_minimum_size = Vector2(110, 34)
	_vi_toggle_btn.focus_mode = Control.FOCUS_NONE
	UIDesignSystem.apply_button_variant(_vi_toggle_btn, "secondary")
	_vi_toggle_btn.pressed.connect(_on_toggle_vi)
	_buttons_flow.add_child(_vi_toggle_btn)
	_refresh_vi_toggle_label()

	close_btn.reparent(_buttons_flow)
	next_btn.reparent(_buttons_flow)

	_choices_flow = HFlowContainer.new()
	_choices_flow.add_theme_constant_override("h_separation", 8)
	_choices_flow.add_theme_constant_override("v_separation", 6)
	_choices_flow.visible = false
	text_col.add_child(_choices_flow)
	text_col.move_child(_choices_flow, _buttons_flow.get_index())


func _apply_responsive() -> void:
	var vp := get_viewport().get_visible_rect().size
	var compact := vp.x < 680.0 or vp.y < 540.0
	box_margin.add_theme_constant_override("margin_left", 10 if compact else 16)
	box_margin.add_theme_constant_override("margin_right", 10 if compact else 16)
	box_margin.add_theme_constant_override("margin_top", 8 if compact else 12)
	box_margin.add_theme_constant_override("margin_bottom", 8 if compact else 12)
	box_hbox.add_theme_constant_override("separation", 10 if compact else 14)
	portrait.custom_minimum_size = Vector2(54, 54) if compact else Vector2(88, 88)
	speaker_label.add_theme_font_size_override("font_size", 15 if compact else 18)
	text_en_label.add_theme_font_size_override("font_size", 14 if compact else 16)
	text_vi_label.add_theme_font_size_override("font_size", 14 if compact else 16)
	var btn_h := 34.0 if compact else 40.0
	for b: Button in [_voice_btn, _pause_voice_btn, _vi_toggle_btn, close_btn, next_btn]:
		if b != null:
			b.custom_minimum_size.y = btn_h
			b.add_theme_font_size_override("font_size", 12 if compact else 15)
	if close_btn != null:
		close_btn.custom_minimum_size.x = 74.0 if compact else 96.0
	if next_btn != null:
		next_btn.custom_minimum_size.x = 104.0 if compact else 144.0


func show_line(line_data: Dictionary, index: int, total: int, allow_close: bool = true) -> void:
	visible = true
	if AudioManager.voice_manager != null:
		AudioManager.voice_manager.stop()

	var seen_before := bool(line_data.get("_seen_before", false))
	close_btn.visible = allow_close or seen_before
	close_btn.text = LocalizationManager.tr_key("btn_skip", "Bỏ qua")

	var speaker_id := str(line_data.get("speaker_id", line_data.get("speaker", "")))
	_current_speaker_id = speaker_id
	_current_audio_path = str(line_data.get("audio_path", ""))
	_subtitle_segments = line_data.get("subtitle_segments", [])

	var tex_path := str(line_data.get("portrait", ""))
	if not tex_path.is_empty() and ResourceLoader.exists(tex_path):
		portrait.texture = load(tex_path)
	elif not speaker_id.is_empty():
		portrait.texture = AvatarBadge.get_npc_texture(speaker_id)

	speaker_label.text = LocalizationManager.pick_text(line_data, "speaker_name")
	_current_en_text = str(line_data.get("text_en", ""))
	text_en_label.visible = not _current_en_text.is_empty()
	text_en_label.text = _current_en_text
	if _voice_btn != null:
		_voice_btn.visible = not _current_en_text.is_empty()

	_full_vi_text = str(line_data.get("text_vi", ""))
	text_vi_label.visible = _show_vi and not _full_vi_text.is_empty()
	if UIAnimator.is_reduced():
		_is_typing = false
		text_vi_label.text = _full_vi_text
	else:
		_revealed_chars = 0
		_char_timer = 0.0
		_is_typing = true
		text_vi_label.text = ""

	var choices: Array = line_data.get("choices", [])
	_has_choices = not choices.is_empty()
	_populate_choices(choices)
	next_btn.visible = not _has_choices
	next_btn.text = LocalizationManager.tr_key("btn_finish", "Hoàn tất") if index >= total - 1 else LocalizationManager.tr_key("btn_continue", "Tiếp tục >")

	# Auto-play NPC English voice line cleanly when dialogue line opens
	if not _current_en_text.is_empty() and SettingsManager.voice_volume > 0.05:
		_on_play_voice()
	else:
		_refresh_voice_controls()


func _populate_choices(choices: Array) -> void:
	if _choices_flow == null:
		return
	for c in _choices_flow.get_children():
		c.queue_free()
	_choices_flow.visible = not choices.is_empty()
	for i in range(choices.size()):
		if typeof(choices[i]) != TYPE_DICTIONARY:
			continue
		var ch: Dictionary = choices[i]
		var en_txt := str(ch.get("text_en", ""))
		var vi_txt := str(ch.get("text_vi", ""))
		var btn := Button.new()
		btn.focus_mode = Control.FOCUS_NONE
		btn.custom_minimum_size = Vector2(180, 42)
		btn.text = "%s (%s)" % [en_txt, vi_txt] if (_show_vi and not vi_txt.is_empty()) else en_txt
		var act := str(ch.get("quest_action", ""))
		UIDesignSystem.apply_button_variant(btn, "confirm" if not act.is_empty() else "primary")
		UIAnimator.attach_button_feedback(btn)
		var idx := i
		btn.pressed.connect(func() -> void:
			if AudioManager.voice_manager != null:
				AudioManager.voice_manager.stop()
			choice_selected.emit(idx)
		)
		_choices_flow.add_child(btn)


func _on_toggle_vi() -> void:
	_show_vi = not _show_vi
	_refresh_vi_toggle_label()
	text_vi_label.visible = _show_vi and not _full_vi_text.is_empty()
	if _is_typing:
		_is_typing = false
		text_vi_label.text = _full_vi_text


func _refresh_vi_toggle_label() -> void:
	if _vi_toggle_btn == null:
		return
	_vi_toggle_btn.text = LocalizationManager.tr_key("btn_toggle_vi_on", "Tiếng Việt: BẬT") if _show_vi else LocalizationManager.tr_key("btn_toggle_vi_off", "Tiếng Việt: TẮT")


func _on_play_voice() -> void:
	if _current_en_text.is_empty():
		return
	if AudioManager.voice_manager != null:
		AudioManager.voice_manager.speak_npc_line(_current_speaker_id, _current_en_text, _current_audio_path)
	elif MiniGameManager != null and MiniGameManager.audio != null:
		MiniGameManager.audio.play_word_or_sentence(_current_audio_path, _current_en_text, "", false, _current_speaker_id)
	_refresh_voice_controls()


func _on_toggle_pause_voice() -> void:
	if AudioManager.playback_manager == null:
		return
	if AudioManager.playback_manager.is_paused():
		AudioManager.playback_manager.resume_speech()
	else:
		AudioManager.playback_manager.pause_speech()
	_refresh_voice_controls()


func _refresh_voice_controls() -> void:
	if _pause_voice_btn == null or AudioManager.playback_manager == null:
		return
	var playing := AudioManager.playback_manager.is_playing()
	var paused := AudioManager.playback_manager.is_paused()
	_pause_voice_btn.visible = playing or paused
	_pause_voice_btn.text = "Tiếp tục nghe" if paused else "Tạm dừng"


func _unhandled_input(event: InputEvent) -> void:
	if not visible or UIManager.is_modal_open():
		return
	var p := get_parent()
	if p != null and p.has_method("is_blocking_overlay_above_dialogue") and bool(p.call("is_blocking_overlay_above_dialogue")):
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var kc: Key = (event as InputEventKey).keycode
		if not _has_choices and (kc == KEY_E or kc == KEY_ENTER or kc == KEY_KP_ENTER or kc == KEY_SPACE):
			get_viewport().set_input_as_handled()
			_on_next_pressed()


func _process(delta: float) -> void:
	if not visible:
		return
	if _is_typing:
		_char_timer += delta
		var target_chars := int(_char_timer * 55.0)
		if target_chars >= _full_vi_text.length():
			_revealed_chars = _full_vi_text.length()
			text_vi_label.text = _full_vi_text
			_is_typing = false
		elif target_chars > _revealed_chars:
			_revealed_chars = target_chars
			text_vi_label.text = _full_vi_text.substr(0, _revealed_chars)

	# Only highlight subtitle segments when real verified audio timestamps exist (never fake TTS timing!)
	if not _subtitle_segments.is_empty() and AudioManager.playback_manager != null and AudioManager.playback_manager.is_playing():
		var pos_sec := AudioManager.playback_manager.get_playback_position_sec()
		if pos_sec > 0.0:
			var parts := PackedStringArray()
			for seg_var in _subtitle_segments:
				if typeof(seg_var) != TYPE_DICTIONARY:
					continue
				var seg: Dictionary = seg_var
				var st := float(seg.get("start_sec", -1.0))
				var en := float(seg.get("end_sec", -1.0))
				var txt := str(seg.get("text", ""))
				if st >= 0.0 and en > st and pos_sec >= st and pos_sec <= en:
					parts.append("[" + txt + "]")
				else:
					parts.append(txt)
			if not parts.is_empty():
				text_en_label.text = " ".join(parts)


func _on_next_pressed() -> void:
	if _is_typing:
		_is_typing = false
		text_vi_label.text = _full_vi_text
	elif not _has_choices:
		if AudioManager.voice_manager != null:
			AudioManager.voice_manager.stop()
		next_requested.emit()
