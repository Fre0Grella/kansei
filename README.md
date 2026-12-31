# Kansei

An arcade drift racer for Android: steer, drift to charge nitro, chase your ghost.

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

Run the driving tests (the first import is needed once):

```sh
godot --headless --path game --import
godot --headless --path game -s tests/run.gd
```

## Try it on a phone

`game/sandbox/` is a throwaway scene for driving feel and style. Export the
`sandbox` preset, then `adb install -r build/kansei-sandbox.apk`.
