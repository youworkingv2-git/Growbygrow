extends RefCounted
class_name StylizedMeshKit
## Generates purposeful smooth-shaded & chamfered low-poly ArrayMeshes via SurfaceTool:
## - Organic multi-lobed stylized tree leaf clusters (no bare primitive cones)
## - Curved tapered tree trunks & forked boughs
## - Multi-blade curved grass tufts for MultiMeshInstance3D wind systems
## - Parabolic 3D water jet arc meshes for the animated village fountain

static var _mesh_cache: Dictionary = {}


static func build_leaf_clump_mesh(
	lump_seed: float = 1.0,
	radius: float = 1.0,
	height: float = 0.88,
	rings: int = 7,
	segs: int = 12,
	lumpiness: float = 0.18
) -> ArrayMesh:
	var key := "leaf|%.2f|%.2f|%.2f|%d|%d|%.2f" % [lump_seed, radius, height, rings, segs, lumpiness]
	if _mesh_cache.has(key):
		return _mesh_cache[key] as ArrayMesh

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var ring_verts: Array = []
	for r_idx in range(rings + 1):
		var v := float(r_idx) / float(rings)
		var phi := v * PI
		var sin_p := sin(phi)
		var cos_p := cos(phi)
		var row: Array[Vector3] = []
		for s_idx in range(segs + 1):
			var u := float(s_idx) / float(segs)
			var theta := u * TAU
			var dir := Vector3(sin_p * cos(theta), cos_p, sin_p * sin(theta))
			# Stylized organic lobe modulation + flatter settled base
			var lobe := 1.0 + lumpiness * (
				sin(theta * 3.0 + lump_seed * 2.1 + phi * 2.0) * 0.55 +
				cos(theta * 5.0 - lump_seed * 1.4 + phi * 3.0) * 0.30 +
				sin(phi * 4.0 + lump_seed) * 0.15
			)
			var flat_bottom := 0.82 if dir.y < -0.25 else 1.0
			var p := Vector3(dir.x * radius * lobe, dir.y * height * lobe * flat_bottom, dir.z * radius * lobe)
			row.append(p)
		ring_verts.append(row)

	for r_idx in range(rings):
		for s_idx in range(segs):
			var p00: Vector3 = ring_verts[r_idx][s_idx]
			var p10: Vector3 = ring_verts[r_idx + 1][s_idx]
			var p11: Vector3 = ring_verts[r_idx + 1][s_idx + 1]
			var p01: Vector3 = ring_verts[r_idx][s_idx + 1]

			var u0 := float(s_idx) / float(segs)
			var u1 := float(s_idx + 1) / float(segs)
			var v0 := float(r_idx) / float(rings)
			var v1 := float(r_idx + 1) / float(rings)

			st.set_uv(Vector2(u0, v0))
			st.add_vertex(p00)
			st.set_uv(Vector2(u0, v1))
			st.add_vertex(p10)
			st.set_uv(Vector2(u1, v1))
			st.add_vertex(p11)

			st.set_uv(Vector2(u0, v0))
			st.add_vertex(p00)
			st.set_uv(Vector2(u1, v1))
			st.add_vertex(p11)
			st.set_uv(Vector2(u1, v0))
			st.add_vertex(p01)

	st.generate_normals()
	var mesh := st.commit()
	_mesh_cache[key] = mesh
	return mesh


static func build_pine_bough_tier_mesh(
	radius: float = 1.4,
	tier_height: float = 1.05,
	lobes: int = 7,
	seed_val: float = 0.0
) -> ArrayMesh:
	# Multi-scalloped stylized pine foliage skirt (organic drooping branches instead of bare cone)
	var key := "pbough|%.2f|%.2f|%d|%.2f" % [radius, tier_height, lobes, seed_val]
	if _mesh_cache.has(key):
		return _mesh_cache[key] as ArrayMesh

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var segs := lobes * 3
	var rings := 5
	var grid: Array = []
	for r in range(rings + 1):
		var t := float(r) / float(rings) # 0 = top crown, 1 = outer drooping tips
		var row: Array[Vector3] = []
		for s in range(segs + 1):
			var ang := (float(s) / float(segs)) * TAU
			var scallop := 0.78 + 0.24 * cos(ang * float(lobes) + seed_val)
			var rad_t := radius * (0.14 + 0.86 * pow(t, 0.78)) * scallop
			var droop := pow(t, 1.35) * tier_height + (1.0 - scallop) * 0.22 * t
			var y := tier_height * 0.55 - droop
			row.append(Vector3(cos(ang) * rad_t, y, sin(ang) * rad_t))
		grid.append(row)

	for r in range(rings):
		for s in range(segs):
			var p00: Vector3 = grid[r][s]
			var p10: Vector3 = grid[r + 1][s]
			var p11: Vector3 = grid[r + 1][s + 1]
			var p01: Vector3 = grid[r][s + 1]
			var v0 := 1.0 - float(r) / float(rings)
			var v1 := 1.0 - float(r + 1) / float(rings)
			var u0 := float(s) / float(segs)
			var u1 := float(s + 1) / float(segs)

			st.set_uv(Vector2(u0, v0))
			st.add_vertex(p00)
			st.set_uv(Vector2(u1, v1))
			st.add_vertex(p11)
			st.set_uv(Vector2(u0, v1))
			st.add_vertex(p10)

			st.set_uv(Vector2(u0, v0))
			st.add_vertex(p00)
			st.set_uv(Vector2(u1, v0))
			st.add_vertex(p01)
			st.set_uv(Vector2(u1, v1))
			st.add_vertex(p11)

	# Underside cap closing each pine bough skirt cleanly
	var center_bot := Vector3(0.0, -tier_height * 0.18, 0.0)
	var bot_row: Array = grid[rings]
	for s in range(segs):
		var a: Vector3 = bot_row[s]
		var b: Vector3 = bot_row[s + 1]
		st.set_uv(Vector2(0.5, 0.1))
		st.add_vertex(center_bot)
		st.set_uv(Vector2(float(s) / float(segs), 0.0))
		st.add_vertex(a)
		st.set_uv(Vector2(float(s + 1) / float(segs), 0.0))
		st.add_vertex(b)

	st.generate_normals()
	var mesh := st.commit()
	_mesh_cache[key] = mesh
	return mesh


static func build_curved_trunk_mesh(
	r_bot: float = 0.36,
	r_top: float = 0.18,
	height: float = 2.2,
	bend_x: float = 0.18,
	bend_z: float = 0.08,
	segs: int = 9
) -> ArrayMesh:
	var key := "trunk|%.2f|%.2f|%.2f|%.2f|%.2f|%d" % [r_bot, r_top, height, bend_x, bend_z, segs]
	if _mesh_cache.has(key):
		return _mesh_cache[key] as ArrayMesh

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var rings := 5
	var grid: Array = []
	for r in range(rings + 1):
		var t := float(r) / float(rings)
		var root_flare := 1.38 if r == 0 else (1.12 if r == 1 else 1.0)
		var rad := lerpf(r_bot, r_top, t) * root_flare
		var cx := sin(t * PI * 0.85) * bend_x
		var cz := sin(t * PI * 0.70) * bend_z
		var y := t * height
		var row: Array[Vector3] = []
		for s in range(segs + 1):
			var ang := (float(s) / float(segs)) * TAU
			var bark_rib := 1.0 + (0.08 if r == 0 else 0.03) * cos(ang * 4.0 + t * 2.0)
			row.append(Vector3(cx + cos(ang) * rad * bark_rib, y, cz + sin(ang) * rad * bark_rib))
		grid.append(row)

	for r in range(rings):
		for s in range(segs):
			var p00: Vector3 = grid[r][s]
			var p10: Vector3 = grid[r + 1][s]
			var p11: Vector3 = grid[r + 1][s + 1]
			var p01: Vector3 = grid[r][s + 1]
			st.set_uv(Vector2(float(s) / float(segs), float(r) / float(rings)))
			st.add_vertex(p00)
			st.add_vertex(p01)
			st.add_vertex(p11)
			st.add_vertex(p00)
			st.add_vertex(p11)
			st.add_vertex(p10)

	st.generate_normals()
	var mesh := st.commit()
	_mesh_cache[key] = mesh
	return mesh


static func build_grass_tuft_mesh() -> ArrayMesh:
	var key := "grass_tuft_v2"
	if _mesh_cache.has(key):
		return _mesh_cache[key] as ArrayMesh

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# 6 curved tapered blades arranged at varied angles & heights
	var blade_specs := [
		{ "offset": Vector3(0.0, 0.0, 0.0),    "yaw": 0.0,  "h": 0.44, "w": 0.075, "lean": 0.12 },
		{ "offset": Vector3(0.09, 0.0, 0.05),  "yaw": 1.1,  "h": 0.38, "w": 0.068, "lean": 0.14 },
		{ "offset": Vector3(-0.08, 0.0, 0.06), "yaw": 2.2,  "h": 0.41, "w": 0.070, "lean": 0.13 },
		{ "offset": Vector3(0.06, 0.0, -0.09), "yaw": 3.4,  "h": 0.34, "w": 0.065, "lean": 0.11 },
		{ "offset": Vector3(-0.07, 0.0, -0.07),"yaw": 4.5,  "h": 0.36, "w": 0.065, "lean": 0.13 },
		{ "offset": Vector3(0.02, 0.0, 0.11),  "yaw": 5.4,  "h": 0.30, "w": 0.060, "lean": 0.10 },
	]

	for b in blade_specs:
		var pos: Vector3 = b["offset"]
		var yaw: float = float(b["yaw"])
		var h: float = float(b["h"])
		var w: float = float(b["w"])
		var lean: float = float(b["lean"])

		var right := Vector3(cos(yaw), 0.0, sin(yaw))
		var fwd := Vector3(-sin(yaw), 0.0, cos(yaw))

		var b_l := pos - right * (w * 0.5)
		var b_r := pos + right * (w * 0.5)
		var m_l := pos + Vector3(0.0, h * 0.52, 0.0) + fwd * (lean * 0.32) - right * (w * 0.30)
		var m_r := pos + Vector3(0.0, h * 0.52, 0.0) + fwd * (lean * 0.32) + right * (w * 0.30)
		var tip := pos + Vector3(0.0, h, 0.0) + fwd * lean

		# Lower quad
		st.set_normal(fwd)
		st.set_uv(Vector2(0.0, 0.0))
		st.add_vertex(b_l)
		st.set_uv(Vector2(1.0, 0.0))
		st.add_vertex(b_r)
		st.set_uv(Vector2(1.0, 0.52))
		st.add_vertex(m_r)

		st.set_uv(Vector2(0.0, 0.0))
		st.add_vertex(b_l)
		st.set_uv(Vector2(1.0, 0.52))
		st.add_vertex(m_r)
		st.set_uv(Vector2(0.0, 0.52))
		st.add_vertex(m_l)

		# Tapered blade tip triangle
		st.set_uv(Vector2(0.0, 0.52))
		st.add_vertex(m_l)
		st.set_uv(Vector2(1.0, 0.52))
		st.add_vertex(m_r)
		st.set_uv(Vector2(0.5, 1.0))
		st.add_vertex(tip)

	st.generate_normals()
	var mesh := st.commit()
	_mesh_cache[key] = mesh
	return mesh


static func build_water_jet_arc_mesh(
	start_r: float = 0.08,
	end_r: float = 1.25,
	start_y: float = 2.02,
	peak_y: float = 2.52,
	end_y: float = 0.54,
	width: float = 0.075,
	steps: int = 12
) -> ArrayMesh:
	var key := "wjet|%.2f|%.2f|%.2f|%.2f|%.2f|%.3f|%d" % [start_r, end_r, start_y, peak_y, end_y, width, steps]
	if _mesh_cache.has(key):
		return _mesh_cache[key] as ArrayMesh

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# Crossed ribbon pair along parabolic curve for full 360-degree visibility
	for ribbon_idx in range(2):
		for i in range(steps):
			var t0 := float(i) / float(steps)
			var t1 := float(i + 1) / float(steps)

			var p0 := _arc_point(t0, start_r, end_r, start_y, peak_y, end_y)
			var p1 := _arc_point(t1, start_r, end_r, start_y, peak_y, end_y)
			var w0 := width * (0.65 + 0.55 * t0)
			var w1 := width * (0.65 + 0.55 * t1)
			var side := Vector3(0, 0, 1) if ribbon_idx == 0 else Vector3(0, 1, 0)

			st.set_uv(Vector2(0.0, t0))
			st.add_vertex(p0 - side * w0)
			st.set_uv(Vector2(1.0, t0))
			st.add_vertex(p0 + side * w0)
			st.set_uv(Vector2(1.0, t1))
			st.add_vertex(p1 + side * w1)

			st.set_uv(Vector2(0.0, t0))
			st.add_vertex(p0 - side * w0)
			st.set_uv(Vector2(1.0, t1))
			st.add_vertex(p1 + side * w1)
			st.set_uv(Vector2(0.0, t1))
			st.add_vertex(p1 - side * w1)

	st.generate_normals()
	var mesh := st.commit()
	_mesh_cache[key] = mesh
	return mesh


static func _arc_point(t: float, sr: float, er: float, sy: float, py: float, ey: float) -> Vector3:
	var r := lerpf(sr, er, t)
	# Quadratic Bezier arc: P0=(sr, sy), P1=(mid, py), P2=(er, ey)
	var omt := 1.0 - t
	var y := omt * omt * sy + 2.0 * omt * t * py + t * t * ey
	return Vector3(r, y, 0.0)


static func build_gable_prism_mesh(width: float = 4.2, height: float = 2.4, depth: float = 4.0) -> ArrayMesh:
	var key := "gable|%.2f|%.2f|%.2f" % [width, height, depth]
	if _mesh_cache.has(key):
		return _mesh_cache[key] as ArrayMesh

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var hw := width * 0.5
	var hd := depth * 0.5
	var fl := Vector3(-hw, 0.0, hd)
	var fr := Vector3(hw, 0.0, hd)
	var ft := Vector3(0.0, height, hd)
	var bl := Vector3(-hw, 0.0, -hd)
	var br := Vector3(hw, 0.0, -hd)
	var bt := Vector3(0.0, height, -hd)

	# Front triangle (+Z)
	st.add_vertex(fl)
	st.add_vertex(fr)
	st.add_vertex(ft)
	# Back triangle (-Z)
	st.add_vertex(br)
	st.add_vertex(bl)
	st.add_vertex(bt)
	# Left slope
	st.add_vertex(bl)
	st.add_vertex(fl)
	st.add_vertex(ft)
	st.add_vertex(bl)
	st.add_vertex(ft)
	st.add_vertex(bt)
	# Right slope
	st.add_vertex(fr)
	st.add_vertex(br)
	st.add_vertex(bt)
	st.add_vertex(fr)
	st.add_vertex(bt)
	st.add_vertex(ft)
	# Bottom cap
	st.add_vertex(bl)
	st.add_vertex(br)
	st.add_vertex(fr)
	st.add_vertex(bl)
	st.add_vertex(fr)
	st.add_vertex(fl)

	st.generate_normals()
	var mesh := st.commit()
	_mesh_cache[key] = mesh
	return mesh


static func build_shingle_roof_mesh(
	width: float = 4.9,
	height: float = 2.55,
	depth: float = 4.6,
	tile_rows: int = 5
) -> ArrayMesh:
	var key := "sroof|%.2f|%.2f|%.2f|%d" % [width, height, depth, tile_rows]
	if _mesh_cache.has(key):
		return _mesh_cache[key] as ArrayMesh

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var hw := width * 0.5
	var hd := depth * 0.5
	var rows := maxi(3, tile_rows)
	var thick := 0.14

	for side_sign: float in [-1.0, 1.0]:
		for i in range(rows):
			var t0 := float(i) / float(rows)
			var t1 := float(i + 1) / float(rows)
			var flare := 0.065 * (1.0 - t0)
			var x_bot := side_sign * lerpf(hw, 0.0, t0) + side_sign * flare
			var y_bot := lerpf(0.0, height, t0)
			var x_top := side_sign * lerpf(hw, 0.0, t1)
			var y_top := lerpf(0.0, height, t1) + 0.04

			var n_out := Vector3(side_sign * height, hw, 0.0).normalized()
			var p_bf := Vector3(x_bot, y_bot, hd)
			var p_bb := Vector3(x_bot, y_bot, -hd)
			var p_tf := Vector3(x_top, y_top, hd)
			var p_tb := Vector3(x_top, y_top, -hd)

			var p_bf_in := p_bf - n_out * thick
			var p_bb_in := p_bb - n_out * thick
			var p_tf_in := p_tf - n_out * thick
			var p_tb_in := p_tb - n_out * thick

			if side_sign < 0.0:
				_add_quad_uv(st, p_bb, p_bf, p_tf, p_tb)
				_add_quad_uv(st, p_bf_in, p_bb_in, p_tb_in, p_tf_in)
				_add_quad_uv(st, p_bb_in, p_bf_in, p_bf, p_bb)
				_add_quad_uv(st, p_bf_in, p_bf, p_tf, p_tf_in)
				_add_quad_uv(st, p_bb, p_bb_in, p_tb_in, p_tb)
			else:
				_add_quad_uv(st, p_bf, p_bb, p_tb, p_tf)
				_add_quad_uv(st, p_bb_in, p_bf_in, p_tf_in, p_tb_in)
				_add_quad_uv(st, p_bf_in, p_bb_in, p_bb, p_bf)
				_add_quad_uv(st, p_bf, p_bf_in, p_tf_in, p_tf)
				_add_quad_uv(st, p_bb_in, p_bb, p_tb, p_tb_in)

	st.generate_normals()
	var mesh := st.commit()
	_mesh_cache[key] = mesh
	return mesh


static func build_curved_road_mesh(
	control_points: PackedVector3Array,
	width: float = 2.4,
	elevation_y: float = 0.036,
	subdivisions_per_seg: int = 6
) -> ArrayMesh:
	var key := "croad|%s|%.2f|%.3f|%d" % [str(control_points), width, elevation_y, subdivisions_per_seg]
	if _mesh_cache.has(key):
		return _mesh_cache[key] as ArrayMesh

	var samples := _sample_catmull_rom(control_points, subdivisions_per_seg)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var hw := width * 0.5
	var n_pts := samples.size()
	var acc_len := 0.0
	var prev_l := Vector3.ZERO
	var prev_r := Vector3.ZERO
	var prev_cl := Vector3.ZERO
	var prev_cr := Vector3.ZERO
	var prev_v := 0.0

	for i in range(n_pts):
		var p := samples[i]
		var tang := (samples[i + 1] - p) if i < n_pts - 1 else (p - samples[i - 1])
		tang.y = 0.0
		tang = tang.normalized() if tang.length_squared() > 0.0001 else Vector3.FORWARD
		var right := Vector3(-tang.z, 0.0, tang.x)

		var edge_wobble := sin(float(i) * 0.85) * 0.06
		var cur_l := Vector3(p.x, elevation_y, p.z) - right * (hw + edge_wobble)
		var cur_r := Vector3(p.x, elevation_y, p.z) + right * (hw - edge_wobble)
		var cur_cl := cur_l + Vector3(0.0, -0.045, 0.0) - right * 0.10
		var cur_cr := cur_r + Vector3(0.0, -0.045, 0.0) + right * 0.10

		if i > 0:
			acc_len += samples[i].distance_to(samples[i - 1])
			var v_cur := acc_len * 0.45
			_add_quad_uv(st, prev_l, prev_r, cur_r, cur_l, Vector2(0, prev_v), Vector2(1, prev_v), Vector2(1, v_cur), Vector2(0, v_cur))
			_add_quad_uv(st, prev_cl, prev_l, cur_l, cur_cl, Vector2(0, prev_v), Vector2(0.1, prev_v), Vector2(0.1, v_cur), Vector2(0, v_cur))
			_add_quad_uv(st, prev_r, prev_cr, cur_cr, cur_r, Vector2(0.9, prev_v), Vector2(1, prev_v), Vector2(1, v_cur), Vector2(0.9, v_cur))
			prev_v = v_cur

		prev_l = cur_l
		prev_r = cur_r
		prev_cl = cur_cl
		prev_cr = cur_cr

	st.generate_normals()
	var mesh := st.commit()
	_mesh_cache[key] = mesh
	return mesh


static func build_curved_curb_mesh(
	control_points: PackedVector3Array,
	road_width: float = 2.4,
	curb_width: float = 0.24,
	curb_height: float = 0.085,
	subdivisions_per_seg: int = 6
) -> ArrayMesh:
	var key := "ccurb|%s|%.2f|%.2f|%.3f|%d" % [str(control_points), road_width, curb_width, curb_height, subdivisions_per_seg]
	if _mesh_cache.has(key):
		return _mesh_cache[key] as ArrayMesh

	var samples := _sample_catmull_rom(control_points, subdivisions_per_seg)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var hw := road_width * 0.5
	var n_pts := samples.size()
	for side_sign: float in [-1.0, 1.0]:
		var prev_in_b := Vector3.ZERO
		var prev_in_t := Vector3.ZERO
		var prev_out_t := Vector3.ZERO
		var prev_out_b := Vector3.ZERO
		for i in range(n_pts):
			var p := samples[i]
			var tang := (samples[i + 1] - p) if i < n_pts - 1 else (p - samples[i - 1])
			tang.y = 0.0
			tang = tang.normalized() if tang.length_squared() > 0.0001 else Vector3.FORWARD
			var right := Vector3(-tang.z, 0.0, tang.x)
			var base_center := Vector3(p.x, 0.0, p.z)
			var r_in := hw + 0.02
			var r_out := hw + curb_width
			var p_ib := base_center + right * (side_sign * r_in)
			var p_it := p_ib + Vector3(0.0, curb_height, 0.0) + right * (side_sign * 0.03)
			var p_ob := base_center + right * (side_sign * r_out)
			var p_ot := p_ob + Vector3(0.0, curb_height, 0.0) - right * (side_sign * 0.03)
			if i > 0:
				if side_sign > 0.0:
					_add_quad_uv(st, prev_in_b, prev_in_t, p_it, p_ib)
					_add_quad_uv(st, prev_in_t, prev_out_t, p_ot, p_it)
					_add_quad_uv(st, prev_out_t, prev_out_b, p_ob, p_ot)
				else:
					_add_quad_uv(st, prev_in_t, prev_in_b, p_ib, p_it)
					_add_quad_uv(st, prev_out_t, prev_in_t, p_it, p_ot)
					_add_quad_uv(st, prev_out_b, prev_out_t, p_ot, p_ob)
			prev_in_b = p_ib
			prev_in_t = p_it
			prev_out_t = p_ot
			prev_out_b = p_ob

	st.generate_normals()
	var mesh := st.commit()
	_mesh_cache[key] = mesh
	return mesh


static func sample_road_points(control_points: PackedVector3Array, subdivisions_per_seg: int = 6) -> PackedVector3Array:
	return _sample_catmull_rom(control_points, subdivisions_per_seg)


static func _sample_catmull_rom(pts: PackedVector3Array, steps_per_seg: int) -> PackedVector3Array:
	var out := PackedVector3Array()
	if pts.size() < 2:
		return pts
	for i in range(pts.size() - 1):
		var p0 := pts[maxi(0, i - 1)]
		var p1 := pts[i]
		var p2 := pts[i + 1]
		var p3 := pts[mini(pts.size() - 1, i + 2)]
		for s in range(steps_per_seg):
			var t := float(s) / float(steps_per_seg)
			var t2 := t * t
			var t3 := t2 * t
			var v := 0.5 * (
				(2.0 * p1) +
				(-p0 + p2) * t +
				(2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 +
				(-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3
			)
			out.append(v)
	out.append(pts[pts.size() - 1])
	return out


static func build_sculpted_mountain_mesh(
	seed_val: float = 1.0,
	base_radius: float = 14.0,
	peak_height: float = 22.0,
	rings: int = 7,
	segs: int = 12
) -> ArrayMesh:
	var key := "mtn|%.2f|%.2f|%.2f|%d|%d" % [seed_val, base_radius, peak_height, rings, segs]
	if _mesh_cache.has(key):
		return _mesh_cache[key] as ArrayMesh

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var grid: Array = []
	for r in range(rings + 1):
		var t := float(r) / float(rings)
		var row: Array[Vector3] = []
		for s in range(segs + 1):
			var ang := (float(s) / float(segs)) * TAU
			var ridge := 1.0 + 0.24 * cos(ang * 3.0 + seed_val) + 0.14 * sin(ang * 5.0 - seed_val * 1.3)
			var rad := base_radius * pow(t, 0.85) * ridge
			var crag_y := (0.06 if r == 0 else sin(ang * 4.0 + seed_val * 2.0) * 0.85 * (1.0 - t) * t * 4.0)
			var y := peak_height * (1.0 - pow(t, 0.92)) + crag_y
			var shoulder_x := sin(seed_val) * 1.4 * (1.0 - t)
			var shoulder_z := cos(seed_val) * 1.1 * (1.0 - t)
			row.append(Vector3(cos(ang) * rad + shoulder_x, y, sin(ang) * rad + shoulder_z))
		grid.append(row)

	for r in range(rings):
		for s in range(segs):
			var p00: Vector3 = grid[r][s]
			var p10: Vector3 = grid[r + 1][s]
			var p11: Vector3 = grid[r + 1][s + 1]
			var p01: Vector3 = grid[r][s + 1]
			var v0 := 1.0 - float(r) / float(rings)
			var v1 := 1.0 - float(r + 1) / float(rings)
			_add_quad_uv(st, p00, p01, p11, p10, Vector2(0, v0), Vector2(1, v0), Vector2(1, v1), Vector2(0, v1))

	st.generate_normals()
	var mesh := st.commit()
	_mesh_cache[key] = mesh
	return mesh


static func build_flower_bloom_mesh(petal_count: int = 5, radius: float = 0.095) -> ArrayMesh:
	var key := "flower|%d|%.3f" % [petal_count, radius]
	if _mesh_cache.has(key):
		return _mesh_cache[key] as ArrayMesh

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cnt := maxi(4, petal_count)
	for i in range(cnt):
		var a0 := (float(i) / float(cnt)) * TAU
		var a1 := a0 + 0.42
		var a2 := a0 - 0.42
		var center := Vector3(0.0, 0.01, 0.0)
		var tip := Vector3(cos(a0) * radius, 0.032, sin(a0) * radius)
		var side_l := Vector3(cos(a2) * radius * 0.58, 0.025, sin(a2) * radius * 0.58)
		var side_r := Vector3(cos(a1) * radius * 0.58, 0.025, sin(a1) * radius * 0.58)
		st.set_uv(Vector2(0.5, 0.0)); st.add_vertex(center)
		st.set_uv(Vector2(0.0, 0.6)); st.add_vertex(side_l)
		st.set_uv(Vector2(0.5, 1.0)); st.add_vertex(tip)
		st.set_uv(Vector2(0.5, 0.0)); st.add_vertex(center)
		st.set_uv(Vector2(0.5, 1.0)); st.add_vertex(tip)
		st.set_uv(Vector2(1.0, 0.6)); st.add_vertex(side_r)

	st.generate_normals()
	var mesh := st.commit()
	_mesh_cache[key] = mesh
	return mesh


static func build_pennant_flag_mesh(width: float = 0.34, height: float = 0.46) -> ArrayMesh:
	var key := "flag|%.2f|%.2f" % [width, height]
	if _mesh_cache.has(key):
		return _mesh_cache[key] as ArrayMesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hw := width * 0.5
	var p0 := Vector3(-hw, 0.0, 0.0)
	var p1 := Vector3(hw, 0.0, 0.0)
	var tip := Vector3(0.0, -height, 0.03)
	st.set_uv(Vector2(0, 0)); st.add_vertex(p0)
	st.set_uv(Vector2(1, 0)); st.add_vertex(p1)
	st.set_uv(Vector2(0.5, 1)); st.add_vertex(tip)
	st.set_uv(Vector2(1, 0)); st.add_vertex(p1)
	st.set_uv(Vector2(0, 0)); st.add_vertex(p0)
	st.set_uv(Vector2(0.5, 1)); st.add_vertex(tip)
	st.generate_normals()
	var mesh := st.commit()
	_mesh_cache[key] = mesh
	return mesh


static func build_cloud_puff_mesh(seed_val: float = 1.0) -> ArrayMesh:
	var key := "cloud|%.2f" % seed_val
	if _mesh_cache.has(key):
		return _mesh_cache[key] as ArrayMesh
	return build_leaf_clump_mesh(seed_val, 2.2, 0.72, 6, 10, 0.28)


static func _add_quad_uv(
	st: SurfaceTool,
	p0: Vector3,
	p1: Vector3,
	p2: Vector3,
	p3: Vector3,
	uv0: Vector2 = Vector2(0, 0),
	uv1: Vector2 = Vector2(1, 0),
	uv2: Vector2 = Vector2(1, 1),
	uv3: Vector2 = Vector2(0, 1)
) -> void:
	st.set_uv(uv0); st.add_vertex(p0)
	st.set_uv(uv1); st.add_vertex(p1)
	st.set_uv(uv2); st.add_vertex(p2)
	st.set_uv(uv0); st.add_vertex(p0)
	st.set_uv(uv2); st.add_vertex(p2)
	st.set_uv(uv3); st.add_vertex(p3)


static func batch_static_meshes(root: Node3D, skip_node_names: Array[String] = []) -> int:
	if root == null:
		return 0
	var groups: Dictionary = {} # key -> { "mat": Material, "shadow": int, "items": Array[Dictionary] }
	var to_remove: Array[MeshInstance3D] = []

	var stack: Array[Dictionary] = []
	for c in root.get_children():
		stack.append({ "node": c, "xf": Transform3D.IDENTITY })

	while not stack.is_empty():
		var entry: Dictionary = stack.pop_back()
		var n: Node = entry["node"] as Node
		var parent_xf: Transform3D = entry["xf"]
		var cur_name := str(n.name)
		if skip_node_names.has(cur_name):
			continue
		if cur_name.contains("Pivot") or cur_name.contains("Water") or cur_name.contains("Jet") or cur_name.contains("Smoke") or cur_name.contains("Particles"):
			continue
		var cur_xf := parent_xf
		if n is Node3D:
			cur_xf = parent_xf * (n as Node3D).transform

		for c in n.get_children():
			stack.append({ "node": c, "xf": cur_xf })

		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			if not mi.visible or mi.mesh == null or mi.get_child_count() > 0:
				continue
			if mi.visibility_range_end > 0.0:
				continue
			var mat := mi.material_override
			if mat == null and mi.mesh.get_surface_count() > 0:
				mat = mi.get_surface_override_material(0)
			if mat == null and mi.mesh.get_surface_count() > 0:
				mat = mi.mesh.surface_get_material(0)
			if not (mat is StandardMaterial3D):
				continue
			if mi.mesh.get_surface_count() != 1:
				continue
			var m_id := mat.get_instance_id()
			var sh_mode := int(mi.cast_shadow)
			var gkey := "%d|%d" % [m_id, sh_mode]
			if not groups.has(gkey):
				groups[gkey] = { "mat": mat, "shadow": sh_mode, "items": [] }
			(groups[gkey]["items"] as Array).append({ "mi": mi, "xf": cur_xf })

	var merged_count := 0
	for gkey in groups.keys():
		var grp: Dictionary = groups[gkey]
		var items: Array = grp["items"]
		if items.size() < 2:
			continue
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var vert_total := 0
		for it_var in items:
			var it: Dictionary = it_var
			var mi: MeshInstance3D = it["mi"] as MeshInstance3D
			var rel_xf: Transform3D = it["xf"]
			var arr: Array = mi.mesh.get_mesh_arrays() if mi.mesh is PrimitiveMesh else mi.mesh.surface_get_arrays(0)
			if arr.is_empty():
				continue
			var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			if verts.is_empty():
				continue
			var norms: PackedVector3Array = arr[Mesh.ARRAY_NORMAL] if arr[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
			var uvs: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV] if arr[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
			var indices: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()

			var has_norms := norms.size() == verts.size()
			var has_uvs := uvs.size() == verts.size()
			var norm_basis := rel_xf.basis.inverse().transposed()
			var flip_winding := rel_xf.basis.determinant() < 0.0

			if not indices.is_empty():
				var icnt := indices.size()
				var idx_step := 0
				while idx_step + 2 < icnt:
					var i0 := indices[idx_step]
					var i1 := indices[idx_step + (2 if flip_winding else 1)]
					var i2 := indices[idx_step + (1 if flip_winding else 2)]
					for vi in [i0, i1, i2]:
						if has_norms:
							st.set_normal((norm_basis * norms[vi]).normalized())
						st.set_uv(uvs[vi] if has_uvs else Vector2.ZERO)
						st.add_vertex(rel_xf * verts[vi])
						vert_total += 1
					idx_step += 3
			else:
				var vcnt := verts.size()
				var v_step := 0
				while v_step + 2 < vcnt:
					var j0 := v_step
					var j1 := v_step + (2 if flip_winding else 1)
					var j2 := v_step + (1 if flip_winding else 2)
					for vj in [j0, j1, j2]:
						if has_norms:
							st.set_normal((norm_basis * norms[vj]).normalized())
						st.set_uv(uvs[vj] if has_uvs else Vector2.ZERO)
						st.add_vertex(rel_xf * verts[vj])
						vert_total += 1
					v_step += 3
			to_remove.append(mi)

		if vert_total > 0:
			var batch_mi := MeshInstance3D.new()
			batch_mi.name = "BatchedStatic_%d" % merged_count
			batch_mi.mesh = st.commit()
			batch_mi.material_override = grp["mat"] as Material
			batch_mi.cast_shadow = int(grp["shadow"]) as GeometryInstance3D.ShadowCastingSetting
			root.add_child(batch_mi)
			merged_count += 1

	for mi in to_remove:
		if is_instance_valid(mi):
			if mi.get_parent() != null:
				mi.get_parent().remove_child(mi)
			mi.queue_free()

	return merged_count

