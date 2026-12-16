---
name: copper-gulch-godot
description: Implement, debug, test, or export Godot scenes, GDScript, gameplay, and assets in emerconn/copper-gulch. Skip unrelated Git, desktop setup, and general game design discussions.
---

# Copper Gulch development

Check README.md, project.godot, and `godot --version` for the engine target (currently 4.7.2). Inspect the working tree and relevant scenes before editing. If project.godot is absent, create it only when the task includes project setup or requires a playable project. Preserve existing settings and user edits.

## Build a feature

- Follow the project's layout. For new features, keep related .tscn, .gd, and local resources together, e.g. player/player.tscn and player/player.gd. Put shared assets in assets/ and automated checks in tests/ when no convention exists.
- Prefer typed GDScript, snake_case files and functions, and PascalCase node and class names. Use Input Map actions for gameplay controls. Move physics bodies in _physics_process and account for delta once when integrating motion.
- Let parents coordinate children. Call child methods for commands and emit signals for events that parents observe. Extract reusable behavior into child scenes or resources when it has a second use. Reserve autoloads for state that must survive scene changes.
- Preserve scene references, signal connections, and resource UIDs. Keep generated .uid and .import sidecars with their sources. Check .gitattributes and use `git check-attr filter -- path/to/asset` for large assets. Keep .godot/, builds/, and export credentials out of Git.

## Verify changes

Run commands from the project root. On this sandbox, use a temporary home for gdtoolkit and writable Godot data directories in a subshell. Substitute the actual changed scripts and scene. Skip irrelevant commands.

```bash
(
  set -e
  scratch=$(mktemp -d)
  export HOME="$scratch" XDG_CACHE_HOME="$scratch/cache"
  export XDG_DATA_HOME="$scratch/data" XDG_CONFIG_HOME="$scratch/config"
  gdformat --check player/player.gd
  gdlint player/player.gd
  godot --headless --path . --import
  godot --headless --path . --quit-after 10 res://player/player.tscn
)
```

Use gdformat on changed scripts when needed and review the diff. Omit the scene argument to smoke-test the configured main scene. Inspect output for script, resource, and runtime errors even on exit code zero.

Run the existing test suite when available. For isolated logic without a framework, use a SceneTree script with explicit checks and quit(1) on failure, run via `godot --headless --path . --script res://tests/example.gd`. Exercise the requested behavior and a failure or boundary case. Use a graphical run for input, layout, audio, and visual checks. Report what was actually exercised and any gaps.

## Export when requested

Read export_presets.cfg for the exact preset name and confirm matching templates are visible. A temporary XDG_DATA_HOME hides installed templates. Use the normal user environment with appropriate permissions or link the installed template directory into the temporary data tree. Create builds/ and run `godot --headless --path . --export-debug "PRESET" builds/OUTPUT` with the target filename and extension. Use --export-release for release requests. Check the artifact and launch it when the target platform is available.
