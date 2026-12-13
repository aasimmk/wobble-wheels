# Contributing to Wobble Wheels

Thanks for helping. Wobble Wheels is a racing game for children aged 6 to 9, so a few rules here are stricter than in most projects.

## Getting set up

Install Godot 4.7.2 stable (the standard build, not .NET) and import the project once:

```bash
godot --headless --path . --import
```

Then `scripts/run.sh` starts the game. The README's [Building from source](../README.md#building-from-source) section has the project layout, the developer switches, the test suite and the export commands.

## Branches and commits

These rules have no exceptions. The CI check named "Pull request names" refuses a pull request whose branch name, target or title breaks them.

`main` is the only long-lived branch, and it is always in a state that could be released. Nobody commits or pushes to it directly, maintainers included. There is no `develop` branch and no per-version branch.

Every change starts on a new branch cut from the latest `main`:

```bash
git fetch origin
```

```bash
git switch -c fix/ramp-clipping origin/main
```

A branch is named `<type>/<what-it-does>`. The second half is lowercase words joined by hyphens (letters and digits only), and the whole name is at most 50 characters. An issue number can lead the description, as in `fix/42-ramp-clipping`. The type is one of these:

| Type | For |
|---|---|
| `feat` | a new feature or game mode |
| `fix` | a bug fix |
| `track` | a new track, or changes to one |
| `racer` | a new car, truck or hero, or changes to one |
| `perf` | speed or memory work with no change in behaviour |
| `refactor` | restructured code with no change in behaviour |
| `test` | tests only |
| `docs` | README, CHANGELOG, CONTRIBUTING and other text only |
| `ci` | workflows and build scripts |
| `chore` | dependency bumps, tooling and housekeeping |
| `release` | release preparation, named `release/vX.Y.Z` |

One branch carries one change. If you find a second problem while working, it gets its own branch and its own pull request. Keep branches short: open the pull request within a few days, and close or rebuild a branch that has sat for two weeks.

To bring in newer work from `main`, merge it into your branch (`git merge origin/main`) and push as usual. Never rebase or force-push a branch once it is on GitHub, because reviewers lose their place and comments come loose from their lines. Before the first push you can reshape your commits however you like.

Every pull request targets `main`. It is merged with "Squash and merge" once CI passes and a maintainer has reviewed it, so its title becomes the commit message on `main`. Delete the branch after the merge.

If you work from a fork, the same names apply to the branches in your fork.

### Commits and pull request titles

A pull request title is written `<type>: <summary>`, and the type must match the branch's type: a `fix/ramp-clipping` branch gets a title like `fix: stop cars clipping through ramps`. The summary starts with a lowercase verb in the imperative (add, fix, stop, make), has no full stop at the end, and the whole title is at most 72 characters. A release pull request is titled `release: vX.Y.Z`, with the same version as its branch. GitHub adds the pull request number when it squashes, so leave it out of the title.

```text
track: add a night version of Paris
racer: make the jetpack heroes lighter on landing
fix: stop the countdown repeating after a restart
release: v0.2.0
```

Commits on your branch are folded into that one commit on `main`, so their messages only need to make sense to a reviewer. Even so, keep them in the same shape: a first line under 72 characters that says what the commit does, then a blank line, then a body explaining why if the reason isn't obvious. Each commit should leave the game in a state that runs.

Every commit is authored and committed under your GitHub noreply address (`<id>+<username>@users.noreply.github.com`), never a personal email:

```bash
git config user.email "<id>+<username>@users.noreply.github.com"
```

A commit that is already on GitHub is never amended, rebased or force-pushed. To change something, add a new commit.

### Releases

Releases are not made by hand. When `main` holds changes worth a new version, a workflow opens a pull request from `release/vX.Y.Z` titled `release: vX.Y.Z`. It moves the `[Unreleased]` changelog lines under the new version and sets the version in `project.godot`. A `feat`, `track` or `racer` change makes a minor version and `fix` or `perf` changes a patch version. The workflow keeps the pull request up to date as more changes land.

Merging that pull request is the decision to release. The commit is tagged `vX.Y.Z`, every build is made, tested and launched, and the release is published on the Releases page for players to download. Tags go only on commits that are on `main`, and a pushed tag is never moved or deleted; if a release is wrong, fix it on a `fix/` branch and release the next patch version.

An urgent fix follows the same path: a `fix/` branch from `main`, then a patch release. There are no hotfix branches.

## Before you open a pull request

CI runs the whole test suite on Linux, macOS and Windows for every pull request that changes the game, and it must pass. Run it locally the same way:

```bash
.github/scripts/run_tests.sh
```

Or run only the smoke tests your change touches (the README's [Tests](../README.md#tests) section says what each covers), as in `.github/scripts/run_tests.sh drive race`. Godot exits 0 even after a script error, so the script also checks every log for `SCRIPT ERROR` and lines starting `ERROR:`; do the same when you run a test scene by hand.

Look at the game as well as the tests: play a race, and for anything visual try two-player split-screen and the Low quality preset (`scripts/run.sh --low`).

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
- Tuning lives in resources: car handling in `game/cars/stats/`, world looks in `game/tracks/themes/`, surfaces in `game/tracks/features/surfaces/`.
- A track is a `.tscn` in `game/tracks/` built from `control_points`; new track ids go in `Game.TRACKS` in `game/autoload/game.gd`.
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
