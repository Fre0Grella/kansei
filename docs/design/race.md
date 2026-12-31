# Race

**Status:** implemented 2026-12-31 in [race.gd](../../game/src/race.gd) as the owner asked;
waiting for approval after a drive. Screens are still in `game/sandbox/`.

Three laps against seven bots, from a countdown to a table of results.

## Goals and non-goals

- One tap from a finished race to the next one.
- The race goes on behind the results.
- Not included yet: ghost, difficulty, points, choice of track.

## Flow

```mermaid
stateDiagram-v2
  [*] --> Countdown: cars wait in the painted boxes
  Countdown --> Racing: 3, 2, 1, GO
  Racing --> Paused: pause button, or the app goes to the background
  Paused --> Racing: resume
  Paused --> Countdown: restart
  Racing --> Results: third lap done
  Results --> Countdown: race again
  Paused --> [*]: menu
  Results --> [*]: menu
```

| Rule | Behaviour |
| --- | --- |
| Grid | Two by two in the painted boxes; the player starts last |
| Order | Finished cars by time, then the others by gates passed and distance. The place on screen changes only after 0.5 s, so a close race does not flicker |
| Results | Half-transparent table over the race: place, car, best lap, time. Times appear as cars finish |
| After the finish | The player's car drives itself and the camera follows it |
| Before the first touch | The car drives itself too |
| Bots | [bot.gd](../../game/src/bot.gd) steers them along four lanes, and the player's car when it drives itself. The simulation tests use the same driver |
| Pause | Stops cars, clock, particles and water. The Android back button pauses too; on the pause or results screen it opens the [menu](menu.md) |
| Best lap | Only laps that the player drove with the present car |

## Interface

```gdscript
Race.new(cars, track)          # lines the cars up
tick(delta)                    # before the cars move
close_laps(cars, track)        # after they moved
order(cars, track) -> Array[int]
```

## Testing

Start behind the line, countdown, lap count, times, end after three laps and
order. `tests/scene.gd` runs a whole race of eight bots in the real
scene without drawing: all finish within 10 s of each other.

## Open questions

None.
