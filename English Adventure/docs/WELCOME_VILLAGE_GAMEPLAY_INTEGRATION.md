# Welcome Village Gameplay Integration (`WELCOME_VILLAGE_GAMEPLAY_INTEGRATION.md`)

## 1. Preserved Core Systems & Coordinates
All existing game managers (`GameStateManager`, `QuestManager`, `LearningEngine`, `MiniGameManager`, `DialogueManager`, `SaveLoadManager`, `SceneRouter`, `UIManager`) remain unchanged and fully operational:
- **Player Spawn:** `(0, 0, 5.625)` with smooth third-person camera (`DEFAULT_CAM_PITCH = -0.30`, `camera_distance = 5.8`, `SpringArm3D` collision `66`, occluder fade `16`).
- **NPCs:** `professor_owl` (`(0, 0, -2.34)`) and `lily` (`(10.0, 0, 3.28)`) with proximity-only nameplates (`~4.9m`), quest aura rings, `!`/`?`/`...` badges, and dialogue/minigame triggers.
- **Interactables & Portals:**
  - `obj_village_sign` (`(4.375, 0, 1.875)`) — unobstructed on Plaza edge.
  - `obj_village_chest` (`(-10.0, 0, 0.625)`) — clear in West Supply camp.
  - `ToAlphabetMeadow` (`(16.5625, 0, 1.25)`) — framed by the Pennant-Draped Eastern Gateway Arch (`(13.6, 0, 1.3)`).
- **UI Interaction Cues:** Proximity-only `InteractBanner` (`[E] Tương tác: ...` on PC / `Chạm: ...` + touch buttons on Mobile), icon-only `BottomDock`, `TopBar` + `QuestTracker`, and circular `MiniMapWidget`.
