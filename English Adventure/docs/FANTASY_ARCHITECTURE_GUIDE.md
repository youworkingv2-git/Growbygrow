# Fantasy Architecture Guide (`FANTASY_ARCHITECTURE_GUIDE.md`)

## 1. Modular Procedural Kit (`PropFactory3D` + `StylizedMeshKit`)
All Welcome Village buildings are constructed from multi-part procedural 3D meshes (`SurfaceTool` `ArrayMesh` + beveled structural timbers) with separate PBR `StandardMaterial3D` materials for stucco walls, dark timber frames, stone plinths, brick chimney flues, stepped roof shingles, brass crests, iron barrel hoops, cloth awnings, and warm emissive leaded glass.

### Roof Geometry (`StylizedMeshKit.build_shingle_roof_mesh`)
- Replaces flat prism triangles with **5 overlapping stepped shingle courses** (`tile_rows = 5`), flared eaves, thick ridge cap beam, heavy diagonal timber bargeboards, and a stone-and-brick chimney with rising `ChimneySmoke` `CPUParticles3D`.

## 2. Building Variants in Welcome Village
1. **Professor Owl's Grand Academy (`style = "academy"` at `(0, 0, -7.8)`):**
   - Cream stucco + dark timber Tudor framing, stepped **Royal Indigo-Violet (`#514A88`)** shingled roof.
   - Left-wing **Half-Timbered Clocktower** on stone base with golden clock face & pointed violet spire.
   - Arched oak door, stone steps, glowing leaded gable/side windows, front window flower boxes & shutters, barrel planters, outdoor **Bookshelf**, **"Professor Owl's Academy" `Label3D` nameplate**, and adjacent **Magic Lectern** (`(-2.15, 0, -4.35)`).
2. **Lily's Garden Cottage (`style = "garden_cottage"` at `(11.6, 0, -4.6)`):**
   - **Coral-Red (`#C85348`)** stepped shingle roof draped with **climbing roof ivy**, terracotta side wing annex, overflowing window flower boxes, and blue garden mailbox.
3. **Explorer's Supply & Barrel Workshop (`style = "supply_post"` at `(-11.8, 0, -4.8)`):**
   - **Cobalt-Blue (`#465F9B`)** stepped shingle roof, **striped purple/cream cloth veranda awning**, **Giant Oak Barrel Wing** with iron hoops, stacked firewood, supply signboard, and crates.
4. **Village Round Watchtower (`build_round_watchtower()` at `(15.4, 0, 7.0)`):**
   - Cylindrical stone masonry tower, arched oak doorway, timber collar, 3-tier conical terracotta roof (`#C9543B`), golden finial & fluttering flag.

## 3. Collision & Camera Occlusion
- Every cottage & tower includes solid architecture collision (`collision_layer = 32 | 64`) for both Player movement and `SpringArm3D` camera collision, plus a camera-fade occluder volume on layer `16`.
