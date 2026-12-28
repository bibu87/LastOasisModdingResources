# Server-side & gameplay-logic modding

Use this when the user is building a **mod that runs logic on the server** — gameplay
systems, not just cosmetics/balance. Things like: react to kills, give/take items, teleport
players, save/rebuild walkers, read chat commands, talk to an HTTP backend, drive a custom
deployable.

These are **field-tested findings** (extracted from shipped community mods + hands-on work,
mostly against Modkit 2.0 / UE 4.25.4). Class and function names are accurate to when they
were captured, but **exact Blueprint pin types/arity should be confirmed in-editor** — the
compiled `.uasset` byte layout hides some of that. When in doubt, open the referenced mod
asset and copy the node graph, and always verify in PIE before packaging.

Reference implementation worth opening: **Oasis Adrift** (Xanjis's public airship mod, Workshop
`3120415400`) does chat-command interception and VaRest HTTP from a server actor. For the other
techniques below (kill hooks, walker save/restore, clan-storage deployables), the most reliable
approach is to open whatever mod on your machine already does the thing — look under
`Game/Saved/Mods/` — and copy its node graph, since the compiled `.uasset` is the ground truth.

---

## 1. Getting server logic to run at all

The game provides entry points for mods (documented in `Game/Modkit.MD`, *Runtime mod entry
points*). They run **only on a dedicated server**:

| Base class | What happens | Use for |
| --- | --- | --- |
| `MistModLogicActor` or `MistStartupActor` | Every Blueprint subclass under `/Game/Mods` is spawned at the identity transform | Managers: timers, components, replication, state |
| `MistModLogicBlueprint` | `OnModInitialized` is called on the class default object | One-off setup without state |

So create `BP_<Mod>Manager` as a child of `MistModLogicActor` under `Content/Mods/<YourMod>/`,
start from `BeginPlay`, and make sure it is in the cook list.

- **Every** matching subclass is spawned, so do not leave test subclasses in the mod.
- Players and streamed content may not exist yet at `BeginPlay`; use the discovery timer in §2.
- Clients only see the actor if you make it replicate.

**Older pattern:** many existing mods instead edit `OasisGameMode` to spawn their manager. Two mods
that both edit it cannot stack, so avoid this in new mods and expect it when reading old ones.
The same conflict applies to any stock asset two mods both edit (e.g. `Player.uasset`, see §4).

**modinfo hygiene:** list your new BPs, and any stock asset you modified, in `assetsToCook` /
`modifiedAssets`. Pinning `assetHashes` + `enforceSameMods=WarningOnly` avoids hard version
kicks while iterating. (Porting note: the `modinfo.json` shape changed between modKitVersion 2
and 3 — see the repo's [porting guide](https://github.com/bibu87/LastOasisModdingResources/blob/main/docs/modkit-guides/porting-a-mod-from-old-modkit.md).)

## 2. Authority + the discovery-timer pattern

Server gameplay logic must run **authority-side** (`Has Authority` / `Switch Has Authority`).
PIE forgives replication mistakes that a dedicated server won't — see `troubleshooting.md`.

Because there's no per-actor spawn feed to bind to, the standard way to hook existing actors
(players, walkers) is a **discovery timer** on your manager:

```
BeginPlay → Set Timer by Function Name (every ~1–2 s, looping) → Discover:
  Get All Actors Of Class (MistPlayer / MistWalker)
  For Each → if not already seen (track a Set<Actor>):
      bind the delegates you need on it (kill / damage / chat)
      add to the seen-set
```

Bind once per actor (the seen-set prevents rebinding each tick). Trade-off: up to one poll
interval of latency before a just-joined player is hooked. This same timer is where you bind
kills (§4) and chat (§5).

## 3. Gameplay API cookbook (Blueprint-exposed Mist classes)

**Core classes:** pawn `MistPlayer` (⊂ `MistCharacter`); controller `MistOasisPlayerController`
(⊂ `MistPlayerController`); state `MistOasisPlayerState` (⊂ `MistPlayerState`). Static libs
`MistBlueprintLibrary`, `MistWorldTravelBlueprintLibrary`. Bases at `/Game/Mist/Logic/Game/Oasis*`.

### Resolve a player by character id, then teleport
- **By id:** `MistBlueprintLibrary::GetPlayerFromCharacterId(CharacterId : Int64) → Player`
  (cast → `MistOasisPlayerController` → `GetControlledPawn` → `MistPlayer`).
- **Id getter:** `GetCharacterId` (on character/controller/state → **Int64**); clans via
  `GetClanId` (Int64).
- **Teleport (in-tile):** `MistPlayer::ServerTeleportPlayer(FTransform)` — server RPC,
  authoritative + synced (prefer this from server code); `SetActorLocation(teleport=true)` also
  works. Build the transform with `MakeTransform(location, rotation)`.
- **Cross-tile travel is NOT exposed to Blueprint** — it's native and portal-driven
  (`MistWorldTravelPortal`, `MistPlayerWorldTravelComponent`). No `TravelToTile` node exists;
  route players through a portal overlap instead.
- **Id gotcha (see §8):** IDs are Int64 and UE 4.25 has no reliable String→Int64 node. If your
  id arrives as a string, **iterate `Get All Actors Of Class(MistPlayer)` and compare in string
  space** rather than calling `GetPlayerFromCharacterId`.

### Give an item to a player
- Player inventory component = **`CharacterContainer`** (`CharacterContainer_C`, ⊂
  `MistContainerComponent`). Fetch with `Get Component By Class(CharacterContainer)` off the
  `MistPlayer` pawn — **there is no `GetInventory` getter.**
- An item is a **`Class<MistItemTemplate>`** (a class ref, not an object). Item defs live under
  `/Game/Mist/Data/Items/**`. **There is no runtime name→class lookup and no stock name→class
  DataTable** — author a `Map<String, MistItemTemplate (Class Ref)>` on your manager and `Find`
  by name, or ship your own DataTable.
- Add path: `Make Struct MistItem (Template = the class)` →
  **`CommitContainerUpdate(ItemToAdd, NumItemsToAdd = count, ItemToRemove = empty,
  NumItemsToRemove = 0, bForce = true)`** → returns `bool`. This is the **only** add path (no
  `AddItem`/`GiveItem` node). `MistItem` has no count field — quantity is `NumItemsToAdd`.
  **Wire the bool return into your success/failure path** — a rejected give is silent otherwise.
- Don't use `ToMistItems` for arbitrary give(name,count) — it's recipe-based (fixed quantity).
- **Liquid caveat:** liquids (`MistLiquidItemTemplate`, e.g. `NormalWater`) can't go in the
  backpack `CharacterContainer` — they need a waterskin/canteen, so `CommitContainerUpdate`
  returns `false`. Test with a plain resource (`Wood`/`Stone`/`Flint`/`Hide`/`Fiber`).

### Inventory / containers / bases
- Components: `MistContainerComponent`, `MistInventoryComponentBP`, `MistInteractableInventoryComponent`,
  `MistCraftingStationComponent`. Funcs: `GetItemCount`, `GetItemAvailableSpace`,
  `CommitContainerUpdate`, and on `MistInventoryComponentBP`: `add_item`/`remove_item`/`take_items`/
  `filter_items`, `get_item_count_from_all_player_containers` (clan-wide stockpile), events
  `on_item_added`/`on_item_used`.
- Every base: `FoundationStructure` (`/Game/Mist/Logic/Building/FoundationStructure`) exposes
  `items_containers` (all chest containers), `on_part_registered`/`on_part_unregistered`, and
  from any `StructurePart` call `get_foundation_structure`. Chests inherit from **`StructurePart`**
  (not `BaseContainer`).
- **Crafting-station pull logic is C++-only** — `Furnace`/`BlacksmithStation`/etc. expose no
  "find containers / pull resources" BP functions. You can only opt a container out via
  `server_set_container_remote_crafting=false` (the "Allow Remote Crafting" toggle). Design
  *with* that flag rather than trying to intercept station pulls.
- **Placeable init timing:** `get_foundation_structure` returns **null at `BeginPlay`** — a
  placeable's foundation isn't wired yet. Do base-scanning / setup in **`Event On Placeable
  Constructed`** instead.
- **`on_container_slot_updated` pins are stale.** It fires *before* the inventory transaction
  commits, with `Slot = 0` / `Template = null` — unusable for reading *what* changed. Treat it as
  a bare "something changed" signal (then re-scan), or drive the logic off a timer.
- **Refreshing an open chest UI:** `Force Net Update` does **not** repaint a container someone has
  open. Call `CommitContainerUpdate(container, slot, player)` for each of the container's
  `user_players`, with **`slot = -1`** for a full refresh.
- **Adding to the chest window:** bind `On Opened` / `On Closed` on the chest's
  `MistInteractableInventoryComponent` and show your own widget next to it. Both fire on the client of
  the player who opened it. `Custom Inventory Widget` replaces the whole window instead.

### Clan gating
`MistClanPermissionComponent`, `MistClanOwnershipComponent`. Check a player against an owner
before touching their storage; scope "nearby containers" queries by `clan_permission_component`.

### Serialize / save & rebuild a walker (or any actor + children)
- **Save:** `MistBlueprintLibrary::SaveActorAndChildsToString(walker)` → returns a
  **`MistSerializedData` struct** (the name lies — it's a struct, not a string). For disk/network,
  wrap to base64 separately; for in-memory keep the struct.
- **Restore (deferred spawn is mandatory):**
  `BeginDeferredActorSpawnFromClass(Class, SpawnTransform, CollisionHandlingOverride =
  AdjustIfPossibleButAlwaysSpawn)` → **between begin and finish** call
  `MistBlueprintLibrary::LoadActorAndChildsFromString(deferredActor, MistSerializedData)` (so
  parts wire up) → `FinishSpawningActor`. Then ownership:
  `Get Component By Class(MistClanOwnershipComponent) → SetOwnerClan(MistClanInfo)`.
- **Class constraint:** restore applies saved state onto an already-spawned chassis, so you
  must know the walker's class up front. Capture `GetClass` at save time (store the class ref, or
  a `GetPathName` string + a name→class DataTable for a round-trip). `GetClass` on a BP walker
  (e.g. `Buffalo_C`) is spawnable.

### Build a walker part-by-part (native construction)
LO builds walkers through construction sites. Base `WalkerConstruction`
(`/Game/Mist/Props/VehicleParts/Data/WalkerConstruction`); real logic is native
`MistConstructionSiteComponent` (`BuildUp`/`BuildStatus`, `OnPartConstructed`). On the part
component **`MistConstructionPartComponent`**:
- `Get Requirements` → that part's cost as (item **class**, quantity) pairs (self-describing
  bill-of-materials — no manual cost table).
- `Set to Constructed` → marks a part built (server-authority). Loop frame → legs → wings,
  pulling each part's requirements from storage, to build programmatically.

Per walker, the placeables live under `/Game/Mist/Props/Vehicles/<Walker>/Construction/` and
`.../Parts/Construction/` (legs/wings are tiered, e.g. `_T2`/`_T3`).

## 4. Server-side game events

**Kills — native delegate `OnCharacterKilled`** on `MistCharacter`/`MistPlayer` (fires
server-side). Cleanest: **override `Event On Character Killed`** on a Player subclass, or
`Bind Event to OnCharacterKilled` on a held ref. Params: victim = `Self`; `InInstigator` =
killer (`Controller`); `Reason` = `EMistKillReason`. IDs: victim = `Self → GetPlayerState →
Cast MistOasisPlayerState → GetCharacterId`; killer = same off `InInstigator`'s pawn/state;
clans via `GetClanId`. **Cost:** this means modifying/reparenting `Player.uasset` — a *second*
stock-asset modification, so add `Player` to `modifiedAssets` and mind
the singleton-stacking rule (§1).

**Walker destruction — NO native delegate.** `MistWalker` has no `OnWalkerDestroyed`. Detect
via engine `OnTakeAnyDamage` on the walker root + read `Health <= 0` (damage is applied *before*
the event, so `Health` in the handler is the post-hit value). **Don't use `OnDestroyed`** — it
also fires on tile-unload/travel/despawn and over-reports non-kills. Identity = the **`BlueprintGuid`**
property (a Guid, no getter — just VariableGet). Owner = **clan only** via `GetClanId` (there is
no owner-character id on a walker; live pilot via `GetControllingCharacter`, null when parked).

**Generic damage — engine `OnTakeAnyDamage`** (server-auth) on any character/walker: params
`DamagedActor, Damage(float), DamageType, InstigatedBy(Controller), DamageCauser`. `OnTakePointDamage`
adds hit location/bone.

**There is no GameMode/GameState kill-feed delegate** — every mod builds its own kill layer by
binding `OnCharacterKilled` and forwarding through a custom BP interface to its manager/GameState.

**Aimed clicks and melee.** Bind on the player's `MistMeleeCombatComponent` (`get_combat_component`) at
runtime, without editing base assets: `on_combat_action_changed`, `melee_hit_event`,
`melee_hit_received_event`. Right click shows up as the `BLOCK` action (tested with a repair hammer). Do not poll the button flags;
they read false even while the button is held. `MistItemTemplate.ReceiveItemUsed` is not a click
hook: it is the inventory *Use* action, and it consumes the item.

## 5. Chat interception (chat commands)

Component **`MistPlayerMessengerComponent`** lives on the PlayerController (property
`MessengerComponent`, also via `GetComponentByClass`).
- Bindable delegate: **`MessageReceivedEvent(MistBaseMessageData*)`**.
- Reply to a player: **`ClientAddNotificationChatMessage`** (also `ClientAddInformationMessage`,
  `ClientAddAnnouncementMessage`, `ClientAddMapChatMessage`, `ClientAddClanChatMessage`).
- Incoming chat arrives via `ServerMapChat`/`ServerClanChat` RPCs; chat type enum
  `EMistMessageLogChatType`.

**Pattern (OasisAdrift `BP_AirshipHUDGranter` is the reference):** in the discovery timer (§2),
`GetComponentByClass(MistPlayerMessengerComponent)` on each `MistOasisPlayerController` → Bind
`MessageReceivedEvent` → in the handler **cast payload to `MistChatMessageData`** (pins:
`SenderData → CharacterId`, and message `Text` → `Conv_TextToString`) → `Switch on String` over
your command prefixes (e.g. `!give`, `!tp`) → act → reply via `ClientAddNotificationChatMessage`.
Verify in PIE: whether the event fires once per message or once per recipient component
(dedupe by handling only when sender id matches the component owner if needed).

## 6. HTTP from a server-side mod (talking to a backend)

The Modkit ships **VaRest** (`/Game/Plugins/VaRest`, Runtime module, whitelisted **Win64 +
Linux**) and **EasyJsonParser** — so a **Blueprint-only** mod can do HTTP + JSON **on the
dedicated server**, no C++. This is how a server mod reaches an external service.

- **VaRest bind-order rule (important):** for every request, **`Bind Event to On Request
  Complete` BEFORE `Process URL`.** On localhost the response can return in <1 ms and beat a
  late bind, so the completion delegate never fires. Build request → set verb/headers/fields →
  **bind** → **then** Process URL.
- **Reading server launch args from BP:** `KismetSystemLibrary::GetCommandLine` returns the full
  process command line — parse it for launch flags (e.g. the server's `-identifier=` value; see
  the [host-a-modded-server guide](https://github.com/bibu87/LastOasisModdingResources/blob/main/docs/modkit-guides/host-a-modded-server.md) for the
  flag list). Note `-identifier` values can be **quoted with spaces** (`-identifier="my server"`),
  so handle quotes when parsing. In PIE this returns the *editor's* command line (no server
  flags) — fall back to a default for PIE testing.

## 7. Replication gotchas that only bite on a real server

**Placed actors are NET DORMANT.** After initial spawn replication, LO placeables go dormant, so
subsequent replicated-property changes **don't push to clients** and `OnRep_*` never fires again.
Symptom: OnRep fires once on spawn, never on later mutations, even though server prints confirm
the change. **Fix:** after mutating a replicated property server-side, call **`Force Net Update`**
(target = Self). For actors that mutate often, `Flush Net Dormancy` once at construction is
reasonable (heavier — wakes fully from dormancy).

**Client→server RPCs to server-owned actors get dropped** ("No owning connection for actor X").
LO placeables are server-owned, so direct client→server RPCs to them fail. Route the RPC through
an actor the client owns: either temp-own the target while interacting (Set Owner on open/close;
last-opener-wins caveat), or spawn a **per-player proxy actor** owned by the player's PC that
holds the RunOnServer RPCs (with `Only Relevant to Owner = true`). This is how vanilla chest
deposit/withdraw works.

**`TMap` / `TSet` can't be marked Replicated (UE 4.25).** Keep the map/set server-side as the
canonical store and replicate a **parallel `Array<Struct>` with `RepNotify`**, rebuilt from the
map after every server mutation. Clients read the array; its `OnRep` drives their UI.

**Only Custom Events can be RPCs — not Functions.** A function in the Functions panel marked "Run
on Server" **silently runs locally on the caller**. Server RPCs must be **Custom Events** in the
Event Graph (`Replicates = Run on Server`, Reliable); put the actual work in a plain local
function the Custom Event calls.

**PIE listen-server has two worlds for one host.** Even with a single human (host = server +
client 0), the server-side and client-side copies of an actor are separate instances, and the
host's own `OnRep_*` does **not** fire on the authoring machine. If a widget on the host must
react to a server-side change, call your update dispatcher **directly** after the mutation (on top
of `OnRep`) — remote clients still get it via `OnRep`, so this costs them nothing.

## 8. ID handling — Int64 vs String (UE 4.25)

Character/clan ids are **Int64**. UE 4.25 has **no reliable String→Int64 node**. Converting
Int64→Text with the default formatter adds **comma digit-grouping** (`251,545,...`) which breaks
downstream string matching/lookups. Rules:
- Compare ids in **string space** (iterate-and-compare) when your id source is a string.
- Convert Int64→String via `To Text (Integer64)` → `To String (Text)` (plain "ToString
  (Integer64)" is hard to find off the pin), and strip grouping if the formatter added it.

## 9. Deployable-mod skeleton

For a placeable that manages base storage / does clan-aware logic, the reusable skeleton is: a
`BP_<Deployable>` (+ proxy actor per §7), a `Data/Placeable/*` definition, a `Data/TechTree/*`
unlock node, an entry in `CachedPlaceablesCosts`, and config UMG. Drive auto-behavior from
`on_item_added` on its inventory component; scope queries by `clan_permission_component`.

---

## Related

- Repo guides: [host a modded server](https://github.com/bibu87/LastOasisModdingResources/blob/main/docs/modkit-guides/host-a-modded-server.md),
  [MistMCP setup and pitfalls](https://github.com/bibu87/LastOasisModdingResources/blob/main/docs/mist-mcp.md).
- `reference.md` — quick architectural facts + live lookup through MCP.
- `maps-and-landscape.md` — the custom-map / landscape side.
- `known-crashes.md` — editor, PIE, Python and MCP crashes.
- `troubleshooting.md` — the server-vs-PIE failure modes referenced above.
