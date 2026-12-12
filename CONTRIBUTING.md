# Contributing to Wobble Wheels

Thanks for helping. Wobble Wheels is a racing game for children aged 6 to 9, so a few rules here are stricter than in most projects.

## Getting set up

Install Godot 4.7.2 stable (the standard build, not .NET) and import the project once:

```bash
godot --headless --path . --import
```

Then `./run.sh` starts the game. The README's "Building from source" section lists the developer switches, the test suite and the export commands.

## Before you open a pull request

CI runs these on every pull request, and they must pass:

```bash
godot --headless --path . --script res://tests/compile_scripts.gd
```

```bash
godot --headless --fixed-fps 60 --path . res://tests/drive_smoke.tscn
```

Run every smoke test your change touches (the README's Tests table says what each covers). Godot exits 0 even after a script error, so also check the output for `SCRIPT ERROR` and lines starting `ERROR:`.

Look at the game as well as the tests: play a race, and for anything visual try two-player split-screen and the Low quality preset (`./run.sh --low`).

### The changelog

A `feat`, `fix`, `track` or `racer` pull request that changes the game itself adds a line under `## [Unreleased]` in `CHANGELOG.md`. Write it for players and parents, the way the existing entries read: say what they will notice, not which file changed.

```markdown
## [Unreleased]

- A night version of Paris, with lit-up bridges.
- Cars no longer get stuck on the ramp in the Jungle.
```

The CI check named "Changelog" refuses the pull request without that line. Changes that only touch tests, tools, workflows or Markdown don't need one, and neither do the other pull request types. When a version is released, these lines become its release notes.

## Code

- GDScript only, with types on members, parameters and return values. Prefer `maxf`, `clampf` and `absf` to `max`, `clamp` and `abs`.
- Tuning lives in resources: car handling in `cars/stats/`, world looks in `tracks/themes/`, surfaces in `tracks/features/surfaces/`.
- A track is a `.tscn` in `tracks/` built from `control_points`; new track ids go in `Game.TRACKS` in `autoload/game.gd`.
- Visual effects never change the simulation: camera shake moves the camera and squash moves a visual pivot, never the physics body.

## Rules for a game for 6–9 year olds

- No hazard covers the full width of the road; there is always a plain lane.
- Nothing traps a car for more than three seconds.
- Background life (planes, birds, fish) never crosses the road below 12 m, never flies at the camera and never blinks.
- Screen flashes stay at three a second or fewer, and screen shake stays small, with settings to reduce both.
- Menus work without reading: picture tiles, icons and big buttons, usable with only a gamepad, only a keyboard or only a mouse.

## Assets and licensing

- Every third-party asset is CC0 or has its licence tracked, and is listed in `assets/LICENSES.md` with its source and licence. Add the row in the same pull request as the file.
- No real car brands, model names, badges, grilles or body shapes. Cars come from invented makers.
- No real superhero or monster-truck names, costumes, emblems or colour schemes.
- Landmarks are invented shapes, and track names use city names only, never a landmark's name or a real event's name.

## Reporting bugs

Open an issue with your system (Windows, macOS or Linux, and the version), the game version from the Releases page, what you did and what happened. A screenshot or a short video helps a lot.
