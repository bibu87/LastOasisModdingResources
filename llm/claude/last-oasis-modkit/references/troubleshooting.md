# Troubleshooting workflow

Use this when the user reports something is broken: crashes, packaging failures, mods not loading, server errors, EAC problems, Workshop issues, "it works in PIE but not on the server," etc.

The goal is **fast diagnosis**: ask the smallest set of questions that narrows the problem, then suggest the fix. Don't make them paste their whole log unless you actually need it.

## Diagnostic order — ask these in this order

1. **Where does it fail?** (Modkit editor / packaging / Workshop upload / game client / dedicated server)
2. **What did it do last time it worked?** (If it's a regression, the change since then is the lead.)
3. **What's the error message — exact text?** (Don't paraphrase.)
4. **Modkit version?** (Was the user updated past Modkit 2.0 / Season 6 merge?)
5. **Solo or with other mods loaded?** (Mod conflicts are common.)

That five-question set narrows ~80% of cases.

## Common failure modes and their fixes

### Packaging fails / "Asset not found in mod folder"
- **Cause**: an asset the mod needs is not checked in the Mod Manager cook list, or its path changed since the list was refreshed.
- **Fix**: save everything, refresh the cook list, and check the missing asset. Leave a base-game asset unchecked only if the shipped game has the same version. With MCP, `mist.get_cook_plan` explains what is included and why.
- **Diagnostic**: Modkit Output Log shows which assets were excluded. Ask the user to share that snippet.

### Packaging fails with shader/cook errors
- **Cause**: usually a material referencing a missing texture, a Blueprint with compile errors, or a corrupted asset.
- **Fix**: open the editor's Message Log (Window → Developer Tools → Message Log) — it surfaces compile errors before the cook reaches them. Fix all red errors, then repackage.
- **Diagnostic**: did the project compile cleanly in the editor before packaging? If not, that's the lead.

### Mod uploads to Workshop but doesn't appear in-game
- **Causes** (in rough frequency order):
  1. Client/server branch mismatch. Modded play now runs on the **default** branch (the old `SDKTest` requirement was lifted — see `onboarding.md`); both client and server must be on the **same** branch (default to default).
  2. Server isn't pointed at the mod ID via MyRealm `Mods=...`.
  3. The server downloaded the mod but was not restarted afterwards.
  4. Mod was uploaded but Workshop visibility is set to private/friends-only.
- **Diagnostic**: ask the user to confirm each of these in order.

### Server crashes at boot in `GetModInfo` after "Steam services are not available"
- **Cause**: the server found a mod but has no Steam session. Seen up to August 2026.
- **Fix**: keep a signed-in Steam client running on the server machine, on a different account from the player's. Do not copy Steam DLLs next to the server exe; that breaks player logins. Details in the [hosting guide](https://github.com/bibu87/LastOasisModdingResources/blob/main/docs/modkit-guides/host-a-modded-server.md#if-mods-do-not-load).

### Server crashes on load with EAC error
- **Cause**: Easy Anti-Cheat is incompatible with modded servers.
- **Fix**: edit the server's `Start.bat` to disable EAC (most hosts expose this as a toggle in their control panel). The exact flag depends on the host — point to the host-specific guide in `resources.md`.
- **Note**: official servers run EAC. There is no path to mods on official servers — this is by design, not a bug.

### "Works in PIE, breaks on dedicated server"
- **Cause**: usually replication. PIE forgives a lot of multiplayer mistakes.
- **Common patterns**:
  - Logic running on the wrong side (client only / authority only) — wrap in `Has Authority` / `Switch Has Authority` nodes.
  - Variables not marked `Replicated` or `RepNotify` when they should be.
  - Spawning actors on clients without authority.
- **Fix**: ask what the mod *does* and where the logic lives. The diagnosis is almost always "this should be authority-only and isn't" or vice versa.
- **See `server-side-modding.md` §7** for the class-level detail on the replication gotchas (net dormancy, client-RPC ownership, `TMap`/`TSet` replication, Custom-Events-only RPCs, PIE dual-world).

### `OnRep_*` fires once on spawn, then never again (placeable)
- **Cause**: LO placeables go **net dormant** after initial spawn replication, so later replicated-property changes don't push to clients — even though server prints confirm the change.
- **Fix**: after mutating a replicated property server-side, call **`Force Net Update`** (target = Self). For actors that mutate often, `Flush Net Dormancy` once at construction.

### Client→server RPC dropped: "No owning connection for actor X. Function Y will not be processed."
- **Cause**: LO placeables are server-owned; direct client→server RPCs to them are rejected.
- **Fix**: route the RPC through an actor the client owns — temp-own the target during interaction, or a per-player proxy actor owned by the PC (see `server-side-modding.md` §7). This is how vanilla chest deposit/withdraw works.

### VaRest request never completes / handler never fires (server mod)
- **Cause**: `Process URL` was called before `Bind Event to On Request Complete`. On localhost the response beats a late bind, so the completion delegate is missed. Classic "it works when I add a breakpoint" race.
- **Fix**: for every VaRest request, **bind the completion event first, then `Process URL`.**

### Imported landscape renders flat black
- **Cause**: `M_LAND_Ground` samples Runtime Virtual Textures; a fresh landscape has no RVT setup, so it renders black regardless of whether weightmaps imported correctly.
- **Fix**: set "Render to Virtual Textures" on the landscape + all streaming-proxy tiles (order: `[0]=RVT_LandscapeHeight`, `[1]=RVT_Landscape`), place the two `MistRuntimeVirtualTextureVolume` actors sized to the landscape, and add a movable Sky Light. Full steps in `maps-and-landscape.md`.

### Editor crashes on "New Landscape → Import" (access violation 0x70)
- **Cause**: a layer row has a weightmap assigned but Layer Info = None (assigning `M_LAND_Ground` auto-populates ~99 null-LayerInfo rows). Import null-derefs `LayerInfo`.
- **Fix**: import heightmap-only first (Material = None), or use World Composition → Import Tiled Landscape with only the layers you want (each with valid LayerInfo + weightmap). Also verify weightmaps are 8-bit grayscale at the heightmap resolution. See `maps-and-landscape.md`.

### Server fails to boot: "Failed to mount mod …" / missing dependency
- **Cause**: a referenced mod's dependency isn't listed/present. The server does **not** auto-resolve dependency trees the way the Steam client does for subscribers.
- **Fix**: add every transitive dependency ID to `Mods=`, then restart. See the repo's [host-a-modded-server](https://github.com/bibu87/LastOasisModdingResources/blob/main/docs/modkit-guides/host-a-modded-server.md#common-pitfalls) guide.

### Mod loads but the changes don't appear in-game
- **Causes**:
  1. The mod's Blueprint changes are on a child class that nothing references. Check the spawn/registry path that should produce the modded version.
  2. A data table override didn't actually replace the source the game reads.
  3. Asset path mismatch — the mod ships the asset under a path the game doesn't look at.
- **Diagnostic**: in PIE, place an actor of the modded class manually and confirm the changes show up. If they do, the load path is the issue (not the mod itself).

### Multiple mods loaded, one or more aren't working
- **Cause**: Workshop mods that touch the same systems can conflict. The order of IDs in the realm's `Mods=` list is the load order.
- **Diagnostic**: disable mods one at a time until the conflict is found. Then check whether the two mods child-class the same parent or override the same data table.
- **Fix**: pick one, document the conflict on the Workshop page. There's no general dependency-resolution system — the community manages this socially.

### "MyRealm shows my mod ID but it isn't loading"
- **Causes**:
  1. The automatic download failed, so the files are missing from `Mist/Content/Mods/`.
  2. The server hasn't restarted since the config change, or since it downloaded the mod.
  3. Mod ID typo in the `Mods=` field.
- **Diagnostic**: SSH or open the server's filesystem. Confirm the mod folder exists at the expected path.

### Editor crashes while working, in PIE, or from a script
- See `known-crashes.md` for known triggers, and for where to find the log and crash report.

### Modkit editor crashes on launch / asset load
- **Causes**: usually corrupted DDC (derived data cache) or a project plugin issue.
- **Fix attempts**:
  1. Close the editor, delete `Intermediate/` and `DerivedDataCache/`, relaunch (slow but often works). **Never delete `Game/Saved/`: `Saved/Mods/` holds the source of the user's mods.** Back it up first in any case.
  2. Verify the Modkit install via Epic.
  3. Check that the user has enough disk space — UE 4.25 is generous with cache.

### "I updated to Modkit 2.0 / Season 6 and my mod broke"
- **Cause**: the Season 6 changes were merged into the Modkit branch knowing they would break older mods. Donkey Crew flagged this in the May 2024 update.
- **Fix**: this is migration work, not a bug. Identify which subsystems the mod touches that were changed (walker power, tool rebalance, recipe restructures are the big ones), and update the mod's child classes / overrides to match the new stock structures.

## When to send them to the Discord

If the diagnostics here don't match the symptoms, or the error message is unfamiliar, point them to `https://discord.gg/lastoasis` and tell them to post in the modding channels with:

- Modkit version (and whether they're on Modkit 2.0).
- Steam branch (default or a beta).
- Exact error text.
- What they did last that worked.
- The relevant snippet of the Modkit / server log.

That's enough for the modkit dev or community to triage. Don't have them post less than that — it'll just round-trip.
