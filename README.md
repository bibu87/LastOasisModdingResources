# Last Oasis Modding Resources

A curated index of resources for modding [Last Oasis](https://store.steampowered.com/app/903950/Last_Oasis/) — the nomadic survival MMO by Donkey Crew. The official Modkit was released in April 2024 (with Modkit 2.0 following alongside Season 6) and is built on Unreal Engine 4.25.4.

## Repository Contents

The Modkit now ships with its own documentation (`Game/Modkit.MD`) and an MCP server that gives AI assistants live access to the editor. This repo covers what those do not:

| What | Use it to |
| --- | --- |
| [AI with the Modkit (MistMCP)](docs/mist-mcp.md) | Connect an assistant to the editor and avoid known pitfalls |
| [Host a modded server](docs/modkit-guides/host-a-modded-server.md) | Install, launch and configure a server, including custom maps |
| [MyRealm configuration](docs/myrealm-configuration.md) | Look up realm and gameplay settings |
| [Port a mod from the old Modkit](docs/modkit-guides/porting-a-mod-from-old-modkit.md) | Move a v2 mod to v3, with the [`mod_workflow.py`](scripts/README.md) wizard |
| [Clean-start launcher](scripts/modkit-cleanup/) | Start the Modkit without leftovers from the previous mod |
| [Asset recovery tools](scripts/uasset/) | Inspect and repair `.uasset` files the editor damaged or cannot load |
| [Claude skill](llm/claude/) | Give Claude Last Oasis modding knowledge |

The older API dumps, extraction scripts, recipe viewers and authoring guides are in the [`pre-mcp-archive`](https://github.com/bibu87/LastOasisModdingResources/tree/pre-mcp-archive) tag.

## Official Links

- **Modkit Download (Free)** — [Last Oasis ModKit on Epic Games Store](https://store.epicgames.com/en-US/p/last-oasis-modkit)
- **Official Modkit Resources (Google Drive)** — [Modkit assets, samples & docs](https://drive.google.com/drive/folders/1QqS5Z32g07FLpTja2g6oCUJ3YeJnqND1)
- **Official Discord** — [discord.gg/lastoasis](https://discord.gg/lastoasis) — dedicated channels for ModKit assistance, mod development, and documentation
- **MyRealm Portal** — [myrealm.lastoasis.gg](https://myrealm.lastoasis.gg/) — manage custom realms (add `Mods=[id,id,...]` under Realm → Gameplay)

## Mod Distribution

- **Steam Workshop** — [Last Oasis Workshop hub](https://steamcommunity.com/app/903950/workshop/) · [About the Workshop](https://steamcommunity.com/workshop/about/?appid=903950)

## Video Tutorials

- [Last Oasis ModKit Tutorial — Creating a Walker](https://www.youtube.com/watch?v=4An9xyeI5Lc) — crash course on building a custom walker in the Modkit (note: the video calls it UE5; the Modkit is actually UE 4.25.4)
- [Last Oasis Modkit Guide — How to Download & Basic Tips](https://www.youtube.com/watch?v=ul0IOHPTYxw)
- [Tutorial: How to create a server with mods on Linux](https://m.youtube.com/watch?v=4J5es7emLyc) — server-side mod setup

## Modded Server Hosting

To host or join a modded server: self-host the dedicated server (Steam app `920720`), list your Workshop mod IDs and their dependencies in `Mods=` under your realm's Gameplay settings on MyRealm, and restart the server after it has downloaded them. The default branch supports modded play — no Beta/SDKTest opt-in needed. Full walkthrough — install, launch flags, dependency rules, custom maps — at [docs/modkit-guides/host-a-modded-server.md](docs/modkit-guides/host-a-modded-server.md). MyRealm field-by-field reference at [docs/myrealm-configuration.md](docs/myrealm-configuration.md). Community-collected setup pack (server-manager `.bat`, mod list spreadsheet, fix files, knowledgebase doc) at [Custom Server Tutorial — Google Drive](https://drive.google.com/drive/folders/12XluuJtzn8Fgo3YgX2zfqR35t5dok3NC).

### Hosting provider guides
- [GTXGaming — How to install Workshop mods on a Last Oasis server](https://www.gtxgaming.co.uk/clientarea/index.php?rp=/knowledgebase/894/How-to-install-Workshop-mods-on-your-Last-Oasis-dedicated-game-server.html)
- [GTXGaming — How to setup your Last Oasis Realm](https://www.gtxgaming.co.uk/clientarea/knowledgebase/746/How-to-setup-your-Last-Oasis-Realm.html)
- [BisectHosting — Install mods on a Last Oasis server](https://www.bisecthosting.com/clients/index.php?rp=/knowledgebase/1770/How-to-install-mods-on-a-Last-Oasis-server.html)
- [ZAP-Hosting — Create a new Realm](https://zap-hosting.com/guides/docs/lastoasis-createrealm/)
- [Pingperfect — Realm Setup and Configuration](https://pingperfect.com/knowledgebase/924/Last-Oasis--Realm-Setup-and-Configuration.html)
- [Pingperfect — MyRealm Explained](https://pingperfect.com/knowledgebase/926/Last-Oasis--MyRealm-Explained.html)
- [GPORTAL Wiki — All Server Settings](https://www.g-portal.com/wiki/en/last-oasis/)
- [Survival Servers — How to Create a Last Oasis Server](https://www.survivalservers.com/wiki/index.php?title=How_to_Create_a_Last_Oasis_Server_Guide)
- [IONOS — Create a Last Oasis private server](https://www.ionos.com/digitalguide/server/know-how/create-last-oasis-private-server/)
- [Official — Dedicated Server Installation](https://lastoasis.zendesk.com/hc/en-us/articles/360043917851-Last-Oasis-Dedicated-Server-Server-Installation)

## Community

- [Official Discord](https://discord.com/invite/lastoasis) — primary modding support venue
- [Steam Community Hub](https://steamcommunity.com/app/903950)

## Community Tools & Open Source

- [dm94/lastoasisbot](https://github.com/dm94/lastoasisbot) — Discord bot: crafting calculator, trade system, walker control, clan tech
- [Jamie96ITS/WindowsGSM.LastOasis](https://github.com/Jamie96ITS/WindowsGSM.LastOasis) — WindowsGSM plugin for dedicated server support

