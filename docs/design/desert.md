# Red desert

**Status:** draft, built 2027-01-01 at the owner's request; shape approved the same day; waiting for the first drive.

The second race track: an old highway that lives off passing cars and off oil. It follows the
[rules for every map](track.md#rules-for-every-map).

## Goals and non-goals

- Nothing that repeats the valley: no footpath, no river, no crane.
- Ideas that only this map has: spilled oil, and a road that jumps over itself.
- Made for drifting: bends that open and close gradually, and one straight only.
- Landmarks you know from far away: the sign of the diner, the derrick, the mesa.
- Not included: moving trains, weather, real names and brands.

## The lap

About 2.15 km and 39 to 42 s. The road is a butterfly: two wings, joined where it crosses itself.

```mermaid
flowchart LR
    town[Town, start] --> under[Cutting, below] --> oil[Oil field] --> salt[Salt lake] --> straight[Straight]
    straight --> over[Jump over the cutting] --> mesa[Mesa] --> ravine[Ravine] --> town
```

| Part | Why the road is like this | How it drives |
| --- | --- | --- |
| Town (start) | Diner, motel and petrol station face the highway | Wide, room for 8 cars |
| Cutting | The ridge was cut for the road; the other road flies over it | Long S bends |
| Oil field | A dirt site road round the pumps and tanks | One big drift with oil beside the line |
| Salt lake | The road keeps to the shore | Three bends linked in one rhythm |
| Straight | The run-up, over the railway | The only straight |
| Jump | The bridge over the cutting is gone | Everybody clears it at 45 m/s; below 40 you fall and go back to the last gate |
| Mesa | The road climbs to the derrick on top | 16 m of climb, then a wide drift with a view |
| Ravine | The water took the direct way, so the road goes round | Falling bends back to town |

| Shortcut | What it is | Price | Saves |
| --- | --- | --- | --- |
| Salt | Straight over the lake | Slower ground | 0.6 s |
| Pipeline | Drive along the top of the pipe over the ravine | 7 m wide, and a deep fall | 0.9 s |

## Oil

A slick leaves 40% of the grip: the car slides further and runs wide, and that slide charges no nitro.
Slicks lie beside the usual line, so a good driver keeps off them.

## Structure

| File | Holds |
| --- | --- |
| `game/src/desert_track.gd` | Road, ground, shortcuts, oil: the simulation |
| `game/sandbox/places/desert.gd` | Colours of the ground, and the order of building |
| `game/sandbox/places/desert_town.gd` | Town, signs and old cars along the highway |
| `game/sandbox/places/oil_field.gd` | Pumps, tanks, derrick, railway, pipeline |
| `game/sandbox/places/desert_land.gd` | Plants, rocks, drawings on the road |

## Testing

`game/tests/run.gd` drives all six cars for 3 laps, both shortcuts, the jump and the oil.

## What other racing games taught

| Lesson | Here |
| --- | --- |
| The main road is easy, the hard parts are on the side ([SuperTuxKart](https://supertuxkart.net/Making_Tracks:_Advanced_Gameplay_Design)) | Oil, salt and pipe can all be avoided |
| One or two silhouettes tell you where you are ([Burnout 3](https://blog.playstation.com/archive/2017/08/31/classic-levels-deconstructed-burnout-3-takedowns-blistering-alpine-track)) | Diner sign, derrick, mesa |
| Jumps that everybody must take are forgiving, and the big moments are spaced out ([Magnopus](https://www.magnopus.com/blog/the-art-of-designing-a-memorable-race-track)) | The jump needs less than the usual speed; one event per part |
| Linked bends keep a drift going ([Bone-Dry Dunes, Mario Kart 8](https://zoe-pilgrim.itch.io/kokiri-forest-mario-kart-8-level-design/devlog/339569/mario-kart-8-case-study)) | Round the salt lake and the ravine |
| A figure of eight is a shape players remember ([Mario Circuit, Mario Kart 8](https://mariokart.fandom.com/wiki/Mario_Circuit_(Wii_U))) | The butterfly |
