# Welcome Village – Art Direction (`WELCOME_VILLAGE_ART_DIRECTION.md`)

## 1. Visual Target & Reference Analysis
Welcome Village follows a **Stylized Fantasy Medieval Village** art direction guided by `targeted-image.jpg`:
- **Toy-like Storybook Proportions & Crisp Silhouettes:** Steeply pitched timber-frame cottages, stepped roof shingle courses, stone chimneys, giant oak barrel annex, and round stone watchtower.
- **Tactile Natural Palette (Non-Pastel, Non-Neon):**
  - Deep Forest Green: `#285A3C`
  - Natural Grass Green: `#6EAA4C`
  - Bright Grass Green: `#91C85C`
  - Leaf Green: `#3F874A`
  - Warm Earth / Cobble Sand: `#CEB48D` / `#D4BE9A`
  - Timber Brown: `#69442D` / `#7A4D2A`
  - Cream Stucco Wall: `#F0E6CE`
  - Royal Indigo-Violet Roof: `#514A88`
  - Coral-Red Garden Roof: `#C85348`
  - Cobalt-Slate Supply Roof: `#465F9B`
  - Warm Golden Light: `#F6C66D` / `#FFE3AE`
  - Sky Blue: `#75B8E7` (`#347AD0` zenith to `#9FD4F3` horizon)

## 2. Five-Layer Spatial Depth
1. **Foreground:** Wind-animated 3D grass tufts (`MultiMeshInstance3D`), multi-petal wildflowers (goldenrod, pink rose, white daisy, lavender), ornate cross-braced lattice fences, mossy stones, pebbles, glowing mushrooms, and tree stumps.
2. **Midground (Hero Gameplay Zone):** Stone-curbed Central Plaza (`PlazaBorder` + `PlazaSurface`), sweeping Catmull-Rom curved village roads (`build_curved_road_mesh` + `build_curved_curb_mesh`), upgraded multi-jet Animated Fountain, Professor Owl's Grand Academy, Lily's Coral-Roof Garden Cottage, Explorer's Supply & Barrel Workshop, Round Stone Watchtower, Stone Wishing Well, Notice Board, Wooden Supply Cart, and Pennant-Draped Eastern Gateway Arch.
3. **Background:** Multi-ridge sculpted alpine mountains (`build_sculpted_mountain_mesh`) with rocky crags & snow caps, rolling forest hills, outer pine/oak silhouette ring, and distant beacon watchtower.
4. **Sky:** `ProceduralSkyMaterial` sunny daylight gradient + drifting 3D volumetric cloud clusters (`SkyClouds3D`).
5. **Spatial Depth:** Calibrated aerial perspective fog (`fog_density = 0.0040`, `fog_aerial_perspective = 0.42`) separating foreground vibrancy from distant mountain silhouettes.
