# Track

**Status:** first map approved 2026-12-31, then reshaped twice after drives: more
curves and levels, then a smaller map with a higher quarry and much more to see.
Waiting for the next drive.

A place you race through, not a circuit laid on a lawn. The place comes first; the
road goes where people there would have built it. Checkpoints decide which
shortcuts are fair.

## Goals and non-goals

- Everything on the map has a reason to be there, ramps first of all.
- Drive anywhere the ground allows. Limits are natural: river, rock, buildings, dense wood.
- Shortcuts are a choice with a price, not a free win.
- A lap counts only if the important parts of the route were driven.
- Not included: a track editor for players. Driving outside a race is in [Menu](menu.md#free-play).

## First map: the sawmill valley

![Map](track-map.png)

A river valley with a sawmill, a quarry and a village. The road exists to carry
logs and stone between them. A lap is about 2 km and 32 to 42 s
(measured: 34 to 38 s for the six cars). The first version was 2.5 km and felt empty.

| Part | Why the road is like this | How it drives |
| --- | --- | --- |
| Sawmill yard (start) | Wide, so that trucks can turn; the first bend goes around the log stacks | Fast S, room for 8 cars |
| Broken bridge | 10 m above the river, which took its middle; the rising deck is the ramp | The main jump, 14 m gap |
| Quarry | The road drops into the pit, winds up around a stone pillar crosses its own entrance on a viaduct, then plunges along the edge of the pit. A site road: dirt, not asphalt | One long drift, 25 m of climb, then a blind fast descent with a cliff outside |
| Dam | The only way back over the river: an old stone weir with a water mill | Narrow and almost straight, for a boost |
| Village | Paved main street between houses, the highest place; the church tower is the landmark | Linked bends, walls close by |
| Pine wood | The road winds down the slope to the mill | Long flowing drifts |

Shortcuts:

| Shortcut | What it is | Price | Saves |
| --- | --- | --- | --- |
| Crane | The level arm of a tower crane, from the top of the quarry to just past the middle of its last bend. Its last quarter has no sides. It ends in a 15 m drop | A dense wood below and beyond the bend: leave from the last quarter and turn left in the air, or crash | About 1.2 s |
| Trail | Footpath down the wood | 7 m wide, slower ground, trees close by | 1.1 s |

A shortcut may save at most 2 s a lap. On the trail a common mistake costs no more than
it saves. The crane is the hard one: a bad jump ends in the trees. Each shortcut has a
normal gate before it, so going back costs little; the one for the crane is in the middle
of the viaduct.

## Rules for every map

1. Shape the ground first: hills, river, cuts. Then the road, along that ground.
2. A ramp is always an object of the place (bridge, crane arm, trailer, bank), never a
   loose wedge. Its landing is visible before the jump.
3. Every corner has something that explains it: a rock, a house, the river, a slope.
4. Objects stand in groups that tell what happens there, not scattered at random.
5. The surface changes with the place: asphalt in the village, dirt in the quarry,
   planks on the bridge. Kerbs and white lines only where a road would have them.
6. One landmark is visible from every part, so the player knows where they are.
7. The camera looks from the south and shows about 22 m to each side. Put models within
   14 m of the road, best on its north side; keep the south side low.
8. Surfaces and biomes change gradually, never along a line.
9. A phone lies on its side: it shows 59 m ahead to the left and right, 42 m up and 28 m down.
   Hard shortcuts run left or right, where you see them coming; easy ones run up or down.
10. The valley is rural: stone, timber and animals. Machines belong to the quarry only.

## Checkpoints

As in Mario Kart Wii: gates are lines across the world, passed in order, and some
of them are **key** gates. There is one gate about every 62 m, and one before each
shortcut: 28 in total, 5 of them key. No gate is on the broken bridge or in
the 96 m before it, so a respawned car can reach jump speed.

```mermaid
flowchart LR
  F[Finish<br/>key] --> A[Gate] --> K1[Key gate] --> B[Gate] --> C[Gate] --> K2[Key gate] --> F
  A -. fair shortcut .-> B
  K1 -. fair shortcut .-> K2
  A -. blocked: skips a key gate .-> C
```

| Rule | Behaviour |
| --- | --- |
| Normal gate | May be skipped. Measures progress, sets the respawn point and race positions |
| Key gate | Must be passed in order. Skipping one freezes progress |
| Lap | Crossing the finish after every key gate |
| Way back button | Shown only when a key gate was missed, the car did not get 12 m away in 1.5 s, it is over 60 m from the road, or it fell more than 7 m below it (there is no reverse gear). A tap returns to the last gate. The map shows the next key gate |
| Wrong way | Gates passed backwards lower the progress, so circling the finish gains nothing |
| Respawn | At the last gate passed, facing the route, at a low speed. Automatic in the water, in the deep canyons of the desert or outside the world |

Gates reach well beyond the road, so that a fair shortcut still crosses the key
ones. A shortcut is allowed by placing key gates around it, and blocked by placing
one in the part it would skip.

## Ground

| Surface | Top speed | Charges nitro | Use |
| --- | --- | --- | --- |
| Road | 100% | Yes | The route |
| Trail | 93% | Yes | Marked shortcut |
| Bridge, crane | 100% | Yes | Count as road |
| Grass | 60% | No | Cutting corners: pays off only with nitro |
| Water, outside the map | Respawn | No | Natural borders |

Ground that rises more than 0.7 m in a metre is a wall, at any angle: cars slide along cliffs and never climb them.

Solid objects (rocks, trunks, buildings) stop the car, unless it flies more than 6 m above
the ground.
Bushes and grass tufts are soft. Fences appear only where the place needs one.

## Building it

1. **Grey model:** ground, road, jumps and gates in plain shapes, driven on the phone
   until the lap is fun.
2. **Dressing:** buildings, trees, colours and moving details, once the owner approves
   the grey model. Each place has its own script in `game/sandbox/places/`.

## Interface

The map is data in [track.gd](../../game/src/track.gd): road points with height
and width, the river, the quarry and the hill. The ground is a 3 m grid, shaped once at
load, and the roads are cut into it. Bridges, ramps and buildings are **decks**:
sloping slabs on top of the ground. A car well below a deck passes under it, so the
road can cross itself. Gates count only on their own level.

| Function | Answers |
| --- | --- |
| `ground(x, z, from)` | Height a car at height `from` would stand on: ground or deck |
| `terrain(x, z)` | Height of the bare ground |
| `is_lost(x, z, height)` | In the water or outside the world? |
| `is_on_deck(x, z, from)` | On a deck, for a car at height `from`? Not when it passes below |
| `is_on_logging_track(x, z)` | On the trail? |
| `crossed(from_x, from_z, to_x, to_z, height)` | Gate crossed: n + 1 forwards, -(n + 1) backwards, 0 none |
| `nearest_anywhere(x, z, hint, step)` | Nearest road segment, also after a shortcut |
| `obstacles_near(x, z)` | Solid circles close to the point |

Progress and laps are counted in Driving for now; they move to Race.

## Alternatives

Chosen: the map is shaped from data in code.

- **Placing the map in the Godot editor:** not now; may be revisited for the dressing.
- **Physics engine for ground and objects:** repeatable laps and tests without a
  scene get harder.
- **All gates mandatory:** simple and safe, but forbids every shortcut.

## Testing

- Laps: normal, skipping a key gate, cutting between key gates, circling the
  finish, going back over it.
- Shortcuts: a bot drives each one; it must count and save less than 2 s.
- Crane: from 2° left to 4° right, a turned jump is clean and saves up to 2 s; without
  turning the gain is lost; a car that leaves the arm half way does not get through.
- Bridge: a fast car clears the gap, a slow one falls in.
- Walls: rock and houses stop the car.
- Levels: where the road crosses itself, each car stays on its own road.
