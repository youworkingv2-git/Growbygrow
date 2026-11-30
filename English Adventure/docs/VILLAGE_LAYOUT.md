# Welcome Village Layout (`VILLAGE_LAYOUT.md`)

## 1. Zone Organization (Playable Coordinates in Meters via `Coord3D`)
- **Player Default Spawn:** `(0.0, 0.0, 5.625)` (`default_spawn: {640, 540}`) — south plaza overlook facing Professor Owl's Academy and the alpine mountains.
- **Central Stone-Curbed Plaza:** Center `(0.0, 0.0, 1.5)`, radius `5.7m` inner cobble (`#D4BE9A`) + `6.35m` slate stone border (`#545D6C`) + central compass mosaic ring.
- **Professor Owl (`professor_owl`):** `(0.0, 0.0, -2.34)` (`{640, 285}`) — in front of Academy stairs with `0.78m` safe local pacing.
- **Lily (`lily`):** `(10.0, 0.0, 3.28)` (`{960, 465}`) — near eastern garden spur with `1.15m` local garden stroll.
- **Village Signpost (`obj_village_sign`):** `(4.375, 0.0, 1.875)` — eastern edge of Central Plaza.
- **Village Treasure Chest (`obj_village_chest`):** `(-10.0, 0.0, 0.625)` — west supply clearing beside Supply Cottage & crates.
- **Fountain Square:** `(-5.0, 0.0, -1.0)` — upgraded multi-tier animated fountain with benches & stone wishing well (`(-8.4, 0, -2.6)`).
- **Eastern Gateway & Portal (`ToAlphabetMeadow`):** Pennant-draped `VillageGatewayArch3D` at `(13.6, 0, 1.3)` leading cleanly to portal `(16.5625, 0, 1.25)`.

## 2. Curved Road Network
Five Catmull-Rom curved road segments (`build_curved_road_mesh` + `build_curved_curb_mesh`) connect all gameplay hubs without sharp corners or obstacles:
1. Central Plaza ↔ Professor Owl's Academy (`road_north`, width `2.35m`)
2. Central Plaza ↔ West Supply Post & Treasure Chest (`road_west`, width `2.00m`)
3. Central Plaza ↔ Gateway Arch & Alphabet Meadow Portal (`road_east`, width `2.30m`)
4. Eastern Road ↔ Lily (`road_lily`, width `1.85m`)
5. Eastern Road ↔ Lily's Garden Cottage (`road_lily_house`, width `1.75m`)
