# Track

**Status:** checkpoints and solid obstacles are implemented on the test track; the
first map is a draft, waiting for approval

A place you race through, not a circuit laid on a lawn. The place comes first; the
road goes where people there would have built it. Checkpoints decide which
shortcuts are fair.

## Goals and non-goals

- Everything on the map has a reason to be there, ramps first of all.
- Drive anywhere the ground allows. Limits are natural: river, rock, buildings, dense wood.
- Shortcuts are a choice with a price, not a free win.
- A lap counts only if the important parts of the route were driven.
- Not included: free roaming outside a race, a track editor for players.

## First map: the sawmill valley

![Map](track-map.png)

A river valley with a sawmill, a quarry and a village. The road exists to carry
logs and stone between them. A lap is about 2 km and 35 to 45 s.

| Part | Why the road is like this | How it drives |
| --- | --- | --- |
| Sawmill yard (start) | Wide, so that trucks can turn; log stacks mark the edges | Fast, room for 8 cars |
| Broken bridge | The river took its middle; the rising deck is the ramp | The main jump, 14 m gap |
| Quarry | Terraces cut in the rock, one hairpin per level | Slow climb, three linked drifts |
| Dam | The only way back over the river | Narrow and straight, for a boost |
| Village | Main street between houses, a square in the middle | Tight, walls close by |
| Pine wood | The road winds down the slope to the mill | Long flowing drifts |

Shortcuts:

| Shortcut | What it is | Price |
| --- | --- | --- |
| Conveyor | A stone conveyor leaning on the terrace: a ramp over one hairpin, between two key gates | Narrow, needs a boost |
| Logging track | Dirt track straight down the wood | Slower ground, trees close by |

## Rules for every map

1. Shape the ground first: hills, river, cuts. Then the road, along that ground.
2. A ramp is always an object of the place (bridge, conveyor, trailer, bank), never a
   loose wedge. Its landing is visible before the jump.
3. Every corner has something that explains it: a rock, a house, the river, a slope.
4. Objects stand in groups that tell what happens there, not scattered at random.
5. The surface changes with the place: asphalt in the village, dirt in the quarry,
   planks on the bridge. Kerbs and white lines only where a road would have them.
6. One landmark is visible from every part, so the player knows where they are.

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
| Missed key gate | A red message offers a tap to go back to the last gate; the map shows the next key gate |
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

Solid objects (rocks, trunks, buildings) stop the car.
Bushes and grass tufts are soft. Fences appear only where the place needs one.

## Building it

1. **Grey model:** ground, road, jumps and gates in plain shapes, driven on the phone
   until the lap is fun.
2. **Dressing:** buildings, trees, colours and moving details, once the owner approves
   the grey model.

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

1. How much may a shortcut save? Proposal: at most 2 s a lap.
2. How long is a lap? Proposal: 35 to 45 s, instead of today's 24 s.
