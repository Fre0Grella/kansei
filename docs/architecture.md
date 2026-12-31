# Architecture

arc42, trimmed to the sections that apply. Module detail lives in
[design docs](design/).

## 1. Goals

Kansei is an arcade drift racer for Android that is understood in seconds and
hard to put down. The first release has one track, one car and the ghost of the
best lap.

| Quality goal | Target |
| --- | --- |
| Driving feel | Matches the [prototype](../prototype/index.html), which the owner approved |
| Smoothness | 60 FPS for 10 minutes, under 1% of frames over 20 ms, on the reference phone |
| Response | Touch to visible steering under 80 ms |
| Rhythm | Restart under 1 s, launch to driving under 15 s |
| Clarity | 4 of 5 new players drift and use nitro within 60 s, unaided |

Out of scope for the first release: opponents, career, upgrades, online play, ads
and purchases.

## 2. Constraints

- Native Android app, not a web app. Other platforms are not planned.
- Reference phone: Realme 9 Pro+ (RMX3393: Dimensity 920, Mali-G68 MC4, 90 Hz screen, Android 14).
- Works fully offline.
- Original name, art, sounds and tracks. No real car brands or recognisable models.
- Low-poly look: realistic car proportions, faceted surfaces, flat colours,
  1,500 to 3,000 triangles per car.
- Code and docs in English; the game ships in English and Italian.

## 3. Context (C4 level 1)

```mermaid
flowchart LR
  P([Player]) -->|steers, fires nitro| G[Kansei<br/>Android game]
  G -->|best lap, settings| S[(Phone storage)]
  D([Developer]) -->|car scripts| T[Sculta]
  T -->|GLB models, at build time| G
```

## 4. Solution strategy

- Godot 4.8 with GDScript: text scenes, command-line builds, native Android export.
- The car is our own small simulation, not the engine's rigid-body physics. This
  keeps the prototype's feel and makes it testable without a screen.
- Simulation and presentation are separate: the view reads the car's state and
  never changes it.
- Prove performance on the reference phone before building the game (section 9, R1).

## 5. Building blocks (C4 level 2)

```mermaid
flowchart TD
  Input --> Race
  Race --> Driving
  Driving --> Track
  Race --> Storage
  View --> Race
  View --> Driving
  View --> Track
```

An arrow means "uses".

| Module | Responsibility | Design |
| --- | --- | --- |
| Driving | Moves a car by one fixed step: drift, nitro, jumps, barriers | [Implemented](design/driving.md) |
| Track | Centreline, surface under a point, ramp, sectors | Not written; only what Driving needs exists |
| Race | Countdown, laps, ghost, restart | Not written |
| Input | Turns touches into steering and nitro | Not written |
| View | 3D scene, camera, effects, sound, HUD | Not written |
| Storage | Best lap and settings | Not written |

## 6. Runtime: one simulation step

```mermaid
sequenceDiagram
  participant I as Input
  participant R as Race
  participant D as Driving
  participant T as Track
  participant V as View
  loop 120 times per second
    R->>I: steering, nitro tapped?
    R->>D: step(car, steering, nitro)
    D->>T: nearest point to the car
    D-->>R: events (boost, jump, land, hit, lap)
    R->>R: record ghost, close lap
  end
  V->>R: read state once per frame
```

## 7. Deployment

One arm64 Android package, built from the command line and installed over USB
during development. A Google Play release needs a signed app bundle; the signing
key never enters the repository.

## 8. Cross-cutting concepts

- **Units:** metres, seconds, radians. One prototype unit is 0.1 m.
- **Fixed step:** 120 Hz whatever the frame rate; the view interpolates.
- **Tuning:** all driving values sit in one resource, editable while playing in
  debug builds.
- **Tests:** simulation tests run headless, without a screen.
- **Assets:** commit both the `.sculta` source and the exported `.glb`.

## 9. Decision log

| Date | Decision | Why | Rejected |
| --- | --- | --- | --- |
| 2026-12-31 | Godot 4.8, confirmed only if R1 passes | Free, MIT, text-based project, fits a small low-poly game | Unity 6 (fallback: stronger on Android and services, heavier to automate); Defold (more 3D to build ourselves); Unreal (too heavy); Three.js (web app) |
| 2026-12-31 | Own car simulation | The approved feel already exists as about 80 lines | Engine vehicle physics: realistic, hard to tune to this feel |
| 2026-12-31 | Sculta 0.6.0, pinned, for car models | Text sources, MIT, test coupe worked at 824 triangles | Blender: manual work, binary sources |
| 2026-12-31 | Invented cars inspired by real categories | Avoids licensing | Real brands and models |
| 2026-12-31 | Project name Kansei; the store title is still open | Japanese for inertia (慣性), as in the kansei drift technique; a homophone (感性) means feeling | Skrt: SKRR and Skrrt Racing already exist |

## 10. Risks and technical debt

| ID | Risk | Response |
| --- | --- | --- |
| R1 | Godot 3D is too slow or stutters on mid-range phones | First task: one track, 8 cars of 3,000 triangles, shadows, smoke and trails on the reference phone, with both the Mobile and Compatibility renderers. If it misses the smoothness target after optimisation, repeat in Unity. **Status:** open. One-minute runs on 2026-12-31, phone at 11% battery with power saving on, so indicative only: Mobile (Vulkan) 27.8 FPS, 98% of frames over 20 ms; Compatibility (OpenGL) 55.8 FPS, 9.4% over 20 ms. Both froze once for over 3 s, cause unknown. Next: 10-minute runs, charged, power saving off |
| R2 | Sculta is weeks old and may break or vanish | Pinned version; exported models committed |
| R3 | The feel is lost in the port | Replay test against the prototype, then a side-by-side drive |
| R4 | The feel is approved by one person only | Test with 5 people before adding content |
| R5 | The store title is confused with Kansei Drift Racing (Steam), D96: Kansei (Steam) or Kansei Drifto (Google Play); KANSEI is also a registered US mark for car wheels | Choose a distinct store title and check trademarks before publishing; the Android package ID is permanent once published, so fix it then too |

- `game/spike/` is throwaway code: delete it once R1 is decided.
- Road edges fold over themselves on the inside of tight corners; the Track
  design must handle this.

## 11. Glossary

| Term | Meaning |
| --- | --- |
| Slip | Angle between where the car points and where it moves |
| Drift | Driving with enough slip to charge nitro |
| Grip | How fast the direction of travel catches up with the car's nose |
| Nitro segment | One third of the nitro bar; one boost costs one segment |
| Boost | The short speed gain from firing nitro |
| Verge | Slow, drivable strip between the asphalt and the barrier |
| Sector | One eighth of the track; all must be passed in order for a lap to count |
| Ghost | Replay of the player's best lap; it cannot be hit |
