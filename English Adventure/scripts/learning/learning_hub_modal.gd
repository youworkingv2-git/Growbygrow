extends PanelContainer
class_name LearningHubModal
## 2D Learning Hub & Interactive 4-Skill Lesson Runner layered cleanly over the 3D world.
## Never disturbs 3D player position or camera.

signal closed()

var _current_tab: String = "lessons"
var _vocab_level_filter: String = "all" # "all" | "Pre-A1" | "A1" | "phrases"
var _vocab_topic_filter: String = "all"
var _selected_letter_id: String = "letter_a"
var _selected_grammar_id: String = "gram_07"

# Active Lesson / Review Runner state
var _in_runner: bool = false
var _runner_is_review: bool = false
var _runner_title: String = ""
var _runner_questions: Array[Dictionary] = []
var _runner_index: int = 0
var _runner_attempt_count: int = 0
var _runner_hint_used: bool = false
var _runner_question_start_ms: int = 0
var _runner_assembled_tokens: Array[String] = []
var _runner_can_proceed: bool = false
var _runner_text_input: LineEdit = null

@onready var header_title: Label = $Margin/RootVBox/Header/Title
@onready var accent_btn: Button = $Margin/RootVBox/Header/AccentBtn
@onready var close_btn: Button = $Margin/RootVBox/Header/CloseBtn

@onready var tab_bar: HBoxContainer = $Margin/RootVBox/TabBar
@onready var tab_lessons_btn: Button = $Margin/RootVBox/TabBar/LessonsBtn
@onready var tab_phonics_btn: Button = $Margin/RootVBox/TabBar/PhonicsBtn
@onready var tab_vocab_btn: Button = $Margin/RootVBox/TabBar/VocabBtn
@onready var tab_grammar_btn: Button = $Margin/RootVBox/TabBar/GrammarBtn
@onready var tab_progress_btn: Button = $Margin/RootVBox/TabBar/ProgressBtn

@onready var content_scroll: ScrollContainer = $Margin/RootVBox/ContentScroll
@onready var content_vbox: VBoxContainer = $Margin/RootVBox/ContentScroll/ContentVBox


func _ready() -> void:
	visible = false
	if theme == null:
		theme = UIManager.shared_theme if (UIManager != null and UIManager.shared_theme != null) else UIDesignSystem.build_global_theme()
	add_theme_stylebox_override(
		"panel",
		UIDesignSystem.make_panel_style(Color(0.07, 0.11, 0.21, 0.99), UIDesignSystem.PRIMARY, 16, 2, 0, 0)
	)
	UIDesignSystem.apply_button_variant(close_btn, "close")
	UIDesignSystem.apply_button_variant(accent_btn, "secondary")
	for b: Button in [tab_lessons_btn, tab_phonics_btn, tab_vocab_btn, tab_grammar_btn, tab_progress_btn, accent_btn, close_btn]:
		b.focus_mode = Control.FOCUS_NONE
		UIAnimator.attach_button_feedback(b)

	close_btn.pressed.connect(close_modal)
	accent_btn.pressed.connect(_toggle_accent)
	tab_lessons_btn.pressed.connect(func() -> void: _switch_tab("lessons"))
	tab_phonics_btn.pressed.connect(func() -> void: _switch_tab("phonics"))
	tab_vocab_btn.pressed.connect(func() -> void: _switch_tab("vocab"))
	tab_grammar_btn.pressed.connect(func() -> void: _switch_tab("grammar"))
	tab_progress_btn.pressed.connect(func() -> void: _switch_tab("progress"))

	_refresh_accent_button()
	EventBus.viewport_breakpoint_changed.connect(func(_b: String, _s: Vector2) -> void: _apply_responsive())
	_apply_responsive()


func open_hub(initial_lesson_id: String = "") -> void:
	_in_runner = false
	_apply_responsive()
	_refresh_accent_button()
	UIAnimator.animate_popup_open(self)
	if not initial_lesson_id.is_empty():
		start_lesson_runner(initial_lesson_id)
	else:
		_switch_tab("lessons")


func _apply_responsive() -> void:
	var vp := get_viewport().get_visible_rect().size
	var compact := vp.x < 680.0 or vp.y < 540.0
	header_title.add_theme_font_size_override("font_size", 14 if compact else 18)
	accent_btn.custom_minimum_size = Vector2(102 if compact else 146, 34 if compact else 38)
	accent_btn.add_theme_font_size_override("font_size", 11 if compact else 14)
	close_btn.custom_minimum_size = Vector2(64 if compact else 82, 34 if compact else 38)
	close_btn.add_theme_font_size_override("font_size", 12 if compact else 14)
	for b: Button in [tab_lessons_btn, tab_phonics_btn, tab_vocab_btn, tab_grammar_btn, tab_progress_btn]:
		b.custom_minimum_size.y = 34 if compact else 38
		b.add_theme_font_size_override("font_size", 11 if compact else 14)
	tab_phonics_btn.text = "Chữ cái" if compact else "Chữ cái & Âm"


func close_modal() -> void:
	_in_runner = false
	_stop_active_learning_audio()
	UIAnimator.animate_popup_close(self, func() -> void:
		closed.emit()
	)


func _stop_active_learning_audio() -> void:
	if AudioManager != null:
		if AudioManager.playback_manager != null:
			AudioManager.playback_manager.stop_all_speech()
		if AudioManager.speech_recorder != null:
			AudioManager.speech_recorder.clear_recording(false)


func _toggle_accent() -> void:
	SettingsManager.preferred_accent = "en-GB" if SettingsManager.preferred_accent == "en-US" else "en-US"
	SettingsManager.save_settings()
	_refresh_accent_button()
	_render_current_view()


func _refresh_accent_button() -> void:
	accent_btn.text = "Giọng: Anh-Anh (UK)" if SettingsManager.preferred_accent == "en-GB" else "Giọng: Anh-Mỹ (US)"


func _switch_tab(tab_name: String) -> void:
	_stop_active_learning_audio()
	_in_runner = false
	_current_tab = tab_name
	_update_tab_styles()
	_render_current_view()


func _update_tab_styles() -> void:
	tab_bar.visible = not _in_runner
	var map := {
		"lessons": tab_lessons_btn,
		"phonics": tab_phonics_btn,
		"vocab": tab_vocab_btn,
		"grammar": tab_grammar_btn,
		"progress": tab_progress_btn
	}
	for key in map.keys():
		var btn: Button = map[key]
		UIDesignSystem.apply_button_variant(btn, "primary" if key == _current_tab else "secondary")


func _clear_content() -> void:
	for c in content_vbox.get_children():
		c.queue_free()
	content_scroll.scroll_vertical = 0


func _render_current_view() -> void:
	if _in_runner:
		_render_runner_question()
		return
	match _current_tab:
		"lessons":
			_render_lessons_tab()
		"phonics":
			_render_phonics_tab()
		"vocab":
			_render_vocab_tab()
		"grammar":
			_render_grammar_tab()
		"progress":
			_render_progress_tab()


func _make_card(bg: Color = Color(0.11, 0.17, 0.30, 0.96), border: Color = UIDesignSystem.BORDER_DEFAULT) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UIDesignSystem.make_panel_style(bg, border, 12, 1, 14, 10))
	return p


func _make_label(txt: String, size_px: int = 15, col: Color = UIDesignSystem.TEXT_LIGHT) -> Label:
	var lbl := Label.new()
	lbl.text = txt
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.add_theme_font_size_override("font_size", size_px)
	lbl.add_theme_color_override("font_color", col)
	return lbl


# =============================================================================
# TAB 1: CURRICULUM & LESSONS + SMART REVIEW
# =============================================================================
func _render_lessons_tab() -> void:
	_clear_content()
	header_title.text = "TRUNG TÂM HỌC TIẾNG ANH - LỘ TRÌNH & BÀI HỌC"

	# Smart Spaced Repetition Review Banner
	var due_batch := LearningEngine.get_review_question_batch(6)
	var rev_card := _make_card(Color(0.12, 0.22, 0.38, 0.98), UIDesignSystem.TEXT_GOLD)
	var rev_row := HBoxContainer.new()
	rev_row.add_theme_constant_override("separation", 12)
	var rev_col := VBoxContainer.new()
	rev_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rev_col.add_child(_make_label("Ôn Tập Thông Minh (Spaced Repetition)", 17, UIDesignSystem.TEXT_GOLD))
	rev_col.add_child(_make_label("Hệ thống tự chọn %d câu hỏi dựa trên từ vựng mới học và từ bé hay nhầm." % due_batch.size(), 13, UIDesignSystem.TEXT_MUTED))
	rev_row.add_child(rev_col)
	var rev_btn := Button.new()
	rev_btn.text = "Ôn tập ngay"
	rev_btn.custom_minimum_size = Vector2(130, 44)
	UIDesignSystem.apply_button_variant(rev_btn, "reward")
	rev_btn.disabled = due_batch.is_empty()
	rev_btn.pressed.connect(func() -> void: _start_review_runner())
	rev_row.add_child(rev_btn)
	rev_card.add_child(rev_row)
	content_vbox.add_child(rev_card)

	# Prompt 05 Mini-Game Arcade Launcher Card
	var mg_card := _make_card(Color(0.14, 0.24, 0.36, 0.98), UIDesignSystem.PRIMARY)
	var mg_row := HBoxContainer.new()
	mg_row.add_theme_constant_override("separation", 12)
	var mg_col := VBoxContainer.new()
	mg_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mg_col.add_child(_make_label("Trung Tâm 8 Mini-Game Tiếng Anh", 17, UIDesignSystem.PRIMARY))
	mg_col.add_child(_make_label("Học từ vựng, phát âm, nghe-nói-đọc-viết qua 8 trò chơi phiêu lưu dùng chung dữ liệu Learning Engine.", 13, UIDesignSystem.TEXT_MUTED))
	mg_row.add_child(mg_col)
	var mg_btn := Button.new()
	mg_btn.text = "Mở Trò Chơi"
	mg_btn.custom_minimum_size = Vector2(130, 44)
	UIDesignSystem.apply_button_variant(mg_btn, "confirm")
	mg_btn.pressed.connect(func() -> void:
		close_modal()
		MiniGameManager.open_arcade_launcher()
	)
	mg_row.add_child(mg_btn)
	mg_card.add_child(mg_row)
	content_vbox.add_child(mg_card)

	# Learning Path Levels overview
	var levels_card := _make_card()
	var lv_box := VBoxContainer.new()
	lv_box.add_theme_constant_override("separation", 6)
	lv_box.add_child(_make_label("Lộ trình 4 giai đoạn (Learning Path)", 16, UIDesignSystem.PRIMARY))
	for lv in LearningEngine.path_manager.get_levels():
		var status_txt := "Đang mở" if str(lv.get("status", "")) == "active" else "Mở rộng ở các World sau"
		var col := UIDesignSystem.SUCCESS if str(lv.get("status", "")) == "active" else UIDesignSystem.TEXT_MUTED
		lv_box.add_child(_make_label("• %s — [%s]" % [str(lv.get("title_vi", "")), status_txt], 13, col))
	levels_card.add_child(lv_box)
	content_vbox.add_child(levels_card)

	# World 01 Topics & Lessons (Pre-A1 Alphabet Island)
	content_vbox.add_child(_make_label("THẾ GIỚI 1: ALPHABET ISLAND (PRE-A1)", 17, UIDesignSystem.PRIMARY))
	for topic in LearningEngine.path_manager.get_topics_for_world("world_01"):
		var t_id := str(topic.get("id", ""))
		var topic_done := LearningEngine.progress_manager.completed_topics.has(t_id)
		var topic_header := "%s (%s)" % [str(topic.get("title_vi", "")), "Đã hoàn thành" if topic_done else "Đang mở"]
		content_vbox.add_child(_make_label(topic_header, 16, UIDesignSystem.TEXT_GOLD))

		for ls in LearningEngine.path_manager.get_lessons_for_topic(t_id):
			var lid := str(ls.get("id", ""))
			var done := LearningEngine.progress_manager.is_lesson_completed(lid)
			var qid := str(ls.get("quest_id", ""))
			var card := _make_card(
				Color(0.10, 0.21, 0.22, 0.96) if done else Color(0.11, 0.17, 0.30, 0.96),
				UIDesignSystem.SUCCESS if done else UIDesignSystem.BORDER_DEFAULT
			)
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 12)
			var col_info := VBoxContainer.new()
			col_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var status_tag := "[Đã xong] " if done else ""
			col_info.add_child(_make_label(status_tag + str(ls.get("title_vi", "")), 16, UIDesignSystem.TEXT_LIGHT))
			col_info.add_child(_make_label(str(ls.get("summary_vi", "")), 13, UIDesignSystem.TEXT_MUTED))
			var rw: Dictionary = ls.get("rewards", {})
			var meta_str := "Hoạt động: %d | Thưởng lần đầu: +%d EXP, +%d Gold" % [
				(ls.get("activities", []) as Array).size(),
				int(rw.get("exp", 0)),
				int(rw.get("gold", 0))
			]
			if not qid.is_empty():
				meta_str += " | Gắn với Quest: " + qid
			col_info.add_child(_make_label(meta_str, 12, Color(0.65, 0.86, 1.0, 1.0)))
			row.add_child(col_info)

			var start_btn := Button.new()
			start_btn.text = "Học lại" if done else "Bắt đầu"
			start_btn.custom_minimum_size = Vector2(120, 44)
			UIDesignSystem.apply_button_variant(start_btn, "secondary" if done else "confirm")
			start_btn.pressed.connect(func() -> void: start_lesson_runner(lid))
			row.add_child(start_btn)
			card.add_child(row)
			content_vbox.add_child(card)

	# World 02: A1 Foundation Sample + Multi-Factor Unlock Gate
	var a1_gate := LearningEngine.evaluate_a1_unlock_status()
	var a1_unlocked := bool(a1_gate.get("unlocked", false))
	var gate_card := _make_card(
		Color(0.10, 0.22, 0.26, 0.96) if a1_unlocked else Color(0.16, 0.16, 0.26, 0.96),
		UIDesignSystem.SUCCESS if a1_unlocked else UIDesignSystem.TEXT_GOLD
	)
	var gv := VBoxContainer.new()
	gv.add_theme_constant_override("separation", 4)
	gv.add_child(_make_label(
		"THẾ GIỚI 2: VOCABULARY FOREST — GÓI MẪU A1 (%s)" % ("ĐÃ MỞ KHÓA" if a1_unlocked else "CHỜ HOÀN THÀNH PRE-A1"),
		16,
		UIDesignSystem.SUCCESS if a1_unlocked else UIDesignSystem.TEXT_GOLD
	))
	gv.add_child(_make_label(
		"Điều kiện mở khóa chính thức A1: Bài Pre-A1 (%d/%d) | Kiến thức đã ghi nhớ (%d/%d) | Độ chính xác (%.1f%%/%.0f%%) | Hoàn thành Quest Cổng Bí Ẩn (%s)" % [
			int(a1_gate.get("pre_a1_lessons_done", 0)), int(a1_gate.get("pre_a1_lessons_required", 6)),
			int(a1_gate.get("remembered_items", 0)), int(a1_gate.get("remembered_required", 15)),
			float(a1_gate.get("overall_accuracy_pct", 0.0)), float(a1_gate.get("accuracy_required", 60.0)),
			"Đạt" if bool(a1_gate.get("quests_completed", false)) else "Chưa xong"
		],
		13,
		UIDesignSystem.TEXT_MUTED
	))
	gate_card.add_child(gv)
	content_vbox.add_child(gate_card)

	for topic_a1 in LearningEngine.path_manager.get_topics_for_world("world_02"):
		var tid_a1 := str(topic_a1.get("id", ""))
		content_vbox.add_child(_make_label(str(topic_a1.get("title_vi", "")), 15, UIDesignSystem.TEXT_GOLD))
		for ls_a1 in LearningEngine.path_manager.get_lessons_for_topic(tid_a1):
			var lid_a1 := str(ls_a1.get("id", ""))
			var done_a1 := LearningEngine.progress_manager.is_lesson_completed(lid_a1)
			var card_a1 := _make_card(Color(0.11, 0.17, 0.30, 0.96), UIDesignSystem.BORDER_DEFAULT)
			var row_a1 := HBoxContainer.new()
			row_a1.add_theme_constant_override("separation", 12)
			var col_a1 := VBoxContainer.new()
			col_a1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			col_a1.add_child(_make_label(str(ls_a1.get("title_vi", "")), 15, UIDesignSystem.TEXT_LIGHT))
			col_a1.add_child(_make_label(str(ls_a1.get("summary_vi", "")), 13, UIDesignSystem.TEXT_MUTED))
			row_a1.add_child(col_a1)
			var btn_a1 := Button.new()
			btn_a1.text = ("Học lại" if done_a1 else "Học A1") if a1_unlocked else "Học thử A1"
			btn_a1.custom_minimum_size = Vector2(120, 42)
			UIDesignSystem.apply_button_variant(btn_a1, "confirm" if a1_unlocked else "secondary")
			btn_a1.pressed.connect(func() -> void: start_lesson_runner(lid_a1))
			row_a1.add_child(btn_a1)
			card_a1.add_child(row_a1)
			content_vbox.add_child(card_a1)


# =============================================================================
# TAB 2: ALPHABET (26 LETTERS) & PHONICS
# =============================================================================
func _render_phonics_tab() -> void:
	_clear_content()
	header_title.text = "BẢNG CHỮ CÁI A-Z & NGỮ ÂM (PHONICS)"

	content_vbox.add_child(_make_label("Chạm vào từng chữ cái để xem rõ Tên chữ cái (Letter Name) và Âm cơ bản (Letter Sound):", 14, UIDesignSystem.TEXT_MUTED))

	var grid := GridContainer.new()
	grid.columns = 7 if get_viewport().get_visible_rect().size.x >= 760.0 else 5
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)

	for l in LearningEngine.phonics_manager.get_all_letters():
		var lid := str(l.get("id", ""))
		var btn := Button.new()
		btn.text = "%s%s" % [str(l.get("letter_upper", "")), str(l.get("letter_lower", ""))]
		btn.custom_minimum_size = Vector2(56, 34)
		btn.focus_mode = Control.FOCUS_NONE
		UIDesignSystem.apply_button_variant(btn, "primary" if lid == _selected_letter_id else "secondary")
		btn.pressed.connect(func() -> void:
			_selected_letter_id = lid
			_render_phonics_tab()
		)
		grid.add_child(btn)
	content_vbox.add_child(grid)

	# Selected Letter Detail Card
	var sel_letter: Dictionary = LearningEngine.content_repo.alphabet_by_id.get(_selected_letter_id, {})
	if not sel_letter.is_empty():
		var detail := _make_card(Color(0.12, 0.19, 0.34, 0.98), UIDesignSystem.PRIMARY)
		var dv := VBoxContainer.new()
		dv.add_theme_constant_override("separation", 8)
		var up := str(sel_letter.get("letter_upper", ""))
		var lo := str(sel_letter.get("letter_lower", ""))
		var name_ipa := LearningEngine.phonics_manager.get_letter_name_ipa(sel_letter)
		var snd_ipa := str(sel_letter.get("letter_sound_ipa", ""))
		dv.add_child(_make_label("Chữ %s / %s  (%s)" % [up, lo, str(sel_letter.get("letter_type", ""))], 20, UIDesignSystem.TEXT_GOLD))
		dv.add_child(_make_label("• Tên chữ cái (Letter Name): %s   |   • Âm cơ bản (Letter Sound): %s" % [name_ipa, snd_ipa], 15, Color(0.55, 0.90, 1.0, 1.0)))
		var extras: Array = sel_letter.get("additional_sounds", [])
		if not extras.is_empty():
			dv.add_child(_make_label("• Âm khác (học ở bậc cao hơn): " + ", ".join(PackedStringArray(extras)), 13, UIDesignSystem.TEXT_MUTED))
		dv.add_child(_make_label("• Lưu ý sư phạm: " + str(sel_letter.get("exception_note_vi", "")), 14, UIDesignSystem.TEXT_LIGHT))
		dv.add_child(_make_label("• Cách đặt miệng: " + str(sel_letter.get("mouth_hint_vi", "")), 14, UIDesignSystem.SUCCESS))

		# Audio row (separate Letter Name vs Letter Sound + anchor word + honest asset status)
		var first_anchor_word := ""
		var anchor_ids_arr: Array = sel_letter.get("anchor_word_ids", [])
		if not anchor_ids_arr.is_empty():
			var w0 := LearningEngine.vocabulary_manager.get_word(str(anchor_ids_arr[0]))
			first_anchor_word = str(w0.get("word", ""))

		var audio_row := HFlowContainer.new()
		audio_row.add_theme_constant_override("h_separation", 8)
		audio_row.add_theme_constant_override("v_separation", 8)
		var tts_name_btn := Button.new()
		tts_name_btn.text = "Nghe tên chữ (%s)" % up
		tts_name_btn.custom_minimum_size = Vector2(150, 38)
		tts_name_btn.focus_mode = Control.FOCUS_NONE
		UIDesignSystem.apply_button_variant(tts_name_btn, "primary")
		tts_name_btn.pressed.connect(func() -> void:
			if AudioManager.voice_manager != null:
				AudioManager.voice_manager.speak_letter_name(sel_letter)
		)
		audio_row.add_child(tts_name_btn)

		if not first_anchor_word.is_empty():
			var tts_sound_btn := Button.new()
			tts_sound_btn.text = "Nghe âm qua từ '%s'" % first_anchor_word
			tts_sound_btn.custom_minimum_size = Vector2(175, 38)
			tts_sound_btn.focus_mode = Control.FOCUS_NONE
			UIDesignSystem.apply_button_variant(tts_sound_btn, "confirm")
			tts_sound_btn.pressed.connect(func() -> void:
				if AudioManager.voice_manager != null:
					AudioManager.voice_manager.speak_letter_sound_example(sel_letter, first_anchor_word)
			)
			audio_row.add_child(tts_sound_btn)
		dv.add_child(audio_row)
		var audio_note := _make_label("Audio .ogg thu sẵn: Đang chờ bổ sung (hỗ trợ nghe chuẩn %s qua hệ thống giọng đọc TTS + phiên âm IPA)." % SettingsManager.preferred_accent, 12, Color(1.0, 0.82, 0.45, 1.0))
		dv.add_child(audio_note)

		# Anchor word illustrations
		var anchor_row := GridContainer.new()
		anchor_row.columns = 2 if get_viewport().get_visible_rect().size.x >= 600.0 else 1
		anchor_row.add_theme_constant_override("h_separation", 10)
		anchor_row.add_theme_constant_override("v_separation", 8)
		for wid_var in anchor_ids_arr:
			var w := LearningEngine.vocabulary_manager.get_word(str(wid_var))
			if not w.is_empty():
				var chip := _make_card(Color(0.08, 0.13, 0.24, 0.96), UIDesignSystem.BORDER_DEFAULT)
				var hb := HBoxContainer.new()
				hb.add_theme_constant_override("separation", 8)
				var tex_rect := TextureRect.new()
				tex_rect.custom_minimum_size = Vector2(44, 44)
				tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				var img_path := str(w.get("image_path", ""))
				if ResourceLoader.exists(img_path):
					tex_rect.texture = load(img_path)
				hb.add_child(tex_rect)
				var w_en := str(w.get("word", ""))
				var chip_lbl := _make_label("%s (%s)\n%s" % [w_en, LearningEngine.vocabulary_manager.get_ipa_for_accent(w), str(w.get("meaning_vi", ""))], 13)
				chip_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				hb.add_child(chip_lbl)
				var w_btn := Button.new()
				w_btn.text = "Nghe"
				w_btn.custom_minimum_size = Vector2(58, 34)
				w_btn.focus_mode = Control.FOCUS_NONE
				UIDesignSystem.apply_button_variant(w_btn, "secondary")
				w_btn.pressed.connect(func() -> void:
					LearningEngine.vocabulary_manager.play_word(w, false)
				)
				hb.add_child(w_btn)
				chip.add_child(hb)
				anchor_row.add_child(chip)
		dv.add_child(anchor_row)
		detail.add_child(dv)
		content_vbox.add_child(detail)

	# Phonics Quiz Launcher + Phonics Units (Short/Long Vowels, Digraphs, Blending)
	var ph_quiz_card := _make_card(Color(0.12, 0.22, 0.36, 0.98), UIDesignSystem.TEXT_GOLD)
	var ph_row := HBoxContainer.new()
	ph_row.add_theme_constant_override("separation", 10)
	var ph_col := VBoxContainer.new()
	ph_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ph_col.add_child(_make_label("Bài tập Thực hành Phonics (Nghe & Ghép âm)", 16, UIDesignSystem.TEXT_GOLD))
	ph_col.add_child(_make_label("Luyện chọn âm đầu, âm cuối, ghép vần CVC và phân biệt cặp âm gần nhau.", 13, UIDesignSystem.TEXT_MUTED))
	ph_row.add_child(ph_col)
	var ph_btn := Button.new()
	ph_btn.text = "Luyện Phonics"
	ph_btn.custom_minimum_size = Vector2(130, 42)
	UIDesignSystem.apply_button_variant(ph_btn, "confirm")
	ph_btn.pressed.connect(_start_phonics_quiz_runner)
	ph_row.add_child(ph_btn)
	ph_quiz_card.add_child(ph_row)
	content_vbox.add_child(ph_quiz_card)

	content_vbox.add_child(_make_label("Nhóm âm Phonics & Ghép vần (%d nhóm):" % LearningEngine.phonics_manager.get_phonics_units().size(), 16, UIDesignSystem.TEXT_GOLD))
	for unit in LearningEngine.phonics_manager.get_phonics_units():
		var ucard := _make_card()
		var uv := VBoxContainer.new()
		uv.add_theme_constant_override("separation", 4)
		var top_u := HBoxContainer.new()
		top_u.add_theme_constant_override("separation", 8)
		var title_u := _make_label("[%s] %s" % [str(unit.get("category", "")), str(unit.get("title_vi", ""))], 15, UIDesignSystem.PRIMARY)
		title_u.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top_u.add_child(title_u)
		var ex_words: PackedStringArray = []
		var ex_strs: PackedStringArray = []
		for ex_var in unit.get("examples", []):
			if typeof(ex_var) == TYPE_DICTIONARY:
				var ex: Dictionary = ex_var
				var segs: PackedStringArray = PackedStringArray(ex.get("segments", []))
				var ew := str(ex.get("word", ""))
				if not ew.is_empty():
					ex_words.append(ew)
				ex_strs.append("%s (%s)" % [ew, "-".join(segs)])
		if not ex_words.is_empty():
			var u_btn := Button.new()
			u_btn.text = "Nghe mẫu"
			u_btn.custom_minimum_size = Vector2(94, 34)
			u_btn.focus_mode = Control.FOCUS_NONE
			UIDesignSystem.apply_button_variant(u_btn, "secondary")
			var speak_sample := ", ".join(ex_words)
			var u_audio_path := str(unit.get("audio_path", ""))
			u_btn.pressed.connect(func() -> void:
				if AudioManager.voice_manager != null:
					AudioManager.voice_manager.speak_learning_text(speak_sample, u_audio_path, SettingsManager.preferred_accent, true)
			)
			top_u.add_child(u_btn)
		uv.add_child(top_u)
		uv.add_child(_make_label(str(unit.get("explanation_vi", "")), 13, UIDesignSystem.TEXT_MUTED))
		if not ex_strs.is_empty():
			uv.add_child(_make_label("Ví dụ ghép âm: " + " | ".join(ex_strs), 13, UIDesignSystem.SUCCESS))
		ucard.add_child(uv)
		content_vbox.add_child(ucard)


# =============================================================================
# TAB 3: VOCABULARY & PHRASES MANAGER (PRE-A1 + A1 SAMPLE)
# =============================================================================
func _render_vocab_tab() -> void:
	_clear_content()
	header_title.text = "KHO TỪ VỰNG (%d TỪ) & %d CỤM TỪ" % [
		LearningEngine.content_repo.vocab_ordered.size(),
		LearningEngine.content_repo.phrases_ordered.size()
	]

	# Level / Mode filter row
	var lvl_row := HFlowContainer.new()
	lvl_row.add_theme_constant_override("h_separation", 8)
	lvl_row.add_theme_constant_override("v_separation", 6)
	var modes := [
		{ "id": "all", "label": "Tất cả từ vựng" },
		{ "id": "Pre-A1", "label": "Pre-A1 (Cơ bản)" },
		{ "id": "A1", "label": "A1 (Mẫu mở rộng)" },
		{ "id": "phrases", "label": "Cụm từ thông dụng (%d)" % LearningEngine.content_repo.phrases_ordered.size() }
	]
	for m in modes:
		var mid := str(m["id"])
		var mb := Button.new()
		mb.text = str(m["label"])
		mb.focus_mode = Control.FOCUS_NONE
		UIDesignSystem.apply_button_variant(mb, "confirm" if _vocab_level_filter == mid else "secondary")
		mb.pressed.connect(func() -> void:
			_vocab_level_filter = mid
			_vocab_topic_filter = "all"
			_render_vocab_tab()
		)
		lvl_row.add_child(mb)
	content_vbox.add_child(lvl_row)

	if _vocab_level_filter == "phrases":
		for p in LearningEngine.vocabulary_manager.get_all_phrases():
			var pid := str(p.get("id", ""))
			var pcard := _make_card()
			var prow := HBoxContainer.new()
			prow.add_theme_constant_override("separation", 10)
			var pcol := VBoxContainer.new()
			pcol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			pcol.add_child(_make_label("[%s] %s (%s) — %s" % [
				str(p.get("cefr_level", "Pre-A1")),
				str(p.get("phrase_en", "")),
				LearningEngine.vocabulary_manager.get_ipa_for_accent(p),
				str(p.get("meaning_vi", ""))
			], 15, UIDesignSystem.TEXT_GOLD))
			pcol.add_child(_make_label("Ví dụ: %s (%s)" % [
				str(p.get("example_sentence", "")),
				str(p.get("example_translation", ""))
			], 13, UIDesignSystem.TEXT_MUTED))
			prow.add_child(pcol)

			var pl_btn := Button.new()
			pl_btn.text = "Nghe"
			pl_btn.custom_minimum_size = Vector2(70, 40)
			UIDesignSystem.apply_button_variant(pl_btn, "secondary")
			pl_btn.pressed.connect(func() -> void: LearningEngine.vocabulary_manager.play_phrase(p, false))
			prow.add_child(pl_btn)

			var pp_btn := Button.new()
			pp_btn.text = "Luyện"
			pp_btn.custom_minimum_size = Vector2(76, 40)
			UIDesignSystem.apply_button_variant(pp_btn, "confirm")
			pp_btn.pressed.connect(func() -> void: _start_single_phrase_practice(pid))
			prow.add_child(pp_btn)

			pcard.add_child(prow)
			content_vbox.add_child(pcard)
		return

	var cefr_filter := "" if _vocab_level_filter == "all" else _vocab_level_filter
	var filter_flow := HFlowContainer.new()
	filter_flow.add_theme_constant_override("h_separation", 6)
	filter_flow.add_theme_constant_override("v_separation", 6)
	var topics: Array[String] = ["all"]
	topics.append_array(LearningEngine.vocabulary_manager.get_topics(cefr_filter))
	for t in topics:
		var fb := Button.new()
		fb.text = "Tất cả" if t == "all" else t.replace("_", " ").capitalize()
		fb.focus_mode = Control.FOCUS_NONE
		UIDesignSystem.apply_button_variant(fb, "primary" if _vocab_topic_filter == t else "secondary")
		fb.pressed.connect(func() -> void:
			_vocab_topic_filter = t
			_render_vocab_tab()
		)
		filter_flow.add_child(fb)
	content_vbox.add_child(filter_flow)

	var words: Array[Dictionary] = (
		LearningEngine.vocabulary_manager.get_words_by_level(cefr_filter)
		if _vocab_topic_filter == "all"
		else LearningEngine.vocabulary_manager.get_words_by_topic(_vocab_topic_filter, cefr_filter)
	)
	for w in words:
		var wid := str(w.get("id", ""))
		var word_en := str(w.get("word", ""))
		var status := str(w.get("learning_status", "new"))
		var card := _make_card()
		var compact_card := get_viewport().get_visible_rect().size.x < 620.0
		var outer_vbox := VBoxContainer.new()
		outer_vbox.add_theme_constant_override("separation", 8)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)

		var img := TextureRect.new()
		img.custom_minimum_size = Vector2(52 if compact_card else 60, 52 if compact_card else 60)
		img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var img_path := str(w.get("image_path", ""))
		if ResourceLoader.exists(img_path):
			img.texture = load(img_path)
		row.add_child(img)

		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var syls := LearningEngine.vocabulary_manager.get_syllables(w)
		var syl_txt := ("  [" + " · ".join(PackedStringArray(syls)) + "]") if syls.size() > 1 else ""
		col.add_child(_make_label("%s (%s)%s — %s  [%s]" % [
			word_en.capitalize(),
			LearningEngine.vocabulary_manager.get_ipa_for_accent(w),
			syl_txt,
			str(w.get("meaning_vi", "")),
			status.to_upper()
		], 14 if compact_card else 15, UIDesignSystem.TEXT_GOLD))
		col.add_child(_make_label("Ví dụ: %s (%s)" % [
			str(w.get("example_sentence", "")),
			str(w.get("example_translation", ""))
		], 12 if compact_card else 13, UIDesignSystem.TEXT_MUTED))
		row.add_child(col)

		var btn_target: Container = HFlowContainer.new() if compact_card else row
		if compact_card:
			(btn_target as HFlowContainer).add_theme_constant_override("h_separation", 6)
			(btn_target as HFlowContainer).add_theme_constant_override("v_separation", 6)

		var listen_btn := Button.new()
		listen_btn.text = "Nghe"
		listen_btn.custom_minimum_size = Vector2(64, 38)
		UIDesignSystem.apply_button_variant(listen_btn, "secondary")
		listen_btn.pressed.connect(func() -> void: LearningEngine.vocabulary_manager.play_word(w, false))
		btn_target.add_child(listen_btn)

		var slow_btn := Button.new()
		slow_btn.text = "Chậm"
		slow_btn.custom_minimum_size = Vector2(64, 38)
		UIDesignSystem.apply_button_variant(slow_btn, "secondary")
		slow_btn.pressed.connect(func() -> void: LearningEngine.vocabulary_manager.play_word(w, true))
		btn_target.add_child(slow_btn)

		var ex_btn := Button.new()
		ex_btn.text = "Câu"
		ex_btn.custom_minimum_size = Vector2(58, 38)
		UIDesignSystem.apply_button_variant(ex_btn, "secondary")
		ex_btn.pressed.connect(func() -> void: LearningEngine.vocabulary_manager.play_example(w))
		btn_target.add_child(ex_btn)

		var prac_btn := Button.new()
		prac_btn.text = "Luyện"
		prac_btn.custom_minimum_size = Vector2(76, 38)
		UIDesignSystem.apply_button_variant(prac_btn, "confirm")
		prac_btn.pressed.connect(func() -> void: _start_single_word_practice(wid))
		btn_target.add_child(prac_btn)

		if compact_card:
			outer_vbox.add_child(row)
			outer_vbox.add_child(btn_target)
			card.add_child(outer_vbox)
		else:
			card.add_child(row)
		content_vbox.add_child(card)


# =============================================================================
# TAB 4: GRAMMAR & DYNAMIC SUBSTITUTION BUILDER (PRE-A1 + A1)
# =============================================================================
func _render_grammar_tab() -> void:
	_clear_content()
	header_title.text = "MẪU CÂU & NGỮ PHÁP ỨNG DỤNG (%d CẤU TRÚC)" % LearningEngine.grammar_manager.get_all_structures().size()

	for g in LearningEngine.grammar_manager.get_all_structures():
		var gid := str(g.get("id", ""))
		var is_sel := gid == _selected_grammar_id
		var card := _make_card(
			Color(0.12, 0.19, 0.34, 0.98) if is_sel else Color(0.11, 0.17, 0.30, 0.96),
			UIDesignSystem.PRIMARY if is_sel else UIDesignSystem.BORDER_DEFAULT
		)
		var gv := VBoxContainer.new()
		gv.add_theme_constant_override("separation", 6)

		var top_row := HBoxContainer.new()
		top_row.add_child(_make_label("[%s] %s" % [str(g.get("cefr_level", "Pre-A1")), str(g.get("structure", ""))], 17, UIDesignSystem.TEXT_GOLD))
		top_row.get_child(0).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var toggle_btn := Button.new()
		toggle_btn.text = "Đang xem" if is_sel else "Tập ghép câu"
		UIDesignSystem.apply_button_variant(toggle_btn, "primary" if is_sel else "secondary")
		toggle_btn.pressed.connect(func() -> void:
			_selected_grammar_id = gid
			_render_grammar_tab()
		)
		top_row.add_child(toggle_btn)
		gv.add_child(top_row)

		gv.add_child(_make_label(str(g.get("explanation_vi", "")), 14, UIDesignSystem.TEXT_LIGHT))
		for ex_var in g.get("example_sentences", []):
			if typeof(ex_var) == TYPE_DICTIONARY:
				var ex: Dictionary = ex_var
				gv.add_child(_make_label("• %s -> %s" % [str(ex.get("en", "")), str(ex.get("vi", ""))], 13, Color(0.65, 0.88, 1.0, 1.0)))

		if is_sel:
			var subs := LearningEngine.grammar_manager.generate_substitution_sentences(gid)
			if not subs.is_empty():
				gv.add_child(_make_label("Thay thế từ để tạo câu mới tự động:", 14, UIDesignSystem.SUCCESS))
				for s in subs:
					gv.add_child(_make_label("   + " + s, 14, UIDesignSystem.SUCCESS))
			for m_var in g.get("common_mistakes_vi", []):
				gv.add_child(_make_label("Lỗi hay gặp: " + str(m_var), 13, Color(1.0, 0.72, 0.55, 1.0)))

		card.add_child(gv)
		content_vbox.add_child(card)


# =============================================================================
# TAB 5: PROGRESS, 4-STATE MASTERY & A1 UNLOCK READINESS
# =============================================================================
func _render_progress_tab() -> void:
	_clear_content()
	header_title.text = "TIẾN ĐỘ HỌC TẬP, GHI NHỚ & ĐÁNH GIÁ 4 KỸ NĂNG"

	var pm := LearningEngine.progress_manager
	var four := pm.get_four_state_summary()
	var a1_gate := LearningEngine.evaluate_a1_unlock_status()

	var summary_card := _make_card(Color(0.11, 0.19, 0.34, 0.98), UIDesignSystem.PRIMARY)
	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 6)
	sv.add_child(_make_label("Phân biệt rõ 4 trạng thái học tập (không đánh đồng chỉ số):", 16, UIDesignSystem.TEXT_GOLD))
	sv.add_child(_make_label("1. Hoàn thành bài học: %d / %d bài   |   Chủ đề xong: %d" % [
		int(four.get("lessons_completed", 0)),
		LearningEngine.content_repo.lessons_ordered.size(),
		int(four.get("topics_completed", 0))
	], 14, Color(0.65, 0.88, 1.0, 1.0)))
	sv.add_child(_make_label("2. Trả lời đúng lần đầu: %d / %d lượt (Độ chính xác: %.1f%%)" % [
		int(four.get("correct_answers", 0)),
		int(four.get("total_attempts", 0)),
		float(four.get("overall_accuracy_pct", 0.0))
	], 14, UIDesignSystem.TEXT_LIGHT))
	sv.add_child(_make_label("3. Kiến thức đã ghi nhớ (Practicing/Reviewing): %d mục   |   4. Thành thạo (Mastered >=2 kỹ năng): %d mục" % [
		int(four.get("remembered_items", 0)),
		int(four.get("mastered_items", 0))
	], 14, UIDesignSystem.SUCCESS))
	sv.add_child(_make_label("• Learning Score: %d điểm   |   Game Score: %d điểm (EXP: %d, Gold: %d)" % [
		pm.total_learning_score, pm.total_game_score, GameStateManager.exp, GameStateManager.gold
	], 13, UIDesignSystem.TEXT_MUTED))
	sv.add_child(_make_label("Lưu ý: Pre-A1 / A1 là mức tham chiếu độ khó chương trình trong game, không phải chứng chỉ CEFR chính thức.", 12, Color(1.0, 0.82, 0.45, 1.0)))
	summary_card.add_child(sv)
	content_vbox.add_child(summary_card)

	var unlock_card := _make_card(Color(0.10, 0.18, 0.28, 0.96), UIDesignSystem.SUCCESS if bool(a1_gate.get("unlocked", false)) else UIDesignSystem.TEXT_GOLD)
	var uv := VBoxContainer.new()
	uv.add_theme_constant_override("separation", 4)
	uv.add_child(_make_label("Điều kiện mở khóa chính thức cấp độ A1: %s" % ("ĐÃ ĐẠT" if bool(a1_gate.get("unlocked", false)) else "ĐANG RÈN LUYỆN"), 15, UIDesignSystem.TEXT_GOLD))
	uv.add_child(_make_label("• Bài Pre-A1 hoàn thành: %d / %d   • Từ/kiến thức ghi nhớ: %d / %d" % [
		int(a1_gate.get("pre_a1_lessons_done", 0)), int(a1_gate.get("pre_a1_lessons_required", 6)),
		int(a1_gate.get("remembered_items", 0)), int(a1_gate.get("remembered_required", 15))
	], 13, UIDesignSystem.TEXT_LIGHT))
	uv.add_child(_make_label("• Độ chính xác tổng hợp: %.1f%% / %.0f%%   • Quest Cổng Bí Ẩn (Quest 03): %s" % [
		float(a1_gate.get("overall_accuracy_pct", 0.0)), float(a1_gate.get("accuracy_required", 60.0)),
		"Đã hoàn thành" if bool(a1_gate.get("quests_completed", false)) else "Chưa hoàn thành"
	], 13, UIDesignSystem.TEXT_LIGHT))
	unlock_card.add_child(uv)
	content_vbox.add_child(unlock_card)

	var skill_card := _make_card()
	var skv := VBoxContainer.new()
	skv.add_theme_constant_override("separation", 6)
	skv.add_child(_make_label("Thống kê 4 kỹ năng (Listening, Speaking, Reading, Writing):", 16, UIDesignSystem.TEXT_GOLD))
	for sk in ["listening", "speaking", "reading", "writing"]:
		var st: Dictionary = pm.skill_stats.get(sk, {})
		var att := int(st.get("attempts", 0))
		var cor := int(st.get("correct", 0))
		var acc := float(st.get("accuracy_pct", 0.0))
		skv.add_child(_make_label("• %s: %d lượt | Đúng lần đầu: %d | Độ chính xác: %.1f%%" % [
			sk.capitalize(), att, cor, acc
		], 14))
	skill_card.add_child(skv)
	content_vbox.add_child(skill_card)

	var missed := pm.get_frequently_missed_items()
	var miss_card := _make_card()
	var mv := VBoxContainer.new()
	mv.add_theme_constant_override("separation", 4)
	mv.add_child(_make_label("Từ vựng cần luyện tập thêm (Adaptive Review):", 15, Color(1.0, 0.78, 0.45, 1.0)))
	if missed.is_empty():
		mv.add_child(_make_label("Chưa có từ nào trả lời sai gần đây!", 13, UIDesignSystem.TEXT_MUTED))
	else:
		for m in missed.slice(0, 6):
			mv.add_child(_make_label("• %s — Sai %d lần | Mastery %.1f%% (%s)" % [
				str(m.get("item_id", "")), int(m.get("wrong_count", 0)), float(m.get("mastery_score", 0.0)), str(m.get("status", ""))
			], 13))
	miss_card.add_child(mv)
	content_vbox.add_child(miss_card)


func _start_phonics_quiz_runner() -> void:
	var qs := LearningEngine.get_phonics_quiz_batch()
	if qs.is_empty():
		return
	_in_runner = true
	_runner_is_review = true
	_runner_title = "Thực hành Phonics & Ghép âm"
	_runner_questions = qs
	_runner_index = 0
	_reset_question_state()
	_update_tab_styles()
	_render_runner_question()


func _start_single_phrase_practice(phrase_id: String) -> void:
	var q := LearningEngine.question_manager.build_reusable_phrase_question(phrase_id)
	if q.is_empty():
		return
	_in_runner = true
	_runner_is_review = true
	_runner_title = "Luyện tập Cụm từ thông dụng"
	_runner_questions = [q]
	_runner_index = 0
	_reset_question_state()
	_update_tab_styles()
	_render_runner_question()


# =============================================================================
# INTERACTIVE LESSON & REVIEW RUNNER
# =============================================================================
func start_lesson_runner(lesson_id: String) -> void:
	var lesson := LearningEngine.path_manager.get_lesson(lesson_id)
	var qs := LearningEngine.start_lesson(lesson_id)
	if qs.is_empty():
		_switch_tab("lessons")
		return
	_in_runner = true
	_runner_is_review = false
	_runner_title = str(lesson.get("title_vi", lesson_id))
	_runner_questions = qs
	_runner_index = 0
	_reset_question_state()
	_update_tab_styles()
	_render_runner_question()


func _start_review_runner() -> void:
	var qs := LearningEngine.get_review_question_batch(6)
	if qs.is_empty():
		return
	_in_runner = true
	_runner_is_review = true
	_runner_title = "Ôn tập thông minh (Spaced Repetition)"
	_runner_questions = qs
	_runner_index = 0
	_reset_question_state()
	_update_tab_styles()
	_render_runner_question()


func _start_single_word_practice(word_id: String) -> void:
	var qs: Array[Dictionary] = []
	for sk in ["reading", "writing", "listening"]:
		var q := LearningEngine.question_manager.build_reusable_vocab_question(word_id, sk)
		if not q.is_empty():
			qs.append(q)
	if qs.is_empty():
		return
	_in_runner = true
	_runner_is_review = true
	_runner_title = "Luyện tập từ vựng đa kỹ năng"
	_runner_questions = qs
	_runner_index = 0
	_reset_question_state()
	_update_tab_styles()
	_render_runner_question()


func _reset_question_state() -> void:
	_runner_attempt_count = 0
	_runner_hint_used = false
	_runner_question_start_ms = Time.get_ticks_msec()
	_runner_assembled_tokens.clear()
	_runner_can_proceed = false
	_runner_text_input = null


func _render_runner_question(feedback_override: Dictionary = {}) -> void:
	_clear_content()
	if _runner_index >= _runner_questions.size():
		_render_runner_complete()
		return

	var q: Dictionary = _runner_questions[_runner_index]
	var skill := str(q.get("skill", "reading"))
	var atype := str(q.get("activity_type", ""))
	header_title.text = "%s (%d/%d)" % [_runner_title, _runner_index + 1, _runner_questions.size()]

	# Top Runner Controls
	var nav_row := HBoxContainer.new()
	nav_row.add_theme_constant_override("separation", 8)
	var back_btn := Button.new()
	back_btn.text = "< Thoát bài"
	UIDesignSystem.apply_button_variant(back_btn, "secondary")
	back_btn.pressed.connect(func() -> void: _switch_tab("lessons"))
	nav_row.add_child(back_btn)

	nav_row.add_child(_make_label("Kỹ năng: %s" % skill.to_upper(), 14, UIDesignSystem.TEXT_GOLD))
	nav_row.get_child(1).size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var hint_btn := Button.new()
	hint_btn.text = "Gợi ý"
	UIDesignSystem.apply_button_variant(hint_btn, "reward")
	hint_btn.pressed.connect(func() -> void:
		_runner_hint_used = true
		_render_runner_question({ "hint_banner": _build_hint_text(q) })
	)
	nav_row.add_child(hint_btn)
	content_vbox.add_child(nav_row)

	# Prompt Card
	var pcard := _make_card(Color(0.11, 0.18, 0.33, 0.98), UIDesignSystem.PRIMARY)
	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 6 if skill == "speaking" else 8)
	pv.add_child(_make_label(str(q.get("prompt_vi", "")), 16 if skill == "speaking" else 18, UIDesignSystem.TEXT_LIGHT))

	var img_path := str(q.get("image_path", ""))
	if skill == "speaking":
		var sp_row := HBoxContainer.new()
		sp_row.add_theme_constant_override("separation", 14)
		if not img_path.is_empty() and ResourceLoader.exists(img_path):
			var pic := TextureRect.new()
			pic.custom_minimum_size = Vector2(72, 72)
			pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			pic.texture = load(img_path)
			sp_row.add_child(pic)
		var sp_txt := VBoxContainer.new()
		sp_txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sp_txt.alignment = BoxContainer.ALIGNMENT_CENTER
		sp_txt.add_theme_constant_override("separation", 3)
		if q.has("target_text_en") and not str(q.get("target_text_en", "")).is_empty():
			sp_txt.add_child(_make_label(str(q.get("target_text_en", "")), 22, UIDesignSystem.TEXT_GOLD))
		if q.has("ipa") and not str(q.get("ipa", "")).is_empty():
			sp_txt.add_child(_make_label("Phát âm IPA: " + str(q.get("ipa", "")), 14, Color(0.60, 0.88, 1.0, 1.0)))
		var mouth_hint := str(q.get("mouth_hint_vi", ""))
		if not mouth_hint.is_empty():
			sp_txt.add_child(_make_label("Khẩu hình: " + mouth_hint, 13, Color(0.65, 0.94, 0.72, 1.0)))
		sp_row.add_child(sp_txt)
		pv.add_child(sp_row)
	else:
		if not img_path.is_empty() and ResourceLoader.exists(img_path) and not atype.contains("choose_image"):
			var pic := TextureRect.new()
			pic.custom_minimum_size = Vector2(96, 96)
			pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			pic.texture = load(img_path)
			pv.add_child(pic)

		if q.has("text_en") and not str(q.get("text_en", "")).is_empty():
			pv.add_child(_make_label(str(q.get("text_en", "")), 22, UIDesignSystem.TEXT_GOLD))
		if q.has("pattern") and not str(q.get("pattern", "")).is_empty():
			pv.add_child(_make_label(str(q.get("pattern", "")), 24, UIDesignSystem.TEXT_GOLD))
		if q.has("sentence_template") and not str(q.get("sentence_template", "")).is_empty():
			pv.add_child(_make_label(str(q.get("sentence_template", "")), 20, UIDesignSystem.TEXT_GOLD))
		if q.has("target_text_en") and not str(q.get("target_text_en", "")).is_empty():
			pv.add_child(_make_label(str(q.get("target_text_en", "")), 22, UIDesignSystem.TEXT_GOLD))
		if q.has("ipa") and not str(q.get("ipa", "")).is_empty():
			pv.add_child(_make_label("Phát âm IPA: " + str(q.get("ipa", "")), 14, Color(0.60, 0.88, 1.0, 1.0)))

	# Audio Playback Row for Listening (Speaking already provides Model + Slow buttons inside SpeakingPracticePanel)
	if skill == "listening":
		var audio_bar := HBoxContainer.new()
		audio_bar.add_theme_constant_override("separation", 8)
		var play_btn := Button.new()
		play_btn.text = "Nghe âm thanh mẫu"
		play_btn.custom_minimum_size = Vector2(175, 40)
		play_btn.focus_mode = Control.FOCUS_NONE
		UIDesignSystem.apply_button_variant(play_btn, "primary")
		play_btn.pressed.connect(func() -> void:
			var tts_txt := str(q.get("transcript_en", q.get("spoken_text_en", q.get("target_text_en", ""))))
			if AudioManager.voice_manager != null:
				AudioManager.voice_manager.speak_learning_text(tts_txt, str(q.get("audio_path", "")), SettingsManager.preferred_accent, false)
		)
		audio_bar.add_child(play_btn)

		var slow_btn := Button.new()
		slow_btn.text = "Nghe chậm"
		slow_btn.custom_minimum_size = Vector2(115, 40)
		slow_btn.focus_mode = Control.FOCUS_NONE
		UIDesignSystem.apply_button_variant(slow_btn, "secondary")
		slow_btn.pressed.connect(func() -> void:
			var tts_txt := str(q.get("transcript_en", q.get("spoken_text_en", q.get("target_text_en", ""))))
			if AudioManager.voice_manager != null:
				AudioManager.voice_manager.speak_learning_text(tts_txt, str(q.get("audio_path", "")), SettingsManager.preferred_accent, true)
		)
		audio_bar.add_child(slow_btn)
		pv.add_child(audio_bar)
		var tts_ok := AudioManager.tts_manager != null and AudioManager.tts_manager.is_available()
		var audio_note := "Hỗ trợ nghe chuẩn (%s) qua giọng đọc hệ thống + đọc chữ/IPA." % SettingsManager.preferred_accent if tts_ok else "Chưa có file âm thanh thu sẵn (asset đang chờ bổ sung)."
		pv.add_child(_make_label(audio_note, 12, Color(1.0, 0.82, 0.45, 1.0)))

	pcard.add_child(pv)
	content_vbox.add_child(pcard)

	if feedback_override.has("hint_banner"):
		var hcard := _make_card(Color(0.20, 0.18, 0.08, 0.96), UIDesignSystem.TEXT_GOLD)
		hcard.add_child(_make_label("Gợi ý từ Buddy: " + str(feedback_override["hint_banner"]), 14, UIDesignSystem.TEXT_GOLD))
		content_vbox.add_child(hcard)

	# Activity Input Area by Skill / Type
	if not _runner_can_proceed:
		_build_activity_input_ui(q, skill, atype)

	# Assessment Feedback Panel
	if feedback_override.has("is_correct"):
		var is_ok := bool(feedback_override.get("is_correct", false))
		var fcard := _make_card(
			Color(0.08, 0.24, 0.16, 0.98) if is_ok else Color(0.26, 0.13, 0.13, 0.98),
			UIDesignSystem.SUCCESS if is_ok else Color(1.0, 0.55, 0.35, 1.0)
		)
		var fv := VBoxContainer.new()
		fv.add_theme_constant_override("separation", 6)
		fv.add_child(_make_label(str(feedback_override.get("headline_vi", "")), 16, UIDesignSystem.SUCCESS if is_ok else Color(1.0, 0.78, 0.50, 1.0)))
		fv.add_child(_make_label("Đáp án đúng: " + str(feedback_override.get("correct_answer", "")), 15, UIDesignSystem.TEXT_LIGHT))
		fv.add_child(_make_label("Giải thích: " + str(feedback_override.get("explanation_vi", "")), 14, UIDesignSystem.TEXT_MUTED))

		if is_ok:
			var next_btn := Button.new()
			next_btn.text = "Hoàn thành bài!" if _runner_index + 1 >= _runner_questions.size() else "Câu tiếp theo >"
			next_btn.custom_minimum_size = Vector2(180, 44)
			UIDesignSystem.apply_button_variant(next_btn, "confirm")
			next_btn.pressed.connect(func() -> void:
				_runner_index += 1
				_reset_question_state()
				_render_runner_question()
			)
			fv.add_child(next_btn)
		else:
			fv.add_child(_make_label("Hãy xem đáp án ở trên và chọn lại để ghi nhớ nhé!", 13, Color(1.0, 0.85, 0.55, 1.0)))

		fcard.add_child(fv)
		content_vbox.add_child(fcard)


func _build_activity_input_ui(q: Dictionary, skill: String, atype: String) -> void:
	if skill == "speaking":
		var cap := LearningEngine.speaking_manager.get_capability_report()
		var scard := _make_card(Color(0.95, 0.97, 1.0, 0.98), UIDesignSystem.BORDER_DEFAULT)
		var sv := VBoxContainer.new()
		sv.add_theme_constant_override("separation", 5)
		sv.add_child(_make_label(str(cap.get("status_vi", "")), 12, Color(0.55, 0.34, 0.08, 1.0)))
		var sp_panel := SpeakingPracticePanel.new()
		sp_panel.setup_item(q, true)
		sp_panel.practice_completed.connect(func(choice: String, _extra: Dictionary) -> void:
			_submit_answer(q, choice)
		)
		sv.add_child(sp_panel)
		scard.add_child(sv)
		content_vbox.add_child(scard)
		return

	if atype in ["listen_arrange_sentence", "arrange_words_sentence", "assemble_letters_word"]:
		var is_letters := (atype == "assemble_letters_word")
		var pool_arr: Array = q.get("tiles", q.get("tokens", [])).duplicate()
		if not is_letters and atype != "arrange_words_sentence":
			pool_arr.shuffle()
		elif atype == "listen_arrange_sentence":
			pool_arr.shuffle()

		var built_lbl := _make_label("Đang ghép: " + ("".join(PackedStringArray(_runner_assembled_tokens)) if is_letters else " ".join(PackedStringArray(_runner_assembled_tokens))), 18, UIDesignSystem.TEXT_GOLD)
		content_vbox.add_child(built_lbl)

		var tiles_row := HFlowContainer.new()
		tiles_row.add_theme_constant_override("h_separation", 8)
		tiles_row.add_theme_constant_override("v_separation", 8)
		for tk_var in pool_arr:
			var tk := str(tk_var)
			var tb := Button.new()
			tb.text = tk
			tb.custom_minimum_size = Vector2(56, 44)
			UIDesignSystem.apply_button_variant(tb, "secondary")
			tb.pressed.connect(func() -> void:
				_runner_assembled_tokens.append(tk)
				_render_runner_question()
			)
			tiles_row.add_child(tb)
		content_vbox.add_child(tiles_row)

		var act_row := HBoxContainer.new()
		act_row.add_theme_constant_override("separation", 10)
		var clear_btn := Button.new()
		clear_btn.text = "Xóa ghép lại"
		UIDesignSystem.apply_button_variant(clear_btn, "secondary")
		clear_btn.pressed.connect(func() -> void:
			_runner_assembled_tokens.clear()
			_render_runner_question()
		)
		var check_btn := Button.new()
		check_btn.text = "Kiểm tra"
		UIDesignSystem.apply_button_variant(check_btn, "confirm")
		check_btn.disabled = _runner_assembled_tokens.is_empty()
		check_btn.pressed.connect(func() -> void:
			var joined := "".join(PackedStringArray(_runner_assembled_tokens)) if is_letters else " ".join(PackedStringArray(_runner_assembled_tokens))
			_submit_answer(q, joined)
		)
		act_row.add_child(clear_btn)
		act_row.add_child(check_btn)
		content_vbox.add_child(act_row)
		return

	if atype == "type_simple_sentence":
		_runner_text_input = LineEdit.new()
		_runner_text_input.placeholder_text = "Nhập câu (ví dụ: I like milk.)"
		_runner_text_input.custom_minimum_size = Vector2(0, 44)
		content_vbox.add_child(_runner_text_input)
		var chips_row := HFlowContainer.new()
		chips_row.add_theme_constant_override("h_separation", 8)
		chips_row.add_theme_constant_override("v_separation", 8)
		for ch_var in q.get("starter_chips", []):
			var ch := str(ch_var)
			var cb := Button.new()
			cb.text = "+ " + ch
			UIDesignSystem.apply_button_variant(cb, "secondary")
			cb.pressed.connect(func() -> void:
				if _runner_text_input != null:
					var cur := _runner_text_input.text.strip_edges()
					_runner_text_input.text = ch if cur.is_empty() else (cur + " " + ch)
			)
			chips_row.add_child(cb)
		content_vbox.add_child(chips_row)
		var submit_btn := Button.new()
		submit_btn.text = "Nộp câu"
		submit_btn.custom_minimum_size = Vector2(140, 44)
		UIDesignSystem.apply_button_variant(submit_btn, "confirm")
		submit_btn.pressed.connect(func() -> void:
			if _runner_text_input != null:
				_submit_answer(q, _runner_text_input.text)
		)
		content_vbox.add_child(submit_btn)
		return

	if atype == "fill_missing_letter" or atype == "fill_word_in_sentence":
		var list_key := "letter_choices" if atype == "fill_missing_letter" else "word_choices"
		var row := HFlowContainer.new()
		row.add_theme_constant_override("h_separation", 10)
		row.add_theme_constant_override("v_separation", 8)
		for ch_var in q.get(list_key, []):
			var val := str(ch_var)
			var btn := Button.new()
			btn.text = val
			btn.custom_minimum_size = Vector2(88, 48)
			UIDesignSystem.apply_button_variant(btn, "secondary")
			btn.pressed.connect(func() -> void: _submit_answer(q, val))
			row.add_child(btn)
		content_vbox.add_child(row)
		return

	# Standard Multiple-Choice Options (with image support if word_id present on option)
	var opts_arr: Array = q.get("options", [])
	var opts_row := GridContainer.new()
	opts_row.columns = 2 if (get_viewport().get_visible_rect().size.x < 640.0 and opts_arr.size() >= 2) else maxi(1, opts_arr.size())
	opts_row.add_theme_constant_override("h_separation", 10)
	opts_row.add_theme_constant_override("v_separation", 10)
	for opt_var in opts_arr:
		if typeof(opt_var) != TYPE_DICTIONARY:
			continue
		var opt: Dictionary = opt_var
		var oid := str(opt.get("id", ""))
		var label_txt := str(opt.get("label_vi", opt.get("label_en", oid)))
		var obtn := Button.new()
		obtn.text = label_txt
		obtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		obtn.custom_minimum_size = Vector2(120, 74)
		var opt_wid := str(opt.get("word_id", ""))
		if not opt_wid.is_empty():
			var w := LearningEngine.vocabulary_manager.get_word(opt_wid)
			var w_img := str(w.get("image_path", ""))
			if not w_img.is_empty() and ResourceLoader.exists(w_img):
				obtn.icon = load(w_img)
				obtn.expand_icon = true
		UIDesignSystem.apply_button_variant(obtn, "secondary")
		obtn.pressed.connect(func() -> void: _submit_answer(q, oid))
		opts_row.add_child(obtn)
	content_vbox.add_child(opts_row)


func _submit_answer(q: Dictionary, selected_answer: String) -> void:
	_runner_attempt_count += 1
	var elapsed := Time.get_ticks_msec() - _runner_question_start_ms
	var feedback := LearningEngine.submit_question_answer(
		q,
		selected_answer,
		elapsed,
		_runner_attempt_count,
		_runner_hint_used
	)
	_runner_can_proceed = bool(feedback.get("can_proceed", false))
	_render_runner_question(feedback)


func _render_runner_complete() -> void:
	var summary := {}
	if not _runner_is_review:
		summary = LearningEngine.complete_active_lesson()

	var card := _make_card(Color(0.08, 0.24, 0.16, 0.98), UIDesignSystem.SUCCESS)
	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 10)
	cv.add_child(_make_label("HOÀN THÀNH BÀI HỌC!", 22, UIDesignSystem.SUCCESS))
	cv.add_child(_make_label("Bài: " + _runner_title, 16, UIDesignSystem.TEXT_GOLD))
	if not summary.is_empty():
		var exp_g := int(summary.get("exp_granted", 0))
		var gold_g := int(summary.get("gold_granted", 0))
		if exp_g > 0 or gold_g > 0:
			cv.add_child(_make_label("Phần thưởng hoàn thành lần đầu: +%d EXP | +%d Gold" % [exp_g, gold_g], 15, UIDesignSystem.TEXT_GOLD))
		else:
			cv.add_child(_make_label("Bé đã ôn lại bài học này thành công! Tiến trình ghi nhớ đã được cập nhật.", 14, UIDesignSystem.TEXT_LIGHT))
	else:
		cv.add_child(_make_label("Phiên ôn tập đã hoàn tất và cập nhật lịch Spaced Repetition!", 14, UIDesignSystem.TEXT_LIGHT))

	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 10)
	var list_btn := Button.new()
	list_btn.text = "Về danh sách bài"
	UIDesignSystem.apply_button_variant(list_btn, "secondary")
	list_btn.pressed.connect(func() -> void: _switch_tab("lessons"))
	var world_btn := Button.new()
	world_btn.text = "Quay lại thế giới 3D"
	UIDesignSystem.apply_button_variant(world_btn, "confirm")
	world_btn.pressed.connect(close_modal)
	btn_row.add_child(list_btn)
	btn_row.add_child(world_btn)
	cv.add_child(btn_row)
	card.add_child(cv)
	content_vbox.add_child(card)


func _build_hint_text(q: Dictionary) -> String:
	var wid := str(q.get("word_id", ""))
	if not wid.is_empty():
		var w := LearningEngine.vocabulary_manager.get_word(wid)
		if not w.is_empty():
			return "Từ này nghĩa là '%s', phát âm %s." % [str(w.get("meaning_vi", "")), LearningEngine.vocabulary_manager.get_ipa_for_accent(w)]
	return str(q.get("explanation_vi", "Hãy đọc kỹ câu hỏi và thử lại nhé!"))
