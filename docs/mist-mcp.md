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

Found while building real mods through the bridge in September 2026 with MistMCP on UE 4.25.4. Later versions may have fixed some of these.

### Success does not mean it worked

Several calls return a success result without applying the change. **Read the value back.**

| Call | Problem | Workaround |
| --- | --- | --- |
| `set_blueprint_variable_details` | Cannot change an object variable's class | Delete and re-add the variable, but record its wiring first (see below) |
| `rename_blueprint_function_parameter` | Ignores type arguments | Delete and re-add the parameter |
| `add_blueprint_variable` | Ignores `is_array` and `instance_editable` | Use `container: "array"`; set `instance_editable` afterwards with `set_blueprint_variable_details` |
| `set_blueprint_pin_default` | Cannot set class or object pins | Add a variable of that type with a default value and connect its getter |
| `add_blueprint_node` | Ignores `node_x` / `node_y`; may rename custom events (`Init` becomes `Init_0`) | Position nodes afterwards; read the returned title |
| `execute_pie_event` | Drops arguments | Test through an event that takes no parameters |

### A clean compile is not proof

- **`status: up_to_date` means nothing was recompiled.** If behaviour contradicts the graph, make a real change to the Blueprint and compile again.
- **Deleting a variable deletes its Get/Set nodes** and can break the exec chain, and the Blueprint still compiles with no errors.
- **Default `BeginPlay` / `Tick` nodes in a new Actor Blueprint can be disabled placeholders** that never fire. Delete the node, compile, then add it back with `add_blueprint_override`.
- `Tick` stayed dead even after that fix. A looping `K2_SetTimer` started from `BeginPlay` works. A time of `0.0` clears the timer.

Verify by running PIE and reading state back.

### Nodes the bridge cannot configure

Casts, Break/Make Struct, ForEach and other macros, Create Event, and `Array_Add` / `Array_Length` have to be placed by hand. Alternatives that work:

- `Array_IsValidIndex` instead of comparing against the array length
- a function that calls itself with `Index + 1` instead of ForEach
- connecting a custom event's `OutputDelegate` pin directly to a delegate input instead of Create Event

### Avoid crashes

- **Stop PIE before compiling or editing.** Compiling during a dedicated-server PIE session crashed the editor every time it was reproduced.
- Save after every successful compile.
- Do not create a `UserDefinedStruct` with the generic `create_asset`; opening it crashes the editor.
- Close a function's graph tab before deleting or restructuring that function.
