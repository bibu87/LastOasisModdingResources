# Known crashes and silent failures

Read this before driving the editor through MCP or Python, and when the editor crashes. Everything
here was hit while building real mods on the UE 4.25.4 Modkit between September and December 2026.
"Likely" marks a cause that was inferred, not proven. A Modkit update may have fixed some of these.

**Save before anything risky.** A crash loses unsaved Blueprint edits, and the next start waits for
someone to pick a mod in the selection dialog.

## Where to look

- Editor log: `%LOCALAPPDATA%\Mist\Saved\Logs\Mist.log`. The cook writes to `Game\Saved\Logs\`.
- Crash reports: `%LOCALAPPDATA%\Mist\Saved\Crashes\`, newest folder, `CrashContext.runtime-xml`. The
  `<Frames>` list has the call stack even when `<ErrorMessage>` is empty.
- No crash folder and the log just stops: check the Windows Application event log.
- No Blueprint frames in the stack usually means the mod's graph is not the direct cause.

## Play-In-Editor (PIE)

| Trigger | Result | Do instead |
| --- | --- | --- |
| Compiling or editing a Blueprint while PIE runs | Stack overflow in the gameplay debugger | Stop PIE right after reading each result, then edit |
| Kicking a PIE client | Crash at once or at the next PIE start (not every time) | Test kicking last, then restart the editor |
| `/setservertime` | Likely desync: the server rejects all movement and hits miss. Log: `ServerMove: TimeStamp expired` | Restart PIE; do not trust that test run |
| Starting PIE while another mod your mod depends on is missing from `Content\Mods\` | Crash while loading data tables, or Blueprint references lost | Restore the dependency first (the repo's `modkit-cleanup` scripts do this). Never save a Blueprint in that state |
| New map: "The level actor is not set up properly" | PIE exits | Set the level Blueprint's parent class to `MistLevelActor`, then **compile and save it** |

## Editor Python during PIE

While Python runs, remote calls appear to run locally, so a server-to-client call can loop until
the stack overflows. `try/except` does not catch any of these.

| Do not | Do instead |
| --- | --- |
| Trigger anything that counts for an achievement (spawn or man a walker, drink) | Use real input or chat commands such as `/SpawnWalkerQuality` |
| Call `apply_damage`, or bind damage events to Python functions | Test damage with real input or from a Blueprint; poll health from Python |
| Use `set_editor_property` on a component of a live actor | Change it from Blueprint code |
| Call `SetClan` on a player | Test clan logic on a real server |
| Force a mob to target something it has not registered, or remove its controller | Drive its combat component |
| Call Mist UI toggle functions | Send the real key press |
| Use `EditorAssetLibrary` | Scan assets before starting PIE; it returns nothing during PIE |

`add_item_of_class` and `equip_item_of_class` only change the server copy; the client never sees it.
Type `/giveitem <ItemAssetName> <count>` in the game chat instead.

## Editor Python at any time

- **Empty engine arrays:** slicing or joining an empty `unreal.Array` crashes
  (`Assertion failed: Count>0`). Wrap it first: `list(arr)[:n]`, `list(a) + list(b)`.
- **Class default objects:** only read and write properties. Calling gameplay functions on them crashes.
- `EditorLoadingAndSavingUtils.load_map` through the bridge crashes; use `mist.open_level`.
- `set_lod_from_static_mesh` on a mesh with generated LODs crashes. `set_lods` can drop faces or fling
  vertices, so compare bounds and surface area afterwards.
- Reading a binary file with `load_file_to_string` likely crashes; read it outside the editor.
- The bundled Python is 2.7. If `py` returns `handled: false`, enable the Python Editor Script Plugin
  again and restart; Modkit updates can turn it off.

## Assets and widgets

- **Restoring base assets:** `mist.restore_base_assets` once wrote corrupt files *and* removed the
  backups. Copy `Game\Modkit\AssetBackup\` elsewhere first. A valid `.uasset` starts with the bytes
  `C1 83 2A 9E`; check before restarting.
- **Reusing a widget name:** deleting a widget and adding another with the same name crashes. Use a new
  name.
- **Deleting an asset that has loaded children** crashes. Rebuild it in place.
- **Deleting or restructuring a function whose graph tab is open** crashes on the next click in that tab.
  Close the tab first.
- **`UserDefinedStruct` made with the generic `create_asset`** crashes when opened.
- **Bulk layer exports:** about 300 full-size landscape layers in one session ended in heap corruption.
  Export one map per session.
- **`ForcePlaceableSelected` on a building screen that was never opened** crashes. Use
  `MistOasisPlayerController.ForceBuildingUI(template, quality)`, with quality `0` for templates that do
  not use quality, such as walkers, and `-1` otherwise.

## Fails without an error

- **`BeginPlay` never fires in a new Actor Blueprint.** The default event nodes can be disabled
  placeholders. Delete the node, compile, and add the override again. `Tick` stayed dead even then; use
  a looping `K2_SetTimer`.
- **`K2_SetTimer` with time `0.0`** clears the timer.
- **Compile returns `up_to_date`:** nothing was recompiled. Symptom: a data table row is found but the
  struct is empty. Make a real change and compile again.
- **Deleting a variable** removes its nodes and can break the exec chain, and the Blueprint still compiles.
- **Collision borrowed through `complex_collision_mesh`** can be missing after a restart. Put the
  collision mesh on its own hidden component, and test right after a fresh start.
- **Some copies of a stone wall part are invisible but cast shadows:** the `M_StoneWall` materials
  move vertices per instance. Use a material instance with `RandomOffsetDistance=0`,
  `TextureWorldPositionOffset=0` and `CollapseVertsMin`/`CollapseVertsMax` at `-100`.

## Cooking

- **Every cook starts from zero:** an earlier cook probably crashed before writing its metadata. Look
  for the fatal error near the end of the cook log. One known cause is the dev texture
  `T_PlayerMap_ThirdPersonExampleMap` ("source art in an invalid format"); excluding
  `/Game/Mist/Maps/Dev` from cooking should avoid it, but that was not tested.
- **`mist.start_cook` fails at once** when the Modkit path contains a space, such as `Program Files`.
  Cook from the Mod Manager instead.

## Dedicated server

- **Crash in `FMistModUtils::GetModInfo` after "Steam services are not available"**, or players dropped
  after exactly 60 seconds: see the
  [hosting guide](https://github.com/bibu87/LastOasisModdingResources/blob/main/docs/modkit-guides/host-a-modded-server.md#if-mods-do-not-load).
- **`Failed to load package` for a custom map, with `Could not find class ...` above it:** the server
  build is older than the Modkit that cooked the map. Update the server.
