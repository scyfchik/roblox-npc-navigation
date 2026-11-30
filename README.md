# NPC Navigation

Server-side waypoint navigation for Roblox NPCs, with asynchronous path requests and stale-result rejection.

## Usage

Use on the server with an unanchored NPC rig and a reachable target part.

```lua
local Navigator = require(script.Parent.Navigator)
local nav = Navigator.new(workspace.NPC)
nav:SetGoal(workspace.Destination.Position)
-- nav:Destroy() when removing the NPC
```

## Scope

Waypoint follower only, not a complete NPC AI or multiplayer monster system. Periodically replans; does not guarantee arrival or handle all map layouts. Agent configuration must be valid.

## Studio checks

Use a flat route, obstacle, jump waypoint and blocked destination. Change the goal during ComputeAsync, and remove the NPC during computation.

## Source

Adapted from The Last Shift: `src/server/Services/BotService.lua`. Standalone extraction/refactoring and examples prepared with AI assistance. Review before publishing; no license assigned. Studio runtime validation is pending.
