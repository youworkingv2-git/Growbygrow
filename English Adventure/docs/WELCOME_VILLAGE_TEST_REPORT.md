# Welcome Village Test & Verification Report (`WELCOME_VILLAGE_TEST_REPORT.md`)

**Date:** 2026-11-30  
**Verified Live WebGL2 Commit:** `a68833c` (`https://youworkingv2-git.github.io/Growbygrow/?v=a68833c`)  
**Local Godot 4.3 Desktop Verification:** `Godot_v4.3-stable_win64_console.exe --rendering-driver opengl3`

---

## A. Assets Created & Integrated
- **Procedural 3D Architecture & Props (`scripts/visual3d/prop_factory_3d.gd`, `scripts/visual3d/stylized_mesh_kit.gd`):**
  - Modular half-timbered cottages (`Cottage3D_academy` with indigo-violet shingled roof, clocktower, outdoor bookshelf, and `"Professor Owl's Academy"` nameplate; `Cottage3D_garden_cottage` with coral-red shingled roof, climbing ivy, annex, and mailbox; `Cottage3D_supply_post` with cobalt-blue roof, striped awning, and giant oak barrel wing).
  - Multi-tier shingled roofs (`build_shingle_roof_mesh`), gable prisms, carved stone fountain (`VillageFountain3D`) with animated water surface + 12 arching 3D water jets + spray/mist particles (`FountainController`), stone wishing well, notice board, covered supply cart, round terracotta-coned watchtower, eastern gateway arch with pennant garland, benches, lectern, crates, ornate lattice fences, lampposts, haystacks, and glowing mushroom clusters.
  - Static mesh batcher (`StylizedMeshKit.batch_static_meshes`) reducing `WelcomeVillage` `VisualInstance3D` nodes from `1307` to `689` (`SV_VIS_DC` `3141` -> `1715`) while preserving colliders, wind shaders, particles, lights, and camera occluders.
- **Terrain, Roads, Vegetation & Atmosphere (`scripts/visual3d/area_environment_3d.gd`, `scripts/visual3d/world_environment_3d.gd`, `scripts/visual3d/ambient_life_3d.gd`):**
  - Multi-ridge sculpted mountains with snow caps, rolling grass mounds, distant forest ring (`DistantForestRing`) with scalloped pine boughs and broad oaks, drifting 3D cloud clusters (`SkyClouds3D`), and `ProceduralSkyMaterial` daylight palette.
  - Curved Catmull-Rom cobblestone/earth roads with beveled slate curbs and stepping flagstones (`build_curved_road_mesh`, `build_curved_curb_mesh`), stone-curbed Central Plaza.
  - `MultiMeshInstance3D` wind-animated 3D grass field (`MeadowGrassField`, up to `1450` tufts, custom wind shader `stylized_grass_wind.gdshader`), multi-petal flowerbeds, layered oaks/pines/blossom/saplings (`stylized_foliage_wind.gdshader`), shrubs, mushroom patches, pebbles, butterflies, soaring/perched birds, and falling sunlit leaves.

---

## B. Implemented & Verified In-Game
1. **All 5 Automated Content & Architecture Validators Passed (`exit 0`):**
   - `tests/content_validation/validate_prompt_02.py` (37 JSON files, 451 `res://` refs, 251 `@onready` paths)
   - `tests/content_validation/validate_3d_visual_direction.py` (10 3D gameplay/area scenes, 5 UI dioramas, 7 character rigs)
   - `tests/content_validation/validate_prompt_04.py`
   - `tests/content_validation/validate_prompt_08.py`
   - `tests/content_validation/validate_prompt_10.py`
2. **Local Godot 4.3 OpenGL3 (`Compatibility`) Verification:**
   - Verified `area_exploration.tscn` renders cleanly (`local_batch_check00000004.png`) with `TOTAL_VI=689`, `NAN_AABB=0`, `INF_XF=0`, `SV_VIS_OBJ=1715`, `SV_VIS_DC=1715`, and `MeadowGrassField` `count=1450`.
3. **Live WebGL2 Browser Walkthrough (`a68833c` via `verify.cjs`):**
   - **`CONSOLE_ERRORS: []`** across the entire boot -> `MainMenu` -> `CharacterSelection` -> `WorldIntroduction` -> `WelcomeVillage` -> mobile portrait flow.
   - **Spawn & Overview (`04_welcome_village_spawn.png`):** Verified full 3D Welcome Village, Academy, Supply Post, Lily's cottage, Central Plaza, grass tufts, flowerbeds, trees, alpine mountains, shadows, Player, Buddy, and Professor Owl.
   - **Camera Orbit & Movement (`05_village_plaza_fountain.png`, `06_village_east_lily_arch.png`):** Verified `WASD` movement and right-drag 3D orbit revealing the animated water fountain, wishing well, supply crates, Notice Board, supply cart, Eastern Gateway Arch, and watchtower.
   - **NPC Proximity & Quest Dialogue (`07_village_owl_academy.png`, `08_owl_dialogue.png`):** Verified proximity-only nameplate, golden focus ring, `[E] Tương tác: Giáo sư Cú Mèo (Professor Owl)` prompt, and bilingual quest dialogue choices.
   - **Mobile Portrait Layout (`09_welcome_village_mobile.png`, `430x860`):** Verified responsive HUD, dialogue box, and 3D `SubViewport` framing.

---

## C. Implemented But Not Live-Walked in This Session
- **Other 4 Alphabet Island Areas (`alphabet_meadow`, `letter_cave`, `crystal_lake`, `shadow_gate`):** Passed static/3D validators (`validate_3d_visual_direction.py`) and automatically inherit `PropFactory3D` static mesh batching, but only `WelcomeVillage` was interactively walked in the live WebGL2 session.
- **Graphics Quality Tier Switching In-Game (`Low` / `Medium` / `High`):** Quality rules in `WorldEnvironment3DController`, `FountainController`, `AmbientLife3D`, and `AreaEnvironment3D._apply_grass_density()` are wired and verified at code/validator level (`medium` verified live in WebGL2, `high` verified in local OpenGL3), while live runtime toggling across `low`/`high` in WebGL2 remains uncaptured visually.
- **Save/Load & Mini-Game Full End-to-End Playthrough in `a68833c`:** Verified Quest Manager + Dialogue Manager triggers (`08_owl_dialogue.png`) and autosave logs; full mini-game completion & reload cycle was not re-run in this specific `a68833c` browser pass.

---

## D. Placeholders Still in Use
- **Procedural 3D Models vs. External Blender `.glb`/`.gltf` Assets:** All buildings, props, trees, and character rigs (`CharacterRig3D`, `PropFactory3D`, `StylizedMeshKit`) are procedural Godot meshes wrapped by `Asset3DSlot` (`override_model_path` hooks ready for `.glb` replacement) rather than authored Blender `.glb` exports.

---

## E. Not Implemented / Not Measured
- **Native Windows / Android / iOS Device FPS Benchmarks:** Real-device FPS profiling on Windows `.exe`, Android, and iOS hardware was not performed (headless Chromium SwiftShader is software-rendered and not valid for FPS claims; Web export templates are also not installed locally).
- **Spatial Audio Audibility Check:** `sfx_fountain_loop.wav` + `AudioStreamPlayer3D` loaded with zero errors; speaker audibility was not verified in headless Chrome.

---

## F. Known Issues / Follow-Up Notes
- **WebGL2 `> 1024` `VisualInstance3D` Culling Threshold:** Diagnosed and fixed for `WelcomeVillage` (`1307` -> `689` instances via `StylizedMeshKit.batch_static_meshes`). Any future area expansion adding >300 unbatched `MeshInstance3D` nodes should call `StylizedMeshKit.batch_static_meshes()` on static subtrees to stay well below `1024` on WebGL2.
- **Dialogue Box Portrait/Desktop Long-Text Scroll (`08_owl_dialogue.png`, `09_welcome_village_mobile.png`):** Very long bilingual lines with choice buttons slightly scroll the bottom of the Vietnamese translation line inside the fixed-height dialogue panel; gameplay choices remain clickable.
- **Local `Godot_v4.3-stable_win64_console.exe` Exit Cleanup Warning:** Exiting `--script` after async scene tree creation logs `ObjectDB instances leaked at exit` on Windows CLI due to abrupt `quit()`; runtime WebGL2 has `CONSOLE_ERRORS: []`.
