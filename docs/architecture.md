# Architecture

arc42, trimmed to the sections that apply. Module detail lives in
[design docs](design/).

## 1. Goals

Kansei is an arcade drift racer for Android that is understood in seconds and
hard to put down. Cars are unlocked and upgraded by racing, and players paint their own.

| Step | Content |
| --- | --- |
| Now | One map, six cars, a three-lap race against bots |
| First release | Career on 4 or 5 maps, unlocks and upgrades, liveries, shop, weekly challenge against ghosts |
| Later | Live online races with leagues, community livery shop, more cars; iOS only if the game does well |

| Quality goal | Target |
| --- | --- |
| Driving feel | Approved by the owner on the reference phone; started from the [prototype](../prototype/index.html) |
| Smoothness | 60 FPS for 10 minutes, under 1% of frames over 20 ms, on the reference phone |
| Response | Touch to visible steering under 80 ms |
| Rhythm | Restart under 1 s, launch to driving under 15 s |
| Clarity | 4 of 5 new players drift and use nitro within 60 s, unaided |

Out of scope for the first release: live races over the internet and special race types.

## 2. Constraints

- Native Android app, not a web app. iOS may follow later.
- Reference phone: Realme 9 Pro+ (RMX3393: Dimensity 920, Mali-G68 MC4, 90 Hz screen, Android 14).
- The career works offline. Purchases, the weekly challenge and shared liveries need a connection.
- Everything can be earned by playing; running costs should pay for themselves.
- Original name, art, sounds and tracks. No real car brands or recognisable models.
- Photorealistic colours and light on low-poly shapes; realistic car proportions.
- Code and docs in English; the game ships in English and Italian.

## 3. Context (C4 level 1)

```mermaid
flowchart LR
  P([Player]) -->|steers, fires nitro| G[Kansei<br/>Android game]
  G -->|progress, settings| S[(Phone storage)]
  G -->|account, times, ghosts, liveries| C[Small server]
  G -->|purchases| B[Google Play]
  G -->|optional videos| A[Ad network]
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
  Menu --> Career
  Menu --> Challenge
  Menu --> Livery
  Menu --> Shop
  Career --> Race
  Career --> Progression
  Challenge --> Race
  Challenge --> Progression
  Shop --> Progression
  Livery --> Progression
  Progression --> Storage
  View --> Race
  View --> Driving
  View --> Track
```

An arrow means "uses". Online is left out until the part over the internet is designed.

| Module | Responsibility | Design |
| --- | --- | --- |
| Driving | Moves a car by one fixed step: drift, nitro, jumps, obstacles, gates | [Implemented](design/driving.md) |
| Track | Centreline, ground height, obstacles, gates | [First map approved](design/track.md): drivable with its models, waiting for the next drive |
| Training ground | Open map to try the cars | [Built](design/training-ground.md), waiting for approval |
| Race | Countdown, laps, order, results, ghost | [Implemented](design/race.md), waiting for approval |
| Input | Turns touches into steering and nitro | Not written |
| View | 3D scene, camera, effects, sound, HUD | [Draft](design/view.md), without sound |
| Progression | Classes, pieces, chests, upgrades, coins | [Draft](design/progression.md) |
| Career | Chapters of races against bots | [Simple first version](design/career.md#first-version), the rest is a draft |
| Challenge | Weekly time trial, leaderboards, ghosts | [Draft](design/challenge.md) |
| Livery | Editor, price of paint, sharing | [Main colour implemented](design/livery.md#main-colour), the rest is a draft |
| Shop | Coins, prices, rewarded videos | [Draft](design/shop.md) |
| Menu | Lobby, garage, free play, language | [First version implemented](design/menu.md) |
| Storage | Progress, settings, account | [Draft](design/storage.md), all proposals |
| Online | Live races and leagues | [Same Wi-Fi implemented](design/online.md#same-wi-fi); the rest is an idea, after the first release |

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

```mermaid
flowchart LR
  M[Push to main] --> T[Four tests] --> E[Export and sign<br/>arm64 APK] --> R[GitHub release<br/>0.1.run number]
  Q[Pull request] --> T
```

[`ci.yml`](../.github/workflows/ci.yml) does it; changes of only docs or the prototype are skipped. The APK is signed with
the debug key in the secret `ANDROID_KEYSTORE`, so each release installs over the one before. A Google
Play release needs a signed app bundle and a key of its own. Keys never enter the repository.

## 8. Cross-cutting concepts

- **Units:** metres, seconds, radians. One prototype unit is 0.1 m.
- **Fixed step:** 120 Hz whatever the frame rate; the view interpolates.
- **Tuning:** all driving values sit in one resource, editable while playing in
  debug builds.
- **Tests:** simulation tests run headless, without a screen.
- **Language:** every text is in one translation file, in English and Italian.
- **Assets:** commit both the `.sculta` source and the exported `.glb`.

| Rule | Check, in CI |
| --- | --- |
| The simulation (`src`) does not know the scene, the screen, the phone or the clock | `tests/code.gd` |
| Inside it, a script uses only those before it: Tuning, Cars, Track, TrainingGround, CarState, Driving, Bot, Race, Ghost | `tests/code.gd` |
| No six equal lines in two places | `tests/code.gd` |
| No unused function, constant or variable | `tests/code.gd` |
| No warnings; every variable has a type | Godot, set to errors in `project.godot`; `tests/code.gd` loads every script |
| Every text in every language | `tests/scene.gd` |
| Phones in one race see the same grid, places and times | `tests/multiplayer.gd` |
| The feel, the lap times and the shortcuts stay as approved | `tests/run.gd` |
| The view never changes the state of a car | Review only |
| One implementation per concept, also when the lines differ | Review only |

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
| 2026-12-31 | Android first | One store and one set of costs; Godot can export to iOS later | Both stores at once |
| 2026-12-31 | One currency, earned or bought; everything can be earned | Clear and fair: paying only saves time | Two currencies; content only for payers |
| 2026-12-31 | Chests only by playing or by an optional video | Keeps the surprise and avoids the rules on paid random items | Paid chests |
| 2026-12-31 | Pieces unlock cars, coins upgrade them, at once | One use for each reward; the owner dislikes waiting | Upgrade parts in chests; timers |
| 2026-12-31 | Cars have a class and a rarity; rarer is faster | A reason to work for new cars | All cars equal |
| 2026-12-31 | Players paint their own cars and pay for the paint | Something other racers rarely have | Ready-made liveries only |
| 2026-12-31 | Only classic races in the career | Special races are rarely fun; decide after testing | Elimination, drift for points |
| 2026-12-31 | Weekly time trial before live online | Real rivals without race servers | Live online at once |
| 2026-12-31 | Menu over the live map, with free drive in the whole valley (free drive replaced the same day, see above) | The first look matters, and the valley already exists | Neutral stage; drive in the yard only |
| 2026-12-31 | The menu opens every launch, on the training ground, with SkidStorm's entries; the valley loads at the first race | Owner's direction; the menu appears sooner | First launch into a race; free drive in the valley |
| 2026-12-31 | Every change of the game on `main` becomes a release; linear history | Owner's direction: a fresh APK at hand | Releases by tag |
| 2026-12-31 | Code rules checked by Godot itself and one test script | No new tools; the engine already has a linter | gdlint, jscpd |
| 2026-12-31 | A second, open map to try the cars | Owner's direction: a training ground | A yard inside the valley |
| 2026-12-31 | The local ghost keeps positions, not inputs | Still plays after the driving values change | Inputs: smaller, and planned for the weekly challenge, where the server checks them |
| 2026-12-31 | Multiplayer on the same Wi-Fi: phones find each other, and each decides for its own car | Owner's direction: the easiest way in. Needs no server and nothing outside Godot | A code to type; rollback, still the candidate for the internet |
| 2026-12-31 | No bots in online races | They would deceive players | Filling empty races |
| 2027-01-01 | The desert road jumps over itself instead of using a bridge | Owner's direction: a shape unlike the valley. The ground stays one height per point, so the physics did not change | A bridge with two heights at one point |
| 2027-01-01 | The bot fires no nitro into a sharp bend | It looked 21 m ahead and ran wide on a road full of bends | Wider bends everywhere |
| 2027-01-02 | One [look](design/menu.md#look) for menu, race and loading: racing stripes, with the Saira font (Open Font License, its text beside the file) | Owner's choice among three directions; Godot's own font and plain rectangles looked unfinished | Road signs; stickers |
| 2027-01-02 | A track is built in a thread | The loading screen moves; before, the game stood still for seconds. Loading takes a little longer | Steps between frames: some take over a second |
| 2027-01-02 | The map is drawn once, and the search for the nearest road jumps over far segments | A phone that saves power stuttered. A third less work in each frame, with the same finish times | Fewer steps of the simulation: the driving would change |

## 10. Risks and technical debt

| ID | Risk | Response |
| --- | --- | --- |
| R1 | Godot 3D is too slow on mid-range phones | **Accepted 2026-12-31.** One-minute runs with 8 cars, at 11% battery and power saving on: OpenGL 55.8 FPS, Vulkan 27.8. The owner finds OpenGL good enough for now. A freeze of over 3 s in the first minute is unexplained: check before release |
| R2 | Sculta is weeks old and may break or vanish | Pinned version; exported models committed |
| R3 | The feel is lost in the port | Done: exact port first, then changes one at a time with the owner driving |
| R4 | The feel is approved by one person only | Test with 5 people before adding content |
| R5 | The store title is confused with Kansei Drift Racing (Steam), D96: Kansei (Steam) or Kansei Drifto (Google Play); KANSEI is also a registered US mark for car wheels | Choose a distinct store title and check trademarks before publishing; the Android package ID is permanent once published, so fix it then too |
| R6 | The first release is now much larger | Build in steps: career with one map first, and go on only if friends enjoy it |
| R7 | Paying or being ahead wins too often | Classes keep races and leaderboards apart; daily limit on pieces; measure with testers |
| R8 | Rules on purchases, chests, ads and shared content change or were misread | They were read mostly in articles: check the official texts before release, see [Shop](design/shop.md#rules-to-respect) |
| R9 | Hits between cars look unfair online | Research netcode first; keep the simulation repeatable and apart from the scene |
| R10 | Google asks new personal accounts for 12 testers over 14 days in a row | Gather friends with Android phones early |

- `game/sandbox/` holds the playable scene until the View design is approved:

  | Script | Job |
  | --- | --- |
  | `sandbox.gd` | Modes, garage, race, career, multiplayer, settings; joins the others |
  | `controls.gd` | Fingers, keys, buttons |
  | `view_camera.gd` | Camera in a drive and on the menu |
  | `car_model.gd`, `ghost_model.gd`, `effects.gd`, `tyre_marks.gd` | A car as it looks, the ghost, particles, marks |
  | `hud.gd` | Everything drawn over the scene |
  | `network.gd`, `rival.gd` | Other phones on the same Wi-Fi, and their cars |
  | `sky.gd` | Sky, sun, falling leaves or blowing sand |
  | `world.gd`, `places/` | The valley, the desert, the training ground and their places |
- The solid circles of the props are in `world.gd`, so `Track` alone does not know them. The scene test
  covers them.
- Local test APKs were built with Android build tools 35 standing in for 36. Install the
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
| Ghost | Replay of a drive, the player's or someone else's; it cannot be hit |
| Class | How strong a car is: C, B or A |
| Rarity | How hard a car is to find within its class; rarer is also faster |
| Piece | Part of the puzzle that unlocks a car |
| Chest | Prize with random pieces and coins; it can never be bought |
| Chapter | Part of the career, driven with one class |
| League | Rank in online races only: Bronze, Silver, Gold |
