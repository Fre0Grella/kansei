# Menu and garage

**Status:** approved 2026-12-31. First version implemented in `game/sandbox/`; the frame rate on the
phone is still to be measured.

The first thing the player sees: their car, in a place of the game, ready to drive.

## Goals and non-goals

- The player's car is the centre of the screen.
- One tap to the next race.
- The first look convinces, also in videos and store images.
- English and Italian, changed with one button.
- Not included: controls during a race ([View](view.md#controls)); how cars are earned and
  upgraded ([Progression](progression.md)); the paint editor ([Livery](livery.md)).

## Flow

```mermaid
stateDiagram-v2
  [*] --> Race: first launch
  [*] --> Menu: later launches
  Menu --> Race: Race
  Menu --> FreeDrive: Drive
  Menu --> Garage: Garage
  Menu --> Settings: Settings
  FreeDrive --> Menu: back
  Garage --> Menu: back
  Settings --> Menu: back
  Race --> Menu: from pause or results
```

The Android back button does the same as "back". On the menu it closes the game. During a
race it still pauses; on the pause and results screens it now goes to the menu.

## Menu

```text
 [Coins]  [Class C]                [EN | IT]  [Settings]

  CAREER
  WEEKLY CHALLENGE                  the car
  GARAGE                          in the yard
  SHOP                         (a finger turns it)

  [Daily chest]                  [DRIVE]  [  RACE  ]
```

| Element | Behaviour |
| --- | --- |
| Background | The sawmill yard of the [first map](track.md#first-map-the-sawmill-valley), live, not a picture |
| Car | Dragging turns the view around it. It never starts a drive by mistake |
| Camera | Low and close; rises to the race camera when driving starts |
| Race | Large, under the right thumb; starts the next race |
| Drive | Hides the menu and starts the free drive |
| Training | Under Garage; the same, on the [training ground](training-ground.md). Added 2026-12-31, not in the approved sketch |

## Free drive

- The whole valley, with no race, clock or bots. No invisible walls: the limits are the
  natural ones of the map.
- A button takes the car back to the yard; the usual way back is offered when it is stuck,
  because there is no reverse gear.
- Going back to the menu leaves the car where it is, and the camera comes down to it.

## Garage

| Element | Behaviour |
| --- | --- |
| Choice | Swipe left or right; the chosen car slides into its pose |
| Shown | Name, class, rarity and the bars that the race screen already has |
| Owned car | Use, Upgrade, Paint |
| Locked car | Dark outline and pieces collected, for example 7 of 20 |

The garage replaces changing car by tapping its name during a race.

## Language

| Rule | Behaviour |
| --- | --- |
| Languages | English and Italian for now; others can be added without changing code |
| Button | On the menu, shows both and lights the one in use. A tap changes every text at once, without a restart |
| First launch | The phone's language if it is Italian, otherwise English |
| Memory | The choice is saved on the phone and wins over the phone's language |
| Texts | All in one translation file, including those of the race, pause and results, in [texts.csv](../../game/texts.csv). A new column there and its name in `project.godot` add a language |
| Names of cars | Not translated |

## What to build first

Only what works is shown; a button that does nothing disappoints.

| Part | Appears with |
| --- | --- |
| Race, Drive, Training, Garage with all six cars unlocked, Settings, language button | **First version** |
| Career; coins, class, rarity, locked cars, Upgrade, daily chest | [Career](career.md) and [Progression](progression.md) |
| Shop | [Shop](shop.md) |
| Paint | [Livery](livery.md) |
| Weekly challenge | [Challenge](challenge.md) |
| Online | [Online](online.md) |

In the first version Race starts the present three-lap race, and Settings holds only sound,
once there is any: until then its button stays hidden too.

## Alternatives

- **Car on a neutral stage:** cheaper, but says nothing about the game.
- **Free drive in the yard only:** needs made-up walls, and the car gets stuck easily.
- **Tapping the car to drive:** clashes with turning it by finger.
- **Language inside Settings:** hard to find for someone who cannot read the menu.

## Testing

- From launch to driving in under 15 s, also through the menu.
- Every path in the flow, with the buttons and with the Android back button.
- Free drive: no lap, result or best time is recorded; the car stays in place on the way back.
- Every text exists in both languages and fits its button.
- The language survives a restart and changes without one.
- Frame rate with the menu over the yard on the reference phone.

## Open questions

None. Daily goals are left for [Progression](progression.md#open-questions).
