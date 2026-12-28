# Hosting a Modded Last Oasis Server

> **Source:** Variant of the official Donkey Crew doc [*ModKit Guide — 1) Host a Modded Server*](https://docs.google.com/document/d/1V8jJdzFYfUv4UTnQS7uEU99rdu9njwvoh4V5mn8L_7U/). Expanded with platform-specific install paths, a full command-line reference, and dependency-list rules. Verify volatile claims against the [#modkit channels on the official Discord](https://discord.gg/lastoasis).

Hosting a modded server is mechanically the same as hosting a normal Last Oasis private server — same binary, same MyRealm setup, plus a `Mods=` list in the realm's Gameplay settings that names every mod and all of their dependencies.

> **Heads-up if you're following older guides:** modded play used to require both client and server to switch to the `SDKTest` Steam branch. That requirement was lifted — the default Last Oasis branch (Steam app `903950` for the client, `920720` for the dedicated server) supports modded play directly. You can ignore any `-beta sdktest` flags / "switch to SDKTest" instructions in older docs and videos.

This guide covers Windows and Linux. For the realm-management side (creating the realm, getting your `CustomerKey` / `ProviderKey`), start at the **MyRealm portal**: <https://myrealm.lastoasis.gg/>.

---

## Prerequisites

- A MyRealm account with a created realm. From the realm panel you'll get:
  - **CustomerKey** and **ProviderKey** — your launch script needs both.
  - The **`Mods=` Gameplay setting** — comma-separated list of Workshop IDs the realm should load.
- The dedicated server installed via SteamCMD (app `920720`, default branch).
- A way to run the server binary as long-lived process — Task Scheduler / NSSM on Windows, systemd on Linux, or a TTY/screen session if you're just testing.
- Inbound firewall holes for your chosen game and query ports (5911 / 5961 in the examples below).

### Install the dedicated server (Windows)

```
steamcmd.exe +force_install_dir "C:\Steam\LastOSDK" +login anonymous +app_update 920720 validate +quit
```

### Install the dedicated server (Linux)

```
./steamcmd.sh +force_install_dir ./LastOSDK +login anonymous +app_update 920720 validate +quit
```

If the anonymous download is refused (SteamCMD exit code 8), sign in with an account that owns Last Oasis.

### Client side

Just have Last Oasis installed on the default Steam branch — no opt-in required. The branches between client and server still need to match (default to default). If you're on a Beta branch for any reason, switch off it.

---

## Launch script (Windows example)

The official sample, expanded for clarity:

```bat
@echo off
cd /d "Mist\Binaries\Win64\"

start MistServer-Win64-Shipping.exe ^
  -SteamDedicatedServerAppId=903950 ^
  -identifier="my server" ^
  -port=5911 ^
  -QueryPort=5961 ^
  -log -messaging -noupnp ^
  -NoLiveServer ^
  -EnableCheats ^
  -backendapiurloverride="backend.last-oasis.com" ^
  -CustomerKey=YourCustomerKey ^
  -ProviderKey=YourProviderKey ^
  -slots=100 ^
  -OverrideConnectionAddress=YourIP ^
  -noeac
```

> The original doc presents this as a single line; use either form. The carat (`^`) line continuations only work in `.bat`/`.cmd` files, not interactive PowerShell. If you copy-paste into a script, save with **CRLF line endings**.

### Linux equivalent

```bash
#!/usr/bin/env bash
cd "Mist/Binaries/Linux"
./MistServer-Linux-Shipping \
  -SteamDedicatedServerAppId=903950 \
  -identifier="my server" \
  -port=5911 \
  -QueryPort=5961 \
  -log -messaging -noupnp \
  -NoLiveServer \
  -EnableCheats \
  -backendapiurloverride="backend.last-oasis.com" \
  -CustomerKey=YourCustomerKey \
  -ProviderKey=YourProviderKey \
  -slots=100 \
  -OverrideConnectionAddress=YourIP \
  -noeac
```

On Linux you also need a `steam_appid.txt` file with the contents `903950` placed next to the server binary, otherwise SteamAPI startup fails. (Windows doesn't need this — the SteamCMD install handles it.)

```
echo 903950 > steam_appid.txt
```

---

## Command-line flags, explained

| Flag | What it does |
| --- | --- |
| `-SteamDedicatedServerAppId=903950` | The game's Steam app ID — required for SteamAPI registration. |
| `-identifier="my server"` | Internal identifier used to label the server in MyRealm and in log file names. **Not** what players see in the server browser — the public name comes from MyRealm. |
| `-port=5911` | UDP game port. Players connect here. |
| `-QueryPort=5961` | UDP Steam query port. Required for Steam server browser visibility. |
| `-log` | Open a separate log window (Windows) / write logs to `Saved/Logs/` (both). |
| `-messaging` | Enables UE messaging bus — needed by some monitoring tools. |
| `-noupnp` | Skip UPnP port-forward attempts. Recommended on a real server with explicit firewall rules. |
| `-NoLiveServer` | Don't try to register with the *live* matchmaking — required for modded servers, which use a different list. |
| `-EnableCheats` | Enables admin commands; mandatory for modded testing/event realms. |
| `-backendapiurloverride="backend.last-oasis.com"` | Points the server at the production backend. Leave as shown unless an admin tells you otherwise. |
| `-CustomerKey=...` | From MyRealm. Identifies the realm-owner account. |
| `-ProviderKey=...` | From MyRealm. Identifies the hosting environment. |
| `-slots=100` | Max concurrent players. |
| `-OverrideConnectionAddress=YourIP` | The public IP/hostname players will be told to reconnect to. Required if the server's autodetected address is wrong (LAN, NAT, multi-homed). |
| `-noeac` | Disable Easy Anti-Cheat. **Required for any modded server** — EAC and mods don't coexist. |
| `-MapPath="/Game/Mods/.../..."` | *Optional.* Loads a custom map instead of the MyRealm-configured one. See [Custom maps](#custom-maps). |

---

## Getting your mods onto the server

List the mods in **MyRealm → Realm → Gameplay → `Mods=`**, for example `Mods=1234567890,1234567891`. According to the Modkit's own documentation (`Game/Modkit.MD`), the server does the rest:

1. It starts on an empty waiting map until the backend assigns it a tile.
2. It fetches the realm's mod list and downloads missing or outdated items anonymously from the Workshop. The documentation says no Steam client or login is needed, but see [If mods do not load](#if-mods-do-not-load).
3. **It then stops, and does not restart itself.** Run it under something that restarts it: systemd, NSSM, a container restart policy, or a loop in your script.
4. On the next start it mounts the mods and loads the assigned map.

Installed mods end up in `Mist/Content/Mods/<WORKSHOP_ID>/`, each with at least `modinfo.json` and `<WORKSHOP_ID>.pak`.

### Rules for the list

- **Include every dependency.** They are not resolved for you; a mod's dependencies are in `modDependencies` in its `modinfo.json` and at the top of its Workshop description.
- **Order matters.** It is the load order, so put dependencies before the mods that need them.
- Players' clients download the same list when they join and ask for a restart before the mods are active.

### If mods do not load

In tests up to August 2026, before the current documentation, the server crashed as soon as a mod was present unless a Steam client was running on the same machine. If you still see this:

- **Log says `Steam services are not available`, then a crash in `GetModInfo`:** install the Steam client on the server machine and keep it signed in. Use a different account from the one you play on. On Linux, SteamCMD alone was not enough.
- **Stuck at `Download progress: 0.0%` on the first start with a new mod:** restart the server once.
- **Players connect, then drop after exactly 60 seconds:** check for `steamclient64.dll`, `tier0_s64.dll` and `vstdlib_s64.dll` in `Mist/Binaries/Win64/`. Copies placed there by hand break player authentication; move them out.
- **A custom map fails with `Failed to load package` and `Could not find class`:** the server build is older than the Modkit build that cooked the map. Update the server.

### Manual download (fallback)

If the automatic download fails, or your server build predates it, fetch the mod with SteamCMD:

```
steamcmd.exe +force_install_dir "C:\Steam\LastOSDK" +login anonymous +"workshop_download_item 903950 <MOD_ID>" +quit
```

Copy `steamapps/workshop/content/903950/<MOD_ID>/` into `Mist/Content/Mods/` and restart the server.

---

## Custom maps

A custom map lives inside a mod, for example `/Game/Mods/MyEventMod/Maps/EventArena01`. Match the capitalisation exactly and leave off the `.umap` suffix. The map must be:

- checked in the mod's cook list, so it appears in `assetsToCook`
- part of a mod in the realm's `Mods=` list

There are two ways to select it:

- **Per tile, through the realm.** `Modkit.MD` describes configuring the full package path as a tile's map. Whether the MyRealm portal shows a field for this may vary, so check the live UI.
- **On the launch line**, which overrides the realm's map for that server process:

  ```
  -MapPath="/Game/Mods/MyEventMod/Maps/EventArena01"
  ```

  Each realm that needs a different map needs its own launch script.

If players get a black screen or fall through the world on their first join, have them join a normal-map realm with the same `Mods=` list first, restart the client, and then join the custom map.

To author terrain, the Modkit includes WorldMachine projects in `Game/Utils/WorldMachine/`.

---

## Identifying your server in the browser

There's currently no separate "modded server" tab. Modded and vanilla servers appear in the same list. Convention: **prefix your public server name with `[MODDED]`** so players can tell them apart.

The browser-visible name comes from **MyRealm → Realm → Identity → Realm Name** ([reference](../myrealm-configuration.md#31-identity)), not the launch line. The `-identifier=` flag is just an internal label used in MyRealm's server list and log file names; setting it to `"[MODDED] my event realm"` only helps you find the server in your own admin tooling, it does not change what players see.

---

## Verification checklist after launch

- [ ] Server log shows `LogLoad: Game Engine Initialized.` and no `error: missing mod ...` lines.
- [ ] The server appears in Steam's server browser at `<YourIP>:<QueryPort>`.
- [ ] You can connect from a Last Oasis client (default branch — same branch as the server).
- [ ] Modded content (items, walkers, recipes) actually appears in-game — not just the realm boots.
- [ ] If using a custom map, `LogWorld: ... Loading map /Game/Mods/...` near the start of the boot log matches your `-MapPath`.

---

## Common pitfalls

- **Server exits shortly after its first start.** Expected when it has just downloaded mods. Start it again, or run it under a supervisor that does.
- **"Failed to mount mod ID …" on boot.** Almost always a missing dependency. Add the missing ID to `Mods=` and restart.
- **Server boots but no mods load.** `Mods=` is empty in MyRealm, or the file paths under `Mist/Content/Mods/` don't match the listed IDs (e.g. you copied the inner folder one level too deep — there should be one folder per mod ID directly under `Mods/`).
- **Players can see the server but can't join.** Branch mismatch — both client and server must be on the same Steam branch (default for both, in current builds).
- **Clients connect but immediately get "version mismatch" / kicked.** A mod was updated on Workshop and the server hasn't pulled the new version yet. Restart the server so it downloads the update.
- **EAC kicks players off.** Forgot `-noeac` on the launch line. EAC is incompatible with modded play.
- **Server uses the wrong public IP.** Set `-OverrideConnectionAddress=YourPublicIP`. Without it, the server may report a private/LAN address to the matchmaker and players will see "connection failed" after the lobby.

---

## Related guides

- [MyRealm configuration](../myrealm-configuration.md) — the realm side: `Mods=`, access, gameplay settings.
- Hosting-provider-specific guides linked from the [main README](../../README.md#hosting-provider-guides).
