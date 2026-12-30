# drift (codename)

An arcade drift racer for Android: steer, drift to charge nitro, chase your ghost.

| Path | What |
| --- | --- |
| [docs/architecture.md](docs/architecture.md) | Goals, structure, decision log, risks, glossary |
| [docs/design/](docs/design/) | One design doc per module |
| [prototype/index.html](prototype/index.html) | Browser prototype and driving-feel reference; open it, or add `#test` to run its bot test |
| [assets/cars/](assets/cars/) | Sculta sources (`.sculta`) and exported models (`.glb`) |

Rebuild a car model with [Sculta](https://github.com/wrong-nebula/sculta) 0.6.0:

```sh
sculta eval --scene --out assets/cars/coupe.glb assets/cars/coupe.sculta
```

The Godot project does not exist yet: it starts once
[the driving design](docs/design/driving.md) is approved.
