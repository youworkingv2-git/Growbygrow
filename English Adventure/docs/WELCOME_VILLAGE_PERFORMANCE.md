# Welcome Village Performance (`WELCOME_VILLAGE_PERFORMANCE.md`)

## 1. Optimization Techniques Implemented
- **Static Mesh Batching (`StylizedMeshKit.batch_static_meshes`):** Merges static `StandardMaterial3D` `MeshInstance3D` geometry per building/prop/decor group (grouping by material and shadow casting mode while preserving colliders, wind shaders, particles, lights, and camera occluder roots). In `WelcomeVillage`, this cuts `VisualInstance3D` nodes from `1307` down to `689` (`SV_VIS_DC`: `3141` -> `1715`), eliminating WebGL2's `> 1024` instance-culling threshold where `AreaExploration` previously rendered `0` 3D objects.
- **Mesh & Material Caching:** `StylizedMeshKit._mesh_cache`, `PropFactory3D._mesh_cache` / `_mat_cache`, and `AreaEnvironment3D._mesh_cache` / `_mat_cache` deduplicate procedural geometries and `StandardMaterial3D` / `ShaderMaterial` instances across cottages, props, and foliage.
- **Instanced Grass (`MultiMeshInstance3D`):** Up to `1450` grass tufts rendered in 1 draw call via `MeadowGrassField`, populated cleanly before setting `instance_count` once and using `custom_aabb` + connected method updates (`_apply_grass_density`) without lambda leaks.
- **Quality-Tiered Particles & Lights:** Groups `"quality_particles"` (`ChimneySmoke`, `WindLeavesParticles`, `AmbientParticles`, `PortalParticles`) and `"quality_lights"` (`LanternLight`) scale dynamically on `SettingsManager.graphics_quality` (`low` / `medium` / `high`).
- **Fountain Tiering:** `FountainController` keeps animated water shader, arching jets, and `6` plume/splash droplets active on `low` while scaling droplets (`16`/`26`) and mist for `medium`/`high`.
- **LOD Visibility Ranges:** Distant/outer elements support `visibility_range_end` fading (`lod_end`), and `AmbientLife3D` scales butterfly/bird counts per preset.

## 2. Measured Platform Notes
- **WebGL2 (GitHub Pages, Godot 4.3 `gl_compatibility`):** Verified live in headless Chromium on commit `a68833c` (`CONSOLE_ERRORS: []`, full 3D village, shadow maps, grass, fountain water, camera orbit, NPC dialogue, and 430x860 mobile portrait layout).
- **Windows OpenGL3 (`Compatibility`):** Verified locally via `Godot_v4.3-stable_win64_console.exe --rendering-driver opengl3` (`TOTAL_VI=689`, `NAN_AABB=0`, `INF_XF=0`, `SV_VIS_OBJ=1715`, `SV_VIS_DC=1715`).
- **Unmeasured Targets:** Real-time FPS benchmarks on native Windows desktop gameplay and physical Android/iOS hardware were not measured in this workspace (headless Chromium SwiftShader is software-rendered and not representative of native GPU FPS).
