extends Node3D
class_name AmbientLife3D
## Dynamic Environment Animation Manager:
## - Fluttering 3D Butterflies hovering around village flowerbeds
## - Distant soaring valley birds gliding above the skyline
## - Scales cleanly across Low / Medium / High without breaking Low's living feel

var _butterflies: Array[Dictionary] = []
var _birds: Array[Dictionary] = []
var _perched_birds: Array[Dictionary] = []
var _cloud_root: Node3D = null
var _time: float = 0.0
var _center_pos: Vector3 = Vector3.ZERO


func setup_village_life(butterfly_spots: Array[Vector3], center: Vector3 = Vector3.ZERO, cloud_root: Node3D = null) -> void:
	_center_pos = center
	_cloud_root = cloud_root
	_butterflies.clear()
	_birds.clear()
	_perched_birds.clear()
	for child in get_children():
		child.queue_free()

	_spawn_butterflies(butterfly_spots)
	_spawn_birds()
	_spawn_perched_birds()
	_spawn_falling_leaves()
	_apply_quality_visibility()
	if not EventBus.settings_changed.is_connected(_apply_quality_visibility):
		EventBus.settings_changed.connect(_apply_quality_visibility)


func _spawn_butterflies(spots: Array[Vector3]) -> void:
	var colors := [
		Color("#FFD54F"),
		Color("#FF80AB"),
		Color("#4FC3F7"),
		Color("#BA68C8"),
		Color("#FFB74D"),
	]
	var body_mat := StandardMaterial3D.new()
	body_mat.albedo_color = Color("#2C2233")
	body_mat.roughness = 0.7

	var wing_mesh := BoxMesh.new()
	wing_mesh.size = Vector3(0.11, 0.012, 0.085)

	var body_mesh := CapsuleMesh.new()
	body_mesh.radius = 0.016
	body_mesh.height = 0.09

	for i in range(spots.size()):
		var root := Node3D.new()
		root.name = "Butterfly_%d" % i
		add_child(root)

		var b_mi := MeshInstance3D.new()
		b_mi.mesh = body_mesh
		b_mi.material_override = body_mat
		b_mi.rotation_degrees = Vector3(90, 0, 0)
		b_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(b_mi)

		var w_mat := StandardMaterial3D.new()
		var c: Color = colors[i % colors.size()]
		w_mat.albedo_color = c
		w_mat.roughness = 0.45
		w_mat.emission_enabled = true
		w_mat.emission = c
		w_mat.emission_energy_multiplier = 0.35

		var lw := Node3D.new()
		root.add_child(lw)
		var l_mi := MeshInstance3D.new()
		l_mi.mesh = wing_mesh
		l_mi.material_override = w_mat
		l_mi.position = Vector3(-0.06, 0.0, 0.0)
		l_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lw.add_child(l_mi)

		var rw := Node3D.new()
		root.add_child(rw)
		var r_mi := MeshInstance3D.new()
		r_mi.mesh = wing_mesh
		r_mi.material_override = w_mat
		r_mi.position = Vector3(0.06, 0.0, 0.0)
		r_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rw.add_child(r_mi)

		_butterflies.append({
			"node": root,
			"lw": lw,
			"rw": rw,
			"anchor": spots[i],
			"phase": float(i) * 1.47,
			"radius": 0.65 + float(i % 3) * 0.25,
			"speed": 1.15 + float(i % 2) * 0.35,
		})


func _spawn_birds() -> void:
	var bird_mat := StandardMaterial3D.new()
	bird_mat.albedo_color = Color("#2C3E55")
	bird_mat.roughness = 0.8

	var body_mesh := CapsuleMesh.new()
	body_mesh.radius = 0.07
	body_mesh.height = 0.38
	var wing_mesh := BoxMesh.new()
	wing_mesh.size = Vector3(0.46, 0.025, 0.14)

	for i in range(4):
		var root := Node3D.new()
		root.name = "SoaringBird_%d" % i
		add_child(root)

		var bmi := MeshInstance3D.new()
		bmi.mesh = body_mesh
		bmi.material_override = bird_mat
		bmi.rotation_degrees = Vector3(90, 0, 0)
		bmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(bmi)

		var lw := Node3D.new()
		root.add_child(lw)
		var lmi := MeshInstance3D.new()
		lmi.mesh = wing_mesh
		lmi.material_override = bird_mat
		lmi.position = Vector3(-0.24, 0, 0)
		lmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lw.add_child(lmi)

		var rw := Node3D.new()
		root.add_child(rw)
		var rmi := MeshInstance3D.new()
		rmi.mesh = wing_mesh
		rmi.material_override = bird_mat
		rmi.position = Vector3(0.24, 0, 0)
		rmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rw.add_child(rmi)

		_birds.append({
			"node": root,
			"lw": lw,
			"rw": rw,
			"radius": 18.0 + float(i) * 4.2,
			"height": 11.5 + float(i % 2) * 2.4,
			"speed": 0.24 + float(i) * 0.035,
			"phase": float(i) * 1.6,
		})


func _spawn_perched_birds() -> void:
	var body_mat := StandardMaterial3D.new()
	body_mat.albedo_color = Color("#5896D8")
	body_mat.roughness = 0.65
	var belly_mat := StandardMaterial3D.new()
	belly_mat.albedo_color = Color("#F5D88A")
	belly_mat.roughness = 0.7

	var body_m := SphereMesh.new()
	body_m.radius = 0.08
	body_m.height = 0.16
	var head_m := SphereMesh.new()
	head_m.radius = 0.055
	head_m.height = 0.11

	var perch_spots := [
		Vector3(0.0, 5.42, -7.2),   # Owl Academy roof ridge
		Vector3(11.6, 5.42, -4.1),  # Lily Cottage roof ridge
		Vector3(13.6, 4.46, 1.3),   # Eastern Gateway Arch
	]
	for i in range(perch_spots.size()):
		var root := Node3D.new()
		root.name = "PerchedSongbird_%d" % i
		root.position = perch_spots[i]
		add_child(root)

		var bmi := MeshInstance3D.new()
		bmi.mesh = body_m
		bmi.material_override = body_mat
		bmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(bmi)

		var hmi := MeshInstance3D.new()
		hmi.mesh = head_m
		hmi.material_override = belly_mat
		hmi.position = Vector3(0, 0.085, 0.04)
		hmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(hmi)

		_perched_birds.append({
			"node": root,
			"base_pos": perch_spots[i],
			"phase": float(i) * 2.1,
		})


func _spawn_falling_leaves() -> void:
	var leaves := CPUParticles3D.new()
	leaves.name = "WindLeavesParticles"
	leaves.add_to_group("quality_particles")
	leaves.set_meta("base_amount", 14)
	leaves.position = Vector3(0, 4.4, 0)
	var q := SettingsManager.graphics_quality
	leaves.amount = 14 if q == "high" else (7 if q == "medium" else 0)
	leaves.visible = q != "low"
	leaves.emitting = q != "low"
	leaves.lifetime = 5.5
	leaves.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	leaves.emission_box_extents = Vector3(14.0, 1.2, 8.5)
	leaves.direction = Vector3(0.6, -0.3, 0.2)
	leaves.spread = 35.0
	leaves.gravity = Vector3(0.18, -0.35, 0.06)
	leaves.initial_velocity_min = 0.25
	leaves.initial_velocity_max = 0.55
	leaves.scale_amount_min = 0.06
	leaves.scale_amount_max = 0.11
	var lm := BoxMesh.new()
	lm.size = Vector3(0.14, 0.02, 0.09)
	var lmat := StandardMaterial3D.new()
	lmat.albedo_color = Color("#88C452")
	lmat.roughness = 0.72
	lm.material = lmat
	leaves.mesh = lm
	add_child(leaves)


func _apply_quality_visibility() -> void:
	var q := SettingsManager.graphics_quality
	for i in range(_butterflies.size()):
		var b_node: Node3D = _butterflies[i]["node"]
		if is_instance_valid(b_node):
			b_node.visible = true if q == "high" else (i < 3 if q == "medium" else i < 2)
	for i in range(_birds.size()):
		var bird_node: Node3D = _birds[i]["node"]
		if is_instance_valid(bird_node):
			bird_node.visible = (q != "low") or (i == 0)
	for i in range(_perched_birds.size()):
		var pb_node: Node3D = _perched_birds[i]["node"]
		if is_instance_valid(pb_node):
			pb_node.visible = (q != "low")


func _process(delta: float) -> void:
	_time += delta
	for b in _butterflies:
		var node: Node3D = b["node"]
		if not is_instance_valid(node) or not node.visible:
			continue
		var ph: float = float(b["phase"])
		var sp: float = float(b["speed"])
		var r: float = float(b["radius"])
		var anchor: Vector3 = b["anchor"]
		var t := _time * sp + ph

		var nx := anchor.x + sin(t) * r
		var nz := anchor.z + sin(t * 2.0) * (r * 0.55)
		var ny := anchor.y + 0.55 + sin(t * 3.1) * 0.22
		var next_pos := Vector3(nx, ny, nz)
		var move_dir := next_pos - node.position
		node.position = next_pos
		if move_dir.length_squared() > 0.00001:
			node.rotation.y = atan2(move_dir.x, move_dir.z)

		var flap := sin(_time * 18.0 + ph) * 0.85
		(b["lw"] as Node3D).rotation.z = flap
		(b["rw"] as Node3D).rotation.z = -flap

	for bd in _birds:
		var node: Node3D = bd["node"]
		if not is_instance_valid(node) or not node.visible:
			continue
		var ph: float = float(bd["phase"])
		var sp: float = float(bd["speed"])
		var r: float = float(bd["radius"])
		var h: float = float(bd["height"])
		var ang := _time * sp + ph
		var next_pos := Vector3(
			_center_pos.x + cos(ang) * r,
			h + sin(ang * 2.0) * 0.7,
			_center_pos.z - 6.0 + sin(ang) * (r * 0.65)
		)
		var dir := next_pos - node.position
		node.position = next_pos
		if dir.length_squared() > 0.0001:
			node.rotation.y = atan2(dir.x, dir.z)

		var glide := sin(_time * 4.5 + ph) * 0.35
		(bd["lw"] as Node3D).rotation.z = glide
		(bd["rw"] as Node3D).rotation.z = -glide

	for pb in _perched_birds:
		var pnode: Node3D = pb["node"]
		if not is_instance_valid(pnode) or not pnode.visible:
			continue
		var ph: float = float(pb["phase"])
		var base_p: Vector3 = pb["base_pos"]
		var hop := maxf(0.0, sin(_time * 3.2 + ph)) * 0.06
		pnode.position = base_p + Vector3(0, hop, 0)
		pnode.rotation.y = sin(_time * 1.1 + ph) * 0.9

	if is_instance_valid(_cloud_root):
		for cl in _cloud_root.get_children():
			if cl is Node3D and cl.has_meta("base_x"):
				var bx := float(cl.get_meta("base_x"))
				var spd := float(cl.get_meta("speed"))
				var cph := float(cl.get_meta("phase"))
				var offset := fmod(_time * spd + cph * 4.0, 76.0) - 38.0
				cl.position.x = bx * 0.35 + offset
