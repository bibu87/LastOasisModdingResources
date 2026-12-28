# Using AI with the Modkit (MistMCP)

The Modkit ships with **MistMCP**, an MCP server inside the Unreal editor. An AI assistant connected to it can inspect and edit Blueprints, widgets, data assets, landscapes and mod metadata, run Play-In-Editor, and cook. It replaces the API dumps and extraction scripts this repo used to carry.

The full reference is on your disk: `Game/Modkit.MD` (sections *Mist MCP server* and *MCP tool catalog*) and `Game/Plugins/MistMCP/README.md`. This page only adds client setup and field-tested workarounds.

## Connect

1. Start the Modkit, pick your mod, and wait for the editor to finish loading.
2. Check the server from PowerShell:

   ```powershell
   Invoke-RestMethod http://127.0.0.1:19842/health
   ```

3. Register it with your client. For Claude Code:

   ```
   claude mcp add --transport http mist http://127.0.0.1:19842/mcp
   ```

   Other clients need the same URL as a *Streamable HTTP* server. `Modkit.MD` has the Codex config.

The port and result limits are under **Project Settings → Plugins → Mist MCP**; restart the editor after changing them.

> The server has no authentication and its tools can delete assets without confirmation. Keep it on loopback, and keep your mod under version control or backed up.

For Last Oasis-specific knowledge on top of the tools, install the [Claude skill](../llm/claude/).

## Pitfalls

Found while building real mods with MistMCP on UE 4.25.4, September to December 2026. Version 0.6.0 fixed several earlier limits: casts, loops and class pins now work through the bridge, and there are node types for making and breaking structs (not tested here). If you read older notes that say otherwise, check the tool's current schema with `tools/list`.

### Success does not mean it worked

Unknown arguments are ignored without an error, and some changes are dropped silently. **Use the exact parameter names from the schema, and read the value back.**

- **Text pin defaults do not stick.** Use a String and convert it with `Conv_StringToText`.
- **`FKey` variable defaults are lost** when set on creation. Compile, then set `"F6"` with `set_blueprint_default`.
- **Changing a function's parameters does not refresh existing call nodes.** Delete and re-add them. A new output also has to be added to every Return node.
- **Custom event names can change** (`Init` becomes `Init_0`). Read the returned name.
- **Node IDs can change** when nodes are added. Read the graph again before connecting.
- **An unconnected `MakeArray` pin gives an array with one empty element**, not an empty array.
- **Replication settings of a custom event** (Run on Server, Reliable) must be set by hand in the editor; there are tools for variables and classes, but not for events.

### A clean compile is not proof

- **`status: up_to_date` means nothing was recompiled.** If behaviour contradicts the graph, make a real change and compile again.
- **Deleting a variable deletes its Get/Set nodes** and can break the exec chain, and the Blueprint still compiles.
- **Default `BeginPlay` / `Tick` nodes in a new Actor Blueprint can be disabled placeholders** that never fire. Delete the node, compile, then add it back with `add_blueprint_override`.

Verify by running PIE and reading state back.

### Avoid crashes

- **Stop PIE before compiling or editing.**
- Save after every successful compile.
- **Back up `Game/Modkit/AssetBackup/` before using `restore_base_assets`.** It once wrote corrupt files and removed the backups.
- Do not reuse the name of a widget you just deleted.
- Close a function's graph tab before deleting or restructuring that function.
- Do not delete an asset whose children are loaded.
- `start_cook` failed when the Modkit path contained a space, such as `Program Files`. Cook from the Mod Manager instead.

The full list, including editor Python and PIE, is in [known crashes](../llm/claude/last-oasis-modkit/references/known-crashes.md).
