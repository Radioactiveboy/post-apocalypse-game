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
(click to capture the mouse, Esc to release it).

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
- `scripts/` GDScript
- `export_presets.cfg` Web (single-threaded, no special headers needed), Windows, Linux
- `.github/workflows/build.yml` CI build and itch.io upload
