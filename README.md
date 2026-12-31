# Kansei

An arcade drift racer for Android: steer, drift to charge nitro, race seven bots.

| Path | What |
| --- | --- |
| [docs/architecture.md](docs/architecture.md) | Goals, structure, decision log, risks, glossary |
| [docs/design/](docs/design/) | One design doc per module |
| [prototype/index.html](prototype/index.html) | The first browser prototype; open it, or add `#test` to run its bot test |
| [game/](game/) | Godot 4.8 project |
| [game/assets/](game/assets/) | Sculta sources (`.sculta`) and exported models (`.glb`) |

Rebuild a model with [Sculta](https://github.com/wrong-nebula/sculta) 0.6.0:

```sh
sculta eval --scene --out game/assets/cars/coupe.glb game/assets/cars/coupe.sculta
```

Run the tests (the first import is needed once). `scene.gd` drives a whole race in the real scene:

```sh
godot --headless --path game --import
godot --headless --path game -s tests/run.gd
godot --headless --fixed-fps 30 --path game -s tests/scene.gd
```

## Try it on a phone

`game/sandbox/` holds the playable scene, until the View module replaces it. Export the
`sandbox` preset, then `adb install -r build/kansei-sandbox.apk`.
