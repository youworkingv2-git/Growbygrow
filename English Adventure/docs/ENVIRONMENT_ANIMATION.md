# Environment Animation (`ENVIRONMENT_ANIMATION.md`)

## 1. Living Village Animations
When the player stands still in Welcome Village, all world layers remain alive:
1. **Grass & Flowers (`stylized_grass_wind.gdshader`, `stylized_foliage_wind.gdshader`):** Multi-frequency gust waves bend 3D grass blades, flower petals, shrubs, and tree leaf clusters independently using world-space phase & `INSTANCE_CUSTOM` offsets (never moving as a single rigid block).
2. **Water System (`FountainController` + `stylized_water.gdshader` + `stylized_water_jet.gdshader`):** Radial ripples, scrolling UV arching water jets, upward plume spray, basin ring splash droplets, floating mist, and rotating crystal finial.
3. **Ambient Creatures (`AmbientLife3D`):**
   - **Butterflies:** 8 colorful butterflies fluttering in figure-8 paths above village flowerbeds.
   - **Soaring Birds & Perched Songbirds:** 4 birds gliding high across the valley sky + 3 songbirds hopping/looking around on Academy roof, Lily's roof, and the Gateway Arch.
4. **Atmospheric Motion:** Drifting 3D sky clouds (`SkyClouds3D`), sunlit falling leaves (`WindLeavesParticles`), golden dust/pollen motes (`AmbientParticles`), and gentle chimney smoke (`ChimneySmoke`).
5. **NPC Living Activity (`NpcController`):**
   - `professor_owl` (`0.78m` loop) and `lily` (`1.15m` loop) perform gentle bounded strolls around their posts with walk leg/arm animation and periodic pauses.
   - Approaching within `~5.2m` or interacting pauses strolling, smoothly turns the NPC toward the player, plays a friendly greeting wave, and keeps `DialogueManager` / `QuestManager` hooks 100% intact.
