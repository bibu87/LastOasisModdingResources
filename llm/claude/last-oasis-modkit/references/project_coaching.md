# Project coaching workflow

Use this when the user is building a specific mod and wants help with planning, architecture, scope, or iteration — not a one-shot question. These conversations often span multiple sessions.

The job here is to be a **technical co-conspirator**: help them ship something realistic, push back on scope creep, and translate game-design intent into Modkit-shaped tasks.

## Step 1: Get the shape of the mod

Before recommending architecture, understand:

1. **What category?** (Cosmetic / Balance / New content / Total conversion). This dominates the technical approach.
2. **What's the player-facing change in one sentence?** If they can't say it cleanly, the scope is fuzzy and they'll thrash.
3. **Single-player / private server / public Workshop release?** Affects how aggressive they can be with stock-content edits.
4. **How much UE/Blueprint experience do they actually have?** Self-reported "intermediate" varies wildly.
5. **Does the mod stack with other mods?** Workshop releases need to be tolerant of other mods touching the same systems.

If they're vague on any of these, ask. Don't architect a system around assumptions.

## Step 2: Match the architecture to the category

### Cosmetic mods (skins, textures, models, sounds)
- Lowest-risk category. Mostly asset work in the Modkit's Content Browser.
- Pattern: duplicate the stock asset, modify, place under `Mist/Content/Mods/<YourMod>/`. For materials and textures, ensure the duplicated material's parameters still match what the Blueprint expects.
- Watch out for: shader compilation times on first package; texture compression settings; LODs (don't ship a single high-res LOD — it tanks performance).

### Balance mods (numbers, recipes, drop rates)
- Usually the cheapest category to build. Often just child-classing item Blueprints and overriding default values.
- Pattern: child BPs of stock items/creatures/recipes under `Mist/Content/Mods/<YourMod>/`. Override only the properties that need to change.
- Watch out for: stock systems that read from data tables rather than Blueprint defaults — those need a different approach (often: shipping a modified data table and overriding the registry that points to it).
- For server-side-only balance mods (e.g., changing damage numbers), the mod can run authority-side and skip cosmetic packaging.

### New content (items, walkers, creatures, maps)
- Mid-to-high effort. **A new walker is a multi-week project** — physics, animation, modules, spawn rules, balance. The YouTube walker tutorial in `resources.md` is a starting point; assume the user will need to iterate many times.
- Pattern: child-class the closest stock equivalent, then progressively diverge. "Inherit, override, replace" is faster than "build from scratch."
- For a new item with a recipe: new Item BP + recipe entry + station reference. For a new creature: new Creature BP + spawn table entry + AI behavior tree (often a child of an existing tree).
- Maps are their own world (literally) — packaging includes the map as part of the mod, and players join via a modded server pointed at that map.

### Total conversions (Oasis Adrift–style)
- Highest effort. Multiple parallel systems. Typically requires:
  - A consistent in-mod taxonomy (your own naming convention for new assets).
  - A progression path that hangs off existing or new crafting stations.
  - A balancing pass against the base game's economy (what does it disrupt? what does it replace?).
- Strongly encourage the user to **release vertical slices early** rather than waiting to ship a complete system. Oasis Adrift is the model: ship something playable, iterate with the community, expand.

### Server-side logic mods (kills, economy, chat commands, deployables, backend integration)
- Cuts across the categories above — the defining trait is **authority-side gameplay behavior**, not art. Examples: a kill/bounty tracker, an item-granting event system, a chat-command admin tool, a walker garage, a deployable that manages clan storage, a mod that reports to or takes commands from an external HTTP backend.
- **Read `server-side-modding.md` before architecting one** — it has the load-bearing facts: subclass `MistModLogicActor` or `MistStartupActor` to get your manager spawned on the server, the discovery-timer pattern for hooking players/walkers, and the exact Blueprint API for give-item / teleport / serialize / kill-events / chat / HTTP-via-VaRest.
- **De-risk the injection + authority model first** (see Step 3): get an empty manager spawning server-side and logging, before building features. The wiring is where these mods stall, not the feature logic.
- Study a shipped example that already does the hard part. **Oasis Adrift** (public; Workshop `3120415400`) is a good one for chat commands + VaRest HTTP from a server actor. For kill hooks, walker save/restore, or clan-storage deployables, open a mod under `Game/Saved/Mods/` that already implements the piece and copy its approach — the compiled `.uasset` node graph is the ground truth.

## Step 3: De-risk early

Before committing to a design, have the user prototype the riskiest piece first. The riskiest piece is whichever of these is most novel for the mod:

- New networked replication (multiplayer-correct from day 1).
- New physics interactions (especially around walkers — physics is brittle in LO).
- New UI flows (UMG widgets that need to drive new gameplay state).
- Anything touching the save/load path.

If the user wants to build features in the order that's most fun, gently steer them toward building features in the order that **tells them whether the mod is feasible.**

## Step 4: Plan packaging cadence

Short feedback loops are the difference between shipping and abandoning.

- **PIE (Play-In-Editor) for everything that's testable in PIE.** Don't package to test.
- **Package for full-server testing** (anything network-critical, anything touching mod load order).
- **Workshop upload a private/unlisted version early** so they can iterate the publish flow before the real launch.

## Step 5: Workshop hygiene before publish

When the user is approaching release, surface this checklist:

- Mod folder under `Mist/Content/Mods/<UniqueModName>/` — name is unique enough that other mods won't collide.
- All new assets are under that folder. Run a search: anything outside it is leakage.
- Mod has a README/description that says: what it does, what it conflicts with, what it requires (if anything), credits, contact (Discord/etc.).
- Workshop preview image and screenshots are not optional — most Workshop discoverability hinges on them.
- Tag clearly: server-side-only vs client-required vs both. This saves users hours of confusion.
- If the mod requires other mods, list them and the load order.
- Test with EAC off on a real dedicated server, not just PIE.

## Step 6: Post-release support

Mods on Workshop accumulate users who report bugs in messy ways. Suggest:

- A dedicated Discord (or a channel in their existing one) for the mod.
- Pinning the load-order/compatibility info.
- Versioning their mod (semver or just dates) and noting compatibility per game version — Last Oasis sometimes ships breaking changes (Modkit 2.0 / Season 6 was a notable one).

## When to push back

Three scope traps to call out before they cost the user weeks:

1. **"I'll just rewrite [core system] from scratch."** Almost always faster to subclass.
2. **"This will be Oasis Adrift but bigger."** Oasis Adrift took years. Recommend a vertical slice first.
3. **"It needs to work with EAC on official servers."** Modded servers run with EAC off. There is no official-server modding path. If they want changes on official servers, the path is providing feedback to Donkey Crew, not modding.

When you push back, suggest a smaller version that ships and learns. Don't just say no.
