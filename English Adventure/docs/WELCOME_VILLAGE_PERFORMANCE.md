# Welcome Village Performance (`WELCOME_VILLAGE_PERFORMANCE.md`)

## 1. Optimization Techniques Implemented
- **Mesh & Material Caching:** `StylizedMeshKit._mesh_cache`, `PropFactory3D._mesh_cache` / `_mat_cache`, and `AreaEnvironment3D._mesh_cache` / `_mat_cache` deduplicate procedural geometries and `StandardMaterial3D` / `ShaderMaterial` instances across cottages, props, and foliage.
- **Instanced Grass (`MultiMeshInstance3D`):** Up to `1450` grass tufts rendered in 1 draw call via `MeadowGrassField`.
- **Quality-Tiered Particles & Lights:** Groups `"quality_particles"` (`ChimneySmoke`, `WindLeavesParticles`, `AmbientParticles`, `PortalParticles`) and `"quality_lights"` (`LanternLight`) scale dynamically on `SettingsManager.graphics_quality` (`low` / `medium` / `high`).
- **Fountain Tiering:** `FountainController` keeps animated water shader, arching jets, and `6` plume/splash droplets active on `low` while scaling droplets (`16`/`26`) and mist for `medium`/`high`.
- **LOD Visibility Ranges:** Distant/outer elements support `visibility_range_end` fading (`lod_end`), and `AmbientLife3D` scales butterfly/bird counts per preset.

## 2. Measured Platform Notes
- **WebGL2 (GitHub Pages):** Verified live in headless Chromium (Godot 4.3 `gl_compatibility` export). *(Exact native Windows/Android/iOS device FPS benchmarks require running on target native hardware; not measured in this Windows workspace where `godot` CLI is absent.)*
