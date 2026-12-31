# Progression

**Status:** draft, waiting for approval. Rules decided with the owner on 2026-12-31;
every number is a starting value, to be tuned with the first testers.

Win races, collect pieces, unlock cars, pay coins to upgrade them. The first steps
come fast and each later one takes longer.

## Goals and non-goals

- At least one visible improvement in a session of two or three races.
- Everything can be earned by playing. Paying only saves time, see [Shop](shop.md).
- The right car depends on the map, not only on its level.
- No waiting: chests open and upgrades apply at once.
- Not included: races and chapters ([Career](career.md)), paint ([Livery](livery.md)).

## The loop

```mermaid
flowchart LR
  A[Race] --> B[Coins and chest]
  B --> C[Pieces complete a car]
  B --> D[Coins upgrade a car]
  C --> E[Harder races]
  D --> E
  E --> A
```

## Classes and rarities

A **class** says how strong a car is; a **rarity** says how hard it is to find within its
class. Rarer cars are faster. The legendary car of a class matches the rare one of
the next: it helps the player start there, but does not carry them to the top.

Top speed in km/h, fully upgraded:

| Class | Common | Rare | Epic | Legendary |
| --- | --- | --- | --- | --- |
| C | 165 | 170 | 175 | 180 |
| B | 175 | 180 | 185 | 190 |
| A | 185 | 190 | 195 | 200 |

- 200 km/h (55.5 m/s) is today's Muscle. 57 m/s felt too fast, so the scale ends here.
- The four cars of a class are of different kinds, for example one for dirt, one for
  straights, one for bends and one balanced.
- Three classes need 12 cars; six exist. Class S and more cars can follow in updates.

## Pieces

Pieces are parts of a puzzle: a complete puzzle unlocks the car. They have no other use.

| Source | Rule |
| --- | --- |
| Race chest | For winning a race; opens at once |
| Daily chest | One free chest a day |
| Shop | Chosen pieces for coins, a few a day (3 to start with), each dearer than the last of the same car |
| Video chest | Optional, see [Shop](shop.md#rewarded-videos) |
| Weekly challenge | See [Challenge](challenge.md#prizes) |

| Chest rule | Value |
| --- | --- |
| Content | 4 random pieces and some coins |
| Which cars | About 85% from the open classes, 15% from the next one, so a new class does not start from zero |
| Bad luck | After 5 chests without a piece for a car still locked, the next one has it |
| Pieces of a car already unlocked | Become coins |
| Harder races | Better chests |

The number of pieces sets the pace: very few for the second car, more for each later one.

**A chest can never be bought, opened or sped up with coins, and no race costs coins.**
Coins can be bought, so this would make it a paid random item, see
[Shop](shop.md#rules-to-respect).

## Upgrades

Paid only with coins, like buildings in Clash of Clans but without the wait. They are
the largest use of coins. Each car has four components with five levels:

| Component | Improves | Values in [tuning.gd](../../game/src/tuning.gd) |
| --- | --- | --- |
| Engine | Speed and acceleration | `top_speed`, `acceleration` |
| Tyres | Steering, less speed lost in a drift | `turn_rate`, `drift_drag` |
| Nitro | Charges sooner, lasts longer | `seconds_per_segment`, `boost_time` |
| Suspension | Grass and trails | `verge_factor`, `dirt_factor` |

Grip is never upgraded: more grip means less drift, which is the fun of the game.

| Level | 1 | 2 | 3 | 4 | 5 |
| --- | --- | --- | --- | --- | --- |
| Coins, common car | 40 | 100 | 240 | 600 | 1,400 |

| Rarity | Cost | All four components, by playing in class C |
| --- | --- | --- |
| Common | x1 | 9,520 coins, about 14 h |
| Rare | x1.3 | About 18 h |
| Epic | x1.6 | About 23 h |
| Legendary | x2 | About 28 h |

## Earning coins

| Source | Coins |
| --- | --- |
| Win in class C | 40; about 28 per race on average |
| Second and third place | Less, but never nothing |
| Long drifts and shortcuts | A small extra, which also teaches them |
| Classes B and A | More per race |

The hours above assume 24 races an hour at that average.

## Alternatives

- **Upgrade parts found in chests:** a second kind of piece to manage; coins are simpler.
- **Chests that favour the chosen car:** progress would be too fast.
- **A level cap for each online league:** not needed, because classes already do it.
- **Rarity as looks only:** no reason to work for a new car.

## Testing

- Chest odds, the bad-luck rule and the ban on paying for chests.
- A simulated player: time to each unlock and upgrade, with and without purchases.
- On each map at least two kinds of car can win within a class.
- With friends: coins earned per hour, and when they get bored.

## Open questions

1. Does the chest go to the winner only, or to the first three? This document assumes the winner.
2. Which class and rarity do the six cars get, and which cars are missing? The owner
   wants pairs for each category, inspired by real kinds of car; to be decided later.
3. How likely is each rarity in a chest?
4. `driving.md` keeps all cars within 6% of each other. With classes this can only hold
   between cars of the same class and rarity: change the rule and its test together.
5. Are there daily goals? Proposal: three small ones for coins, with no penalty for
   missing a day.
