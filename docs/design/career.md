# Career

**Status:** the [first version](#first-version) is implemented as the owner chose on 2026-12-31; the rest is
a draft, waiting for approval. Structure discussed with the owner on 2026-12-31.

Races against bots, where the player learns the maps and earns the first cars.

## Goals and non-goals

- Teaches maps, drifting and the choice of car before racing other people.
- Quick rewards at the start, more effort later.
- Works without a connection.
- Not included: online leagues ([Online](online.md)), rewards in detail ([Progression](progression.md)).

## First version

| Rule | Behaviour |
| --- | --- |
| Races | Five on each track, 3 laps against the usual 7 bots. They are all alike until there are more kinds of bots |
| Going on | Finishing in the first three opens the next race on that track, also straight from the results |
| Autopilot | A race that the player never touched opens nothing |
| Repeating | Open races can always be driven again |
| Memory | On the phone |

No chapters, rival, rewards or growing difficulty yet.

## Design

| Rule | Behaviour |
| --- | --- |
| Races | Only classic ones: 3 laps against 7 bots, see [Race](race.md) |
| Maps | 4 or 5 in total; the [sawmill valley](track.md#first-map-the-sawmill-valley) and the [Rattlesnake Rim](desert.md) are the first |
| Chapters | One for each class: 1 is class C, 2 is B, 3 is A |

Proposed, not confirmed yet:

| Rule | Behaviour |
| --- | --- |
| Length | About 12 races a chapter, with different routes on the same maps |
| Going on | Finish in the first three |
| End of a chapter | One against one with a rival. Winning opens the next class and gives some pieces of the rival's car |
| Repeating | Won races can be driven again for smaller rewards |
| Bots | Better drivers with better cars in each chapter. They never catch up by magic |
| Help | After three defeats in the same race, the game suggests an upgrade or another car |

Pace to aim for, from the first launch:

| Step | Time played |
| --- | --- |
| First upgrade | After 1 or 2 races |
| Second car | 20 min |
| Third car | 1.5 h |
| Fourth car | 4 h |
| Fifth car | 10 h |

## Alternatives

- **Special races (elimination, drift for points):** they teach well, but the owner rarely
  enjoys them in other games. Decide after testing the classic ones.

## Testing

- A bot with a car of the right level can finish every race in the first three.
- Friends play the first chapter: where they stop, and which races they repeat.

## Open questions

1. Are the proposed rules approved?
2. How many difficulty levels do the bots need, and what makes them slower or faster?
