# Wobble Wheels

[![CI](https://github.com/aasimmk/wobble-wheels/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/aasimmk/wobble-wheels/actions/workflows/ci.yml)
[![Release](https://github.com/aasimmk/wobble-wheels/actions/workflows/release.yml/badge.svg)](https://github.com/aasimmk/wobble-wheels/actions/workflows/release.yml)
[![Latest release](https://img.shields.io/github/v/release/aasimmk/wobble-wheels?sort=semver)](https://github.com/aasimmk/wobble-wheels/releases/latest)
[![Godot 4.7.2](https://img.shields.io/badge/Godot-4.7.2-478cbf?logo=godotengine&logoColor=white)](https://godotengine.org)
![Windows, macOS, Linux](https://img.shields.io/badge/platforms-Windows%20%7C%20macOS%20%7C%20Linux-555)
[![MIT licence](https://img.shields.io/github/license/aasimmk/wobble-wheels)](LICENSE)

A low-poly arcade racing game for children aged 6 to 9. Race cars, monster trucks, flying kids and jetpack heroes round 26 tracks and 4 monster truck arenas, alone or with a friend in split-screen. The menus use pictures instead of words, and the game plays with a keyboard, a mouse or a gamepad on Windows, macOS and Linux.

It is free and open source, with no ads, no accounts and no in-game purchases, and it does not connect to the internet.

https://github.com/user-attachments/assets/1b617684-4564-4c1d-be5c-d194194fb99c

## Contents

- [Download and install](#download-and-install)
- [Playing](#playing)
  - [Controls](#controls)
  - [Tracks](#tracks)
  - [Racers](#racers)
  - [Things on the tracks](#things-on-the-tracks)
- [Tech used](#tech-used)
- [Building from source](#building-from-source)
  - [Project layout](#project-layout)
  - [Running](#running)
  - [Tests](#tests)
  - [Developer switches and keys](#developer-switches-and-keys)
  - [Making a track](#making-a-track)
  - [Exporting](#exporting)
- [CI and releases](#ci-and-releases)
- [Contributing and licence](#contributing-and-licence)

## Download and install

Get the newest version from the [Releases page](https://github.com/aasimmk/wobble-wheels/releases/latest). That page is the only official source; copies anywhere else do not come from this project.

| Computer | Download | Then |
|---|---|---|
| Windows 10 or 11 | `WobbleWheels-X.Y.Z-windows-setup.exe` | Run it. It installs for your user account only, so it needs no administrator password, and it adds Wobble Wheels to the Start menu. |
| Windows, without installing | `WobbleWheels-X.Y.Z-windows-portable.zip` | Unzip it and double-click `WobbleWheels.exe`. |
| macOS 11 or later | `WobbleWheels-X.Y.Z-macos-universal.zip` | Unzip it and drag Wobble Wheels into Applications. It runs on Intel and Apple Silicon Macs. |
| Linux | `WobbleWheels-X.Y.Z-linux-x86_64.AppImage` | Make it executable (`chmod +x WobbleWheels-*.AppImage`) and run it. |
| Linux, as a folder | `WobbleWheels-X.Y.Z-linux-x86_64.tar.gz` | Unpack it and run `WobbleWheels.x86_64`. |

<details>
<summary><b>The first time it opens</b> (Windows and macOS warnings)</summary>

The game is not yet signed with a paid certificate, so Windows and macOS warn about it once:

- **Windows:** when "Windows protected your PC" appears, click **More info**, then **Run anyway**.
- **macOS:** when macOS says it could not verify Wobble Wheels, click **Done**. Open **System Settings → Privacy & Security**, scroll down, click **Open Anyway** next to Wobble Wheels and confirm. After that it opens normally.

</details>

<details>
<summary><b>Checking a download</b></summary>

Each release lists the SHA-256 checksum of every file in `SHA256SUMS.txt`. With both files in one folder:

```bash
shasum -a 256 --check --ignore-missing SHA256SUMS.txt
```

Every file is also built by this repository's GitHub workflow and carries a build attestation, which the [GitHub CLI](https://cli.github.com) can check:

```bash
gh attestation verify WobbleWheels-0.1.0-macos-universal.zip --repo aasimmk/wobble-wheels
```

</details>

<details>
<summary><b>Removing it</b></summary>

On Windows, uninstall it from **Settings → Apps**; the portable version is removed by deleting its folder. On macOS, drag Wobble Wheels from Applications to the Bin. On Linux, delete the AppImage or the folder. Saved stars and settings are kept separately, in `%APPDATA%\Godot\app_userdata\Wobble Wheels` on Windows, `~/Library/Application Support/Godot/app_userdata/Wobble Wheels` on macOS and `~/.local/share/godot/app_userdata/Wobble Wheels` on Linux; delete that folder to remove them too.

</details>

## Playing

The game opens on the title screen: one player or two, then the racer pick, then the track pick, then a countdown race against AI racers of the same kind (3 laps by default, with 4 opponents). Two players join by pressing any button on their own device, and the race runs in split-screen. A gear tile on the title screen opens the settings.

<details>
<summary><b>How the menus, weather and settings work</b></summary>

The racer pick starts with two picture tiles, Drive or Fly, and then the two kinds in that category (car or monster truck; flying kid or jetpack hero). Player 1 picks the kind for the whole race. Then comes a carousel of that kind for each player (a turning racer, three stat strips of pips and colour swatches, plus a row of skin-tone faces for flying kids and jetpack heroes; a car still to unlock turns as a silhouette under a lock with the stars it needs), then the track pick (Nature or City, then a world tile or a city pin on the map; monster trucks go straight to the arena posters, because they race only in arenas). Every race is one kind; a kind with fewer racers than opponents repeats them, each in its own paint and, for characters, its own skin tone or outfit.

Rain falls on most outdoor worlds and cities and snow on Arctic and Frost Dome. The Grown-ups Weather tile picks Off, Surprise (the default: each world rolls its weather each time the menu opens, about half the time, and its tile shows a raindrop or snowflake when the roll comes up) or Always.

The settings have five tabs with a picture and a name on every row: Sound, Race (laps, computer cars and their skill, race speed), Players (easy drive, steering help and rumble for each player, a face tile at the head of each player's column that sets the skin tone of their flying kids and jetpack heroes, split-screen layout), and two pages that open with a 2-second hold: Grown-ups (graphics, weather, window, calm screen, update check, unlock all cars, reset) and Keys (key and button rebinding, stick dead zone). On first launch a 3-second benchmark picks the graphics quality (High, Medium or Low), which can be changed on the Grown-ups page.

</details>

### Controls

| Action     | Player 1 keys | Player 2 keys | Gamepad                    |
|------------|---------------|---------------|----------------------------|
| Accelerate | W             | Up            | Right trigger or A         |
| Brake      | S             | Down          | Left trigger or B          |
| Steer      | A / D         | Left / Right  | Left stick or D-pad        |
| Reset car  | Space         | Enter         | Y                          |
| Pause      | Esc or P      | Esc or P      | Start                      |

In solo play, both keyboard halves and every gamepad drive player 1. In two-player mode each player drives with the device they joined with. Keys and gamepad buttons can be rebound on the settings Keys page; Esc, P, Start, Back and Guide stay reserved. `game/autoload/input_router.gd` builds the bindings at runtime from the saved settings, so they do not appear in the Input Map tab of Project Settings. Settings are saved to `settings.cfg` in the game's user folder.

### Tracks

There are 26 circuits and 4 monster truck arenas, listed in `Game.TRACKS` (`game/autoload/game.gd`). The four grey-box circuits use the `greybox` world theme (`game/tracks/themes/greybox.tres`) and the countryside scenery; the other 22 circuits and the four arenas each have their own theme, scenery, music and ambience. Monster trucks race only in the arenas, and only monster trucks race there.

<details>
<summary><b>All 30 tracks</b></summary>

| Track | Length | Character |
|---|---|---|
| `greybox_01` | 564 m | Clockwise (right turns). One long straight, two gentle corners, one tighter corner, and a big jump |
| `greybox_02` | 455 m | Anticlockwise (left turns), with an S-bend and a wide hairpin |
| `greybox_03` | 546 m | Beginner oval, 14 m wide, with a gentle wiggle on the back straight |
| `greybox_04` | 736 m | Figure-eight: one diagonal climbs onto a 5.5 m bridge over the other, and a dirt shortcut cuts across the right-hand loop |
| `beach` | 672 m | Nature world. A seafront loop, 13 m wide, gently banked, past a lighthouse and a pier, with two soft-sand patches off one side of the road |
| `paris` | 722 m | City street circuit, 11 m wide, between façades and along a river, under an iron lattice tower, with zebra crossings and a cobbled stretch |
| `jungle` | 675 m | Nature world, 12 m wide and banked. Under an overhanging waterfall, over a rope bridge and a hill, past stone heads, with splashy mud beside the racing line that throws up drops but doesn't slow the car |
| `space` | 762 m | Nature world on the Moon, with low gravity (0.6) for floaty jumps. Through a glass dome, past a rocket pad and across a crater |
| `arctic` | 762 m | Nature world at sunset under an aurora, banked. Through an ice cave and along a frozen lake, with ice patches on the straights only |
| `london` | 674 m | City street circuit between terraces, past a clock tower and an observation wheel, up over a river under a twin-towered bridge, with zebra crossings |
| `new_york` | 732 m | City street circuit at dusk between brownstones and towers, over a suspension bridge, through a lit plaza and along a harbour park facing a torch statue |
| `desert_canyon` | 723 m | Nature world. Through a canyon arch, over a plank bridge, past a ghost town, with a ramp and sand off one side |
| `volcano` | 700 m | Nature world, climbing round a smoking peak, over a lava bridge (the lava is scenery only) |
| `candy_land` | 714 m | Nature world, banked. Over a wafer bridge, through a donut tunnel, with jelly patches beside the racing line |
| `toy_room` | 684 m | Nature world on a bedroom floor: over the bed, across the desk and the rug, round a wooden train set |
| `tokyo` | 739 m | City street circuit at night under neon, through a row of gates and a lit crossing, toward a slim lattice tower |
| `sydney` | 713 m | City street circuit over an arch bridge, past a harbour with a bigger arch bridge, a skyline and a small shell-roofed hall, along a surf beach with a sandy verge |
| `rome` | 728 m | City street circuit toward an oval arena, under an aqueduct, past a fountain piazza, with cobbled stretches |
| `cairo` | 742 m | City street circuit at golden hour, with pyramids across the river, a market gate and sand at the edges |
| `dino_valley` | 739 m | Nature world, banked. Under a stone bridge with a long-neck dinosaur on it, past a lake with grazing dinosaurs, over two steaming geyser jumps |
| `underwater` | 734 m | Nature world on the seabed with gravity at 0.8 and bubble boost pads. Through a glass tunnel into a sunken ship's hull, under whales and light rays |
| `dubai` | 722 m | City street circuit at sunset toward a very tall stepped tower, beside a palm-shaped island and a hotel of stacked round floors, with a sandy dune stretch |
| `agra` | 704 m | City street circuit at sunrise along a reflecting pool facing a white domed tomb, past a riverside |
| `mumbai` | 723 m | City street circuit at night past a domed railway terminus toward a gateway arch, round a lit sea-front bend |
| `rio` | 717 m | City street circuit along a wave-pattern promenade by the beach, with a sandy verge and a climb toward a rounded granite peak with a cable car |
| `san_francisco` | 707 m | City street circuit on a foggy morning across an amber suspension bridge, over two gentle hill jumps that each leave a flat lane, past a winding flower street |
| `arena_ranch` | 355 m | Arena: Stomp Ranch, a daytime rodeo stadium on red dirt with wooden stands, a windmill and a blimp. Oval, 16 m wide, a dirt tabletop on each straight and a row of crush cars in the last corner |
| `arena_night` | 402 m | Arena: Big Bounce Bash, a floodlit stadium at dusk with coloured lamps. Figure of eight whose crossing is a 5 m dirt bridge, a kicker on the lower diagonal and a crush row |
| `arena_mud` | 346 m | Arena: Mudslide Park, a rainy fairground stadium on wet dirt. Kidney shape, a mud pit over half the front straight with rollers through it, a tabletop and a crush row |
| `arena_snow` | 344 m | Arena: Frost Dome, an indoor dome with packed snow. Oval, a double kicker, an ice patch beside a plain lane and a crush row |

</details>

### Racers

There are 21 racers, listed in `Game.CARS` and defined as `CarDef` resources in `game/cars/roster/`: 11 cars, 4 monster trucks, 3 flying kids and 3 jetpack heroes. All come from invented makers. Three cars and every racer of the other kinds are open from the start; the other cars unlock from stars saved across races (one bank shared by both players), and the Grown-ups page can unlock them all.

<details>
<summary><b>All 21 racers</b></summary>

| Racer | Maker | Kind | Stars to unlock |
|---|---|---|---|
| Pip | Starter Motors | small family hatch | open |
| Steinhau K7 | Steinhau | big executive saloon | open |
| Brenner R4 | Brenner | compact sports coupé | open |
| Falcetta V | Falcetta | wedge supercar | 20 |
| Ashby GT | Ashby | long-bonnet grand tourer | 40 |
| Canyonback 68 | Canyonback | muscle car | 60 |
| Tsumuji R | Tsumuji | small rear-drive tuner | 85 |
| Sparkwell One | Sparkwell | electric saloon | 110 |
| Mudlark | Trailhead | 4x4 that loses half the mud and sand slowdown | 140 |
| Lumière 12 | Lumière | hypercar | 170 |
| Rally Fox | Trailhead | rally hatchback | 200 |
| Boulder | Trailhead | monster truck: slow top speed, strong pull, big jumps | open |
| Rumbletum | Trailhead | monster truck: steady and grippy | open |
| Gumboot | Trailhead | monster truck shaped like a rain boot: loses more of the mud and sand slowdown than any other truck | open |
| Tumbledown | Trailhead | monster truck with a round barrel body: the lightest, quickest-steering truck, with the least grip | open |
| Wren | Treetop Fliers | flying kid on glider wings: the best glide | open |
| Whirly | Treetop Fliers | flying kid with a propeller pack: quick to turn | open |
| Jet Juno | Jet Squad | jetpack hero: the fastest hero | open |
| Zip Zola | Jet Squad | jetpack hero: quick off the line | open |
| Dot Dash | Jet Squad | jetpack hero: steady and forgiving | open |

Flying kids and jetpack heroes float 0.5 m over the road on the same physics as the cars. Their names and the maker names Treetop Fliers and Jet Squad have not yet had a trademark check.

Some car ids keep the spelling of earlier names (`kessler_k7`, `corsaro_v`, `redrock_69`, `kaze_z`, `volt_one`, `lumiere_16`) so saves and tests keep working.

</details>

### Things on the tracks

Driving onto the grass caps the car's speed, walls turn the car to glance along them, and a car stuck for three seconds (or the reset button) goes back to the last spot where it was safely on the road.

<details>
<summary><b>Ramps, boost pads, stars and other features</b></summary>

| Feature | What it does |
|---|---|
| Ramp (orange chevrons) | A jump covering part of the road, so there is always a flat lane beside it. Staying in the air 0.6 s or longer earns a bonus star, a star burst and a squash on landing |
| Boost pad (blue arrows) | Raises top speed by 40% for 1.5 s and kicks the car up to it |
| Stars | Collected by driving through them; the counter is top left. They come back after 20 s |
| Bumpers | Springy posts on the verge that knock the car back toward the road |
| Banked corners | Corners tilt up toward the outside wall, more in tighter corners |
| Shortcut | A dirt path through a gap in the inner wall, fenced on both sides, with three stars along it. It counts as road |
| Dirt jump (arenas) | A packed-dirt kicker, tabletop or pair of rollers covering half the floor; the ramp's physics with a dirt look |
| Crush cars (arenas) | A row of junk cars on a low washboard bed covering at most two thirds of the floor. The bumps are fixed; each car folds flat with a crunch and a puff of dust when a truck rolls onto it and stands up again once the trucks have gone |
| Mud pit (arenas) | A dark mud strip over at most half the floor: a brown splash on entry, no slowdown |
| Splash mud (Jungle) | A mud strip beside the racing line: a brown splash on entry, no slowdown |

</details>

## Tech used

| Area | What |
|---|---|
| Engine | [Godot 4.7.2](https://godotengine.org) stable, standard build (no .NET) |
| Language | GDScript, typed throughout; shaders in Godot's shading language |
| Rendering | Forward+ for High and Medium quality, the Compatibility renderer for Low |
| Physics | Jolt Physics, with physics interpolation |
| Art | Low-poly models, landmarks and props built in code from primitives; menu and HUD icons drawn in code |
| Audio | Every sound effect and music loop synthesised by `tools/make_audio.py` (Python 3, no samples) |
| Font | Baloo 2 (SIL Open Font License) |
| Packaging | Godot export templates, [appimagetool](https://github.com/AppImage/appimagetool) for the AppImage, [Inno Setup 6](https://jrsoftware.org/isinfo.php) for the Windows installer |
| CI | GitHub Actions on Linux, macOS and Windows runners, actionlint and shellcheck, Dependabot, build attestations |

## Building from source

The rest of this page is for people who want to change the game. Install Godot **4.7.2 stable** (the standard build, GDScript, no .NET) and use exactly this version, along with its matching export templates:

```bash
brew install --cask godot
```

### Project layout

```text
.
├── game/                 everything the game runs
│   ├── autoload/         singletons: Game, Settings, StarBank, Trophies, InputRouter, DevTools, Sfx, Music
│   ├── audio/            sound bank, sound definitions and the audio bus layout
│   ├── cars/             car body, camera, handling stats, the racer roster, models, characters and effects
│   ├── race/             race scene (main.tscn), race manager, AI driver, countdown and finish screen
│   ├── settings/         settings defaults and graphics quality presets
│   ├── tracks/           track scenes and generator, features, themes, scenery, landmarks and weather
│   └── ui/               menus, HUD, pause menu, settings pages and the shared UI kit
├── assets/               fonts, the app icon and the generated audio (licences in LICENSES.md)
├── tests/                headless smoke tests and their scenes
├── tools/                preview scenes and generators for audio, icons and the bus layout
├── scripts/              run.sh (local launcher) and build.sh (local Windows build)
├── packaging/            Linux AppImage files and the Windows installer script
├── .github/              workflows, CI scripts, rulesets and CONTRIBUTING.md
├── project.godot
└── export_presets.cfg
```

### Running

Open the folder in Godot and press F5, or run it from the terminal:

```bash
godot --path .
```

Or use the launcher, which imports the assets on a fresh clone and passes anything after it to the game:

```bash
scripts/run.sh --track=paris --race
```

`scripts/run.sh --low` runs Low quality on the Compatibility renderer, and `GODOT=/path/to/godot scripts/run.sh` picks another Godot binary.

After adding a new script with a `class_name`, run `godot --headless --path . --import` once so the tests can find the class.

### Tests

The whole suite runs the way CI runs it, on any system with Bash:

```bash
.github/scripts/run_tests.sh
```

It imports the project, checks that every script and shader compiles, then runs the smoke tests. Name tests to run only those, as in `.github/scripts/run_tests.sh drive race`.

Every smoke test is a scene that prints `ok` or `FAIL` per check and exits 1 on any failure. `--fixed-fps 60` runs them faster than real time. Headless runs exit 0 even after a script error, so also grep the output for `SCRIPT ERROR|^ERROR:`. A closing "N resources still in use at exit" line is a harmless leftover of the Dummy audio driver. Run one test like this:

```bash
godot --headless --fixed-fps 60 --path . res://tests/race_smoke.tscn
```

`track_smoke` checks one track only (skipping the general driving checks) when given its id, and `--race-speed=2` drives every lap, jump and feature at the Fast race speed (0 is Slow):

```bash
godot --headless --fixed-fps 60 --path . res://tests/track_smoke.tscn -- --track=greybox_04
```

<details>
<summary><b>What each smoke test covers</b></summary>

| Test | Covers |
|---|---|
| `input_smoke` | bindings, device routing, rebinding and the swap rule, save and reload, gamepad hot-plug |
| `drive_smoke` | car handling, verge speed cap, walls, auto-reset, the car body returning to rest |
| `track_smoke` | a lap on autopilot on every track, then each feature in turn; on an arena, each crush row folds under the truck, keeps its washboard unchanged and stands up again once the truck has gone |
| `race_smoke` | countdown, gates, laps, positions, wrong way, finish screen |
| `ai_smoke` | ten headless circuit races, each of one circuit kind (car, flyer, jetpack hero), then one six-truck race on every arena, with no two racers on a grid looking the same: no AI stuck, none more than a third of a lap behind; a truck pick on a circuit races cars (`-- --track=<id>` runs all ten on one track) |
| `settings_smoke` | defaults, saving, clamping, old and broken files, each setting reaching what it controls; "Reset everything" also empties the star bank; the skin tone clamps and reaches `Game` |
| `ui_layout_smoke` | every menu page, the pause menu, finish screen and HUD at three window sizes; gamepad reach; the car pick on a locked car and the finish screen's new-car card; the racer route (Drive or Fly, the category's two kinds, each kind's carousel and the skin-tone row, then Nature or City, or the arenas for trucks) walked forward to the race and back; nothing overlaps a page's Back button; a raindrop or snowflake sign on each world tile, track tile and city pin whose world has weather, clear of the trophy badge and hidden when Weather is off; with two players, player 2 goes straight to a carousel of player 1's kind and then to the track pick |
| `audio_smoke` | the sound bank, buses, voice caps in a 6-car race, each racer kind's engine, boost and landing sounds, music crossfades; the background-life sounds stay quieter than racer sounds, within 40 m and one at a time |
| `feel_smoke` | shake decays to zero, flash limit, the Calm screen setting, the camera never turns faster than the car when steering (also with a flyer and a truck, and with a truck through the tightest arena corner); in split-screen over the tallest arena tabletop each view stays above the dirt; the sparkle streak and jet plume, halved under Calm screen |
| `scenery_smoke` | props never in the road, verge, wall, shortcut or start area; same layout every build; the flocks, butterflies, balloon and boats fly and sail where they did before the life system; an arena's stands, crowd and towers stay outside the floor and walls |
| `quality_smoke` | each quality preset's settings, prop shares, background-life shares and jet contrails, an arena crowd of figures on High and Medium and painted flat on Low, the renderer override, the benchmark |
| `theme_smoke` | world themes, the greybox values, surface zones (plain lane, corner rule, grip and speed); an arena's crush bed covers at most two thirds of the floor and its mud pit at most half |
| `life_smoke` | background life on every track: each kind builds within its triangle budget, each world stays within 8 draw calls and 8,000 triangles, and every path over 120 s keeps off the road below 12 m, out of landmarks and away from the camera, and never blinks; on an arena, the crowd, roof flags and a blimp at least 12 m up (or a dome roof at least 25 m up) (`-- --track=<id>` checks one track) |
| `weather_smoke` | snow on Arctic and Frost Dome, rain on the other outdoor worlds and cities, and none on Space, Underwater, Toy Room, Candy Land, Desert Canyon, Cairo or Dubai; Off, Surprise and Always, with Surprise coming up about half the time and steady within one menu visit; the weather's own sound only where the world doesn't already carry it; fog under rain or snow never nearer than 40 m; particle counts per quality preset and halved under Calm screen; on six worlds in split-screen, one emitter per player view, on that player's layer only, following its camera, with nothing drawn within 2 m of it and no collision; a wet road under rain, a dry one under snow or with the Weather setting off; snow on grass verges; rain stopped by bridge decks; tyre spray in rain (never on Low) and white snow puffs in snow; a car at full throttle drives the same path with rain and without; rain or snow behind the menu on a weather world at no more than the Low share, none on a clear world or with Weather off |
| `roster_smoke` | every racer loads, follows the model contract and stays inside the balance band and its kind's gravity band; every kind has a racer; each kind's AI field is that kind only; an arena race is all trucks and a circuit race holds none; characters stay within 8 mesh instances and 2,500 triangles, and a hovering racer's lowest point stays at or below 0.9 m; a rough-ground car (Mudlark) feels half the mud and sand slowdown, and ice gives it no help; star thresholds, the saved star bank (both players into one bank), unlock-all and reset |

</details>

### Developer switches and keys

Developer switches go after a lone `--`; the full list is at the top of `game/autoload/dev_tools.gd`. For example:

```bash
godot --path . -- --track=greybox_04 --at=550 --screenshot=/absolute/path/shot.png --hold=p1_accelerate --wait=2
```

<details>
<summary><b>Command-line switches</b></summary>

| Switch | Does |
|---|---|
| `--track=<id>` | free drive on that track, skipping the menus |
| `--race [--players=2] [--ai=4] [--laps=1] [--go] [--autopilot]` | straight into a race; `--go` skips the countdown, `--autopilot` lets the AI drive the player cars |
| `--race --kind=car\|truck\|flyer\|jetpack` | a race of one racer kind: the players get the kind's first racer unless `--car` names one, and the AI racers are that kind |
| `--screenshot=/abs/path.png [--wait=2] [--hold=p1_accelerate] [--after=splash]` | save a still and quit; `--after` counts `--wait` from the player car's first effect of that id (`splash`, `land`, `wall_bump`), to catch it mid-flight |
| `--at=<metres> [--offset=<metres>]` | start part-way round the lap; `--offset` starts that far right of the centre line (negative is left), as a feature's offset counts |
| `--weather=rain\|snow\|clear` | force rain, snow or a clear sky, on any track for this run, whatever the world and the Weather setting say |
| `--backdrop=<track>` | with `--page`, the menu shows that track behind it and focuses its tile, without starting a race |
| `--page=join\|modes\|kinds\|cars\|groups\|worlds\|cities\|arenas\|track\|settings [--tab=N] [--mode=fly] [--kind=jetpack]` | open a menu page directly; `--mode` picks the kinds page's category (drive or fly); `--kind` filters the car pick to one racer kind |
| `--car=<id>` | drive that racer, e.g. `--car=wren` |
| `--pause` | open the pause menu after 1.5 s |
| `--quality=low\|medium\|high` | try a quality preset for one run without saving it (add `--rendering-method gl_compatibility` before `--` for Low's renderer) |
| `--race-speed=0\|1\|2` | try a race speed for one run without saving it |
| `--benchmark` | print what the first-launch benchmark would pick, then quit |

</details>

<details>
<summary><b>Developer keys</b> (on a Mac keyboard these may need fn)</summary>

| Key | Does |
|---|---|
| F1 | Input check overlay (Tab switches 1P/2P inside it) |
| F2 | Live tuning panel for the car's handling |
| F3 / F4 | Select the previous / next tuning value |
| F6 / F7 | Decrease / increase it by 5% |
| F8 | Save tuning to `game/cars/stats/starter.tres` (editor runs only) |
| F9 | Switch to the next track (free drive only) |

</details>

<details>
<summary><b>Preview tools and the test area</b></summary>

A test area with ramps, a cone slalom and red, yellow and blue target cones for trying out handling:

```bash
godot --path . -- --track=test_area
```

Frame time in split-screen with AI cars (uncapped, needs a window). Add `--cars=wren,boulder` to put the two players on a flying kid and a monster truck:

```bash
godot --path . --disable-vsync --max-fps 0 res://tools/frame_stats.tscn -- --track=greybox_04 --players=2 --ai=4 --frames=900 --budget=16.6
```

Racer models side by side without a track:

```bash
godot --path . res://tools/car_preview.tscn -- --racers=wren,whirly,jet_juno,zip_zola --view=close
```

</details>

### Making a track

A track is a `.tscn` in `game/tracks/` whose root node uses `game/tracks/track.gd`. Its `control_points` list the centre line as (x, z) pairs in metres, in racing order, forming a loop; the road, grass verges, walls, start line and grid are generated from them. Add a new track's id to `Game.TRACKS` so F9, the tests and the menus pick it up.

<details>
<summary><b>Track settings and layout checks</b></summary>

Other exported settings:

- `road_width`, `verge_width` and `wall_height`.
- `heights`: one road height per control point, or empty for a flat track. Heights ease between points, so equal heights in a row make a level stretch. Where one part of the loop passes at least 4 m above another, its walls stop just under the road so the lower road stays open.
- `bank_degrees`: the steepest corner bank (0 keeps corners flat). Corners as tight as `full_bank_radius` get the full angle.
- `features`: the ramps, boost pads, stars, bumpers, shortcuts and surface zones, as resources from `game/tracks/features/`. Each is placed by `distance` from the start line and sideways `offset` (positive is right of the racing direction) and has its own settings. A shortcut takes an `end_distance` and a `side` instead of an offset.

Check a new layout before driving it:

```bash
godot --path . res://tests/track_overview.tscn -- --track=greybox_04 --out=/absolute/path/overview.png
```

It prints the length, the tightest corner radius, the closest gap between separate parts of the loop and the steepest hill, fails if a corner is too tight for the inner wall, two parts of the loop overlap without one bridging the other, or a hill is steeper than 22%, and saves a top-down picture. Add `--table=1` to print the centre line every 10 m with its height and corner radius, which is the easiest way to choose feature distances.

To design a jump, print the car's height and speed along a stretch at full throttle:

```bash
godot --headless --fixed-fps 60 --path . res://tests/jump_trace.tscn -- --track=greybox_01 --from=220 --to=310
```

</details>

### Exporting

Install the 4.7.2 export templates first (Editor → Manage Export Templates). Then export one preset:

```bash
godot --headless --path . --export-release "macOS" export/macos/WobbleWheels.app
```

The other presets are `"Windows"` (to `export/windows/WobbleWheels.exe`) and `"Linux"` (to `export/linux/WobbleWheels.x86_64`). The macOS build is ad-hoc signed and not notarised.

<details>
<summary><b>Building the Windows installer locally</b></summary>

`scripts/build.sh` builds the Windows release locally, the same job as the `windows-installer` GitHub workflow. It stamps the version, exports the Windows preset, zips a portable build and compiles the Inno Setup installer from `packaging/windows/wobble-wheels.iss`:

```bash
scripts/build.sh --version 0.1.0
```

Both files land in `export/installer/`. On Windows (Git Bash) it uses the installed Inno Setup 6 and then installs, launches and uninstalls the game as a test. On macOS and Linux it compiles the installer in the `amake/innosetup` Docker image, pinned by digest, and skips the install test, which needs Windows. `--no-installer` stops after the zip. The version is put back in `project.godot` and `export_presets.cfg` afterwards, so the working tree stays clean.

</details>

## CI and releases

Every workflow lives in `.github/workflows/`. Each one runs only when a change can affect what it checks:

| Workflow | Runs on | Does |
|---|---|---|
| [CI](.github/workflows/ci.yml) | every pull request and push to `main` | Tests on Linux, macOS and Windows. Skipped when only Markdown, the licence, repository settings, packaging or release files changed. On `main`, once the tests pass, it calls Packages |
| [Packages](.github/workflows/packages.yml) | CI on `main`; pull requests that touch packaging; by hand | Builds and launches every release package without publishing. Called only when a push changed something that ends up in a package |
| [Lint](.github/workflows/lint.yml) | pull requests that touch workflows or shell scripts | actionlint and shellcheck |
| [Pull request names](.github/workflows/pr-names.yml) | every pull request | Branch name, target and title follow the rules in [CONTRIBUTING.md](.github/CONTRIBUTING.md) |
| [Changelog](.github/workflows/changelog.yml) | every pull request | A `feat`, `fix`, `track` or `racer` change to the game adds a line to `CHANGELOG.md` |
| [Release pull request](.github/workflows/release-pr.yml) | every push to `main` | Opens or updates the `release: vX.Y.Z` pull request, and tags the release when it is merged |
| [Release](.github/workflows/release.yml) | version tags | Runs CI, builds every file, then publishes the GitHub release |
| [Build](.github/workflows/build.yml), [Windows installer](.github/workflows/windows-installer.yml) | called by Packages and Release | Export, pack and launch each build |

<details>
<summary><b>How a release is made</b></summary>

Releases are made on GitHub Actions and published on the [Releases page](https://github.com/aasimmk/wobble-wheels/releases), where the download table points.

1. Every merge to `main` runs the Release pull request workflow. When `main` holds changes worth a version (a `feat`, `track` or `racer` change makes a minor version, `fix` and `perf` changes a patch version) and `## [Unreleased]` in `CHANGELOG.md` has lines, it opens a pull request titled `release: vX.Y.Z`. That pull request moves those lines under `## [X.Y.Z]` and sets the version in `project.godot`. Later merges keep it up to date.
2. Merging the release pull request tags the commit `vX.Y.Z` and starts the Release workflow.
3. The Release workflow runs the tests on Linux, macOS and Windows, exports every build, packs the AppImage, the zips and the Windows installer, and launches each one. It then writes `SHA256SUMS.txt`, attests every file and publishes the release with the notes for that version from `CHANGELOG.md`.

Pushing a version tag by hand starts the same release workflow. That is how the first version is released, before any tag exists:

```bash
git tag v0.1.0
```

```bash
git push origin v0.1.0
```

The tag must match `config/version` in `project.godot` and a `## [X.Y.Z]` heading in `CHANGELOG.md`, or the release stops before building anything. Tags are never moved or deleted; a broken release is fixed by the next patch version.

Pull requests opened by a workflow with its own token don't start CI, so the release workflow can use a GitHub App instead: install one on the repository with Contents and Pull requests set to read and write, then store its client ID in the repository variable `RELEASE_APP_CLIENT_ID` and its private key in the secret `RELEASE_APP_PRIVATE_KEY`. Without the app, the release pull request is still opened, and closing and reopening it starts CI.

</details>

## Contributing and licence

[CONTRIBUTING.md](.github/CONTRIBUTING.md) has the rules for branches, pull requests and the game itself, and [CHANGELOG.md](CHANGELOG.md) lists what changed in each version.

The code is under the [MIT licence](LICENSE). [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) and [assets/LICENSES.md](assets/LICENSES.md) cover the engine, the font and the other assets.
