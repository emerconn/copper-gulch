# Copper Gulch

[Play in your browser](https://emerconn.com/copper-gulch/) with touch controls or a keyboard and mouse. Built with Godot 4.7.2.

See the [one-page Western roguelite prototype brief](docs/prototype.md) for the gameplay loop and first playable milestone.

## Run the game

Open `project.godot` in Godot and press F5, or run `godot --path .` from the repository root.

**Copper Gulch** opens a three-room run through Cinder Mine and Sundown Depot. Dodge red circles and marked shots. Survive two waves per room. Remaining coins fly to the cowboy at every wave clear.

### Touch controls

Turn your phone sideways to cue the opening music. If the browser blocks autoplay, tap the title to enable sound without starting the fight.

On iPhone, tap **Fullscreen** and swipe up to hide Safari’s toolbar. If the toolbar stays visible, choose **Page Menu → Hide Toolbar** in Safari. The touch controls appear automatically once the toolbar is hidden. If it’s already hidden, you can play right away.

The fight pauses if the toolbar comes back or you turn your phone upright. In other supported browsers, **Fullscreen** is optional on the opening screen.

You can also choose **Share → Add to Home Screen** in Safari. Leave **Open as Web App** on if shown, then tap **Add**. Launch **Copper Gulch** from the new icon to play without Safari’s toolbars.

Drag the left stick to move. The gold brackets mark the nearest outlaw. Tap **Fire** for one shot or hold it to keep shooting. Tap **Roll** to dodge in the direction you're moving, or toward the target when standing still. The blue ring fills as Roll recharges. The button turns gold when ready. Tap **Reload** to reload early or time a quick reload. Tap the pause icon below the score for sound settings.

Phones and tablets start with touch controls. On a touchscreen computer, tap to switch to touch controls. Press a key or click the mouse to return to manual aim.

### Keyboard and mouse

Move with WASD, aim with the mouse, and click or hold the left mouse button to shoot. Press Space to roll in the movement direction, or toward the cursor when standing still.

Press Esc before or during the fight to pause and adjust Main, Music, and Effects volume. Dragging the Effects slider plays a preview on release. Levels are saved across launches. Esc resumes, M toggles mute, and R restarts after victory or defeat.

### Reloads and upgrades

You start with six shots per reload. **Bandolier** increases that to eight for the rest of the run. Reloads start automatically when empty, or press **R** or **Reload** to reload early. Watch the bar at the bottom of the screen and press **R** or **Reload** when the marker reaches gold to finish instantly. The white center also gives your next shot **+1 damage**. A miss adds a short delay. You can always wait for the ding and keep holding fire.

At the first two stops, choose one of three free upgrade cards. Your choice equips immediately and opens the general store, which offers two additional perks and a healing tonic. Tap or click a card to buy it. Select **Ride on** or press **Enter** to leave, with or without a purchase. There is no timer. Cash, health, and upgrades carry between rooms and reset on a new run.

### Credits and platform notes

The bundled [Rye](https://github.com/google/fonts/tree/main/ofl/rye) and [Pixelify Sans](https://github.com/google/fonts/tree/main/ofl/pixelifysans) fonts include their licenses in `assets/fonts/`.

The original saloon piano loops use [GeneralUser GS](https://github.com/mrbumpy409/GeneralUser-GS) by S. Christian Collins. The opening tune runs at 78 BPM and the combat variation at 132 BPM.

Linux graphical launches share a single-instance lock across restarts. Headless checks can run without opening another window.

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
| `make export` | Build or replace `builds/copper-gulch.x86_64` using the Linux debug preset and matching Godot export templates. |
| `make web` | Export the single-threaded Web release to `builds/web/`. |

To preview the Web build, install the matching Godot export templates, run `make web`, then `python3 -m http.server 8000 --bind 127.0.0.1 --directory builds/web`. Open [localhost:8000](http://localhost:8000/).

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

[Godot CI](https://github.com/emerconn/copper-gulch/actions/workflows/ci.yml) runs the same `python tools/check.py` checks on pushes and pull requests. You can also start a run from the Actions tab. The workflow checks out Git LFS files and uses Godot 4.7.2 and gdtoolkit 4.8.0 on Ubuntu.

## Pre-commit hook

Enable the hook once per clone from the repository root with Git's default hooks directory.

```sh
ln -s "$PWD/tools/pre-commit" "$(git rev-parse --git-path hooks)/pre-commit"
```

The link leaves Git LFS hooks in place. Each commit checks staged changes for whitespace errors and conflict markers, then runs gdformat and gdlint on staged project scripts. Partial commits use the staged version. The hook never reformats or stages files. If a check fails, fix the reported issue, stage the intended edits again and retry. Run `python tools/check.py` for the full suite.

After checks pass on `main`, GitHub Actions builds the Web release and deploys only `builds/web/` to GitHub Pages. Pull requests run checks without deploying.
