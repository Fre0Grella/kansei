# Driving

**Status:** approved 2026-12-31; implemented in [game/src](../../game/src/driving.gd). The feel test on the phone is still open.

Ports the approved prototype to Godot without changing how it feels. The engine
choice and the use of our own simulation are in the
[decision log](../architecture.md#9-decision-log).

## Goals and non-goals

- Same handling as `step()` in [the prototype](../../prototype/index.html).
- Runs without a scene, screen or sound, so tests can drive it.
- Same inputs give the same lap, whatever the frame rate.
- Not included: contact between cars, car upgrades, input handling, drawing.

## Interface

```gdscript
# driving.gd
static func step(car: CarState, steer: float, boost: bool,
                 track: Track, tuning: Tuning) -> void
```

| Data | Content |
| --- | --- |
| `steer` | -1 left, 0 straight, 1 right |
| `boost` | True only for the step in which nitro was tapped |
| `CarState` | Position, height, velocity, heading, turn rate, slip, nitro (0 to 3), boost time left, charge lock, sector, time, events of the last step |
| Events | `BOOST`, `JUMP`, `LAND`, `HIT`, `LAP` |
| Needs from `Track` | For a point: nearest centreline point, distance, direction and sector; also the ramp position |

## Design

The nose turns at once and the direction of travel follows late. That delay is
the drift.

```mermaid
flowchart LR
  A[Steering turns the nose] --> B[Slip grows]
  B --> C[Grip pulls travel towards the nose]
  B --> D[Nitro charges, some speed is lost]
  D --> E[Tap: one segment becomes a boost]
```

| Rule | Behaviour |
| --- | --- |
| Throttle | Always on; speed eases towards the current top speed |
| Charging | Needs slip over 0.15 rad and 30% of top speed, on asphalt and on the ground |
| Boost | Needs one full segment and no active boost |
| In the air | Steering at 35%, direction of travel fixed, no charging |
| Barrier | A scrape costs little speed, a head-on hit a lot; a hit blocks charging for 0.5 s |
| Lap | Counts only if all 8 sectors were passed in order |

Starting values, converted from the prototype at 0.1 m per unit:

| Value | Start | Value | Start |
| --- | --- | --- | --- |
| Top speed | 52 m/s | Boost | x1.35 for 1.2 s |
| Acceleration rate | 1.8 /s | Verge top speed | x0.6 |
| Turn rate | 2.6 rad/s | Jump duration | 0.9 s |
| Grip | 4 /s | Asphalt width | 21 m |
| Speed lost drifting | 0.35 /s | Verge width | 8 m |
| Drift per segment | 3 s | | |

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

- **Replay:** record one lap of inputs and positions from the prototype, feed the
  same inputs to the port, and require every position within 0.1 m and the same
  events on the same steps. First result: 0.008 mm off after 80 s.
- **Rules:** no charging in the air, nitro stays between 0 and 3, a skipped sector
  does not count as a lap.
- **Feel:** the owner drives both versions on the reference phone.

## Open questions

None.
