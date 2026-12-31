# Weekly challenge

**Status:** draft, waiting for approval. Rules decided with the owner on 2026-12-31.

A time trial, alone on the road against ghosts, with a new leaderboard every week.

## Goals and non-goals

- A reason to come back every week.
- Rewards driving, the right choice of car and its upgrades.
- Comparison with real people before the game has live races.
- Not included: contact with others; ghosts cannot be hit.

## Design

| Rule | Behaviour |
| --- | --- |
| Route | One a week, the same for everyone |
| Car | The player's own. A dirt route favours a pickup, a paved one a muscle car |
| Leaderboard | One for each [class](progression.md#classes-and-rarities), so the strongest cars do not take every prize |
| Ghosts | Of the first, or of any player chosen from the leaderboard |
| Entry | Free, as many tries as wanted |

### Prizes

Prizes depend on the place among those who took part. Starting values:

| Place | Prize |
| --- | --- |
| First 1%, at least the first 3 | Guaranteed pieces of a car of the player's choice |
| First 10% | Random pieces of a rare car |
| First 50% | Coins and a normal chest |
| Everyone else | Coins |

### Times and ghosts

There is no race server, only a small archive of times and ghosts. A ghost is the list of
the player's inputs, a few KB: the simulation gives the same lap from the same inputs, so
the server can also drive a lap again and reject a false time.

This holds only while driving values, track and version stay the same. Each week
therefore fixes its own version.

## Alternatives

- **The same car for everyone:** fairer, but removes the choice of car.
- **One leaderboard for all classes:** whoever is ahead wins and gets further ahead.

## Testing

- A lap replayed from its inputs gives the same time, on the phone and on the server.
- Changed inputs or an impossible car level are rejected.
- Prizes with 1, 3, 50 and 10,000 players.

## Open questions

1. Can the server run the simulation cheaply enough, or only for the best times?
