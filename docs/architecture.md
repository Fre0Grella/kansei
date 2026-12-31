# Architecture

arc42, trimmed to the sections that apply. Module detail lives in
[design docs](design/).

## 1. Goals

Kansei is an arcade drift racer for Android that is understood in seconds and
hard to put down. The first release has one track, a few cars, a three-lap race
against bots and the ghost of the best lap.

| Quality goal | Target |
| --- | --- |
| Driving feel | Approved by the owner on the reference phone; started from the [prototype](../prototype/index.html) |
| Smoothness | 60 FPS for 10 minutes, under 1% of frames over 20 ms, on the reference phone |
| Response | Touch to visible steering under 80 ms |
| Rhythm | Restart under 1 s, launch to driving under 15 s |
| Clarity | 4 of 5 new players drift and use nitro within 60 s, unaided |

Out of scope for the first release: career, upgrades, online play, ads
and purchases.

## 2. Constraints

- Native Android app, not a web app. Other platforms are not planned.
- Reference phone: Realme 9 Pro+ (RMX3393: Dimensity 920, Mali-G68 MC4, 90 Hz screen, Android 14).
- Works fully offline.
- Original name, art, sounds and tracks. No real car brands or recognisable models.
- Photorealistic colours and light on low-poly shapes; realistic car proportions.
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
| Driving | Moves a car by one fixed step: drift, nitro, jumps, obstacles, gates | [Implemented](design/driving.md) |
| Track | Centreline, ground height, obstacles, gates | [First map approved](design/track.md): drivable with its models, waiting for the next drive |
| Race | Countdown, laps, order, results; the ghost later | [Implemented](design/race.md), waiting for approval |
| Input | Turns touches into steering and nitro | Not written |
| View | 3D scene, camera, effects, sound, HUD | [Draft](design/view.md), without sound |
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
| 2026-12-31 | Godot 4.8 | Free, MIT, text-based project, fits a small low-poly game | Unity 6 (fallback: stronger on Android and services, heavier to automate); Defold (more 3D to build ourselves); Unreal (too heavy); Three.js (web app) |
| 2026-12-31 | Own car simulation | The approved feel already exists as about 80 lines | Engine vehicle physics: realistic, hard to tune to this feel |
| 2026-12-31 | Sculta 0.6.0, pinned, for car models | Text sources, MIT, test coupe worked at 824 triangles | Blender: manual work, binary sources |
| 2026-12-31 | Invented cars inspired by real categories | Avoids licensing | Real brands and models |
| 2026-12-31 | Project name Kansei; the store title is still open | Japanese for inertia (慣性), as in the kansei drift technique; a homophone (感性) means feeling | Skrt: SKRR and Skrrt Racing already exist |
| 2026-12-31 | Compatibility renderer (OpenGL) | Twice as fast as Vulkan on the reference phone | Mobile renderer (Vulkan) |
| 2026-12-31 | Photorealistic colours on low-poly shapes | Owner's direction after seeing samples | Origami with paper patterns: too saturated, patterns without a reason |
| 2026-12-31 | Several cars, utility ones included, each with its own driving values | Owner's direction: the choice of car matters | One car in the first release |
| 2026-12-31 | Open world with shortcuts | Owner's direction after the first drive | Closed track with barriers |
| 2026-12-31 | Races of 3 laps against bots, with light contact between cars | Owner's direction after driving the full map | Time trial only |
| 2026-12-31 | Map shaped from data in code | The whole valley is testable without a scene and quick to change while finding the layout | Placing it by hand in the Godot editor (may be revisited for the dressing) |

## 10. Risks and technical debt

| ID | Risk | Response |
| --- | --- | --- |
| R1 | Godot 3D is too slow on mid-range phones | **Accepted 2026-12-31.** One-minute runs with 8 cars, at 11% battery and power saving on: OpenGL 55.8 FPS, Vulkan 27.8. The owner finds OpenGL good enough for now. A freeze of over 3 s in the first minute is unexplained: check before release |
| R2 | Sculta is weeks old and may break or vanish | Pinned version; exported models committed |
| R3 | The feel is lost in the port | Done: exact port first, then changes one at a time with the owner driving |
| R4 | The feel is approved by one person only | Test with 5 people before adding content |
| R5 | The store title is confused with Kansei Drift Racing (Steam), D96: Kansei (Steam) or Kansei Drifto (Google Play); KANSEI is also a registered US mark for car wheels | Choose a distinct store title and check trademarks before publishing; the Android package ID is permanent once published, so fix it then too |

- `game/sandbox/` holds the playable scene until the View design is approved: race and input
  (`sandbox.gd`), valley (`world.gd`), particles (`effects.gd`), HUD (`hud.gd`).
- The solid circles of the props are in `world.gd`, so `Track` alone does not know them. The scene test
  covers them.
- Test APKs were built with Android build tools 35 standing in for 36. Install the
  real SDK 36 before any release.

## 11. Glossary

| Term | Meaning |
| --- | --- |
| Slip | Angle between where the car points and where it moves |
| Drift | Driving with enough slip to charge nitro |
| Grip | How fast the direction of travel catches up with the car's nose |
| Nitro segment | One third of the nitro bar; one boost costs one segment |
| Boost | The short speed gain from firing nitro |
| Verge | Slow, drivable strip beside the road |
| Key gate | Checkpoint that must be passed for a lap to count |
| Ghost | Replay of the player's best lap; it cannot be hit |
