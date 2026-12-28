# Reference Q&A workflow

Use this when the user asks specific, lookup-style questions: "what does class X do," "is there an event for Y," "which Blueprint handles Z," "what's the right parent class for a custom walker."

These questions deserve **short, precise answers**. Don't pad with onboarding context — they already know what they're doing.

## Look it up live

If the `mist.*` MCP tools are connected, query the open editor instead of answering from memory:

- Which assets exist: `mist.find_assets`, `mist.get_assets_by_class`
- Parents and children: `mist.get_class_hierarchy`
- Members: `mist.get_blueprint_functions`, `mist.get_blueprint_variables`, `mist.get_blueprint_function_signature`
- Data such as recipes and stats: `mist.get_asset_fields`, `mist.export_content_report`

Use `mist.search_tools` when unsure of a tool name. If MCP is not connected, point the user to
[mist-mcp](https://github.com/bibu87/LastOasisModdingResources/blob/main/docs/mist-mcp.md), which also lists calls that report success without
applying anything. If you cannot verify that a class or function exists, say so.

## Where the field-tested detail lives

For gameplay/server questions that a lookup alone doesn't answer — *how* to give an item, hook a
kill, read chat, save a walker, get a mod to run at all — two deep-dive references carry
verified class-level recipes:

- `server-side-modding.md` — how to get server logic running (`MistModLogicActor` / `MistStartupActor`), the gameplay API cookbook (give item via
  `CommitContainerUpdate`, teleport via `ServerTeleportPlayer`, `SaveActorAndChildsToString`,
  `OnCharacterKilled`, chat via `MistPlayerMessengerComponent`), HTTP-from-BP via bundled VaRest,
  and the replication gotchas (net dormancy, client-RPC ownership).
- `maps-and-landscape.md` — landscape import crash / RVT black-render, `M_LAND_Ground` layers,
  UE 4.25 automation limits, and POI/camp placement via `MistPoiSpawnPosition` markers.

Pull from these instead of guessing at gameplay API details.

## Architectural facts that come up often

These are stable enough to answer from memory — but flag uncertainty if the user is acting on the answer in a way that would hurt to be wrong.

**Engine and project**
- Unreal Engine **4.25.4** (not 5).
- UE project name is **`Mist`** (`Mist.uproject`). All content lives under `Mist/Content/`.
- The Modkit ships a stripped editor; some standard UE features may be locked.

**Content folder layout** (under `Mist/Content/`):
- `Walkers/` — the iconic walking machines and their parts.
- `Items/` — weapons, tools, consumables, resources.
- `Buildings/` — placeable structures.
- `Creatures/` — wildlife and enemies.
- `UI/` — UMG widgets.
- `Maps/` — oases, levels.
- `Mods/` — **where your mod must live.** Anything else is dropped on package.

**Mod packaging** produces `.pak` (UE pak file) and on newer projects possibly `.utoc`/`.ucas` (IO Store). The Modkit's built-in tool handles this; manual `UnrealPak.exe` invocations are usually unnecessary.

**Server config**
- Servers use INI files in `Mist/Saved/Config/WindowsServer/` (or `LinuxServer/`).
- `Game.ini`, `GameUserSettings.ini`, `Engine.ini` are the typical override surfaces.
- Mod loading is driven by **MyRealm** at `https://myrealm.lastoasis.gg/` — `Mods=id1,id2,...` under Realm Gameplay settings.
- Launch flags (`-identifier`, `-CustomerKey`/`-ProviderKey`, `-noeac`, `-MapPath`, …) and the full launch script are in the repo's [host-a-modded-server guide](https://github.com/bibu87/LastOasisModdingResources/blob/main/docs/modkit-guides/host-a-modded-server.md); realm settings in [myrealm-configuration](https://github.com/bibu87/LastOasisModdingResources/blob/main/docs/myrealm-configuration.md). Cross-link those rather than reconstructing them from memory.
- **Server dependency lists are not auto-resolved** — every transitive dependency must be in `Mods=`, in load order. The server downloads listed mods itself, then needs a restart.

**Steam app IDs** (handy for `steamcmd`):
- Game: `903950`
- Dedicated Server: `920720`

## Blueprint patterns common in Last Oasis

When the user asks "how do I do X in a mod," these patterns recur:

- **Override a stock item's stats**: child-class the item Blueprint, change defaults in the new BP. Place new BP under `Mist/Content/Mods/<YourMod>/`. Don't touch the stock asset.
- **Replace an item across the game**: typically requires editing the relevant data table or item registry, which lives in stock content. Child-class and adjust where possible; if a true replacement is needed, this is where mods get fragile across game updates — flag this to the user.
- **Add a new item that crafts from a station**: new Item BP + new Recipe entry in the relevant recipe data structure + reference from the crafting station's recipe list. The exact recipe structure is in the Modkit assets — inspect them with MCP, or create them with `mist.create_item_template` and `mist.set_item_recipes`.
- **New UI panel**: child of `UserWidget`, placed under `Mist/Content/Mods/<YourMod>/UI/`. Use the MCP widget tools to inspect existing widgets.
- **Server-only logic** (e.g., balance changes that don't need client-side art): structure the mod so heavy logic runs in `Authority` branches; this also helps with bandwidth.

## Drafting code snippets

When the user wants a Blueprint pattern written out, use this format:

```
On <Event>:
  Branch: <condition>
    True →
      Set <Variable> to <value>
      Call <Function> on <target>
    False → (no-op)
```

For C++ snippets (rarer — most modding is Blueprint-only): write idiomatic UE 4.25 style (`UFUNCTION(BlueprintCallable)`, `UPROPERTY(EditDefaultsOnly)`, etc.). Note that the Modkit may not support C++ compilation in the same way as a full UE source build — verify with the user before recommending a C++-heavy approach.

For Python editor scripts (running inside the Modkit editor's Python console): only needed for what MCP cannot do. Iterate assets via `unreal.AssetRegistryHelpers` and read values from the class default object, not the asset. `unreal.Map` iterates keys only.

## Always end Q&A with

When the answer is even slightly uncertain — e.g., the user is about to ship something based on it — tell them to verify in PIE before packaging, and point them at the Discord for confirmation.
