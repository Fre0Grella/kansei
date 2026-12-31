# Kansei

An arcade drift racer for Android: steer, drift to charge nitro, chase your ghost.

| Path | What |
| --- | --- |
| [docs/architecture.md](docs/architecture.md) | Goals, structure, decision log, risks, glossary |
| [docs/design/](docs/design/) | One design doc per module |
| [prototype/index.html](prototype/index.html) | Browser prototype and driving-feel reference; open it, or add `#test` to run its bot test |
| [game/](game/) | Godot 4.8 project |
| [game/assets/cars/](game/assets/cars/) | Sculta sources (`.sculta`) and exported models (`.glb`) |

Rebuild a car model with [Sculta](https://github.com/wrong-nebula/sculta) 0.6.0:

```sh
sculta eval --scene --out game/assets/cars/coupe.glb game/assets/cars/coupe.sculta
```

Run the driving tests (the first import is needed once):

```sh
godot --headless --path game --import
godot --headless --path game -s tests/run.gd
```

After changing `step()` in the prototype, record its laps again with
`node game/tests/record_replay.mjs`.

## Performance spike

Export the `spike-vulkan` and `spike-gl` presets, install each on the phone, let
it run for 10 minutes, then read the results:

```sh
adb logcat -d -s godot | grep KANSEI_BENCH
```
