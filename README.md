# Post Apocalypse Game

A 3D post-apocalyptic open-world simulator, built in [Godot 4.8](https://godotengine.org/) with GDScript.

## Play the current build

Every push to `main` builds Web, Windows and Linux versions with GitHub Actions
(see the Actions tab, artifact **builds**). Once itch.io is set up, builds
are also uploaded to a private itch.io page.

## Run locally

1. Install [Godot 4.8](https://godotengine.org/download) (standard build, not .NET).
2. Open Godot, click **Import**, choose this folder's `project.godot`.
3. Press F5.

Controls: WASD to move, Shift to sprint, Space to jump, mouse to look
(click to capture the mouse, Esc to release it). E picks up loot,
1 eats, 2 drinks, 3 uses a first aid kit.

## Survival basics

Food and water run down over time (water faster). At zero they drain health;
kept above 60%, health slowly comes back. Sprinting and jumping cost stamina,
and running it dry leaves you winded until it recovers a little. Cans, water
bottles, first aid kits and scrap are scattered around the spawn.

## Characters

See [docs/characters.md](docs/characters.md) for how character models are
made and added. Drop a rigged `.glb` at `assets/characters/player.glb` and the
player uses it.

## itch.io setup (one time)

1. Create the game page on itch.io, set its visibility to **Restricted**,
   and tick "This file will be played in the browser" for the `web` upload.
2. Get an API key at <https://itch.io/user/settings/api-keys>.
3. In this repo: Settings → Secrets and variables → Actions:
   - Secret `BUTLER_API_KEY` = the API key
   - The itch.io page (`radioactiveboy/post-apoc-game`) is set in the workflow;
     a repo variable `ITCH_GAME` overrides it.

## Layout

- `scenes/` Godot scenes (`main.tscn` is the entry point)
- `scripts/` GDScript (`character/` models, `survival/` stats and items, `ui/` HUD)
- `assets/characters/` character models (`.glb`)
- `docs/` design notes
- `export_presets.cfg` Web (single-threaded, no special headers needed), Windows, Linux
- `.github/workflows/build.yml` CI build and itch.io upload
