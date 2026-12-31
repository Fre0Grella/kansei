# Menu

**Status:** draft, waiting for approval. Layout and yard approved by the owner on 2026-12-31.

The first thing the player sees: their car, in a place of the game, ready to drive.

## Goals and non-goals

- The player's car and livery are the centre of the screen.
- One tap to the next race.
- The first look convinces, also in videos and store images.
- Not included: controls during a race ([View](view.md#controls)).

## Design

| Place | Content |
| --- | --- |
| Left | Classic lobby list: career, weekly challenge, garage, shop |
| Centre and right | The car, turned with a finger; from here customisation |
| Top | Coins, class and daily chest |
| Bottom right | A large **Race** button, which opens the next career race |

Online appears only once it exists: a button that does nothing disappoints.

### The yard

The menu lies over a real place of the game, the sawmill yard at first.

```mermaid
stateDiagram-v2
  Menu --> Yard: tap the car
  Yard --> Menu: back, the car stays where it is
  Menu --> Race: Race button
  Race --> Menu: after the results
```

- In the yard the player drives freely, with no race or clock: to try an upgrade, look
  at the livery or just drift.
- Proposed: the car slides into its pose when it is chosen or painted, and the place
  changes with the class.
- Later the yard may become a meeting place for friends.

### First launch

Proposed: no menu. The player starts in a race, learns by driving, and sees the menu
after the first result.

## Alternatives

- **Car on a neutral stage:** cheaper, but says nothing about the game.

## Testing

- From launch to driving in under 15 s, also through the menu.
- Going from yard to menu and back keeps the car in place.
- Frame rate with the menu over the yard.

## Open questions

1. Is the first launch without a menu approved?
2. Are there daily goals? Proposal: three small ones for coins, with no penalty for
   missing a day.
