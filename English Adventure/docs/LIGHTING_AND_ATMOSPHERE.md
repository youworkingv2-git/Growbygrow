# Lighting & Atmosphere (`LIGHTING_AND_ATMOSPHERE.md`)

## 1. Daylight Lighting & Tonemapping (`WorldEnvironment3DController`)
- **Sky (`ProceduralSkyMaterial`):** Sunny blue zenith (`#347AD0`) blending into warm horizon (`#9FD4F3`), paired with drifting 3D volumetric cloud clusters (`SkyClouds3D`).
- **Key Sun (`DirectionalLight3D`):** Warm golden sunlight (`#FFE3AE`, energy `1.18`, angle `(-42°, -36°, 0°)`), soft shadows (`shadow_bias = 0.036`, `shadow_normal_bias = 1.05`, `shadow_blur = 1.75`, blended splits).
- **Sky Fill:** `AMBIENT_SOURCE_SKY` (`#8DC2EC`, sky contribution `0.54`, energy `0.50`) prevents harsh black shadows while maintaining vibrant contrast.
- **Tonemapping:** `TONE_MAPPER_FILMIC` (`exposure = 0.90`, `white = 5.2`) eliminates chalky washed-out highlights on cream stucco and golden pavers.
- **Atmospheric Perspective Fog:** `fog_enabled = true`, `fog_light_color = #B4DCF2`, `fog_density = 0.0040`, `fog_aerial_perspective = 0.42` separates foreground/midground clarity from distant sculpted alpine mountains (`Mountain_0..5`).

## 2. Quality Tiers
- **Low:** Directional shadows/glow/fog disabled, `scaling_3d_scale = 0.85`, keeps basic 3D grass (`320`), trees, animated water & contact shadows.
- **Medium:** 2-split shadows (`58m`), subtle HDR glow (`0.22`), aerial fog, `820` grass tufts, `50%` particles.
- **High:** 4-split shadows (`75m`), full glow (`0.32`), `OmniLight3D` warm lanterns, full chimney smoke, wind leaves, fireflies & `1450` grass tufts.
