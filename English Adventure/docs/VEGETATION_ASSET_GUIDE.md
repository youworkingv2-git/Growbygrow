# Vegetation Asset Guide (`VEGETATION_ASSET_GUIDE.md`)

## 1. Trees (`PropFactory3D.build_stylized_tree`)
All foliage uses `shaders/stylized_foliage_wind.gdshader` with multi-tone wind-swaying canopies, curved multi-branch trunks (`build_curved_trunk_mesh`), root shadows, player colliders (`layer 32`), and camera-fade occluders (`layer 16`):
- **Oak (`"oak"`):** Buttressed curved trunk, 3 angled branches, 6 layered sculpted leaf clusters (`build_leaf_clump_mesh`).
- **Spruce-Pine (`"pine"`):** Curved bark trunk, exposed lower boughs, 3 tiered scalloped needle skirts (`build_pine_bough_tier_mesh`) + top tuft.
- **Blossom Tree (`"blossom"`):** Warm bark + pink-petal layered canopy (`#EF7FA0` / `#FFD2DF`).
- **Small Variants:** `"sapling_oak"`, `"berry_tree"` (with fruit clusters), and `"cypress_small"`.

## 2. Shrubs, Wildflowers & Mushrooms
- **Shrubs (`build_shrub_variant`):** 3 distinct variants — Woodland Berry Bush, Woodland Fern Rosette, and Flowering Garden Shrub.
- **Multi-Petal Wildflowers (`AreaEnvironment3D._add_flower_cluster`):** Replaced dot spheres with **5-petal `build_flower_bloom_mesh` blossoms**, golden pollen centers, slender stems, and two-tone wind-swaying leaf bases across 8 village flowerbeds (yellow goldenrod, rose pink, white daisy, lavender purple).
- **Mushrooms:** Red-capped spotted woodland patches (`_add_mushroom_patch`) + bioluminescent cyan/blue mushroom clusters (`build_glowing_mushroom_cluster`) near forest edges.
