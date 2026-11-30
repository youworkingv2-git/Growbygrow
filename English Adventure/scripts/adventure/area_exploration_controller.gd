extends Node3D
## Orchestrates the active 3D Alphabet Island Area Exploration scene:
## instantiates the specific 3D area layout, configures lighting/quality via WorldEnvironment3DController,
## spawns 3D Player + Buddy + NPCs + Interactables + Portals,
## and wires InteractionManager, DialogueManager (with choices & actions), QuestManager, and HUD.

const PLAYER_SCENE := preload("res://scenes/characters/player/player.tscn")
const BUDDY_SCENE := preload("res://scenes/characters/buddy/buddy.tscn")
const NPC_SCENE := preload("res://scenes/characters/npcs/npc.tscn")
const INTERACTABLE_SCENE := preload("res://scenes/interactions/interactable_object.tscn")

var _area_id: String = "welcome_village"
var _area_data: Dictionary = {}
var _player: PlayerController = null
var _buddy: BuddyController = null
var _pending_quest_offer_id: String = ""
var _pending_learning_lesson_id: String = ""
var _pending_minigame_id: String = ""
var _pending_minigame_ctx: Dictionary = {}
var _pending_claim_quest_id: String = ""
var _autosave_timer: float = 0.0

@onready var world_env: WorldEnvironment = $World3DLayer/World3DViewport/SubViewport/WorldEnvironment
@onready var sun_light: DirectionalLight3D = $World3DLayer/World3DViewport/SubViewport/DirectionalLight3D
@onready var env_controller: WorldEnvironment3DController = $World3DLayer/World3DViewport/SubViewport/Env3DController
@onready var area_container: Node3D = $World3DLayer/World3DViewport/SubViewport/AreaContainer
@onready var entities_3d: Node3D = $World3DLayer/World3DViewport/SubViewport/Entities3D
@onready var interaction_manager: InteractionManager = $InteractionManager
@onready var dialogue_manager: DialogueManager = $DialogueManager
@onready var hud: CanvasLayer = $AdventureHUD


func _ready() -> void:
	_area_id = GameStateManager.current_area_id
	if not GameStateManager.is_area_unlocked(_area_id):
		_area_id = "welcome_village"
		GameStateManager.current_area_id = _area_id

	_area_data = DataRepository.get_area(_area_id)
	hud.set_area_header(_area_data)

	env_controller.setup_for_area(_area_id, world_env, sun_light)
	_load_area_environment()
	_spawn_player_and_buddy()
	_spawn_npcs()
	_spawn_objects()
	_spawn_portals()
	_connect_systems()

	EventBus.area_entered.emit(_area_id)
	_play_buddy_area_greeting()
	_check_auto_quest_offer_on_area_enter()
	_apply_web_bisect_if_requested()
	call_deferred("_log_render_diag")


func _get_web_bisect_mode() -> String:
	if not OS.has_feature("web"):
		return ""
	var search_str := str(JavaScriptBridge.eval("window.location.search || ''"))
	var idx := search_str.find("bisect=")
	if idx < 0:
		return ""
	var sub := search_str.substr(idx + 7)
	var amp := sub.find("&")
	return sub.substr(0, amp) if amp >= 0 else sub


func _apply_web_bisect_if_requested() -> void:
	var mode := _get_web_bisect_mode()
	if mode.is_empty():
		return
	var sv := get_node_or_null("World3DLayer/World3DViewport/SubViewport") as SubViewport
	if sv == null:
		return
	AppLogger.info("AreaExploration", "WEB_BISECT_MODE=" + mode)
	match mode:
		"no_grass":
			var gf := sv.find_child("MeadowGrassField", true, false)
			if gf != null:
				gf.queue_free()
		"no_particles":
			var st: Array[Node] = [sv]
			while not st.is_empty():
				var n: Node = st.pop_back() as Node
				for c in n.get_children():
					st.append(c)
				if n is CPUParticles3D:
					n.queue_free()
		"no_labels":
			var st2: Array[Node] = [sv]
			while not st2.is_empty():
				var n2: Node = st2.pop_back() as Node
				for c in n2.get_children():
					st2.append(c)
				if n2 is Sprite3D or n2 is Label3D:
					n2.queue_free()
		"no_fountain":
			var ft := sv.find_child("VillageFountain3D", true, false)
			if ft != null:
				ft.queue_free()
		"no_welcome":
			for c in area_container.get_children():
				c.queue_free()
			var mi := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(24.0, 0.5, 24.0)
			mi.mesh = bm
			mi.position = Vector3(0, -0.25, 0)
			area_container.add_child(mi)
		"simple_env":
			if world_env != null:
				var e := Environment.new()
				e.background_mode = Environment.BG_SKY
				var s := Sky.new()
				s.sky_material = ProceduralSkyMaterial.new()
				e.sky = s
				world_env.environment = e
			if sun_light != null:
				sun_light.shadow_enabled = false
				sun_light.directional_shadow_blend_splits = false
		"simple_cam":
			var cam := Camera3D.new()
			cam.fov = 48.0
			cam.position = Vector3(0.0, 3.3, 11.2)
			sv.add_child(cam)
			cam.look_at(Vector3(0.0, 1.0, 0.0), Vector3.UP)
			cam.current = true
		"no_canvaslayer":
			var layer_node := get_node_or_null("World3DLayer")
			var svc := get_node_or_null("World3DLayer/World3DViewport") as SubViewportContainer
			if svc != null and layer_node != null:
				layer_node.remove_child(svc)
				add_child(svc)
		"wv_no_lamps", "wv_no_trees", "wv_no_buildings", "wv_no_decor", "wv_no_mountains", "wv_no_roads", "wv_no_ground", "wv_only_ground":
			var wv := area_container.get_child(0) if area_container.get_child_count() > 0 else null
			if wv != null:
				var to_drop: Array[Node] = []
				for ch in wv.get_children():
					var cn := str(ch.name)
					var drop := false
					match mode:
						"wv_no_lamps":
							drop = cn.begins_with("Lamppost") or cn.contains("Lamp")
						"wv_no_trees":
							drop = cn.begins_with("StylizedTree") or cn == "DistantForestRing"
						"wv_no_buildings":
							drop = cn.begins_with("Cottage3D") or cn.begins_with("AcademyLectern") or cn.begins_with("SupplyCrates") or cn.begins_with("StoneWell") or cn.begins_with("NoticeBoard") or cn.begins_with("WoodenCart") or cn.begins_with("RoundWatchtower") or cn.begins_with("GatewayArch") or cn.begins_with("WoodenBench") or cn.begins_with("Haystack")
						"wv_no_decor":
							drop = cn == "VillageDecor" or cn == "AmbientLife3D" or cn.begins_with("Rock3D") or cn.begins_with("RockAccent")
						"wv_no_mountains":
							drop = cn.begins_with("Hill_") or cn.begins_with("Mountain") or cn == "SkyClouds3D"
						"wv_no_roads":
							drop = cn == "VillageTrails" or cn == "VillageLawn" or cn.begins_with("Plaza") or cn == "TerrainRelief"
						"wv_no_ground":
							drop = cn == "GroundMesh" or cn == "GroundCollider"
						"wv_only_ground":
							drop = (cn != "GroundMesh" and cn != "GroundCollider")
					if drop:
						to_drop.append(ch)
				for d in to_drop:
					wv.remove_child(d)
					d.queue_free()
		"bare_min":
			for c in area_container.get_children():
				c.queue_free()
			var mi2 := MeshInstance3D.new()
			var bm2 := BoxMesh.new()
			bm2.size = Vector3(4.0, 2.0, 4.0)
			mi2.mesh = bm2
			area_container.add_child(mi2)
			var cam2 := Camera3D.new()
			cam2.position = Vector3(0.0, 3.3, 11.2)
			sv.add_child(cam2)
			cam2.look_at(Vector3.ZERO, Vector3.UP)
			cam2.current = true


func _log_render_diag() -> void:
	await get_tree().create_timer(0.5).timeout
	if not is_inside_tree():
		return
	var sv := get_node_or_null("World3DLayer/World3DViewport/SubViewport") as SubViewport
	var cam := sv.get_camera_3d() if sv != null else null
	var sv_obj := sv.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_OBJECTS_IN_FRAME) if sv != null else -1
	var sv_dc := sv.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME) if sv != null else -1
	var obj_cnt := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME)
	var draw_cnt := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	var nan_aabb := 0
	var inf_xf := 0
	var total_vi := 0
	if sv != null:
		var stack: Array[Node] = [sv]
		while not stack.is_empty():
			var n: Node = stack.pop_back() as Node
			for c in n.get_children():
				stack.append(c)
			if n is VisualInstance3D:
				total_vi += 1
				var vi := n as VisualInstance3D
				var ab := vi.get_aabb()
				if is_nan(ab.position.x) or is_nan(ab.position.y) or is_nan(ab.position.z) or is_nan(ab.size.x) or is_nan(ab.size.y) or is_nan(ab.size.z):
					nan_aabb += 1
				if not vi.global_transform.is_finite():
					inf_xf += 1
	AppLogger.info(
		"AreaExploration",
		"diag sv=%s cam=%s cur=%s pos=%s sv_obj=%d sv_dc=%d rs_obj=%d rs_dc=%d vi=%d nan_ab=%d inf_xf=%d" % [
			str(sv.size) if sv != null else "null",
			str(cam.name) if cam != null else "null",
			str(cam.current) if cam != null else "false",
			str(cam.global_position) if cam != null else "none",
			sv_obj,
			sv_dc,
			obj_cnt,
			draw_cnt,
			total_vi,
			nan_aabb,
			inf_xf
		]
	)


func _check_auto_quest_offer_on_area_enter() -> void:
	for q in DataRepository.quests_ordered:
		var qid := str(q.get("id", ""))
		if str(q.get("area_id", "")) == _area_id and QuestManager.get_detailed_quest_status(qid) == "available":
			var giver_id := str(q.get("giver_npc_id", ""))
			var giver_cfg: Dictionary = DataRepository.npcs_by_id.get(giver_id, {})
			if str(giver_cfg.get("area_id", "")) != _area_id:
				hud.show_quest_intro(qid)
				break


func _load_area_environment() -> void:
	for c in area_container.get_children():
		c.queue_free()
	var scene_path := str(_area_data.get("scene_path", "res://scenes/world/areas/welcome_village.tscn"))
	if ResourceLoader.exists(scene_path):
		var packed := load(scene_path) as PackedScene
		if packed != null:
			area_container.add_child(packed.instantiate())


func _spawn_player_and_buddy() -> void:
	var def_spawn_dict: Dictionary = _area_data.get("default_spawn", { "x": 640, "y": 500 })
	var fallback_2d := Vector2(float(def_spawn_dict.get("x", 640)), float(def_spawn_dict.get("y", 500)))
	var spawn_2d := GameStateManager.get_saved_position(_area_id, fallback_2d)

	_player = PLAYER_SCENE.instantiate() as PlayerController
	_player.position = Coord3D.to_3d(spawn_2d, 0.05)
	_player.set_world_bounds(Coord3D.WORLD_HALF_X, Coord3D.WORLD_HALF_Z)
	entities_3d.add_child(_player)

	_buddy = BUDDY_SCENE.instantiate() as BuddyController
	entities_3d.add_child(_buddy)
	_buddy.attach_to_player(_player)

	var detector := _player.get_node("InteractionDetector") as Area3D
	interaction_manager.bind_detector(_player, detector)


func _spawn_npcs() -> void:
	var npcs := DataRepository.get_npcs_for_area(_area_id)
	var snapshot := GameStateManager.to_state_dict()
	for npc_cfg in npcs:
		var cond: Dictionary = npc_cfg.get("appear_condition", {})
		if not UnlockEvaluator.is_condition_met(cond, snapshot):
			continue
		var npc := NPC_SCENE.instantiate() as NpcController
		var sp: Dictionary = npc_cfg.get("spawn_pos", { "x": 500, "y": 350 })
		var pos_2d := Vector2(float(sp.get("x", 500)), float(sp.get("y", 350)))
		npc.position = Coord3D.to_3d(pos_2d, 0.0)
		npc.setup(npc_cfg)
		entities_3d.add_child(npc)


func _spawn_objects() -> void:
	var objects := DataRepository.get_objects_for_area(_area_id)
	var pos_map := _get_object_positions_from_area_scene()
	for obj_cfg in objects:
		var oid := str(obj_cfg.get("id", ""))
		var obj := INTERACTABLE_SCENE.instantiate() as InteractableObject
		var fallback_3d := Coord3D.to_3d(Vector2(640, 420), 0.0)
		var pos_val: Variant = pos_map.get(oid, fallback_3d)
		if pos_val is Vector3:
			obj.position = pos_val
		elif pos_val is Vector2:
			obj.position = Coord3D.to_3d(pos_val, 0.0)
		else:
			obj.position = fallback_3d
		obj.setup_from_data(obj_cfg)
		entities_3d.add_child(obj)


func _spawn_portals() -> void:
	var portal_markers := _get_portal_markers_from_area_scene()
	for pm in portal_markers:
		var dest_area := str(pm.get("dest_area_id", ""))
		if dest_area.is_empty():
			continue
		var portal := INTERACTABLE_SCENE.instantiate() as InteractableObject
		var p_pos: Variant = pm.get("position", Vector3.ZERO)
		portal.position = p_pos if p_pos is Vector3 else Vector3.ZERO
		portal.setup_portal("portal_to_" + dest_area, dest_area, pm.get("dest_spawn", Vector2(640, 500)))
		entities_3d.add_child(portal)


func _get_object_positions_from_area_scene() -> Dictionary:
	var map: Dictionary = {}
	if area_container.get_child_count() == 0:
		return map
	var env_root := area_container.get_child(0)
	var markers := env_root.get_node_or_null("ObjectSpawns")
	if markers != null:
		for child in markers.get_children():
			if child is Node3D:
				map[child.name] = (child as Node3D).position
			elif child is Node2D:
				map[child.name] = Coord3D.to_3d((child as Node2D).position, 0.0)
	return map


func _get_portal_markers_from_area_scene() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	if area_container.get_child_count() == 0:
		return list
	var env_root := area_container.get_child(0)
	var portals := env_root.get_node_or_null("PortalSpawns")
	if portals != null:
		for child in portals.get_children():
			if child.has_meta("dest_area_id"):
				var spawn_vec := Vector2(-1, -1)
				if child.has_meta("dest_spawn"):
					spawn_vec = child.get_meta("dest_spawn")
				var pos_3d := Vector3.ZERO
				if child is Node3D:
					pos_3d = (child as Node3D).position
				elif child is Node2D:
					pos_3d = Coord3D.to_3d((child as Node2D).position, 0.0)
				list.append({
					"position": pos_3d,
					"dest_area_id": str(child.get_meta("dest_area_id")),
					"dest_spawn": spawn_vec
				})
	return list


func _connect_systems() -> void:
	interaction_manager.target_changed.connect(func(meta: Dictionary) -> void: hud.set_focused_target(meta))
	interaction_manager.npc_interaction_requested.connect(_on_npc_interacted)
	interaction_manager.object_message_requested.connect(_on_object_message)

	dialogue_manager.line_changed.connect(func(line: Dictionary, idx: int, total: int) -> void:
		hud.dialogue_box.show_line(line, idx, total, true)
	)
	dialogue_manager.sequence_finished.connect(_on_dialogue_finished)
	dialogue_manager.action_requested.connect(_on_dialogue_action_requested)
	hud.dialogue_box.next_requested.connect(func() -> void: dialogue_manager.next_line())
	hud.dialogue_box.close_requested.connect(func() -> void: dialogue_manager.close_dialogue())
	hud.dialogue_box.choice_selected.connect(func(idx: int) -> void: dialogue_manager.select_choice(idx))

	hud.interact_pressed.connect(func() -> void: interaction_manager.trigger_current_interaction())
	hud.jump_pressed.connect(func() -> void: _player.trigger_jump())
	hud.buddy_help_pressed.connect(func() -> void: _buddy.offer_contextual_help())
	hud.joystick_changed.connect(func(vec: Vector2) -> void: _player.set_virtual_joystick(vec))
	hud.camera_look_delta.connect(func(delta_px: Vector2) -> void: _player.apply_look_delta(delta_px))
	hud.overlay_blocking_changed.connect(func(blocked: bool) -> void: interaction_manager.set_ui_blocked(blocked))
	hud.quest_accepted.connect(func(qid: String) -> void:
		QuestManager.start_quest(qid)
	)


func _on_npc_interacted(npc_data: Dictionary) -> void:
	var npc_id := str(npc_data.get("id", ""))
	if npc_data.has("on_talk_set_flag") and not str(npc_data["on_talk_set_flag"]).is_empty():
		GameStateManager.set_flag(str(npc_data["on_talk_set_flag"]), true)

	# Guard HUD quest-completion modal while resolving talk + dialogue sequence
	hud.set_dialogue_pending(true)

	# Process NPC talk step BEFORE resolving dialogue so return_to_npc transitions Quest -> Completed cleanly
	QuestManager.report_npc_talk(npc_id)

	var dlg_id := QuestManager.resolve_npc_dialogue(npc_data)
	GameStateManager.mark_npc_met(npc_id, dlg_id)

	_pending_quest_offer_id = ""
	_pending_minigame_id = ""
	_pending_minigame_ctx = {}
	_pending_claim_quest_id = ""

	var started_dlg := dialogue_manager.start_dialogue(dlg_id)
	if not started_dlg:
		hud.set_dialogue_pending(false)

	# Only queue fallback quest offer or followup mini-game if the dialogue itself doesn't handle choices
	var raw_lines: Variant = DataRepository.dialogues_by_id.get(dlg_id, [])
	var dlg_has_choices := false
	if typeof(raw_lines) == TYPE_ARRAY:
		for l_var in raw_lines:
			if typeof(l_var) == TYPE_DICTIONARY and not ((l_var as Dictionary).get("choices", []) as Array).is_empty():
				dlg_has_choices = true
				break

	if not dlg_has_choices:
		var turn_in_q := QuestManager.is_npc_turn_in_ready(npc_id)
		if not turn_in_q.is_empty():
			_pending_claim_quest_id = turn_in_q
		else:
			_pending_quest_offer_id = QuestManager.has_available_quest_for_npc(npc_id)
			if _pending_quest_offer_id.is_empty():
				var follow := QuestManager.resolve_npc_followup_minigame(npc_data)
				if not follow.is_empty():
					_pending_minigame_id = str(follow.get("minigame_id", ""))
					_pending_minigame_ctx = (follow.get("context", {}) as Dictionary).duplicate(true)

	if not started_dlg:
		_flush_pending_after_dialogue()


func _on_dialogue_action_requested(action_data: Dictionary) -> void:
	var act := str(action_data.get("quest_action", ""))
	match act:
		"accept_quest":
			var qid := str(action_data.get("quest_id", ""))
			if not qid.is_empty():
				QuestManager.start_quest(qid)
		"claim_quest":
			var cqid := str(action_data.get("quest_id", ""))
			if not cqid.is_empty():
				_pending_claim_quest_id = cqid
				hud.clear_pending_completed_quest(cqid)
		"start_minigame":
			var mg_id := str(action_data.get("minigame_id", ""))
			if not mg_id.is_empty():
				_pending_minigame_id = mg_id
				_pending_minigame_ctx = {
					"source_type": "npc",
					"source_id": str(action_data.get("quest_id", "dialogue")),
					"quest_id": str(action_data.get("quest_id", "")),
					"bypass_unlock": true
				}
		"open_learning_hub":
			var lid := str(action_data.get("lesson_id", ""))
			_pending_learning_lesson_id = lid


func _on_object_message(title: String, message: String, obj_data: Dictionary) -> void:
	var oid := str(obj_data.get("id", ""))
	_pending_minigame_id = ""
	_pending_minigame_ctx = {}
	if oid == "obj_shadow_gate_seal":
		_pending_minigame_id = "sentence_builder"
		_pending_minigame_ctx = { "source_type": "object", "source_id": oid, "quest_id": "quest_05_shadow_gate", "bypass_unlock": true }
	elif oid == "obj_meadow_chest":
		_pending_minigame_id = "word_builder"
		_pending_minigame_ctx = { "source_type": "object", "source_id": oid, "quest_id": "quest_02_lost_letters", "bypass_unlock": true }
	elif oid == "obj_village_chest":
		_pending_minigame_id = "word_matching"
		_pending_minigame_ctx = { "source_type": "object", "source_id": oid, "quest_id": "side_buddy_treasure", "bypass_unlock": true }
	elif oid == "obj_cave_sign":
		_pending_minigame_id = "sound_detective"
		_pending_minigame_ctx = { "source_type": "object", "source_id": oid, "bypass_unlock": true }
	elif oid == "obj_lake_chest":
		_pending_minigame_id = "memory_quest"
		_pending_minigame_ctx = { "source_type": "object", "source_id": oid, "quest_id": "quest_04_crystal_guardian", "bypass_unlock": true }
	elif oid == "obj_letter_e":
		_pending_minigame_id = "listen_and_find"
		_pending_minigame_ctx = { "source_type": "object", "source_id": oid, "bypass_unlock": true }
	elif oid in ["obj_letter_a", "obj_letter_b", "obj_letter_c"]:
		_pending_learning_lesson_id = "lesson_01_01_abc"
	dialogue_manager.start_custom_message(title, message, "buddy")


func _on_dialogue_finished(_dialogue_id: String) -> void:
	hud.dialogue_box.visible = false
	if _player != null:
		_player.clear_dialogue_focus()
	_flush_pending_after_dialogue()


func _flush_pending_after_dialogue() -> void:
	if not _pending_claim_quest_id.is_empty():
		var cqid := _pending_claim_quest_id
		_pending_claim_quest_id = ""
		var q_def: Dictionary = DataRepository.quests_by_id.get(cqid, {})
		hud.set_suppress_immediate_unlock_popup(true)
		var res := QuestManager.claim_quest_reward(cqid)
		hud.set_suppress_immediate_unlock_popup(false)
		if bool(res.get("granted", false)):
			hud.show_claimed_reward_popup(cqid, q_def.get("rewards", {}))
		elif not GameStateManager.pending_area_unlocked_popup.is_empty():
			hud._show_next_pending_unlock()
	elif not _pending_quest_offer_id.is_empty():
		var qid := _pending_quest_offer_id
		_pending_quest_offer_id = ""
		_pending_minigame_id = ""
		hud.show_quest_intro(qid)
	elif not _pending_minigame_id.is_empty():
		var mg_id := _pending_minigame_id
		var mg_ctx := _pending_minigame_ctx.duplicate(true)
		_pending_minigame_id = ""
		_pending_minigame_ctx = {}
		MiniGameManager.start_minigame(mg_id, mg_ctx)
	elif not _pending_learning_lesson_id.is_empty():
		var lid := _pending_learning_lesson_id
		_pending_learning_lesson_id = ""
		hud.open_learning_hub(lid)


func _play_buddy_area_greeting() -> void:
	var greeting: Dictionary = DataRepository.buddy_config.get("area_greetings", {}).get(_area_id, {})
	if not greeting.is_empty():
		_buddy.speak_tip(LocalizationManager.pick_text(greeting, "text"), str(greeting.get("state", "happy")), 5.5)


func _process(delta: float) -> void:
	if GameStateManager.current_area_id != _area_id:
		return
	if _player != null:
		GameStateManager.set_player_position(_area_id, Coord3D.to_2d(_player.position))
	_autosave_timer += delta
	if _autosave_timer >= 8.0:
		_autosave_timer = 0.0
		GameStateManager.save_now("autosave")


func _unhandled_input(event: InputEvent) -> void:
	if _player != null and is_instance_valid(_player):
		_player.handle_camera_input(event)
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_H:
		if _buddy != null:
			_buddy.offer_contextual_help()


func _exit_tree() -> void:
	if GameStateManager.current_area_id != _area_id:
		return
	if _player != null:
		GameStateManager.set_player_position(_area_id, Coord3D.to_2d(_player.position))
	GameStateManager.save_now("exit_area")
