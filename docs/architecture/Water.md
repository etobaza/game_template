# Water

## Owns

- `src/client/Controllers/WaterController`: the client-only wave surface, its camera follow and underwater fog, tint and blur.
- `src/client/Controllers/SwimController`: custom swimming (no Terrain water), sprint stamina, surfacing and jumping out.
- `src/client/Controllers/CameraController.luau`: locks first person (`GameConfig.CameraMode`). Modals free the mouse; the Store opens with B.
- `src/shared/Utils/Waves.luau`: wave height and slope, shared by the surface, swimming and depth readouts.
- `blender/Water`: the surface master (`build_water.py`): a 2000-stud skinned grid with UVs every `Surface.Snap` studs, 389 `Wave*` bones on a `RootPart` (those past `FadeEnd`, out to the edge, stay still), plus a flat `WaterTile`.
- `src/shared/Config/WaterConfig.luau`: sea level, waves, mesh density and underwater look.

## Outside the code

- The client clones `ReplicatedStorage.Prefabs.Water.WaterSurface` (Model: `RootPart` holding the bones, plus the skinned MeshPart) and the `WaterTile` MeshPart. Strip the import's `InitialPoses`, `AnimationController` and `Motor6D`s; the client welds the parts, since bones only deform a mesh in their own assembly. Without them it warns and shows flat Parts.
- Set `DoubleSided` on both MeshParts in Studio so the surface shows from below. A `SurfaceAppearance` on them replaces the colour and material from `Look`.
- `StarterPlayer.EnableMouseLockOption` is off so Shift can sprint.
- A swimmer within `LadderReach` behind a part tagged `Ladder` (invisible, `LookVector` toward the deck, top at the deck surface) grabs it by moving toward it or jumping; W or Space climbs, S or Ctrl climbs down, and the top hands over to the climb path onto the deck. The boat has one: `Map.Boat.Ladder` at the stern.

## Invariants

- Water exists only on clients; the server measures depth against `WaterConfig.SurfaceY` without waves.
- Waves are driven by server time, so every client sees the same surface.
- While swimming, every character part but the root is in the `Swim.LimbGroup` collision group (registered by `DiveService`, collides with nothing), and the swimmer hovers `FloorClearance` above any floor with no pitch, so the seabed never tilts the body.
- Swim input reads `Humanoid.MoveDirection` and tilts it by the camera pitch. In first person the swimmer faces the camera yaw, so the viewmodel arms stay in view.
- Jumping at the surface climbs any ledge found ahead (`Climb.luau`: rays within `LedgeReach`, up to `MaxClimb`) by moving the root along a scripted path over `ClimbTime`; with no ledge it is a plain `ExitBoost` jump. Swimming resumes as soon as a falling character is `EnterDepth` under water, and the Humanoid is held in the Physics state while swimming, so it never lands on the seabed and walks. This place has no `PlayerModule` in `PlayerScripts`, so never read `GetControls()`.
- Only bone `Transform`s animate: height plus tilt from the wave slope. Each wave fades out on bones spaced wider than `Length / FullDetail`, and every wave fades between `FadeStart` and `FadeEnd`, so the mesh edge stays flat.
- The mesh and 24 horizon tiles move together in `Surface.Snap` steps (the UV period), so a texture stays locked to the world and the tile edges stay flush.

## Common changes

- Retune waves or the sea colour in `src/shared/Config/WaterConfig.luau`; keep bone fades in mind for short waves.
- Change swim feel (speed, acceleration, float height, jump-out boost) under `Swim` in `src/shared/Config/DiveConfig.luau`.

## Known limitations

- Swimming puts the Humanoid in the Physics state and drives it with a LinearVelocity, so default swim animations come from the character's `Animate` script.
- Map bounds are soft: the client stops outward motion past `DiveConfig.MapRadius`.
