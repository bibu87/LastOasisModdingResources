# Onboarding workflow

Use this reference when the user is starting from zero or near-zero with the Last Oasis Modkit. The goal is to get them from "I want to mod" to "my mod is on the Workshop" with as few wrong turns as possible.

The user is Blueprint-comfortable in Unreal — don't explain what a Blueprint is. Do explain Last-Oasis-specific quirks they couldn't know.

## The two-track install

This catches almost everyone. Make sure the user understands they need both:

**Track 1 — The Modkit (development environment)**
- Lives on the **Epic Games Store** (free): `https://store.epicgames.com/en-US/p/last-oasis-modkit`
- This is a custom Unreal 4.25.4 editor pre-loaded with the Last Oasis project (`Mist.uproject`).
- Used to author mods, run Play-In-Editor (PIE), and package `.pak` files for the Workshop.

**Track 2 — The modded game / server (testing & playing)**
- Lives on **Steam**. Per the repo's [host-a-modded-server guide](https://github.com/bibu87/LastOasisModdingResources/blob/main/docs/modkit-guides/host-a-modded-server.md), the old **`SDKTest` branch requirement was lifted** — modded play now works on the **default** branch for both client (app `903950`) and dedicated server (app `920720`). Ignore "switch to SDKTest" / `-beta sdktest` steps in older docs and videos. (Client and server branches still have to match — default to default.)
- Easy Anti-Cheat must be disabled on modded servers — see `troubleshooting.md` if EAC errors appear.

If the user only has one of these, that's the first thing to fix.

## The first-mod walkthrough (suggested order)

If the user wants a structured path from zero to published, this is a good sequence. Adapt to their actual goal — don't railroad them through a walker mod if they want a UI mod.

1. **Install the Modkit from Epic** and let it download all assets (multi-GB).
2. **Open the Modkit**, let it compile shaders the first time (slow — expected).
3. **Browse the Content Browser** under `Mist/Content/`. The folder structure is the canonical map of what's moddable: `Walkers/`, `Items/`, `Buildings/`, `Creatures/`, `UI/`, `Maps/`, etc.
4. **Pick a tiny first change.** Suggested first mods, by category:
   - *Cosmetic*: duplicate an existing material, retint it, reassign it to a duplicated weapon Blueprint.
   - *Balance*: child-class an existing item Blueprint, override its damage/durability defaults.
   - *Content*: child-class a creature, change its mesh and stats. ("New walker from scratch" is **not** a beginner project — that's a multi-week build. See the YouTube walker tutorial linked in `resources.md`.)
5. **Mods must live in their own folder under `Mist/Content/Mods/<YourModName>/`.** Changes to base-game assets also ship if they are checked in the cook list, but they conflict with other mods more easily. New assets — and child Blueprints of stock assets — go in this folder. Tell the user to keep stock assets untouched and parent-class everything they want to override; this is the cleanest update-survival pattern.
6. **Test in PIE first.** The Modkit ships with Play-In-Editor support so you can validate the mod without packaging. Save iteration time — package only when PIE is clean.
7. **Package the mod** using the Modkit's mod-packaging tool (in the editor's mod menu). Output is a `.pak` plus its signature.
8. **Upload to Workshop** from the Modkit's built-in uploader. The user will need to be logged into Steam and own Last Oasis on Steam. The mod's Workshop ID is then how others install it.
9. **Test as a player**: on the default Steam branch (SDKTest no longer required — see Track 2), join a modded server (or host a local one), confirm the mod loads.

## Server-side setup, if the user is also hosting

`steamcmd` self-host (Windows):
```
steamcmd.exe +force_install_dir "C:\Steam\LastOSDK" +login anonymous +app_update 920720 validate +quit
```
(Default branch — no `-beta sdktest`. See the [host-a-modded-server guide](https://github.com/bibu87/LastOasisModdingResources/blob/main/docs/modkit-guides/host-a-modded-server.md) for the full launch script and flag reference.)

On **MyRealm** (`https://myrealm.lastoasis.gg/`), under your realm's Gameplay settings, add `Mods=<id1>,<id2>,...` including every dependency. The server downloads the listed mods, then stops; restart it to load them.

If the user is on a hosting provider (GTXGaming, BisectHosting, ZAP, Pingperfect, GPORTAL, etc.), point them to the provider-specific guides in `resources.md` rather than improvising.

For the full self-host walkthrough — launch script, every command-line flag explained, dependency rules, and a manual SteamCMD fallback — use the repo's own [host-a-modded-server guide](https://github.com/bibu87/LastOasisModdingResources/blob/main/docs/modkit-guides/host-a-modded-server.md) instead of reconstructing it here. Note: the old `-beta sdktest` requirement was lifted — modded play now works on the **default** Steam branch for both client (`903950`) and server (`920720`); ignore "switch to SDKTest" steps in older docs/videos.

## What to mention up front, every time

These come up enough that you can save the user pain by surfacing them before they hit the wall:

- **Modkit is on Epic, modded game is on Steam.** Most-common confusion.
- **Mods must live under `Mist/Content/Mods/<ModName>/`.** Only assets checked in the Mod Manager cook list ship.
- **Don't edit stock assets — child-class them.** Keeps the mod resilient to game updates.
- **PIE before packaging.** Faster iteration loop.
- **EAC must be off on modded servers.** Edit `Start.bat` or use the host's toggle.
- **Modkit is UE 4.25.4.** Don't open the project in a different Unreal version.
- **Season 6 / Modkit 2.0 broke older mods.** If updating an old project, expect rework.

## When to escalate them

If the user asks something the snapshot can't answer reliably (recent Modkit version specifics, new Blueprint classes added in a patch, current Workshop quirks), point them to the official Discord at `https://discord.gg/lastoasis`. The pinned docs there are the canonical source and Donkey Crew's modkit dev (Bryan, last known) is responsive in the modding channels.
