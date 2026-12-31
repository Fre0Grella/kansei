# Track

**Status:** draft, waiting for approval

An open world with a race route through it. Players may leave the road and find
shortcuts; checkpoints decide which shortcuts are fair.

## Goals and non-goals

- Drive anywhere the ground allows: no fence along the road.
- Shortcuts are a choice with a price, not a free win.
- A lap counts only if the important parts of the route were driven.
- Physical ramps and slopes, no scripted jumps.
- Not included: free roaming outside a race, a track editor for players.

## Checkpoints

As in Mario Kart Wii: gates are lines across the world, passed in order, and some
of them are **key** gates.

```mermaid
flowchart LR
  F[Finish<br/>key] --> A[Gate] --> K1[Key gate] --> B[Gate] --> C[Gate] --> K2[Key gate] --> F
  A -. fair shortcut .-> B
  K1 -. fair shortcut .-> K2
  A -. blocked: skips a key gate .-> C
```

| Rule | Behaviour |
| --- | --- |
| Normal gate | May be skipped. Measures progress, sets the respawn point and, later, race positions |
| Key gate | Must be passed in order. Skipping one freezes progress |
| Lap | Crossing the finish after every key gate |
| Missed key gate | A marker points back to it; after 5 s off course, a button offers a respawn |
| Wrong way | Gates passed backwards lower the progress, so circling the finish gains nothing |
| Respawn | At the last gate passed, facing the route, at a low speed |

Gates reach well beyond the road, so that a fair shortcut still crosses the key
ones. A shortcut is allowed by placing key gates around it, and blocked by placing
one in the part it would skip.

## Ground

| Surface | Top speed | Charges nitro | Use |
| --- | --- | --- | --- |
| Road | 100% | Yes | The route |
| Dirt path | 85% | Yes | Marked shortcuts |
| Grass | 60% | No | Cutting corners: pays off only with nitro |
| Water, outside the map | Respawn | No | Natural borders |

Solid objects (rocks, trunks, buildings) stop the car like a barrier does today.
Bushes and grass tufts are soft. Fences appear only where a wall is needed.

## Interface

```gdscript
func height(x: float, z: float) -> float
func surface(x: float, z: float) -> Surface       # top speed factor, charges nitro
func obstacle(x: float, z: float) -> Vector3      # push-out direction and depth, zero if free
func gate_crossed(from: Vector2, to: Vector2) -> int  # gate number, negative if backwards, 0 if none
```

- Road, paths, gates, ramps and props are placed in the Godot editor.
- Surface and height are baked into a 1 m grid, so one lookup costs the same
  whatever the size of the world.
- Progress and laps move from Driving to Race.

## Alternatives

- **Nearest point on a centreline (today):** simple, but it knows only one road.
- **Physics engine for ground and objects:** no baking, but repeatable laps and
  tests without a scene get harder.
- **All gates mandatory:** simple and safe, but forbids every shortcut.

## Testing

- Laps: normal, backwards, skipping a normal gate, skipping a key gate, circling
  the finish.
- For each shortcut of a track, one recorded drive that must count.
- Baked height against the placed ramps.

## Open questions

1. How large is a fair shortcut? Proposal: saves at most 2 s a lap.
2. Do the first track's 24 s laps stay? Proposal: 35 to 45 s, to give shortcuts room.
