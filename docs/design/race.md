# Race

**Status:** implemented 2026-12-31 in [race.gd](../../game/src/race.gd) as the owner asked;
waiting for approval after a drive. Screens are still in `game/sandbox/`.

Three laps against seven bots, from a countdown to a table of results.

## Goals and non-goals

- One tap from a finished race to the next one.
- The race goes on behind the results.
- Not included yet: difficulty, points.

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
| Before the first touch | The car goes straight on |
| Bots | [bot.gd](../../game/src/bot.gd) steers them along four lanes, and the player's car when it drives itself. The simulation tests use the same driver |
| Pause | Stops cars, clock, particles and water. The Android back button pauses too; on the pause or results screen it opens the [menu](menu.md) |
| Best lap | On this track, only laps that the player drove with the present car |

## Ghost

In a time trial the player drives beside their best one, as a grey-blue car that can be seen through.

| Rule | Behaviour |
| --- | --- |
| What it repeats | The whole trial, all three laps from the grid |
| Which one | The player's fastest on this track, with whichever car. The ghost drives that car. Kept on the phone, one file per car and track, and the fastest is taken |
| Contact | None. It fades out where it would cover the player's car |
| Nitro | A flame of its own pale colour shows where the player boosted |
| Split | After laps 1 and 2, for 3 s, large in the upper middle: only the gap to the ghost since the start, as `- 00:00.45` in italic, green with − or red with +. It bounces in, fades to faint and back twice, and fades out. Without a ghost there is none |
| Results | A table of its own: a row for the player and one for the ghost, a column for each lap and the total. Below each time of the player, the gap to the same one of the ghost |
| Ghosts of older versions | They have no flame, no laps and only the gap of the total, until a better time replaces them |

[ghost.gd](../../game/src/ghost.gd) keeps 30 positions a second and whether the nitro was on, about 50 KB a trial, and the time at the end of each lap. Unlike the inputs
planned for the [weekly challenge](challenge.md#times-and-ghosts), they still play after a change of the
driving values.

## Interface

```gdscript
Race.new(cars, track, grid)    # lines the cars up; without a grid the player starts last
tick(delta)                    # before the cars move
close_laps(cars, track)        # after they moved
agree(time)                    # follows the clock of another phone
withdraw(i)                    # a car left the race
order(cars, track) -> Array[int]
```

## Testing

Start behind the line, countdown, lap count, times, end after three laps and
order. A ghost is where the player was. `tests/scene.gd` runs a whole race of eight bots on each track in the real
scene without drawing: all finish within 10 s of each other.

## Open questions

1. Seen on the reference phone on 2027-01-01: the player's car without smoke and with a small grey shard instead of its
   flame, for a whole race. It went away by itself. Warm-up, pause, restart and a stay in the background do not cause it.
