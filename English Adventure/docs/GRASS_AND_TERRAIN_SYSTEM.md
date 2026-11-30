# Grass & Terrain System (`GRASS_AND_TERRAIN_SYSTEM.md`)

## 1. Terrain & Surface Layering
- **Base Ground (`GroundMesh`):** `136m × 114m` valley floor (`#568E3B`) with `GroundCollider` (`layer 2`).
- **Perimeter Relief (`TerrainRelief`):** Sculpted grass mounds (`#568F3B` – `#6AA649`) framing village borders.
- **Playable Meadow Terrace (`VillageLawn`):** `19.2m` radius sunlit lawn (`#6EAA4C`) supporting the stone-curbed Central Plaza (`#D4BE9A` / `#545D6C`) and curved cobblestone roads (`#CEB48D` / `#505968` curbs + stepping flagstones).

## 2. MultiMesh Wind-Animated Grass (`_add_grass_field`)
- Implemented via `MultiMeshInstance3D` (`StylizedMeshKit.build_grass_tuft_mesh()`, up to `1450` tufts) driven by `shaders/stylized_grass_wind.gdshader` (`root_color`, `mid_color`, `tip_color` tuned to `#6EAA4C`/`#91C85C`, per-instance `INSTANCE_CUSTOM` phase/height/hue shift, and gust sway).
- **Road & Plaza Exclusion:** Curve-sampled `avoid_circles` (`r = width * 0.65`) along all 5 curved roads plus plaza, fountain, chest, portal, watchtower, well, cart, notice board, and cottage rectangles keep trails and stonework clean while grass grows densely along road curbs, fences, trees, and stones.
- **Quality Scaling:** `High` = full (`~1450`), `Medium` = `820`, `Low` = `320` (always preserves visible grass).
