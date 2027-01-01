# Kansei

[![CI](https://github.com/Fre0Grella/kansei/actions/workflows/ci.yml/badge.svg)](https://github.com/Fre0Grella/kansei/actions/workflows/ci.yml)

**An arcade drift racer for Android.** Steer with two thumbs, drift to charge nitro, spend it to
get past seven bots. *Kansei* (慣性) is Japanese for inertia, the idea behind the kansei drift.

[![Download the latest APK](https://img.shields.io/badge/Download-latest_APK-d2452b?style=for-the-badge&logo=android&logoColor=white)](https://github.com/Fre0Grella/kansei/releases/latest/download/kansei.apk)

![Eight cars drifting through the quarry](docs/images/quarry.jpg)

| Race through the village | Wait at the training ground | Choose one of six cars and its colour |
| --- | --- | --- |
| ![Cars on the cobbles](docs/images/village.jpg) | ![The menu](docs/images/menu.jpg) | ![The garage](docs/images/garage.jpg) |

- **Career:** five races on each track; finish in the first three to open the next one.
- **Single race:** three laps of one of two tracks, both with shortcuts:
  - the sawmill valley, with a quarry and a crane to jump from;
  - Rattlesnake Rim, a red desert with an oil field, a salt lake and a jump over the road itself.
- **Time trial:** the same laps, alone against the clock and the ghost of your best drive.
- **Multiplayer:** up to eight phones on the same Wi-Fi or hotspot, without accounts or codes.
- **Free play:** an old airfield with a skid pad, ramps, a sprint and clay hairpins.

## Play

[Download the latest APK](https://github.com/Fre0Grella/kansei/releases/latest/download/kansei.apk) on an
arm64 Android phone and open it. Older versions are in the [releases](https://github.com/Fre0Grella/kansei/releases).

| | Phone | Keyboard |
| --- | --- | --- |
| Steer | Arrows at the bottom | ← → or A D |
| Nitro | N, above the arrows | Space |
| Pause | Button at the top right | P |
| Back | Back gesture | Esc |

## Develop

You need [Godot 4.8](https://godotengine.org/download). Import once, then run the game or the tests:

```sh
godot --headless --path game --import
godot --path game
godot --headless --path game -s tests/code.gd                   # rules of the architecture
godot --headless --path game -s tests/run.gd                    # simulation
godot --headless --fixed-fps 30 --path game -s tests/scene.gd   # a whole race in the real scene
godot --headless --fixed-fps 30 --path game -s tests/scene.gd -- desert   # the same in the desert
godot --headless --fixed-fps 30 --path game -s tests/multiplayer.gd  # three games that meet over the network
```

Models are text: change a `.sculta` file, then rebuild it with
[Sculta](https://github.com/wrong-nebula/sculta) 0.6.0.

```sh
sculta eval --scene --out game/assets/cars/coupe.glb game/assets/cars/coupe.sculta
```

Every change of the game that lands on `main` is tested and becomes a
[release](https://github.com/Fre0Grella/kansei/releases). History is linear: rebase, no merge commits.

| Path | What |
| --- | --- |
| [docs/architecture.md](docs/architecture.md) | Goals, structure, rules, decision log, risks, glossary |
| [docs/design/](docs/design/) | One design doc per module |
| [game/src/](game/src/) | The simulation, without a screen |
| [game/sandbox/](game/sandbox/) | The playable scene, until the View module replaces it |
| [game/assets/](game/assets/) | Models: `.sculta` sources and exported `.glb` |
| [prototype/index.html](prototype/index.html) | The first prototype, playable in a browser |
