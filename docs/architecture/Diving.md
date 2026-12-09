# Diving

## Owns

- `src/server/Services/DiveService.luau`: air, depth, the dive bag, validated digging, securing loot at the surface and the out-of-air blackout.
- `src/server/Services/LootService`: buried treasure by depth zone (invisible markers in `Workspace.Treasures`), finding the one under a dig and its reveal in `Workspace.Revealed`.
- `src/server/Services/SharkService`: shark spawns, the approach, circle, wind-up and charge phases, the tap fight, bites and detector alerts.
- `src/client/Controllers/DiveController`: air and bag display state, detector readings, digging (`F` / ButtonX, hold), the sand seep over buried loot, fight taps (LMB / ButtonR2 or the on-screen meter), dive sounds and the reveal animation.
- `src/client/Controllers/ViewmodelController`: while swimming in first person, poses the real arms toward the view (Motor6D or the new `AnimationConstraint` joints), scoops the left arm at the dig spot and shows the equipped detector in the right hand, driven by `DiveController:GetReading()`. Tuning in `src/shared/Config/ViewmodelConfig.luau`.
- `src/client/Controllers/UIController/Screens/Hud`, `src/client/Controllers/UIController/Screens/Blackout.luau`: the dive HUD (dig and fight meters) and blackout.
- `src/shared/Rules/Bag.luau`, `src/shared/Rules/Progression.luau` and `src/shared/Rules/SharkFight.luau`: pure rules for loot value, losses, upgrade stats and the decaying fight meter.
- `tools/audio/make-sounds.luau`: synthesises `assets/sounds/Shark` and `assets/sounds/Dive` as WAVs; run `./scripts/prepare-audio.ps1` after it.

## Outside the code

- Treasures are buried only in Terrain `Sand` or `Mud`, never within a few studs of a colliding part in `Map.Props` (see [Seabed](Seabed.md)).
- `ServerStorage.Prefabs.Shark` (Model with PrimaryPart) and `ServerStorage.Prefabs.Loot.<ItemId>` come from `blender/Shark` and `blender/Treasures`; without them code builds simple shapes. Loot prefabs only appear for the reveal.
- `ReplicatedStorage.Prefabs.Detectors.<DetectorId>` (Model, pivot at the grip, forward -Z) holds parts named `Body`, `Trim`, `Glow` (Neon lamp or screen) and optional `Needle` (turns around `Glow`). `blender/Detectors/Tools/place_detectors.luau` builds them from the inserted `Detectors` model; without them the client shows box placeholders and warns. Loot prefabs take colour and material from `LootConfig` unless they carry a `SurfaceAppearance`.
- `GameConfig.Map` picks which map's loot pools and trader this place uses; the lobby is a separate place.

## Invariants

- The server owns air, the bag, every loot value and which treasure a dig finds; clients send only a dig point and fight taps.
- Loot shows only as a faint sand seep rising from the sand over it (`DiveController/Seep.luau`, client-only); detectors (reading the markers) and digging (`DigTime` per tool, finds the nearest treasure within the tool's `DigRadius`) reveal it.
- Loot is at risk until the diver surfaces: then the bag merges into `Inventory` in player data.
- Out of air keeps `AirOutKeep` of each item's value; a shark bite keeps `Shark.Keep`, takes `Shark.AirLoss` air and pushes the diver.
- Sharks never take damage: filling the fight meter (`FightTaps` of the zone, decaying by `FightDecay`) before the charge lands makes them leave; otherwise they bite and leave.

## Common changes

- Balance air, zones, tools, digging, detectors and sharks in `src/shared/Config/DiveConfig.luau`.
- Add items or a map's loot pools in `src/shared/Config/LootConfig.luau`.
- Change a sound: edit `tools/audio/make-sounds.luau`, run it and `./scripts/prepare-audio.ps1`, then sync assets.

## Known limitations

- Detectors read replicated treasure markers on the client, so exploiters can see buried loot, and streaming can hide markers beyond the streaming radius.
- The hot-cold detector has a lamp but no sound yet.
