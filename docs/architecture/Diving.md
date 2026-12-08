# Diving

## Owns

- `src/server/Services/DiveService.luau`: air, depth, the dive bag, pickups, securing loot at the surface and the out-of-air blackout.
- `src/server/Services/LootService`: random treasure spawning by depth zone in `Workspace.Treasures`, and validated taking.
- `src/server/Services/SharkService`: shark spawns, chasing, hits, the repeller and detector alerts.
- `src/client/Controllers/DiveController`: air and bag display state, metal detector readings, pickup and repel input. Keys: pickup F / ButtonX, repel E / ButtonY.
- `src/client/Controllers/ViewmodelController`: while swimming in first person, poses the real arms toward the view (Motor6D or the new `AnimationConstraint` joints) and shows the equipped detector in the right hand, driven by `DiveController:GetReading()`. Tuning in `src/shared/Config/ViewmodelConfig.luau`.
- `src/client/Controllers/UIController/Screens/Hud`, `src/client/Controllers/UIController/Screens/Blackout.luau`: the dive HUD and blackout.
- `src/shared/Rules/Bag.luau` and `src/shared/Rules/Progression.luau`: pure rules for loot value, losses and upgrade stats.

## Outside the code

- `Workspace.Map` (Studio): `Seabed`, `Props` and `Boat`; treasures spawn only on hits inside `Map`.
- `ServerStorage.Prefabs.Shark` (Model with PrimaryPart) and `ServerStorage.Prefabs.Loot.<ItemId>` come from `blender/Shark` and `blender/Treasures`; without them code builds simple shapes.
- `ReplicatedStorage.Prefabs.Detectors.<DetectorId>` (Model, pivot at the grip, forward -Z) holds parts named `Body`, `Trim`, `Glow` (Neon lamp or screen) and optional `Needle` (turns around `Glow`). `blender/Detectors/Tools/place_detectors.luau` builds them from the inserted `Detectors` model; without them the client shows box placeholders and warns. Loot prefabs take colour and material from `LootConfig` unless they carry a `SurfaceAppearance`.
- `GameConfig.Map` picks which map's loot pools and trader this place uses; the lobby is a separate place.

## Invariants

- The server owns air, the bag and every loot value; clients send only a treasure `Uid` or a repel request.
- Loot is at risk until the diver surfaces: then the bag merges into `Inventory` in player data.
- Out of air keeps `AirOutKeep` of each item's value; a shark hit keeps `Shark.Keep`, takes `Shark.AirLoss` air and pushes the diver.
- Sharks never take damage; the repeller only makes them leave.

## Common changes

- Balance air, zones, tools, detectors, sharks and the repeller in `src/shared/Config/DiveConfig.luau`.
- Add items or a map's loot pools in `src/shared/Config/LootConfig.luau`.

## Known limitations

- Detectors read replicated treasure parts on the client, so streaming can hide treasures beyond the streaming radius.
- The hot-cold detector has a lamp but no sound yet: it needs an audio asset.
