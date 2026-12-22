# Notes for Claude

- Engine: Godot 4.8, GDScript only (no C#: C# can't export to the web).
- Keep scenes small and build nodes in code where practical; .tscn files are text, so edit them carefully and keep `load_steps` and ids consistent.
- Use static typing in GDScript (`var x: int`, `:=`), tabs for indentation.
- Input actions are registered in `scripts/input_setup.gd`, not in project.godot.
- Desktop uses the Forward+ renderer; web uses Compatibility (WebGL2). Check features work in both.
- Web export is single-threaded on purpose, so it runs on any host without COOP/COEP headers.
- Anything new that lasts (a flag, a door opened, someone dead) must be saved too: see `docs/saving.md`. `static var` state must also be reset for a new run there.
- CI (`.github/workflows/build.yml`) fails on GDScript parse errors; keep it green.
