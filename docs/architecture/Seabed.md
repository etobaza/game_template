# Seabed

## Owns

- `blender/Seabed`: the seabed prop master (`build_seabed.py`): rocks, crags, stalagmites, pebbles, kelp, sea grass and the fish, each with its pivot at the bottom centre and vertex colours.
- `blender/Seabed/Tools/place_terrain.luau`: Studio script that writes the smooth Terrain seabed (Sand, Mud in the deep) from the map's height function.
- `blender/Seabed/Tools/place_seabed.luau`: Studio script that turns the inserted `Seabed` model into templates and scatters props with a fixed seed.
- `src/client/Controllers/MarineController`: client-only fish schools that wander, keep between seabed and surface and scatter from the diver, and the kelp and grass sway near the camera. Tuning in `src/shared/Config/MarineConfig.luau`.

## Outside the code

- `Workspace.Terrain` is the seabed; `Workspace.Map.Props` holds colliding rocks, crags and stalagmites plus non-colliding pebbles, columns and ruin blocks; `Workspace.Map.Flora` holds kelp and sea grass (no collision, no queries).
- `ServerStorage.Prefabs.Seabed.<Name>` holds the prop templates the placement script clones; `ReplicatedStorage.Prefabs.Fish` is the fish the client clones (tinted per school).

## Invariants

- Fish and the flora sway exist only on clients and never collide or block queries.
- Props never reach within 4 studs of the surface and keep clear of the boat.

## Common changes

- Rebuild the seabed: run `place_terrain.luau`, then insert the `Seabed` model and run `place_seabed.luau` in Studio, then save the place.
- Change density or depth bands of props in the `kinds` table of `place_seabed.luau`.

## Known limitations

- Prop collisions use the default MeshPart fidelity; the script cannot set `CollisionFidelity`.
