# Training ground

**Status:** built 2026-12-31 as the owner asked ("another map, open, that looks like a training
ground"); waiting for approval after a drive.

An old airfield where the player tries cars and learns to drift, without a race. Green in the west,
it dries out into a steppe in the east, with clay tracks around a rocky hill.

![The training ground from above](training-ground.png)

## Goals and non-goals

- Open and flat: room to slide without a road to follow.
- Each driving value of a car can be felt somewhere.
- Looks like a real place.
- Not included: times, points, lessons, other cars.

## Places

| Place | What it tries |
| --- | --- |
| Skid pad, rings of 10, 20 and 30 m | Holding a drift, charging nitro |
| Figure of eight around two tyre islands | Changing side in a drift |
| Slalom, a cone every 20 m | Turning |
| Two ramps, 22 m apart, usable both ways | Jumps |
| Sprint of 250 m with a line every 50 m | Acceleration, speed, boost |
| Dirt field with bumps | Off-road |
| Round of clay about the hill, 46 m radius | One long drift |
| Three hairpins west of the round, 16 m radius, 12 to 15 m wide | Changing side, braking with the drift |

## Life

People come to watch, as in the village of the valley, and with its models.

| Where | What |
| --- | --- |
| North edge | A hamlet: seven buildings, stalls, café tables, gardens, bunting |
| North-west | The flying club with its café, and a grandstand at the skid pad |
| Along the hairpins | A fair: two grandstands, stalls, camp, spectators behind barriers |
| North-east | A farm with cows, crops and a tractor |
| Above | A biplane going round, and birds |

The clay is drawn with the tools of the valley's footpath: trodden edges, worn wheel tracks, stones,
clay pushed out of the bends, puddles.

## Rules

| Rule | Behaviour |
| --- | --- |
| Entry | "Free play" in the [menu](menu.md), which stands here too |
| Limits | A solid bank, 8 m beyond the concrete and the steppe |
| Surface | Concrete counts as road, clay as a dirt track; the dirt field and grass slow the car |
| Start | One of seven places, by chance, at every launch and after every race: hangars, club, hamlet, sprint, fair, hill, farm |
| Way back | Offered only when the car is stuck; a button always takes it to the start |

## Design

`TrainingGround` extends [Track](track.md) and replaces its ground and its questions, so the car
simulation does not know the difference. It stands 2 km east of the valley in the same scene, with
the same sky and sun, and never appears together with it. The buildings and the people are lists of
places.
Code: [training_ground.gd](../../game/src/training_ground.gd) and
[training.gd](../../game/sandbox/places/training.gd).

## Alternatives

- **A paved yard inside the valley:** would crowd the first map, and the owner asked for another one.
- **Loading both maps at launch:** the valley takes most of the time, and the menu does not need it.

## Testing

Cars driven in 64 directions stay in, clear the ramps both ways and are slower on dirt. A driver laps
the long bend and the hairpins in drifts, and a car gets out of the hollow beside the long bend.

## Open questions

1. Should cones fall over when hit? They are soft for now.
