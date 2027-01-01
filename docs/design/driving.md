# Driving

**Status:** approved 2026-12-31 and implemented in [game/src](../../game/src/driving.gd).
Revised the same day after the first drive on the phone; the new values await a feel test.

Started as an exact port of the prototype (0.008 mm apart after 80 s), then tuned
from there: later and longer drifts, more speed, physical ramps. The engine
choice and the use of our own simulation are in the
[decision log](../architecture.md#9-decision-log).

## Goals and non-goals

- Easy to start a drift, satisfying to let it run out.
- Runs without a scene, screen or sound, so tests can drive it.
- Same inputs give the same lap, whatever the frame rate.
- Not included: car upgrades, input handling, drawing.

## Interface

```gdscript
# driving.gd
static func step(car: CarState, steer: float, boost: bool,
                 track: Track, tuning: Tuning) -> void
static func needs_respawn(car: CarState) -> bool   # offer the way back
static func respawn(car: CarState, track: Track) -> void
static func touch(cars: Array[CarState], track: Track) -> void   # after all have moved
```

| Data | Content |
| --- | --- |
| `steer` | -1 left, 0 straight, 1 right |
| `boost` | True only for the step in which nitro was tapped |
| `CarState` | Position, height, velocity, heading, turn rate, slip, nitro (0 to 3), boost time left, charge lock, gate progress and furthest, missed key gate, off road, on logging track, distance from the road, rest point and time, track segment, time, events of the last step |
| Events | `BOOST`, `JUMP`, `LAND`, `HIT`, `LAP` |
| Needs from `Track` | Nearest road segment and its direction, ground height, decks, logging track, water and world edge, obstacles and gates crossed (see [Track](track.md#interface)) |

## Design

The nose turns at once and the direction of travel follows late. That delay is
the drift.

```mermaid
flowchart LR
  A[Steering turns the nose] --> B[Slip grows]
  B --> C[Grip pulls travel towards the nose:<br/>high when straight, lower when steering,<br/>lowest after letting go]
  B --> D[Nitro charges, some speed is lost]
  D --> E[Tap: one segment becomes a boost]
```

| Rule | Behaviour |
| --- | --- |
| Throttle | Always on; speed eases towards the current top speed |
| Charging | Needs slip over 0.15 rad and 30% of top speed, on the ground and not on grass |
| Boost | Needs one full segment and no active boost |
| Oil | Leaves 40% of the grip, and blocks charging until 0.5 s after it |
| Grip | Falls when steering starts, so the drift begins about 0.03 s later than in the prototype; stays low after release, so a slide lasts 1 s instead of 0.55 s |
| Ground | The car follows the ground and takes off where the ground drops away faster than gravity pulls it down. Uphill slows it. Slopes steeper than 15% lift it without throwing it higher |
| In the air | Steering at 35%, direction of travel fixed, no charging |
| Walls | Ground that rises more than 0.7 m within a metre stops the car, and it slides along |
| HOP | A drop under 0.03 m in one step keeps the wheels on the ground |
| Obstacle | Solid circles. Hits are inelastic: speed into the obstacle is lost, speed along it stays, nothing bounces back. A hit blocks charging for 0.5 s, and the nose slides off |
| Other cars | Cars push each other apart gently and even out only the speed at which they meet, over about 0.03 s. Rubbing side by side costs nothing |
| Undergrowth | Top speed is 40% of that on grass; only in the wood under the crane |
| Lap | Counts only if every key gate was passed in order, see [Track](track.md#checkpoints) |
| Water, leaving the world | Puts the car back at the last gate |
| Way back | Offered after a missed key gate, 1.5 s without getting 12 m away, over 60 m from the road, or over 7 m below it: there is no reverse gear |

Values live in [tuning.gd](../../game/src/tuning.gd). The main ones:

| Value | Prototype | Now |
| --- | --- | --- |
| Top speed | 52 m/s | 53.5 m/s (57 felt too fast) |
| Grip: straight / steering / after release | 4 / 4 / 4 per s | 20 / 3.3 / 2.1 per s |
| Jump | Fixed 0.9 s | From speed and slope, gravity 25 m/s2 |

### Cars

Each car is a model plus the values that differ from the defaults, in
[cars.gd](../../game/src/cars.gd). **Draft values, to be tuned by driving.**

| Car | Character | Top speed | Acceleration | Turning | Grip steering | Boost | Off-road |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Coupe | Balanced | 53.5 | 1.8 | 2.6 | 3.3 | 1.35 | 0.6 |
| Hatch | Agile, short slides | 52 | 2.4 | 2.8 | 3.8 | 1.35 | 0.6 |
| City | Small and agile, short slides | 52 | 2.8 | 2.9 | 4.1 | 1.35 | 0.72 |
| Muscle | Fast, long slides, charges sooner | 55.5 | 1.5 | 2.5 | 2.9 | 1.35 | 0.6 |
| Pickup | Fast on grass: good for shortcuts | 52.5 | 1.7 | 2.5 | 3.3 | 1.35 | 0.85 |
| Van | Slow to start, strong and long boost | 53 | 1.6 | 2.5 | 3.1 | 1.5 | 0.6 |

No car may be more than 6% slower than another over three bot laps.

`Track` searches only near the car's last position: searching the whole track,
as the prototype does, costs too much with 8 cars on a phone. Coordinates are
64-bit floats, because Godot's vectors are 32-bit and would drift from the
prototype.

## Alternatives

- **Godot `VehicleBody3D`:** realistic suspension and tyres, but the feel would
  have to be found again.
- **Simulation inside the car's scene node:** less code to connect, but tests
  would need a running scene.

## Testing

- **Drift:** starts slightly later and slides out longer than with constant grip.
- **Bot:** finishes 3 laps in 170 s with every car, at 46 to 61 m/s on average, with jumps and boosts, and the cars stay within 6%.
- **Bridge:** a fast car clears the gap, a slow one falls in; it never catapults the car.
- **Walls:** rock and houses stop the car.
- **Hits:** a head-on hit does not throw the car back; touching cars come apart and rubbing costs no speed.
- **Shortcuts:** each counts and saves at most 2 s.
- **Way back:** offered when stuck or far from the road, not sooner; leaving the world respawns.
- **Rules:** no charging in the air, nitro stays between 0 and 3.
- **Gates:** a fair shortcut counts; a skipped key gate, circling the finish and
  going back over it do not.
- **Open world:** obstacles stop the car but never trap it, and the road is
  recognised again after a shortcut.
- **Feel:** the owner drives on the reference phone.

## Open questions

None.
