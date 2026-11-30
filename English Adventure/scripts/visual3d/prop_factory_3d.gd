extends RefCounted
class_name PropFactory3D
## Stylized 3D Fantasy Cartoon Prop & Landmark Builder.
## Builds multi-part stylized fantasy architecture, varied trees (oak/pine/blossom),
## fountains, warm lantern posts, archways, lecterns, benches, and interactable props
## with shared material/mesh caching and mobile-safe contact shadows.

static var _mesh_cache: Dictionary = {}
static var _mat_cache: Dictionary = {}


static func build_interactable_prop(visual_type: String) -> Node3D:
	var root := Node3D.new()
	root.name = "Prop_%s" % visual_type
	match visual_type:
		"chest":
			_build_chest(root)
		"letter":
			_build_lost_letter(root)
		"crystal":
			_build_crystal(root)
		"portal":
			_build_portal(root)
		_:
			_build_signpost(root)
	return root


static func _mat(albedo: Color, roughness: float = 0.62, metallic: float = 0.0, emission: Color = Color.BLACK, emission_energy: float = 0.0) -> StandardMaterial3D:
	var key := "%s|%.2f|%.2f|%s|%.2f" % [albedo.to_html(true), roughness, metallic, emission.to_html(true), emission_energy]
	if _mat_cache.has(key):
		return _mat_cache[key] as StandardMaterial3D
	var m := StandardMaterial3D.new()
	m.albedo_color = albedo
	m.roughness = roughness
	m.metallic = metallic
	if emission_energy > 0.0:
		m.emission_enabled = true
		m.emission = emission
		m.emission_energy_multiplier = emission_energy
	_mat_cache[key] = m
	return m


static func _mesh_part(
	parent: Node3D,
	node_name: String,
	mesh: Mesh,
	mat: Material,
	pos: Vector3 = Vector3.ZERO,
	rot_deg: Vector3 = Vector3.ZERO,
	scl: Vector3 = Vector3.ONE,
	lod_end: float = 0.0,
	cast_shadows: bool = true
) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.scale = scl
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if lod_end > 90.0:
		mi.visibility_range_end = lod_end
		mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	parent.add_child(mi)
	return mi


static func _add_contact_shadow(parent: Node3D, radius: float, opacity: float = 0.28) -> void:
	var key := "cshad|%.2f" % opacity
	var sm: StandardMaterial3D
	if _mat_cache.has(key):
		sm = _mat_cache[key] as StandardMaterial3D
	else:
		sm = StandardMaterial3D.new()
		sm.albedo_color = Color(0.05, 0.09, 0.14, opacity)
		sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mat_cache[key] = sm
	var disc := _mesh_part(parent, "ContactShadow", _cyl(radius, radius, 0.012, 16), sm, Vector3(0, 0.014, 0), Vector3.ZERO, Vector3.ONE, 0.0, false)
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func _box(sz: Vector3) -> BoxMesh:
	var key := "box|%.2f|%.2f|%.2f" % [sz.x, sz.y, sz.z]
	if _mesh_cache.has(key):
		return _mesh_cache[key] as BoxMesh
	var b := BoxMesh.new()
	b.size = sz
	_mesh_cache[key] = b
	return b


static func _cyl(rt: float, rb: float, h: float, seg: int = 16) -> CylinderMesh:
	var key := "cyl|%.2f|%.2f|%.2f|%d" % [rt, rb, h, seg]
	if _mesh_cache.has(key):
		return _mesh_cache[key] as CylinderMesh
	var c := CylinderMesh.new()
	c.top_radius = rt
	c.bottom_radius = rb
	c.height = h
	c.radial_segments = seg
	_mesh_cache[key] = c
	return c


static func _sph(r: float, h: float = -1.0, rings: int = 10, segs: int = 16) -> SphereMesh:
	var hh := r * 2.0 if h < 0.0 else h
	var key := "sph|%.2f|%.2f|%d|%d" % [r, hh, rings, segs]
	if _mesh_cache.has(key):
		return _mesh_cache[key] as SphereMesh
	var s := SphereMesh.new()
	s.radius = r
	s.height = hh
	s.rings = rings
	s.radial_segments = segs
	_mesh_cache[key] = s
	return s


static func _torus(ir: float, orad: float) -> TorusMesh:
	var key := "tor|%.2f|%.2f" % [ir, orad]
	if _mesh_cache.has(key):
		return _mesh_cache[key] as TorusMesh
	var t := TorusMesh.new()
	t.inner_radius = ir
	t.outer_radius = orad
	t.rings = 18
	t.ring_segments = 12
	_mesh_cache[key] = t
	return t


static func _build_signpost(root: Node3D) -> void:
	var wood := _mat(Color("#6E4728"), 0.74)
	var dark_wood := _mat(Color("#4E301B"), 0.78)
	var board := _mat(Color("#C9995A"), 0.65)
	var trim := _mat(Color("#E8B83A"), 0.35, 0.45)
	var stone := _mat(Color("#697380"), 0.85)
	var glow := _mat(Color("#5ED8FF"), 0.15, 0.0, Color("#4AC8FF"), 1.05)

	_add_contact_shadow(root, 0.48, 0.26)
	_mesh_part(root, "BaseStone", _cyl(0.32, 0.42, 0.18, 8), stone, Vector3(0, 0.09, 0))
	_mesh_part(root, "Post", _cyl(0.10, 0.13, 1.48, 10), wood, Vector3(0, 0.82, 0))
	_mesh_part(root, "PostCap", _cyl(0.04, 0.15, 0.16, 6), dark_wood, Vector3(0, 1.62, 0))
	_mesh_part(root, "CrossBeam", _box(Vector3(1.16, 0.10, 0.12)), dark_wood, Vector3(0, 1.24, 0.02))
	_mesh_part(root, "Board", _box(Vector3(1.08, 0.50, 0.09)), board, Vector3(0, 1.20, 0.06))
	_mesh_part(root, "BoardFrameTop", _box(Vector3(1.14, 0.06, 0.12)), trim, Vector3(0, 1.46, 0.06))
	_mesh_part(root, "ArrowTip", _cyl(0.02, 0.16, 0.24, 4), trim, Vector3(0.58, 1.20, 0.06), Vector3(0, 0, -90))
	_mesh_part(root, "LanternHook", _box(Vector3(0.24, 0.05, 0.05)), dark_wood, Vector3(-0.46, 1.48, 0.05))
	_mesh_part(root, "LanternGem", _sph(0.09), glow, Vector3(-0.56, 1.38, 0.05), Vector3.ZERO, Vector3.ONE, 0.0, false)


static func _build_chest(root: Node3D) -> void:
	var wood := _mat(Color("#734120"), 0.66)
	var dark_wood := _mat(Color("#4E2A14"), 0.72)
	var gold := _mat(Color("#F2B830"), 0.28, 0.78)
	var gem := _mat(Color("#3FE0EB"), 0.15, 0.0, Color("#3FE0EB"), 1.3)

	_add_contact_shadow(root, 0.62, 0.30)
	_mesh_part(root, "ChestBase", _box(Vector3(1.00, 0.50, 0.70)), wood, Vector3(0, 0.25, 0))
	_mesh_part(root, "BasePlinth", _box(Vector3(1.06, 0.10, 0.76)), dark_wood, Vector3(0, 0.05, 0))
	_mesh_part(root, "GoldBandL", _box(Vector3(0.10, 0.52, 0.74)), gold, Vector3(-0.35, 0.26, 0))
	_mesh_part(root, "GoldBandR", _box(Vector3(0.10, 0.52, 0.74)), gold, Vector3(0.35, 0.26, 0))

	var lid_pivot := Node3D.new()
	lid_pivot.name = "LidPivot"
	lid_pivot.position = Vector3(0, 0.50, -0.35)
	root.add_child(lid_pivot)
	_mesh_part(lid_pivot, "ChestLid", _cyl(0.35, 0.35, 1.00, 12), wood, Vector3(0, 0.04, 0.35), Vector3(0, 0, 90))
	_mesh_part(lid_pivot, "LidBandL", _cyl(0.365, 0.365, 0.10, 12), gold, Vector3(-0.35, 0.04, 0.35), Vector3(0, 0, 90))
	_mesh_part(lid_pivot, "LidBandR", _cyl(0.365, 0.365, 0.10, 12), gold, Vector3(0.35, 0.04, 0.35), Vector3(0, 0, 90))
	_mesh_part(lid_pivot, "LidLock", _box(Vector3(0.20, 0.22, 0.08)), gold, Vector3(0, 0.02, 0.69))
	_mesh_part(lid_pivot, "LidGem", _sph(0.068), gem, Vector3(0, 0.02, 0.73), Vector3.ZERO, Vector3.ONE, 0.0, false)


static func _build_lost_letter(root: Node3D) -> void:
	var stone := _mat(Color("#7C8492"), 0.74)
	var gold := _mat(Color("#F8C438"), 0.24, 0.62, Color("#F5B828"), 0.7)
	var rune := _mat(Color("#4CCEFF"), 0.18, 0.0, Color("#4CCEFF"), 1.25)

	_add_contact_shadow(root, 0.50, 0.28)
	_mesh_part(root, "PedestalBase", _cyl(0.42, 0.50, 0.14, 8), stone, Vector3(0, 0.07, 0))
	_mesh_part(root, "Pedestal", _cyl(0.30, 0.38, 0.42, 8), stone, Vector3(0, 0.32, 0))
	_mesh_part(root, "HaloRing", _torus(0.34, 0.40), rune, Vector3(0, 0.56, 0), Vector3.ZERO, Vector3.ONE, 0.0, false)

	var float_node := Node3D.new()
	float_node.name = "FloatToken"
	float_node.position = Vector3(0, 1.08, 0)
	root.add_child(float_node)
	_mesh_part(float_node, "TokenDisc", _cyl(0.36, 0.36, 0.12), gold, Vector3.ZERO, Vector3(90, 0, 0))
	_mesh_part(float_node, "InnerStar", _box(Vector3(0.26, 0.26, 0.18)), rune, Vector3.ZERO, Vector3(0, 0, 45), Vector3.ONE, 0.0, false)


static func _build_crystal(root: Node3D) -> void:
	var rock := _mat(Color("#4A5161"), 0.86)
	var cyan := _mat(Color("#46D8FA"), 0.15, 0.1, Color("#3ECDF5"), 1.35)
	var violet := _mat(Color("#945CEB"), 0.18, 0.1, Color("#884CE6"), 1.05)

	_add_contact_shadow(root, 0.62, 0.30)
	_mesh_part(root, "RockBase", _cyl(0.45, 0.60, 0.26, 8), rock, Vector3(0, 0.13, 0))
	var float_node := Node3D.new()
	float_node.name = "FloatToken"
	float_node.position = Vector3(0, 0.84, 0)
	root.add_child(float_node)
	_mesh_part(float_node, "MainSpire", _cyl(0.02, 0.26, 1.08, 6), cyan, Vector3(0, 0.12, 0))
	_mesh_part(float_node, "SideSpireL", _cyl(0.02, 0.16, 0.66, 6), violet, Vector3(-0.22, -0.05, 0.08), Vector3(12, 0, 22))
	_mesh_part(float_node, "SideSpireR", _cyl(0.02, 0.15, 0.62, 6), violet, Vector3(0.22, -0.06, -0.06), Vector3(-10, 0, -24))


static func _build_portal(root: Node3D) -> void:
	var stone := _mat(Color("#5B6374"), 0.78)
	var trim := _mat(Color("#808A9E"), 0.68)
	var rune := _mat(Color("#46C8FA"), 0.2, 0.1, Color("#3DBDF5"), 1.45)
	var gold := _mat(Color("#EEBA3A"), 0.3, 0.65)
	var core_mat := StandardMaterial3D.new()
	core_mat.albedo_color = Color(0.32, 0.82, 0.98, 0.44)
	core_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	core_mat.emission_enabled = true
	core_mat.emission = Color(0.34, 0.84, 1.0)
	core_mat.emission_energy_multiplier = 1.4

	_add_contact_shadow(root, 1.35, 0.30)
	_mesh_part(root, "PadBase", _cyl(1.16, 1.34, 0.22, 16), stone, Vector3(0, 0.11, 0))
	_mesh_part(root, "PadStep", _cyl(0.95, 1.02, 0.10, 16), trim, Vector3(0, 0.24, 0))
	_mesh_part(root, "ArchPillarL", _cyl(0.18, 0.24, 1.25, 8), stone, Vector3(-1.02, 0.82, 0))
	_mesh_part(root, "ArchPillarR", _cyl(0.18, 0.24, 1.25, 8), stone, Vector3(1.02, 0.82, 0))
	_mesh_part(root, "ArchRing", _torus(0.92, 1.14), stone, Vector3(0, 1.35, 0), Vector3(90, 0, 0))
	_mesh_part(root, "Keystone", _box(Vector3(0.36, 0.34, 0.32)), gold, Vector3(0, 2.40, 0))
	_mesh_part(root, "RuneRing", _torus(0.78, 0.86), rune, Vector3(0, 1.35, 0), Vector3(90, 0, 0), Vector3.ONE, 0.0, false)
	_mesh_part(root, "PortalVeil", _cyl(0.76, 0.76, 0.05, 18), core_mat, Vector3(0, 1.35, 0), Vector3(90, 0, 0), Vector3.ONE, 0.0, false)

	var particles := CPUParticles3D.new()
	particles.name = "PortalParticles"
	particles.add_to_group("quality_particles")
	particles.set_meta("base_amount", 16)
	particles.position = Vector3(0, 1.2, 0)
	var gq := SettingsManager.graphics_quality
	particles.amount = 16 if gq == "high" else 8
	particles.visible = gq != "low"
	particles.emitting = gq != "low"
	particles.lifetime = 1.6
	particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	particles.emission_sphere_radius = 0.85
	particles.gravity = Vector3(0, 0.6, 0)
	particles.initial_velocity_min = 0.18
	particles.initial_velocity_max = 0.55
	particles.scale_amount_min = 0.045
	particles.scale_amount_max = 0.10
	var p_mesh := SphereMesh.new()
	p_mesh.radius = 0.5
	p_mesh.height = 1.0
	p_mesh.material = rune
	particles.mesh = p_mesh
	root.add_child(particles)


static func create_foliage_wind_material(
	base_color: Color,
	tip_color: Color,
	wind_strength: float = 0.085,
	cluster_height: float = 1.4
) -> ShaderMaterial:
	var key := "fwind|%s|%s|%.3f|%.2f" % [base_color.to_html(false), tip_color.to_html(false), wind_strength, cluster_height]
	if _mat_cache.has(key):
		return _mat_cache[key] as ShaderMaterial
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/stylized_foliage_wind.gdshader") as Shader
	sm.set_shader_parameter("base_color", base_color)
	sm.set_shader_parameter("tip_color", tip_color)
	sm.set_shader_parameter("wind_strength", wind_strength)
	sm.set_shader_parameter("cluster_height", cluster_height)
	_mat_cache[key] = sm
	return sm


static func build_stylized_tree(
	scale_factor: float = 1.0,
	leaf_color: Color = Color("#2B6638"),
	style: String = "oak"
) -> Node3D:
	var tree := Node3D.new()
	tree.name = "StylizedTree3D"
	var trunk_mat := _mat(Color("#6A4326"), 0.84)
	var bark_dark := _mat(Color("#4D301C"), 0.88)

	var leaf_dark := create_foliage_wind_material(leaf_color.darkened(0.24), leaf_color.lightened(0.10), 0.075, 1.5)
	var leaf_mid := create_foliage_wind_material(leaf_color.darkened(0.10), leaf_color.lightened(0.20), 0.088, 1.4)
	var leaf_hi := create_foliage_wind_material(leaf_color, leaf_color.lightened(0.28), 0.10, 1.25)

	var is_small := style in ["sapling_oak", "berry_tree", "cypress_small"]
	_add_contact_shadow(tree, 0.85 if is_small else 1.45, 0.26 if is_small else 0.30)

	match style:
		"pine":
			# Layered evergreen with natural curved trunk, exposed lower boughs & scalloped needle skirts
			_mesh_part(tree, "Trunk", StylizedMeshKit.build_curved_trunk_mesh(0.32, 0.14, 2.7, 0.12, -0.06, 9), bark_dark, Vector3(0, 0, 0))
			_mesh_part(tree, "BoughL", StylizedMeshKit.build_curved_trunk_mesh(0.12, 0.06, 0.95, 0.14, 0.0, 7), bark_dark, Vector3(-0.1, 1.35, 0.08), Vector3(0, 0, 48))
			_mesh_part(tree, "BoughR", StylizedMeshKit.build_curved_trunk_mesh(0.12, 0.06, 0.90, -0.14, 0.0, 7), bark_dark, Vector3(0.1, 1.55, -0.08), Vector3(0, 0, -45))
			_mesh_part(tree, "PineSkirt1", StylizedMeshKit.build_pine_bough_tier_mesh(1.52, 1.15, 7, 0.2), leaf_dark, Vector3(0, 1.95, 0))
			_mesh_part(tree, "PineSkirt2", StylizedMeshKit.build_pine_bough_tier_mesh(1.22, 1.02, 7, 1.4), leaf_mid, Vector3(0.05, 2.72, -0.04), Vector3(0, 26, 0))
			_mesh_part(tree, "PineSkirt3", StylizedMeshKit.build_pine_bough_tier_mesh(0.88, 0.90, 6, 2.7), leaf_hi, Vector3(0.06, 3.44, -0.03), Vector3(0, 52, 0))
			_mesh_part(tree, "PineTopTuft", StylizedMeshKit.build_leaf_clump_mesh(3.1, 0.44, 0.56, 6, 10, 0.22), leaf_hi, Vector3(0.06, 4.02, -0.03))
		"blossom":
			var warm_trunk := _mat(Color("#7C563B"), 0.80)
			var bl_deep := create_foliage_wind_material(leaf_color.darkened(0.16), Color("#FFACC4"), 0.09, 1.3)
			var bl_hi := create_foliage_wind_material(Color("#EF7FA0"), Color("#FFD2DF"), 0.105, 1.2)
			_mesh_part(tree, "Trunk", StylizedMeshKit.build_curved_trunk_mesh(0.30, 0.16, 2.05, 0.22, 0.09, 9), warm_trunk, Vector3.ZERO)
			_mesh_part(tree, "BranchL", StylizedMeshKit.build_curved_trunk_mesh(0.14, 0.07, 1.05, 0.18, 0.05, 7), warm_trunk, Vector3(-0.08, 1.55, 0.04), Vector3(0, 0, 42))
			_mesh_part(tree, "BranchR", StylizedMeshKit.build_curved_trunk_mesh(0.13, 0.07, 1.00, -0.14, -0.06, 7), warm_trunk, Vector3(0.14, 1.65, -0.04), Vector3(0, 0, -38))
			_mesh_part(tree, "CanopyCore", StylizedMeshKit.build_leaf_clump_mesh(2.2, 1.18, 0.94, 7, 12, 0.20), bl_deep, Vector3(0.10, 2.78, 0.04))
			_mesh_part(tree, "CanopyTop", StylizedMeshKit.build_leaf_clump_mesh(4.8, 0.86, 0.72, 7, 11, 0.22), bl_hi, Vector3(0.36, 3.45, -0.14))
			_mesh_part(tree, "CanopyWest", StylizedMeshKit.build_leaf_clump_mesh(6.1, 0.82, 0.68, 6, 10, 0.20), bl_hi, Vector3(-0.76, 2.48, 0.24))
			_mesh_part(tree, "CanopyEast", StylizedMeshKit.build_leaf_clump_mesh(7.3, 0.74, 0.64, 6, 10, 0.20), bl_deep, Vector3(0.80, 2.42, 0.28))
		"sapling_oak":
			# Small tree variant 1: young slender forked oak
			_mesh_part(tree, "Trunk", StylizedMeshKit.build_curved_trunk_mesh(0.16, 0.08, 1.45, 0.12, 0.05, 7), trunk_mat, Vector3.ZERO)
			_mesh_part(tree, "BranchL", StylizedMeshKit.build_curved_trunk_mesh(0.07, 0.035, 0.62, 0.08, 0.0, 6), trunk_mat, Vector3(0.04, 1.05, 0.02), Vector3(0, 0, 34))
			_mesh_part(tree, "LeafCrown", StylizedMeshKit.build_leaf_clump_mesh(8.4, 0.72, 0.62, 6, 10, 0.22), leaf_hi, Vector3(0.08, 1.72, 0.02))
			_mesh_part(tree, "LeafSide", StylizedMeshKit.build_leaf_clump_mesh(9.1, 0.52, 0.45, 6, 9, 0.20), leaf_mid, Vector3(-0.38, 1.48, 0.14))
		"berry_tree":
			# Small tree variant 2: low orchard berry tree with visible fruit clusters
			_mesh_part(tree, "Trunk", StylizedMeshKit.build_curved_trunk_mesh(0.18, 0.10, 1.25, -0.10, 0.06, 7), bark_dark, Vector3.ZERO)
			_mesh_part(tree, "CrownA", StylizedMeshKit.build_leaf_clump_mesh(3.7, 0.82, 0.68, 6, 10, 0.21), leaf_mid, Vector3(-0.06, 1.56, 0.02))
			_mesh_part(tree, "CrownB", StylizedMeshKit.build_leaf_clump_mesh(5.9, 0.58, 0.50, 6, 9, 0.19), leaf_hi, Vector3(0.36, 1.45, -0.14))
			var berry_m := _mat(Color("#F05252"), 0.42, 0.0, Color("#D93B3B"), 0.15)
			for bp in [Vector3(-0.42, 1.42, 0.56), Vector3(0.28, 1.62, 0.48), Vector3(-0.18, 1.80, -0.45), Vector3(0.55, 1.38, 0.16)]:
				_mesh_part(tree, "Berry", _sph(0.08, 0.15, 5, 7), berry_m, bp, Vector3.ZERO, Vector3.ONE, 0.0, false)
		"cypress_small":
			# Small tree variant 3: stylized multi-tiered garden cypress / topiary tree
			_mesh_part(tree, "Trunk", StylizedMeshKit.build_curved_trunk_mesh(0.15, 0.08, 1.30, 0.04, 0.03, 7), bark_dark, Vector3.ZERO)
			_mesh_part(tree, "PuffLow", StylizedMeshKit.build_leaf_clump_mesh(1.5, 0.62, 0.55, 6, 10, 0.16), leaf_dark, Vector3(0, 1.22, 0))
			_mesh_part(tree, "PuffMid", StylizedMeshKit.build_leaf_clump_mesh(2.9, 0.50, 0.48, 6, 10, 0.16), leaf_mid, Vector3(0, 1.75, 0))
			_mesh_part(tree, "PuffTop", StylizedMeshKit.build_leaf_clump_mesh(4.3, 0.36, 0.40, 6, 9, 0.18), leaf_hi, Vector3(0, 2.22, 0))
		_:
			# Big Tree Variant 1 ("oak"): Broad storybook oak with curved buttressed trunk, 3 boughs & 6 layered wind-swaying leaf clusters
			_mesh_part(tree, "Trunk", StylizedMeshKit.build_curved_trunk_mesh(0.42, 0.22, 2.35, 0.18, 0.06, 9), trunk_mat, Vector3.ZERO)
			_mesh_part(tree, "BranchL", StylizedMeshKit.build_curved_trunk_mesh(0.16, 0.08, 1.15, 0.14, 0.04, 7), trunk_mat, Vector3(0.02, 1.75, 0.02), Vector3(8, 0, 42))
			_mesh_part(tree, "BranchR", StylizedMeshKit.build_curved_trunk_mesh(0.15, 0.075, 1.10, -0.12, -0.04, 7), trunk_mat, Vector3(0.12, 1.82, 0.02), Vector3(-10, 0, -38))
			_mesh_part(tree, "BranchBack", StylizedMeshKit.build_curved_trunk_mesh(0.13, 0.07, 0.95, 0.05, -0.10, 7), trunk_mat, Vector3(0.06, 1.90, -0.05), Vector3(-34, 0, 6))
			_mesh_part(tree, "CanopyCore", StylizedMeshKit.build_leaf_clump_mesh(1.1, 1.32, 1.05, 7, 12, 0.20), leaf_dark, Vector3(0.06, 2.95, 0.0))
			_mesh_part(tree, "CanopyCrown", StylizedMeshKit.build_leaf_clump_mesh(2.7, 0.98, 0.84, 7, 11, 0.22), leaf_hi, Vector3(0.24, 3.76, -0.10))
			_mesh_part(tree, "CanopyWest", StylizedMeshKit.build_leaf_clump_mesh(3.9, 0.96, 0.82, 6, 11, 0.20), leaf_mid, Vector3(-0.88, 2.70, 0.34))
			_mesh_part(tree, "CanopyEast", StylizedMeshKit.build_leaf_clump_mesh(5.2, 0.92, 0.78, 6, 11, 0.20), leaf_mid, Vector3(0.88, 2.66, 0.26))
			_mesh_part(tree, "CanopyBack", StylizedMeshKit.build_leaf_clump_mesh(6.4, 0.88, 0.76, 6, 10, 0.19), leaf_dark, Vector3(-0.18, 2.98, -0.78))
			_mesh_part(tree, "CanopyAccent", StylizedMeshKit.build_leaf_clump_mesh(7.8, 0.64, 0.56, 6, 10, 0.22), leaf_hi, Vector3(-0.42, 3.55, 0.42))

	var body := StaticBody3D.new()
	body.collision_layer = 32
	body.collision_mask = 0
	var col := CollisionShape3D.new()
	var cyl_shape := CylinderShape3D.new()
	cyl_shape.radius = 0.26 if is_small else 0.44
	cyl_shape.height = 1.6 if is_small else 2.2
	col.shape = cyl_shape
	col.position = Vector3(0, 0.8 if is_small else 1.1, 0)
	body.add_child(col)
	tree.add_child(body)

	# Camera-fade occluder (layer 16)
	var cam_occ_body := StaticBody3D.new()
	cam_occ_body.collision_layer = 16
	cam_occ_body.collision_mask = 0
	cam_occ_body.set_meta("occluder_root", tree)
	var trunk_occ := CollisionShape3D.new()
	var trunk_sph := CylinderShape3D.new()
	trunk_sph.radius = 0.28 if is_small else 0.46
	trunk_sph.height = 1.6 if is_small else 2.2
	trunk_occ.shape = trunk_sph
	trunk_occ.position = Vector3(0, 0.8 if is_small else 1.1, 0)
	cam_occ_body.add_child(trunk_occ)
	var canopy_col := CollisionShape3D.new()
	var canopy_sph := SphereShape3D.new()
	canopy_sph.radius = 1.05 if is_small else 1.78
	canopy_col.shape = canopy_sph
	canopy_col.position = Vector3(0, 1.75 if is_small else 2.90, 0)
	cam_occ_body.add_child(canopy_col)
	tree.add_child(cam_occ_body)

	tree.scale = Vector3.ONE * scale_factor
	return tree


static func build_shrub_variant(variant_idx: int = 0, scale_s: float = 1.0, color: Color = Color("#2D6B37")) -> Node3D:
	var shrub := Node3D.new()
	shrub.name = "Shrub3D_%d" % variant_idx
	var m_dark := create_foliage_wind_material(color.darkened(0.22), color.lightened(0.12), 0.055, 0.7)
	var m_hi := create_foliage_wind_material(color, color.lightened(0.24), 0.068, 0.65)
	_add_contact_shadow(shrub, 0.48 * scale_s, 0.22)

	match variant_idx % 3:
		1:
			# Fern / woodland rosette
			for i in range(5):
				var ang := float(i) * (TAU / 5.0)
				var frond := _mesh_part(shrub, "Frond_%d" % i, StylizedMeshKit.build_leaf_clump_mesh(float(i) + 0.5, 0.34, 0.16, 5, 8, 0.16), m_hi if i % 2 == 0 else m_dark, Vector3(cos(ang) * 0.22, 0.20, sin(ang) * 0.22), Vector3(-16, rad_to_deg(-ang), 0), Vector3(1.2, 0.75, 0.7))
				frond.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		2:
			# Flowering garden shrub
			_mesh_part(shrub, "BushBase", StylizedMeshKit.build_leaf_clump_mesh(3.3, 0.44, 0.36, 6, 9, 0.20), m_dark, Vector3(0, 0.24, 0))
			_mesh_part(shrub, "BushTop", StylizedMeshKit.build_leaf_clump_mesh(4.9, 0.32, 0.28, 6, 8, 0.20), m_hi, Vector3(0.14, 0.38, -0.10))
			var fl_m := _mat(Color("#FF78A0"), 0.45, 0.0, Color("#FF78A0"), 0.15)
			for fp in [Vector3(-0.20, 0.42, 0.24), Vector3(0.24, 0.46, 0.18), Vector3(0.05, 0.52, -0.16), Vector3(-0.18, 0.32, -0.22)]:
				_mesh_part(shrub, "Blossom", _sph(0.065, 0.11, 5, 7), fl_m, fp, Vector3.ZERO, Vector3.ONE, 0.0, false)
		_:
			# Berry woodland bush
			_mesh_part(shrub, "BushMain", StylizedMeshKit.build_leaf_clump_mesh(1.8, 0.46, 0.38, 6, 10, 0.22), m_dark, Vector3(0, 0.26, 0))
			_mesh_part(shrub, "BushSide", StylizedMeshKit.build_leaf_clump_mesh(2.4, 0.30, 0.26, 5, 8, 0.20), m_hi, Vector3(0.26, 0.20, 0.14))
			var ber := _mat(Color("#F2A62E"), 0.42)
			for bp in [Vector3(-0.22, 0.38, 0.28), Vector3(0.18, 0.44, 0.24), Vector3(0.32, 0.26, 0.26)]:
				_mesh_part(shrub, "Berry", _sph(0.055, 0.10, 4, 6), ber, bp, Vector3.ZERO, Vector3.ONE, 0.0, false)

	shrub.scale = Vector3.ONE * scale_s
	return shrub


static func build_village_cottage(
	roof_color: Color = Color("#4A3586"),
	wall_color: Color = Color("#E3DFD7"),
	with_owl_sign: bool = false,
	style: String = ""
) -> Node3D:
	var cottage_style := style if not style.is_empty() else ("academy" if with_owl_sign else "garden_cottage")
	var house := Node3D.new()
	house.name = "Cottage3D_%s" % cottage_style
	var wall_m := _mat(wall_color, 0.80)
	var roof_m := _mat(roof_color, 0.62)
	var roof_shingle_m := _mat(roof_color.darkened(0.18), 0.66)
	var timber_m := _mat(Color("#7A4D2A"), 0.74)
	var dark_timber_m := _mat(Color("#5C371C"), 0.78)
	var wood_door_m := _mat(Color("#8E5B32"), 0.68)
	var stone_step_m := _mat(Color("#4E5A6D"), 0.84)
	var stone_light_m := _mat(Color("#697589"), 0.78)
	var brick_m := _mat(Color("#9A5745"), 0.82)
	var brass_m := _mat(Color("#E8B63E"), 0.30, 0.75)
	var glass_dark_m := _mat(Color("#2D4058"), 0.25, 0.1)
	var window_glow := _mat(Color("#FFE088"), 0.22, 0.0, Color("#FFCE5C"), 0.78)
	var vine_m := create_foliage_wind_material(Color("#2B6127"), Color("#5EA138"), 0.035, 1.2)
	var barrel_m := _mat(Color("#84532E"), 0.74)
	var iron_m := _mat(Color("#343C48"), 0.50, 0.60)
	var shutter_color := roof_color.darkened(0.08)
	var shutter_m := _mat(shutter_color, 0.68)

	_add_contact_shadow(house, 3.65, 0.28)

	# Slate-Blue Stone Foundation & Front Steps
	_mesh_part(house, "FoundationBase", _box(Vector3(4.74, 0.28, 4.44)), stone_step_m, Vector3(0, 0.14, 0))
	_mesh_part(house, "FoundationLedge", _box(Vector3(4.52, 0.14, 4.22)), stone_light_m, Vector3(0, 0.34, 0))

	# Main Cream Stucco Body + Steep Triangular Plaster Gable Front/Back
	_mesh_part(house, "Walls", _box(Vector3(4.22, 2.34, 3.96)), wall_m, Vector3(0, 1.54, 0))
	_mesh_part(house, "GableWall", StylizedMeshKit.build_gable_prism_mesh(4.22, 2.28, 3.96), wall_m, Vector3(0, 2.71, 0))

	# Crisp Tudor Half-Timber Frame: Corner Posts, Middle Studs, Horizontal & Eave Beams
	for cx in [-2.08, 2.08]:
		for cz in [-1.96, 1.96]:
			_mesh_part(house, "CornerPost", _box(Vector3(0.22, 2.42, 0.22)), timber_m, Vector3(cx, 1.56, cz))
	for sx in [-1.26, 1.26]:
		_mesh_part(house, "FrontStud", _box(Vector3(0.14, 2.34, 0.15)), timber_m, Vector3(sx, 1.54, 1.98))
		_mesh_part(house, "BackStud", _box(Vector3(0.14, 2.34, 0.15)), timber_m, Vector3(sx, 1.54, -1.98))
	for sz in [-0.95, 0.0, 0.95]:
		_mesh_part(house, "SideStudL", _box(Vector3(0.15, 2.34, 0.14)), timber_m, Vector3(-2.10, 1.54, sz))
		_mesh_part(house, "SideStudR", _box(Vector3(0.15, 2.34, 0.14)), timber_m, Vector3(2.10, 1.54, sz))
	_mesh_part(house, "MidBeamF", _box(Vector3(4.36, 0.16, 0.18)), timber_m, Vector3(0, 2.18, 1.98))
	_mesh_part(house, "MidBeamB", _box(Vector3(4.36, 0.16, 0.18)), timber_m, Vector3(0, 2.18, -1.98))
	_mesh_part(house, "MidBeamL", _box(Vector3(0.18, 0.16, 4.14)), timber_m, Vector3(-2.10, 2.18, 0))
	_mesh_part(house, "MidBeamR", _box(Vector3(0.18, 0.16, 4.14)), timber_m, Vector3(2.10, 2.18, 0))
	_mesh_part(house, "EaveBeamF", _box(Vector3(4.42, 0.19, 0.20)), timber_m, Vector3(0, 2.71, 1.98))
	_mesh_part(house, "EaveBeamB", _box(Vector3(4.42, 0.19, 0.20)), timber_m, Vector3(0, 2.71, -1.98))

	# Gable Half-Timber Braces
	for gz in [1.98, -1.98]:
		_mesh_part(house, "GableKingPost", _box(Vector3(0.15, 2.18, 0.15)), timber_m, Vector3(0, 3.76, gz))
		_mesh_part(house, "GableBraceL", _box(Vector3(0.14, 1.74, 0.14)), timber_m, Vector3(-0.62, 3.36, gz), Vector3(0, 0, -40))
		_mesh_part(house, "GableBraceR", _box(Vector3(0.14, 1.74, 0.14)), timber_m, Vector3(0.62, 3.36, gz), Vector3(0, 0, 40))

	# Real Multi-Tiered Stepped Shingle Roof + Ridge Cap + Bargeboards (no flat triangle!)
	_mesh_part(house, "MainRoof", StylizedMeshKit.build_shingle_roof_mesh(4.96, 2.58, 4.68, 5), roof_m, Vector3(0, 2.66, 0))
	_mesh_part(house, "RoofRidgeCap", _box(Vector3(0.28, 0.26, 4.76)), roof_shingle_m, Vector3(0, 5.26, 0))
	for bz in [2.30, -2.30]:
		_mesh_part(house, "BargeboardL", _box(Vector3(0.20, 3.66, 0.24)), timber_m, Vector3(-1.26, 3.96, bz), Vector3(0, 0, -44))
		_mesh_part(house, "BargeboardR", _box(Vector3(0.20, 3.66, 0.24)), timber_m, Vector3(1.26, 3.96, bz), Vector3(0, 0, 44))

	# Stone & Brick Chimney with Cap + Gentle Smoke Plume
	_mesh_part(house, "ChimneyBase", _box(Vector3(0.66, 1.48, 0.66)), stone_light_m, Vector3(1.25, 4.65, -0.95))
	_mesh_part(house, "ChimneyFlue", _box(Vector3(0.54, 0.56, 0.54)), brick_m, Vector3(1.25, 5.56, -0.95))
	_mesh_part(house, "ChimneyCap", _box(Vector3(0.70, 0.12, 0.70)), stone_step_m, Vector3(1.25, 5.88, -0.95))
	var smoke := CPUParticles3D.new()
	smoke.name = "ChimneySmoke"
	smoke.add_to_group("quality_particles")
	smoke.set_meta("base_amount", 6)
	smoke.position = Vector3(1.25, 6.02, -0.95)
	var gq := SettingsManager.graphics_quality
	smoke.amount = 6 if gq == "high" else (3 if gq == "medium" else 0)
	smoke.visible = gq != "low"
	smoke.emitting = gq != "low"
	smoke.lifetime = 2.6
	smoke.direction = Vector3(0.22, 1.0, 0.12)
	smoke.spread = 16.0
	smoke.gravity = Vector3(0.08, 0.18, 0.04)
	smoke.initial_velocity_min = 0.45
	smoke.initial_velocity_max = 0.72
	smoke.scale_amount_min = 0.22
	smoke.scale_amount_max = 0.52
	smoke.mesh = _sph(0.45, 0.75, 5, 6)
	var smoke_mat := StandardMaterial3D.new()
	smoke_mat.albedo_color = Color(0.95, 0.94, 0.96, 0.34)
	smoke_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smoke_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smoke.material_override = smoke_mat
	house.add_child(smoke)

	# Round Leaded Attic Gable Window + Hanging Gable Warm Lantern
	_mesh_part(house, "AtticRim", _cyl(0.44, 0.44, 0.18, 14), timber_m, Vector3(0, 3.92, 1.99), Vector3(90, 0, 0))
	_mesh_part(house, "AtticGlass", _cyl(0.33, 0.33, 0.20, 14), window_glow if cottage_style == "academy" else glass_dark_m, Vector3(0, 3.92, 2.00), Vector3(90, 0, 0))
	_mesh_part(house, "AtticMullionH", _box(Vector3(0.62, 0.055, 0.22)), dark_timber_m, Vector3(0, 3.92, 2.01))
	_mesh_part(house, "AtticMullionV", _box(Vector3(0.055, 0.62, 0.22)), dark_timber_m, Vector3(0, 3.92, 2.01))
	_mesh_part(house, "GableLanternChain", _cyl(0.02, 0.02, 0.44, 6), iron_m, Vector3(0, 4.92, 2.42))
	_mesh_part(house, "GableLanternCap", _cyl(0.04, 0.18, 0.12, 4), iron_m, Vector3(0, 4.68, 2.42), Vector3(0, 45, 0))
	_mesh_part(house, "GableLanternGlow", _sph(0.11, 0.22, 6, 8), window_glow, Vector3(0, 4.54, 2.42), Vector3.ZERO, Vector3.ONE, 0.0, false)

	# Slate-Blue Stone Entry Stairs + Arched Oak Door Frame & Recessed Door
	_mesh_part(house, "StepLow", _box(Vector3(1.76, 0.16, 0.94)), stone_step_m, Vector3(0, 0.08, 2.40))
	_mesh_part(house, "StepMid", _box(Vector3(1.50, 0.16, 0.66)), stone_light_m, Vector3(0, 0.24, 2.24))
	_mesh_part(house, "DoorJambL", _box(Vector3(0.18, 1.64, 0.24)), timber_m, Vector3(-0.56, 1.18, 2.00))
	_mesh_part(house, "DoorJambR", _box(Vector3(0.18, 1.64, 0.24)), timber_m, Vector3(0.56, 1.18, 2.00))
	_mesh_part(house, "DoorArch", _torus(0.46, 0.63), timber_m, Vector3(0, 1.88, 2.00), Vector3(90, 0, 0))
	_mesh_part(house, "DoorPanel", _box(Vector3(0.96, 1.58, 0.15)), wood_door_m, Vector3(0, 1.16, 1.94))
	_mesh_part(house, "DoorBrace", _box(Vector3(0.86, 0.11, 0.17)), dark_timber_m, Vector3(0, 1.46, 1.96))
	_mesh_part(house, "DoorRing", _sph(0.06), brass_m, Vector3(0.28, 1.14, 2.04))

	# Front Flanking Windows + Shutters + Flower Boxes
	for fx: float in [-1.52, 1.52]:
		_mesh_part(house, "FrontWinFrame", _box(Vector3(0.64, 0.72, 0.16)), timber_m, Vector3(fx, 1.48, 2.00))
		_mesh_part(house, "FrontWinGlass", _box(Vector3(0.46, 0.54, 0.18)), window_glow, Vector3(fx, 1.48, 2.01))
		_mesh_part(house, "FrontWinBox", _box(Vector3(0.72, 0.16, 0.24)), dark_timber_m, Vector3(fx, 1.06, 2.10))
		_mesh_part(house, "FrontWinPlant", StylizedMeshKit.build_leaf_clump_mesh(fx * 1.7, 0.26, 0.16, 5, 7, 0.18), vine_m, Vector3(fx, 1.18, 2.12))
		var bloom_c := _mat(Color("#FF79A8") if fx < 0.0 else Color("#FFD54A"), 0.42)
		for bi: float in [-0.14, 0.0, 0.14]:
			_mesh_part(house, "WinBloom", StylizedMeshKit.build_flower_bloom_mesh(5, 0.075), bloom_c, Vector3(fx + bi, 1.24, 2.16), Vector3(22, 0, 0), Vector3.ONE, 0.0, false)

	# Side Arched Windows with Wooden Shutters & Warm Glow
	for sx: float in [-2.14, 2.14]:
		for sz: float in [-0.74, 0.74]:
			_mesh_part(house, "SideWinFrame", _box(Vector3(0.16, 0.84, 0.64)), timber_m, Vector3(sx, 1.48, sz))
			_mesh_part(house, "SideWinGlass", _box(Vector3(0.18, 0.64, 0.44)), window_glow, Vector3(sx, 1.48, sz))
			_mesh_part(house, "ShutterA", _box(Vector3(0.12, 0.72, 0.16)), shutter_m, Vector3(sx, 1.48, sz - 0.38))
			_mesh_part(house, "ShutterB", _box(Vector3(0.12, 0.72, 0.16)), shutter_m, Vector3(sx, 1.48, sz + 0.38))

	# Front Flanking Wooden Barrel Planters with Lush Shrubs
	for bx: float in [-1.26, 1.26]:
		_mesh_part(house, "PorchBarrel", _cyl(0.24, 0.22, 0.56, 10), barrel_m, Vector3(bx, 0.28, 2.38))
		_mesh_part(house, "BarrelHoopT", _torus(0.22, 0.25), iron_m, Vector3(bx, 0.44, 2.38))
		_mesh_part(house, "BarrelHoopB", _torus(0.22, 0.25), iron_m, Vector3(bx, 0.14, 2.38))
		_mesh_part(house, "BarrelPlant", StylizedMeshKit.build_leaf_clump_mesh(bx * 2.0, 0.34, 0.28, 5, 8, 0.20), vine_m, Vector3(bx, 0.68, 2.38))

	# Distinct Architectural Silhouettes per Building Role
	match cottage_style:
		"academy":
			# Tall Half-Timbered Clocktower / Belltower + Purple Spire + Golden Clock Face
			_mesh_part(house, "ClockTowerStone", _box(Vector3(1.78, 1.15, 1.78)), stone_light_m, Vector3(-2.42, 0.58, -0.85))
			_mesh_part(house, "ClockTowerBase", _box(Vector3(1.68, 4.15, 1.68)), wall_m, Vector3(-2.42, 3.22, -0.85))
			for tx in [-3.24, -1.60]:
				for tz in [-1.67, -0.03]:
					_mesh_part(house, "TowerPost", _box(Vector3(0.17, 4.30, 0.17)), timber_m, Vector3(tx, 3.22, tz))
			_mesh_part(house, "TowerBandMid", _box(Vector3(1.78, 0.15, 1.78)), timber_m, Vector3(-2.42, 3.35, -0.85))
			_mesh_part(house, "TowerBandTop", _box(Vector3(1.86, 0.18, 1.86)), timber_m, Vector3(-2.42, 5.25, -0.85))
			_mesh_part(house, "ClockTowerSpire", _cyl(0.06, 1.42, 2.35, 4), roof_m, Vector3(-2.42, 6.42, -0.85), Vector3(0, 45, 0))
			_mesh_part(house, "SpireFinial", _sph(0.14), brass_m, Vector3(-2.42, 7.64, -0.85))
			_mesh_part(house, "ClockFace", _cyl(0.40, 0.40, 0.14, 14), brass_m, Vector3(-2.42, 4.54, 0.01), Vector3(90, 0, 0))
			_mesh_part(house, "ClockInner", _cyl(0.30, 0.30, 0.16, 14), wall_m, Vector3(-2.42, 4.54, 0.02), Vector3(90, 0, 0))
			_mesh_part(house, "AcademySign", _cyl(0.45, 0.45, 0.15, 14), brass_m, Vector3(0, 2.46, 2.04), Vector3(90, 0, 0))
			_mesh_part(house, "AcademyCrest", _sph(0.14), _mat(Color("#5ED6FF"), 0.15, 0.1, Color("#4AC8FF"), 1.25), Vector3(0, 2.46, 2.10), Vector3.ZERO, Vector3.ONE, 0.0, false)
			# Outdoor Library Bookshelf & Nameplate Banner on Right Porch
			_mesh_part(house, "ShelfFrame", _box(Vector3(0.92, 1.28, 0.34)), dark_timber_m, Vector3(2.38, 0.64, 1.42), Vector3(0, -18, 0))
			for si in [0.42, 0.78]:
				_mesh_part(house, "BooksRow", _box(Vector3(0.78, 0.24, 0.24)), _mat(Color("#3C6BC4") if si < 0.6 else Color("#C8524A"), 0.60), Vector3(2.38, si, 1.44), Vector3(0, -18, 0))
			var owl_lbl := Label3D.new()
			owl_lbl.name = "AcademyNameplate"
			owl_lbl.text = "Professor Owl's Academy"
			owl_lbl.font_size = 28
			owl_lbl.pixel_size = 0.011
			owl_lbl.outline_size = 6
			owl_lbl.modulate = Color("#FFEAB8")
			owl_lbl.outline_modulate = Color("#2A1A10")
			owl_lbl.position = Vector3(0, 3.28, 2.12)
			house.add_child(owl_lbl)
		"garden_cottage":
			# Coral-Red Roof Garden Cottage with Climbing Roof Ivy, Side Wing & Flower Garden
			var terra_m := _mat(Color("#B85038"), 0.64)
			_mesh_part(house, "AnnexWalls", _box(Vector3(1.88, 1.98, 2.48)), wall_m, Vector3(-2.68, 1.26, -0.35))
			_mesh_part(house, "AnnexRoof", StylizedMeshKit.build_shingle_roof_mesh(2.24, 1.40, 2.78, 3), terra_m, Vector3(-2.68, 2.20, -0.35))
			_mesh_part(house, "AnnexBeam", _box(Vector3(1.96, 0.14, 2.56)), timber_m, Vector3(-2.68, 2.22, -0.35))
			# Climbing roof ivy draping over coral shingles (matching reference center cottage)
			for iv in [Vector3(-0.75, 4.35, 1.15), Vector3(-1.35, 3.65, 1.38), Vector3(0.82, 4.10, 0.85)]:
				_mesh_part(house, "RoofIvy", StylizedMeshKit.build_leaf_clump_mesh(iv.x * 3.0, 0.56, 0.24, 5, 8, 0.22), vine_m, iv, Vector3(0, 0, 26))
			_mesh_part(house, "MailboxPost", _cyl(0.055, 0.065, 0.85, 6), timber_m, Vector3(1.92, 0.42, 2.48))
			_mesh_part(house, "MailboxBody", _box(Vector3(0.28, 0.24, 0.42)), _mat(Color("#4D7ED9"), 0.55), Vector3(1.92, 0.92, 2.48))
		"supply_post":
			# Explorer Supply Workshop with Whimsical Giant Oak Barrel Annex + Striped Awning
			var awning_a := _mat(Color("#88469B"), 0.68)
			var awning_b := _mat(Color("#F0E4CC"), 0.72)
			_mesh_part(house, "SupplyCanopyA", _box(Vector3(3.48, 0.14, 1.28)), awning_a, Vector3(0, 2.18, 2.48), Vector3(14, 0, 0))
			for ax in [-1.15, 0.0, 1.15]:
				_mesh_part(house, "AwningStripe", _box(Vector3(0.48, 0.16, 1.30)), awning_b, Vector3(ax, 2.19, 2.48), Vector3(14, 0, 0))
			for px in [-1.54, 1.54]:
				_mesh_part(house, "SupplyPost", _cyl(0.09, 0.11, 2.12, 8), timber_m, Vector3(px, 1.06, 2.98))
			# Whimsical Giant Oak Barrel Wing (inspired by reference upper-right barrel building!)
			_mesh_part(house, "GiantBarrelBody", _cyl(1.12, 1.12, 2.25, 14), barrel_m, Vector3(-2.75, 1.48, -0.35), Vector3(90, 0, 0))
			_mesh_part(house, "GiantBarrelHoopF", _torus(1.08, 1.17), iron_m, Vector3(-2.75, 1.48, 0.48), Vector3(90, 0, 0))
			_mesh_part(house, "GiantBarrelHoopB", _torus(1.08, 1.17), iron_m, Vector3(-2.75, 1.48, -1.18), Vector3(90, 0, 0))
			_mesh_part(house, "BarrelDoor", _cyl(0.42, 0.42, 0.16, 12), dark_timber_m, Vector3(-2.75, 1.18, 0.78), Vector3(90, 0, 0))
			_mesh_part(house, "SupplySignBoard", _box(Vector3(1.38, 0.42, 0.10)), _mat(Color("#C9995A"), 0.65), Vector3(0, 2.48, 2.04))
			for lz in [0.0, 0.22]:
				_mesh_part(house, "FirewoodLog", _cyl(0.11, 0.11, 0.72, 7), timber_m, Vector3(2.38, 0.14 + lz, 0.85), Vector3(90, 0, 0))

	# Solid architecture collider on layers 32 (player) + 64 (camera collision)
	var body := StaticBody3D.new()
	body.collision_layer = 32 | 64
	body.collision_mask = 0
	var col := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = Vector3(4.8, 3.6, 4.4)
	col.shape = box_shape
	col.position = Vector3(0, 1.8, 0)
	body.add_child(col)
	house.add_child(body)

	# Camera-fade occluder (layer 16)
	var house_occ_body := StaticBody3D.new()
	house_occ_body.collision_layer = 16
	house_occ_body.collision_mask = 0
	house_occ_body.set_meta("occluder_root", house)
	var house_occ_col := CollisionShape3D.new()
	var house_occ_box := BoxShape3D.new()
	house_occ_box.size = Vector3(5.6, 5.4, 5.4)
	house_occ_col.shape = house_occ_box
	house_occ_col.position = Vector3(0, 2.6, 0)
	house_occ_body.add_child(house_occ_col)
	house.add_child(house_occ_body)
	StylizedMeshKit.batch_static_meshes(house)
	return house


static func build_fountain() -> Node3D:
	var f := FountainController.new()
	f.name = "VillageFountain3D"
	var stone := _mat(Color("#767D8C"), 0.78)
	var rim := _mat(Color("#A4ACB9"), 0.64)
	var wet_floor := _mat(Color("#244864"), 0.42)
	var gold := _mat(Color("#EBBA3D"), 0.28, 0.72)

	var basin_water_mat := create_stylized_water_material(Color(0.18, 0.76, 0.94, 0.82), true)
	var top_water_mat := create_stylized_water_material(Color(0.28, 0.84, 0.98, 0.84), true)
	f.water_materials = [basin_water_mat, top_water_mat]

	var jet_mat := ShaderMaterial.new()
	jet_mat.shader = load("res://shaders/stylized_water_jet.gdshader") as Shader

	_add_contact_shadow(f, 2.72, 0.28)
	_mesh_part(f, "StepBase", _cyl(2.60, 2.76, 0.16, 20), stone, Vector3(0, 0.08, 0))

	# Real hollow octagonal/circular stone basin wall (built from 16 interlocking curved segments + deep wet floor)
	_mesh_part(f, "BasinWetFloor", _cyl(2.12, 2.18, 0.18, 20), wet_floor, Vector3(0, 0.24, 0))
	var wall_segs := 16
	for i in range(wall_segs):
		var ang := (float(i) / float(wall_segs)) * TAU
		var wall_r := 2.18
		var seg_pos := Vector3(cos(ang) * wall_r, 0.44, sin(ang) * wall_r)
		_mesh_part(f, "BasinWall_%d" % i, _box(Vector3(0.30, 0.48, 0.94)), stone, seg_pos, Vector3(0, rad_to_deg(-ang), 0))
	_mesh_part(f, "RimTorus", _torus(1.98, 2.34), rim, Vector3(0, 0.68, 0))

	# Center sculpted column, upper bowl & rotating crystal finial
	_mesh_part(f, "CenterPillar", _cyl(0.34, 0.56, 1.72, 14), stone, Vector3(0, 0.94, 0))
	_mesh_part(f, "GoldBand", _torus(0.37, 0.44), gold, Vector3(0, 1.25, 0))
	_mesh_part(f, "TopBowlRim", _torus(0.76, 0.94), rim, Vector3(0, 1.88, 0))
	_mesh_part(f, "TopBowl", _cyl(0.90, 0.34, 0.36, 16), stone, Vector3(0, 1.74, 0))

	var crystal_pivot := Node3D.new()
	crystal_pivot.name = "CrystalFinialPivot"
	crystal_pivot.position = Vector3(0, 2.26, 0)
	f.add_child(crystal_pivot)
	var cryst_mat := _mat(Color("#54DEFF"), 0.14, 0.1, Color("#4AC8FF"), 1.3)
	_mesh_part(crystal_pivot, "CrystalFinial", _cyl(0.03, 0.20, 0.56, 6), cryst_mat, Vector3(0, 0.0, 0))
	f.crystal_node = crystal_pivot

	# Animated water surfaces (subdivided plane disks for smooth vertex ripples)
	var lower_water_mesh := _cyl(2.04, 2.04, 0.04, 24)
	_mesh_part(f, "WaterSurface", lower_water_mesh, basin_water_mat, Vector3(0, 0.54, 0), Vector3.ZERO, Vector3.ONE, 0.0, false)
	_mesh_part(f, "TopBowlWater", _cyl(0.80, 0.80, 0.04, 18), top_water_mat, Vector3(0, 1.88, 0), Vector3.ZERO, Vector3.ONE, 0.0, false)

	# Real 3D arching water jets (top crystal spout -> upper bowl, and upper bowl -> main basin)
	var upper_jet_mesh := StylizedMeshKit.build_water_jet_arc_mesh(0.08, 0.64, 2.15, 2.48, 1.88, 0.048, 10)
	var lower_jet_mesh := StylizedMeshKit.build_water_jet_arc_mesh(0.78, 1.56, 1.88, 2.04, 0.54, 0.068, 12)
	for ji in range(6):
		var rot_y := float(ji) * 60.0
		var uj := _mesh_part(f, "UpperJet_%d" % ji, upper_jet_mesh, jet_mat, Vector3.ZERO, Vector3(0, rot_y, 0), Vector3.ONE, 0.0, false)
		var lj := _mesh_part(f, "LowerJet_%d" % ji, lower_jet_mesh, jet_mat, Vector3.ZERO, Vector3(0, rot_y + 30.0, 0), Vector3.ONE, 0.0, false)
		f.jet_nodes.append(uj)
		f.jet_nodes.append(lj)

	# 1. Upward Plume Spray at crystal spout
	var plume := CPUParticles3D.new()
	plume.name = "FountainPlume"
	plume.position = Vector3(0, 2.38, 0)
	plume.lifetime = 0.72
	plume.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	plume.emission_sphere_radius = 0.12
	plume.direction = Vector3(0, 1, 0)
	plume.spread = 28.0
	plume.gravity = Vector3(0, -6.2, 0)
	plume.initial_velocity_min = 1.4
	plume.initial_velocity_max = 2.3
	plume.scale_amount_min = 0.04
	plume.scale_amount_max = 0.075
	plume.mesh = _sph(0.5, 1.0, 5, 6)
	plume.material_override = _mat(Color("#D6F6FF"), 0.18, 0.0, Color("#8CE6FF"), 0.7)
	f.add_child(plume)
	f.plume_particles = plume

	# 2. Ring Splash Droplets where lower jets hit main basin surface
	var splash := CPUParticles3D.new()
	splash.name = "FountainBasinSplash"
	splash.position = Vector3(0, 0.58, 0)
	splash.lifetime = 0.58
	splash.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	splash.emission_ring_radius = 1.56
	splash.emission_ring_inner_radius = 1.32
	splash.emission_ring_height = 0.04
	splash.direction = Vector3(0, 1, 0)
	splash.spread = 48.0
	splash.gravity = Vector3(0, -5.8, 0)
	splash.initial_velocity_min = 0.9
	splash.initial_velocity_max = 1.65
	splash.scale_amount_min = 0.035
	splash.scale_amount_max = 0.07
	splash.mesh = _sph(0.5, 1.0, 4, 6)
	splash.material_override = _mat(Color("#E6FAFF"), 0.15, 0.0, Color("#9AEBFF"), 0.65)
	f.add_child(splash)
	f.splash_particles = splash

	# 3. Soft Mist Shimmer floating over basin
	var mist := CPUParticles3D.new()
	mist.name = "FountainMist"
	mist.position = Vector3(0, 0.75, 0)
	mist.lifetime = 1.45
	mist.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	mist.emission_ring_radius = 1.65
	mist.emission_ring_inner_radius = 0.45
	mist.emission_ring_height = 0.20
	mist.direction = Vector3(0, 1, 0)
	mist.gravity = Vector3(0, 0.25, 0)
	mist.initial_velocity_min = 0.15
	mist.initial_velocity_max = 0.40
	mist.scale_amount_min = 0.16
	mist.scale_amount_max = 0.30
	mist.mesh = _sph(0.5, 0.7, 5, 6)
	var mist_mat := StandardMaterial3D.new()
	mist_mat.albedo_color = Color(0.84, 0.96, 1.0, 0.22)
	mist_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mist_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mist.material_override = mist_mat
	f.add_child(mist)
	f.mist_particles = mist

	var body := StaticBody3D.new()
	body.collision_layer = 32
	body.collision_mask = 0
	var col := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 2.40
	cyl.height = 1.6
	col.shape = cyl
	col.position = Vector3(0, 0.8, 0)
	body.add_child(col)
	f.add_child(body)
	StylizedMeshKit.batch_static_meshes(f)
	return f


static func build_lamppost() -> Node3D:
	var lamp := Node3D.new()
	lamp.name = "LampPost3D"
	var timber := _mat(Color("#6E4423"), 0.78)
	var dark_wood := _mat(Color("#4E2E16"), 0.82)
	var iron := _mat(Color("#2D3442"), 0.45, 0.60)
	var glow := _mat(Color("#FFE48F"), 0.1, 0.0, Color("#FFCF58"), 1.65)

	_add_contact_shadow(lamp, 0.36, 0.24)
	_mesh_part(lamp, "TimberPost", _box(Vector3(0.22, 2.48, 0.22)), timber, Vector3(0, 1.24, 0))
	_mesh_part(lamp, "PostBase", _box(Vector3(0.32, 0.26, 0.32)), dark_wood, Vector3(0, 0.13, 0))
	_mesh_part(lamp, "BracketArm", _box(Vector3(0.68, 0.14, 0.14)), timber, Vector3(0.28, 2.42, 0))
	_mesh_part(lamp, "BracketBrace", _box(Vector3(0.12, 0.56, 0.12)), dark_wood, Vector3(0.20, 2.18, 0), Vector3(0, 0, -45))
	_mesh_part(lamp, "LanternChain", _cyl(0.025, 0.025, 0.22, 6), iron, Vector3(0.54, 2.26, 0))
	_mesh_part(lamp, "LanternCap", _cyl(0.05, 0.24, 0.16, 4), iron, Vector3(0.54, 2.14, 0), Vector3(0, 45, 0))
	_mesh_part(lamp, "Lantern", _box(Vector3(0.24, 0.30, 0.24)), glow, Vector3(0.54, 1.94, 0), Vector3.ZERO, Vector3.ONE, 0.0, false)
	_mesh_part(lamp, "LanternBase", _box(Vector3(0.26, 0.06, 0.26)), iron, Vector3(0.54, 1.78, 0))

	var omni := OmniLight3D.new()
	omni.name = "LanternLight"
	omni.add_to_group("quality_lights")
	omni.position = Vector3(0.54, 1.94, 0)
	omni.light_color = Color("#FFD684")
	omni.light_energy = 0.72
	omni.omni_range = 6.0
	omni.shadow_enabled = false
	omni.visible = (SettingsManager.graphics_quality == "high")
	lamp.add_child(omni)

	var body := StaticBody3D.new()
	body.collision_layer = 32
	body.collision_mask = 0
	var col := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.24
	cyl.height = 2.5
	col.shape = cyl
	col.position = Vector3(0, 1.25, 0)
	body.add_child(col)
	lamp.add_child(body)

	var occ_body := StaticBody3D.new()
	occ_body.collision_layer = 16
	occ_body.collision_mask = 0
	occ_body.set_meta("occluder_root", lamp)
	var occ_col := CollisionShape3D.new()
	var occ_cyl := CylinderShape3D.new()
	occ_cyl.radius = 0.44
	occ_cyl.height = 2.7
	occ_col.shape = occ_cyl
	occ_col.position = Vector3(0.20, 1.35, 0)
	occ_body.add_child(occ_col)
	lamp.add_child(occ_body)
	StylizedMeshKit.batch_static_meshes(lamp)
	return lamp


static func build_haystack() -> Node3D:
	var hs := Node3D.new()
	hs.name = "Haystack3D"
	var straw := _mat(Color("#C8A33E"), 0.86)
	var straw_hi := _mat(Color("#D9B64E"), 0.84)
	_add_contact_shadow(hs, 0.72, 0.22)
	_mesh_part(hs, "HayBase", _cyl(0.56, 0.72, 0.56, 10), straw, Vector3(0, 0.28, 0))
	_mesh_part(hs, "HayCone", _cyl(0.12, 0.58, 0.62, 10), straw_hi, Vector3(0, 0.82, 0))
	return hs


static func build_wooden_bench() -> Node3D:
	var b := Node3D.new()
	b.name = "WoodenBench3D"
	var wood := _mat(Color("#7C4F2C"), 0.74)
	var iron := _mat(Color("#2D3542"), 0.50, 0.55)
	_add_contact_shadow(b, 0.85, 0.24)
	_mesh_part(b, "LegL", _box(Vector3(0.10, 0.45, 0.54)), iron, Vector3(-0.62, 0.22, 0))
	_mesh_part(b, "LegR", _box(Vector3(0.10, 0.45, 0.54)), iron, Vector3(0.62, 0.22, 0))
	_mesh_part(b, "Seat", _box(Vector3(1.56, 0.08, 0.52)), wood, Vector3(0, 0.46, 0.02))
	_mesh_part(b, "BackRest", _box(Vector3(1.56, 0.36, 0.08)), wood, Vector3(0, 0.78, -0.22), Vector3(-12, 0, 0))
	var b_col_body := StaticBody3D.new()
	b_col_body.collision_layer = 32
	b_col_body.collision_mask = 0
	var b_col := CollisionShape3D.new()
	var b_box := BoxShape3D.new()
	b_box.size = Vector3(1.58, 0.95, 0.58)
	b_col.shape = b_box
	b_col.position = Vector3(0, 0.48, 0)
	b_col_body.add_child(b_col)
	b.add_child(b_col_body)
	StylizedMeshKit.batch_static_meshes(b)
	return b


static func build_academy_lectern() -> Node3D:
	var lec := Node3D.new()
	lec.name = "AcademyLectern3D"
	var wood := _mat(Color("#6A4024"), 0.72)
	var gold := _mat(Color("#F0BE3D"), 0.30, 0.70)
	var page := _mat(Color("#F5EBD4"), 0.65)
	var rune := _mat(Color("#54D8FF"), 0.2, 0.0, Color("#4AC8FF"), 1.0)
	_add_contact_shadow(lec, 0.44, 0.25)
	_mesh_part(lec, "Pedestal", _cyl(0.14, 0.26, 0.92, 8), wood, Vector3(0, 0.46, 0))
	_mesh_part(lec, "StandTop", _box(Vector3(0.76, 0.08, 0.54)), wood, Vector3(0, 0.94, 0), Vector3(24, 0, 0))
	_mesh_part(lec, "BookCover", _box(Vector3(0.62, 0.06, 0.42)), _mat(Color("#2E4A8C"), 0.55), Vector3(0, 0.99, 0), Vector3(24, 0, 0))
	_mesh_part(lec, "PageL", _box(Vector3(0.27, 0.05, 0.36)), page, Vector3(-0.15, 1.03, 0.01), Vector3(24, 0, -6))
	_mesh_part(lec, "PageR", _box(Vector3(0.27, 0.05, 0.36)), page, Vector3(0.15, 1.03, 0.01), Vector3(24, 0, 6))
	_mesh_part(lec, "BookBookmark", _box(Vector3(0.06, 0.06, 0.44)), gold, Vector3(0, 1.03, 0.01), Vector3(24, 0, 0))
	_mesh_part(lec, "MagicSpark", _sph(0.06), rune, Vector3(0, 1.24, 0.05), Vector3.ZERO, Vector3.ONE, 0.0, false)
	StylizedMeshKit.batch_static_meshes(lec)
	return lec


static func build_supply_crates() -> Node3D:
	var grp := Node3D.new()
	grp.name = "SupplyCrates3D"
	var wood := _mat(Color("#7D522E"), 0.76)
	var trim := _mat(Color("#52341C"), 0.80)
	var barrel := _mat(Color("#8E5D34"), 0.70)
	var iron := _mat(Color("#3D4654"), 0.48, 0.65)
	_add_contact_shadow(grp, 0.95, 0.25)
	_mesh_part(grp, "CrateLarge", _box(Vector3(0.72, 0.64, 0.72)), wood, Vector3(-0.32, 0.32, 0.0))
	_mesh_part(grp, "CrateRim", _box(Vector3(0.76, 0.10, 0.76)), trim, Vector3(-0.32, 0.58, 0.0))
	_mesh_part(grp, "Barrel", _cyl(0.26, 0.28, 0.78, 12), barrel, Vector3(0.36, 0.39, 0.14))
	_mesh_part(grp, "BarrelBandTop", _torus(0.25, 0.28), iron, Vector3(0.36, 0.62, 0.14))
	_mesh_part(grp, "BarrelBandLow", _torus(0.26, 0.29), iron, Vector3(0.36, 0.18, 0.14))
	StylizedMeshKit.batch_static_meshes(grp)
	return grp


static func build_gateway_arch() -> Node3D:
	var arch := Node3D.new()
	arch.name = "VillageGatewayArch3D"
	var stone := _mat(Color("#6A7280"), 0.82)
	var wood := _mat(Color("#694224"), 0.74)
	var roof := _mat(Color("#C95042"), 0.60)
	var gold := _mat(Color("#EBB93A"), 0.30, 0.70)
	var glow := _mat(Color("#FFE07D"), 0.12, 0.0, Color("#FFCA4A"), 1.35)

	for sx in [-2.15, 2.15]:
		_add_contact_shadow(arch, 0.55, 0.26)
		_mesh_part(arch, "StonePlinth", _box(Vector3(0.78, 0.95, 0.78)), stone, Vector3(sx, 0.47, 0))
		_mesh_part(arch, "WoodPillar", _cyl(0.20, 0.24, 2.85, 8), wood, Vector3(sx, 2.25, 0))
	_mesh_part(arch, "CrossBeam", _box(Vector3(5.20, 0.28, 0.44)), wood, Vector3(0, 3.68, 0))
	_mesh_part(arch, "ArchRoof", StylizedMeshKit.build_shingle_roof_mesh(1.38, 0.72, 5.65, 3), roof, Vector3(0, 3.82, 0), Vector3(0, 90, 0))
	_mesh_part(arch, "CrestPlaque", _box(Vector3(1.85, 0.48, 0.24)), gold, Vector3(0, 3.68, 0.18))
	_mesh_part(arch, "HangingLanternL", _sph(0.14), glow, Vector3(-1.55, 3.35, 0.16), Vector3.ZERO, Vector3.ONE, 0.0, false)
	_mesh_part(arch, "HangingLanternR", _sph(0.14), glow, Vector3(1.55, 3.35, 0.16), Vector3.ZERO, Vector3.ONE, 0.0, false)

	var garland := build_pennant_garland(3.9)
	garland.position = Vector3(0, 3.44, 0.20)
	arch.add_child(garland)

	var body := StaticBody3D.new()
	body.collision_layer = 32 | 64
	body.collision_mask = 0
	for sx in [-2.15, 2.15]:
		var col := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = Vector3(0.85, 3.6, 0.85)
		col.shape = b
		col.position = Vector3(sx, 1.8, 0)
		body.add_child(col)
	arch.add_child(body)
	StylizedMeshKit.batch_static_meshes(arch)
	return arch


static func build_round_watchtower() -> Node3D:
	var tw := Node3D.new()
	tw.name = "RoundWatchtower3D"
	var stone := _mat(Color("#697485"), 0.84)
	var stone_dark := _mat(Color("#4E5766"), 0.88)
	var timber := _mat(Color("#734828"), 0.74)
	var terra := _mat(Color("#C9543B"), 0.60)
	var terra_dark := _mat(Color("#9D3D2A"), 0.66)
	var gold := _mat(Color("#EAB83B"), 0.30, 0.72)
	var door_m := _mat(Color("#84522C"), 0.72)
	var glow := _mat(Color("#FFE08A"), 0.18, 0.0, Color("#FFCA55"), 0.85)

	_add_contact_shadow(tw, 2.15, 0.28)
	_mesh_part(tw, "TowerPlinth", _cyl(1.66, 1.82, 0.42, 14), stone_dark, Vector3(0, 0.21, 0))
	_mesh_part(tw, "TowerWall", _cyl(1.48, 1.56, 2.45, 14), stone, Vector3(0, 1.64, 0))
	_mesh_part(tw, "TimberCollar", _cyl(1.58, 1.56, 0.22, 14), timber, Vector3(0, 2.86, 0))
	# Stepped conical terracotta roof tiles (3 overlapping tiers like reference bottom-right tower!)
	_mesh_part(tw, "ConeTier1", _cyl(1.22, 1.92, 0.68, 14), terra, Vector3(0, 3.24, 0))
	_mesh_part(tw, "ConeTier2", _cyl(0.68, 1.32, 0.68, 14), terra_dark, Vector3(0, 3.82, 0))
	_mesh_part(tw, "ConeTier3", _cyl(0.06, 0.76, 0.72, 14), terra, Vector3(0, 4.44, 0))
	_mesh_part(tw, "Finial", _sph(0.14), gold, Vector3(0, 4.86, 0))
	_mesh_part(tw, "FlagPole", _cyl(0.03, 0.03, 0.62, 6), timber, Vector3(0, 5.14, 0))
	_mesh_part(tw, "TowerFlag", StylizedMeshKit.build_pennant_flag_mesh(0.42, 0.32), _mat(Color("#4E8FE8"), 0.60), Vector3(0.18, 5.38, 0), Vector3(0, 0, 90))
	_mesh_part(tw, "ArchedDoor", _box(Vector3(0.76, 1.24, 0.22)), door_m, Vector3(0, 0.86, 1.48))
	_mesh_part(tw, "DoorFrame", _box(Vector3(0.92, 1.34, 0.18)), stone_dark, Vector3(0, 0.90, 1.44))
	_mesh_part(tw, "SlitWindow", _box(Vector3(0.28, 0.56, 0.18)), glow, Vector3(0, 2.24, 1.46), Vector3.ZERO, Vector3.ONE, 0.0, false)

	var body := StaticBody3D.new()
	body.collision_layer = 32 | 64
	body.collision_mask = 0
	var col := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 1.68
	cyl.height = 3.2
	col.shape = cyl
	col.position = Vector3(0, 1.6, 0)
	body.add_child(col)
	tw.add_child(body)
	StylizedMeshKit.batch_static_meshes(tw)
	return tw


static func build_wooden_cart() -> Node3D:
	var cart := Node3D.new()
	cart.name = "WoodenCart3D"
	var wood := _mat(Color("#86542E"), 0.72)
	var dark_wood := _mat(Color("#5C371C"), 0.78)
	var iron := _mat(Color("#38414E"), 0.48, 0.65)
	var cloth := _mat(Color("#EBD9B7"), 0.82)
	var crate := _mat(Color("#B8884E"), 0.72)
	var leaf_m := create_foliage_wind_material(Color("#3D823A"), Color("#78BD4E"), 0.04, 0.6)
	var fl_m := _mat(Color("#FF82AD"), 0.45)

	_add_contact_shadow(cart, 1.15, 0.24)
	_mesh_part(cart, "Bed", _box(Vector3(1.12, 0.14, 1.68)), wood, Vector3(0, 0.46, 0))
	_mesh_part(cart, "SideL", _box(Vector3(0.10, 0.36, 1.68)), dark_wood, Vector3(-0.52, 0.66, 0))
	_mesh_part(cart, "SideR", _box(Vector3(0.10, 0.36, 1.68)), dark_wood, Vector3(0.52, 0.66, 0))
	_mesh_part(cart, "BackWall", _box(Vector3(1.10, 0.36, 0.10)), dark_wood, Vector3(0, 0.66, -0.80))
	_mesh_part(cart, "CanopyArch", _cyl(0.56, 0.56, 1.18, 12), cloth, Vector3(0, 1.12, -0.18), Vector3(90, 0, 0))
	_mesh_part(cart, "HandleL", _box(Vector3(0.08, 0.08, 0.82)), dark_wood, Vector3(-0.34, 0.42, 1.18), Vector3(12, 0, 0))
	_mesh_part(cart, "HandleR", _box(Vector3(0.08, 0.08, 0.82)), dark_wood, Vector3(0.34, 0.42, 1.18), Vector3(12, 0, 0))
	for wx in [-0.62, 0.62]:
		for wz in [-0.52, 0.52]:
			_mesh_part(cart, "WheelRim", _torus(0.24, 0.30), iron, Vector3(wx, 0.30, wz), Vector3(0, 0, 90))
			_mesh_part(cart, "WheelHub", _cyl(0.08, 0.08, 0.14, 8), dark_wood, Vector3(wx, 0.30, wz), Vector3(0, 0, 90))
	_mesh_part(cart, "CargoCrate", _box(Vector3(0.54, 0.38, 0.52)), crate, Vector3(-0.18, 0.72, 0.46))
	_mesh_part(cart, "FlowerBasket", StylizedMeshKit.build_leaf_clump_mesh(2.4, 0.30, 0.22, 5, 7, 0.18), leaf_m, Vector3(0.22, 0.66, 0.50))
	_mesh_part(cart, "CartFlower", StylizedMeshKit.build_flower_bloom_mesh(5, 0.08), fl_m, Vector3(0.22, 0.82, 0.56), Vector3.ZERO, Vector3.ONE, 0.0, false)

	var body := StaticBody3D.new()
	body.collision_layer = 32
	body.collision_mask = 0
	var col := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(1.35, 1.4, 1.95)
	col.shape = bx
	col.position = Vector3(0, 0.7, 0)
	body.add_child(col)
	cart.add_child(body)
	StylizedMeshKit.batch_static_meshes(cart)
	return cart


static func build_stone_well() -> Node3D:
	var well := Node3D.new()
	well.name = "StoneWell3D"
	var stone := _mat(Color("#6E7786"), 0.82)
	var rim := _mat(Color("#8E98A6"), 0.72)
	var water := _mat(Color("#34B4DC"), 0.15)
	var wood := _mat(Color("#6F4625"), 0.76)
	var roof := _mat(Color("#514A88"), 0.62)

	_add_contact_shadow(well, 1.05, 0.26)
	_mesh_part(well, "WellWall", _cyl(0.84, 0.90, 0.78, 12), stone, Vector3(0, 0.39, 0))
	_mesh_part(well, "WellRim", _torus(0.70, 0.90), rim, Vector3(0, 0.78, 0))
	_mesh_part(well, "WellWater", _cyl(0.68, 0.68, 0.04, 12), water, Vector3(0, 0.56, 0), Vector3.ZERO, Vector3.ONE, 0.0, false)
	for px in [-0.74, 0.74]:
		_mesh_part(well, "Post", _box(Vector3(0.14, 1.65, 0.14)), wood, Vector3(px, 1.42, 0))
	_mesh_part(well, "CrankBar", _cyl(0.055, 0.055, 1.56, 8), wood, Vector3(0, 1.72, 0), Vector3(0, 0, 90))
	_mesh_part(well, "WellRoof", StylizedMeshKit.build_shingle_roof_mesh(1.88, 0.92, 1.52, 3), roof, Vector3(0, 2.18, 0))

	var body := StaticBody3D.new()
	body.collision_layer = 32
	body.collision_mask = 0
	var col := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.92
	cyl.height = 1.8
	col.shape = cyl
	col.position = Vector3(0, 0.9, 0)
	body.add_child(col)
	well.add_child(body)
	StylizedMeshKit.batch_static_meshes(well)
	return well


static func build_notice_board() -> Node3D:
	var nb := Node3D.new()
	nb.name = "NoticeBoard3D"
	var wood := _mat(Color("#694122"), 0.76)
	var board := _mat(Color("#A87A46"), 0.74)
	var roof := _mat(Color("#465F9B"), 0.62)
	var paper := _mat(Color("#F7EBD0"), 0.80)
	var seal := _mat(Color("#D64B4B"), 0.45)

	_add_contact_shadow(nb, 0.75, 0.24)
	for px in [-0.76, 0.76]:
		_mesh_part(nb, "Post", _box(Vector3(0.14, 2.05, 0.14)), wood, Vector3(px, 1.02, 0))
	_mesh_part(nb, "Board", _box(Vector3(1.52, 0.96, 0.10)), board, Vector3(0, 1.42, 0))
	_mesh_part(nb, "BoardRoof", StylizedMeshKit.build_shingle_roof_mesh(0.72, 0.40, 1.84, 2), roof, Vector3(0, 1.98, 0), Vector3(0, 90, 0))
	_mesh_part(nb, "FlyerA", _box(Vector3(0.38, 0.48, 0.12)), paper, Vector3(-0.34, 1.46, 0.01), Vector3(0, 0, -5))
	_mesh_part(nb, "FlyerB", _box(Vector3(0.42, 0.52, 0.12)), paper, Vector3(0.28, 1.40, 0.01), Vector3(0, 0, 4))
	_mesh_part(nb, "WaxSeal", _sph(0.045), seal, Vector3(-0.34, 1.66, 0.08), Vector3.ZERO, Vector3.ONE, 0.0, false)

	var body := StaticBody3D.new()
	body.collision_layer = 32
	body.collision_mask = 0
	var col := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(1.65, 2.0, 0.45)
	col.shape = bx
	col.position = Vector3(0, 1.0, 0)
	body.add_child(col)
	nb.add_child(body)
	StylizedMeshKit.batch_static_meshes(nb)
	return nb


static func build_pennant_garland(span_width: float = 4.2) -> Node3D:
	var g := Node3D.new()
	g.name = "PennantGarland3D"
	var rope_m := _mat(Color("#7C5633"), 0.85)
	var colors := [Color("#EF7E9A"), Color("#F5C854"), Color("#68BCEF"), Color("#F5955C")]
	var flag_mesh := StylizedMeshKit.build_pennant_flag_mesh(0.34, 0.44)
	var steps := 7
	for i in range(steps):
		var t := float(i + 1) / float(steps + 1)
		var x := lerpf(-span_width * 0.5, span_width * 0.5, t)
		var sag := -sin(t * PI) * 0.36
		var fm := _mat(colors[i % colors.size()], 0.65)
		_mesh_part(g, "Flag_%d" % i, flag_mesh, fm, Vector3(x, sag, 0), Vector3(0, 0, (t - 0.5) * -10.0), Vector3.ONE, 0.0, false)
	_mesh_part(g, "RopeLine", _box(Vector3(span_width, 0.035, 0.035)), rope_m, Vector3(0, -0.18, 0), Vector3.ZERO, Vector3.ONE, 0.0, false)
	return g


static func build_ornate_fence_panel(length: float = 2.6) -> Node3D:
	var fp := Node3D.new()
	fp.name = "OrnateFence3D"
	var wood := _mat(Color("#82532E"), 0.76)
	var dark_wood := _mat(Color("#5C381C"), 0.80)
	_mesh_part(fp, "TopRail", _box(Vector3(length, 0.09, 0.09)), wood, Vector3(0, 0.76, 0))
	_mesh_part(fp, "BotRail", _box(Vector3(length, 0.09, 0.09)), wood, Vector3(0, 0.24, 0))
	var bays := maxi(2, int(round(length / 0.85)))
	for b in range(bays):
		var bx := lerpf(-length * 0.5 + 0.35, length * 0.5 - 0.35, float(b) / float(maxi(1, bays - 1)))
		_mesh_part(fp, "LatticeA_%d" % b, _box(Vector3(0.06, 0.64, 0.06)), dark_wood, Vector3(bx, 0.50, 0), Vector3(0, 0, 38))
		_mesh_part(fp, "LatticeB_%d" % b, _box(Vector3(0.06, 0.64, 0.06)), dark_wood, Vector3(bx, 0.50, 0), Vector3(0, 0, -38))
	StylizedMeshKit.batch_static_meshes(fp)
	return fp


static func build_glowing_mushroom_cluster(color: Color = Color("#5AE8C8")) -> Node3D:
	var mc := Node3D.new()
	mc.name = "GlowMushrooms3D"
	var stem := _mat(Color("#EAE0CC"), 0.72)
	var cap := _mat(color, 0.35, 0.0, color, 0.72)
	var spots := [Vector3(0, 0, 0), Vector3(0.18, 0, 0.12), Vector3(-0.15, 0, 0.14)]
	var scales := [1.0, 0.72, 0.56]
	for i in range(3):
		var s: float = scales[i]
		var p: Vector3 = spots[i]
		_mesh_part(mc, "Stem_%d" % i, _cyl(0.04 * s, 0.06 * s, 0.22 * s, 7), stem, p + Vector3(0, 0.11 * s, 0), Vector3.ZERO, Vector3.ONE, 0.0, false)
		_mesh_part(mc, "Cap_%d" % i, _sph(0.13 * s, 0.16 * s, 6, 8), cap, p + Vector3(0, 0.23 * s, 0), Vector3.ZERO, Vector3.ONE, 0.0, false)
	StylizedMeshKit.batch_static_meshes(mc)
	return mc


static func create_stylized_water_material(base_color: Color = Color(0.18, 0.74, 0.94, 0.84), radial_mode: bool = false) -> ShaderMaterial:
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/stylized_water.gdshader") as Shader
	sm.set_shader_parameter("shallow_color", base_color)
	sm.set_shader_parameter("deep_color", base_color.darkened(0.40))
	sm.set_shader_parameter("radial_mode", 1.0 if radial_mode else 0.0)
	var q := SettingsManager.graphics_quality
	sm.set_shader_parameter("quality_level", 2.0 if q == "high" else (1.0 if q == "medium" else 0.0))
	return sm
