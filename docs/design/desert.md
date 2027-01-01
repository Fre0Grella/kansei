# Red desert

**Status:** draft, built 2027-01-01 at the owner's request; waiting for the first drive.

The second race track: an old highway that lives off passing cars and off oil. It follows the
[rules for every map](track.md#rules-for-every-map).

## Goals and non-goals

- Nothing that repeats the valley: no gap to jump, no footpath, no crane.
- One idea that only this map has: spilled oil.
- Landmarks you know from far away: the sign of the diner, the derrick, the mesa.
- Not included: moving trains, weather, real names and brands.

## The lap

About 1.9 km and 35 to 37 s.

| Part | Why the road is like this | How it drives |
| --- | --- | --- |
| Main street (start) | Diner, motel and petrol station face the highway | Wide and fast, room for 8 cars |
| Railway | The road climbs the bank of the railway, between parked tank wagons | A short flight for fast cars |
| Oil field | A dirt site road winds between pumps and tanks | Two hairpins with oil on them |
| Mesa | The road was cut into its side; the derrick stands on top | 25 m of climb along an edge, then wide bends |
| Canyon | The only way down | Fast descent, then long drifts between rocks |
| Scrub | Open land, a few old signs | Flowing bends back to town |

| Shortcut | What it is | Price | Saves |
| --- | --- | --- | --- |
| Pipeline | The pipe leaves the mesa and is broken off above the canyon: drive along its top | 6.5 m wide; whoever falls off drives out through the hollow below | 1.3 s |
| Old road | The first highway, straight, abandoned and half buried | Slower ground, rusty cars to weave between, a sharp turn into the main street | 1.0 s |

## Oil

A slick leaves 40% of the grip: the car slides further and runs wide, and that slide charges no nitro.
Slicks lie beside the usual line, so a good driver keeps off them.

## Structure

| File | Holds |
| --- | --- |
| `game/src/desert_track.gd` | Road, ground, shortcuts, oil: the simulation |
| `game/sandbox/places/desert.gd` | Colours of the ground, and the order of building |
| `game/sandbox/places/desert_town.gd` | Town, petrol station on the old road, signs along the highway |
| `game/sandbox/places/oil_field.gd` | Pumps, tanks, derrick, railway, pipeline |
| `game/sandbox/places/desert_land.gd` | Plants, rocks, drawings on the road |

## Testing

`game/tests/run.gd` drives all six cars for 3 laps, both shortcuts, the railway and the oil.

## What other racing games taught

| Lesson | Here |
| --- | --- |
| The main road is easy, the hard parts are on the side ([SuperTuxKart](https://supertuxkart.net/Making_Tracks:_Advanced_Gameplay_Design)) | Oil, pipe and old road can all be avoided |
| One or two silhouettes tell you where you are ([Burnout 3](https://blog.playstation.com/archive/2017/08/31/classic-levels-deconstructed-burnout-3-takedowns-blistering-alpine-track)) | Diner sign, derrick, mesa |
| Jumps that everybody must take are forgiving, and the big moments are spaced out ([Magnopus](https://www.magnopus.com/blog/the-art-of-designing-a-memorable-race-track)) | The railway only lifts the car; one event per part |
