# Economy

## Owns

- `src/server/Services/ShopService.luau`: upgrades, pickup tools and detectors bought for cash, detector equip, and selling loot.
- `src/server/Services/GearService.luau`: game pass ownership as player attributes, cosmetic equip and the scuba tank on characters.
- `src/client/Controllers/UIController/Screens/Shop.luau`, `src/client/Controllers/UIController/Screens/Trader.luau`, `src/client/Controllers/UIController/Screens/Store.luau`: the shop, trader and Robux store.
- `src/client/Components/ScreenPrompt.luau`: opens a screen from a tagged ProximityPrompt.

## Outside the code

- `Workspace.Map.Boat`: the `Speedboat` meshes (placed by `blender/Speedboat/Tools/place_speedboat.luau`) plus invisible parts tagged `Shop` (helm console) and `Trader` (aft counter), each with a ProximityPrompt tagged `ScreenPrompt` whose `Screen` attribute names the screen.
- Game pass ids live in `src/shared/Config/PassConfig.luau`; an id of 0 shows the pass as coming soon.

## Invariants

- Buying needs the player near a `Shop` part and selling near a `Trader` part; the server checks both.
- Pass perks read the player attributes `FastSprint` and `SharkDetector`; cosmetics need the attribute named by their `Pass`.

## Common changes

- Create the game passes on Roblox, then put their ids in `src/shared/Config/PassConfig.luau`.
- Add a cosmetic: an entry in `Cosmetics` and `CosmeticOrder`, plus its pass in `Passes`.

## Known limitations

- Cosmetics only recolour the scuba tank; detectors and pickup tools have no models yet.
