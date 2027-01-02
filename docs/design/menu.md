# Menu and garage

**Status:** approved 2026-12-31, then changed the same day at the owner's request: every launch opens
the menu, the car waits on the training ground, and the entries follow SkidStorm. Implemented in
`game/sandbox/`; the frame rate on the phone is still to be measured. New [look](#look) on 2027-01-02.

The first thing the player sees: their car, in a place of the game, ready to drive.

## Goals and non-goals

- The player's car is the centre of the screen.
- One tap from a finished race to the next one.
- The first look convinces, also in videos and store images.
- English and Italian, changed with one button.
- Not included: controls during a race ([View](view.md#controls)); how cars are earned and
  upgraded ([Progression](progression.md)); the paint editor ([Livery](livery.md)).

## Flow

```mermaid
stateDiagram-v2
  [*] --> Menu
  Menu --> Tracks: Career, Single race, Time trial
  Tracks --> Menu: back
  Tracks --> Race: Single race
  Tracks --> TimeTrial: Time trial
  Tracks --> Career: Career
  Career --> Menu: back
  Career --> Race: an open race
  Menu --> FreePlay: Free play
  Menu --> Multiplayer: Multiplayer
  Multiplayer --> Menu: back
  Menu --> Garage: Garage
  Menu --> Settings: Settings
  FreePlay --> Menu: back
  Garage --> Menu: back
  Settings --> Menu: back
  Race --> Menu: from pause or results
  TimeTrial --> Menu: from pause or results
```

The Android back button does the same as "back". On the menu it closes the game. During a
race it still pauses; on the pause and results screens it now goes to the menu.

## Menu

```text
 KANSEI   [Coins]  [Class C]       [EN | IT]  [Settings]

  SINGLE RACE
  CAREER
  TIME TRIAL                        the car
  MULTIPLAYER               on the training ground
  FREE PLAY                    (a finger turns it)
  GARAGE
  SHOP

  [Daily chest]
```

| Element | Behaviour |
| --- | --- |
| Background | The [training ground](training-ground.md), live, not a picture |
| Car | The camera goes round it slowly, also in the garage, and turns back at an obstacle. Dragging turns the view, and it waits meanwhile. It never starts a drive by mistake |
| Camera | Low and close; rises to the race camera when driving starts |
| Entries | One column on the left under the name of the game, named as in SkidStorm. Single race, the usual choice, comes first, bigger and on a red stripe |
| Career | [Races that open one after the other](career.md#first-version) |
| Single race | Three laps against seven bots |
| Time trial | The same three laps, alone against the clock and the [ghost](race.md#ghost) |
| Choice of track | After Career, Single race and Time trial: a picture and the name of each track, the sawmill valley and Rattlesnake Rim. A tap starts; on a keyboard the arrows move the frame and Enter starts. Tracks are one table, `TRACKS` in `sandbox.gd`: a new one is one line there and its name in `texts.csv` |
| Multiplayer | [Races with phones on the same Wi-Fi](online.md#same-wi-fi) |
| Free play | Drives off from where the car stands |
| Loading | The menu needs only the training ground; a track is built at its first race, behind the [loading screen](#look). Only one is kept: both use the same ground, and a phone has little memory. Changing track loads again |

## Look

Chosen by the owner among three directions (road signs, racing stripes, stickers): racing stripes.

| Element | Rule |
| --- | --- |
| Font | Saira, black, condensed, italic: `assets/fonts/saira.ttf`, a static cut with digits of one width, so that a running clock does not shake |
| Shapes | Everything leans like the letters: one function, `_slab` in `hud.gd`. Dark panels, red for the main choice, amber for what is chosen or tapped |
| Tap | A stripe shoots under the name, then dark stripes cross the screen and the page changes behind them (0.28 s). Garage, language, pause and way back answer at once |
| Page | Its parts slide in one after the other |
| Loading | The name of the track, the part that is ready, and a small car that draws the real outline. The track is built in a thread, so the screen keeps moving; it enters the scene on the main one |
| Launch | The name of the game on the same dark colour, then the stripes open on the menu |
| App icon | A car that drifts round 慣性, *kansei*. All of it is inside the circle that Android never cuts |

## Free play

- The training ground, with no race, clock or bots.
- A button takes the car back to where it [started](training-ground.md#rules); the usual way back is offered when it is stuck,
  because there is no reverse gear.
- Going back to the menu leaves the car where it is, and the camera comes down to it.

## Garage

| Element | Behaviour |
| --- | --- |
| Choice | Swipe left or right; the chosen car slides into its pose |
| Shown | Name, class, rarity and the bars that the race screen already has |
| Paint | [Twelve colours](livery.md#main-colour) between the values and the Use button |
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
| Career, Single race, Time trial, Multiplayer on the same Wi-Fi, choice of track, Free play, Garage with colours and all six cars unlocked, Settings, language button | **First version** |
| Coins, class, rarity, locked cars, Upgrade, daily chest | [Career](career.md) and [Progression](progression.md) |
| Shop | [Shop](shop.md) |
| Paint editor | [Livery](livery.md) |
| Weekly challenge | [Challenge](challenge.md) |
| Multiplayer over the internet | [Online](online.md) |

In the first version Settings holds only sound,
once there is any: until then its button stays hidden too.

## Alternatives

- **Car on a neutral stage:** cheaper, but says nothing about the game.
- **Free drive in the whole valley:** built first, then removed. Race, Drive and Training side by side were confusing.
- **First launch straight into a race:** built first, then removed. The menu comes first, as in other games.
- **Tapping the car to drive:** clashes with turning it by finger.
- **Language inside Settings:** hard to find for someone who cannot read the menu.

## Testing

- From launch to driving in under 15 s, also through the menu.
- Every path in the flow, with the buttons and with the Android back button.
- Free play: no lap, result or best time is recorded; the car stays in place on the way back.
- A race in each track; ghost and career of one leave the other alone.
- Every text exists in both languages and fits its button.
- The language survives a restart and changes without one.
- Frame rate with the menu over the yard on the reference phone.

## Open questions

None. Daily goals are left for [Progression](progression.md#open-questions).
