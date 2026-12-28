# Canonical resources (annotated)

This is the full list of URLs to direct users to. Read this when the user asks "where do I learn X" or "what's the best resource for Y." Most of these are also indexed in the community resources repo at `https://github.com/bibu87/LastOasisModdingResources`.

## Tier 0 — written guides

The community repo has longer, maintained guides. Prefer cross-linking these over reconstructing hosting/dependency/map instructions from memory — they're the source of truth and stay current:

- **Host a modded server** — `https://github.com/bibu87/LastOasisModdingResources/blob/main/docs/modkit-guides/host-a-modded-server.md` — Windows+Linux launch scripts, every command-line flag explained (`-identifier`, `-noeac`, `-MapPath`, keys…), dependency rules, custom maps, verification checklist, pitfalls.
- **Official Modkit guide** — `Game/Modkit.MD` in the Modkit install — authoring, cooking, uploading, dependencies, MCP tool catalog.
- **MistMCP setup and pitfalls** — `https://github.com/bibu87/LastOasisModdingResources/blob/main/docs/mist-mcp.md`.
- **Port a mod from the old Modkit** — `https://github.com/bibu87/LastOasisModdingResources/blob/main/docs/modkit-guides/porting-a-mod-from-old-modkit.md` — `modKitVersion` 2 → 3 changes (incl. `modDependencies` shape).
- **MyRealm configuration** — `https://github.com/bibu87/LastOasisModdingResources/blob/main/docs/myrealm-configuration.md`.

## Tier 1 — start here, almost always

- **Official Discord** — `https://discord.gg/lastoasis`
  Primary support venue for the Modkit. Pinned docs, dedicated modkit channels, and Donkey Crew's modkit dev is responsive there. **This is the answer when the snapshot is stale or the question is volatile.**

- **Modkit download (Epic, free)** — `https://store.epicgames.com/en-US/p/last-oasis-modkit`
  The development environment. Custom UE 4.25.4 editor with the `Mist` project pre-loaded.

- **Official Modkit Drive folder** — `https://drive.google.com/drive/folders/1QqS5Z32g07FLpTja2g6oCUJ3YeJnqND1`
  Donkey Crew's shared assets, sample content, and documentation files for the Modkit.

- **Community resources repo (bibu87)** — `https://github.com/bibu87/LastOasisModdingResources`
  Hosting and porting guides, MCP setup, the Modkit cleanup launcher, asset recovery scripts, and a link index.

- **MyRealm portal** — `https://myrealm.lastoasis.gg/`
  Where users configure their realm — including which mods load via `Mods=id1,id2,...` under Realm Gameplay settings.

- **Steam Workshop hub** — `https://steamcommunity.com/app/903950/workshop/`
  Where mods are published and discovered. Workshop ID is the number at the end of each mod's URL.

## Tier 2 — context and announcements

- **Modkit announcement** — `https://store.steampowered.com/news/app/903950/view/4192362393727227355`
  Original April 2024 launch post. Useful for understanding what the Modkit is.

- **Dev tracker version** — `https://devtrackers.gg/last-oasis/p/5481db21-announcing-the-last-oasis-modkit`

- **Modkit 2.0 / Season 6 patch notes** — `https://steamdb.info/patchnotes/14480222/`
  Documents the breaking changes when Season 6 was merged into the Modkit branch. Important context if the user is updating an old mod.

- **Official support (Zendesk)** — `https://lastoasis.zendesk.com/`
  General game support, including dedicated server install articles.

## Tier 3 — wikis and game data

- **Last Oasis Fandom Wiki** — `https://lastoasis.fandom.com/wiki/Last_Oasis_Wiki`
  Game data: walkers, modules, items, mechanics. Useful for "what does this thing do in vanilla" questions.
- **Modules** — `https://lastoasis.fandom.com/wiki/Modules`
- **Dedicated Server (vanilla)** — `https://lastoasis.fandom.com/wiki/Last_Oasis_Dedicated_Server`
- **PCGamingWiki — Last Oasis** — `https://www.pcgamingwiki.com/wiki/Last_Oasis`
- **SteamDB — Last Oasis** — `https://steamdb.info/app/903950/`

## Tier 4 — video tutorials

Quality varies. The walker tutorial in particular — confirm to the user that the Modkit is **UE 4.25, not UE5**, regardless of what the video title says.

- **ModKit Tutorial — Creating a Walker** — `https://www.youtube.com/watch?v=4An9xyeI5Lc`
  Crash course on a custom walker build. Most-cited modkit tutorial. Multi-week project in scope.
- **Modkit Guide — How to Download & Basic Tips** — `https://www.youtube.com/watch?v=ul0IOHPTYxw`
- **Server with mods on Linux** — `https://m.youtube.com/watch?v=4J5es7emLyc`
- **Modkit Announcement** — `https://www.youtube.com/watch?v=5iAl_bPbu4E`
- **Last Oasis Isn't Dead Yet — S6 and Modkit Announced** — `https://www.youtube.com/watch?v=54I2IwbrcjM`
- **Last Oasis Classic (LOC)** — `https://www.youtube.com/watch?v=VzUD4T5XmTs`
- **Last Oasis S6 playlist** — `https://www.youtube.com/playlist?list=PL8y1rb7wU7yYhcDH2_Fa_ZRazH5MYX4SA`

## Tier 5 — server hosting provider guides

If the user is on a managed host, point them to the matching guide rather than improvising:

- **GTXGaming — install Workshop mods** — `https://www.gtxgaming.co.uk/clientarea/index.php?rp=/knowledgebase/894/How-to-install-Workshop-mods-on-your-Last-Oasis-dedicated-game-server.html`
- **GTXGaming — Realm setup** — `https://www.gtxgaming.co.uk/clientarea/knowledgebase/746/How-to-setup-your-Last-Oasis-Realm.html`
- **BisectHosting — install mods** — `https://www.bisecthosting.com/clients/index.php?rp=/knowledgebase/1770/How-to-install-mods-on-a-Last-Oasis-server.html`
- **ZAP-Hosting — Create a Realm** — `https://zap-hosting.com/guides/docs/lastoasis-createrealm/`
- **Pingperfect — Realm setup** — `https://pingperfect.com/knowledgebase/924/Last-Oasis--Realm-Setup-and-Configuration.html`
- **Pingperfect — MyRealm explained** — `https://pingperfect.com/knowledgebase/926/Last-Oasis--MyRealm-Explained.html`
- **GPORTAL Wiki** — `https://www.g-portal.com/wiki/en/last-oasis/`
- **Survival Servers** — `https://www.survivalservers.com/wiki/index.php?title=How_to_Create_a_Last_Oasis_Server_Guide`
- **IONOS** — `https://www.ionos.com/digitalguide/server/know-how/create-last-oasis-private-server/`
- **Official dedicated server install** — `https://lastoasis.zendesk.com/hc/en-us/articles/360043917851-Last-Oasis-Dedicated-Server-Server-Installation`

## Tier 6 — community

- **Official Discord** (also Tier 1) — `https://discord.com/invite/lastoasis`
- **Last Oasis Community Discord** — `https://discord.me/lastoasiscommunity`
  Trading, LFG, clan stuff. Less Modkit-focused but a good general community.
- **DISBOARD listing** — `https://disboard.org/server/440538424991154177`
- **LastOasis.de** — `https://lastoasis.de` (German-speaking community)
- **Steam Community Hub** — `https://steamcommunity.com/app/903950`

## Tier 7 — community tools and open source

- **dm94/lastoasisbot** — `https://github.com/dm94/lastoasisbot`
  Discord bot with crafting calculator, trade system, walker control, clan tech. Useful as a reference for how community tools talk to the game's data structures.
- **Jamie96ITS/WindowsGSM.LastOasis** — `https://github.com/Jamie96ITS/WindowsGSM.LastOasis`
  WindowsGSM plugin for managing dedicated servers on Windows.

## Notable flagship mods (good reference reading)

- **Oasis Adrift** by Xanjis — adds airships as a parallel progression path. Workshop ID `3120415400`. Discord `https://discord.gg/HK8cCw2NpR`. Multi-year project, useful as an example of total-conversion scope.

## How to use this list in answers

- For "I want to start," combine Tier 1 (Modkit + Discord + bibu87 repo) with `onboarding.md`.
- For "what does class X do," query the editor through MistMCP.
- For "how do I configure my host," match them to the right Tier 5 guide.
- For anything that smells volatile or version-specific, send them to the Discord (Tier 1).
