# Online

**Status:** races on the [same Wi-Fi](#same-wi-fi) are implemented, waiting for a drive on two phones. The rest
is an idea for after the first release. Direction set by the owner on 2026-12-31.

Live races between people, with leagues to climb.

## Goals and non-goals

- Opponents of similar skill.
- Climbing takes both better driving and better cars.
- Never bots posing as people: better to find no race than a false one.
- Not included in the first release.

## Same Wi-Fi

Up to eight phones, without a server, an account or a code. A phone that is the hotspot of the others works too.

```mermaid
stateDiagram-v2
  [*] --> Games: Multiplayer
  Games --> Lobby: Create a game, or tap one in the list
  Lobby --> Race: the host taps Start
  Race --> Race: the host taps Try again
  Lobby --> Games: the host left
  Race --> Games: the host left
```

| Rule | Behaviour |
| --- | --- |
| Finding a game | The phones search by themselves, first with a broadcast, then address by address for routers that drop it. A game shows the car and paint of its host |
| Cars | Everyone drives the one in use in the garage |
| Grid | Drawn by lot before each race |
| Bots | None |
| Before the first touch | The car goes straight on: no autopilot that looks like a person |
| Pause | Only covers the screen: the race goes on |
| Someone leaves | Their car disappears. After the finish it stays in the results and drives itself |
| The host leaves | The game ends for all |

| Part | How |
| --- | --- |
| Connection | Godot's own ENet over UDP: port 47260 to search, 47261 to play. The host passes messages on |
| Who decides | Each phone, for its own car, its laps and its times |
| Other cars | 30 states a second. In between, and to make up for the delay, the same simulation drives them on with their last steering |
| Contact | Each phone pushes its own car off the others |
| Clock | The guests follow the host's |
| Versions | Only equal numbers in `GREETING` meet: raise it when a message or the state of a car changes |

[network.gd](../../game/sandbox/network.gd) finds the phones and carries the messages, [rival.gd](../../game/sandbox/rival.gd)
drives the others' cars. With 30 to 80 ms of delay each way and 5% of messages lost, simulated on a computer, a car
was within 1.8 m of its true place 99% of the time.

Limits: some guest networks keep phones apart, and then only a hotspot helps. Nothing stops a cheater: it is for friends.

## Design

| Rule | Behaviour |
| --- | --- |
| Contact | Cars touch, with the light hits of the career |
| Leagues | Bronze races in class C, Silver in B, Gold in A |
| Moving up | League points, and a car of the next class |
| Opponents | Chosen by league points |

A good driver climbs fast, then meets stronger cars and has to upgrade. A strong car
alone does not help, because each league has its own class.

Proposed, not confirmed yet: monthly seasons with a small step down and prizes; the
number of players online always shown; races with friends by code; ranked races at set
hours while players are few.

### Connection

```mermaid
flowchart LR
  A[Phone] <-->|race| R[Relay]
  R <-->|race| B[Phone]
  A -->|find a race, results| S[Small server]
  B --> S
```

- Peer to peer, with a relay when phones cannot reach each other.
- Proposed: always through the relay, so that players do not see each other's IP address.
- **Rollback** is the first candidate: the game predicts the others' inputs and, when wrong,
  goes back and computes again. It suits hits between cars. Research it before starting.
- Rollback needs to save, restore and repeat the state of all cars. [Driving](driving.md)
  already keeps it apart from the scene: keep it so.
- With no referee cheating is easier. Proposed: phones compare results, the server checks
  the doubtful ones.

### Costs

| Item | Value |
| --- | --- |
| Cloudflare relay | [1,000 GB a month free, then 0.05 USD per GB](https://developers.cloudflare.com/realtime/sfu/platform/pricing/) |
| One race of four, all through the relay | About 5 MB, estimated: over 100,000 races a month for free |
| Finding races, leaderboards | Cloudflare also has a [free plan](https://developers.cloudflare.com/durable-objects/platform/pricing) with daily limits |

Godot needs an [extra plugin for WebRTC](https://docs.godotengine.org/en/4.8/tutorials/networking/webrtc.html) on Android: try it early on the phone.

## Alternatives

- **A code to join on the same Wi-Fi:** one more step, and the phones can find each other without it.
- **Rollback on the same Wi-Fi:** the delay is too short to need it.
- **Racing recorded ghosts:** that is the [weekly challenge](challenge.md).
- **Dedicated race servers:** safer against cheating, but a fixed cost.
- **Filling empty races with bots:** rejected by the owner as dishonest.

## Testing

- `tests/multiplayer.gd`: three games on one computer find each other, race, leave and race again; same grid, places and times.
- Two phones on a home Wi-Fi and on a hotspot: not tried yet.
- Two phones with added delay and lost packets: hits look the same on both.
- Cost in time of repeating the last steps for all cars on the reference phone.

## Open questions

1. Which netcode is best for racing games with contact?
2. How many players in a race?
