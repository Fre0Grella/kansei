# Rattlesnake Rim

**Status:** second shape, built 2027-01-01. The owner approved the shape; driven and liked. In the code it is the desert.
The first shape was boring to drive and its pipeline too narrow.

The second race track: an old highway that lives off passing cars and off oil. It follows the
[rules for every map](track.md#rules-for-every-map).

## Goals and non-goals

- Nothing that repeats the valley: no footpath, no river, no crane.
- Ideas that only this map has: a road that jumps over itself, and a pipeline to drive on.
- Made for drifting: bends that open and close gradually, and no long straight.
- A landscape like the Grand Canyon: plateaus in steps, striped walls, deep gorges beside the road.
- Landmarks you know from far away: the sign of the diner, the stone arch, the derrick.
- Not included: moving trains, weather, real names and brands.

## The lap

![Map](desert-plan.png)

About 2.55 km and 47 to 51 s.

| Part | Why the road is like this | How it drives |
| --- | --- | --- |
| Town (start) | Diner, motel and petrol station face the highway; the railway crosses it | Linked S bends, room for 8 cars |
| Gorge | Too deep to fill, so the road goes round it; only the pipeline goes across | A hairpin, then a deep S |
| Slot canyon | The only way up, through a stone arch and under the other road | Narrow, between walls |
| Oil field | A dirt site road climbs round the pumps and tanks | One big drift |
| Rim | 28 m up, along the edge of the chasm | Bold bends to the right of the screen, then a hairpin round the derrick |
| Leap | The road ends at the slot canyon: sand over the asphalt, then bare rock. Signs warn of it | Everybody clears it at 44 m/s; slower cars fall and go back to the last gate |
| Salt lake | The road keeps to the shore | Three bends linked in one rhythm |

## Shortcuts

The phone shows about 59 m ahead to the left and right, 42 m up and 28 m down. So, by the owner's rule:
**hard shortcuts run left or right, easy ones up or down.**

| Shortcut | What it is | Price | Saves |
| --- | --- | --- | --- |
| Pipeline (hard, to the left) | Along the top of the pipe over the gorge | 10 m wide; a fall goes back to the last gate | 1.4 s |
| Salt (easy, downwards) | Straight over the lake, 16 m wide | Slower ground | 1.2 s |
| Gap before the finish (hard) | From the last bend at the lake past the petrol station to the grid | A house, a tower and a train to hit. **No sign, line or track may point to it**: it is for those who look | 3.0 s. The owner likes that much: it feels like a real racing shortcut |

Between the town and the gorge a ridge of rock 9 m high closes the way, so nobody looks for a shortcut there.

## Compared with the valley

| Measured | Valley | First desert | This one |
| --- | --- | --- | --- |
| Road width, average | 17.5 m | 20.4 m | 17.5 m |
| Bends tighter than 45 m | 18% | 5% | 25% |
| Time in a drift, same driver | 76% | 33% | 78% |
| Road that runs left or right | 60% | 38% | 65% |
| Longest straight | 111 m | 387 m | 120 m |

## Structure

| File | Holds |
| --- | --- |
| `game/src/desert_track.gd` | Road, ground, shortcuts: the simulation |
| `game/sandbox/places/desert.gd` | Colours of the ground, and the order of building |
| `game/sandbox/places/desert_town.gd` | Town, signs and old cars along the highway |
| `game/sandbox/places/oil_field.gd` | Pumps, tanks, derrick, railway, pipeline |
| `game/sandbox/places/desert_land.gd` | Plants, rocks, drawings on the road |

## Testing

`game/tests/run.gd` drives all six cars for 3 laps, the two marked shortcuts, the jump and the ridge.
`game/tests/scene.gd` drives the gap before the finish, between the real buildings.

## What other racing games taught

| Lesson | Here |
| --- | --- |
| The main road is easy, the hard parts are on the side ([SuperTuxKart](https://supertuxkart.net/Making_Tracks:_Advanced_Gameplay_Design)) | Salt and pipe can both be avoided |
| One or two silhouettes tell you where you are ([Burnout 3](https://blog.playstation.com/archive/2017/08/31/classic-levels-deconstructed-burnout-3-takedowns-blistering-alpine-track)) | Diner sign, stone arch, derrick |
| Jumps that everybody must take are forgiving, and the big moments are spaced out ([Magnopus](https://www.magnopus.com/blog/the-art-of-designing-a-memorable-race-track)) | The jump needs less than the usual speed; one event per part |
| Linked bends keep a drift going ([Bone-Dry Dunes, Mario Kart 8](https://zoe-pilgrim.itch.io/kokiri-forest-mario-kart-8-level-design/devlog/339569/mario-kart-8-case-study)) | Round the salt lake, the gorge and the rim |
| A figure of eight is a shape players remember ([Mario Circuit, Mario Kart 8](https://mariokart.fandom.com/wiki/Mario_Circuit_(Wii_U))) | The road leaps over itself |
