# Minute Civ (TPA Studio CIV)

Roblox Studio source snapshot for the Minute Civ persistent-world tycoon game.

## Layout

- `src/ServerScriptService/` - server scripts and modules
- `src/StarterPlayer/StarterPlayerScripts/` - client scripts
- `docs/MinuteCivStatus.md` - living status document mirrored to `ServerStorage.MinuteCivStatus`

This repository is the script source of truth, synced into the Studio place with Rojo.

## Rojo workflow

1. Run `rojo serve` in this directory (Rojo 7.8.1 CLI is installed at `%USERPROFILE%\bin\rojo.exe`).
2. In Roblox Studio open the place in Edit mode, then **Plugins → Rojo → Connect**
   (plugin installed at `%LOCALAPPDATA%\Roblox\Plugins\Rojo.rbxm`; Studio must be
   restarted once after installation for the plugin to appear).
3. Edit files under `src/` — Rojo syncs them into the place live. Rojo manages only
   `ServerScriptService` and `StarterPlayer.StarterPlayerScripts`; everything else
   (Workspace, Lighting, templates, `ServerStorage.MinuteCivStatus`) stays Studio-side.
4. Playtest, then `save_place`. Commit/push this repo after verified changes.

Do not edit script `.Source` in Studio for anything but emergencies; if you do,
export the change back into this repo immediately so the two stay identical.
