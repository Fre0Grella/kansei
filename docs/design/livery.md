# Livery

**Status:** draft, waiting for approval. Idea by the owner, 2026-12-31. The [main colour](#main-colour) is
implemented in the garage.

Players paint their own cars, in the spirit of the emblem editor in Call of Duty. The
paint used sets the price. This is what should make Kansei different from other racers.

## Goals and non-goals

- Anyone can make something of their own, simple or absurd.
- Optional: a livery gives no advantage in a race.
- Players share their work and bring others in.
- Not included: images uploaded from the phone.

## Design

### Main colour

| Rule | Behaviour |
| --- | --- |
| Choice | Twelve muted paints below the car in the garage. A tap paints it at once |
| Price | Free, until there are coins |
| Memory | Each car keeps its own paint, on the phone |
| Bots | The one with the same paint takes the red one, so that no two cars of a race look alike |
| Others | In [multiplayer](online.md#same-wi-fi) everyone sees the paint; there two players can have the same |

### Editor

| Rule | Behaviour |
| --- | --- |
| Editor | Layers of simple shapes to move, turn, scale and colour |
| Price | Painted area x kind of paint, in coins. The more complex, the dearer |
| Changing it | Costs the new paint |
| Rims | Bought with coins |

Proposed, not confirmed yet:

| Rule | Behaviour |
| --- | --- |
| Trying | Free: the player pays only on "Paint", and sees the price while drawing |
| First livery | Free |
| Kinds of paint | Matt x1, metallic x2, pearl x3, chrome x5 |
| Rims | Bought once and kept |

In a race the car is small and seen from above, so roof and bonnet matter most. The
[menu](menu.md), the starting grid and the results show it closely.

### Sharing

| Step | Content |
| --- | --- |
| First | Share a livery with a code. Whoever copies it pays for the paint |
| Later | A community shop in the game: featured, most voted and new liveries, with the author's name |

Proposed: part of the coins goes to the author, up to a limit, so that fake accounts do
not pay off. The community shop waits until there are enough liveries to fill it.

### Moderation

Light, after publishing. Odd and cheeky liveries are part of the fun.

- Terms to accept before the first one is published.
- Report and block, which [Google Play requires](https://support.google.com/googleplay/android-developer/answer/9876937) for content made by users.
- After enough reports a livery hides itself until it is reviewed.
- An option hides other players' liveries.
- Featured liveries are chosen by hand. Symbols of hate are removed at once.

## Alternatives

- **Ready-made liveries for sale:** the owner finds them dull.
- **Approval before publishing:** slow, and takes the fun away.

## Testing

- The same livery always costs the same, and a change costs only the new paint.
- A code recreates the livery exactly.
- Frame rate with eight painted cars on the reference phone.

## Open questions

1. Can a copied livery be changed, naming the first author? Proposal: yes.
2. [View](view.md#style) allows no saturated colours, car paint included. Do liveries get an exception?
3. How many layers can the phone draw on eight cars?
