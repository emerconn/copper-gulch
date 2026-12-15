# First Game

A Godot 4.7.2 game project.

## Run the game

Open `project.godot` in Godot and press F5, or run `godot --path .` from the repository root.

## Development commands

Run `make` in the repository root to list these shortcuts. They use GNU Make and the same tools as the checks below.

| Command | Purpose |
| --- | --- |
| `make run` | Play the game. Use `make run GODOT_ARGS="--headless --quit-after 10"` for a quick startup check. |
| `make editor` | Open the project in Godot. |
| `make check` | Run the full CI suite. |
| `make test` | Import, smoke-test startup and run headless tests. |
| `make lint` | Check GDScript formatting and lint without editing files. |
| `make format` | Rewrite project GDScript in place. Review the diff before staging. |
| `make export` | Build or replace `builds/first-game.x86_64` using the Linux debug preset and matching Godot export templates. |

## Project layout

- `main/` contains the startup scene. Give each new feature its own folder alongside it and keep related scenes, scripts, and resources together.
- `assets/` holds art, audio, and other resources shared across features. Install Git LFS before working with large assets tracked in `.gitattributes`.
- `tests/` contains headless GDScript tests.
- `tools/` contains development utilities excluded from Godot import.
- `builds/` is reserved for local exports and ignored by Git.

Keep Godot-generated UID and import sidecars with their source files.

## Check a change

Use Python 3, Godot 4.7.2, and gdtoolkit (tested with 4.8.0). If needed, install the latter with `uv tool install gdtoolkit==4.8.0`. From the repository root run

```sh
python tools/check.py
```

The runner checks formatting and lint, imports the project, starts the configured scene for ten iterations, then runs each `tests/**/test_*.gd` in its own headless Godot process. It uses a temporary home for settings and saves. Formatting checks leave scripts unchanged. To apply formatting, run `gdformat path/to/script.gd` and review the diff.

For a new test, follow `tests/test_main.gd`. Extend `SceneTree`, report failures with `push_error` and `quit(1)`, and call `quit(0)` on success. Each command has a 90-second timeout. Check visual, audio, and input changes in the running game as well.

## Continuous integration

[Godot CI](https://github.com/emerconn/first-game/actions/workflows/ci.yml) runs the same `python tools/check.py` checks on pushes and pull requests. You can also start a run from the Actions tab. The workflow checks out Git LFS files and uses Godot 4.7.2 and gdtoolkit 4.8.0 on Ubuntu.

## Pre-commit hook

Enable the hook once per clone from the repository root with Git's default hooks directory.

```sh
ln -s "$PWD/tools/pre-commit" "$(git rev-parse --git-path hooks)/pre-commit"
```

The link leaves Git LFS hooks in place. Each commit checks staged changes for whitespace errors and conflict markers, then runs gdformat and gdlint on staged project scripts. Partial commits use the staged version. The hook never reformats or stages files. If a check fails, fix the reported issue, stage the intended edits again and retry. Run `python tools/check.py` for the full suite.
